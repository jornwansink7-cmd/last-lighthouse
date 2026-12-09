--!strict
-- Difficulty menu (opened at the board next to the lighthouse) and the relic list (top left).
-- Choosing only sends a request; the server checks that it is still day 1.

local ProximityPromptService = game:GetService("ProximityPromptService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local Relics = require(ReplicatedStorage.Shared.Config.Relics)
local Theme = require(ReplicatedStorage.Shared.Config.Theme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local MenuStack = require(script.Parent.MenuStack)

local Attr = GameState.Attributes
local Phases = GameState.Phases

local MENU_NAME = "Difficulty"
local PROMPT_NAME = "DifficultyPrompt"
local ROW_HEIGHT = 70

local DifficultyController = {}

local buttons: { [string]: TextButton } = {}
local notice: TextLabel
local relicLabel: TextLabel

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

local function canChange(): boolean
	return ReplicatedStorage:GetAttribute(Attr.Phase) == Phases.Day and ReplicatedStorage:GetAttribute(Attr.Night) == 1
end

local function refreshMenu()
	local current = ReplicatedStorage:GetAttribute(Attr.Difficulty)
	local open = canChange()
	for id, button in buttons do
		if id == current then
			button.Text = "Gekozen"
			button.BackgroundColor3 = Theme.colors.info
		else
			button.Text = "Kies"
			button.BackgroundColor3 = if open then Theme.colors.button else Theme.colors.buttonDisabled
		end
	end
	notice.Text = if open then "Kan alleen op dag 1 worden gekozen" else "Stand ligt vast tot de kust opnieuw begint"
	notice.TextColor3 = if open then Theme.colors.textMuted else Theme.colors.danger
end

local function refreshRelics()
	local value = ReplicatedStorage:GetAttribute(Attr.Relics)
	local lines = {}
	if typeof(value) == "string" then
		for _, id in string.split(value, ",") do
			local relic = Relics.list[id]
			if relic then
				table.insert(lines, `◆ {relic.displayName} – {relic.description}`)
			end
		end
	end
	relicLabel.Visible = #lines > 0
	relicLabel.Text = if #lines > 0 then "Relikwieën\n" .. table.concat(lines, "\n") else ""
end

local function buildGui()
	local gui = Instance.new("ScreenGui")
	gui.Name = "DifficultyHud"
	gui.ResetOnSpawn = false

	relicLabel = text("Relics", gui, 15)
	relicLabel.Position = UDim2.fromOffset(16, 120)
	relicLabel.Size = UDim2.fromOffset(380, 120)
	relicLabel.TextYAlignment = Enum.TextYAlignment.Top
	relicLabel.TextColor3 = Theme.colors.relic
	relicLabel.TextStrokeTransparency = 0.4
	relicLabel.Visible = false

	local count = #Difficulty.order
	local menu = Instance.new("Frame")
	menu.Name = "DifficultyMenu"
	menu.AnchorPoint = Vector2.new(0.5, 0.5)
	menu.Position = UDim2.fromScale(0.5, 0.5)
	menu.Size = UDim2.fromOffset(480, 60 + count * (ROW_HEIGHT + 8) + 56)
	menu.BackgroundColor3 = Theme.colors.panel
	menu.Active = true
	menu.Parent = gui
	UiKit.fitToScreen(menu)
	corner(menu, 12)

	local title = text("Title", menu, 26, Theme.fonts.title)
	title.Position = UDim2.fromOffset(16, 12)
	title.Size = UDim2.new(1, -80, 0, 32)
	title.Text = "Weerbord – kies de stand"

	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.Modal = true -- frees the mouse in first person while the menu is open
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -12, 0, 12)
	close.Size = UDim2.fromOffset(36, 32)
	close.FontFace = Theme.fonts.title
	close.TextSize = 18
	close.Text = "X"
	close.TextColor3 = Theme.colors.text
	close.BackgroundColor3 = Theme.colors.danger
	close.Parent = menu
	corner(close, 6)
	close.Activated:Connect(function()
		MenuStack.close(MENU_NAME)
	end)

	for index, id in Difficulty.order do
		local mode = Difficulty.list[id]
		local row = Instance.new("Frame")
		row.Name = id
		row.Position = UDim2.new(0, 16, 0, 60 + (index - 1) * (ROW_HEIGHT + 8))
		row.Size = UDim2.new(1, -32, 0, ROW_HEIGHT)
		row.BackgroundColor3 = Theme.colors.row
		row.Parent = menu
		corner(row)

		local name = text("Name", row, 20, Theme.fonts.title)
		name.Position = UDim2.fromOffset(14, 10)
		name.Size = UDim2.new(1, -150, 0, 24)
		name.Text = mode.displayName

		local description = text("Description", row, 14)
		description.Position = UDim2.fromOffset(14, 36)
		description.Size = UDim2.new(1, -150, 0, 22)
		description.TextColor3 = Theme.colors.textMuted
		description.TextWrapped = true
		description.Text = mode.description

		local button = Instance.new("TextButton")
		button.Name = "Choose"
		button.AnchorPoint = Vector2.new(1, 0.5)
		button.Position = UDim2.new(1, -14, 0.5, 0)
		button.Size = UDim2.fromOffset(110, 34)
		button.FontFace = Theme.fonts.title
		button.TextSize = 16
		button.TextColor3 = Theme.colors.text
		button.Parent = row
		corner(button, 6)
		button.Activated:Connect(function()
			Remotes.get("SetDifficulty"):FireServer(id)
		end)
		buttons[id] = button
	end

	notice = text("Notice", menu, 14)
	notice.Position = UDim2.new(0, 16, 1, -40)
	notice.Size = UDim2.new(1, -32, 0, 24)

	UiKit.skin(gui)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	MenuStack.register(MENU_NAME, function(visible: boolean)
		menu.Visible = visible
		if visible then
			refreshMenu()
		end
	end)
end

function DifficultyController:Init()
	buildGui()
end

function DifficultyController:Start()
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		if prompt.Name == PROMPT_NAME then
			MenuStack.toggle(MENU_NAME)
		end
	end)
	for _, name in { Attr.Difficulty, Attr.Phase, Attr.Night } do
		ReplicatedStorage:GetAttributeChangedSignal(name):Connect(function()
			if MenuStack.isOpen(MENU_NAME) then
				refreshMenu()
			end
		end)
	end
	ReplicatedStorage:GetAttributeChangedSignal(Attr.Relics):Connect(refreshRelics)
	refreshRelics()
end

return DifficultyController
