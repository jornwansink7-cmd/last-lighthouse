--!strict
-- Runs a Story match (Config/StoryStages):
--   * The stage comes from the first player's teleport data (the lobby's story menu), checked
--     against their progress (shared/StoryProgress); otherwise stage 1. In Studio: Studio.storyStage.
--   * The stage's map is cloned from ServerStorage.StoryMaps into Workspace as "Map". Players start
--     at Map.StartSpawn. Enemies get the stage's names and StoryStages.scaling, and hunt players.
--   * Walking into a zone (Map.Zones.<zone>.Trigger) sends that zone's group of enemies.
--   * New maps have `steps` (Config/StorySearch): StoryObjectives runs them one after another and
--     the last one gives the clue. Old maps: buildings have a "Doorzoeken" prompt: huts give a story
--     line, the last building the clue, but only once the group guarding it (guardsClue) is defeated.
--   * In Studio, Studio.storySearchTest loads the test map with every way of searching.
--   * With the clue, the boat's "Wegvaren" prompt wins the stage (saved for everyone).
--   * Everyone dead at the same time = lost. Players do not respawn during a match.
-- The HUD reads MatchState, Objective, StoryStage(Name), MatchKills and MatchCoins.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local Places = require(ReplicatedStorage.Shared.Config.Places)
local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local Studio = require(ReplicatedStorage.Shared.Config.Studio)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ChestUtil = require(ReplicatedStorage.Shared.ChestUtil)
local StoryProgress = require(ReplicatedStorage.Shared.StoryProgress)
local DataService = require(script.Parent.Common.DataService)
local TeleportUtil = require(script.Parent.Common.TeleportUtil)
local EnemyAI = require(script.Parent.Match.EnemyAI)
local EnemyService = require(script.Parent.Match.EnemyService)
local EnemyModels = require(script.Parent.Match.EnemyModels)
local BossRole = require(script.Parent.Match.Roles.Boss)
local CombatService = require(script.Parent.Match.CombatService)
local SurvivorService = require(script.Parent.SurvivorService)
local StoryObjectives = require(script.Parent.StoryObjectives)
local WorldSound = require(script.Parent.Match.WorldSound)

local Attr = GameState.Attributes
local PlayerAttr = GameState.PlayerAttributes
local States = GameState.MatchStates
local Kinds = GameState.AnnouncementKinds

local ZONE_CHECK_INTERVAL = 0.2 -- seconds between checks whether a player walked into a zone
local ROOM_CHECK_INTERVAL = 0.5 -- seconds to wait when the enemy limit is reached
local SPAWN_JITTER = 4 -- studs around a spawn point
local SPAWN_HEIGHT = 3 -- studs above the start spawn where characters appear

local TREASURE_WALL_NAME = "CrackedWall" -- part in Map.Treasure

local StoryMatchService = {}

local stage = 1
local config: StoryStages.StageConfig = StoryStages.list[1]
local chosen = false -- the first player's choice was applied
local started = false
local state = States.Waiting
local returnedAt = -math.huge -- when the party was last sent back to the lobby (one teleport at a time)
local matchToken = 0
local map: Model? = nil
local kills, coinsEarned = 0, 0
local triggered: { [string]: boolean } = {}
local guardsLeft = -1 -- enemies of the clue's guard group still to defeat (-1 = not come yet)
local zoneLeft: { [string]: number } = {} -- encounter zone -> its enemies still alive (missing = not come yet)
local objectives: StoryObjectives.Runner? = nil -- the steps of a new map
local enemyEncounter: { [Model]: StoryStages.Encounter } = {}
local searched: { [string]: boolean } = {}
local clueFound = false
local treasureHits = 0 -- shots on Map.Treasure.CrackedWall this match (stage 8)
local treasureOpened = false
local boatPrompt: ProximityPrompt? = nil
local random = Random.new()

local function toast(player: Player, text: string, kind: string)
	Remotes.get("Toast"):FireClient(player, text, kind)
end

local function storyText(text: string)
	Remotes.get("StoryText"):FireAllClients(text)
end

-- Stage 15: the survivors appear at Map.Survivors.Spawn* and follow the players to the boat.
local function releaseSurvivors()
	local points: { Vector3 } = {}
	local spawns = map and map:FindFirstChild("Survivors")
	if spawns then
		for _, part in spawns:GetChildren() do
			if part:IsA("BasePart") then
				table.insert(points, part.Position)
			end
		end
	end
	if #points == 0 then
		local startPart = map and map:FindFirstChild("StartSpawn")
		if startPart and startPart:IsA("BasePart") then
			table.insert(points, startPart.Position)
		end
	end
	SurvivorService.release(points)
end

