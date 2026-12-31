--!strict
-- Every outcome with its exact chance, as a table for the "Details" windows (lobby/client/OddsPanel):
-- the weapon chests, the crow, the wizard and the luck potion. Roblox asks for this because coins,
-- Schroot and the luck potion are for sale (Config/Shop `chance`): percentages, together 100%, before you pay.
-- The numbers come from the same functions the server rolls with, so a change in Config shows by itself.

local AttachmentUtil = require(script.Parent.AttachmentUtil)
local Attachments = require(script.Parent.Config.Attachments)
local Chests = require(script.Parent.Config.Chests)
local ChestUtil = require(script.Parent.ChestUtil)
local DefenseLevels = require(script.Parent.Config.DefenseLevels)
local Difficulty = require(script.Parent.Config.Difficulty)
local Enchantments = require(script.Parent.Config.Enchantments)
local Endless = require(script.Parent.Config.Endless)
local EnchantUtil = require(script.Parent.EnchantUtil)
local Potions = require(script.Parent.Config.Potions)
local PotionUtil = require(script.Parent.PotionUtil)
local Reroll = require(script.Parent.Config.Reroll)
local Weapons = require(script.Parent.Config.Weapons)
local WeaponTiers = require(script.Parent.Config.WeaponTiers)
local WeaponUtil = require(script.Parent.WeaponUtil)

export type Column = { title: string, weight: number? } -- `weight`: how wide (default 1)
export type Row = {
	name: string,
	color: Color3?,
	cells: { number | string }, -- a number is a percentage; 0 = cannot happen
	total: boolean?,
}
export type Sheet = { intro: string, columns: { Column }, rows: { Row }, note: string }

local OddsUtil = {}

local LUCK_LOCATIONS = { 1, 5, 10 } -- the columns of OddsUtil.luck
local ROUNDED = "Percentages zijn afgerond."

-- 4.5 -> "4,5%"; two decimals, more when it is a very small chance.
function OddsUtil.percent(value: number): string
	local steps = if value < 0.1 then 10000 elseif value < 1 then 1000 else 100
	local text = string.gsub(tostring(math.floor(value * steps + 0.5) / steps), "%.", ",")
	return `{text}%`
end

-- Weapon by weapon and tier by tier. The columns are the tiers this chest can give.
function OddsUtil.chest(stage: number, difficultyId: string, refund: string): Sheet
	local odds = ChestUtil.odds(stage, difficultyId)
	local columns: { Column } = {}
	local tiers: { string } = {}
	for _, tierId in WeaponTiers.order do
		if odds[tierId] then
			table.insert(tiers, tierId)
			table.insert(columns, { title = `Tier {tierId}` })
		end
	end
	table.insert(columns, { title = "Samen" })
	local rows: { Row } = {}
	local totals: { number | string } = {}
	for _, tierId in tiers do
		table.insert(totals, odds[tierId])
	end
	table.insert(totals, 100)
	for _, weaponId in WeaponUtil.ordered() do
		local cells: { number | string } = {}
		local sum = 0
		for _, tierId in tiers do
			local chance = if WeaponUtil.hasTier(weaponId, tierId) then odds[tierId] / #ChestUtil.weaponsInTier(tierId) else 0
			table.insert(cells, chance)
			sum += chance
		end
		table.insert(cells, sum)
		table.insert(rows, { name = Weapons[weaponId].displayName, cells = cells })
	end
	table.insert(rows, { name = "Samen", cells = totals, total = true })
	return {
		intro = "Er komt altijd precies één wapen uit. Dit is de kans op elk wapen in elke tier.",
		columns = columns,
		rows = rows,
		note = `Heb je het wapen al in die tier of hoger, dan krijg je in plaats daarvan {refund} coins. {ROUNDED}`,
	}
end

local function bonusText(bonus: number): string
	return `{(string.gsub(tostring(math.floor(bonus * 1000 + 0.5) / 10), "%.", ","))}%`
end

