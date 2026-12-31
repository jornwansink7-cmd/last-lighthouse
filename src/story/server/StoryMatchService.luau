--!strict
-- Runs a Story match (Config/StoryStages):
--   * The stage and difficulty (Difficulty.story) come from the first player's teleport data (the lobby's story menu), checked
--     against their progress (shared/StoryProgress); otherwise stage 1. In Studio: Studio.storyStage and storyDifficulty.
--   * The stage's map is cloned from ServerStorage.StoryMaps into Workspace as "Map". Players start
--     at Map.StartSpawn. Enemies get the stage's names and StoryStages.scaling, and hunt players.
--   * Walking into a zone (Map.Zones.<zone>.Trigger) sends that zone's group of enemies.
--   * StoryObjectives runs the stage's `steps` (Config/StorySearch) one after another; the last one
--     gives the clue.
--   * In Studio, Studio.storySearchTest loads the test map with every way of searching.
--   * Stage 15: the last step frees the survivors (Search/Rescue, SurvivorService); on the way back
--     (when everyone saved them before, zombies wait in the cells: `replay`)
--     `escort` groups come from Map.Escort, and the boat waits until every survivor is beside it.
--   * With the clue, the boat's "Wegvaren" prompt wins the stage (saved for everyone).
--   * Everyone dead at the same time = lost. Players do not respawn during a match, except once each
--     with the shop product StandUp (StandUpService).
-- The HUD reads MatchState, Objective, StoryStage(Name), MatchKills and MatchCoins.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local Places = require(ReplicatedStorage.Shared.Config.Places)
local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local Survivors = require(ReplicatedStorage.Shared.Config.Survivors)
local Studio = require(ReplicatedStorage.Shared.Config.Studio)
local GameState = require(ReplicatedStorage.Shared.GameState)
local CoinUtil = require(ReplicatedStorage.Shared.CoinUtil)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ChestUtil = require(ReplicatedStorage.Shared.ChestUtil)
local StoryProgress = require(ReplicatedStorage.Shared.StoryProgress)
local DataService = require(script.Parent.Common.DataService)
local TeleportUtil = require(script.Parent.Common.TeleportUtil)
local EnemyAI = require(script.Parent.Match.EnemyAI)
local EnemyService = require(script.Parent.Match.EnemyService)
local PotionService = require(script.Parent.Match.PotionService)
local QuestProgressService = require(script.Parent.Match.QuestProgressService)
local EnemyModels = require(script.Parent.Match.EnemyModels)
local BossRole = require(script.Parent.Match.Roles.Boss)
local CombatService = require(script.Parent.Match.CombatService)
local StandUpService = require(script.Parent.StandUpService)
local SurvivorService = require(script.Parent.SurvivorService)
local StoryObjectives = require(script.Parent.StoryObjectives)
local MapLift = require(script.Parent.MapLift)
local WorldSound = require(script.Parent.Match.WorldSound)

local Attr = GameState.Attributes
local PlayerAttr = GameState.PlayerAttributes
local States = GameState.MatchStates
local Kinds = GameState.AnnouncementKinds

local ZONE_CHECK_INTERVAL = 0.2 -- seconds between checks whether a player walked into a zone
local ROOM_CHECK_INTERVAL = 0.5 -- seconds to wait when the enemy limit is reached
local SPAWN_JITTER = 4 -- studs around a spawn point
local SPAWN_HEIGHT = 3 -- studs above the start spawn where characters appear

local StoryMatchService = {}

local stage = 1
local difficultyId = Difficulty.default
local config: StoryStages.StageConfig = StoryStages.list[1]
local chosen = false -- the first player's choice was applied
local started = false
local state = States.Waiting
local returnedAt = -math.huge -- when the party was last sent back to the lobby (one teleport at a time)
local matchToken = 0
local map: Model? = nil
local kills, coinsEarned = 0, 0
local triggered: { [string]: boolean } = {}
local calmOver = false -- the first enemies may come (waitForCalm)
local zoneLeft: { [string]: number } = {} -- encounter zone -> its enemies still alive (missing = not come yet)
local objectives: StoryObjectives.Runner? = nil -- the steps of the stage
local enemyEncounter: { [Model]: StoryStages.Encounter } = {}
local clueFound = false
local boatPrompt: ProximityPrompt? = nil
local random = Random.new()

local function toast(player: Player, text: string, kind: string)
	Remotes.get("Toast"):FireClient(player, text, kind)
end

