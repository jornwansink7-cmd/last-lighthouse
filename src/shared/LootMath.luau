--!strict
-- Pure loot calculations shared by server and client: chances, mod values,
-- descriptions and weapon stats with mods. The server does all random rolls.

local Loot = require(script.Parent.Config.Loot)
local Mods = require(script.Parent.Config.Mods)
local Rarities = require(script.Parent.Config.Rarities)
local Weapons = require(script.Parent.Config.Weapons)

export type Item = {
	id: string,
	kind: string, -- "Mod" (lenses follow in Phase 6b)
	modType: string, -- key in Config/Mods
	rarity: string, -- id in Config/Rarities
	grade: string, -- "D" .. "S"
	value: number, -- 0.12 = 12%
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

function LootMath.modValue(modType: string, rarityId: string, gradeId: string): number
	local mod = Mods.list[modType]
	local rarity = LootMath.getRarity(rarityId)
	local grade = LootMath.getGrade(gradeId)
	if not mod or not rarity or not grade then
		return 0
	end
	local value = mod.baseValue * rarity.statMultiplier * grade.statMultiplier
	return math.floor(value * 1000 + 0.5) / 1000
end

function LootMath.getItemName(item: Item): string
	local mod = Mods.list[item.modType]
	return if mod then mod.displayName else item.modType
end

-- e.g. "+12% schade" or "-8% herlaadtijd"
function LootMath.describeItem(item: Item): string
	local mod = Mods.list[item.modType]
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
		local mod = Mods.list[item.modType]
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
		damage = increased("damage", base.damage),
		fireRate = increased("fireRate", base.fireRate),
		magazineSize = math.floor(increased("magazineSize", base.magazineSize) + 0.5),
		reloadTime = decreased("reloadTime", base.reloadTime),
		spread = decreased("spread", base.spread),
		range = base.range,
	}
end

return LootMath
