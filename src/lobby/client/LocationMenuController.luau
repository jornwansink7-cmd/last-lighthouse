--!strict
-- The location menu at the harbour (lobby), a parchment page. Opens when the server sends
-- "OpenLocationMenu" (prompt "Uitvaren" at the motorboat).
--   Top: the chosen Defense location (name, enemies, boss, what you cleared there).
--   Middle: a row of diamonds, one per location (locked ones are dark, cleared ones get a tick).
--   Bottom: the difficulties (locked ones show what to clear first) and "Vertrekken".
-- Only asks the server ("StartDefense"); the progress comes from the DefenseCleared attribute.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local DefenseLocations = require(ReplicatedStorage.Shared.Config.DefenseLocations)
local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)
local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local DefenseProgress = require(ReplicatedStorage.Shared.DefenseProgress)
local GameState = require(ReplicatedStorage.Shared.GameState)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local PartySlots = require(script.Parent.PartySlots)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.colors

local MENU_NAME = "LocationMenu"
local PADDING = 28
local DIAMOND_SIZE = 46
local DIAMOND_SELECTED_SIZE = 60
local DIAMOND_ROW_Y = 330 -- centre of the diamond row, pixels from the top of the menu
local BUTTON_HEIGHT = 56
local INK = colors.parchmentText

local player = Players.LocalPlayer

type Diamond = { frame: Frame, number: TextLabel, tick: TextLabel }

local LocationMenuController = {}

local gui: ScreenGui
local selectedLocation = DefenseLocations.list[1].id
local selectedDifficulty = Difficulty.default
local openedAt: Vector3? = nil

local titleLabel: TextLabel
local subtitleLabel: TextLabel
local enemiesLabel: TextLabel
local bossLabel: TextLabel
local statusLabel: TextLabel
local diamonds: { [string]: Diamond } = {}
local difficultyButtons: { [string]: TextButton } = {}
local startButton: TextButton
local hintLabel: TextLabel

local function cleared(): DefenseProgress.Cleared
	return DefenseProgress.decode(player:GetAttribute(PlayerAttr.DefenseCleared))
end

local refreshParty: (PartySlots.LockCheck) -> () = function() end

