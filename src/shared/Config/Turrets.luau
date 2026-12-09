--!strict
-- Harpoon turrets on fixed spots (Workspace.Map.TurretSpots), unlocked by the Harpoon upgrade.

local Turrets = {
	unlockLevels = { 1, 5 }, -- Harpoon level that unlocks Spot1, Spot2
	range = 70, -- studs
	baseDamage = 30, -- at Harpoon level 1
	damagePerLevel = 6,
	baseFireRate = 0.8, -- shots per second at level 1
	fireRatePerLevel = 0.08,
	updateInterval = 0.1, -- seconds between target checks
	height = 4, -- studs from the pad to the barrel

	baseColor = Color3.fromRGB(80, 66, 52),
	barrelColor = Color3.fromRGB(60, 60, 66),
}

return Turrets
