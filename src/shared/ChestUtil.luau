--!strict
-- Rules of the weapon chests (Config/Chests), shared by the server and the menus.

local HttpService = game:GetService("HttpService")

local Chests = require(script.Parent.Config.Chests)
local Difficulty = require(script.Parent.Config.Difficulty)
local StoryStages = require(script.Parent.Config.StoryStages)
local WeaponTiers = require(script.Parent.Config.WeaponTiers)
local GameState = require(script.Parent.GameState)
local WeaponUtil = require(script.Parent.WeaponUtil)

export type Reward = { stage: number, difficultyId: string, count: number } -- for winning a stage
export type Counts = { [string]: number } -- see ChestUtil.key -> unopened chests

local ChestUtil = {}

-- Under which name chests are kept: "5" for Normal (also bought ones), "5:Hard" for one earned on Hard.
function ChestUtil.key(stage: number, difficultyId: string): string
	return if difficultyId == Difficulty.default then tostring(stage) else `{stage}:{difficultyId}`
end

function ChestUtil.displayName(stage: number, difficultyId: string?): string
	return if difficultyId and difficultyId ~= Difficulty.default
		then `Kist {stage} {Difficulty.list[difficultyId].displayName}`
		else `Kist {stage}`
end

-- Tier -> percent. On Hard and Nightmare part of every tier moves up one (Difficulty.story.tierUp).
function ChestUtil.odds(stage: number, difficultyId: string): { [string]: number }
	local up = Difficulty.story[difficultyId].tierUp
	local result: { [string]: number } = {}
	for index, tierId in WeaponTiers.order do
		local percent = Chests.list[stage].odds[tierId]
		if percent then
			local higher = WeaponTiers.order[index + 1]
			local moved = if higher then percent * up else 0
			if percent - moved > 0 then
				result[tierId] = (result[tierId] or 0) + percent - moved
			end
			if higher and moved > 0 then
				result[higher] = (result[higher] or 0) + moved
			end
		end
	end
	return result
end

-- How many chests clearing a stage gives; `first`: never won before on this difficulty.
function ChestUtil.clearReward(stage: number, first: boolean): number
	local config = StoryStages.list[stage]
	return if first and config and config.bossName then Chests.firstBossClear else Chests.perClear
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
function ChestUtil.roll(stage: number, difficultyId: string, random: Random): (string, string)
	local odds = ChestUtil.odds(stage, difficultyId)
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

-- The chests for winning a stage (attribute MatchChest), for the end screen.
function ChestUtil.encodeReward(reward: Reward): string
	return HttpService:JSONEncode(reward)
end

function ChestUtil.decodeReward(value: any): Reward?
	if typeof(value) ~= "string" or value == "" then
		return nil
	end
	local ok, reward = pcall(function()
		return HttpService:JSONDecode(value)
	end)
	return if ok and typeof(reward) == "table" and Chests.list[reward.stage] and Difficulty.story[reward.difficultyId] then reward else nil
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

function ChestUtil.count(counts: Counts, stage: number, difficultyId: string): number
	return counts[ChestUtil.key(stage, difficultyId)] or 0
end

-- Chests of a stage on all difficulties together.
function ChestUtil.stageCount(counts: Counts, stage: number): number
	local total = 0
	for _, difficultyId in Difficulty.order do
		total += ChestUtil.count(counts, stage, difficultyId)
	end
	return total
end

function ChestUtil.total(counts: Counts): number
	local total = 0
	for _, count in counts do
		total += count
	end
	return total
end

return ChestUtil