-- What the crow makes of an attachment of this rarity.
function OddsUtil.reroll(rarityId: string, mode: string): Sheet
	local rows: { Row } = {}
	if mode == "Tier" then
		for _, tierId in WeaponTiers.order do
			table.insert(rows, {
				name = `Tier {tierId}`,
				color = WeaponTiers.list[tierId].color,
				cells = { Reroll.tierChances[tierId] or 0, `×{(string.gsub(tostring(Attachments.tierFactors[tierId]), "%.", ","))}` },
			})
		end
		table.insert(rows, { name = "Samen", cells = { 100, "" }, total = true })
		return {
			intro = "Je krijgt een nieuwe tier. De zeldzaamheid, de soort en de bonus zelf blijven. De kansen zijn voor elk attachment gelijk.",
			columns = { { title = "Kans" }, { title = "Bonus keer" } },
			rows = rows,
			note = `De uitkomst blijft altijd, ook als hij slechter is. {ROUNDED}`,
		}
	end
	local chances = AttachmentUtil.rerollChances(rarityId)
	local name = Attachments.rarities[rarityId].displayName
	if mode == "Rarity" then
		for _, id in Attachments.rarityOrder do
			local rarity = Attachments.rarities[id]
			table.insert(rows, {
				name = rarity.displayName,
				color = rarity.color,
				cells = {
					chances[id] or 0,
					bonusText(rarity.bonus),
					if rarity.secondBonus then bonusText(rarity.bonus * Attachments.mythicFactor) else "–",
				},
			})
		end
		table.insert(rows, { name = "Samen", cells = { 100, "", "" }, total = true })
		return {
			intro = `Je attachment is nu {name}. Je krijgt een nieuwe zeldzaamheid met de vaste bonus die daarbij hoort; de tier en de soort blijven.`,
			columns = { { title = "Kans" }, { title = "Bonus" }, { title = "Tweede bonus" } },
			rows = rows,
			note = `De bonus is voor elke zeldzaamheid altijd gelijk en telt daarna keer je tier. De uitkomst blijft altijd, ook als hij slechter is. {ROUNDED}`,
		}
	end
	local columns: { Column } = {}
	local totals: { number | string } = {}
	for _, tierId in WeaponTiers.order do
		table.insert(columns, { title = `Tier {tierId}` })
		table.insert(totals, Reroll.tierChances[tierId] or 0)
	end
	table.insert(columns, { title = "Samen" })
	table.insert(totals, 100)
	for _, id in Attachments.rarityOrder do
		local cells: { number | string } = {}
		for _, tierId in WeaponTiers.order do
			table.insert(cells, (chances[id] or 0) * (Reroll.tierChances[tierId] or 0) / 100)
		end
		table.insert(cells, chances[id] or 0)
		table.insert(rows, { name = Attachments.rarities[id].displayName, color = Attachments.rarities[id].color, cells = cells })
	end
	table.insert(rows, { name = "Samen", cells = totals, total = true })
	return {
		intro = `Je attachment is nu {name}. Je krijgt een nieuwe zeldzaamheid én een nieuwe tier; alleen de soort blijft.`,
		columns = columns,
		rows = rows,
		note = `De nieuwe bonus staat bij Zeldzaamheid. De uitkomst blijft altijd, ook als hij slechter is. {ROUNDED}`,
	}
end

function OddsUtil.enchant(): Sheet
	local kinds, levels = EnchantUtil.chances()
	local columns: { Column } = {}
	local totals: { number | string } = {}
	for level, chance in levels do
		table.insert(columns, { title = `Niveau {Enchantments.levelNames[level]}` })
		table.insert(totals, chance)
	end
	table.insert(columns, { title = "Samen" })
	table.insert(columns, { title = "Wat het doet (I / II / III)", weight = 4 })
	table.insert(totals, 100)
	table.insert(totals, "")
	local rows: { Row } = {}
	for _, kind in Enchantments.kindOrder do
		local cells: { number | string } = {}
		for _, chance in levels do
			table.insert(cells, kinds[kind] * chance / 100)
		end
		table.insert(cells, kinds[kind])
		table.insert(cells, EnchantUtil.describeAll(kind))
		table.insert(rows, { name = Enchantments.kinds[kind].displayName, color = EnchantUtil.color(kind), cells = cells })
	end
	table.insert(rows, { name = "Samen", cells = totals, total = true })
	return {
		intro = "Er komt altijd precies één betovering op een lege plek. De kansen zijn voor elk attachment gelijk, ook als je dezelfde soort al hebt.",
		columns = columns,
		rows = rows,
		note = `Een plek leegmaken heeft geen kans: die betovering is dan altijd weg. {ROUNDED}`,
	}
