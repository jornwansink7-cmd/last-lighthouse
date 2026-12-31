--!strict
-- Runs a Schrootexpeditie (Config/Expeditions):
--   * The area and difficulty come from the first player's teleport data (the lobby's expedition menu), checked
--     against their progress (shared/ExpeditionProgress); otherwise the first area on Normal. In Studio:
--     Studio.expeditionArea and expeditionDifficulty.
--   * The area's map is cloned from ServerStorage.ExpeditionMaps into Workspace as "Map". Players
--     start at Map.StartSpawn and do not respawn during a run.
--   * Parts in Map.Loot named after a kind in Expeditions.loot get a "Doorzoeken" prompt: the scrap
--     goes into the searcher's backpack (attribute Backpack). Searching can bring a group.
--   * Every groupInterval a roaming group appears at a Map.Spawns point out of sight of the players.
--   * Map.Extraction.Beacon: "Boot roepen" starts a countdown with groups coming at you; then
--     Map.Extraction.Boat appears and waits boatWait seconds. Standing in Map.Extraction.Zone = you
--     got away: the whole backpack is saved. Whoever stays behind can call the boat again.
--   * Falling down: DownedService. Dying = out: you keep deathKeep of your backpack.
--   * The run is over when nobody is left in it; won when at least one player got away.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local Expeditions = require(ReplicatedStorage.Shared.Config.Expeditions)
local Places = require(ReplicatedStorage.Shared.Config.Places)
local Studio = require(ReplicatedStorage.Shared.Config.Studio)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ExpeditionProgress = require(ReplicatedStorage.Shared.ExpeditionProgress)
local DataService = require(script.Parent.Common.DataService)
local TeleportUtil = require(script.Parent.Common.TeleportUtil)
local EnemyAI = require(script.Parent.Match.EnemyAI)
local EnemyService = require(script.Parent.Match.EnemyService)
local PotionService = require(script.Parent.Match.PotionService)
local QuestProgressService = require(script.Parent.Match.QuestProgressService)
local EnemyModels = require(script.Parent.Match.EnemyModels)
local BossRole = require(script.Parent.Match.Roles.Boss)
local DownedService = require(script.Parent.DownedService)
local WorldSound = require(script.Parent.Match.WorldSound)

local Attr = GameState.Attributes
local PlayerAttr = GameState.PlayerAttributes
local States = GameState.MatchStates
local Kinds = GameState.AnnouncementKinds

local EXTRACTED, OUT = "Extracted", "Out"
local CHECK_INTERVAL = 0.25 -- seconds between checks of the boat zone
local SPAWN_JITTER = 5 -- studs around a spawn point
local SPAWN_HEIGHT = 3 -- studs above the start spawn where characters appear
local NOISE_MIN_DISTANCE = 30 -- studs: a group drawn by noise appears at least this far from players

local ExpeditionMatchService = {}

local areaId = Expeditions.order[1]
local area: Expeditions.AreaConfig = Expeditions.list[1]
local difficultyId = Difficulty.default
local chosen = false -- the first player's choice was applied
local started = false
local state = States.Waiting
local matchToken = 0
local map: Model? = nil
local boat: Instance? = nil -- Map.Extraction.Boat, kept out of the map until it arrives
local beaconPrompt: ProximityPrompt? = nil
local kills, coinsEarned = 0, 0
local extractionEndsAt, boatLeavesAt = 0, 0
local lastReturn: { [Player]: number } = {}
local random = Random.new()

local function toast(player: Player, text: string, kind: string)
	Remotes.get("Toast"):FireClient(player, text, kind)
end

local function now(): number
	return workspace:GetServerTimeNow()
end

local function result(player: Player): string
	local value = player:GetAttribute(PlayerAttr.RunResult)
	return if typeof(value) == "string" then value else ""
end

local function backpack(player: Player): number
	local value = player:GetAttribute(PlayerAttr.Backpack)
	return if typeof(value) == "number" then value else 0
