--!strict
-- Attachments (Config/Attachments): rolling a new one, describing it and adding the bonuses
-- and the weapon's tier to its stats. Shared, so the client shows exactly the numbers the server uses.
-- The server sends a player's attachments to the client as the JSON attribute
-- "AttachmentData" (see encode/decode and GameState.PlayerAttributes).

local HttpService = game:GetService("HttpService")

local Attachments = require(script.Parent.Config.Attachments)
local DefenseLevels = require(script.Parent.Config.DefenseLevels)
local DefenseLocations = require(script.Parent.Config.DefenseLocations)
local Enchantments = require(script.Parent.Config.Enchantments)
local WeaponTiers = require(script.Parent.Config.WeaponTiers)
local Weapons = require(script.Parent.Config.Weapons)
local GameState = require(script.Parent.GameState)
local NumberFormat = require(script.Parent.NumberFormat)
local Reroll = require(script.Parent.Config.Reroll)
local WeaponUtil = require(script.Parent.WeaponUtil)

-- One enchantment from the wizard (Config/Enchantments): a kind and a level 1..3.
export type Enchant = { kind: string, level: number }

export type Attachment = {
	id: string,
	slot: string, -- key in Config/Attachments.slots
	rarity: string, -- key in Config/Attachments.rarities
	tier: string, -- F..SSS (Config/WeaponTiers.order): multiplies the bonuses (Attachments.tierFactors)
	stat: string, -- one of the slot's stats
	bonus: number, -- fraction, 0.05 = 5%, before the tier (see AttachmentUtil.bonusOf)
	stat2: string, -- Mythic and Divine: the slot's other stat; "" otherwise
	bonus2: number,
	enchants: { Enchant }?, -- nil or empty = none; at most Enchantments.places (see AttachmentUtil.places)
	bound: boolean?, -- from a weapon pack of the shop: no dismantling, no reroll, takes no inventory room
}

-- weapon id -> slot -> attachment id
export type Equipped = { [string]: { [string]: string } }

export type Collection = {
	items: { Attachment }, -- every attachment the player has, on a weapon or not
	equipped: Equipped,
	tiers: { [string]: string }, -- owned weapon id -> its tier (Config/WeaponTiers)
	skins: { [string]: string }, -- weapon id -> skin it wears (Config/Skins); only skins the player may wear
}

export type SortMode = "Best" | "Slot" | "Tier"

local LOCATIONS = #DefenseLocations.list

local AttachmentUtil = {}

-- How far a level of Defense is: 0 = location 1 level 1, 1 = location 10 level 7. Without a level (endless): Attachments.endlessLevel.
-- A higher level counts as further than it is (attachmentsAhead).
function AttachmentUtil.progress(location: number, level: number?): number
	local perLocation = #DefenseLevels.list
	local ahead = if level then DefenseLevels.list[level].attachmentsAhead else 0
	local place = (location - 1) * perLocation + (level or Attachments.endlessLevel) - 1 + ahead
	return math.clamp(place / (LOCATIONS * perLocation - 1), 0, 1)
end

-- Chances that rise from the first level to the last, at this progress (0-1).
local function rising(chances: Attachments.Rising, progress: number): { [string]: number }
	local result: { [string]: number } = {}
	for id, first in chances.first do
		result[id] = first + (chances.last[id] - first) * progress
	end
	return result
end

-- The chance of every tier (percent), rolled apart from the rarity.
function AttachmentUtil.tierChances(location: number, difficultyId: string, level: number?): { [string]: number }
	return rising(Attachments.tierChances[difficultyId], AttachmentUtil.progress(location, level))
end

