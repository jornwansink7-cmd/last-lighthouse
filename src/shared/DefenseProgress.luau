--!strict
-- Which Defense locations and difficulties a player may play, from their saved progress
-- (PlayerData.DefenseLevels: location id -> how many levels are won there. The seven levels of
-- Config/DefenseLevels come first on Normal (1..7), then on Hard (8..14), then on Nightmare (15..21)).
--   * The levels of a location open one after another.
--   * Location 1 is always open; the next location opens after the last level on Normal.
--   * Hard opens after the last level on Normal, Nightmare and Eindeloos after the last one on Hard.
-- Used by the server (checks) and the client (locks in the location menu). The client reads the
-- progress from the player attribute DefenseLevels (JSON, see DefenseProgress.decode).

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DefenseLevels = require(ReplicatedStorage.Shared.Config.DefenseLevels)
local DefenseLocations = require(ReplicatedStorage.Shared.Config.DefenseLocations)
local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)

export type Levels = { [string]: number }

local PER_DIFFICULTY = #DefenseLevels.list

local DefenseProgress = {}

function DefenseProgress.locationIndex(locationId: string): number?
	for index, location in DefenseLocations.list do
		if location.id == locationId then
			return index
		end
	end
	return nil
end

-- On how many difficulties every level of this location is won (0 = none, 1 = Normal, 2 = Hard, ...).
function DefenseProgress.clearedDifficulties(levels: Levels, locationId: string): number
	return (levels[locationId] or 0) // PER_DIFFICULTY
end

-- How many levels are won on this difficulty (0..7).
function DefenseProgress.levelsWon(levels: Levels, locationId: string, difficultyId: string): number
	local index = table.find(Difficulty.order, difficultyId)
	if not index then
		return 0
	end
	return math.clamp((levels[locationId] or 0) - (index - 1) * PER_DIFFICULTY, 0, PER_DIFFICULTY)
end

-- The furthest open level on this difficulty.
function DefenseProgress.newestLevel(levels: Levels, locationId: string, difficultyId: string): number
	return math.min(DefenseProgress.levelsWon(levels, locationId, difficultyId) + 1, PER_DIFFICULTY)
end

-- The number that is saved when this level is won.
function DefenseProgress.step(difficultyId: string, level: number): number?
	local index = table.find(Difficulty.order, difficultyId)
	return if index and level >= 1 and level <= PER_DIFFICULTY and level % 1 == 0 then (index - 1) * PER_DIFFICULTY + level else nil
end

function DefenseProgress.isLocationUnlocked(levels: Levels, locationId: string): boolean
	local index = DefenseProgress.locationIndex(locationId)
	if not index then
		return false
	end
	if index == 1 then
		return true
	end
	return DefenseProgress.clearedDifficulties(levels, DefenseLocations.list[index - 1].id) >= 1
end

function DefenseProgress.isDifficultyUnlocked(levels: Levels, locationId: string, difficultyId: string): boolean
	local config = Difficulty.list[difficultyId]
	if not config or not DefenseProgress.isLocationUnlocked(levels, locationId) then
		return false
	end
	local required = if config.requires then table.find(Difficulty.order, config.requires) else nil
	return DefenseProgress.clearedDifficulties(levels, locationId) >= (required or 0)
end

-- Whether this level may be played. Endless mode has no levels: only its difficulty counts.
function DefenseProgress.isLevelUnlocked(levels: Levels, locationId: string, difficultyId: string, level: number): boolean
	if not DefenseProgress.isDifficultyUnlocked(levels, locationId, difficultyId) then
		return false
	end
	if difficultyId == Difficulty.endless then
		return true
	end
	local step = DefenseProgress.step(difficultyId, level)
	return step ~= nil and (levels[locationId] or 0) >= step - 1
end

-- What a win on this level newly unlocks, as short texts for the end screen.
function DefenseProgress.unlocksAfterWin(levels: Levels, locationId: string, difficultyId: string, level: number): { string }
	local texts = {}
	local step = DefenseProgress.step(difficultyId, level)
	local order = table.find(Difficulty.order, difficultyId)
	if not step or not order or (levels[locationId] or 0) >= step then
		return texts -- won before: nothing new
	end
	if level < PER_DIFFICULTY then
		table.insert(texts, `Level {level + 1} ontgrendeld!`)
		return texts
	end
	local nextDifficulty = Difficulty.order[order + 1]
	if nextDifficulty then
		table.insert(texts, `{Difficulty.list[nextDifficulty].displayName} ontgrendeld!`)
	end
	if difficultyId == Difficulty.list[Difficulty.endless].requires then
		table.insert(texts, `{Difficulty.list[Difficulty.endless].displayName} ontgrendeld!`)
	end
	local index = DefenseProgress.locationIndex(locationId)
	local nextLocation = if index and order == 1 then DefenseLocations.list[index + 1] else nil
	if nextLocation then
		table.insert(texts, `{nextLocation.displayName} ontgrendeld!`)
	end
	return texts
end

-- Keeps only known locations and possible numbers.
function DefenseProgress.clean(value: any): Levels
	local result: Levels = {}
	if typeof(value) == "table" then
		for locationId, count in value do
			if DefenseProgress.locationIndex(locationId) and typeof(count) == "number" and count >= 1 then
				result[locationId] = math.min(math.floor(count), #Difficulty.order * PER_DIFFICULTY)
			end
		end
	end
	return result
end

-- Before there were levels only whole difficulties were saved (location id -> 1 Normal, 2 Hard,
-- 3 Nightmare): those count as all their levels.
function DefenseProgress.fromDifficulties(cleared: { [string]: number }): Levels
	local result: Levels = {}
	for locationId, count in cleared do
		if typeof(count) == "number" then
			result[locationId] = count * PER_DIFFICULTY
		end
	end
	return DefenseProgress.clean(result)
end

-- Location id -> difficulties on which every level is won (locations without one are left out).
function DefenseProgress.toDifficulties(levels: Levels): { [string]: number }
	local result: { [string]: number } = {}
	for locationId in levels do
		local count = DefenseProgress.clearedDifficulties(levels, locationId)
		if count >= 1 then
			result[locationId] = count
		end
	end
	return result
end

function DefenseProgress.encode(levels: Levels): string
	return HttpService:JSONEncode(levels)
end

function DefenseProgress.decode(text: any): Levels
	if typeof(text) ~= "string" or text == "" then
		return {}
	end
	local ok, result = pcall(HttpService.JSONDecode, HttpService, text)
	return if ok then DefenseProgress.clean(result) else {}
end

return DefenseProgress
