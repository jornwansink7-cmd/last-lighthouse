--!strict
-- Story progress rules, shared by the lobby menu and the servers:
--   * stage N opens once stage N-1 is cleared (stage 1 is always open);
--   * stages 6-10 need upgrade Boathouse, 11-15 upgrade RadioTower (Config/StoryStages);
--   * a stage without a map is not built yet;
--   * on every stage Hard opens after Normal, Nightmare after Hard.
-- `cleared` is the highest stage cleared (DataService StoryStageCleared), `upgradesBought`
-- how many lobby upgrades are bought (they go in order).

local HttpService = game:GetService("HttpService")

local Difficulty = require(script.Parent.Config.Difficulty)
local StoryStages = require(script.Parent.Config.StoryStages)
local Upgrades = require(script.Parent.Config.Upgrades)

-- Stage (as text) -> difficulties cleared there (2 = Hard, 3 = Nightmare); only what is more than Normal.
export type Modes = { [string]: number }

local StoryProgress = {}

function StoryProgress.encodeModes(modes: Modes): string
	return HttpService:JSONEncode(modes)
end

function StoryProgress.decodeModes(value: any): Modes
	if typeof(value) ~= "string" or value == "" then
		return {}
	end
	local ok, decoded = pcall(HttpService.JSONDecode, HttpService, value)
	return if ok then StoryProgress.cleanModes(decoded) else {}
end

-- Keeps only existing stages with a sensible level (saved data, attributes).
function StoryProgress.cleanModes(value: any): Modes
	local modes: Modes = {}
	if typeof(value) == "table" then
		for stage in StoryStages.list do
			local level = value[tostring(stage)]
			if typeof(level) == "number" and level > 1 then
				modes[tostring(stage)] = math.clamp(math.floor(level), 2, #Difficulty.order)
			end
		end
	end
	return modes
end

-- How many difficulties are cleared on this stage (0 = none, 1 = Normal, ...).
function StoryProgress.clearedLevel(cleared: number, modes: Modes, stage: number): number
	return if stage > cleared then 0 else modes[tostring(stage)] or 1
end

-- Whether winning this stage on this difficulty would be the first time.
function StoryProgress.isFirstWin(cleared: number, modes: Modes, stage: number, difficultyId: string): boolean
	return (table.find(Difficulty.order, difficultyId) or 1) > StoryProgress.clearedLevel(cleared, modes, stage)
end

function StoryProgress.hasUpgrade(upgradesBought: number, upgradeId: string): boolean
	local upgrade = Upgrades.byId[upgradeId]
	local index = if upgrade then table.find(Upgrades.list, upgrade) else nil
	return index ~= nil and upgradesBought >= index
end

-- Why a stage cannot be played, or nil when it can.
function StoryProgress.lockReason(stage: number, cleared: number, upgradesBought: number): string?
	local config = StoryStages.list[stage]
	if not config then
		return "Deze stage bestaat niet"
	end
	if stage > cleared + 1 then
		return `Haal eerst stage {stage - 1}: {StoryStages.list[stage - 1].displayName}`
	end
	local upgradeId = StoryStages.requiredUpgrade(stage)
	if upgradeId and not StoryProgress.hasUpgrade(upgradesBought, upgradeId) then
		return `Herstel eerst: {Upgrades.byId[upgradeId].displayName}`
	end
	if not StoryStages.isBuilt(stage) then
		return "Nog niet gebouwd"
	end
	return nil
end

-- Why a stage cannot be played on a difficulty, or nil when it can.
function StoryProgress.difficultyLock(stage: number, difficultyId: string, cleared: number, modes: Modes, upgradesBought: number): string?
	local reason = StoryProgress.lockReason(stage, cleared, upgradesBought)
	if reason then
		return reason
	end
	local index = table.find(Difficulty.order, difficultyId)
	if not index then
		return "Deze moeilijkheid bestaat niet"
	end
	if index > StoryProgress.clearedLevel(cleared, modes, stage) + 1 then
		return `Haal deze stage eerst op {Difficulty.list[Difficulty.order[index - 1]].displayName}`
	end
	return nil
end

-- What clearing `stage` newly opens (texts for the end screen). Empty when it was cleared before.
function StoryProgress.unlocksAfterWin(cleared: number, modes: Modes, stage: number, difficultyId: string): { string }
	local texts: { string } = {}
	local level = table.find(Difficulty.order, difficultyId) or 1
	if level <= StoryProgress.clearedLevel(cleared, modes, stage) then
		return texts
	end
	local harder = Difficulty.order[level + 1]
	if harder then
		table.insert(texts, `{Difficulty.list[harder].displayName} ontgrendeld op deze stage!`)
	end
	local nextStage = StoryStages.list[stage + 1]
	if nextStage and stage > cleared then
		table.insert(texts, `Stage {stage + 1}: {nextStage.displayName} ontgrendeld!`)
	end
	return texts
end

return StoryProgress
