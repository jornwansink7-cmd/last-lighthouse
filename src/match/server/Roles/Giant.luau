--!strict
-- Giant (Reus): slow with lots of health. Every hit is a slam that damages every player around it
-- and the goal when that is in reach, with a shockwave on the ground.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)
local BlockFx = require(script.Parent.Parent.BlockFx)
local EnemyAI = require(script.Parent.Parent.EnemyAI)
local WorldSound = require(script.Parent.Parent.WorldSound)

local STOP_FRACTION = 0.7
local SHOCKWAVE_HEIGHT = 1.1

local Giant = {}

local function slam(enemy: EnemyAI.Enemy)
	EnemyAI.markAttack(enemy)
	local range = enemy.config.attackRange
	local damage = EnemyAI.damage(enemy) * (enemy.state.blowScale or 1) -- blowScale: some bosses (Roles/Boss)
	local center = enemy.feet + enemy.facing * (range * 0.3)
	for _, player in EnemyAI.playersWithin(center + Vector3.new(0, 3, 0), range, Enemies.aggroMaxHeight) do
		EnemyAI.damagePlayer(player, damage)
	end
	EnemyAI.hurtAlliesWithin(center + Vector3.new(0, 3, 0), range, Enemies.aggroMaxHeight, damage)
	local goal = EnemyAI.getGoal()
	if goal and EnemyAI.horizontalDistance(goal.position + enemy.goalOffset, enemy.feet) <= range then
		EnemyAI.damageGoal(enemy, damage)
	end
	BlockFx.ring(center, range, Enemies.giantShockwaveTime, Enemies.giantShockwaveColor, SHOCKWAVE_HEIGHT)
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
