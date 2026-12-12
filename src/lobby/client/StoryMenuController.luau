--!strict
-- The story menu at the old rowboat (lobby): the sea chart (ChartMenu) with the 15 islands. Opens
-- when the server sends "OpenStoryMenu".
-- Shows what is special about the chosen island, how strong its enemies are, the boss (or the
-- strongest enemy), and what finishing it gives.
-- Only asks the server ("StartStory"); progress comes from the StoryStageCleared and
-- UpgradesBought attributes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Attachments = require(ReplicatedStorage.Shared.Config.Attachments)
local Bosses = require(ReplicatedStorage.Shared.Config.Bosses)
local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)
local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local StoryProgress = require(ReplicatedStorage.Shared.StoryProgress)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local WeaponUtil = require(ReplicatedStorage.Shared.WeaponUtil)
local ChartMenu = require(script.Parent.ChartMenu)
local PartySlots = require(script.Parent.PartySlots)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.colors

local MENU_NAME = "StoryMenu"
local PARTY_WIDTH = 868

local player = Players.LocalPlayer

local StoryMenuController = {}

local chart: ChartMenu.ChartMenu
local selectedStage = 1
local refreshParty: (PartySlots.LockCheck) -> ()

local function number(target: Player, attribute: string): number
	local value = target:GetAttribute(attribute)
	return if typeof(value) == "number" then value else 0
end

local function lockReason(target: Player, stage: number): string?
	return StoryProgress.lockReason(stage, number(target, PlayerAttr.StoryStageCleared), number(target, PlayerAttr.UpgradesBought))
end

-- The strongest role on an island without a boss: the one with the most health.
local function strongestRole(config: StoryStages.StageConfig): string
	local strongest = "Walker"
	local names: { [string]: string } = config.names or {}
	for roleId in names do
		if roleId ~= "Boss" and Enemies.roles[roleId].maxHealth > Enemies.roles[strongest].maxHealth then
			strongest = roleId
		end
	end
	return strongest
end

-- What finishing the stage gives: new weapons in the shop, a boss attachment, a clue.
local function rewardRows(stage: number, config: StoryStages.StageConfig): { ChartMenu.ListRow }
	local rows: { ChartMenu.ListRow } = {}
	for _, weaponId in WeaponUtil.ordered() do
		local weapon = Weapons[weaponId]
		if weapon.unlockStage == stage then
			table.insert(rows, { text = weapon.displayName, value = "te koop", color = colors.gold })
		end
	end
	if config.bossName then
		table.insert(rows, { text = "Attachment", value = "1 per speler", color = Attachments.rarities.Epic.color })
	end
	if config.rescue then
		table.insert(rows, { text = "De overlevenden", value = "gered", color = colors.good })
	elseif config.clue then
		table.insert(rows, { text = "Een aanwijzing", value = "laatste huis", color = colors.info })
	end
	table.insert(rows, { text = "Coins per vijand", value = "voor iedereen", color = colors.coin })
	return rows
end

local function refresh()
	local config = StoryStages.list[selectedStage]
	local reason = lockReason(player, selectedStage)
	local cleared = number(player, PlayerAttr.StoryStageCleared)
	chart.header.Text = `Stage {selectedStage} van {#StoryStages.list}`
	chart.title.Text = config.displayName
	chart.rule.Text = config.rule
	chart.enemies.Text = config.enemies
	if reason then
		chart.status.Text = `Dicht: {reason}`
		chart.status.TextColor3 = colors.danger
	else
		chart.status.Text = if selectedStage <= cleared then "Gehaald" else "Nog niet gehaald"
		chart.status.TextColor3 = colors.parchmentText
	end

	local scaling = StoryStages.scaling(selectedStage)
	chart.stats[1].value.Text = ChartMenu.times(scaling.health)
	chart.stats[2].value.Text = ChartMenu.times(scaling.damage)
	chart.stats[3].value.Text = tostring(if config.encounters then #config.encounters else 0)

	if config.bossName then
		local bossId = config.bossId or Bosses.default
		local health = Enemies.roles.Boss.maxHealth * Bosses.list[bossId].healthScale * scaling.health
		chart.setPreview("Boss", bossId)
		chart.viewName.Text = config.bossName
		chart.viewNote.Text = `Baas · {UiKit.formatNumber(health)} HP`
	else
		local roleId = strongestRole(config)
		chart.setPreview(roleId, nil)
		chart.viewName.Text = if config.names and config.names[roleId]
			then config.names[roleId]
			else Enemies.roles[roleId].displayName
		chart.viewNote.Text = "Sterkste vijand"
	end
	chart.setList(rewardRows(selectedStage, config))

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
		return lockReason(member, selectedStage)
	end)
end

local function build()
	chart = ChartMenu.create(MENU_NAME, #StoryStages.list, function(stage: number)
		selectedStage = stage
		refresh()
	end)
	chart.stats[1].caption.Text = "HP vijanden"
	chart.stats[2].caption.Text = "schade"
	chart.stats[3].caption.Text = "groepen"
	chart.listTitle.Text = "Wat het oplevert"
	chart.listNote.Text = "Als je levend wegvaart:"
	refreshParty = PartySlots.create(chart.board, Vector2.new(ChartMenu.EDGE, chart.bottomY), PARTY_WIDTH, chart.bottomHeight)
	chart.start.Activated:Connect(function()
		if chart.start.Active then
			Remotes.get("StartStory"):FireServer(selectedStage)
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
	for _, attribute in { PlayerAttr.StoryStageCleared, PlayerAttr.UpgradesBought, PlayerAttr.PartyMembers } do
		player:GetAttributeChangedSignal(attribute):Connect(refresh)
	end
end

return StoryMenuController
