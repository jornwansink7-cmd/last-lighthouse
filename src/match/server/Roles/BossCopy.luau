--!strict
-- A second body of a boss (match/server/BossTricks): half of a boss that broke in two, which fights like
-- the boss itself, or a decoy that only walks and slams. Gives no coins and has no health bar at the top.

local EnemyAI = require(script.Parent.Parent.EnemyAI)
local BossTricks = require(script.Parent.Parent.BossTricks)
local Boss = require(script.Parent.Boss)
local Giant = require(script.Parent.Giant)

local BossCopy = {}

function BossCopy.step(enemy: EnemyAI.Enemy, dt: number)
	if enemy.state.fake then
		Giant.step(enemy, dt)
		BossTricks.keepApart(enemy, dt)
	else
		Boss.fight(enemy, dt)
	end
end

return BossCopy
