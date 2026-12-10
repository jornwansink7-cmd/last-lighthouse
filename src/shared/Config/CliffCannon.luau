--!strict
-- The cliff cannon (lobby upgrade CliffCannon): in Defense, when any player in the match has the
-- upgrade, a cannon next to the lighthouse fires by itself at the enemy closest to the lighthouse.
-- A model Map.CliffCannon (with parts Base and Barrel) is used when the map has one; otherwise a
-- grey placeholder is built at `offset` from the bottom of the tower.

local CliffCannon = {
	upgradeId = "CliffCannon",
	offset = Vector3.new(18, 0, 2), -- studs from the bottom centre of Map.Lighthouse.Tower

	interval = 3, -- seconds between two shots
	range = 120, -- studs from the cannon
	damage = 60, -- per enemy in the blast (difficulty does not change it)
	blastRadius = 8, -- studs
	flightTime = 0.6, -- seconds the cannonball flies
	ballSize = 1.6, -- studs
	ballColor = Color3.fromRGB(40, 40, 45),
	color = Color3.fromRGB(110, 110, 118), -- placeholder model
}

return CliffCannon
