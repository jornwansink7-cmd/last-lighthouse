--!strict
-- Sets up a Defense match: which location, difficulty and level are played, the enemy names of that
-- location, and the lighthouse as the enemies' goal. Enemies that reach the door hit the
-- lighthouse's health (GameState LighthouseHealth). Waves, winning and losing are in
-- WaveService.
-- The location, difficulty and level come from the teleport data of the first player (the lobby's
-- location menu, see Config/Places.TeleportData). They are checked against that player's saved
-- progress (shared/DefenseProgress); anything not unlocked falls back to location 1 on Normal.
-- In Studio, Config/Studio (defenseLocation, difficulty, defenseLevel) is used instead.
-- The location's map (ServerStorage.DefenseMaps.<map>) is cloned into Workspace as "Map" once the
-- choice is known; other services wait for it (WaitForChild "Map"). It is never swapped afterwards.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local BossRage = require(ReplicatedStorage.Shared.Config.BossRage)
local DefenseLevels = require(ReplicatedStorage.Shared.Config.DefenseLevels)
local DefenseLocations = require(ReplicatedStorage.Shared.Config.DefenseLocations)
local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)
local Lighthouse = require(ReplicatedStorage.Shared.Config.Lighthouse)
local Studio = require(ReplicatedStorage.Shared.Config.Studio)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DefenseProgress = require(ReplicatedStorage.Shared.DefenseProgress)
local LevelBoss = require(ReplicatedStorage.Shared.LevelBoss)
local DataService = require(script.Parent.Common.DataService)
local EnemyAI = require(script.Parent.Match.EnemyAI)
local EnemyService = require(script.Parent.Match.EnemyService)
local EnemyModels = require(script.Parent.Match.EnemyModels)
local TeleportUtil = require(script.Parent.Common.TeleportUtil)
local BossRole = require(script.Parent.Match.Roles.Boss)
local LighthouseService = require(script.Parent.LighthouseService)

local Attr = GameState.Attributes

local DefenseMatchService = {}

local location: DefenseLocations.LocationConfig = DefenseLocations.list[1]
local difficultyId = Difficulty.default
local level = 1 -- 1..7 (Config/DefenseLevels); not used in endless mode
local chosen = false -- the first player's choice was applied
local mapLoaded = false
local MAPS_FOLDER = "DefenseMaps"
local FALLBACK_MAP = "NeonLighthouse"
local normalGravity = workspace.Gravity

-- Full health again (a new match). Later locations have a stronger lighthouse.
function DefenseMatchService.resetLighthouse()
	local steps = (table.find(DefenseLocations.list, location) or 1) - 1
	local health = math.floor(Lighthouse.maxHealth * Lighthouse.healthPerLocation ^ steps + 0.5)
	ReplicatedStorage:SetAttribute(Attr.LighthouseMaxHealth, health)
	ReplicatedStorage:SetAttribute(Attr.LighthouseHealth, health)
end

-- Sets the location, difficulty and level: enemy names, the boss, and the attributes for the HUD and
-- LightingService.
local function apply(newLocation: DefenseLocations.LocationConfig, newDifficultyId: string, newLevel: number)
	location, difficultyId, level = newLocation, newDifficultyId, newLevel
	local endless = difficultyId == Difficulty.endless
	local boss = LevelBoss.of(location, if endless then nil else level)
	local names = table.clone(location.names)
	names.Boss = boss.name
	EnemyService.setBossScale(boss.scale)
	ReplicatedStorage:SetAttribute(Attr.BossTrophy, boss.main)
	ReplicatedStorage:SetAttribute(Attr.DefenseLevel, if endless then 0 else level)
	EnemyService.configure(names, difficultyId, DefenseLocations.scaling(location.id, if endless then nil else level))
	EnemyService.setGlow(location.enemyGlow)
	EnemyModels.setSkin(location.skin)
	EnemyModels.setModels(location.models)
	BossRole.setBossId(boss.id)
	BossRole.setRage(if boss.rages then BossRage.byLocation[location.id] else nil)
	ReplicatedStorage:SetAttribute(Attr.LocationId, location.id)
	ReplicatedStorage:SetAttribute(Attr.LocationName, location.displayName)
	ReplicatedStorage:SetAttribute(Attr.DifficultyId, difficultyId)
	ReplicatedStorage:SetAttribute(Attr.DifficultyName, Difficulty.list[difficultyId].displayName)
	DefenseMatchService.resetLighthouse()
