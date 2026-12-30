--!strict
-- Attachments: every player in the group gets one random attachment for winning Defense (all waves),
-- every time again. Further locations and harder difficulties give better chances. Put on weapons at the workbench.
-- An attachment fits every weapon, as long as the slot matches.
-- Every attachment has a rarity and, rolled apart from it, a tier (F..SSS, the letters and colours of
-- Config/WeaponTiers): the rarity sets the bonus, the tier multiplies it (tierFactors).

export type StatId = "Accuracy" | "Damage" | "MagazineSize" | "ReloadTime" | "FireRate" | "Stability" | "CritChance"

export type SlotConfig = {
	displayName: string,
	neuter: boolean, -- "het"-word: "Episch vizier"; otherwise "Epische loop"
	stat: StatId, -- the bonus of this slot
	mythicStat: StatId, -- Mythic and Divine: a second, smaller bonus that fits the slot (mythicFactor)
	summary: string, -- what it does, for the list of all attachments
}

export type RarityConfig = {
	displayName: string, -- before a "het"-word (Gewoon magazijn)
	deName: string, -- before a "de"-word (Gewone kolf)
	color: Color3,
	minBonus: number, -- fraction, 0.02 = 2%
	maxBonus: number,
	secondBonus: boolean, -- also rolls the slot's mythicStat
	scrapCoins: number, -- coins when dismantled at the workbench
}

-- The chances for locations up to `lastLocation` (number in DefenseLocations.list).
export type ChanceGroup = {
	lastLocation: number,
	chances: { [string]: { [string]: number } }, -- difficulty -> rarity -> percent (together 100)
}

