--!strict
-- The Schrootexpeditie menu at the sailboat by the boathouse (lobby): the sea chart (ChartMenu) with
-- the three areas. Opens when the server sends "OpenExpeditionMenu".
-- Shows what the chosen area is like, how strong its enemies are, how much scrap it gives, its
-- enemies in 3D, and how a run goes.
-- Only asks the server ("StartExpedition"); progress comes from the ExpeditionCleared,
-- ExpeditionModes and UpgradesBought attributes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local Expeditions = require(ReplicatedStorage.Shared.Config.Expeditions)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ExpeditionProgress = require(ReplicatedStorage.Shared.ExpeditionProgress)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local ChartMenu = require(script.Parent.ChartMenu)
local DifficultyPicker = require(script.Parent.DifficultyPicker)
local EnemyPreview = require(script.Parent.EnemyPreview)
local PartySlots = require(script.Parent.PartySlots)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.colors -- stripes in the list
local post = Theme.post.colors

local MENU_NAME = "ExpeditionMenu"
local PARTY_WIDTH = 380
local PICKER_LEFT = ChartMenu.EDGE + PARTY_WIDTH + 14
local PICKER_WIDTH = 426

local player = Players.LocalPlayer

local ExpeditionMenuController = {}

local chart: ChartMenu.ChartMenu
local selected = 1
local selectedDifficulty = Difficulty.default
local refreshPicker: DifficultyPicker.Refresh
local refreshParty: (PartySlots.LockCheck) -> ()

local function number(target: Player, attribute: string): number
	local value = target:GetAttribute(attribute)
	return if typeof(value) == "number" then value else 0
end

local function lockReason(target: Player, index: number): string?
	return ExpeditionProgress.lockReason(Expeditions.order[index], number(target, PlayerAttr.ExpeditionCleared), number(target, PlayerAttr.UpgradesBought))
end

local function modes(target: Player): ExpeditionProgress.Modes
	return ExpeditionProgress.decodeModes(target:GetAttribute(PlayerAttr.ExpeditionModes))
end

local function difficultyLock(target: Player, difficultyId: string): string?
	return ExpeditionProgress.difficultyLock(
		Expeditions.order[selected],
		difficultyId,
		number(target, PlayerAttr.ExpeditionCleared),
		modes(target),
		number(target, PlayerAttr.UpgradesBought)
	)
end

-- How a run goes, in four rows.
local function howRows(areaId: string): { ChartMenu.ListRow }
	return {
		{ text = "Doorzoek hopen", value = `rugzak: {UiKit.formatNumber(Expeditions.capacity(areaId, selectedDifficulty))}`, color = colors.scrap },
		{ text = "Roep de boot", value = `{Expeditions.extractionTime} s volhouden`, color = colors.info },
		{ text = "Ontsnapt", value = "alles bewaard", color = colors.good },
		{ text = "Gevallen", value = `{math.floor(Expeditions.deathKeep * 100)}% bewaard`, color = colors.danger },
	}
end

local function refresh()
	local area = Expeditions.list[selected]
	local reason = lockReason(player, selected)
	local cleared = number(player, PlayerAttr.ExpeditionCleared)
	local function isOpen(difficultyId: string): boolean
		return difficultyLock(player, difficultyId) == nil
	end
	if not isOpen(selectedDifficulty) then
		selectedDifficulty = Difficulty.default
	end
	refreshPicker(selectedDifficulty, isOpen)
	chart.header.Text = `Expeditie {selected} van {#Expeditions.list}`
	chart.title.Text = area.displayName
	chart.rule.Text = area.rule
	chart.enemies.Text = area.enemies
	if reason then
		chart.status.Text = `Dicht: {reason}`
		chart.status.TextColor3 = post.red
	else
		local level = ExpeditionProgress.clearedLevel(cleared, modes(player), area.id)
		chart.status.Text = if level > 0 then `Ontsnapt op {Difficulty.list[Difficulty.order[level]].displayName}` else "Nog niet ontsnapt"
		chart.status.TextColor3 = post.ink
	end

	local scaling = Expeditions.scaling(area.id, selectedDifficulty)
	chart.stats[1].value.Text = ChartMenu.times(scaling.health)
	chart.stats[2].value.Text = ChartMenu.times(scaling.damage)
	chart.stats[3].value.Text = ChartMenu.times(scaling.scrap)

	chart.setPreview(`Expedition{selected}`, EnemyPreview.items(area.names, area.models, nil, scaling.health))
	chart.setList(howRows(area.id))

	chart.setTheme(area.id, reason ~= nil)
	for index = 1, #Expeditions.list do
		chart.setPoint(index, {
			open = lockReason(player, index) == nil,
			selected = index == selected,
			cleared = index <= cleared,
		})
	end

	chart.setStartEnabled(reason == nil)
	chart.startNote.Text = if reason then "nog dicht" else PartySlots.summary()
	refreshParty(function(member: Player): string?
		return if difficultyLock(member, selectedDifficulty) then "nog dicht" else nil
	end)
end

local function build()
	chart = ChartMenu.create(MENU_NAME, #Expeditions.list, function(index: number)
		selected = index
		refresh()
	end)
	chart.stats[1].caption.Text = "HP vijanden"
	chart.stats[2].caption.Text = "schade"
	chart.stats[3].caption.Text = "schroot"
	chart.listTitle.Text = "Zo gaat het"
	chart.listNote.Text = "Je rugzak is pas van jou als je ontsnapt:"
	refreshPicker = DifficultyPicker.create(chart.paper, PICKER_LEFT, PICKER_WIDTH, Difficulty.order, function(difficultyId: string)
		if difficultyLock(player, difficultyId) == nil then
			selectedDifficulty = difficultyId
			refresh()
		end
	end)
	refreshParty = PartySlots.create(chart.paper, Vector2.new(ChartMenu.EDGE, ChartMenu.BOTTOM_Y), PARTY_WIDTH, ChartMenu.BOTTOM_HEIGHT)
	chart.start.Activated:Connect(function()
		if chart.start.Active then
			Remotes.get("StartExpedition"):FireServer(Expeditions.order[selected], selectedDifficulty)
		end
	end)
end

local function open()
	-- Start on the furthest open area.
	selected = 1
	for index = 1, #Expeditions.list do
		if lockReason(player, index) == nil then
			selected = index
		end
	end
	refresh()
	chart.open()
end

function ExpeditionMenuController:Start()
	build()
	refresh()
	Remotes.get("OpenExpeditionMenu").OnClientEvent:Connect(open)
	for _, attribute in { PlayerAttr.ExpeditionCleared, PlayerAttr.ExpeditionModes, PlayerAttr.UpgradesBought, PlayerAttr.PartyMembers } do
		player:GetAttributeChangedSignal(attribute):Connect(refresh)
	end
end

return ExpeditionMenuController
