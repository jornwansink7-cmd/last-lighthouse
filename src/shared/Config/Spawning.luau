--!strict
-- How enemies are spawned and how they find their way to the door.

local Spawning = {
	maxActiveEnemies = 30, -- hard cap on living enemies at the same time
	spawnRetryDelay = 0.5, -- seconds to wait when the cap is reached before trying again
	corpseLifetime = 3, -- seconds a dead enemy stays before it is removed
	targetSpread = 4, -- random sideways offset (studs) around the door, so enemies don't stack
	repathDelay = 0.1, -- seconds to wait before an enemy plans a new path
	moveTimeout = 8, -- seconds an enemy tries to reach one waypoint before re-planning

	pathAgentRadius = 2,
	pathAgentHeight = 5,
}

return Spawning
