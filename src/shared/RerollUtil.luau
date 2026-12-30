--!strict
-- Rolling at the crow again and again until a goal is reached (lobby/client/AutoRerollPanel): whether an
-- attachment is good enough, and what to expect beforehand. The chances are those the server rolls with
-- (Config/Reroll.tierChances, AttachmentUtil.rerollChances); the price follows the rarity, which changes on the way.

local AttachmentUtil = require(script.Parent.AttachmentUtil)
local Attachments = require(script.Parent.Config.Attachments)
local Reroll = require(script.Parent.Config.Reroll)
local WeaponTiers = require(script.Parent.Config.WeaponTiers)

type Attachment = AttachmentUtil.Attachment

export type Goal = { tier: string, rarity: string } -- this good or better; only what the mode rolls counts
export type Forecast = {
	chance: number, -- 0-1: the first roll reaches it
	rolls: number, -- average number of rolls
	scrap: number, -- average Schroot
	within: number, -- 0-1: reached before the budget is gone
}

local RerollUtil = {}

local function rollsTier(mode: string): boolean
	return mode ~= "Rarity"
end

local function rollsRarity(mode: string): boolean
	return mode ~= "Tier"
end

local function tierRank(tierId: string): number
	return table.find(WeaponTiers.order, tierId) or 1
end

function RerollUtil.meets(attachment: Attachment, mode: string, goal: Goal): boolean
	return (not rollsTier(mode) or AttachmentUtil.tierRank(attachment) >= tierRank(goal.tier))
		and (not rollsRarity(mode) or AttachmentUtil.rarityRank(attachment.rarity) >= AttachmentUtil.rarityRank(goal.rarity))
end

-- Solves matrix * x = right (small and never singular here: every goal can be reached).
local function solve(matrix: { { number } }, right: { number }): { number }
	local n = #right
	for column = 1, n do
		local best = column
		for row = column + 1, n do
			if math.abs(matrix[row][column]) > math.abs(matrix[best][column]) then
				best = row
			end
		end
		matrix[column], matrix[best] = matrix[best], matrix[column]
		right[column], right[best] = right[best], right[column]
		for row = 1, n do
			if row ~= column then
				local factor = matrix[row][column] / matrix[column][column]
				for k = column, n do
					matrix[row][k] -= factor * matrix[column][k]
				end
				right[row] -= factor * right[column]
			end
		end
	end
	local result = table.create(n, 0)
	for row = 1, n do
		result[row] = right[row] / matrix[row][row]
	end
	return result
end

function RerollUtil.forecast(attachment: Attachment, mode: string, goal: Goal, budget: number): Forecast
	local order = Attachments.rarityOrder
	local n = #order
	local start = math.max(AttachmentUtil.rarityRank(attachment.rarity), 1)
	local good, total = 0, 0
	for _, tierId in WeaponTiers.order do
		local chance = Reroll.tierChances[tierId] or 0
		total += chance
		if tierRank(tierId) >= tierRank(goal.tier) then
			good += chance
		end
	end
	local tierChance = if rollsTier(mode) then good / total else 1

	-- Per rarity: the price, where a roll goes and the chance that it is good enough there.
	local costs: { number } = {}
	local moves: { { number } } = {}
	local success: { number } = {}
	for from, rarityId in order do
		local copy = table.clone(attachment)
		copy.rarity = rarityId
		costs[from] = AttachmentUtil.rerollCost(copy, mode)
		success[from] = if not rollsRarity(mode) or from >= AttachmentUtil.rarityRank(goal.rarity) then tierChance else 0
		moves[from] = table.create(n, 0)
		if rollsRarity(mode) then
			local chances = AttachmentUtil.rerollChances(rarityId)
			for to, id in order do
				moves[from][to] = (chances[id] or 0) / 100
			end
		else
			moves[from][from] = 1
		end
	end

	-- Average of `price` until it works: x = price + the failed part of every move * x.
	local function average(price: (number) -> number): number
		local matrix, right = {}, {}
		for from = 1, n do
			matrix[from] = {}
			for to = 1, n do
				matrix[from][to] = (if from == to then 1 else 0) - moves[from][to] * (1 - success[to])
			end
			right[from] = price(from)
		end
		return solve(matrix, right)[start]
	end

	-- The chance to reach it with b Schroot, for every b up to the budget.
	local cap = math.min(math.floor(budget), Reroll.auto.forecastCap)
	local reached: { { number } } = { table.create(n, 0) } -- [Schroot + 1][rarity]
	for b = 1, cap do
		local row = table.create(n, 0)
		for from = 1, n do
			local left = b - costs[from]
			if left >= 0 then
				local after = reached[left + 1]
				local sum = 0
				for to, chance in moves[from] do
					if chance > 0 then
						sum += chance * (success[to] + (1 - success[to]) * after[to])
					end
				end
				row[from] = sum
			end
		end
		reached[b + 1] = row
	end

	local first = 0
	for to, chance in moves[start] do
		first += chance * success[to]
	end
	return {
		chance = first,
		rolls = average(function(): number
			return 1
		end),
		scrap = average(function(from: number): number
			return costs[from]
		end),
		within = reached[#reached][start],
	}
end

return RerollUtil
