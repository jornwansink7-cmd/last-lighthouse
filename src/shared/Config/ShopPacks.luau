--!strict
-- The eight weapon packs of the Robux shop. One is for sale at a time: a new one every
-- `upgradesPerPack` lobby upgrades, each once per player. Everything in it is fixed and shown before
-- paying. Who already has the weapon in this tier or better gets a skin of the shop instead
-- (ShopUtil.packOffer). The attachment always has the best bonus of its rarity, cannot be dismantled
-- or rolled again at the crow, and takes no room in the inventory (`bound`).

export type Pack = {
	id: string, -- the item in Config/Shop
	weapon: string,
	tier: string, -- of the weapon and of the attachment
	slot: string,
	rarity: string,
	skin: string?, -- Config/Skins
	pet: string?, -- Config/Pets
}

local ShopPacks = {
	upgradesPerPack = 2,
	list = {
		{ id = "PackBeach", weapon = "CompactSMG", tier = "E", slot = "Magazine", rarity = "Uncommon" },
		{ id = "PackFisher", weapon = "PumpShotgun", tier = "D", slot = "Barrel", rarity = "Uncommon" },
		{ id = "PackSailor", weapon = "StormRifle", tier = "C", slot = "Foregrip", rarity = "Rare", skin = "Sailor" },
		{ id = "PackSkipper", weapon = "BattleRifle", tier = "B", slot = "RearGrip", rarity = "Rare", skin = "Skipper" },
		{ id = "PackHelmsman", weapon = "ServiceRifle", tier = "A", slot = "Barrel", rarity = "Epic", skin = "Helmsman" },
		{ id = "PackCaptain", weapon = "SniperRifle", tier = "S", slot = "RearGrip", rarity = "Epic", skin = "Captain" },
		{ id = "PackKeeper", weapon = "LightMachineGun", tier = "SS", slot = "Magazine", rarity = "Legendary", skin = "Keeper", pet = "Owl" },
		{ id = "PackLegend", weapon = "Minigun", tier = "SSS", slot = "Barrel", rarity = "Mythic", skin = "Legend", pet = "Dragon" },
	} :: { Pack },
	byId = {} :: { [string]: Pack }, -- filled in below
}

for _, pack in ShopPacks.list do
	ShopPacks.byId[pack.id] = pack
end

return ShopPacks