-- The chance of every rarity (percent) for winning this level (nil = endless) of a location (its number) on this difficulty.
-- `luck` (default 1) multiplies the chances of the better ones (Attachments.luckFrom).
-- `top`: nothing better than this rarity.
function AttachmentUtil.chances(location: number, difficultyId: string, level: number?, luck: number?, top: string?): { [string]: number }
	local base = rising(Attachments.rarityChances[difficultyId], AttachmentUtil.progress(location, level))
	local better = table.find(Attachments.rarityOrder, Attachments.luckFrom) or 1
	local last = if top then AttachmentUtil.rarityRank(top) else #Attachments.rarityOrder
	local result: { [string]: number } = {}
	local total = 0
	for index, rarityId in Attachments.rarityOrder do
		local up = math.max(index - better + 1, 0)
		local tooEarly = location < (Attachments.rarityFromLocation[rarityId] or 1)
		result[rarityId] = if index > last or tooEarly then 0 else base[rarityId] * (luck or 1) ^ (Attachments.luckStep * up)
		total += result[rarityId]
	end
	for rarityId, chance in result do
		result[rarityId] = chance / total * 100
	end
	return result
end

local function pickRarity(location: number, difficultyId: string, level: number?, random: Random, luck: number?, top: string?): string
	local chances = AttachmentUtil.chances(location, difficultyId, level, luck, top)
	local total = 0
	for _, rarityId in Attachments.rarityOrder do
		total += chances[rarityId] or 0
	end
	local roll = random:NextNumber(0, total)
	for _, rarityId in Attachments.rarityOrder do
		roll -= chances[rarityId] or 0
		if roll <= 0 and (chances[rarityId] or 0) > 0 then
			return rarityId
		end
	end
	return Attachments.rarityOrder[1]
end

-- A tier drawn with these chances (AttachmentUtil.tierChances).
function AttachmentUtil.rollTier(chances: { [string]: number }, random: Random): string
	local total = 0
	for _, tierId in WeaponTiers.order do
		total += chances[tierId] or 0
	end
	local roll = random:NextNumber(0, total)
	for _, tierId in WeaponTiers.order do
		roll -= chances[tierId] or 0
		if roll <= 0 and (chances[tierId] or 0) > 0 then
			return tierId
		end
	end
	return WeaponTiers.order[1]
end

-- The tier of an attachment; one saved before tiers existed counts as F.
function AttachmentUtil.tierOf(attachment: Attachment): string
	local tier = (attachment :: any).tier
	return if typeof(tier) == "string" and Attachments.tierFactors[tier] then tier else WeaponTiers.order[1]
end

-- The bonuses with the tier counted: (first, second).
function AttachmentUtil.bonusOf(attachment: Attachment): (number, number)
	local factor = Attachments.tierFactors[AttachmentUtil.tierOf(attachment)]
	return attachment.bonus * factor, attachment.bonus2 * factor
end

-- Coins for dismantling it: a fixed price per rarity and tier (Attachments.scrapCoins).
function AttachmentUtil.scrapCoins(attachment: Attachment): number
	local prices = Attachments.scrapCoins[attachment.rarity]
	return if prices then prices[AttachmentUtil.tierOf(attachment)] or 0 else 0
end

-- The fixed bonuses of a rarity, before the tier: (first, second; 0 = it has none).
function AttachmentUtil.rarityBonus(rarityId: string): (number, number)
	local rarity = Attachments.rarities[rarityId]
	return rarity.bonus, if rarity.secondBonus then rarity.bonus * Attachments.mythicFactor else 0
end