end

-- Puts scrap in the backpack up to its size; returns how much fitted.
local function addToBackpack(player: Player, amount: number): number
	local fits = math.clamp(Expeditions.capacity(areaId, difficultyId) - backpack(player), 0, amount)
	player:SetAttribute(PlayerAttr.Backpack, backpack(player) + fits)
	return fits
end

local function objective(): string
	if state == States.Won then
		return "Ontsnapt!"
	elseif state == States.Lost then
		return "Niemand is ontsnapt"
	elseif boatLeavesAt > 0 then
		return "De boot is er: stap in!"
	elseif extractionEndsAt > 0 then
		return "Houd stand tot de boot er is"
	end
	return "Zoek schroot en roep de boot bij de vuurpijl"
end

local function publish()
	ReplicatedStorage:SetAttribute(Attr.MatchState, state)
	ReplicatedStorage:SetAttribute(Attr.Objective, objective())
	ReplicatedStorage:SetAttribute(Attr.MatchKills, kills)
	ReplicatedStorage:SetAttribute(Attr.MatchCoins, coinsEarned)
	ReplicatedStorage:SetAttribute(Attr.DifficultyId, difficultyId)
	ReplicatedStorage:SetAttribute(Attr.ExpeditionArea, areaId)
	ReplicatedStorage:SetAttribute(Attr.ExpeditionAreaName, area.displayName)
	ReplicatedStorage:SetAttribute(Attr.ExtractionEndsAt, extractionEndsAt)
	ReplicatedStorage:SetAttribute(Attr.BoatLeavesAt, boatLeavesAt)
end

local function mapChild(path: { string }): Instance?
	local current: Instance? = map
	for _, name in path do
		current = current and current:FindFirstChild(name)
	end
	return current
end

local function pointsIn(folder: Instance?): { Vector3 }
	local points: { Vector3 } = {}
	if folder then
		for _, part in folder:GetChildren() do
			if part:IsA("BasePart") then
				table.insert(points, part.Position)
			end
		end
	end
	return points
end

-- Positions of everyone still in the run and standing.
local function playerPositions(): { Vector3 }
	local positions: { Vector3 } = {}
	for _, player in Players:GetPlayers() do
		local root = EnemyAI.playerBody(player)
		if root and result(player) == "" then
			table.insert(positions, root.Position)
		end
	end
	return positions
end

local function nearestPlayerDistance(point: Vector3, positions: { Vector3 }): number
	local best = math.huge
	for _, position in positions do
		best = math.min(best, (position - point).Magnitude)
	end
	return best
end

