--!strict
-- Rarity tiers and loot weights. Filled in from Phase 6.

export type RarityConfig = {
	id: string,
	displayName: string,
	weight: number, -- relative chance before tide luck
	color: Color3,
}

local Rarities = {
	-- Ordered from common to rare: Common, Uncommon, Rare, Epic, Legendary, Mythic
	tiers = {} :: { RarityConfig },
}

return Rarities
