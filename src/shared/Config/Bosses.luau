--!strict
-- Bosses. The Ghost Captain appears after the last night of the coast.

local Bosses = {
	GhostCaptain = {
		displayName = "De Spookkapitein",
		maxHealth = 4000, -- at Kalm, solo
		healthPerExtraPlayer = 0.5, -- +50% health for every extra player
		shipPosition = Vector3.new(0, 0.2, 120), -- centre of the hull's bottom
		scale = 1.8, -- size of the captain
		color = Color3.fromRGB(150, 215, 210),
		transparency = 0.3,

		-- Attack 1: summon drowned from the ship
		summonEnemy = "Drowned",
		summonCount = 4,
		summonInterval = 15, -- seconds
		summonFirstDelay = 4,
		summonSpawnInterval = 0.8,

		-- Attack 2: cannonball at the door (a red circle warns where it lands)
		cannonInterval = 9,
		cannonFirstDelay = 7,
		cannonTelegraphTime = 2.5,
		cannonFlightTime = 1.2,
		cannonRadius = 8, -- studs
		cannonSpread = 10, -- random offset from the door
		cannonDoorDamage = 60,
		cannonPlayerDamage = 35,
	},

	introTime = 4, -- seconds between the announcement and the fight
	rewardDoubloons = 500, -- per player, times the difficulty reward
	rewardPearls = 3, -- per player
}

return Bosses
