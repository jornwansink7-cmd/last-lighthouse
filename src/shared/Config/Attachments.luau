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
	bonus: number, -- fraction, 0.05 = 5%; always the same for this rarity
	secondBonus: boolean, -- also gives the slot's mythicStat
}

-- Chances in percent (together 100) at the very first level and at the very last one.
export type Rising = { first: { [string]: number }, last: { [string]: number } }

local function byTier(f: number, e: number, d: number, c: number, b: number, a: number, s: number, ss: number, sss: number): { [string]: number }
	return { F = f, E = e, D = d, C = c, B = b, A = a, S = s, SS = ss, SSS = sss }
end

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
	setBonus = 0.25, -- extra damage when every slot of a weapon is filled, whatever the rarities
	mythicFactor = 0.5, -- the Mythic second bonus is this part of the rarity's bonus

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
		Common = { displayName = "Gewoon", deName = "Gewone", color = Color3.fromRGB(190, 190, 190), bonus = 0.05, secondBonus = false },
		Uncommon = { displayName = "Ongewoon", deName = "Ongewone", color = Color3.fromRGB(110, 200, 90), bonus = 0.08, secondBonus = false },
		Rare = { displayName = "Zeldzaam", deName = "Zeldzame", color = Color3.fromRGB(70, 140, 235), bonus = 0.12, secondBonus = false },
		Epic = { displayName = "Episch", deName = "Epische", color = Color3.fromRGB(170, 90, 230), bonus = 0.17, secondBonus = false },
		Legendary = { displayName = "Legendarisch", deName = "Legendarische", color = Color3.fromRGB(245, 170, 40), bonus = 0.23, secondBonus = false },
		Mythic = { displayName = "Mythisch", deName = "Mythische", color = Color3.fromRGB(235, 60, 90), bonus = 0.30, secondBonus = true },
		-- Only from winning on Nightmare (see rarityChances, Reroll.topRarity and Endless.topRarity).
		Divine = { displayName = "Goddelijk", deName = "Goddelijke", color = Color3.fromRGB(255, 224, 70), bonus = 0.40, secondBonus = true },
	} :: { [string]: RarityConfig },

	-- The tier multiplies the rarity's bonus: Epic F +17% becomes Epic SSS +34%.
	tierFactors = { F = 1, E = 1.08, D = 1.16, C = 1.25, B = 1.33, A = 1.42, S = 1.5, SS = 1.75, SSS = 2 } :: { [string]: number },
	-- Coins for dismantling one at the workbench (or when the inventory is full): fixed, the same for
	-- every player, however far they are.
	--              tier:   F      E      D      C      B       A       S       SS      SSS
	scrapCoins = {
		Common = byTier(20, 30, 40, 60, 100, 160, 250, 400, 800),
		Uncommon = byTier(50, 75, 100, 150, 250, 400, 600, 1_000, 2_000),
		Rare = byTier(150, 225, 300, 450, 750, 1_200, 1_800, 3_000, 6_000),
		Epic = byTier(500, 750, 1_000, 1_500, 2_500, 4_000, 6_000, 10_000, 20_000),
		Legendary = byTier(1_500, 2_250, 3_000, 4_500, 7_500, 12_000, 18_000, 30_000, 60_000),
		Mythic = byTier(5_000, 7_500, 10_000, 15_000, 25_000, 40_000, 60_000, 100_000, 200_000),
		Divine = byTier(15_000, 22_500, 30_000, 45_000, 75_000, 120_000, 180_000, 300_000, 600_000),
	} :: { [string]: { [string]: number } },

	-- Chances per difficulty. They rise with every level of Defense (the higher levels count as further:
	-- DefenseLevels.attachmentsAhead) and with every location:
	-- `first` = location 1 level 1, `last` = location 10 level 7, evenly in between (AttachmentUtil.progress).
	-- `last` must be better than `first`, and a harder difficulty better than an easier one.
	-- The tier, rolled apart from the rarity:
	tierChances = {
		Normal = {
			first = { F = 40, E = 26, D = 17, C = 9, B = 5, A = 2, S = 0.8, SS = 0.2, SSS = 0 },
			last = { F = 20, E = 20, D = 19, C = 16, B = 11, A = 7, S = 4.2, SS = 2, SSS = 0.8 },
		},
		Hard = {
			first = { F = 32, E = 26, D = 18, C = 12, B = 7, A = 3.3, S = 1.3, SS = 0.4, SSS = 0 },
			last = { F = 10, E = 14, D = 18, C = 19, B = 16, A = 11, S = 7, SS = 3.5, SSS = 1.5 },
		},
		Nightmare = {
			first = { F = 24, E = 24, D = 20, C = 15, B = 9, A = 5, S = 2.2, SS = 0.7, SSS = 0.1 },
			last = { F = 3, E = 7, D = 13, C = 19, B = 20, A = 17, S = 12, SS = 6, SSS = 3 },
		},
	} :: { [string]: Rising },
	-- The best rarities do not exist yet in the first locations, on any difficulty (they get chance 0 there).
	rarityFromLocation = { Legendary = 2, Mythic = 2, Divine = 2 } :: { [string]: number },
	-- Mythic only on Hard and Nightmare, Divine only on Nightmare.
	rarityChances = {
		Normal = {
			first = { Common = 72, Uncommon = 22, Rare = 5.5, Epic = 0.5, Legendary = 0, Mythic = 0, Divine = 0 },
			last = { Common = 25, Uncommon = 33, Rare = 28, Epic = 11.5, Legendary = 2.5, Mythic = 0, Divine = 0 },
		},
		Hard = {
			first = { Common = 50, Uncommon = 33, Rare = 14, Epic = 3, Legendary = 0, Mythic = 0, Divine = 0 },
			last = { Common = 5, Uncommon = 22, Rare = 36, Epic = 26, Legendary = 9, Mythic = 2, Divine = 0 },
		},
		Nightmare = {
			first = { Common = 25, Uncommon = 37, Rare = 27, Epic = 10, Legendary = 1, Mythic = 0, Divine = 0 },
			last = { Common = 0, Uncommon = 8, Rare = 30, Epic = 36, Legendary = 19, Mythic = 6, Divine = 1 },
		},
	} :: { [string]: Rising },
	endlessLevel = 4, -- endless mode has no levels: its attachments use the chances of this one
	-- Luck (the potion) makes this rarity and the better ones more likely: times
	-- luck ^ (luckStep x how many rarities up, this one is 1). Together they stay 100%.
	luckFrom = "Rare",
	luckStep = 0.5,
}

return Attachments
