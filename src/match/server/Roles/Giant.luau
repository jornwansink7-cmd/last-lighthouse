--!strict
-- Giant (Reus): slow with lots of health. Every hit is a slam that damages every player around it
-- and the goal when that is in reach, with a shockwave on the ground.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)
local EnemyAI = require(script.Parent.Parent.EnemyAI)
local WorldSound = require(script.Parent.Parent.WorldSound)

local STOP_FRACTION = 0.7
local SHOCKWAVE_HEIGHT = 0.3

local Giant = {}

local function shockwave(position: Vector3, radius: number)
	local ring = Instance.new("Part")
	ring.Name = "GiantShockwave"
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.Material = Enum.Material.Neon
	ring.Color = Enemies.giantShockwaveColor
	ring.Transparency = 0.3
	ring.Size = Vector3.new(SHOCKWAVE_HEIGHT, 1, 1)
	ring.CFrame = CFrame.new(position + Vector3.new(0, SHOCKWAVE_HEIGHT / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = workspace
	local tween = TweenService:Create(ring, TweenInfo.new(Enemies.giantShockwaveTime), {
		Size = Vector3.new(SHOCKWAVE_HEIGHT, radius * 2, radius * 2),
		Transparency = 1,
	})
	tween.Completed:Connect(function()
		ring:Destroy()
	end)
	tween:Play()
end

local function slam(enemy: EnemyAI.Enemy)
	EnemyAI.markAttack(enemy)
	local range = enemy.config.attackRange
	local damage = EnemyAI.damage(enemy)
	local center = enemy.feet + enemy.facing * (range * 0.3)
	for _, player in EnemyAI.playersWithin(center + Vector3.new(0, 3, 0), range, Enemies.aggroMaxHeight) do
		EnemyAI.damagePlayer(player, damage)
	end
	EnemyAI.hurtAlliesWithin(center + Vector3.new(0, 3, 0), range, Enemies.aggroMaxHeight, damage)
	local goal = EnemyAI.getGoal()
	if goal and EnemyAI.horizontalDistance(goal.position + enemy.goalOffset, enemy.feet) <= range then
		EnemyAI.damageGoal(enemy, damage)
	end
	shockwave(center, range)
	WorldSound.play("GiantSlam", center)
end

function Giant.step(enemy: EnemyAI.Enemy, dt: number)
	local target = EnemyAI.updateTarget(enemy, Enemies.aggroRange, Enemies.aggroMaxHeight)
	if not target then
		return
	end
	local range = enemy.config.attackRange
	local distance = EnemyAI.walkTowards(enemy, target.position, dt, range * STOP_FRACTION)
	if distance <= range and EnemyAI.attackReady(enemy) then
		slam(enemy)
	end
end

return Giant
