--!strict
-- Schrootexpeditie progress rules, shared by the lobby menu and the expedition server:
--   * you need upgrade Boathouse (Config/Expeditions.upgradeId): you leave with its sailboat;
--   * area N opens once you got away from area N-1 (the first is always open);
--   * an area without a map is not built yet;
--   * in every area Hard opens after Normal, Nightmare after Hard.
-- `cleared` = how many areas the player got away from (DataService ExpeditionCleared).

local HttpService = game:GetService("HttpService")

local Difficulty = require(script.Parent.Config.Difficulty)
local Expeditions = require(script.Parent.Config.Expeditions)
local Upgrades = require(script.Parent.Config.Upgrades)
local StoryProgress = require(script.Parent.StoryProgress)

-- Area id -> difficulties you got away from there (2 = Hard, 3 = Nightmare); only what is more than Normal.
export type Modes = { [string]: number }

local ExpeditionProgress = {}

function ExpeditionProgress.encodeModes(modes: Modes): string
	return HttpService:JSONEncode(modes)
end

function ExpeditionProgress.decodeModes(value: any): Modes
	if typeof(value) ~= "string" or value == "" then
		return {}
	end
	local ok, decoded = pcall(HttpService.JSONDecode, HttpService, value)
	return if ok then ExpeditionProgress.cleanModes(decoded) else {}
end

-- Keeps only existing areas with a sensible level (saved data, attributes).
function ExpeditionProgress.cleanModes(value: any): Modes
	local modes: Modes = {}
	if typeof(value) == "table" then
		for _, areaId in Expeditions.order do
			local level = value[areaId]
			if typeof(level) == "number" and level > 1 then
				modes[areaId] = math.clamp(math.floor(level), 2, #Difficulty.order)
			end
		end
	end
	return modes
end

-- On how many difficulties the player got away from this area (0 = none, 1 = Normal, ...).
function ExpeditionProgress.clearedLevel(cleared: number, modes: Modes, areaId: string): number
	return if (Expeditions.index(areaId) or math.huge) > cleared then 0 else modes[areaId] or 1
end

-- Why an area cannot be played, or nil when it can.
function ExpeditionProgress.lockReason(areaId: string, cleared: number, upgradesBought: number): string?
	local index = Expeditions.index(areaId)
	if not index then
		return "Dit gebied bestaat niet"
	end
	if not StoryProgress.hasUpgrade(upgradesBought, Expeditions.upgradeId) then
		return `Herstel eerst: {Upgrades.byId[Expeditions.upgradeId].displayName}`
	end
	if index > cleared + 1 then
		return `Ontsnap eerst uit {Expeditions.list[index - 1].displayName}`
	end
	if not Expeditions.list[index].map then
		return "Nog niet gebouwd"
	end
	return nil
end

-- Why an area cannot be played on a difficulty, or nil when it can.
function ExpeditionProgress.difficultyLock(areaId: string, difficultyId: string, cleared: number, modes: Modes, upgradesBought: number): string?
	local reason = ExpeditionProgress.lockReason(areaId, cleared, upgradesBought)
	if reason then
		return reason
	end
	local index = table.find(Difficulty.order, difficultyId)
	if not index then
		return "Deze moeilijkheid bestaat niet"
	end
	if index > ExpeditionProgress.clearedLevel(cleared, modes, areaId) + 1 then
		return `Ontsnap hier eerst op {Difficulty.list[Difficulty.order[index - 1]].displayName}`
	end
	return nil
end

-- What getting away from an area newly opens (texts for the end screen).
function ExpeditionProgress.unlocksAfterEscape(cleared: number, modes: Modes, areaId: string, difficultyId: string): { string }
	local index = Expeditions.index(areaId)
	local level = table.find(Difficulty.order, difficultyId) or 1
	local texts: { string } = {}
	if not index or level <= ExpeditionProgress.clearedLevel(cleared, modes, areaId) then
		return texts
	end
	local harder = Difficulty.order[level + 1]
	if harder then
		table.insert(texts, `{Difficulty.list[harder].displayName} ontgrendeld in dit gebied!`)
	end
	local nextArea = Expeditions.list[index + 1]
	if nextArea and index > cleared then
		table.insert(texts, `{nextArea.displayName} is open!`)
	end
	return texts
end

return ExpeditionProgress
