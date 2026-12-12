--!strict
-- The story menu at the old rowboat (lobby), a parchment page like the location menu. Opens when
-- the server sends "OpenStoryMenu".
--   Top: the chosen stage (island, enemies, what is special, boss, whether you cleared it).
--   Middle: a row of 15 diamonds (locked ones are dark, cleared ones get a tick).
--   Bottom: why it is locked, or "Vertrekken".
-- Only asks the server ("StartStory"); progress comes from the StoryStageCleared and
-- UpgradesBought attributes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local GameState = require(ReplicatedStorage.Shared.GameState)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local StoryProgress = require(ReplicatedStorage.Shared.StoryProgress)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local PartySlots = require(script.Parent.PartySlots)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.colors

local MENU_NAME = "StoryMenu"
local PADDING = 28
local DIAMOND_SIZE = 34
local DIAMOND_SELECTED_SIZE = 46
local DIAMOND_ROW_Y = 350 -- centre of the diamond row, pixels from the top of the menu
local BUTTON_HEIGHT = 56
local INK = colors.parchmentText

local player = Players.LocalPlayer

type Diamond = { frame: Frame, number: TextLabel, tick: TextLabel }

local StoryMenuController = {}

local gui: ScreenGui
local selectedStage = 1
local openedAt: Vector3? = nil

local titleLabel: TextLabel
local subtitleLabel: TextLabel
local enemiesLabel: TextLabel
local specialLabel: TextLabel
local statusLabel: TextLabel
local hintLabel: TextLabel
local startButton: TextButton
local diamonds: { Diamond } = {}

local function number(attribute: string): number
	local value = player:GetAttribute(attribute)
	return if typeof(value) == "number" then value else 0
end

local function cleared(): number
	return number(PlayerAttr.StoryStageCleared)
end

local function lockReason(stage: number): string?
	return StoryProgress.lockReason(stage, cleared(), number(PlayerAttr.UpgradesBought))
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

local function refresh()
	local config = StoryStages.list[selectedStage]
	local reason = lockReason(selectedStage)
	titleLabel.Text = config.displayName
	subtitleLabel.Text = `Story · stage {selectedStage} van {#StoryStages.list}`
	enemiesLabel.Text = `Vijanden: {config.enemies}`
	local special = `Bijzonder: {config.special}`
	if config.bossName then
		special ..= `  ·  Baas: {config.bossName}`
	end
	specialLabel.Text = special
	if reason then
		statusLabel.Text = `Dicht: {reason}`
		statusLabel.TextColor3 = colors.danger
	elseif selectedStage <= cleared() then
		statusLabel.Text = "Gehaald"
		statusLabel.TextColor3 = colors.good
	else
		statusLabel.Text = "Nog niet gehaald"
		statusLabel.TextColor3 = INK
	end

	for stage, diamond in diamonds do
		local open = lockReason(stage) == nil
		local isSelected = stage == selectedStage
		local size = if isSelected then DIAMOND_SELECTED_SIZE else DIAMOND_SIZE
		diamond.frame.Size = UDim2.fromOffset(size, size)
		diamond.frame.BackgroundColor3 = if not open then colors.buttonDisabled elseif isSelected then colors.goldHover else colors.gold
		diamond.number.TextColor3 = if open then colors.buttonText else colors.textMuted
		diamond.tick.Visible = stage <= cleared()
	end

	local open = reason == nil
	local scaling = StoryStages.scaling(selectedStage)
	hintLabel.Text = if open
		then `Vijanden: ×{math.floor(scaling.health * 10 + 0.5) / 10} HP, ×{math.floor(scaling.damage * 10 + 0.5) / 10} schade`
		else ""
	startButton.Active = open
	startButton.AutoButtonColor = open
	startButton.BackgroundColor3 = if open then colors.button else colors.buttonDisabled
	startButton.TextColor3 = if open then colors.buttonText else colors.textMuted
	refreshParty(function(member: Player): string?
		local memberCleared = member:GetAttribute(PlayerAttr.StoryStageCleared)
		local memberUpgrades = member:GetAttribute(PlayerAttr.UpgradesBought)
		return StoryProgress.lockReason(
			selectedStage,
			if typeof(memberCleared) == "number" then memberCleared else 0,
			if typeof(memberUpgrades) == "number" then memberUpgrades else 0
		)
	end)
end

local function buildHeader(menu: Frame)
	local small = newLabel(menu, "Kies een eiland om te doorzoeken", Theme.fonts.body, 20, INK)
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
	enemiesLabel.Size = UDim2.new(1, -PADDING * 2, 0, 30)
	specialLabel = newLabel(menu, "", Theme.fonts.title, 24, INK)
	specialLabel.Position = UDim2.fromOffset(PADDING, 186)
	specialLabel.Size = UDim2.new(1, -PADDING * 2, 0, 32)
	statusLabel = newLabel(menu, "", Theme.fonts.title, 24, INK)
	statusLabel.Position = UDim2.fromOffset(PADDING, 226)
	statusLabel.Size = UDim2.new(1, -PADDING * 2, 0, 30)