local function storyText(text: string)
	Remotes.get("StoryText"):FireAllClients(text)
end

-- Everyone here has saved the survivors before: they sit at home by the campfire.
local function isReplay(): boolean
	local players = Players:GetPlayers()
	for _, player in players do
		if player:GetAttribute(PlayerAttr.SurvivorsRescued) ~= true then
			return false
		end
	end
	return config.replay ~= nil and #players > 0
end

local function objective(): string
	if state == States.Won then
		return "Stage gehaald!"
	elseif state == States.Lost then
		return "Iedereen is gevallen"
	elseif clueFound then
		local fallen = if config.rescue then SurvivorService.fallen() else nil
		if fallen then
			return `Help {fallen} overeind`
		end
		return if config.rescue and SurvivorService.any() then "Breng de overlevenden naar de boot" else "Terug naar de boot"
	end
	return if objectives then objectives.text() else ""
end

local function publish()
	ReplicatedStorage:SetAttribute(Attr.MatchState, state)
	ReplicatedStorage:SetAttribute(Attr.Objective, objective())
	ReplicatedStorage:SetAttribute(Attr.MatchKills, kills)
	ReplicatedStorage:SetAttribute(Attr.MatchCoins, coinsEarned)
	ReplicatedStorage:SetAttribute(Attr.StoryStage, stage)
	ReplicatedStorage:SetAttribute(Attr.StoryStageName, config.displayName)
	ReplicatedStorage:SetAttribute(Attr.DifficultyId, difficultyId)
	ReplicatedStorage:SetAttribute(Attr.DifficultyName, Difficulty.list[difficultyId].displayName)
end

local function startCFrame(): CFrame?
	local spawnPart = map and map:FindFirstChild("StartSpawn")
	return if spawnPart and spawnPart:IsA("BasePart") then spawnPart.CFrame + Vector3.new(0, SPAWN_HEIGHT, 0) else nil
end

local function isAlive(player: Player): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

-- Stage end: saves a win for everyone and tells each player what it unlocked.
local function endMatch(result: string)
	if state ~= States.Playing then
		return
	end
	state = result
	matchToken += 1
	StandUpService.reset()
	if objectives then
		objectives.stop()
		objectives = nil
	end
	EnemyService.clear()
	table.clear(enemyEncounter)
	if boatPrompt then
		boatPrompt.Enabled = false
	end
	if result == States.Won then
		for _, player in Players:GetPlayers() do
			local first = StoryProgress.isFirstWin(DataService.getStoryStageCleared(player), DataService.getStoryModes(player), stage, difficultyId)
			local unlocked = DataService.markStoryStageCleared(player, stage, difficultyId)
			-- The chest of this stage, every time it is won; it waits at the smithy on the island.
			local chestDifficulty, chests = PotionService.chest(player, difficultyId, ChestUtil.clearReward(stage, first))
			DataService.addChests(player, stage, chestDifficulty, chests)
			player:SetAttribute(PlayerAttr.MatchChest, ChestUtil.encodeReward({ stage = stage, difficultyId = chestDifficulty, count = chests }))
			player:SetAttribute(PlayerAttr.MatchUnlocks, table.concat(unlocked, "\n"))
		end
		QuestProgressService.countAll("StoryWin")
		if config.bossId then
			QuestProgressService.countAll("StoryBossWin")
		end
	end
	PotionService.finish()
	publish()
end

local function checkAllDead()
	if state ~= States.Playing then
		return
	end
	for _, player in Players:GetPlayers() do
		if isAlive(player) or StandUpService.isStandingUp(player) then
			StandUpService.stopClock()
			return
		end
	end
	if not StandUpService.holdMatch() then
		endMatch(States.Lost)
	end
end

