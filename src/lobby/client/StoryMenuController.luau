--!strict
-- The story menu at the old rowboat (lobby): the sea chart (ChartMenu) with the 15 islands. Opens
-- when the server sends "OpenStoryMenu".
-- Shows what is special about the chosen island, how you search there, all
-- its enemies in 3D, what finishing it gives, and the clue you found there (or the one that leads there).
-- Only asks the server ("StartStory"); progress comes from the StoryStageCleared,
-- StoryModes and UpgradesBought attributes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bosses = require(ReplicatedStorage.Shared.Config.Bosses)
local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local StorySearch = require(ReplicatedStorage.Shared.Config.StorySearch)
local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiImages = require(ReplicatedStorage.Shared.Config.UiImages)
local GameState = require(ReplicatedStorage.Shared.GameState)
local CoinUtil = require(ReplicatedStorage.Shared.CoinUtil)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local PotionUtil = require(ReplicatedStorage.Shared.PotionUtil)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ChestUtil = require(ReplicatedStorage.Shared.ChestUtil)
local StoryProgress = require(ReplicatedStorage.Shared.StoryProgress)
local ChartMenu = require(script.Parent.ChartMenu)
local DifficultyPicker = require(script.Parent.DifficultyPicker)
local EnemyPreview = require(script.Parent.EnemyPreview)
local PartySlots = require(script.Parent.PartySlots)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.colors -- stripes in the list
local post = Theme.post.colors

local MENU_NAME = "StoryMenu"
local PARTY_WIDTH = 380
local PICKER_LEFT = ChartMenu.EDGE + PARTY_WIDTH + 14
local PICKER_WIDTH = 426

local player = Players.LocalPlayer

local StoryMenuController = {}

local chart: ChartMenu.ChartMenu
local selectedStage = 1
local selectedDifficulty = Difficulty.default
local refreshPicker: DifficultyPicker.Refresh
local refreshParty: (PartySlots.LockCheck) -> ()

local function number(target: Player, attribute: string): number
	local value = target:GetAttribute(attribute)
	return if typeof(value) == "number" then value else 0
end

local function lockReason(target: Player, stage: number): string?
	return StoryProgress.lockReason(stage, number(target, PlayerAttr.StoryStageCleared), number(target, PlayerAttr.UpgradesBought))
end

local function modes(target: Player): StoryProgress.Modes
	return StoryProgress.decodeModes(target:GetAttribute(PlayerAttr.StoryModes))
end

local function difficultyLock(target: Player, difficultyId: string): string?
	return StoryProgress.difficultyLock(
		selectedStage,
		difficultyId,
		number(target, PlayerAttr.StoryStageCleared),
		modes(target),
		number(target, PlayerAttr.UpgradesBought)
	)
end

local function stepsOf(config: StoryStages.StageConfig): { StorySearch.Step }
	return config.steps or {}
end

-- What finishing the stage gives: its weapon chest, coins hidden there, a clue.
local function rewardRows(stage: number, config: StoryStages.StageConfig): { ChartMenu.ListRow }
	local rows: { ChartMenu.ListRow } = {}
	-- With a luck potion you win a better chest (or maybe one more).
	local lucky = PotionUtil.decode(player:GetAttribute(PlayerAttr.Potion)).kind == "Luck"
	local chestId, extra = selectedDifficulty, 0
	if lucky then
		chestId, extra = PotionUtil.luckyChest(selectedDifficulty)
	end
	local difficulty = Difficulty.story[chestId]
	local again = ChestUtil.clearReward(stage, false)
	local now = ChestUtil.clearReward(stage, StoryProgress.isFirstWin(number(player, PlayerAttr.StoryStageCleared), modes(player), stage, selectedDifficulty))
	table.insert(rows, {
		text = ChestUtil.displayName(stage, chestId),
		value = if now > again then `{now}× de eerste keer` else `{again}× per keer`,
		color = difficulty.color,
	})
	if extra > 0 then
		table.insert(rows, { text = "Extra kist (Geluksdrank)", value = `{math.round(extra * 100)}% kans`, color = difficulty.color })
	end
	if difficulty.tierUp > 0 then
		table.insert(rows, { text = "Wapen één tier hoger", value = `{math.round(difficulty.tierUp * 100)}% kans`, color = difficulty.color })
	end
	for _, step in stepsOf(config) do
		if step.coins then
			table.insert(rows, { text = "Een schat", value = `+{NumberFormat.short(CoinUtil.scaled(step.coins, StoryStages.scaling(stage, selectedDifficulty).coins))} coins`, color = colors.coin })
		end
	end
	if config.rescue then
		table.insert(rows, { text = "De overlevenden", value = "gered", color = colors.good })
	elseif config.clue then
		table.insert(rows, { text = config.clue, value = "aanwijzing", color = colors.info })
	end
	table.insert(rows, { text = "Coins per vijand", value = "voor iedereen", color = colors.coin })
	return rows
end