end

-- Puts the chosen location's map in Workspace as "Map" (only once) and applies its gravity and
-- jump height.
local function loadMap()
	if mapLoaded then
		return
	end
	mapLoaded = true
	EnemyModels.load() -- the location is final now
	local folder = ServerStorage:WaitForChild(MAPS_FOLDER)
	local template = folder:FindFirstChild(location.map) or folder:WaitForChild(FALLBACK_MAP)
	local map = template:Clone()
	map.Name = "Map"
	map:SetAttribute("MapId", template.Name) -- defense/client/DefenseMapModels dresses it by this name
	-- The whole map at once: the client lays voxel models over its markers and blocks, and a marker
	-- that streams out and back in would show its block again.
	if map:IsA("Model") then
		map.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	end
	map.Parent = workspace
	-- Maps with a hill say where players start (Map.PlayerSpawn): move the place's spawn there.
	local playerSpawn = map:FindFirstChild("PlayerSpawn")
	if playerSpawn and playerSpawn:IsA("BasePart") then
		for _, child in workspace:GetChildren() do
			if child:IsA("SpawnLocation") then
				child.CFrame = playerSpawn.CFrame
				child.Transparency = 1 -- the place's own tile would lie on the hill
				for _, decal in child:GetChildren() do
					if decal:IsA("Decal") then
						decal:Destroy()
					end
				end
			end
		end
		for _, player in Players:GetPlayers() do
			local character = player.Character
			if character then
				character:PivotTo(playerSpawn.CFrame + Vector3.new(0, 3, 0))
			end
		end
	end
	-- The place's Baseplate lies at y 0 and would cover the moat: maps with a moat do not need it.
	if map:FindFirstChild("Moat") then
		local baseplate = workspace:FindFirstChild("Baseplate")
		if baseplate then
			baseplate:Destroy()
		end
	end
	workspace.Gravity = location.gravity or normalGravity
	local jumpHeight = location.jumpHeight
	if jumpHeight then
		local function onCharacter(character: Model)
			local humanoid = character:WaitForChild("Humanoid") :: Humanoid
			humanoid.UseJumpPower = false
			humanoid.JumpHeight = jumpHeight
		end
		local function onPlayer(player: Player)
			player.CharacterAdded:Connect(onCharacter)
			if player.Character then
				task.spawn(onCharacter, player.Character)
			end
		end
		Players.PlayerAdded:Connect(onPlayer)
		for _, player in Players:GetPlayers() do
			onPlayer(player)
		end
	end
end

function DefenseMatchService.getLocationId(): string
	return location.id
end

function DefenseMatchService.getDifficultyId(): string
	return difficultyId
end

function DefenseMatchService.getLevel(): number
	return level
end

-- Another level of the same location and difficulty (between two matches: the map stays).
function DefenseMatchService.setLevel(newLevel: number)
	apply(location, difficultyId, newLevel)
	EnemyModels.load() -- this level has another boss
end

-- The first player's teleport data, if they may play it; otherwise location 1 on Normal.
local function applyTeleportChoice(player: Player)
	local data = player:GetJoinData().TeleportData :: any -- passes through the client: checked below
	EnemyService.setExpectedPlayers(TeleportUtil.partySize(data))
	local locationId = if typeof(data) == "table" then data.locationId else nil
	local requested = if typeof(locationId) == "string" then DefenseLocations.byId[locationId] else nil
	local requestedDifficulty = if typeof(data) == "table" then data.difficultyId else nil
	while player.Parent == Players and not DataService.isLoaded(player) do
		task.wait(0.1)
	end
	local requestedLevel = if typeof(data) == "table" then data.level else nil
	if
		requested
		and typeof(requestedDifficulty) == "string"
		and typeof(requestedLevel) == "number"
		and DefenseLevels.list[requestedLevel]
		and DefenseProgress.isLevelUnlocked(DataService.getDefenseLevels(player), requested.id, requestedDifficulty, requestedLevel)
	then
		apply(requested, requestedDifficulty, requestedLevel)
	else
		apply(DefenseLocations.list[1], Difficulty.default, 1)
	end