-- Sends a group from the points, a little apart, waiting when the enemy limit is full.
local function runGroup(enemies: { [string]: number }, points: { Vector3 }, encounter: StoryStages.Encounter?): number
	local queue: { string } = {}
	for roleId, count in enemies do
		local crowd = if StoryStages.crowd.roles[roleId] then StoryStages.crowd.factor else 1
		for _ = 1, math.floor(count * crowd + 0.5) do
			table.insert(queue, roleId)
		end
	end
	local total = #queue
	local match = matchToken
	task.spawn(function()
		while #queue > 0 and matchToken == match do
			local point = points[random:NextInteger(1, #points)]
			local offset = Vector3.new(random:NextNumber(-SPAWN_JITTER, SPAWN_JITTER), 0, random:NextNumber(-SPAWN_JITTER, SPAWN_JITTER))
			local model = EnemyService.spawn(queue[1], point + offset)
			if model then
				table.remove(queue, 1)
				if encounter then
					enemyEncounter[model] = encounter
				end
				task.wait(StoryStages.spawnInterval)
			else
				task.wait(ROOM_CHECK_INTERVAL)
			end
		end
	end)
	return total
end

-- Waits until the calm at the start is over (StoryStages.startCalm): nobody gets attacked while their
-- game is still loading or while they read what to do.
local function waitForCalm()
	local match = matchToken
	local arrivedAt: number? = nil
	while matchToken == match and not calmOver do
		local start = startCFrame()
		for _, player in Players:GetPlayers() do
			local root = isAlive(player) and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") and start then
				local distance = (root.Position - start.Position).Magnitude
				if arrivedAt == nil and distance < StoryStages.startCalm.distance then
					arrivedAt = os.clock()
				elseif arrivedAt and distance > StoryStages.startCalm.distance then
					calmOver = true
				end
			end
		end
		if arrivedAt and os.clock() - arrivedAt > StoryStages.startCalm.time then
			calmOver = true
		end
		task.wait(0.25)
	end
end

-- Sends one zone's group from its spawn points.
local function runEncounter(encounter: StoryStages.Encounter, zone: Instance)
	local points: { Vector3 } = {}
	local spawns = zone:FindFirstChild("Spawns")
	if spawns then
		for _, part in spawns:GetChildren() do
			if part:IsA("BasePart") then
				table.insert(points, part.Position)
			end
		end
	end
	if #points == 0 then
		warn(`[StoryMatchService] Map.Zones.{encounter.zone} has no Spawns`)
		return
	end
	zoneLeft[encounter.zone] = runGroup(encounter.enemies, points, encounter)
end

-- On the way back to the boat (stage 15) more groups come from the points in Map.Escort.
local function startEscort(escort: StoryStages.Escort)
	local points: { Vector3 } = {}
	local spawns = map and map:FindFirstChild("Escort")
	if spawns then
		for _, part in spawns:GetChildren() do
			if part:IsA("BasePart") then
				table.insert(points, part.Position)
			end
		end
	end
	if #points == 0 then
		return
	end
	local match = matchToken
	task.spawn(function()
		for _ = 1, escort.groups do
			task.wait(escort.interval)
			if matchToken ~= match or state ~= States.Playing then
				return
			end
			runGroup(escort.enemies, points, nil)
		end
	end)
end

-- Spawn points of the zones between the players and the boat: not too close to anyone, closest first.
-- Empty when everyone is at the boat or nobody is alive.
local function wayBackPoints(boatPosition: Vector3): { Vector3 }
	local settings = StoryStages.wayBack
	local bodies: { Vector3 } = {}
	local furthest = 0
	for _, player in Players:GetPlayers() do
		local root = EnemyAI.playerBody(player)
		if root then
			table.insert(bodies, root.Position)
			furthest = math.max(furthest, (root.Position - boatPosition).Magnitude)
		end
	end
	local zones = map and map:FindFirstChild("Zones")
	if #bodies == 0 or furthest < settings.boatDistance or not zones then
		return {}
	end
	local found: { { position: Vector3, order: number } } = {}
	for _, part in zones:GetDescendants() do
		if part:IsA("BasePart") and part.Parent and part.Parent.Name == "Spawns" then
			local nearest = math.huge
			for _, body in bodies do
				nearest = math.min(nearest, (body - part.Position).Magnitude)
			end
			if nearest >= settings.near and nearest <= settings.far then
				-- Behind the players counts too, but only when there is nothing on their way.
				local behind = (part.Position - boatPosition).Magnitude > furthest
				table.insert(found, { position = part.Position, order = nearest + if behind then settings.far else 0 })
			end
		end
	end
	table.sort(found, function(a, b)
		return a.order < b.order
	end)
	local points: { Vector3 } = {}
	for index = 1, math.min(#found, settings.points) do
		table.insert(points, found[index].position)
	end
	return points
end

-- Every stage without its own escort: a few small groups while the players run back to the boat.
local function startWayBack()
	local settings = StoryStages.wayBack
	local hull = boatPrompt and boatPrompt.Parent
	if not hull or not hull:IsA("BasePart") then
		return
	end
	local names: { [string]: string } = config.names or {}
	local enemies: { [string]: number } = { Walker = settings.walkers }
	for _, roleId in settings.extraRoles do
		if names[roleId] then
			enemies[roleId] = 1
			break
		end
	end
	local match = matchToken
	task.spawn(function()
		task.wait(settings.firstAfter)
		for _ = 1, settings.groups do
			if matchToken ~= match or state ~= States.Playing then
				return
			end
			local points = wayBackPoints(hull.Position)
			if #points > 0 then
				runGroup(enemies, points, nil)
			end
			task.wait(settings.interval)
		end
	end)
end

-- The stage's clue is found: show it, open the boat.
local function clueReached()
	clueFound = true
	local replay = if config.rescue and not SurvivorService.any() then config.replay else nil
	storyText(if replay then replay.clueText else config.clueText or config.clue or "Je vindt een aanwijzing")
	if config.escort then
		startEscort(config.escort)
	else
		startWayBack()
	end
	if boatPrompt then
		boatPrompt.Enabled = true
	end
	publish()
end

local function startObjectives()
	local steps = config.steps
	if not steps or not map then
		return
	end
	local match = matchToken
	objectives = StoryObjectives.start(map, steps, {
		say = storyText,
		toast = toast,
		sound = function(name: string, position: Vector3)
			WorldSound.play(name, position)
		end,
		spawn = function(enemies: { [string]: number }, points: { Vector3 })
			task.spawn(function()
				waitForCalm()
				if matchToken == match then
					runGroup(enemies, points, nil)
				end
			end)
		end,
		hold = function(roleId: string, position: Vector3, facing: Vector3): Model?
			return EnemyService.spawn(roleId, position, facing)
		end,
		release = EnemyService.release,
		replay = isReplay,
		zoneLeft = function(zone: string): number
			return zoneLeft[zone] or -1
		end,
		reward = function(amount: number)
			local coins = CoinUtil.scaled(amount, StoryStages.scaling(stage, difficultyId).coins)
			for _, player in Players:GetPlayers() do
				DataService.addCoins(player, coins)
			end
			coinsEarned += coins
			storyText((string.gsub(StoryStages.coinsText, "{coins}", NumberFormat.short(coins))))
		end,
		changed = publish,
		finished = function()
			if matchToken == match and state == States.Playing then
				clueReached()
			end
		end,
	})
end

-- True when a living player stands inside the box part.
local function playerInside(box: BasePart): boolean
	for _, player in Players:GetPlayers() do
		local root = EnemyAI.playerBody(player)
		if root then
			local relative = box.CFrame:PointToObjectSpace(root.Position)
			local half = box.Size / 2
			if math.abs(relative.X) <= half.X and math.abs(relative.Y) <= half.Y and math.abs(relative.Z) <= half.Z then
				return true
			end
		end
	end
	return false
end

local function checkZones()
	local zones = map and map:FindFirstChild("Zones")
	if state ~= States.Playing or not zones then
		return
	end
	local encounters: { StoryStages.Encounter } = config.encounters or {}
	for _, encounter in encounters do
		if not triggered[encounter.zone] then
			local zone = zones:FindFirstChild(encounter.zone)
			local trigger = zone and zone:FindFirstChild("Trigger")
			if zone and trigger and trigger:IsA("BasePart") and playerInside(trigger) then
				triggered[encounter.zone] = true
				runEncounter(encounter, zone)
			end
		end
	end
end

-- A fresh copy of the stage's map, with the boat's prompt.
local function loadMap()
	local old = workspace:FindFirstChild("Map")
	if old then
		old:Destroy()
	end
	map = nil
	boatPrompt = nil
	local source = config.map and ServerStorage:WaitForChild("StoryMaps"):FindFirstChild(config.map)
	if not source then
		warn(`[StoryMatchService] No map for stage {stage}: add ServerStorage.StoryMaps.{config.map}`)
		return
	end
	local newMap = source:Clone() :: Model
	newMap.Name = "Map"
	newMap:SetAttribute("MapId", source.Name) -- story/client/StoryMapModelsController dresses it by this name
	-- The whole map at once: a voxel model laid over a marker that streams out and back in would
	-- leave its block visible.
	newMap.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	newMap.Parent = workspace
	map = newMap
	-- Players start at Map.StartSpawn: the place's own spawn tile would lie visibly on low maps.
	for _, child in workspace:GetChildren() do
		if child:IsA("SpawnLocation") then
			child.Transparency = 1
			child.CanCollide = false
			child.CanQuery = false
			for _, decal in child:GetChildren() do
				if decal:IsA("Decal") then
					decal.Transparency = 1
				end
			end
		end
	end
	EnemyAI.setGround({ newMap, workspace.Terrain })
	MapLift.attach(newMap)

	local boat = newMap:FindFirstChild("Boat")
	local hull = boat and boat:FindFirstChild(StoryStages.boatPartName)
	if hull and hull:IsA("BasePart") then
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "SailPrompt"
		prompt.ActionText = "Wegvaren"
		prompt.ObjectText = "Boot"
		prompt.MaxActivationDistance = StoryStages.promptDistance
		prompt.RequiresLineOfSight = false
		prompt.Enabled = false
		prompt.Parent = hull
		prompt.Triggered:Connect(function(player: Player)
			if not clueFound then
				return
			end
			if config.rescue then
				local missing = SurvivorService.missing(hull.Position, Survivors.boatRadius)
				if #missing > 0 then
					toast(player, (string.gsub(Survivors.missingText, "{names}", table.concat(missing, ", "))), Kinds.Bad)
					return
				end
			end
			endMatch(States.Won)
		end)
		boatPrompt = prompt
	end
end

-- What a player reads on arrival. Sent when their character comes (a match may start before anyone
-- has joined; not for somebody who stands up again, so everyone gets it once per match).
local function greet(player: Player)
	local intro = if objectives then objectives.intro() else nil
	local replay = if isReplay() then config.replay else nil
	for _, line in { if replay then replay.arrival else config.arrival or "", intro or "" } do
		if line ~= "" then
			Remotes.get("StoryText"):FireClient(player, line)
		end
	end
end

-- The tutorial lines of the stage, one after another.
local function playTutorial()
	local lines = config.tutorial
	if not lines then
		return
	end
	local match = matchToken
	task.spawn(function()
		for _, line in lines do
			task.wait(StoryStages.tutorialInterval)
			if matchToken ~= match or state ~= States.Playing then
				return
			end
			storyText(line)
		end
	end)
end

-- Starts the stage from the beginning: new map, no enemies, everyone back at the boat.
local function startMatch()
	matchToken += 1
	StandUpService.reset()
	if objectives then
		objectives.stop()
		objectives = nil
	end
	EnemyService.clear()
	SurvivorService.clear()
	table.clear(enemyEncounter)
	table.clear(triggered)
	table.clear(zoneLeft)
	clueFound = false
	calmOver = false
	kills, coinsEarned = 0, 0
	state = States.Playing
	PotionService.start()
	loadMap()
	startObjectives()
	for _, player in Players:GetPlayers() do
		player:SetAttribute(PlayerAttr.MatchUnlocks, "")
		player:SetAttribute(PlayerAttr.MatchChest, "")
		player:SetAttribute(PlayerAttr.Untargetable, false)
		task.spawn(function()
			player:LoadCharacterAsync()
		end)
	end
	publish()
	playTutorial()
end

-- Enemy names and strength of a stage; the boss (stages 5, 10, 15) is called after the stage's boss
-- and uses its attacks (Config/Bosses).
local function configureEnemies(stageNumber: number, stageConfig: StoryStages.StageConfig)
	local names = table.clone(stageConfig.names or {})
	if stageConfig.bossName then
		names.Boss = stageConfig.bossName
	end
	EnemyService.configure(names, Difficulty.default, StoryStages.scaling(stageNumber, difficultyId))
	BossRole.setBossId(stageConfig.bossId)
	EnemyModels.setModels(stageConfig.models)
	EnemyModels.load()
end

-- Sets the stage: enemy names and strength, attributes for the HUD and LightingService.
local function apply(newStage: number, newDifficultyId: string)
	stage, difficultyId = newStage, newDifficultyId
	config = StoryStages.list[newStage]
	configureEnemies(newStage, config)
	publish()
	if started then
		startMatch()
	end
end

-- The first player's teleport data, if they may play that stage; otherwise stage 1. A
-- difficulty they have not opened becomes Normal.
local function applyTeleportChoice(player: Player)
	local data = player:GetJoinData().TeleportData :: any -- passes through the client: checked below
	EnemyService.setExpectedPlayers(TeleportUtil.partySize(data))
	local requested = if typeof(data) == "table" and typeof(data.stage) == "number" then data.stage else 1
	while player.Parent == Players and not DataService.isLoaded(player) do
		task.wait(0.1)
	end
	local cleared, upgrades = DataService.getStoryStageCleared(player), DataService.getUpgradesBought(player)
	local newStage = if StoryProgress.lockReason(requested, cleared, upgrades) == nil then requested else 1
	local newDifficulty = Difficulty.default
	if typeof(data) == "table" and typeof(data.difficultyId) == "string" and newStage == requested then
		if StoryProgress.difficultyLock(newStage, data.difficultyId, cleared, DataService.getStoryModes(player), upgrades) == nil then
			newDifficulty = data.difficultyId
		end
	end
	if newStage ~= stage or newDifficulty ~= difficultyId then
		apply(newStage, newDifficulty)
	end
end

local function onCharacterAdded(player: Player, character: Model, standUpAt: CFrame?)
	local spawnAt = standUpAt or startCFrame()
	if spawnAt then
		task.defer(function()
			character:PivotTo(spawnAt)
		end)
	end
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.Died:Connect(function()
		if state == States.Playing and player.Character == character then
			StandUpService.fell(player, character:GetPivot())
		end
		checkAllDead()
	end)
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character: Model)
		local standUpAt = StandUpService.takeSpawn(player)
		if not standUpAt then
			greet(player)
		end
		onCharacterAdded(player, character, standUpAt)
	end)
	if not chosen then
		chosen = true
		applyTeleportChoice(player)
	end
	if state == States.Playing and player.Parent == Players and not player.Character then
		player:LoadCharacterAsync()
	end
end

local function onTargetShot(part: BasePart, shooter: Player)
	if objectives and state == States.Playing then
		objectives.shot(part, shooter)
	end
end

local function onEnemyKilled(model: Model, _roleId: string, killer: Player?, coins: number)
	if killer then
		QuestProgressService.count(killer, "KillStory", 1)
	end
	kills += 1
	coinsEarned += coins
	local encounter = enemyEncounter[model]
	enemyEncounter[model] = nil
	if encounter and (zoneLeft[encounter.zone] or 0) > 0 then
		zoneLeft[encounter.zone] -= 1
	end
	if objectives then
		objectives.active()
	end
	publish()
end

function StoryMatchService:Init()
	Players.CharacterAutoLoads = false -- nobody respawns during a match (see checkAllDead)
	EnemyAI.setHuntRange(StoryStages.huntRange)
	local startStage = 1
	if RunService:IsStudio() then
		startStage = if StoryStages.isBuilt(Studio.storyStage) then Studio.storyStage else 1
		if Difficulty.story[Studio.storyDifficulty] then
			difficultyId = Studio.storyDifficulty
		end
		chosen = true
	end
	stage = startStage
	config = StoryStages.list[startStage]
	if RunService:IsStudio() and Studio.storySearchTest then
		config = StoryStages.searchTest
	end
	configureEnemies(startStage, config)
end

function StoryMatchService:Start()
	EnemyService.Killed.Event:Connect(onEnemyKilled)
	StandUpService.onChanged(checkAllDead)
	CombatService.TargetShot.Event:Connect(onTargetShot)
	SurvivorService.Changed.Event:Connect(function(name: string, down: boolean)
		if state == States.Playing then
			storyText((string.gsub(if down then Survivors.downText else Survivors.upText, "{name}", name)))
			publish()
		end
	end)
	Remotes.get("SearchAnswer").OnServerEvent:Connect(function(player: Player, what: any, a: any, b: any)
		if objectives and state == States.Playing and typeof(what) == "string" then
			objectives.answer(player, what, a, b)
		end
	end)
	Remotes.get("RestartMatch").OnServerEvent:Connect(function()
		if state == States.Won or state == States.Lost then
			startMatch()
		end
	end)
	Remotes.get("ReturnToLobby").OnServerEvent:Connect(function(_player: Player)
		-- The whole party goes back together, into the same lobby server.
		if (state == States.Won or state == States.Lost) and os.clock() - returnedAt > Places.returnCooldown then
			if TeleportUtil.teleport(Players:GetPlayers(), Places.lobbyPlaceId, Places.islandName) then
				returnedAt = os.clock()
			end
		end
	end)
	Players.PlayerRemoving:Connect(function()
		task.defer(checkAllDead)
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
		if elapsed >= ZONE_CHECK_INTERVAL then
			checkZones()
			if objectives and state == States.Playing then
				objectives.tick(elapsed)
			end
			elapsed = 0
		end
	end)
end

return StoryMatchService
