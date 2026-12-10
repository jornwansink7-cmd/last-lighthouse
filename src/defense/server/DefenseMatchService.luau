--!strict
-- Sets up a Defense match: which location and difficulty are played, the enemy names of that
-- location, and the lighthouse as the enemies' goal. Enemies that reach the door hit the
-- lighthouse's health (GameState LighthouseHealth). Waves, the health bar and losing at 0 follow
-- in phase 5.
-- Until the lobby sends teleport data (phase 10), Studio uses Config/Studio and the real game
-- the first location on the default difficulty.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local DefenseLocations = require(ReplicatedStorage.Shared.Config.DefenseLocations)
local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local Lighthouse = require(ReplicatedStorage.Shared.Config.Lighthouse)
local Studio = require(ReplicatedStorage.Shared.Config.Studio)
local GameState = require(ReplicatedStorage.Shared.GameState)
local EnemyService = require(script.Parent.Match.EnemyService)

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

local function damageLighthouse(damage: number)
	local health = ReplicatedStorage:GetAttribute(Attr.LighthouseHealth)
	if typeof(health) ~= "number" or health <= 0 then
		return
	end
	ReplicatedStorage:SetAttribute(Attr.LighthouseHealth, math.max(0, health - damage))
end

function DefenseMatchService:Init()
	local location = chooseLocation()
	EnemyService.configure(location.names, chooseDifficulty())
	ReplicatedStorage:SetAttribute(Attr.LighthouseMaxHealth, Lighthouse.maxHealth)
	ReplicatedStorage:SetAttribute(Attr.LighthouseHealth, Lighthouse.maxHealth)
end

function DefenseMatchService:Start()
	local attackPoint = workspace:WaitForChild("Map"):WaitForChild("Lighthouse"):WaitForChild("Door"):WaitForChild("AttackPoint")
	assert(attackPoint:IsA("BasePart"), "Map.Lighthouse.Door.AttackPoint must be a part")
	EnemyService.setGoal({
		position = attackPoint.Position,
		onHit = function(damage: number)
			damageLighthouse(damage)
		end,
	})
end

return DefenseMatchService
