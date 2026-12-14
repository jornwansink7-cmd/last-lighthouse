--!strict
-- Rules of the weapon chests (Config/Chests), shared by the server and the menus.

local HttpService = game:GetService("HttpService")

local Chests = require(script.Parent.Config.Chests)
local StoryStages = require(script.Parent.Config.StoryStages)
local WeaponTiers = require(script.Parent.Config.WeaponTiers)
local GameState = require(script.Parent.GameState)
local WeaponUtil = require(script.Parent.WeaponUtil)

export type Counts = { [string]: number } -- stage number as text -> unopened chests

local ChestUtil = {}

function ChestUtil.displayName(stage: number): string
	return `Kist {stage}`
end

-- How many chests clearing a stage gives.
function ChestUtil.clearReward(stage: number): number
	local config = StoryStages.list[stage]
	return if config and config.bossName then Chests.perBossClear else Chests.perClear
end

-- The stage whose chest is for sale: the highest one cleared (nil before the first).
function ChestUtil.stageForSale(cleared: number): number?
	local stage = math.min(cleared, #Chests.list)
	return if stage >= 1 then stage else nil
end

-- Coins back for a weapon you already have.
function ChestUtil.refund(stage: number): number
	return math.floor(Chests.list[stage].price * Chests.duplicateRefund + 0.5)
end

function ChestUtil.weaponsInTier(tierId: string): { string }
	local ids: { string } = {}
	for _, weaponId in WeaponUtil.ordered() do
		if WeaponUtil.hasTier(weaponId, tierId) then
			table.insert(ids, weaponId)
		end
	end
	return ids
end

-- What comes out of a chest: weapon id and tier. Only the server's roll counts.
function ChestUtil.roll(stage: number, random: Random): (string, string)
	local odds = Chests.list[stage].odds
	local total = 0
	for _, percent in odds do
		total += percent
	end
	local pick = random:NextNumber() * total
	local tierId = WeaponTiers.order[1]
	for _, id in WeaponTiers.order do
		local percent = odds[id]
		if percent then
			tierId = id
			pick -= percent
			if pick < 0 then
				break
			end
		end
	end
	local weapons = ChestUtil.weaponsInTier(tierId)
	return weapons[random:NextInteger(1, #weapons)], tierId
end

-- The attribute Chests: JSON, so every client and the server read the same.
function ChestUtil.encode(counts: Counts): string
	return HttpService:JSONEncode(counts)
end

function ChestUtil.forPlayer(player: Player): Counts
	local value = player:GetAttribute(GameState.PlayerAttributes.Chests)
	if typeof(value) ~= "string" or value == "" then
		return {}
	end
	local ok, decoded = pcall(HttpService.JSONDecode, HttpService, value)
	return if ok and typeof(decoded) == "table" then decoded :: any else {}
end

function ChestUtil.count(counts: Counts, stage: number): number
	return counts[tostring(stage)] or 0
end

function ChestUtil.total(counts: Counts): number
	local total = 0
	for _, count in counts do
		total += count
	end
	return total
end

return ChestUtil
