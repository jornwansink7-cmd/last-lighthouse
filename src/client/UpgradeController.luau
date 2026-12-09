--!strict
-- Doubloon counter and the upgrade menu (toggle with U). The menu frees the mouse
-- while open. Buying only sends a request; the server checks phase, level and money.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Theme = require(ReplicatedStorage.Shared.Config.Theme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local MenuStack = require(script.Parent.MenuStack)

local Attr = GameState.Attributes
local PlayerAttr = GameState.PlayerAttributes
local Phases = GameState.Phases

local MENU_KEY = Enum.KeyCode.U
local MENU_NAME = "Upgrades"
local FEEDBACK_TIME = 2.5
local ROW_HEIGHT = 78

local player = Players.LocalPlayer

type Row = {
	level: TextLabel,
	active: TextLabel,
	button: TextButton,
}

local UpgradeController = {}

local doubloonLabel: TextLabel
local pearlLabel: TextLabel
local menu: Frame
local feedbackLabel: TextLabel
local dayNotice: TextLabel
local rows: { [string]: Row } = {}
local feedbackToken = 0

local function corner(parent: Instance, radius: number?)
	local uiCorner = Instance.new("UICorner")
	uiCorner.CornerRadius = UDim.new(0, radius or 8)
	uiCorner.Parent = parent
end

local function text(name: string, parent: Instance, size: number, font: Font?): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.FontFace = font or Theme.fonts.body
	label.TextSize = size
	label.TextColor3 = Theme.colors.text
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = parent
	return label
end

local function getNumber(instance: Instance, name: string): number
	local value = instance:GetAttribute(name)
	return if typeof(value) == "number" then value else 0
end

local function isDay(): boolean
	return ReplicatedStorage:GetAttribute(Attr.Phase) == Phases.Day
end

local function refresh()
	local doubloons = getNumber(player, PlayerAttr.Doubloons)
	doubloonLabel.Text = `{doubloons} doubloons`
	pearlLabel.Text = `{getNumber(player, PlayerAttr.Pearls)} parels`
	dayNotice.Visible = not isDay()

	for _, id in Upgrades.order do
		local row = rows[id]
		local upgrade = Upgrades.list[id]
		local level = getNumber(player, Upgrades.playerAttributePrefix .. id)
		local activeLevel = getNumber(ReplicatedStorage, Upgrades.effectiveAttributePrefix .. id)
		row.level.Text = `Niv. {level}/{upgrade.maxLevel}`
		row.active.Text = if activeLevel > level then `Actief in deze server: niv. {activeLevel}` else ""

		if level >= upgrade.maxLevel then
			row.button.Text = "Max"
			row.button.BackgroundColor3 = Theme.colors.buttonDisabled
		else
			local cost = Upgrades.getCost(id, level)
			local canBuy = isDay() and doubloons >= cost
			row.button.Text = `Koop · {cost}`
			row.button.BackgroundColor3 = if canBuy then Theme.colors.button else Theme.colors.buttonDisabled
		end
	end
end

local function showFeedback(success: boolean, message: string)
	feedbackToken += 1
	local token = feedbackToken
	feedbackLabel.Text = message
	feedbackLabel.TextColor3 = if success then Theme.colors.good else Theme.colors.danger
	feedbackLabel.Visible = true
	task.delay(FEEDBACK_TIME, function()
		if feedbackToken == token then
			feedbackLabel.Visible = false
		end
	end)
end

local function buildRow(id: string, index: number, parent: Instance)
	local upgrade = Upgrades.list[id]

	local frame = Instance.new("Frame")
	frame.Name = id
	frame.Position = UDim2.new(0, 16, 0, 60 + (index - 1) * (ROW_HEIGHT + 8))
	frame.Size = UDim2.new(1, -32, 0, ROW_HEIGHT)
	frame.BackgroundColor3 = Theme.colors.row
	frame.Parent = parent
	corner(frame)

	local name = text("Name", frame, 20, Theme.fonts.title)
	name.Position = UDim2.fromOffset(14, 8)
	name.Size = UDim2.new(1, -170, 0, 24)
	name.Text = upgrade.displayName

	local description = text("Description", frame, 14)
	description.Position = UDim2.fromOffset(14, 32)
	description.Size = UDim2.new(1, -170, 0, 20)
	description.TextColor3 = Theme.colors.textMuted
	description.TextTruncate = Enum.TextTruncate.AtEnd
	description.Text = upgrade.description

	local active = text("Active", frame, 13)
	active.Position = UDim2.fromOffset(14, 52)
	active.Size = UDim2.new(1, -170, 0, 18)
	active.TextColor3 = Theme.colors.info

	local level = text("Level", frame, 16, Theme.fonts.title)
	level.AnchorPoint = Vector2.new(1, 0)
	level.Position = UDim2.new(1, -14, 0, 8)
	level.Size = UDim2.fromOffset(140, 22)
	level.TextXAlignment = Enum.TextXAlignment.Right

	local button = Instance.new("TextButton")
	button.Name = "Buy"
	button.AnchorPoint = Vector2.new(1, 1)
	button.Position = UDim2.new(1, -14, 1, -10)
	button.Size = UDim2.fromOffset(140, 32)
	button.FontFace = Theme.fonts.title
	button.TextSize = 16
	button.TextColor3 = Theme.colors.text
	button.AutoButtonColor = true
	button.Parent = frame
	corner(button, 6)
	button.Activated:Connect(function()
		Remotes.get("BuyUpgrade"):FireServer(id)
	end)

	rows[id] = { level = level, active = active, button = button }
end

local function buildGui()
	local gui = Instance.new("ScreenGui")
	gui.Name = "UpgradeHud"
	gui.ResetOnSpawn = false

	doubloonLabel = text("Doubloons", gui, 24, Theme.fonts.title)
	doubloonLabel.AnchorPoint = Vector2.new(1, 0)
	doubloonLabel.Position = UDim2.new(1, -24, 0, 8)
	doubloonLabel.Size = UDim2.fromOffset(260, 30)
	doubloonLabel.TextXAlignment = Enum.TextXAlignment.Right
	doubloonLabel.TextColor3 = Theme.colors.gold
	doubloonLabel.TextStrokeTransparency = 0.4

	pearlLabel = text("Pearls", gui, 18, Theme.fonts.title)
	pearlLabel.AnchorPoint = Vector2.new(1, 0)
	pearlLabel.Position = UDim2.new(1, -24, 0, 38)
	pearlLabel.Size = UDim2.fromOffset(260, 22)
	pearlLabel.TextXAlignment = Enum.TextXAlignment.Right
	pearlLabel.TextColor3 = Theme.colors.pearl
	pearlLabel.TextStrokeTransparency = 0.4

	local hint = text("MenuHint", gui, 14)
	hint.AnchorPoint = Vector2.new(1, 0)
	hint.Position = UDim2.new(1, -24, 0, 62)
	hint.Size = UDim2.fromOffset(260, 18)
	hint.TextXAlignment = Enum.TextXAlignment.Right
	hint.TextColor3 = Theme.colors.textMuted
	hint.TextStrokeTransparency = 0.6
	hint.Text = `{MENU_KEY.Name}: upgrades  ·  I: inventaris`

	local count = #Upgrades.order
	menu = Instance.new("Frame")
	menu.Name = "UpgradeMenu"
	menu.AnchorPoint = Vector2.new(0.5, 0.5)
	menu.Position = UDim2.fromScale(0.5, 0.5)
	menu.Size = UDim2.fromOffset(520, 60 + count * (ROW_HEIGHT + 8) + 56)
	menu.BackgroundColor3 = Theme.colors.panel
	menu.Visible = false
	menu.Active = true -- clicks on the menu never reach the gun
	menu.Parent = gui
	UiKit.fitToScreen(menu)
	corner(menu, 12)

	local title = text("Title", menu, 28, Theme.fonts.title)
	title.Position = UDim2.fromOffset(16, 12)
	title.Size = UDim2.new(1, -80, 0, 36)
	title.Text = "Upgrades"

	-- A modal button frees the mouse from first-person lock while the menu is open.
	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.Modal = true
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -12, 0, 12)
	close.Size = UDim2.fromOffset(36, 36)
	close.BackgroundColor3 = Theme.colors.row
	close.FontFace = Theme.fonts.title
	close.TextSize = 20
	close.TextColor3 = Theme.colors.text
	close.Text = "X"
	close.Parent = menu
	corner(close, 6)
	close.Activated:Connect(function()
		MenuStack.close(MENU_NAME)
	end)

	for index, id in Upgrades.order do
		buildRow(id, index, menu)
	end

	dayNotice = text("DayNotice", menu, 14)
	dayNotice.AnchorPoint = Vector2.new(0, 1)
	dayNotice.Position = UDim2.new(0, 16, 1, -30)
	dayNotice.Size = UDim2.new(1, -32, 0, 18)
	dayNotice.TextColor3 = Theme.colors.textMuted
	dayNotice.Text = "Kopen kan alleen overdag."

	feedbackLabel = text("Feedback", menu, 16, Theme.fonts.title)
	feedbackLabel.AnchorPoint = Vector2.new(0, 1)
	feedbackLabel.Position = UDim2.new(0, 16, 1, -8)
	feedbackLabel.Size = UDim2.new(1, -32, 0, 20)
	feedbackLabel.Visible = false

	UiKit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")
end

function UpgradeController:Init()
	buildGui()
	MenuStack.register(MENU_NAME, function(open: boolean)
		menu.Visible = open
		if open then
			refresh()
		end
	end)
end

function UpgradeController:Start()
	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if not gameProcessed and input.KeyCode == MENU_KEY then
			MenuStack.toggle(MENU_NAME)
		end
	end)

	Remotes.get("UpgradeFeedback").OnClientEvent:Connect(showFeedback)

	player:GetAttributeChangedSignal(PlayerAttr.Doubloons):Connect(refresh)
	player:GetAttributeChangedSignal(PlayerAttr.Pearls):Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(Attr.Phase):Connect(refresh)
	for _, id in Upgrades.order do
		player:GetAttributeChangedSignal(Upgrades.playerAttributePrefix .. id):Connect(refresh)
		ReplicatedStorage:GetAttributeChangedSignal(Upgrades.effectiveAttributePrefix .. id):Connect(refresh)
	end
	refresh()
end

return UpgradeController
