--!strict
-- Rarity tiers and grades for items from the Wrakkenwerf.

export type RarityConfig = {
	id: string,
	displayName: string,
	weight: number, -- relative chance at luck 1
	color: Color3,
	statMultiplier: number, -- how much stronger a mod of this rarity is
	scrapValue: number, -- driftwood you get back when you scrap an item of this rarity
}

export type GradeConfig = {
	id: string,
	weight: number, -- relative chance
	statMultiplier: number,
}

local Rarities = {
	-- Ordered from common to rare. Luck boosts later tiers more (see luckExponentPerTier).
	tiers = {
		{ id = "Common", displayName = "Gewoon", weight = 600, color = Color3.fromRGB(200, 200, 200), statMultiplier = 1, scrapValue = 1 },
		{ id = "Uncommon", displayName = "Ongewoon", weight = 250, color = Color3.fromRGB(110, 210, 110), statMultiplier = 1.3, scrapValue = 2 },
		{ id = "Rare", displayName = "Zeldzaam", weight = 100, color = Color3.fromRGB(80, 150, 255), statMultiplier = 1.7, scrapValue = 4 },
		{ id = "Epic", displayName = "Episch", weight = 35, color = Color3.fromRGB(180, 100, 255), statMultiplier = 2.2, scrapValue = 8 },
		{ id = "Legendary", displayName = "Legendarisch", weight = 12, color = Color3.fromRGB(255, 170, 40), statMultiplier = 2.8, scrapValue = 15 },
		{ id = "Mythic", displayName = "Mythisch", weight = 3, color = Color3.fromRGB(255, 70, 90), statMultiplier = 3.6, scrapValue = 30 },
	} :: { RarityConfig },

	-- Tier i's weight is multiplied by luck ^ (luckExponentPerTier * (i - 1)).
	luckExponentPerTier = 0.28,

	grades = {
		{ id = "D", weight = 35, statMultiplier = 0.8 },
		{ id = "C", weight = 30, statMultiplier = 0.9 },
		{ id = "B", weight = 20, statMultiplier = 1 },
		{ id = "A", weight = 11, statMultiplier = 1.12 },
		{ id = "S", weight = 4, statMultiplier = 1.3 },
	} :: { GradeConfig },
}

return Rarities
