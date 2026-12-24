--!strict
-- Studio only: a small panel to spawn test enemies (Config/Studio.enemyTestPanel).
-- Press the panel key (P) to open it; the mouse is free while it is open. The server checks
-- again that it runs in Studio before it spawns anything.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)
local Studio = require(ReplicatedStorage.Shared.Config.Studio)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local GameState = require(ReplicatedStorage.Shared.GameState)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PostKit = require(ReplicatedStorage.Shared.PostKit)

local MENU_NAME = "EnemyTestPanel"
local BUTTON_HEIGHT = 30
local PANEL_WIDTH = 240
local PADDING = 12

local colors = Theme.post.colors

local EnemyTestPanelController = {}

local function newButton(parent: Instance, name: string, text: string, order: number): TextButton
	local button = PostKit.button(parent, name, text, UDim2.new(), UDim2.new(1, 0, 0, BUTTON_HEIGHT))
	button.LayoutOrder = order
	button.TextSize = 16
	return button
end

local function newLabel(parent: Instance, text: string, size: number, color: Color3, typed: boolean?): TextLabel
	return PostKit.text(parent, "Label", text, size, color, typed)
end

function EnemyTestPanelController:Start()
	if not RunService:IsStudio() or not Studio.enemyTestPanel then
		return
	end
	local keyName = Studio.enemyTestPanelKey.Name
	local spawnRemote = Remotes.get("DevSpawnEnemy")

	local gui = Instance.new("ScreenGui")
	gui.Name = "EnemyTestPanel"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 5

	local hint = newLabel(gui, `[{keyName}] Testvijanden`, 16, colors.cream)
	PostKit.outline(hint)
	hint.Name = "Hint"
	hint.Position = UDim2.fromOffset(28, 110) -- under the location name
	hint.Size = UDim2.fromOffset(200, 22)

	local menu = PostKit.paper(gui, "Menu", UDim2.fromOffset(28, 138), UDim2.fromOffset(PANEL_WIDTH, 0))
	menu.AutomaticSize = Enum.AutomaticSize.Y

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, PADDING)
	padding.PaddingBottom = UDim.new(0, PADDING)
	padding.PaddingLeft = UDim.new(0, PADDING)
	padding.PaddingRight = UDim.new(0, PADDING)
	padding.Parent = menu

	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.Parent = menu

	local title = newLabel(menu, "Testvijanden", 24, colors.ink, true)
	title.LayoutOrder = 0
	title.Size = UDim2.new(1, 0, 0, 30)

	local countLabel = newLabel(menu, "", 16, colors.ink)
	countLabel.Name = "Count"
	countLabel.LayoutOrder = 1
	countLabel.Size = UDim2.new(1, 0, 0, 20)

	for index, roleId in Studio.enemyTestRoles do
		local role = Enemies.roles[roleId]
		local button = newButton(menu, roleId, if role then role.displayName else roleId, 1 + index)
		button.Activated:Connect(function()
			spawnRemote:FireServer(roleId)
		end)
	end
	local mix = newButton(menu, "Mix", `Mix ({Studio.enemyTestMixCount})`, 100)
	mix.Activated:Connect(function()
		spawnRemote:FireServer("Mix")
	end)
	if ReplicatedStorage:GetAttribute(GameState.Attributes.PlaceKind) == GameState.PlaceKinds.Defense then
		-- WaveService: defeats the running waves at once.
		local finish = newButton(menu, "FinishWaves", "Wave klaar", 101)
		finish.Activated:Connect(function()
			spawnRemote:FireServer("FinishWaves")
		end)
	end
	local clear = newButton(menu, "Clear", "Alles weg", 102)
	clear.BackgroundColor3 = colors.red
	clear.Activated:Connect(function()
		spawnRemote:FireServer("Clear")
	end)
	-- Modal frees the mouse in first person while the panel is open.
	local close = newButton(menu, "Close", "Sluiten", 103)
	close.Modal = true
	close.Activated:Connect(function()
		MenuStack.close(MENU_NAME)
	end)

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	MenuStack.register(MENU_NAME, function(visible: boolean)
		menu.Visible = visible
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if not gameProcessed and input.KeyCode == Studio.enemyTestPanelKey then
			MenuStack.toggle(MENU_NAME)
		end
	end)

	RunService.Heartbeat:Connect(function()
		if menu.Visible then
			local folder = workspace:FindFirstChild("Enemies")
			countLabel.Text = `Vijanden: {if folder then #folder:GetChildren() else 0} / {Enemies.maxAlive}`
		end
	end)
end

return EnemyTestPanelController
