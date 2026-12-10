--!strict
-- Walker (Loper): walks to the goal and hits it; turns on a player who comes close.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)
local EnemyAI = require(script.Parent.Parent.EnemyAI)

local STOP_FRACTION = 0.8 -- stops at this fraction of its attack range, so the target stays in reach

local Walker = {}

function Walker.step(enemy: EnemyAI.Enemy, dt: number)
	local target = EnemyAI.updateTarget(enemy, Enemies.aggroRange, Enemies.aggroMaxHeight)
	if not target then
		return
	end
	local range = enemy.config.attackRange
	local distance = EnemyAI.walkTowards(enemy, target.position, dt, range * STOP_FRACTION)
	if distance <= range and EnemyAI.attackReady(enemy) then
		EnemyAI.hitTarget(enemy, target, EnemyAI.damage(enemy))
	end
end

return Walker
