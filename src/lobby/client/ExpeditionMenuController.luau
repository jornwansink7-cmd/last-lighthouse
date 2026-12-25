--!strict
-- The Schrootexpeditie menu at the sailboat by the boathouse (lobby): the sea chart (ChartMenu) with
-- the three areas. Opens when the server sends "OpenExpeditionMenu".
-- Shows what the chosen area is like, how strong its enemies are, how much scrap it gives, its
-- enemies in 3D, and how a run goes.
-- Only asks the server ("StartExpedition"); progress comes from the ExpeditionCleared and
-- UpgradesBought attributes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Expeditions = require(ReplicatedStorage.Shared.Config.Expeditions)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ExpeditionProgress = require(ReplicatedStorage.Shared.ExpeditionProgress)
local ChartMenu = require(script.Parent.ChartMenu)
local EnemyPreview = require(script.Parent.EnemyPreview)
local PartySlots = require(script.Parent.PartySlots)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.colors -- stripes in the list
local post = Theme.post.colors

local MENU_NAME = "ExpeditionMenu"
local PARTY_WIDTH = 816

local player = Players.LocalPlayer

local ExpeditionMenuController = {}

local chart: ChartMenu.ChartMenu
local selected = 1
local refreshParty: (PartySlots.LockCheck) -> ()

local function number(target: Player, attribute: string): number
	local value = target:GetAttribute(attribute)
	return if typeof(value) == "number" then value else 0
end

local function lockReason(target: Player, index: number): string?
	return ExpeditionProgress.lockReason(Expeditions.order[index], number(target, PlayerAttr.ExpeditionCleared), number(target, PlayerAttr.UpgradesBought))
end

-- How a run goes, in four rows.
local function howRows(): { ChartMenu.ListRow }
	return {
		{ text = "Doorzoek hopen en kratten", value = "schroot", color = colors.scrap },
		{ text = "Roep de boot", value = `{Expeditions.extractionTime} s volhouden`, color = colors.info },
		{ text = "Ontsnapt", value = "alles bewaard", color = colors.good },
		{ text = "Gevallen", value = `{math.floor(Expeditions.deathKeep * 100)}% bewaard`, color = colors.danger },
	}
end

local function refresh()
	local area = Expeditions.list[selected]
	local reason = lockReason(player, selected)
	local cleared = number(player, PlayerAttr.ExpeditionCleared)
	chart.header.Text = `Expeditie {selected} van {#Expeditions.list}`
	chart.title.Text = area.displayName
	chart.rule.Text = area.rule
	chart.enemies.Text = area.enemies
	if reason then
		chart.status.Text = `Dicht: {reason}`
		chart.status.TextColor3 = post.red
	else
		chart.status.Text = if selected <= cleared then "Al eens ontsnapt" else "Nog niet ontsnapt"
		chart.status.TextColor3 = post.ink
	end

	chart.stats[1].value.Text = ChartMenu.times(area.health)
	chart.stats[2].value.Text = ChartMenu.times(area.damage)
	chart.stats[3].value.Text = ChartMenu.times(area.scrap)

	chart.setPreview(`Expedition{selected}`, EnemyPreview.items(area.names, area.models, nil, area.health))
	chart.setList(howRows())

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
		return lockReason(member, selected)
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
	refreshParty = PartySlots.create(chart.paper, Vector2.new(ChartMenu.EDGE, ChartMenu.BOTTOM_Y), PARTY_WIDTH, ChartMenu.BOTTOM_HEIGHT)
	chart.start.Activated:Connect(function()
		if chart.start.Active then
			Remotes.get("StartExpedition"):FireServer(Expeditions.order[selected])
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
	for _, attribute in { PlayerAttr.ExpeditionCleared, PlayerAttr.UpgradesBought, PlayerAttr.PartyMembers } do
		player:GetAttributeChangedSignal(attribute):Connect(refresh)
	end
end

return ExpeditionMenuController