local function objective(): string
	if state == States.Won then
		return "Stage gehaald!"
	elseif state == States.Lost then
		return "Iedereen is gevallen"
	elseif clueFound then
		return if config.rescue then "Breng de overlevenden naar de boot" else "Terug naar de boot"
	elseif objectives then
		return objectives.text()
	elseif guardsLeft == 0 then
		return "Doorzoek het laatste huis"
	elseif guardsLeft > 0 then
		return "Versla de vijanden bij het laatste huis"
	end
	return "Volg de lantaarns naar het laatste huis"
end

local function publish()
	ReplicatedStorage:SetAttribute(Attr.MatchState, state)
	ReplicatedStorage:SetAttribute(Attr.Objective, objective())
	ReplicatedStorage:SetAttribute(Attr.MatchKills, kills)
	ReplicatedStorage:SetAttribute(Attr.MatchCoins, coinsEarned)
	ReplicatedStorage:SetAttribute(Attr.StoryStage, stage)
	ReplicatedStorage:SetAttribute(Attr.StoryStageName, config.displayName)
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
			local unlocked = DataService.markStoryStageCleared(player, stage)
			-- The chest of this stage, every time it is won; it waits at the smithy on the island.
			local chests = ChestUtil.clearReward(stage)
			DataService.addChests(player, stage, chests)
			table.insert(unlocked, `Je krijgt {if chests > 1 then `{chests}× ` else ""}{ChestUtil.displayName(stage)}. Open {if chests > 1 then "ze" else "hem"} bij de smid op je eiland!`)
			player:SetAttribute(PlayerAttr.MatchUnlocks, table.concat(unlocked, "\n"))
		end
	end
	publish()
end

local function checkAllDead()
	if state ~= States.Playing then
		return
	end
	for _, player in Players:GetPlayers() do
		if isAlive(player) then
			return
		end
	end
	endMatch(States.Lost)
end

-- Sends a group from the points, a little apart, waiting when the enemy limit is full.
local function runGroup(enemies: { [string]: number }, points: { Vector3 }, encounter: StoryStages.Encounter?): number
	local queue: { string } = {}
	for roleId, count in enemies do
		for _ = 1, count do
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
	local total = runGroup(encounter.enemies, points, encounter)
	zoneLeft[encounter.zone] = total
	if encounter.guardsClue then
		guardsLeft = total
		publish()
	end
end

-- The stage's clue is found: show it, open the boat (stage 15: the survivors come along).
local function clueReached()
	clueFound = true
	storyText(config.clueText or config.clue or "Je vindt een aanwijzing")
	if config.rescue then
		releaseSurvivors()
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
			if matchToken == match then
				runGroup(enemies, points, nil)
			end
		end,
		zoneLeft = function(zone: string): number
			return zoneLeft[zone] or -1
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

local function onSearch(player: Player, buildingName: string)
	if state ~= States.Playing then
		return
	end
	if buildingName == StoryStages.lastBuildingName then
		if clueFound then
			toast(player, "Hier heb je de aanwijzing al gevonden", Kinds.Info)
			return
		end
		if guardsLeft ~= 0 then
			toast(player, "Versla eerst de vijanden bij het huis", Kinds.Bad)
			return
		end
		clueReached()
		return
	end
	if searched[buildingName] then
		toast(player, "Hier heb je al gezocht", Kinds.Info)
		return
	end
	searched[buildingName] = true
	local texts = config.searchTexts or {}
	storyText(texts[buildingName] or "Je vindt niets bijzonders.")
end

local function addPrompt(part: BasePart, name: string, action: string, objectText: string, hold: number): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name
	prompt.ActionText = action
	prompt.ObjectText = objectText
	prompt.HoldDuration = hold
	prompt.MaxActivationDistance = StoryStages.promptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	return prompt
end

