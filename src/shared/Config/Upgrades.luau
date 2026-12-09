--!strict
-- Permanent upgrades bought with doubloons. Levels are saved per player;
-- in co-op the highest level among the players in the server counts.

export type UpgradeConfig = {
	displayName: string,
	description: string,
	maxLevel: number,
	baseCost: number, -- cost of level 1
	costGrowth: number, -- every next level costs this many times more
}

local list: { [string]: UpgradeConfig } = {
	DoorArmor = {
		displayName = "Deur versterken",
		description = "+10% max HP van de deur per niveau",
		maxLevel = 10,
		baseCost = 100,
		costGrowth = 1.5,
	},
	DoorRepair = {
		displayName = "Deur repareren",
		description = "+5% extra reparatie na elke overleefde nacht",
		maxLevel = 10,
		baseCost = 80,
		costGrowth = 1.45,
	},
	Harpoon = {
		displayName = "Harpoengeschut",
		description = "Niv. 1: eerste geschut, niv. 5: tweede. Elk niveau meer schade en vuursnelheid",
		maxLevel = 10,
		baseCost = 150,
		costGrowth = 1.5,
	},
}

-- Cost to go from currentLevel to currentLevel + 1.
local function getCost(id: string, currentLevel: number): number
	local upgrade = list[id]
	assert(upgrade, `Unknown upgrade "{id}"`)
	return math.floor(upgrade.baseCost * upgrade.costGrowth ^ currentLevel + 0.5)
end

local Upgrades = {
	order = { "DoorArmor", "DoorRepair", "Harpoon" }, -- menu order
	list = list,
	getCost = getCost,

	doorHealthPerLevel = 0.1, -- DoorArmor: +10% door max health per level
	doorRepairPerLevel = 0.05, -- DoorRepair: +5% of max health repaired per night per level

	playerAttributePrefix = "Upgrade_", -- Player attribute with the player's own level
	effectiveAttributePrefix = "UpgradeActive_", -- ReplicatedStorage attribute with the level that counts
}

return Upgrades