end

-- Fires once when the lighthouse's health reaches 0 (WaveService: the match is lost).
DefenseMatchService.LighthouseDestroyed = Instance.new("BindableEvent")

-- Gives the lighthouse this part (0-1) of its full health back.
function DefenseMatchService.repairLighthouse(fraction: number)
	local health = ReplicatedStorage:GetAttribute(Attr.LighthouseHealth)
	local maxHealth = ReplicatedStorage:GetAttribute(Attr.LighthouseMaxHealth)
	if typeof(health) == "number" and typeof(maxHealth) == "number" and health > 0 then
		ReplicatedStorage:SetAttribute(Attr.LighthouseHealth, math.min(maxHealth, health + maxHealth * fraction))
	end
end

local function damageLighthouse(damage: number)
	local health = ReplicatedStorage:GetAttribute(Attr.LighthouseHealth)
	if typeof(health) ~= "number" or health <= 0 then
		return
	end
	local newHealth = math.max(0, health - damage)
	ReplicatedStorage:SetAttribute(Attr.LighthouseHealth, newHealth)
	if newHealth <= 0 then
		DefenseMatchService.LighthouseDestroyed:Fire()
	end
end

function DefenseMatchService:Init()
	if RunService:IsStudio() then
		local studioLocation = DefenseLocations.byId[Studio.defenseLocation] or DefenseLocations.list[1]
		apply(studioLocation, if Difficulty.list[Studio.difficulty] then Studio.difficulty else Difficulty.default, math.clamp(Studio.defenseLevel, 1, #DefenseLevels.list))
		chosen = true
		loadMap()
	else
		apply(DefenseLocations.list[1], Difficulty.default, 1)
	end
end

-- The tower the Climber climbs, read from the map. Tower and Gallery are cylinders lying along
-- their X axis (Roblox cylinders), standing upright: radius = Size.Y / 2, height = Size.X.
local function readClimbInfo(lighthouse: Instance): EnemyAI.ClimbInfo
	local tower = lighthouse:WaitForChild("Tower") :: BasePart
	local gallery = lighthouse:WaitForChild("Gallery") :: BasePart
	return {
		center = Vector3.new(tower.Position.X, tower.Position.Y - tower.Size.X / 2, tower.Position.Z),
		radius = tower.Size.Y / 2,
		top = gallery.Position.Y + gallery.Size.X / 2,
		edgeRadius = gallery.Size.Y / 2,
	}
end

local function onLamp(enemy: EnemyAI.Enemy)
	if LighthouseService.knockOut(Enemies.climberLightOutTime) then
		for _, player in Players:GetPlayers() do
			Remotes.get("Toast"):FireClient(player, `{enemy.displayName} heeft het licht gedoofd!`, GameState.AnnouncementKinds.Bad)
		end
	end
end

function DefenseMatchService:Start()
	local function onPlayerAdded(player: Player)
		if not chosen then
			chosen = true
			applyTeleportChoice(player)
			loadMap()
		end
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	local lighthouse = workspace:WaitForChild("Map"):WaitForChild("Lighthouse")
	local attackPoint = lighthouse:WaitForChild("Door"):WaitForChild("AttackPoint")
	assert(attackPoint:IsA("BasePart"), "Map.Lighthouse.Door.AttackPoint must be a part")
	EnemyService.setGoal({
		position = attackPoint.Position,
		onHit = function(damage: number)
			damageLighthouse(damage)
		end,
		climb = readClimbInfo(lighthouse),
		onLamp = onLamp,
	})
end

return DefenseMatchService
