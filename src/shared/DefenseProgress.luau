--!strict
-- Which Defense locations and difficulties a player may play, from their saved progress
-- (PlayerData.DefenseCleared: location id -> how many difficulties are cleared there, in
-- Config/Difficulty.order: 1 = Normal, 2 = Hard, 3 = Nightmare).
--   * Location 1 is always open; the next location opens when the previous one was cleared on Normal.
--   * Hard opens after Normal on the same location, Nightmare and Eindeloos after Hard.
-- Used by the server (checks) and the client (locks in the location menu). The client reads the
-- progress from the player attribute DefenseCleared (JSON, see DefenseProgress.decode).

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DefenseLocations = require(ReplicatedStorage.Shared.Config.DefenseLocations)
local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)

export type Cleared = { [string]: number }

local DefenseProgress = {}

function DefenseProgress.locationIndex(locationId: string): number?
	for index, location in DefenseLocations.list do
		if location.id == locationId then
			return index
		end
	end
	return nil
end

-- How many difficulties are cleared on this location (0 = none).
function DefenseProgress.clearedLevel(cleared: Cleared, locationId: string): number
	return cleared[locationId] or 0
end

function DefenseProgress.isLocationUnlocked(cleared: Cleared, locationId: string): boolean
	local index = DefenseProgress.locationIndex(locationId)
	if not index then
		return false
	end
	if index == 1 then
		return true
	end
	return DefenseProgress.clearedLevel(cleared, DefenseLocations.list[index - 1].id) >= 1
end

function DefenseProgress.isDifficultyUnlocked(cleared: Cleared, locationId: string, difficultyId: string): boolean
	local config = Difficulty.list[difficultyId]
	if not config or not DefenseProgress.isLocationUnlocked(cleared, locationId) then
		return false
	end
	local required = if config.requires then table.find(Difficulty.order, config.requires) else nil
	return DefenseProgress.clearedLevel(cleared, locationId) >= (required or 0)
end

-- What a win on this location and difficulty newly unlocks, as short texts for the end screen.
function DefenseProgress.unlocksAfterWin(cleared: Cleared, locationId: string, difficultyId: string): { string }
	local texts = {}
	local level = table.find(Difficulty.order, difficultyId)
	if not level or DefenseProgress.clearedLevel(cleared, locationId) >= level then
		return texts -- cleared before: nothing new
	end
	local nextDifficulty = Difficulty.order[level + 1]
	if nextDifficulty then
		table.insert(texts, `{Difficulty.list[nextDifficulty].displayName} ontgrendeld!`)
	end
	if difficultyId == Difficulty.list[Difficulty.endless].requires then
		table.insert(texts, `{Difficulty.list[Difficulty.endless].displayName} ontgrendeld!`)
	end
	local index = DefenseProgress.locationIndex(locationId)
	local nextLocation = if index and level == 1 then DefenseLocations.list[index + 1] else nil
	if nextLocation then
		table.insert(texts, `{nextLocation.displayName} ontgrendeld!`)
	end
	return texts
end

function DefenseProgress.encode(cleared: Cleared): string
	return HttpService:JSONEncode(cleared)
end

function DefenseProgress.decode(text: any): Cleared
	if typeof(text) ~= "string" or text == "" then
		return {}
	end
	local ok, result = pcall(HttpService.JSONDecode, HttpService, text)
	if not ok or typeof(result) ~= "table" then
		return {}
	end
	local cleared: Cleared = {}
	for locationId, level in result do
		if typeof(locationId) == "string" and typeof(level) == "number" then
			cleared[locationId] = level
		end
	end
	return cleared
end

return DefenseProgress