local function newLabel(parent: Instance, text: string, font: Font, size: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.FontFace = font
	label.TextSize = size
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextWrapped = true
	label.Text = text
	label.Parent = parent
	return label
end

local function newButton(parent: Instance, text: string): TextButton
	local button = Instance.new("TextButton")
	button.AutoButtonColor = true
	button.BackgroundColor3 = colors.button
	button.FontFace = Theme.fonts.title
	button.TextSize = 24
	button.TextColor3 = colors.buttonText
	button.Text = text
	button.Parent = parent
	Instance.new("UICorner").Parent = button
	return button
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
	return if #names > 0 then table.concat(names, ", ") else "Wezens van de nacht"
end

local function refresh()
	local progress = cleared()
	local location = DefenseLocations.byId[selectedLocation]
	local index = DefenseProgress.locationIndex(selectedLocation) or 1
	local unlocked = DefenseProgress.isLocationUnlocked(progress, selectedLocation)
	local level = DefenseProgress.clearedLevel(progress, selectedLocation)

	titleLabel.Text = location.displayName
	subtitleLabel.Text = `Verdedigen · locatie {index} van {#DefenseLocations.list} · 7 waves`
	enemiesLabel.Text = `Vijanden: {enemyList(location)}`
	bossLabel.Text = `Baas van wave 7: {location.bossName}`
	if not unlocked then
		local previous = previousLocation(selectedLocation)
		statusLabel.Text = if previous then `Dicht: haal eerst {previous.displayName} op Normaal` else "Dicht"
		statusLabel.TextColor3 = colors.danger
	elseif level > 0 then
		statusLabel.Text = `Gehaald op {Difficulty.list[Difficulty.order[level]].displayName}`
		statusLabel.TextColor3 = colors.good
	else
		statusLabel.Text = "Nog niet gehaald"
		statusLabel.TextColor3 = INK
	end

	for locationId, diamond in diamonds do
		local isOpen = DefenseProgress.isLocationUnlocked(progress, locationId)
		local isSelected = locationId == selectedLocation
		local size = if isSelected then DIAMOND_SELECTED_SIZE else DIAMOND_SIZE
		diamond.frame.Size = UDim2.fromOffset(size, size)
		diamond.frame.BackgroundColor3 = if not isOpen then colors.buttonDisabled elseif isSelected then colors.goldHover else colors.gold
		diamond.number.TextColor3 = if isOpen then colors.buttonText else colors.textMuted
		diamond.tick.Visible = DefenseProgress.clearedLevel(progress, locationId) > 0
	end

	-- Pick the highest open difficulty when the chosen one is locked here.
	if not DefenseProgress.isDifficultyUnlocked(progress, selectedLocation, selectedDifficulty) then
		selectedDifficulty = Difficulty.default
		for _, difficultyId in Difficulty.order do
			if DefenseProgress.isDifficultyUnlocked(progress, selectedLocation, difficultyId) then
				selectedDifficulty = difficultyId
			end
		end
	end
	local hint = ""
	for _, difficultyId in Difficulty.order do
		local button = difficultyButtons[difficultyId]
		local open = DefenseProgress.isDifficultyUnlocked(progress, selectedLocation, difficultyId)
		local isSelected = open and difficultyId == selectedDifficulty
		button.Text = Difficulty.list[difficultyId].displayName .. (if open then "" else "  (dicht)")
		button.BackgroundColor3 = if not open then colors.buttonDisabled elseif isSelected then colors.parchment else colors.row
		button.TextColor3 = if not open then colors.textMuted elseif isSelected then INK else colors.text
		button.AutoButtonColor = open
	end
	local difficulty = Difficulty.list[selectedDifficulty]
	if unlocked then
		local scaling = DefenseLocations.scaling(selectedLocation)
		local function times(value: number): string
			return `×{math.floor(value * 10 + 0.5) / 10}`
		end
		hint = `{difficulty.displayName}: vijanden {times(difficulty.enemyHealth * scaling.health)} HP, {times(difficulty.enemyDamage * scaling.damage)} schade, {times(difficulty.coins * scaling.coins)} coins`
	end
	hintLabel.Text = hint
	startButton.Active = unlocked
	startButton.AutoButtonColor = unlocked
	startButton.BackgroundColor3 = if unlocked then colors.button else colors.buttonDisabled
	startButton.TextColor3 = if unlocked then colors.buttonText else colors.textMuted
	refreshParty(function(member: Player): string?
		local memberCleared = DefenseProgress.decode(member:GetAttribute(PlayerAttr.DefenseCleared))
		return if DefenseProgress.isDifficultyUnlocked(memberCleared, selectedLocation, selectedDifficulty)
			then nil
			else "nog dicht"
	end)
end

local function buildHeader(menu: Frame)
	local small = newLabel(menu, "Kies een vuurtoren om te verdedigen", Theme.fonts.body, 20, INK)
	small.Position = UDim2.fromOffset(PADDING, 18)
	small.Size = UDim2.new(1, -PADDING * 2 - 50, 0, 24)

	titleLabel = newLabel(menu, "", Theme.fonts.title, 52, INK)
	titleLabel.Position = UDim2.fromOffset(PADDING, 44)
	titleLabel.Size = UDim2.new(1, -PADDING * 2, 0, 60)
	subtitleLabel = newLabel(menu, "", Theme.fonts.body, 20, INK)
	subtitleLabel.Position = UDim2.fromOffset(PADDING, 104)
	subtitleLabel.Size = UDim2.new(1, -PADDING * 2, 0, 24)

	local divider = Instance.new("Frame")
	divider.Name = "Divider"
	divider.BorderSizePixel = 0
	divider.BackgroundColor3 = colors.goldDark
	divider.Position = UDim2.fromOffset(PADDING, 136)
	divider.Size = UDim2.new(1, -PADDING * 2, 0, 2)
	divider.Parent = menu

	enemiesLabel = newLabel(menu, "", Theme.fonts.body, 22, INK)
	enemiesLabel.Position = UDim2.fromOffset(PADDING, 150)
	enemiesLabel.Size = UDim2.new(1, -PADDING * 2, 0, 52)
	bossLabel = newLabel(menu, "", Theme.fonts.title, 26, INK)
	bossLabel.Position = UDim2.fromOffset(PADDING, 204)
	bossLabel.Size = UDim2.new(1, -PADDING * 2, 0, 32)
	statusLabel = newLabel(menu, "", Theme.fonts.title, 24, INK)
	statusLabel.Position = UDim2.fromOffset(PADDING, 240)
	statusLabel.Size = UDim2.new(1, -PADDING * 2, 0, 30)
end

local function buildDiamonds(menu: Frame)
	local count = #DefenseLocations.list
	local line = Instance.new("Frame")
	line.Name = "Line"
	line.BorderSizePixel = 0
	line.BackgroundColor3 = colors.goldDark
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.Position = UDim2.new(0.5, 0, 0, DIAMOND_ROW_Y)
	line.Size = UDim2.new(1, -PADDING * 2 - DIAMOND_SIZE, 0, 4)
	line.Parent = menu
	for index, location in DefenseLocations.list do
		local xScale = (index - 0.5) / count
		-- An invisible button over the diamond so the rotated frame keeps a square click area.
		local hitBox = Instance.new("TextButton")
		hitBox.Name = `Location{index}`
		hitBox.Text = ""
		hitBox.BackgroundTransparency = 1
		hitBox.AnchorPoint = Vector2.new(0.5, 0.5)
		hitBox.Position = UDim2.new(xScale, 0, 0, DIAMOND_ROW_Y)
		hitBox.Size = UDim2.fromOffset(DIAMOND_SELECTED_SIZE + 10, DIAMOND_SELECTED_SIZE + 10)
		hitBox.ZIndex = 3
		hitBox.Parent = menu

		local frame = Instance.new("Frame")
		frame.Name = "Diamond"
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Position = UDim2.fromScale(0.5, 0.5)
		frame.Rotation = 45
		frame.BackgroundColor3 = colors.gold
		frame.Parent = hitBox
		local stroke = Instance.new("UIStroke")
		stroke.Color = colors.goldDark
		stroke.Thickness = 3
		stroke.Parent = frame

		local number = newLabel(hitBox, tostring(index), Theme.fonts.title, 26, colors.buttonText)
		number.TextXAlignment = Enum.TextXAlignment.Center
		number.Size = UDim2.fromScale(1, 1)
		number.ZIndex = 2
		local tick = newLabel(hitBox, "✓", Theme.fonts.title, 22, colors.good)
		tick.TextXAlignment = Enum.TextXAlignment.Center
		tick.AnchorPoint = Vector2.new(0.5, 0)
		tick.Position = UDim2.new(0.5, 0, 1, -2)
		tick.Size = UDim2.fromOffset(30, 24)
		tick.TextStrokeTransparency = 0.6

		diamonds[location.id] = { frame = frame, number = number, tick = tick }
		hitBox.Activated:Connect(function()
			selectedLocation = location.id
			refresh()
		end)
	end
end

local function buildBottom(menu: Frame)
	local buttonWidth = 170
	for index, difficultyId in Difficulty.order do
		local button = newButton(menu, Difficulty.list[difficultyId].displayName)
		button.Name = difficultyId
		button.AnchorPoint = Vector2.new(0, 1)
		button.Position = UDim2.new(0, PADDING + (index - 1) * (buttonWidth + 12), 1, -PADDING)
		button.Size = UDim2.fromOffset(buttonWidth, BUTTON_HEIGHT)
		difficultyButtons[difficultyId] = button
		button.Activated:Connect(function()
			if DefenseProgress.isDifficultyUnlocked(cleared(), selectedLocation, difficultyId) then
				selectedDifficulty = difficultyId
				refresh()
			end
		end)
	end

	startButton = newButton(menu, "Vertrekken")
	startButton.Name = "Start"
	startButton.TextSize = 30
	startButton.AnchorPoint = Vector2.new(1, 1)
	startButton.Position = UDim2.new(1, -PADDING, 1, -PADDING)
	startButton.Size = UDim2.fromOffset(220, BUTTON_HEIGHT)
	startButton.Activated:Connect(function()
		if startButton.Active then
			Remotes.get("StartDefense"):FireServer(selectedLocation, selectedDifficulty)
		end
	end)

	hintLabel = newLabel(menu, "", Theme.fonts.body, 18, INK)
	hintLabel.AnchorPoint = Vector2.new(0, 1)
	hintLabel.Position = UDim2.new(0, PADDING, 1, -PADDING - BUTTON_HEIGHT - 8)
	hintLabel.Size = UDim2.new(1, -PADDING * 2, 0, 24)
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "LocationMenu"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Enabled = false

	local menu = Instance.new("Frame")
	menu.Name = "Menu"
	menu.AnchorPoint = Vector2.new(0.5, 0.5)
	menu.Position = UDim2.fromScale(0.5, 0.5)
	menu.Size = UDim2.fromOffset(Lobby.locationMenuSize.X, Lobby.locationMenuSize.Y)
	menu.BackgroundColor3 = colors.parchment
	menu.Parent = gui
	local border = Instance.new("UIStroke") -- own border: UiKit only borders dark panels
	border.Color = colors.goldDark
	border.Thickness = 4
	border.Parent = menu

	-- Modal frees the mouse in first person.
	local close = newButton(menu, "X")
	close.Name = "Close"
	close.Modal = true
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -14, 0, 14)
	close.Size = UDim2.fromOffset(40, 40)
	close.Activated:Connect(function()
		MenuStack.close(MENU_NAME)
	end)

	buildHeader(menu)
	buildDiamonds(menu)
	buildBottom(menu)
	refreshParty = PartySlots.create(menu, DIAMOND_ROW_Y + 78, PADDING)
	UiKit.fitToScreen(menu)
	UiKit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")

	MenuStack.register(MENU_NAME, function(visible: boolean)
		gui.Enabled = visible
		if not visible then
			if openedAt then
				Remotes.get("CloseBoatMenu"):FireServer() -- ends the party at the boat
			end
			openedAt = nil
		end
	end)
end

local function rootPosition(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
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
	openedAt = rootPosition()
	MenuStack.open(MENU_NAME)
end

function LocationMenuController:Start()
	build()
	refresh()
	Remotes.get("OpenLocationMenu").OnClientEvent:Connect(open)
	player:GetAttributeChangedSignal(PlayerAttr.DefenseCleared):Connect(refresh)
	player:GetAttributeChangedSignal(PlayerAttr.PartyMembers):Connect(refresh)
	-- Walking away closes the menu.
	RunService.Heartbeat:Connect(function()
		local from = openedAt
		local position = rootPosition()
		if from and position and (position - from).Magnitude > Lobby.locationMenuCloseDistance then
			MenuStack.close(MENU_NAME)
		end
	end)
end

return LocationMenuController
