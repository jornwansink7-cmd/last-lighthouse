--!strict
-- Attachments: only dropped by bosses (Defense wave 7, story stages 5, 10 and 15).
-- Every player in the group gets one random attachment. Put on weapons at the workbench.
-- An attachment fits every weapon, as long as the slot matches.

export type StatId = "Accuracy" | "Range" | "Damage" | "Spread" | "MagazineSize" | "ReloadTime" | "FireRate" | "Recoil"

export type SlotConfig = {
	displayName: string,
	stats: { StatId }, -- one of these is rolled as the bonus
}

export type RarityConfig = {
	displayName: string,
	color: Color3,
	minBonus: number, -- fraction, 0.02 = 2%
	maxBonus: number,
	secondBonus: boolean, -- also rolls a second bonus from the same slot
	scrapCoins: number, -- coins when dismantled at the workbench
}

local Attachments = {
	inventoryLimit = 30,

	slotOrder = { "Sight", "Barrel", "Magazine", "Grip" },
	slots = {
		Sight = { displayName = "Vizier", stats = { "Accuracy", "Range" } },
		Barrel = { displayName = "Loop", stats = { "Damage", "Spread" } },
		Magazine = { displayName = "Magazijn", stats = { "MagazineSize", "ReloadTime" } },
		Grip = { displayName = "Grip", stats = { "FireRate", "Recoil" } },
	} :: { [string]: SlotConfig },

	-- How each stat is shown. "less" stats lower the weapon value (e.g. -8% reload time).
	stats = {
		Accuracy = { displayName = "nauwkeurigheid", less = false },
		Range = { displayName = "bereik", less = false },
		Damage = { displayName = "schade", less = false },
		Spread = { displayName = "spreiding", less = true },
		MagazineSize = { displayName = "magazijn", less = false },
		ReloadTime = { displayName = "herlaadtijd", less = true },
		FireRate = { displayName = "vuursnelheid", less = false },
		Recoil = { displayName = "terugslag", less = true },
	} :: { [StatId]: { displayName: string, less: boolean } },

	rarityOrder = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" },
	rarities = {
		Common = { displayName = "Gewoon", color = Color3.fromRGB(190, 190, 190), minBonus = 0.02, maxBonus = 0.05, secondBonus = false, scrapCoins = 25 },
		Uncommon = { displayName = "Ongewoon", color = Color3.fromRGB(110, 200, 90), minBonus = 0.05, maxBonus = 0.08, secondBonus = false, scrapCoins = 60 },
		Rare = { displayName = "Zeldzaam", color = Color3.fromRGB(70, 140, 235), minBonus = 0.08, maxBonus = 0.12, secondBonus = false, scrapCoins = 150 },
		Epic = { displayName = "Episch", color = Color3.fromRGB(170, 90, 230), minBonus = 0.12, maxBonus = 0.17, secondBonus = false, scrapCoins = 400 },
		Legendary = { displayName = "Legendarisch", color = Color3.fromRGB(245, 170, 40), minBonus = 0.17, maxBonus = 0.23, secondBonus = false, scrapCoins = 900 },
		Mythic = { displayName = "Mythisch", color = Color3.fromRGB(235, 60, 90), minBonus = 0.23, maxBonus = 0.30, secondBonus = true, scrapCoins = 2000 },
	} :: { [string]: RarityConfig },

	-- Drop chances per difficulty, in percent (each column adds up to 100).
	-- Story bosses use Normal.
	chances = {
		Normal = { Common = 50, Uncommon = 30, Rare = 15, Epic = 4.5, Legendary = 0.5, Mythic = 0 },
		Hard = { Common = 25, Uncommon = 35, Rare = 25, Epic = 12, Legendary = 2.8, Mythic = 0.2 },
		Nightmare = { Common = 0, Uncommon = 20, Rare = 35, Epic = 30, Legendary = 13, Mythic = 2 },
	} :: { [string]: { [string]: number } },
	storyDifficulty = "Normal",
}

return Attachments
