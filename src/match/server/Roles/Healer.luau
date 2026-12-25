--!strict
-- Healer (Genezer): stays with the group (follows the nearest other enemy) and heals every other
-- enemy around it every Enemies.healerTickInterval seconds, with a green pulse. It does not heal
-- itself. A player who comes close gets hit; without other enemies it acts like a Walker.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)
local GameState = require(ReplicatedStorage.Shared.GameState)
local EnemyAI = require(script.Parent.Parent.EnemyAI)
local Walker = require(script.Parent.Walker)

local FOLLOW_SEARCH_RANGE = 80 -- studs: looks this far for a group to stay with
local PULSE_TIME = 0.4
local PULSE_HEIGHT = 0.2

local Healer = {}

local function pulse(position: Vector3)
	local ring = Instance.new("Part")
	ring.Name = "HealerPulse"
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.Material = Enum.Material.Neon
	ring.Color = Enemies.healerPulseColor
	ring.Transparency = 0.5
	ring.Size = Vector3.new(PULSE_HEIGHT, 2, 2)
	ring.CFrame = CFrame.new(position + Vector3.new(0, PULSE_HEIGHT, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = workspace
	local diameter = Enemies.healerRadius * 2
	local tween = TweenService:Create(ring, TweenInfo.new(PULSE_TIME), {
		Size = Vector3.new(PULSE_HEIGHT, diameter, diameter),
		Transparency = 1,
	})
	tween.Completed:Connect(function()
		ring:Destroy()
	end)
	tween:Play()
end

local function heal(enemy: EnemyAI.Enemy)
	local amount = Enemies.healerHealPerSecond * Enemies.healerTickInterval * enemy.healthMultiplier
	local healedAny = false
	for _, other in EnemyAI.enemiesWithin(enemy.model:GetPivot().Position, Enemies.healerRadius, enemy.model) do
		local humanoid = other:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health < humanoid.MaxHealth then
			humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + amount)
			healedAny = true
		end
	end
	if healedAny then
		pulse(enemy.feet)
	end
end

-- The nearest other enemy to stay with, or nil.
local function findGroup(enemy: EnemyAI.Enemy): Vector3?
	local best: Vector3? = nil
	local bestDistance = math.huge
	for _, other in EnemyAI.enemiesWithin(enemy.feet, FOLLOW_SEARCH_RANGE, enemy.model) do
		if other:GetAttribute(GameState.EnemyAttributes.Role) ~= "Healer" then
			local position = other:GetPivot().Position
			local distance = EnemyAI.horizontalDistance(position, enemy.feet)
			if distance < bestDistance then
				best, bestDistance = position, distance
			end
		end
	end
	return best
end

function Healer.step(enemy: EnemyAI.Enemy, dt: number)
	local state = enemy.state
	local now = os.clock()
	if now >= (state.nextHeal or 0) then
		state.nextHeal = now + Enemies.healerTickInterval
		heal(enemy)
	end

	local target = EnemyAI.updateTarget(enemy, Enemies.aggroRange, Enemies.aggroMaxHeight)
	local group = findGroup(enemy)
	if not target or target.kind ~= "Goal" or not group then
		Walker.step(enemy, dt)
		return
	end
	-- Stay with the group; hit the goal when it gets there.
	EnemyAI.walkTowards(enemy, group, dt, Enemies.healerFollowDistance)
	local range = enemy.config.attackRange
	if EnemyAI.horizontalDistance(target.position, enemy.feet) <= range and EnemyAI.attackReady(enemy) then
		EnemyAI.hitTarget(enemy, target, EnemyAI.damage(enemy))
	end
end

return Healer
