--!strict
-- The location menu at the harbour (lobby): the sea chart (ChartMenu) with the 10 lighthouses to
-- defend. Opens when the server sends "OpenLocationMenu" (prompt "Uitvaren" at the motorboat).
-- Shows the chosen location's rule, how much stronger the enemies are, its enemies and
-- boss in 3D, and the chances of every attachment rarity on the chosen location and difficulty.
-- Only asks the server ("StartDefense"); the progress comes from the DefenseCleared attribute.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Attachments = require(ReplicatedStorage.Shared.Config.Attachments)
local Bosses = require(ReplicatedStorage.Shared.Config.Bosses)
local DefenseLocations = require(ReplicatedStorage.Shared.Config.DefenseLocations)
local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local DefenseProgress = require(ReplicatedStorage.Shared.DefenseProgress)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local ChartMenu = require(script.Parent.ChartMenu)
local EnemyPreview = require(script.Parent.EnemyPreview)
local PartySlots = require(script.Parent.PartySlots)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.post.colors

local MENU_NAME = "LocationMenu"
local PARTY_WIDTH = 420
local BUTTON_WIDTH = 124
local BUTTON_GAP = 8

local player = Players.LocalPlayer

type DifficultyButton = { button: TextButton, border: UIStroke, label: TextLabel, note: TextLabel }

local LocationMenuController = {}

local chart: ChartMenu.ChartMenu
local selectedLocation = DefenseLocations.list[1].id
local selectedDifficulty = Difficulty.default
local difficultyButtons: { [string]: DifficultyButton } = {}
local refreshParty: (PartySlots.LockCheck) -> ()

local function cleared(): DefenseProgress.Cleared
	return DefenseProgress.decode(player:GetAttribute(PlayerAttr.DefenseCleared))
end

-- The previous location, which has to be cleared on Normal before `locationId` opens.
local function previousLocation(locationId: string): DefenseLocations.LocationConfig?
	local index = DefenseProgress.locationIndex(locationId)
	return if index and index > 1 then DefenseLocations.list[index - 1] else nil
end

local function enemyList(location: DefenseLocations.LocationConfig): string
	local names = {}
	for _, roleId in Enemies.order do
		local name = location.names[roleId]
		if name then
			table.insert(names, name)
		end
	end
	return table.concat(names, ", ")
end

-- 4.5 -> "4,5%"
local function percent(value: number): string
	local text = string.gsub(tostring(value), "%.", ",")
	return `{text}%`
end

-- One row per rarity: its chance here on this difficulty, or on which difficulties you can get it.
local function chanceRows(location: number, difficultyId: string): { ChartMenu.ListRow }
	local rows: { ChartMenu.ListRow } = {}
	for _, rarityId in Attachments.rarityOrder do
		local rarity = Attachments.rarities[rarityId]
		local chance = AttachmentUtil.chances(location, difficultyId)[rarityId]
		local value = percent(chance)
		if chance <= 0 then
			local names = {}
			for _, otherId in Difficulty.order do
				if AttachmentUtil.chances(location, otherId)[rarityId] > 0 then
					table.insert(names, Difficulty.list[otherId].displayName)
				end
			end
			value = `alleen {table.concat(names, " en ")}`
		end
		table.insert(rows, { text = rarity.displayName, value = value, color = rarity.color, muted = chance <= 0 })
	end
	return rows
end

local function refreshDifficulties(progress: DefenseProgress.Cleared)
	-- Pick the highest open difficulty when the chosen one is locked here.
	if not DefenseProgress.isDifficultyUnlocked(progress, selectedLocation, selectedDifficulty) then
		selectedDifficulty = Difficulty.default
		for _, difficultyId in Difficulty.order do
			if DefenseProgress.isDifficultyUnlocked(progress, selectedLocation, difficultyId) then
				selectedDifficulty = difficultyId
			end
		end
	end
	for index, difficultyId in Difficulty.order do
		local item = difficultyButtons[difficultyId]
		local open = DefenseProgress.isDifficultyUnlocked(progress, selectedLocation, difficultyId)
		local selected = open and difficultyId == selectedDifficulty
		local previous = Difficulty.order[index - 1]
		item.note.Text = if selected
			then "gekozen"
			elseif open then "kies"
			elseif previous then `eerst {Difficulty.list[previous].displayName}`
			else "nog dicht"
		-- The chosen one is stamped in red.
		local color = if selected then colors.red elseif open then colors.ink else colors.inkMuted
		item.button.BackgroundColor3 = if selected then colors.note elseif open then colors.card else colors.paperDark
		item.button.AutoButtonColor = open
		item.button.Rotation = if selected then -2 else 0
		item.border.Color = color
		item.border.Thickness = if selected then 3 else 1
		item.label.TextColor3 = color
		item.note.TextColor3 = color
	end
end

