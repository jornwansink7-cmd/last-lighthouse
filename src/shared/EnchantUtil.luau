--!strict
-- Enchantments (Config/Enchantments): rolling one, the price, texts, and what all enchantments on a
-- weapon do together. Shared, so the menu shows exactly what the server uses. The enchantments
-- themselves are saved on the attachment (AttachmentUtil: enchants, enchantsOf, places).

local AttachmentUtil = require(script.Parent.AttachmentUtil)
local Enchantments = require(script.Parent.Config.Enchantments)

type Attachment = AttachmentUtil.Attachment
type Enchant = AttachmentUtil.Enchant

-- What all enchantments on one weapon do: the level of every kind (added up, at most maxLevel) and
-- the combinations that are complete.
export type Effects = {
	levels: { [string]: number },
	combos: { [string]: boolean },
	any: boolean,
}

local EnchantUtil = {}

local function pick(keys: { any }, weights: { [any]: number }, random: Random): any
	local total = 0
	for _, key in keys do
		total += weights[key] or 0
	end
	local roll = random:NextNumber(0, total)
	for _, key in keys do
		roll -= weights[key] or 0
		if roll <= 0 and (weights[key] or 0) > 0 then
			return key
		end
	end
	return keys[#keys]
end

-- The chance of every kind and of every level in percent; the two are rolled apart.
function EnchantUtil.chances(): ({ [string]: number }, { number })
	local kinds: { [string]: number } = {}
	local kindTotal, levelTotal = 0, 0
	for _, config in Enchantments.kinds do
		kindTotal += config.chance
	end
	for kind, config in Enchantments.kinds do
		kinds[kind] = config.chance / kindTotal * 100
	end
	local levels: { number } = {}
	for _, chance in Enchantments.levelChances do
		levelTotal += chance
	end
	for level, chance in Enchantments.levelChances do
		levels[level] = chance / levelTotal * 100
	end
	return kinds, levels
end

-- A random enchantment (see EnchantUtil.chances).
function EnchantUtil.roll(random: Random): Enchant
	local kinds, chances = EnchantUtil.chances()
	local levels: { number } = {}
	for level in chances do
		table.insert(levels, level)
	end
	return {
		kind = pick(Enchantments.kindOrder, kinds, random),
		level = pick(levels, chances, random),
	}
end

-- Schroot to enchant an empty place, and to empty a full one.
function EnchantUtil.cost(attachment: Attachment): number
	return Enchantments.cost[attachment.rarity] or 0
end

function EnchantUtil.removeCost(attachment: Attachment): number
	return math.floor(EnchantUtil.cost(attachment) * Enchantments.removeFactor + 0.5)
end

-- Whether there is an empty place for an enchantment.
function EnchantUtil.hasRoom(attachment: Attachment): boolean
	return #AttachmentUtil.enchantsOf(attachment) < AttachmentUtil.places(attachment)
end

-- "Vuur II"
function EnchantUtil.name(enchant: Enchant): string
	local kind = Enchantments.kinds[enchant.kind]
	return `{if kind then kind.displayName else enchant.kind} {Enchantments.levelNames[enchant.level] or tostring(enchant.level)}`
end

function EnchantUtil.color(kind: string): Color3
	local config = Enchantments.kinds[kind]
	return if config then config.color else Color3.new(1, 1, 1)
end

-- The value of a kind at a level as the menu shows it: "20%", "72%" or "5".
local function valueText(kind: string, level: number): string
	local value = Enchantments.kinds[kind].values[level]
	if kind == "Poison" then
		return tostring(value)
	end
	local percent = string.gsub(tostring(math.floor(value * 1000 + 0.5) / 10), "%.", ",")
	return `{percent}%`
end

-- What it does, e.g. "Steekt vijanden in brand: 20% van je schade per seconde, 3 s lang".
function EnchantUtil.describe(kind: string, level: number): string
	local config = Enchantments.kinds[kind]
	if not config then
		return ""
	end
	local value = string.gsub(valueText(kind, math.clamp(level, 1, Enchantments.maxLevel)), "%%", "%%%%") -- "%" is special in a replacement
	local text = string.gsub(config.summary, "{v}", value)
	return text
end

-- The same with the values of all levels: "... 12% / 20% / 30% van je schade ...".
function EnchantUtil.describeAll(kind: string): string
	local values = {}
	for level = 1, Enchantments.maxLevel do
		table.insert(values, valueText(kind, level))
	end
	local joined = string.gsub(table.concat(values, " / "), "%%", "%%%%")
	local text = string.gsub(Enchantments.kinds[kind].summary, "{v}", joined)
	return text
end

-- All enchantments on the attachments of one weapon together.
function EnchantUtil.forWeapon(collection: AttachmentUtil.Collection, weaponId: string): Effects
	local levels: { [string]: number } = {}
	local any = false
	for _, attachment in AttachmentUtil.onWeapon(collection, weaponId) do
		for _, enchant in AttachmentUtil.enchantsOf(attachment) do
			levels[enchant.kind] = math.min(Enchantments.maxLevel, (levels[enchant.kind] or 0) + enchant.level)
			any = true
		end
	end
	local combos: { [string]: boolean } = {}
	for comboId, combo in Enchantments.combos do
		local complete = true
		for _, kind in combo.kinds do
			if not levels[kind] then
				complete = false
			end
		end
		if complete then
			combos[comboId] = true
		end
	end
	return { levels = levels, combos = combos, any = any }
end

-- The value of a kind on this weapon (0 / nil when it has none).
function EnchantUtil.value(effects: Effects, kind: string): number?
	local level = effects.levels[kind]
	return if level then Enchantments.kinds[kind].values[level] else nil
end

-- The chance of a chance effect per hit, lower for weapons that hit many times per second.
function EnchantUtil.procChance(chance: number, fireRate: number, pellets: number): number
	local shots = math.max(0.1, fireRate * math.max(1, pellets))
	return chance * math.min(1, Enchantments.procShots / shots)
end

return EnchantUtil
