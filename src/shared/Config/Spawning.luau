--!strict
-- How enemies are spawned and how they find their way to the door.

local Spawning = {
	maxActiveEnemies = 30, -- hard cap on living enemies at the same time
	corpseLifetime = 3, -- seconds a dead enemy stays before it is removed
	targetSpread = 4, -- random sideways offset (studs) around the door, so enemies don't stack
	repathDelay = 0.1, -- seconds to wait before an enemy plans a new path

	pathAgentRadius = 2,
	pathAgentHeight = 5,

	-- Phase 1 test spawner; replaced by waves in Phase 3.
	testEnemyId = "Drowned",
	testSpawnInterval = 3, -- seconds between spawns
}

return Spawning