-- A fresh copy of the stage's map, with the prompts.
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
	-- The cracked wall of a treasure room reacts to shots (set here too, in case a sync dropped the
	-- attribute from the map file).
	local treasure = newMap:FindFirstChild("Treasure")
	local wall = treasure and treasure:FindFirstChild(TREASURE_WALL_NAME)
	if wall and wall:IsA("BasePart") then
		wall:SetAttribute(CombatService.SHOOT_TARGET_ATTRIBUTE, true)
	end

	local buildings = newMap:FindFirstChild("Buildings")
	if buildings then
		for _, building in buildings:GetChildren() do
			local spot = building:FindFirstChild("SearchSpot")
			if spot and spot:IsA("BasePart") then
				local isLast = building.Name == StoryStages.lastBuildingName
				local prompt = addPrompt(spot, "SearchPrompt", "Doorzoeken", if isLast then "Laatste huis" else "Huis", StoryStages.searchTime)
				local buildingName = building.Name
				prompt.Triggered:Connect(function(player: Player)
					onSearch(player, buildingName)
				end)
			end
		end
	end

	local boat = newMap:FindFirstChild("Boat")
	local hull = boat and boat:FindFirstChild(StoryStages.boatPartName)
	if hull and hull:IsA("BasePart") then
		local prompt = addPrompt(hull, "SailPrompt", "Wegvaren", "Boot", 0)
		prompt.Enabled = false
		prompt.Triggered:Connect(function()
			if clueFound then
				endMatch(States.Won)
			end
		end)
		boatPrompt = prompt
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
	if objectives then
		objectives.stop()
		objectives = nil
	end
	EnemyService.clear()
	SurvivorService.clear()
	table.clear(enemyEncounter)
	table.clear(triggered)
	table.clear(searched)
	table.clear(zoneLeft)
	guardsLeft = -1
	clueFound = false
	kills, coinsEarned = 0, 0
	treasureHits, treasureOpened = 0, false
	state = States.Playing
	loadMap()
	startObjectives()
	for _, player in Players:GetPlayers() do
		player:SetAttribute(PlayerAttr.MatchUnlocks, "")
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
	EnemyService.configure(names, Difficulty.default, StoryStages.scaling(stageNumber))
	BossRole.setBossId(stageConfig.bossId)
	EnemyModels.setModels(stageConfig.models)
	EnemyModels.load()
end

-- Sets the stage: enemy names and strength, attributes for the HUD and LightingService.
local function apply(newStage: number)
	stage = newStage
	config = StoryStages.list[newStage]
	configureEnemies(newStage, config)
	publish()
	if started then
		startMatch()
	end
end

-- The first player's teleport data, if they may play that stage; otherwise stage 1.
local function applyTeleportChoice(player: Player)
	local data = player:GetJoinData().TeleportData :: any -- passes through the client: checked below
	EnemyService.setExpectedPlayers(TeleportUtil.partySize(data))
	local requested = if typeof(data) == "table" and typeof(data.stage) == "number" then data.stage else 1
	while player.Parent == Players and not DataService.isLoaded(player) do
		task.wait(0.1)
	end
	local reason = StoryProgress.lockReason(requested, DataService.getStoryStageCleared(player), DataService.getUpgradesBought(player))
	local newStage = if reason == nil then requested else 1
	if newStage ~= stage then
		apply(newStage)
	end
end

local function onCharacterAdded(character: Model)
	local spawnAt = startCFrame()
	if spawnAt then
		task.defer(function()
			character:PivotTo(spawnAt)
		end)
	end
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.Died:Connect(checkAllDead)
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(onCharacterAdded)
	if not chosen then
		chosen = true
		applyTeleportChoice(player)
	end
	if state == States.Playing and player.Parent == Players and not player.Character then
		player:LoadCharacterAsync()
	end
end

-- Stage 8: shooting the cracked wall often enough breaks it open; everyone gets the treasure.
local function onTargetShot(part: BasePart, shooter: Player)
	if objectives and state == States.Playing then
		objectives.shot(part, shooter)
	end
	if part.Name ~= TREASURE_WALL_NAME or treasureOpened or state ~= States.Playing or not map or not part:IsDescendantOf(map) then
		return
	end
	local settings = StoryStages.treasure
	treasureHits += 1
	if treasureHits < settings.wallHits then
		return
	end
	treasureOpened = true
	local blast = Instance.new("Explosion")
	blast.Position = part.Position
	blast.BlastPressure = 0 -- visual only
	blast.DestroyJointRadiusPercent = 0
	blast.Parent = workspace
	part:Destroy()
	for _, player in Players:GetPlayers() do
		DataService.addCoins(player, settings.coins)
	end
	coinsEarned += settings.coins
	storyText((string.gsub(settings.text, "{coins}", tostring(settings.coins))))
	publish()
end

local function onEnemyKilled(model: Model, _roleId: string, _killer: Player?, coins: number)
	kills += 1
	coinsEarned += coins
	local encounter = enemyEncounter[model]
	enemyEncounter[model] = nil
	if encounter and (zoneLeft[encounter.zone] or 0) > 0 then
		zoneLeft[encounter.zone] -= 1
	end
	if encounter and encounter.guardsClue and guardsLeft > 0 then
		guardsLeft -= 1
		if guardsLeft == 0 then
			storyText("Het is stil bij het laatste huis. Doorzoek het!")
		end
	end
	publish()
end

function StoryMatchService:Init()
	Players.CharacterAutoLoads = false -- nobody respawns during a match (see checkAllDead)
	EnemyAI.setHuntRange(StoryStages.huntRange)
	local startStage = 1
	if RunService:IsStudio() then
		startStage = if StoryStages.isBuilt(Studio.storyStage) then Studio.storyStage else 1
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
	CombatService.TargetShot.Event:Connect(onTargetShot)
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