local Attachments = {
	inventoryLimit = 30,
	inventoryLimitPass = 60, -- with the shop pass MoreSpace
	-- (the limit in use: player attribute InventoryLimit)

	-- Seven slots on every weapon, each with its own bonus.
	slotOrder = { "Sight", "Barrel", "Magazine", "Foregrip", "RearGrip", "Stock", "Laser" },
	slots = {
		Sight = { displayName = "Vizier", neuter = true, stat = "Accuracy", mythicStat = "CritChance", summary = "Je kogels gaan rechter, met en zonder richten. Bij richten kijk je door de ring." },
		Barrel = { displayName = "Loop", neuter = false, stat = "Damage", mythicStat = "Stability", summary = "Een demper op de loop: meer schade per kogel." },
		Magazine = { displayName = "Magazijn", neuter = true, stat = "MagazineSize", mythicStat = "ReloadTime", summary = "Een groter magazijn: meer kogels voor je moet herladen." },
		Foregrip = { displayName = "Voorgreep", neuter = false, stat = "Stability", mythicStat = "Accuracy", summary = "Een handvat onder de loop: je wapen springt minder omhoog bij elk schot." },
		RearGrip = { displayName = "Achtergreep", neuter = false, stat = "ReloadTime", mythicStat = "Stability", summary = "Een rubberen greep: je herlaadt sneller." },
		Stock = { displayName = "Kolf", neuter = false, stat = "FireRate", mythicStat = "Accuracy", summary = "Een stootkussen achterop: je schiet sneller." },
		Laser = { displayName = "Laser", neuter = false, stat = "CritChance", mythicStat = "Accuracy", summary = "Een laser op de zijkant: kans op een kritieke treffer, die dubbele schade doet." },
	} :: { [string]: SlotConfig },
	mythicFactor = 0.5, -- the Mythic second bonus is this part of a normal roll

	-- How each stat is shown. "less" stats lower the weapon value (e.g. -8% reload time).
	-- Accuracy lowers spread (hip and aiming), Stability the recoil, CritChance is the chance of a
	-- critical hit (criticalMultiplier damage, at most maxCritChance).
	stats = {
		Accuracy = { displayName = "nauwkeurigheid", less = false },
		Damage = { displayName = "schade", less = false },
		MagazineSize = { displayName = "magazijn", less = false },
		ReloadTime = { displayName = "herlaadtijd", less = true },
		FireRate = { displayName = "vuursnelheid", less = false },
		Stability = { displayName = "stabiliteit", less = false },
		CritChance = { displayName = "kans op kritiek", less = false },
	} :: { [StatId]: { displayName: string, less: boolean } },
	criticalMultiplier = 2,
	maxCritChance = 0.75,
	maxReloadBonus = 0.9, -- a reload always keeps at least a tenth of its time

	-- Attachments saved with the old four slots ("slot/stat" -> new slot and stat); same rarity, tier and bonus.
	legacy = {
		["Sight/Accuracy"] = { slot = "Sight", stat = "Accuracy" },
		["Sight/Range"] = { slot = "Sight", stat = "Accuracy" },
		["Barrel/Damage"] = { slot = "Barrel", stat = "Damage" },
		["Barrel/Spread"] = { slot = "Barrel", stat = "Damage" },
		["Magazine/MagazineSize"] = { slot = "Magazine", stat = "MagazineSize" },
		["Magazine/ReloadTime"] = { slot = "RearGrip", stat = "ReloadTime" },
		["Grip/FireRate"] = { slot = "Stock", stat = "FireRate" },
		["Grip/Recoil"] = { slot = "Foregrip", stat = "Stability" },
	} :: { [string]: { slot: string, stat: StatId } },

	rarityOrder = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Divine" },
	rarities = {
		Common = { displayName = "Gewoon", deName = "Gewone", color = Color3.fromRGB(190, 190, 190), minBonus = 0.02, maxBonus = 0.05, secondBonus = false, scrapCoins = 25 },
		Uncommon = { displayName = "Ongewoon", deName = "Ongewone", color = Color3.fromRGB(110, 200, 90), minBonus = 0.05, maxBonus = 0.08, secondBonus = false, scrapCoins = 60 },
		Rare = { displayName = "Zeldzaam", deName = "Zeldzame", color = Color3.fromRGB(70, 140, 235), minBonus = 0.08, maxBonus = 0.12, secondBonus = false, scrapCoins = 150 },
		Epic = { displayName = "Episch", deName = "Epische", color = Color3.fromRGB(170, 90, 230), minBonus = 0.12, maxBonus = 0.17, secondBonus = false, scrapCoins = 400 },
		Legendary = { displayName = "Legendarisch", deName = "Legendarische", color = Color3.fromRGB(245, 170, 40), minBonus = 0.17, maxBonus = 0.23, secondBonus = false, scrapCoins = 900 },
		Mythic = { displayName = "Mythisch", deName = "Mythische", color = Color3.fromRGB(235, 60, 90), minBonus = 0.23, maxBonus = 0.30, secondBonus = true, scrapCoins = 2000 },
		-- Only from winning on Nightmare (see chanceGroups, Reroll.topRarity and Endless.topRarity).
		Divine = { displayName = "Goddelijk", deName = "Goddelijke", color = Color3.fromRGB(255, 224, 70), minBonus = 0.30, maxBonus = 0.40, secondBonus = true, scrapCoins = 5000 },
	} :: { [string]: RarityConfig },

	-- The tier multiplies the rarity's bonus: Common F +4% becomes Common S +6%.
	tierFactors = { F = 1, E = 1.08, D = 1.16, C = 1.25, B = 1.33, A = 1.42, S = 1.5, SS = 1.75, SSS = 2 } :: { [string]: number },
	-- Chances of every tier in percent (together 100), per difficulty; rolled apart from the rarity.
	tierChances = {
		Normal = { F = 30, E = 22, D = 17, C = 12, B = 8, A = 5, S = 3.5, SS = 1.8, SSS = 0.7 },
		Hard = { F = 22, E = 21, D = 18, C = 14, B = 10, A = 7, S = 4.6, SS = 2.4, SSS = 1 },
		Nightmare = { F = 14, E = 18, D = 18, C = 16, B = 13, A = 9.5, S = 6.5, SS = 3.5, SSS = 1.5 },
	} :: { [string]: { [string]: number } },
	-- Chances in percent, per group of locations.
	-- A Defense level makes this rarity and the better ones more or less likely (DefenseLevels.attachmentLuck):
	-- times luck ^ (luckStep x how many rarities up, this one is 1). Together they stay 100%.
	luckFrom = "Rare",
	luckStep = 0.5,
	chanceGroups = {
		{
			lastLocation = 3,
			chances = {
				Normal = { Common = 50, Uncommon = 30, Rare = 15, Epic = 4.5, Legendary = 0.5, Mythic = 0, Divine = 0 },
				Hard = { Common = 25, Uncommon = 35, Rare = 25, Epic = 12, Legendary = 2.8, Mythic = 0.2, Divine = 0 },
				Nightmare = { Common = 0, Uncommon = 19.7, Rare = 35, Epic = 30, Legendary = 13, Mythic = 2, Divine = 0.3 },
			},
		},
		{
			lastLocation = 6,
			chances = {
				Normal = { Common = 40, Uncommon = 32, Rare = 20, Epic = 7, Legendary = 1, Mythic = 0, Divine = 0 },
				Hard = { Common = 18, Uncommon = 32, Rare = 29, Epic = 16, Legendary = 4.5, Mythic = 0.5, Divine = 0 },
				Nightmare = { Common = 0, Uncommon = 11.4, Rare = 33, Epic = 34, Legendary = 18, Mythic = 3, Divine = 0.6 },
			},
		},
		{
			lastLocation = 10,
			chances = {
				Normal = { Common = 30, Uncommon = 33, Rare = 25, Epic = 10, Legendary = 1.9, Mythic = 0.1, Divine = 0 },
				Hard = { Common = 10, Uncommon = 30, Rare = 32, Epic = 20, Legendary = 7, Mythic = 1, Divine = 0 },
				Nightmare = { Common = 0, Uncommon = 4, Rare = 30, Epic = 37, Legendary = 23, Mythic = 5, Divine = 1 },
			},
		},
	} :: { ChanceGroup },
}

return Attachments
