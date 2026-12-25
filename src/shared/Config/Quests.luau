--!strict
-- Assignments for Schroot, from the notice board on the island square (upgrade `upgradeId`).
-- Every day three new ones: one easy, one normal, one hard, only ones the player can already do
-- (shared/QuestUtil). Once a day one of them can be swapped. The match places count progress
-- (match/server/QuestProgressService); the reward is fetched at the board (lobby/server/QuestService).

export type Tier = "Easy" | "Normal" | "Hard"

-- What counts. For everyone in the server, except Kill* and Search (only whoever did it).
export type Event =
	"Kill" -- an enemy finished off, in any mode
	| "KillStory"
	| "KillExpedition"
	| "Wave" -- a wave cleared in Verdedigen
	| "DefenseWin"
	| "DefenseWinHard" -- on Hard or Nightmare
	| "DefenseWinNightmare"
	| "StoryWin"
	| "StoryBossWin" -- a stage with a boss (5, 10, 15)
	| "Boss" -- a boss defeated, in any mode
	| "ExpeditionBoss"
	| "Search" -- a scrap pile searched
	| "Escape" -- away from an expedition
	| "EscapeFull" -- the same with a full backpack
	| "ScrapSaved" -- scrap brought home

-- Which progress a quest needs before it can be drawn.
export type Needs = {
	storyCleared: number?, -- highest story stage cleared, at least this
	defenseLevel: number?, -- some location with all its levels won on this difficulty (1 Normal, 2 Hard)
}

export type QuestConfig = {
	id: string, -- saved: never reuse an id for something else
	tier: Tier,
	mode: string, -- the three of a day come from different modes when possible
	event: Event,
	goal: number,
	text: string,
	needs: Needs?,
}

local Quests = {
	upgradeId = "Boathouse", -- the first Schroot comes with the Botenhuis
	daySeconds = 86400, -- a day starts at 0:00 UTC
	checkInterval = 20, -- seconds between checks for a new day (lobby)
	swapsPerDay = 1,
	cooldown = 0.5, -- seconds between requests of one player
	distance = 16, -- studs from the board the server accepts
	promptDistance = 10,
	menuDistance = 14, -- studs: walk further away and the menu closes
	toastSteps = 4, -- during a match: a message at every 1/4 of the goal (small goals: every step)

	tierOrder = { "Easy", "Normal", "Hard" } :: { Tier },
	tiers = {
		Easy = { displayName = "Makkelijk", scrap = 40, color = Color3.fromRGB(110, 200, 90) },
		Normal = { displayName = "Gewoon", scrap = 80, color = Color3.fromRGB(110, 170, 230) },
		Hard = { displayName = "Moeilijk", scrap = 150, color = Color3.fromRGB(240, 130, 60) },
	} :: { [string]: { displayName: string, scrap: number, color: Color3 } },

	list = {
		{ id = "Kill40", tier = "Easy", mode = "Any", event = "Kill", goal = 40, text = "Versla 40 vijanden" },
		{ id = "Waves4", tier = "Easy", mode = "Defense", event = "Wave", goal = 4, text = "Overleef 4 waves in Verdedigen" },
		{ id = "KillStory20", tier = "Easy", mode = "Story", event = "KillStory", goal = 20, text = "Versla 20 vijanden in Story" },
		{ id = "Search10", tier = "Easy", mode = "Expedition", event = "Search", goal = 10, text = "Doorzoek 10 schroothopen op expeditie" },

		{ id = "Kill120", tier = "Normal", mode = "Any", event = "Kill", goal = 120, text = "Versla 120 vijanden" },
		{ id = "DefenseWin1", tier = "Normal", mode = "Defense", event = "DefenseWin", goal = 1, text = "Win een potje Verdedigen" },
		{ id = "StoryWin1", tier = "Normal", mode = "Story", event = "StoryWin", goal = 1, text = "Haal een Story-stage" },
		{ id = "Escape1", tier = "Normal", mode = "Expedition", event = "Escape", goal = 1, text = "Ontsnap van een expeditie" },
		{ id = "KillExpedition40", tier = "Normal", mode = "Expedition", event = "KillExpedition", goal = 40, text = "Versla 40 vijanden op expeditie" },

		{ id = "Boss2", tier = "Hard", mode = "Any", event = "Boss", goal = 2, text = "Versla 2 bazen" },
		{ id = "DefenseWinHard1", tier = "Hard", mode = "Defense", event = "DefenseWinHard", goal = 1, text = "Win Verdedigen op Hard of hoger", needs = { defenseLevel = 1 } },
		{ id = "DefenseWinNightmare1", tier = "Hard", mode = "Defense", event = "DefenseWinNightmare", goal = 1, text = "Win Verdedigen op Nightmare", needs = { defenseLevel = 2 } },
		{ id = "StoryWin3", tier = "Hard", mode = "Story", event = "StoryWin", goal = 3, text = "Haal 3 Story-stages" },
		{ id = "StoryBoss1", tier = "Hard", mode = "Story", event = "StoryBossWin", goal = 1, text = "Haal een Story-stage met een baas", needs = { storyCleared = 4 } },
		{ id = "EscapeFull1", tier = "Hard", mode = "Expedition", event = "EscapeFull", goal = 1, text = "Ontsnap met een volle rugzak" },
		{ id = "ScrapSaved300", tier = "Hard", mode = "Expedition", event = "ScrapSaved", goal = 300, text = "Breng 300 schroot thuis van expedities" },
		{ id = "ExpeditionBoss1", tier = "Hard", mode = "Expedition", event = "ExpeditionBoss", goal = 1, text = "Versla een baas op expeditie" },
	} :: { QuestConfig },
	byId = {} :: { [string]: QuestConfig },
}

for _, quest in Quests.list do
	assert(not Quests.byId[quest.id], `Quest {quest.id} is in the list twice`)
	Quests.byId[quest.id] = quest
end

return Quests