end

-- The luck potion in Defense: without -> with, for three of the ten locations (LUCK_LOCATIONS). `level` 1-7, or one
-- more for endless mode (there `difficultyId` is that of the wave, see Config/Endless).
function OddsUtil.luck(difficultyId: string, level: number): Sheet
	local config = DefenseLevels.list[level]
	local playedLevel = if config then level else nil
	local top = if config then nil else Endless.topRarity
	local columns: { Column } = {}
	local tables: { { [string]: number } } = {}
	for _, location in LUCK_LOCATIONS do
		table.insert(columns, { title = `Locatie {location}` })
		table.insert(columns, { title = "met drank" })
		table.insert(tables, AttachmentUtil.chances(location, difficultyId, playedLevel, nil, top))
		table.insert(tables, AttachmentUtil.chances(location, difficultyId, playedLevel, Potions.luck, top))
	end
	local rows: { Row } = {}
	for _, id in Attachments.rarityOrder do
		local cells: { number | string } = {}
		for _, chances in tables do
			table.insert(cells, chances[id])
		end
		table.insert(rows, { name = Attachments.rarities[id].displayName, color = Attachments.rarities[id].color, cells = cells })
	end
	table.insert(rows, { name = "Samen", cells = { 100, 100, 100, 100, 100, 100 }, total = true })
	local tiers = {}
	local firstTiers = AttachmentUtil.tierChances(LUCK_LOCATIONS[1], difficultyId, playedLevel)
	local lastTiers = AttachmentUtil.tierChances(LUCK_LOCATIONS[#LUCK_LOCATIONS], difficultyId, playedLevel)
	for _, tierId in WeaponTiers.order do
		table.insert(tiers, `{tierId} {OddsUtil.percent(firstTiers[tierId])} tot {OddsUtil.percent(lastTiers[tierId])}`)
	end
	local where = if config
		then `Win je een level, dan krijg je één attachment. Dit is de kans per zeldzaamheid op {Difficulty.list[difficultyId].displayName}, level {level}. Elke locatie en elk level geeft betere kansen.`
		else `In Eindeloos krijg je er een na elke {Endless.attachmentEvery} waves: eerst met de kansen van Normaal, dan Hard, daarna steeds Nightmare. Nu zie je {Difficulty.list[difficultyId].displayName}.`
	return {
		intro = where,
		columns = columns,
		rows = rows,
		note = `De drank verandert de tier niet (locatie 1 tot 10): {table.concat(tiers, ", ")}. Ook elk van de {#Attachments.slotOrder} soorten blijft even waarschijnlijk. {ROUNDED}`,
	}
end

-- The luck potion in Story: which chest you win.
function OddsUtil.luckStory(): Sheet
	local rows: { Row } = {}
	for _, id in Difficulty.order do
		local better, extra = PotionUtil.luckyChest(id)
		table.insert(rows, {
			name = `Je wint op {Difficulty.list[id].displayName}`,
			color = Difficulty.story[id].color,
			cells = {
				`Kist {Difficulty.list[id].displayName}`,
				if extra > 0 then `Kist {Difficulty.list[better].displayName}, en {OddsUtil.percent(extra * 100)} kans op één extra` else `Altijd kist {Difficulty.list[better].displayName}`,
			},
		})
	end
	local ups = {}
	for _, id in Difficulty.order do
		local up = Difficulty.story[id].tierUp
		if up > 0 then
			table.insert(ups, `{Difficulty.list[id].displayName} {OddsUtil.percent(up * 100)}`)
		end
	end
	return {
		intro = "Win je een stage, dan krijg je de kist van die stage. Met de drank krijg je de kist van een moeilijkheid hoger.",
		columns = { { title = "Zonder drank" }, { title = "Met drank", weight = 2 } },
		rows = rows,
		note = `Een betere kist heeft meer kans op een wapen dat één tier hoger is: {table.concat(ups, ", ")}. Een stage met een baas geeft de eerste keer {Chests.firstBossClear} kisten, daarna {Chests.perClear}. Alle kansen van een kist staan in de smederij onder Details.`,
	}
end

return OddsUtil
