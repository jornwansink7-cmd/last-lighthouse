--!strict
-- Sets up a Defense match: which location and difficulty are played, the enemy names of that
-- location, and the lighthouse as the enemies' goal. Enemies that reach the door hit the
-- lighthouse's health (GameState LighthouseHealth). Waves, winning and losing are in
-- WaveService.
-- Until the lobby sends teleport data (phase 10), Studio uses Config/Studio and the real game
-- the first location on the default difficulty.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local DefenseLocations = require(ReplicatedStorage.Shared.Config.DefenseLocations)
local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)
local Lighthouse = require(ReplicatedStorage.Shared.Config.Lighthouse)
local Studio = require(ReplicatedStorage.Shared.Config.Studio)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local EnemyAI = require(script.Parent.Match.EnemyAI)
local EnemyService = require(script.Parent.Match.EnemyService)
local BossRole = require(script.Parent.Match.Roles.Boss)
local LighthouseService = require(script.Parent.LighthouseService)

local Attr = GameState.Attributes

local DefenseMatchService = {}

local function findLocation(id: string): DefenseLocations.LocationConfig?
	for _, location in DefenseLocations.list do
		if location.id == id then
			return location
		end
	end
	return nil
end

local function chooseLocation(): DefenseLocations.LocationConfig
	local location = if RunService:IsStudio() then findLocation(Studio.defenseLocation) else nil
	return location or DefenseLocations.list[1]
end

local function chooseDifficulty(): string
	if RunService:IsStudio() and Difficulty.list[Studio.difficulty] then
		return Studio.difficulty
	end
	return Difficulty.default
end

-- Fires once when the lighthouse's health reaches 0 (WaveService: the match is lost).
DefenseMatchService.LighthouseDestroyed = Instance.new("BindableEvent")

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

-- Full health again (a new match).
function DefenseMatchService.resetLighthouse()
	ReplicatedStorage:SetAttribute(Attr.LighthouseMaxHealth, Lighthouse.maxHealth)
	ReplicatedStorage:SetAttribute(Attr.LighthouseHealth, Lighthouse.maxHealth)
end

function DefenseMatchService:Init()
	local location = chooseLocation()
	-- The boss (wave 7) is called after the location's boss and uses its attacks.
	local names = table.clone(location.names)
	names.Boss = location.bossName
	EnemyService.configure(names, chooseDifficulty())
	BossRole.setBossId(location.bossId)
	DefenseMatchService.resetLighthouse()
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