-- A new random attachment of this rarity and tier (id still empty: DataService gives it one when saving).
function AttachmentUtil.rollWithRarity(rarityId: string, tierId: string, random: Random): Attachment
	local rarity = Attachments.rarities[rarityId]
	local slotId = Attachments.slotOrder[random:NextInteger(1, #Attachments.slotOrder)]
	local slot = Attachments.slots[slotId]
	local bonus, bonus2 = AttachmentUtil.rarityBonus(rarityId)
	return {
		id = "",
		slot = slotId,
		rarity = rarityId,
		tier = tierId,
		stat = slot.stat,
		bonus = bonus,
		stat2 = if rarity.secondBonus then slot.mythicStat else "",
		bonus2 = bonus2,
	}
end

-- How many enchantments fit on it (one, a Mythic two, a Divine three).
function AttachmentUtil.places(attachment: Attachment): number
	return Enchantments.places[attachment.rarity] or Enchantments.places.default
end

-- Its enchantments (a new list; broken entries and those past its places left out).
function AttachmentUtil.enchantsOf(attachment: Attachment): { Enchant }
	local list: { Enchant } = {}
	local saved = (attachment :: any).enchants
	if typeof(saved) ~= "table" then
		return list
	end
	for _, enchant in saved do
		if #list >= AttachmentUtil.places(attachment) then
			break
		end
		if typeof(enchant) == "table" and Enchantments.kinds[enchant.kind] and typeof(enchant.level) == "number"
			and enchant.level >= 1 and enchant.level <= Enchantments.maxLevel and enchant.level % 1 == 0 then
			table.insert(list, { kind = enchant.kind, level = enchant.level })
		end
	end
	return list
end

-- What a reroll at the crow trader costs (Schroot), by the attachment's current rarity.
function AttachmentUtil.rerollCost(attachment: Attachment, mode: string): number
	local tier = Reroll.tierCost[attachment.rarity] or 0
	local rarity = Reroll.rarityCost[attachment.rarity] or 0
	if mode == "Tier" then
		return tier
	elseif mode == "Rarity" then
		return rarity
	end
	return math.floor((tier + rarity) * Reroll.bothFactor + 0.5)
end

local function pickWeighted(keys: { any }, chances: { [any]: number }, random: Random): any
	local total = 0
	for _, key in keys do
		total += chances[key] or 0
	end
	local roll = random:NextNumber(0, total)
	for _, key in keys do
		roll -= chances[key] or 0
		if roll <= 0 and (chances[key] or 0) > 0 then
			return key
		end
	end
	return keys[#keys]
end

-- The chance of every rarity after a reroll, in percent: steps up or down (Config/Reroll.rarityShift),
-- stopping at Common and topRarity.
function AttachmentUtil.rerollChances(rarityId: string): { [string]: number }
	local order = Attachments.rarityOrder
	local current = table.find(order, rarityId) or 1
	local top = math.max(AttachmentUtil.rarityRank(Reroll.topRarity), current)
	local total = 0
	for _, chance in Reroll.rarityShift do
		total += chance
	end
	local result: { [string]: number } = {}
	for shift, chance in Reroll.rarityShift do
		local id = order[math.clamp(current + shift, 1, top)]
		result[id] = (result[id] or 0) + chance / total * 100
	end
	return result
end

function AttachmentUtil.rerollRarity(rarityId: string, random: Random): string
	return pickWeighted(Attachments.rarityOrder, AttachmentUtil.rerollChances(rarityId), random) :: string
end

-- The attachment after a reroll at the crow trader (same id and slot). Tier: a new tier, the bonus
-- stays. Rarity: a new rarity with the bonus of that rarity. Both: both. Returns a new table.
function AttachmentUtil.reroll(attachment: Attachment, mode: string, random: Random): Attachment
	local tierId = AttachmentUtil.tierOf(attachment)
	if mode == "Tier" or mode == "Both" then
		tierId = pickWeighted(WeaponTiers.order, Reroll.tierChances, random) :: string
	end
	local result: Attachment
	if mode == "Rarity" or mode == "Both" then
		result = AttachmentUtil.rollWithRarity(AttachmentUtil.rerollRarity(attachment.rarity, random), tierId, random)
		result.slot = attachment.slot
		local slot = Attachments.slots[attachment.slot]
		result.stat = slot.stat
		if result.stat2 ~= "" then
			result.stat2 = slot.mythicStat
		end
	else
		result = table.clone(attachment)
		result.tier = tierId
	end
	result.id = attachment.id
	-- Enchantments stay (one that drops keeps only the first ones that fit).
	local enchants = AttachmentUtil.enchantsOf(attachment)
	while #enchants > AttachmentUtil.places(result) do
		table.remove(enchants)
	end
	result.enchants = if #enchants > 0 then enchants else nil
	return result
end

-- A new random attachment for winning this level (nil = endless); rarity and tier are rolled apart, both
-- better in later levels and locations and on a harder difficulty. `luck`: see AttachmentUtil.chances. `top`: nothing better than this rarity.
function AttachmentUtil.roll(location: number, difficultyId: string, level: number?, random: Random, luck: number?, top: string?): Attachment
	local rarityId = pickRarity(location, difficultyId, level, random, luck, top)
	return AttachmentUtil.rollWithRarity(rarityId, AttachmentUtil.rollTier(AttachmentUtil.tierChances(location, difficultyId, level), random), random)
end

-- Moves an attachment saved with the old four slots (Config/Attachments.legacy) to its new slot,
-- keeping rarity and tier, and gives it the fixed bonus of its rarity (bonuses used to be rolled).
-- Returns true when it changed.
function AttachmentUtil.migrate(attachment: any): boolean
	if typeof(attachment) ~= "table" then
		return false
	end
	local changed = false
	local target = Attachments.legacy[`{attachment.slot}/{attachment.stat}`]
	if target and (target.slot ~= attachment.slot or target.stat ~= attachment.stat) then
		attachment.slot = target.slot
		attachment.stat = target.stat
		changed = true
	end
	local slot = Attachments.slots[attachment.slot]
	-- Old Mythics had the slot's other stat at full size as their second bonus.
	if slot and typeof(attachment.stat2) == "string" and attachment.stat2 ~= "" and attachment.stat2 ~= slot.mythicStat then
		attachment.stat2 = slot.mythicStat
		changed = true
	end
	if Attachments.rarities[attachment.rarity] then
		local bonus, bonus2 = AttachmentUtil.rarityBonus(attachment.rarity)
		if attachment.bonus ~= bonus or attachment.bonus2 ~= bonus2 then
			attachment.bonus, attachment.bonus2 = bonus, bonus2
			changed = true
		end
	end
	return changed
end

-- True when every field still matches the config (used when loading saved data).
function AttachmentUtil.isValid(attachment: any): boolean
	if typeof(attachment) ~= "table" or typeof(attachment.id) ~= "string" or attachment.id == "" then
		return false
	end
	local slot = Attachments.slots[attachment.slot]
	if not slot or not Attachments.rarities[attachment.rarity] then
		return false
	end
	if attachment.stat ~= slot.stat or typeof(attachment.bonus) ~= "number" then
		return false
	end
	if attachment.bonus < 0 or attachment.bonus > 1 then
		return false
	end
	if attachment.tier ~= nil and not Attachments.tierFactors[attachment.tier] then
		return false
	end
	if attachment.stat2 ~= "" and (attachment.stat2 ~= slot.mythicStat or typeof(attachment.bonus2) ~= "number") then
		return false
	end
	return true
end

-- "+9% schade" or "-8% herlaadtijd".
function AttachmentUtil.bonusText(stat: string, bonus: number): string
	local info = (Attachments.stats :: any)[stat]
	local percent = math.floor(bonus * 100 + 0.5)
	if not info then
		return `+{percent}%`
	end
	return `{if info.less then "-" else "+"}{percent}% {info.displayName}`
end

-- All bonuses of an attachment with its tier counted, e.g. "+25% bereik, +24% nauwkeurigheid".
function AttachmentUtil.describe(attachment: Attachment): string
	local bonus, bonus2 = AttachmentUtil.bonusOf(attachment)
	local text = AttachmentUtil.bonusText(attachment.stat, bonus)
	if attachment.stat2 ~= "" then
		text ..= ", " .. AttachmentUtil.bonusText(attachment.stat2, bonus2)
	end
	return text
end

-- "Episch vizier"
function AttachmentUtil.title(attachment: Attachment): string
	local rarity = Attachments.rarities[attachment.rarity]
	local slot = Attachments.slots[attachment.slot]
	local adjective = if not rarity then attachment.rarity elseif slot and not slot.neuter then rarity.deName else rarity.displayName
	return `{adjective} {if slot then string.lower(slot.displayName) else attachment.slot}`
end

-- The colour of its tier letter (Config/WeaponTiers).
function AttachmentUtil.tierColor(attachment: Attachment): Color3
	return WeaponTiers.list[AttachmentUtil.tierOf(attachment)].color
end

function AttachmentUtil.tierRank(attachment: Attachment): number
	return table.find(WeaponTiers.order, AttachmentUtil.tierOf(attachment)) or 0
end

function AttachmentUtil.color(attachment: Attachment): Color3
	local rarity = Attachments.rarities[attachment.rarity]
	return if rarity then rarity.color else Color3.new(1, 1, 1)
end

function AttachmentUtil.rarityRank(rarityId: string): number
	return table.find(Attachments.rarityOrder, rarityId) or 0
end

function AttachmentUtil.find(collection: Collection, attachmentId: string): Attachment?
	for _, attachment in collection.items do
		if attachment.id == attachmentId then
			return attachment
		end
	end
	return nil
end

-- The weapon id and slot an attachment sits in, or nil when it is in the inventory.
function AttachmentUtil.equippedOn(collection: Collection, attachmentId: string): (string?, string?)
	for weaponId, slots in collection.equipped do
		for slotId, id in slots do
			if id == attachmentId then
				return weaponId, slotId
			end
		end
	end
	return nil, nil
end

-- Attachments not on a weapon, best rarity first, then best tier.
function AttachmentUtil.inventory(collection: Collection): { Attachment }
	local list: { Attachment } = {}
	for _, attachment in collection.items do
		if AttachmentUtil.equippedOn(collection, attachment.id) == nil then
			table.insert(list, attachment)
		end
	end
	return AttachmentUtil.sort(list, "Best")
end

-- What counts first, second and third; the bonus decides after that.
local SORT_KEYS: { [string]: { string } } = {
	Best = { "rarity", "tier", "slot" },
	Slot = { "slot", "rarity", "tier" },
	Tier = { "tier", "rarity", "slot" },
}

-- Puts the list itself in order (best first) and returns it.
function AttachmentUtil.sort(list: { Attachment }, mode: SortMode): { Attachment }
	local ranks: { [Attachment]: { [string]: number } } = {}
	for _, attachment in list do
		ranks[attachment] = {
			rarity = -AttachmentUtil.rarityRank(attachment.rarity),
			tier = -AttachmentUtil.tierRank(attachment),
			slot = table.find(Attachments.slotOrder, attachment.slot) or 0,
		}
	end
	table.sort(list, function(a: Attachment, b: Attachment)
		for _, key in SORT_KEYS[mode] do
			local rankA, rankB = ranks[a][key], ranks[b][key]
			if rankA ~= rankB then
				return rankA < rankB
			end
		end
		if a.bonus ~= b.bonus then
			return a.bonus > b.bonus
		end
		return a.id < b.id
	end)
	return list
end

-- How much room of the inventory is taken.
function AttachmentUtil.inventoryCount(collection: Collection): number
	local count = 0
	for _, attachment in AttachmentUtil.inventory(collection) do
		if not attachment.bound then
			count += 1
		end
	end
	return count
end

-- The attachments on one weapon, by slot.
function AttachmentUtil.onWeapon(collection: Collection, weaponId: string): { [string]: Attachment }
	local result: { [string]: Attachment } = {}
	local slots = collection.equipped[weaponId]
	if slots then
		for slotId, id in slots do
			local attachment = AttachmentUtil.find(collection, id)
			if attachment then
				result[slotId] = attachment
			end
		end
	end
	return result
end

-- How many slots of a weapon are filled; all of them (#Attachments.slotOrder) gives Attachments.setBonus.
function AttachmentUtil.setCount(collection: Collection, weaponId: string): number
	local count = 0
	for _ in AttachmentUtil.onWeapon(collection, weaponId) do
		count += 1
	end
	return count
end

-- The best rarity on a weapon, or nil without attachments (weapon card in a match).
function AttachmentUtil.bestRarity(collection: Collection, weaponId: string): string?
	local best: string? = nil
	for _, attachment in AttachmentUtil.onWeapon(collection, weaponId) do
		if best == nil or AttachmentUtil.rarityRank(attachment.rarity) > AttachmentUtil.rarityRank(best) then
			best = attachment.rarity
		end
	end
	return best
end

-- The weapon's stats at the tier the player owns, with the bonuses of its attachments (their tiers
-- counted). Bonuses of the same stat add up; a full set does extra damage on top.
function AttachmentUtil.stats(collection: Collection, weaponId: string): Weapons.WeaponConfig
	local base = WeaponUtil.atTier(weaponId, collection.tiers[weaponId])
	local totals: { [string]: number } = {}
	for _, attachment in AttachmentUtil.onWeapon(collection, weaponId) do
		local bonus, bonus2 = AttachmentUtil.bonusOf(attachment)
		totals[attachment.stat] = (totals[attachment.stat] or 0) + bonus
		if attachment.stat2 ~= "" then
			totals[attachment.stat2] = (totals[attachment.stat2] or 0) + bonus2
		end
	end
	if next(totals) == nil then
		return base
	end
	local function more(stat: string): number
		return 1 + (totals[stat] or 0)
	end
	local function less(stat: string): number
		return math.max(0, 1 - (totals[stat] or 0))
	end
	local stats = table.clone(base)
	local set = if AttachmentUtil.setCount(collection, weaponId) >= #Attachments.slotOrder then 1 + Attachments.setBonus else 1
	stats.damage = base.damage * more("Damage") * set
	stats.aimSpread = base.aimSpread * less("Accuracy")
	stats.spread = base.spread * less("Accuracy")
	stats.fireRate = base.fireRate * more("FireRate")
	stats.reloadTime = base.reloadTime * math.max(less("ReloadTime"), 1 - Attachments.maxReloadBonus)
	stats.recoil = base.recoil * less("Stability")
	stats.critChance = math.min(Attachments.maxCritChance, base.critChance + (totals.CritChance or 0))
	local extra = totals.MagazineSize or 0
	if extra > 0 then
		-- At least one bullet more, so a small magazine also gains something.
		stats.magazineSize = base.magazineSize + math.max(1, math.floor(base.magazineSize * extra + 0.5))
	end
	return stats
end

function AttachmentUtil.empty(): Collection
	return { items = {}, equipped = {}, tiers = {}, skins = {} }
end

function AttachmentUtil.encode(collection: Collection): string
	return HttpService:JSONEncode(collection)
end

-- Reads the AttachmentData attribute; anything broken gives an empty collection.
function AttachmentUtil.decode(value: any): Collection
	if typeof(value) ~= "string" or value == "" then
		return AttachmentUtil.empty()
	end
	local ok, decoded = pcall(function()
		return HttpService:JSONDecode(value)
	end)
	if not ok or typeof(decoded) ~= "table" then
		return AttachmentUtil.empty()
	end
	local items = if typeof(decoded.items) == "table" then decoded.items else {}
	local equipped = if typeof(decoded.equipped) == "table" then decoded.equipped else {}
	local tiers = if typeof(decoded.tiers) == "table" then decoded.tiers else {}
	local skins = if typeof(decoded.skins) == "table" then decoded.skins else {}
	return { items = items, equipped = equipped, tiers = tiers, skins = skins }
end

-- The reward for winning Defense (MatchAttachment attribute): the attachment, and the coins it gave
-- instead when the inventory was full (0 = it went into the inventory). nil = no reward yet.
export type Reward = { attachment: Attachment, scrapCoins: number }

function AttachmentUtil.encodeReward(reward: Reward): string
	return HttpService:JSONEncode(reward)
end

function AttachmentUtil.decodeReward(value: any): Reward?
	if typeof(value) ~= "string" or value == "" then
		return nil
	end
	local ok, decoded = pcall(function()
		return HttpService:JSONDecode(value)
	end)
	if not ok or typeof(decoded) ~= "table" or typeof(decoded.attachment) ~= "table" then
		return nil
	end
	return { attachment = decoded.attachment, scrapCoins = tonumber(decoded.scrapCoins) or 0 }
end

-- One line for the end screen, e.g. "Attachment: Episch vizier (+20% bereik)"; the tier has its own badge.
function AttachmentUtil.rewardText(reward: Reward): string
	local attachment = reward.attachment
	if reward.scrapCoins > 0 then
		return `Inventaris vol: {AttachmentUtil.title(attachment)} ontmanteld (+{NumberFormat.short(reward.scrapCoins)} coins)`
	end
	return `Attachment: {AttachmentUtil.title(attachment)} ({AttachmentUtil.describe(attachment)})`
end

-- A player's attachments as the server published them (client and server).
function AttachmentUtil.forPlayer(player: Player): Collection
	return AttachmentUtil.decode(player:GetAttribute(GameState.PlayerAttributes.AttachmentData))
end

return AttachmentUtil
