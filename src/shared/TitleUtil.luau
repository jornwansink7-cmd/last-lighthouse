--!strict
-- Rules of the titles (Config/Titles): the numbers they count, worked out from the saved progress, and
-- which ones are earned. An earned title is saved and never lost. The server publishes the numbers
-- (attribute TitleStats), so the menu shows the same ones.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DefenseLocations = require(ReplicatedStorage.Shared.Config.DefenseLocations)
local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local Titles = require(ReplicatedStorage.Shared.Config.Titles)

export type Stats = { [string]: number } -- Titles.Stat -> number
export type Earned = { [string]: boolean } -- title id

-- The part of the saved data that counts (DataService.PlayerData).
export type Progress = {
	StoryStageCleared: number,
	SurvivorsRescued: boolean,
	DefenseCleared: { [string]: number },
	TotalKills: number,
	BossesDefeated: { string },
	ExpeditionCleared: number,
	ScrapHome: number,
	Attachments: { any },
	Wheel: any,
	UpgradesBought: number,
}

local MYTHIC = { Mythic = true, Divine = true } -- count for the title Verzamelaar

local TitleUtil = {}

-- Names of the bosses with a plinth in the Trofeeënhal.
local hallBosses: { [string]: boolean } = {}
for _, location in DefenseLocations.list do
	hallBosses[location.bossName] = true
end
for _, stage in StoryStages.list do
	if stage.bossName then
		hallBosses[stage.bossName] = true
	end
end

function TitleUtil.stats(data: Progress): Stats
	local defense, nightmare = 0, 0
	for _, level in data.DefenseCleared do
		defense += if level >= 1 then 1 else 0
		nightmare += if level >= #Difficulty.order then 1 else 0
	end
	local inHall = 0
	for _, name in data.BossesDefeated do
		inHall += if hallBosses[name] then 1 else 0
	end
	local mythic = 0
	for _, attachment in data.Attachments do
		-- Not one from a weapon pack of the shop: a title gives Schroot, and that is never for sale.
		if MYTHIC[attachment.rarity] and not attachment.bound then
			mythic = 1
			break
		end
	end
	return {
		Always = 1,
		Story = data.StoryStageCleared,
		Survivors = if data.SurvivorsRescued then 1 else 0,
		Defense = defense,
		DefenseNightmare = nightmare,
		Kills = data.TotalKills,
		Bosses = #data.BossesDefeated,
		HallBosses = inHall,
		Areas = data.ExpeditionCleared,
		ScrapHome = data.ScrapHome,
		Mythic = mythic,
		Streak = data.Wheel.streak,
		Upgrades = data.UpgradesBought,
	}
end

-- Ids of the titles that are reached but not saved yet, in the order of the list.
function TitleUtil.newlyEarned(stats: Stats, earned: Earned): { string }
	local ids: { string } = {}
	for _, title in Titles.list do
		if title.stat ~= "Never" and not earned[title.id] and (stats[title.stat] or 0) >= title.goal then
			table.insert(ids, title.id)
		end
	end
	return ids
end

function TitleUtil.hasBadge(badge: Titles.Badge, stats: Stats, earned: Earned): boolean
	if badge.title then
		return earned[badge.title] == true
	end
	return badge.stat ~= nil and (stats[badge.stat] or 0) >= (badge.goal or 1)
end

function TitleUtil.cleanEarned(value: any): Earned
	local result: Earned = {}
	if typeof(value) == "table" then
		for id, has in value do
			if has == true and Titles.byId[id] then
				result[id] = true
			end
		end
	end
	return result
end

function TitleUtil.encodeEarned(earned: Earned): string
	local ids: { string } = {}
	for _, title in Titles.list do
		if earned[title.id] then
			table.insert(ids, title.id)
		end
	end
	return table.concat(ids, ",")
end

function TitleUtil.decodeEarned(value: any): Earned
	local result: Earned = {}
	if typeof(value) == "string" and value ~= "" then
		for _, id in string.split(value, ",") do
			result[id] = true
		end
	end
	return result
end

function TitleUtil.encodeStats(stats: Stats): string
	return HttpService:JSONEncode(stats)
end

function TitleUtil.decodeStats(value: any): Stats
	if typeof(value) ~= "string" or value == "" then
		return {}
	end
	local ok, decoded = pcall(function()
		return HttpService:JSONDecode(value)
	end)
	return if ok and typeof(decoded) == "table" then decoded else {}
end

return TitleUtil