-- The spawn point at least `minDistance` from every player, closest to `target` (or to a player).
local function pickSpawn(points: { Vector3 }, minDistance: number, target: Vector3?): Vector3?
	local positions = playerPositions()
	local best: Vector3? = nil
	local bestScore = math.huge
	for _, point in points do
		local distance = nearestPlayerDistance(point, positions)
		if distance >= minDistance then
			local score = if target then (point - target).Magnitude else distance
			if score < bestScore then
				best, bestScore = point, score
			end
		end
	end
	return best or (if #points > 0 then points[random:NextInteger(1, #points)] else nil)
end

local function pickRole(): string
	local total = 0
	for _, weight in area.roleWeights do
		total += weight
	end
	local roll = random:NextNumber(0, total)
	for roleId, weight in area.roleWeights do
		roll -= weight
		if roll <= 0 then
			return roleId
		end
	end
	return "Walker"
end

-- A group of `size` enemies around a point, one after another.
local function spawnGroup(point: Vector3, size: number)
	local match = matchToken
	task.spawn(function()
		for _ = 1, size do
			if matchToken ~= match or state ~= States.Playing then
				return
			end
			local offset = Vector3.new(random:NextNumber(-SPAWN_JITTER, SPAWN_JITTER), 0, random:NextNumber(-SPAWN_JITTER, SPAWN_JITTER))
			EnemyService.spawn(pickRole(), point + offset)
			task.wait(0.4)
		end
	end)
end

local function checkEnd()
	if state ~= States.Playing then
		return
	end
	local anyEscaped = false
	for _, player in Players:GetPlayers() do
		local value = result(player)
		if value == "" then
			return
		end
		anyEscaped = anyEscaped or value == EXTRACTED
	end
	state = if anyEscaped then States.Won else States.Lost
	matchToken += 1
	extractionEndsAt, boatLeavesAt = 0, 0
	EnemyService.clear()
	PotionService.finish()
	publish()
end

-- Ends a player's run: saves their scrap (all of it when they got away, part when they fell).
local function finishRun(player: Player, how: string)
	if result(player) ~= "" or state ~= States.Playing then
		return
	end
	local carried = backpack(player)
	local saved = PotionService.scrap(player, if how == EXTRACTED then carried else math.floor(carried * Expeditions.deathKeep))
	DownedService.reset(player)
	player:SetAttribute(PlayerAttr.RunResult, how)
	player:SetAttribute(PlayerAttr.RunScrap, saved)
	player:SetAttribute(PlayerAttr.Untargetable, true)
	DataService.bringScrapHome(player, saved)
	QuestProgressService.count(player, "ScrapSaved", saved)
	local lines: { string } = {}
	if how == EXTRACTED then
		lines = DataService.markExpeditionCleared(player, areaId, difficultyId)
		QuestProgressService.count(player, "Escape", 1)
		if carried >= Expeditions.capacity(areaId, difficultyId) then
			QuestProgressService.count(player, "EscapeFull", 1)
		end
	end
	player:SetAttribute(PlayerAttr.MatchUnlocks, table.concat(lines, "\n"))
	checkEnd()
end

local function onSearch(player: Player, part: BasePart, prompt: ProximityPrompt)
	if state ~= States.Playing or result(player) ~= "" or player:GetAttribute(PlayerAttr.Downed) == true or not prompt.Enabled then
		return
	end
	local kind = Expeditions.loot[part.Name]
	if not kind then
		return
	end
	if backpack(player) >= Expeditions.capacity(areaId, difficultyId) then
		toast(player, "Je rugzak is vol: roep de boot!", Kinds.Bad) -- the pile stays for someone else
		return
	end
	prompt.Enabled = false
	part.Color = part.Color:Lerp(Color3.new(0, 0, 0), 0.5)
	part:SetAttribute("Searched", true) -- ExpeditionMapModelsController shows the emptied model
	local amount = math.max(1, math.floor(random:NextInteger(kind.min, kind.max) * Expeditions.scaling(areaId, difficultyId).scrap + 0.5))
	local fitted = addToBackpack(player, amount)
	WorldSound.play("Rummage", part.Position)
	QuestProgressService.count(player, "Search", 1)
	if fitted < amount then
		toast(player, `+{fitted} schroot ({kind.displayName}), je rugzak is vol: roep de boot!`, Kinds.Good)
	else
		toast(player, `+{amount} schroot ({kind.displayName})`, Kinds.Good)
	end
	if random:NextNumber() < Expeditions.noiseChance then
		local point = pickSpawn(pointsIn(mapChild({ "Spawns" })), NOISE_MIN_DISTANCE, part.Position)
		if point then
			spawnGroup(point, Expeditions.noiseGroupSize)
		end
	end
end

local function hornAt(where: Instance, pitch: number?)
	if where:IsA("Model") then
		WorldSound.play("BoatHorn", where:GetPivot().Position, pitch)
	elseif where:IsA("BasePart") then
		WorldSound.play("BoatHorn", where.Position, pitch)
	end
end

-- The boat arrives at the end of the countdown and waits; then it leaves again.
local function runExtraction()
	local match = matchToken
	extractionEndsAt = now() + Expeditions.extractionTime
	if beaconPrompt then
		beaconPrompt.Enabled = false
	end
	publish()
	task.spawn(function()
		local points = pointsIn(mapChild({ "Extraction", "Spawns" }))
		if #points == 0 then
			points = pointsIn(mapChild({ "Spawns" }))
		end
		local beacon = mapChild({ "Extraction", "Beacon" })
		local target = if beacon and beacon:IsA("BasePart") then beacon.Position else nil
		while matchToken == match and now() < extractionEndsAt do
			local point = pickSpawn(points, NOISE_MIN_DISTANCE, target)
			if point then
				spawnGroup(point, Expeditions.extractionGroupSize)
			end
			task.wait(Expeditions.extractionGroupInterval)
		end
		if matchToken ~= match then
			return
		end
		extractionEndsAt = 0
		boatLeavesAt = now() + Expeditions.boatWait
		local extraction = mapChild({ "Extraction" })
		if boat and extraction then
			boat.Parent = extraction
			hornAt(boat)
		end
		publish()
		task.wait(Expeditions.boatWait)
		if matchToken ~= match then
			return
		end
		boatLeavesAt = 0
		if boat then
			hornAt(boat, 0.85)
			boat.Parent = nil
		end
		if beaconPrompt then
			beaconPrompt.Enabled = true
		end
		publish()
	end)
end

local function insideZone(position: Vector3): boolean
	local zone = mapChild({ "Extraction", "Zone" })
	if not zone or not zone:IsA("BasePart") then
		return false
	end
	local relative = zone.CFrame:PointToObjectSpace(position)
	local half = zone.Size / 2
	return math.abs(relative.X) <= half.X and math.abs(relative.Y) <= half.Y and math.abs(relative.Z) <= half.Z
end

local function checkBoat()
	if state ~= States.Playing or boatLeavesAt == 0 then
		return
	end
	for _, player in Players:GetPlayers() do
		local root = EnemyAI.playerBody(player)
		if root and result(player) == "" and insideZone(root.Position) then
			finishRun(player, EXTRACTED)
			toast(player, `Je bent ontsnapt met {player:GetAttribute(PlayerAttr.RunScrap)} schroot!`, Kinds.Good)
		end
	end
end

local function addPrompt(part: BasePart, action: string, objectText: string, hold: number): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = objectText
	prompt.HoldDuration = hold
	prompt.MaxActivationDistance = Expeditions.promptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	return prompt
end

-- A fresh copy of the area's map, with the prompts.
local function loadMap()
	local old = workspace:FindFirstChild("Map")
	if old then
		old:Destroy()
	end
	map, boat, beaconPrompt = nil, nil, nil
	local source = area.map and ServerStorage:WaitForChild("ExpeditionMaps"):FindFirstChild(area.map)
	if not source then
		warn(`[ExpeditionMatchService] No map for {areaId}: add ServerStorage.ExpeditionMaps.{area.map}`)
		return
	end
	local newMap = source:Clone() :: Model
	newMap.Name = "Map"
	newMap.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- the voxel models need every marker
	newMap.Parent = workspace
	map = newMap
	EnemyAI.setGround({ newMap, workspace.Terrain })

	local loot = newMap:FindFirstChild("Loot")
	if loot then
		for _, part in loot:GetDescendants() do
			local kind = Expeditions.loot[part.Name]
			if kind and part:IsA("BasePart") then
				local prompt = addPrompt(part, "Doorzoeken", kind.displayName, Expeditions.searchTime)
				prompt.Name = "SearchPrompt"
				prompt.Triggered:Connect(function(player: Player)
					onSearch(player, part, prompt)
				end)
			end
		end
	end

	local found = mapChild({ "Extraction", "Boat" })
	if found then
		boat = found
		found.Parent = nil
	end
	local beacon = mapChild({ "Extraction", "Beacon" })
	if beacon and beacon:IsA("BasePart") then
		local prompt = addPrompt(beacon, "Boot roepen", "Vuurpijl", 1)
		prompt.Name = "CallPrompt"
		prompt.Triggered:Connect(function(player: Player)
			if state == States.Playing and result(player) == "" and extractionEndsAt == 0 and boatLeavesAt == 0 then
				Remotes.get("StoryText"):FireAllClients(`{player.DisplayName} schiet de vuurpijl af. Houd stand tot de boot er is!`)
				runExtraction() -- the rocket: expedition/client/SignalRocketController
			end
		end)
		beaconPrompt = prompt
	end
end

local function startCFrame(): CFrame?
	local spawnPart = mapChild({ "StartSpawn" })
	return if spawnPart and spawnPart:IsA("BasePart") then spawnPart.CFrame + Vector3.new(0, SPAWN_HEIGHT, 0) else nil
end

local function resetPlayer(player: Player)
	player:SetAttribute(PlayerAttr.Backpack, 0)
	player:SetAttribute(PlayerAttr.RunResult, "")
	player:SetAttribute(PlayerAttr.RunScrap, 0)
	player:SetAttribute(PlayerAttr.Untargetable, false)
	player:SetAttribute(PlayerAttr.Downed, false)
	player:SetAttribute(PlayerAttr.MatchUnlocks, "")
end

-- Starts the run from the beginning: new map, no enemies, everyone at the start.
local function startMatch()
	matchToken += 1
	EnemyService.clear()
	kills, coinsEarned = 0, 0
	extractionEndsAt, boatLeavesAt = 0, 0
	state = States.Playing
	PotionService.start()
	loadMap()
	for _, player in Players:GetPlayers() do
		resetPlayer(player)
		task.spawn(function()
			player:LoadCharacterAsync()
		end)
	end
	publish()

	-- The boss guards the best loot (Map.Boss.Spawn) and stays there.
	local bossSpawn = mapChild({ "Boss", "Spawn" })
	if area.boss and bossSpawn and bossSpawn:IsA("BasePart") then
		local match = matchToken
		task.spawn(function()
			EnemyModels.waitFor("Boss", Expeditions.bossModelWait) -- else he stays a grey placeholder
			if matchToken == match and state == States.Playing then
				EnemyService.spawn("Boss", bossSpawn.Position)
			end
		end)
	end

	-- Roaming groups, out of sight of the players.
	local match = matchToken
	task.spawn(function()
		while matchToken == match do
			task.wait(area.groupInterval)
			if matchToken ~= match or state ~= States.Playing then
				return
			end
			if EnemyService.count() < area.maxAlive then
				local point = pickSpawn(pointsIn(mapChild({ "Spawns" })), Expeditions.spawnMinDistance, nil)
				if point then
					spawnGroup(point, area.groupSize)
				end
			end
		end
	end)
end

local function applyArea(newAreaId: string, newDifficultyId: string)
	local index = Expeditions.index(newAreaId) or 1
	areaId = Expeditions.order[index]
	area = Expeditions.list[index]
	difficultyId = newDifficultyId
	local names = table.clone(area.names)
	if area.boss then
		names.Boss = area.boss.name
	end
	BossRole.setBossId(if area.boss then area.boss.id else nil)
	local scaling = Expeditions.scaling(areaId, difficultyId)
	EnemyService.configure(names, Difficulty.default, { health = scaling.health, damage = scaling.damage, coins = scaling.coins })
	EnemyModels.setModels(area.models)
	EnemyModels.load()
	publish()
	if started then
		startMatch()
	end
end

-- The first player's teleport data, if they may play that area; otherwise the first area. A
-- difficulty they have not opened becomes Normal.
local function applyTeleportChoice(player: Player)
	local data = player:GetJoinData().TeleportData :: any -- passes through the client: checked below
	EnemyService.setExpectedPlayers(TeleportUtil.partySize(data))
	local requested = if typeof(data) == "table" and typeof(data.areaId) == "string" then data.areaId else Expeditions.order[1]
	while player.Parent == Players and not DataService.isLoaded(player) do
		task.wait(0.1)
	end
	local cleared, upgrades = DataService.getExpeditionCleared(player), DataService.getUpgradesBought(player)
	local newAreaId = if ExpeditionProgress.lockReason(requested, cleared, upgrades) == nil then requested else Expeditions.order[1]
	local newDifficulty = Difficulty.default
	if typeof(data) == "table" and typeof(data.difficultyId) == "string" and newAreaId == requested then
		if ExpeditionProgress.difficultyLock(newAreaId, data.difficultyId, cleared, DataService.getExpeditionModes(player), upgrades) == nil then
			newDifficulty = data.difficultyId
		end
	end
	if newAreaId ~= areaId or newDifficulty ~= difficultyId then
		applyArea(newAreaId, newDifficulty)
	end
end

local function onCharacterAdded(player: Player, character: Model)
	local spawnAt = startCFrame()
	if spawnAt then
		task.defer(function()
			character:PivotTo(spawnAt)
		end)
	end
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.Died:Connect(function()
		if player.Character == character then -- not an old body replaced by a restart
			finishRun(player, OUT)
		end
	end)
end

local function onPlayerAdded(player: Player)
	resetPlayer(player)
	player.CharacterAdded:Connect(function(character: Model)
		onCharacterAdded(player, character)
	end)
	if not chosen then
		chosen = true
		applyTeleportChoice(player)
	end
	if state == States.Playing and player.Parent == Players and not player.Character then
		player:LoadCharacterAsync()
	end
end

local function onEnemyKilled(_model: Model, roleId: string, killer: Player?, coins: number)
	if killer then
		QuestProgressService.count(killer, "KillExpedition", 1)
	end
	kills += 1
	coinsEarned += coins
	if roleId == "Boss" and area.boss and state == States.Playing then
		-- A big pile of scrap for everyone still in the run.
		local amount = Expeditions.bossScrap(area.boss, difficultyId)
		for _, player in Players:GetPlayers() do
			if result(player) == "" then
				addToBackpack(player, amount)
				QuestProgressService.count(player, "ExpeditionBoss", 1)
			end
		end
		Remotes.get("StoryText"):FireAllClients(`{area.boss.name} is verslagen! Iedereen krijgt {amount} schroot in zijn rugzak.`)
	end
	publish()
end

function ExpeditionMatchService:Init()
	Players.CharacterAutoLoads = false -- nobody respawns during a run
	EnemyAI.setHuntRange(Expeditions.huntRange)
	EnemyService.setGoal(nil)
	local startArea, startDifficulty = Expeditions.order[1], Difficulty.default
	if RunService:IsStudio() then
		local index = Expeditions.index(Studio.expeditionArea)
		startArea = if index and Expeditions.list[index].map then Studio.expeditionArea else startArea
		startDifficulty = if Difficulty.expedition[Studio.expeditionDifficulty] then Studio.expeditionDifficulty else startDifficulty
		chosen = true
	end
	applyArea(startArea, startDifficulty)
end

function ExpeditionMatchService:Start()
	EnemyService.Killed.Event:Connect(onEnemyKilled)
	Remotes.get("RestartMatch").OnServerEvent:Connect(function()
		if state == States.Won or state == States.Lost then
			startMatch()
		end
	end)
	-- Whoever is done (got away or out) may go home on their own; the others play on.
	Remotes.get("ReturnToLobby").OnServerEvent:Connect(function(player: Player)
		if result(player) ~= "" and os.clock() - (lastReturn[player] or -math.huge) > Places.returnCooldown then
			lastReturn[player] = os.clock()
			TeleportUtil.teleport({ player }, Places.lobbyPlaceId, Places.islandName)
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastReturn[player] = nil
		task.defer(checkEnd)
	end)

	started = true
	startMatch()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		if elapsed >= CHECK_INTERVAL then
			elapsed = 0
			checkBoat()
		end
	end)
end

return ExpeditionMatchService