-- "Zoeken: voetsporen, puin ruimen, kasten en kisten"
local function searchLine(config: StoryStages.StageConfig): string
	local names: { string } = {}
	for _, step in stepsOf(config) do
		local name = StorySearch.kindNames[step.kind]
		if name and name ~= "" and not table.find(names, name) then
			table.insert(names, name)
		end
	end
	return if #names > 0 then `Zoeken: {table.concat(names, ", ")}` else ""
end

-- The clue you found on this island; before that, the one that leads to it.
local function clueNote(stage: number, cleared: number): string
	local found = if stage <= cleared then stage else stage - 1
	local config = StoryStages.list[found]
	if stage - 1 > cleared then
		return `Je weet nog niet waar dit eiland ligt. Zoek eerst de aanwijzing in stage {cleared + 1}.`
	elseif not config or config.rescue then
		return ""
	end
	return `{if found == stage then "Hier gevonden" else `Uit stage {found}`}: {config.clueText or ""}`
end

local function refresh()
	local config = StoryStages.list[selectedStage]
	local reason = lockReason(player, selectedStage)
	local cleared = number(player, PlayerAttr.StoryStageCleared)
	local function isOpen(difficultyId: string): boolean
		return difficultyLock(player, difficultyId) == nil
	end
	if not isOpen(selectedDifficulty) then
		selectedDifficulty = Difficulty.default
	end
	refreshPicker(selectedDifficulty, isOpen)
	chart.header.Text = `Stage {selectedStage} van {#StoryStages.list}`
	chart.title.Text = config.displayName
	local replay = if Players.LocalPlayer:GetAttribute(PlayerAttr.SurvivorsRescued) == true then config.replay else nil
	chart.rule.Text = if replay then replay.rule else config.rule
	chart.enemies.Text = `Vijanden: {config.enemies}\n{searchLine(config)}`
	chart.note.Text = clueNote(selectedStage, cleared)
	if reason then
		chart.status.Text = `Dicht: {reason}`
		chart.status.TextColor3 = post.red
	else
		local level = StoryProgress.clearedLevel(cleared, modes(player), selectedStage)
		chart.status.Text = if level > 0 then `Gehaald op {Difficulty.list[Difficulty.order[level]].displayName}` else "Nog niet gehaald"
		chart.status.TextColor3 = post.ink
	end

	local scaling = StoryStages.scaling(selectedStage, selectedDifficulty)

	local boss: EnemyPreview.Boss? = nil
	if config.bossName then
		boss = { id = config.bossId or Bosses.default, name = config.bossName }
	end
	chart.setPreview(`Stage{selectedStage}`, EnemyPreview.items(config.names or {}, config.models, boss, scaling.health))
	chart.setList(rewardRows(selectedStage, config))

	chart.setTheme("Story", reason ~= nil)
	for stage = 1, #StoryStages.list do
		chart.setPoint(stage, {
			open = lockReason(player, stage) == nil,
			selected = stage == selectedStage,
			cleared = stage <= cleared,
		})
	end

	chart.setStartEnabled(reason == nil)
	chart.startNote.Text = if reason then "nog dicht" else PartySlots.summary()
	refreshParty(function(member: Player): string?
		return if difficultyLock(member, selectedDifficulty) then "nog dicht" else nil
	end)
end

local function build()
	chart = ChartMenu.create(MENU_NAME, #StoryStages.list, function(stage: number)
		selectedStage = stage
		refresh()
	end, UiImages.places.Story)
	chart.listTitle.Text = "Wat het oplevert"
	chart.listNote.Text = "Als je levend wegvaart:"
	refreshPicker = DifficultyPicker.create(chart.paper, PICKER_LEFT, PICKER_WIDTH, Difficulty.order, function(difficultyId: string)
		if difficultyLock(player, difficultyId) == nil then
			selectedDifficulty = difficultyId
			refresh()
		end
	end)
	refreshParty = PartySlots.create(chart.paper, Vector2.new(ChartMenu.EDGE, ChartMenu.BOTTOM_Y), PARTY_WIDTH, ChartMenu.BOTTOM_HEIGHT)
	chart.start.Activated:Connect(function()
		if chart.start.Active then
			Remotes.get("StartStory"):FireServer(selectedStage, selectedDifficulty)
		end
	end)
end

local function open()
	-- Start on the next stage to play (or the last open one).
	selectedStage = 1
	for stage = 1, #StoryStages.list do
		if lockReason(player, stage) == nil then
			selectedStage = stage
		end
	end
	refresh()
	chart.open()
end

function StoryMenuController:Start()
	build()
	refresh()
	Remotes.get("OpenStoryMenu").OnClientEvent:Connect(open)
	for _, attribute in { PlayerAttr.StoryStageCleared, PlayerAttr.StoryModes, PlayerAttr.UpgradesBought, PlayerAttr.PartyMembers, PlayerAttr.Potion } do
		player:GetAttributeChangedSignal(attribute):Connect(refresh)
	end
end

return StoryMenuController
