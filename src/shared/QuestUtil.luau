--!strict
-- Rules of the daily assignments (Config/Quests): which ones a player can get, drawing three, swapping,
-- counting. Works on plain tables, so the server and the menu use the same code.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Quests = require(ReplicatedStorage.Shared.Config.Quests)
local DefenseProgress = require(ReplicatedStorage.Shared.DefenseProgress)

export type Quest = { id: string, progress: number, claimed: boolean }
export type State = {
	day: number, -- 0 = never drawn
	list: { Quest },
	swaps: number, -- used today
}
export type Progress = { storyCleared: number, defenseCleared: DefenseProgress.Cleared }

local QuestUtil = {}

function QuestUtil.empty(): State
	return { day = 0, list = {}, swaps = 0 }
end

function QuestUtil.today(now: number): number
	return math.floor(now / Quests.daySeconds)
end

function QuestUtil.secondsLeft(now: number): number
	return Quests.daySeconds - now % Quests.daySeconds
end

function QuestUtil.isDone(quest: Quest): boolean
	local config = Quests.byId[quest.id]
	return config ~= nil and quest.progress >= config.goal
end

-- A finished assignment whose reward has not been fetched.
function QuestUtil.isReady(quest: Quest): boolean
	return not quest.claimed and QuestUtil.isDone(quest)
end

function QuestUtil.reward(quest: Quest): number
	local config = Quests.byId[quest.id]
	return if config then Quests.tiers[config.tier].scrap else 0
end

function QuestUtil.canDo(config: Quests.QuestConfig, progress: Progress): boolean
	local needs = config.needs
	if not needs then
		return true
	end
	if needs.storyCleared and progress.storyCleared < needs.storyCleared then
		return false
	end
	if needs.defenseLevel then
		for _, level in progress.defenseCleared do
			if level >= needs.defenseLevel then
				return true
			end
		end
		return false
	end
	return true
end

-- One assignment of this tier, preferably not from `avoidIds` and from a mode not in `avoidModes`.
local function draw(tier: string, progress: Progress, avoidIds: { [string]: boolean }, avoidModes: { [string]: boolean }, random: Random): string?
	local best: { string } = {}
	local bestScore = -1
	for _, config in Quests.list do
		if config.tier ~= tier or not QuestUtil.canDo(config, progress) then
			continue
		end
		local score = (if avoidIds[config.id] then 0 else 2) + (if avoidModes[config.mode] then 0 else 1)
		if score > bestScore then
			best, bestScore = {}, score
		end
		if score == bestScore then
			table.insert(best, config.id)
		end
	end
	return if #best > 0 then best[random:NextInteger(1, #best)] else nil
end

-- Three new ones for `day`; not the ones of `old` when there is a choice.
function QuestUtil.newDay(old: State, day: number, progress: Progress, random: Random): State
	local avoidIds: { [string]: boolean } = {}
	for _, quest in old.list do
		avoidIds[quest.id] = true
	end
	local modes: { [string]: boolean } = {}
	local list: { Quest } = {}
	for _, tier in Quests.tierOrder do
		local id = draw(tier, progress, avoidIds, modes, random)
		if id then
			modes[Quests.byId[id].mode] = true
			table.insert(list, { id = id, progress = 0, claimed = false })
		end
	end
	return { day = day, list = list, swaps = 0 }
end

-- Another assignment of the same tier in place `index`. Returns why not, or nil when it worked.
function QuestUtil.swap(state: State, index: number, progress: Progress, random: Random): string?
	local quest = state.list[index]
	if not quest then
		return "Die opdracht is er niet meer"
	elseif state.swaps >= Quests.swapsPerDay then
		return "Je hebt vandaag al gewisseld"
	elseif quest.claimed or QuestUtil.isDone(quest) then
		return "Deze opdracht is al klaar"
	end
	local avoidIds: { [string]: boolean } = { [quest.id] = true }
	local modes: { [string]: boolean } = {}
	for n, other in state.list do
		if n ~= index then
			modes[Quests.byId[other.id].mode] = true
		end
	end
	local id = draw(Quests.byId[quest.id].tier, progress, avoidIds, modes, random)
	if not id or id == quest.id then
		return "Er is geen andere opdracht"
	end
	state.list[index] = { id = id, progress = 0, claimed = false }
	state.swaps += 1
	return nil
end

export type Step = { text: string, progress: number, goal: number, done: boolean }

-- Counts `amount` of an event. Returns the assignments worth a message (a quarter further, or done),
-- and whether anything changed.
function QuestUtil.count(state: State, event: string, amount: number): ({ Step }, boolean)
	local steps: { Step } = {}
	local changed = false
	for _, quest in state.list do
		local config = Quests.byId[quest.id]
		if not config or config.event ~= event or quest.progress >= config.goal then
			continue
		end
		local before = quest.progress
		quest.progress = math.min(config.goal, before + amount)
		changed = true
		local step = math.max(1, config.goal / Quests.toastSteps)
		if math.floor(quest.progress / step) > math.floor(before / step) or quest.progress >= config.goal then
			table.insert(steps, { text = config.text, progress = quest.progress, goal = config.goal, done = quest.progress >= config.goal })
		end
	end
	return steps, changed
end

-- Saved data: only known assignments with sensible numbers.
function QuestUtil.clean(state: any): State
	if typeof(state) ~= "table" or typeof(state.day) ~= "number" or typeof(state.list) ~= "table" then
		return QuestUtil.empty()
	end
	local list: { Quest } = {}
	for _, quest in state.list do
		local config = if typeof(quest) == "table" then Quests.byId[quest.id] else nil
		if config and typeof(quest.progress) == "number" then
			table.insert(list, { id = config.id, progress = math.clamp(math.floor(quest.progress), 0, config.goal), claimed = quest.claimed == true })
		end
	end
	return { day = state.day, list = list, swaps = if typeof(state.swaps) == "number" then state.swaps else 0 }
end

function QuestUtil.encode(state: State): string
	return HttpService:JSONEncode(state)
end

function QuestUtil.decode(text: any): State
	if typeof(text) ~= "string" or text == "" then
		return QuestUtil.empty()
	end
	local ok, state = pcall(function()
		return HttpService:JSONDecode(text)
	end)
	return QuestUtil.clean(if ok then state else nil)
end

return QuestUtil