local function refresh()
	local progress = cleared()
	local location = DefenseLocations.byId[selectedLocation]
	local index = DefenseProgress.locationIndex(selectedLocation) or 1
	local unlocked = DefenseProgress.isLocationUnlocked(progress, selectedLocation)
	local level = DefenseProgress.clearedLevel(progress, selectedLocation)
	refreshDifficulties(progress)

	chart.header.Text = `Vuurtoren {index} van {#DefenseLocations.list}`
	chart.title.Text = location.displayName
	chart.rule.Text = location.rule
	chart.enemies.Text = enemyList(location)
	if not unlocked then
		local previous = previousLocation(selectedLocation)
		chart.status.Text = if previous then `Dicht: haal eerst {previous.displayName}` else "Dicht"
		chart.status.TextColor3 = colors.red
	else
		chart.status.Text = if level > 0
			then `Gehaald op {Difficulty.list[Difficulty.order[level]].displayName}`
			else "Nog niet gehaald"
		chart.status.TextColor3 = colors.ink
	end

	local difficulty = Difficulty.list[selectedDifficulty]
	local scaling = DefenseLocations.scaling(selectedLocation)
	chart.stats[1].value.Text = ChartMenu.times(difficulty.enemyHealth * scaling.health)
	chart.stats[2].value.Text = ChartMenu.times(difficulty.enemyDamage * scaling.damage)
	chart.stats[3].value.Text = ChartMenu.times(difficulty.coins * scaling.coins)

	local boss: EnemyPreview.Boss = { id = location.bossId or Bosses.default, name = location.bossName }
	chart.setPreview(selectedLocation, EnemyPreview.items(location.names, location.models, boss, difficulty.enemyHealth * scaling.health))
	chart.listNote.Text = `1 attachment per speler, kans op {difficulty.displayName}:`
	chart.setList(chanceRows(DefenseProgress.locationIndex(selectedLocation) or 1, selectedDifficulty))

	for position, other in DefenseLocations.list do
		chart.setPoint(position, {
			open = DefenseProgress.isLocationUnlocked(progress, other.id),
			selected = other.id == selectedLocation,
			cleared = DefenseProgress.clearedLevel(progress, other.id) > 0,
		})
	end

	chart.setStartEnabled(unlocked)
	chart.startNote.Text = if unlocked then PartySlots.summary() else "nog dicht"
	refreshParty(function(member: Player): string?
		local memberCleared = DefenseProgress.decode(member:GetAttribute(PlayerAttr.DefenseCleared))
		return if DefenseProgress.isDifficultyUnlocked(memberCleared, selectedLocation, selectedDifficulty)
			then nil
			else "nog dicht"
	end)
end

local function buildDifficulties(paper: Frame)
	local left = ChartMenu.EDGE + PARTY_WIDTH + 16
	for index, difficultyId in Difficulty.order do
		local button = Instance.new("TextButton")
		button.Name = difficultyId
		button.Text = ""
		button.BorderSizePixel = 0
		button.Position = UDim2.fromOffset(left + (index - 1) * (BUTTON_WIDTH + BUTTON_GAP), ChartMenu.BOTTOM_Y)
		button.Size = UDim2.fromOffset(BUTTON_WIDTH, ChartMenu.BOTTOM_HEIGHT)
		button.Parent = paper
		local border = UiKit.border(button, colors.ink, 1)
		local label = PostKit.text(button, "Label", Difficulty.list[difficultyId].displayName, 21, colors.ink)
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.Position = UDim2.fromOffset(0, 16)
		label.Size = UDim2.new(1, 0, 0, 36)
		local note = PostKit.text(button, "Note", "", 15, colors.ink)
		note.TextXAlignment = Enum.TextXAlignment.Center
		note.Position = UDim2.fromOffset(0, 52)
		note.Size = UDim2.new(1, 0, 0, 22)
		difficultyButtons[difficultyId] = { button = button, border = border, label = label, note = note }
		button.Activated:Connect(function()
			if DefenseProgress.isDifficultyUnlocked(cleared(), selectedLocation, difficultyId) then
				selectedDifficulty = difficultyId
				refresh()
			end
		end)
	end
end

local function build()
	chart = ChartMenu.create(MENU_NAME, #DefenseLocations.list, function(index: number)
		selectedLocation = DefenseLocations.list[index].id
		refresh()
	end)
	chart.stats[1].caption.Text = "HP vijanden"
	chart.stats[2].caption.Text = "schade"
	chart.stats[3].caption.Text = "coins"
	chart.listTitle.Text = "Beloning als je wint"
	buildDifficulties(chart.paper)
	refreshParty = PartySlots.create(chart.paper, Vector2.new(ChartMenu.EDGE, ChartMenu.BOTTOM_Y), PARTY_WIDTH, ChartMenu.BOTTOM_HEIGHT)
	chart.start.Activated:Connect(function()
		if chart.start.Active then
			Remotes.get("StartDefense"):FireServer(selectedLocation, selectedDifficulty)
		end
	end)
end

local function open()
	-- Start on the newest open location.
	local progress = cleared()
	for _, location in DefenseLocations.list do
		if DefenseProgress.isLocationUnlocked(progress, location.id) then
			selectedLocation = location.id
		end
	end
	refresh()
	chart.open()
end

function LocationMenuController:Start()
	build()
	refresh()
	Remotes.get("OpenLocationMenu").OnClientEvent:Connect(open)
	player:GetAttributeChangedSignal(PlayerAttr.DefenseCleared):Connect(refresh)
	player:GetAttributeChangedSignal(PlayerAttr.PartyMembers):Connect(refresh)
end

return LocationMenuController
