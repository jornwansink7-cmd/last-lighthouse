--!strict
-- Pure loot calculations shared by server and client: chances, mod values,
-- descriptions and weapon stats with mods. The server does all random rolls.

local Lenses = require(script.Parent.Config.Lenses)
local Loot = require(script.Parent.Config.Loot)
local Mods = require(script.Parent.Config.Mods)
local Rarities = require(script.Parent.Config.Rarities)
local Weapons = require(script.Parent.Config.Weapons)

export type Item = {
	id: string,
	kind: string, -- "Mod" or "Lens"
	subtype: string, -- key in Config/Mods (Mod) or Config/Lenses (Lens)
	rarity: string, -- id in Config/Rarities
	grade: string, -- "D" .. "S"
	value: number, -- mods: 0.12 = 12%; Burn lens: damage per second; Freeze lens: extra slowdown
}

local LootMath = {}

function LootMath.getSmeltOption(pieces: number): Loot.SmeltOption?
	for _, option in Loot.smeltOptions do
		if option.pieces == pieces then
			return option
		end
	end
	return nil
end

function LootMath.getLuck(pieces: number, highTide: boolean): number
	local option = LootMath.getSmeltOption(pieces)
	local luck = if option then option.luck else 1
	return if highTide then luck * Loot.tideLuckMultiplier else luck
end

-- Chance (0-1) for every rarity tier, in Rarities.tiers order.
function LootMath.getChances(luck: number): { number }
	local weights: { number } = {}
	local total = 0
	for index, tier in Rarities.tiers do
		local weight = tier.weight * luck ^ (Rarities.luckExponentPerTier * (index - 1))
		weights[index] = weight
		total += weight
	end
	for index, weight in weights do
		weights[index] = weight / total
	end
	return weights
end

-- Picks an index from a list of weights using a roll in [0, 1).
function LootMath.pickIndex(weights: { number }, roll: number): number
	local total = 0
	for _, weight in weights do
		total += weight
	end
	local target = roll * total
	for index, weight in weights do
		target -= weight
		if target < 0 then
			return index
		end
	end
	return #weights
end

function LootMath.getRarity(id: string): Rarities.RarityConfig?
	for _, tier in Rarities.tiers do
		if tier.id == id then
			return tier
		end
	end
	return nil
end

function LootMath.getGrade(id: string): Rarities.GradeConfig?
	for _, grade in Rarities.grades do
		if grade.id == id then
			return grade
		end
	end
	return nil
end

local function multiplier(rarityId: string, gradeId: string): number?
	local rarity = LootMath.getRarity(rarityId)
	local grade = LootMath.getGrade(gradeId)
	if not rarity or not grade then
		return nil
	end
	return rarity.statMultiplier * grade.statMultiplier
end

-- How strong an item is compared to others of its kind (rarity x grade).
function LootMath.getStrength(item: Item): number
	return multiplier(item.rarity, item.grade) or 0
end

function LootMath.itemValue(kind: string, subtype: string, rarityId: string, gradeId: string): number
	local mult = multiplier(rarityId, gradeId)
	if not mult then
		return 0
	end
	if kind == "Lens" then
		local lens = Lenses.list[subtype]
		if not lens then
			return 0
		end
		return math.floor(math.min(lens.maxValue, lens.baseValue * mult) * 1000 + 0.5) / 1000
	end
	local mod = Mods.list[subtype]
	if not mod then
		return 0
	end
	return math.floor(mod.baseValue * mult * 1000 + 0.5) / 1000
end

-- Chance (0-1) of getting a pearl when smelting this many pieces.
function LootMath.getPearlChance(pieces: number): number
	return math.clamp(Loot.pearlChanceBase + Loot.pearlChancePerPiece * pieces, 0, 1)
end

function LootMath.getItemName(item: Item): string
	if item.kind == "Lens" then
		local lens = Lenses.list[item.subtype]
		return if lens then lens.displayName else item.subtype
	end
	local mod = Mods.list[item.subtype]
	return if mod then mod.displayName else item.subtype
end

-- e.g. "+12% schade", "-8% herlaadtijd", "6 brandschade/s", "+15% extra vertraging"
function LootMath.describeItem(item: Item): string
	if item.kind == "Lens" then
		if item.subtype == "Burn" then
			return `{math.floor(item.value * 10 + 0.5) / 10} brandschade/s`
		end
		return `+{math.floor(item.value * 100 + 0.5)}% extra vertraging`
	end
	local mod = Mods.list[item.subtype]
	if not mod then
		return ""
	end
	local sign = if mod.direction == "decrease" then "-" else "+"
	return `{sign}{math.floor(item.value * 100 + 0.5)}% {mod.label}`
end

-- A weapon's stats after applying the given mods.
function LootMath.computeWeaponStats(base: Weapons.WeaponConfig, mods: { Item }): Weapons.WeaponConfig
	local bonus: { [string]: number } = {}
	for _, item in mods do
		local mod = if item.kind == "Mod" then Mods.list[item.subtype] else nil
		if mod then
			bonus[mod.stat] = (bonus[mod.stat] or 0) + item.value
		end
	end
	local function increased(stat: string, value: number): number
		return value * (1 + (bonus[stat] or 0))
	end
	local function decreased(stat: string, value: number): number
		return value * math.max(Mods.minMultiplier, 1 - (bonus[stat] or 0))
	end

	return {
		displayName = base.displayName,
		description = base.description,
		slot = base.slot,
		price = base.price,
		pellets = base.pellets,
		pierce = base.pierce,
		explosionRadius = base.explosionRadius,
		damage = increased("damage", base.damage),
		fireRate = increased("fireRate", base.fireRate),
		magazineSize = math.floor(increased("magazineSize", base.magazineSize) + 0.5),
		reloadTime = decreased("reloadTime", base.reloadTime),
		spread = decreased("spread", base.spread),
		range = base.range,
	}
end

return LootMath