end

local function buildDiamonds(menu: Frame)
	local count = #StoryStages.list
	local line = Instance.new("Frame")
	line.Name = "Line"
	line.BorderSizePixel = 0
	line.BackgroundColor3 = colors.goldDark
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.Position = UDim2.new(0.5, 0, 0, DIAMOND_ROW_Y)
	line.Size = UDim2.new(1, -PADDING * 2 - DIAMOND_SIZE, 0, 4)
	line.Parent = menu
	local row = Instance.new("Frame")
	row.Name = "Stages"
	row.BackgroundTransparency = 1
	row.Position = UDim2.fromOffset(PADDING, DIAMOND_ROW_Y - DIAMOND_SELECTED_SIZE)
	row.Size = UDim2.new(1, -PADDING * 2, 0, DIAMOND_SELECTED_SIZE * 2)
	row.Parent = menu
	for stage = 1, count do
		-- An invisible button over the diamond so the rotated frame keeps a square click area.
		local hitBox = Instance.new("TextButton")
		hitBox.Name = `Stage{stage}`
		hitBox.Text = ""
		hitBox.BackgroundTransparency = 1
		hitBox.AnchorPoint = Vector2.new(0.5, 0.5)
		hitBox.Position = UDim2.fromScale((stage - 0.5) / count, 0.5)
		hitBox.Size = UDim2.fromOffset(DIAMOND_SELECTED_SIZE, DIAMOND_SELECTED_SIZE)
		hitBox.ZIndex = 3
		hitBox.Parent = row

		local frame = Instance.new("Frame")
		frame.Name = "Diamond"
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Position = UDim2.fromScale(0.5, 0.5)
		frame.Rotation = 45
		frame.Parent = hitBox
		local stroke = Instance.new("UIStroke")
		stroke.Color = colors.goldDark
		stroke.Thickness = 3
		stroke.Parent = frame

		local numberLabel = newLabel(hitBox, tostring(stage), Theme.fonts.title, 20, colors.buttonText)
		numberLabel.TextXAlignment = Enum.TextXAlignment.Center
		numberLabel.Size = UDim2.fromScale(1, 1)
		numberLabel.ZIndex = 2
		local tick = newLabel(hitBox, "✓", Theme.fonts.title, 20, colors.good)
		tick.TextXAlignment = Enum.TextXAlignment.Center
		tick.AnchorPoint = Vector2.new(0.5, 0)
		tick.Position = UDim2.new(0.5, 0, 1, 0)
		tick.Size = UDim2.fromOffset(30, 22)
		tick.TextStrokeTransparency = 0.6

		diamonds[stage] = { frame = frame, number = numberLabel, tick = tick }
		hitBox.Activated:Connect(function()
			selectedStage = stage
			refresh()
		end)
	end
end

local function buildBottom(menu: Frame)
	startButton = newButton(menu, "Vertrekken")
	startButton.Name = "Start"
	startButton.TextSize = 30
	startButton.AnchorPoint = Vector2.new(1, 1)
	startButton.Position = UDim2.new(1, -PADDING, 1, -PADDING)
	startButton.Size = UDim2.fromOffset(220, BUTTON_HEIGHT)
	startButton.Activated:Connect(function()
		if startButton.Active then
			Remotes.get("StartStory"):FireServer(selectedStage)
		end
	end)

	hintLabel = newLabel(menu, "", Theme.fonts.body, 18, INK)
	hintLabel.AnchorPoint = Vector2.new(0, 1)
	hintLabel.Position = UDim2.new(0, PADDING, 1, -PADDING - 16)
	hintLabel.Size = UDim2.new(1, -PADDING * 2 - 240, 0, 24)
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "StoryMenu"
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
	refreshParty = PartySlots.create(menu, DIAMOND_ROW_Y + 64, PADDING)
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
	-- Start on the next stage to play (or the last open one).
	selectedStage = 1
	for stage = 1, #StoryStages.list do
		if lockReason(stage) == nil then
			selectedStage = stage
		end
	end
	refresh()
	openedAt = rootPosition()
	MenuStack.open(MENU_NAME)
end

function StoryMenuController:Start()
	build()
	refresh()
	Remotes.get("OpenStoryMenu").OnClientEvent:Connect(open)
	player:GetAttributeChangedSignal(PlayerAttr.StoryStageCleared):Connect(refresh)
	player:GetAttributeChangedSignal(PlayerAttr.UpgradesBought):Connect(refresh)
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

return StoryMenuController
