--!strict
-- The upgrade menu of the ghost fisherman by the lighthouse (GhostFisherController opens it).
-- All 14 upgrades in order: restored ones ticked off, the next one with its price and a button
-- "Herstellen", the rest locked. Only asks the server ("BuyUpgrade"); the result comes back in the
-- UpgradesBought and Coins attributes. Walking away from the fisherman closes it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.colors

local MENU_NAME = "Upgrades"
local PADDING = 20
local HEADER_HEIGHT = 92
local ROW_HEIGHT = 66
local BUTTON_SIZE = Vector2.new(150, 40)

local player = Players.LocalPlayer

type Row = { frame: Frame, badge: TextLabel, title: TextLabel, info: TextLabel, price: TextLabel, button: TextButton }

local UpgradeMenuController = {}

local gui: ScreenGui
local menu: Frame
local list: ScrollingFrame
local coinsLabel: TextLabel
local rows: { Row } = {}
local shownBought: number? = nil

local function newLabel(parent: Instance, text: string, font: Font, size: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.FontFace = font
	label.TextSize = size
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Text = text
	label.Parent = parent
	return label
end

local function bought(): number
	local value = player:GetAttribute(PlayerAttr.UpgradesBought)
	return if typeof(value) == "number" then value else 0
end

local function coins(): number
	local value = player:GetAttribute(PlayerAttr.Coins)
	return if typeof(value) == "number" then value else 0
end

local function buildRow(index: number, upgrade: Upgrades.UpgradeConfig): Row
	local frame = Instance.new("Frame")
	frame.Name = upgrade.id
	frame.LayoutOrder = index
	frame.Size = UDim2.new(1, 0, 0, ROW_HEIGHT)
	frame.BackgroundColor3 = colors.row
	frame.Parent = list

	local badge = newLabel(frame, tostring(index), Theme.fonts.title, 26, colors.gold)
	badge.TextXAlignment = Enum.TextXAlignment.Center
	badge.Position = UDim2.fromOffset(6, 0)
	badge.Size = UDim2.new(0, 44, 1, 0)

	local title = newLabel(frame, upgrade.displayName, Theme.fonts.title, 22, colors.text)
	title.Position = UDim2.fromOffset(58, 6)
	title.Size = UDim2.new(1, -(58 + BUTTON_SIZE.X + 120), 0, 26)
	local info = newLabel(frame, `{upgrade.change} · {upgrade.effect}`, Theme.fonts.body, 16, colors.textMuted)
	info.Position = UDim2.fromOffset(58, 34)
	info.Size = UDim2.new(1, -(58 + BUTTON_SIZE.X + 30), 0, 22)

	local price = newLabel(frame, `{UiKit.formatNumber(upgrade.price)} coins`, Theme.fonts.title, 20, colors.coin)
	price.TextXAlignment = Enum.TextXAlignment.Right
	price.AnchorPoint = Vector2.new(1, 0)
	price.Position = UDim2.new(1, -(BUTTON_SIZE.X + 20), 0, 6)
	price.Size = UDim2.fromOffset(140, 26)

	local button = Instance.new("TextButton")
	button.Name = "Restore"
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.new(1, -10, 0.5, 0)
	button.Size = UDim2.fromOffset(BUTTON_SIZE.X, BUTTON_SIZE.Y)
	button.BackgroundColor3 = colors.button
	button.FontFace = Theme.fonts.title
	button.TextSize = 20
	button.TextColor3 = colors.buttonText
	button.Text = "Herstellen"
	button.Parent = frame
	button.Activated:Connect(function()
		if index == bought() + 1 and coins() >= upgrade.price then
			Remotes.get("BuyUpgrade"):FireServer(index)
		end
	end)

	return { frame = frame, badge = badge, title = title, info = info, price = price, button = button }
end

local wantScroll = false -- scroll to the next upgrade as soon as the list knows its height

local function applyScroll()
	local row = rows[math.min(bought() + 1, #rows)]
	if not wantScroll or not row or list.CanvasSize.Y.Offset <= 0 then
		return
	end
	wantScroll = false
	list.CanvasPosition = Vector2.new(0, math.max(0, (row.frame.LayoutOrder - 3) * (ROW_HEIGHT + 6))) -- Roblox keeps it inside the canvas
end

-- Scrolls so the next upgrade is in view.
local function scrollToNext()
	wantScroll = true
	applyScroll()
end

function UpgradeMenuController.refresh()
	if not gui then
		return
	end
	local done = bought()
	local money = coins()
	coinsLabel.Text = `Je hebt {UiKit.formatNumber(money)} coins`
	for index, row in rows do
		local upgrade = Upgrades.list[index]
		local isDone = index <= done
		local isNext = index == done + 1
		row.badge.Text = if isDone then "✓" else tostring(index)
		row.badge.TextColor3 = if isDone then colors.good elseif isNext then colors.gold else colors.textMuted
		row.title.TextColor3 = if isDone or isNext then colors.text else colors.textMuted
		row.price.Visible = not isDone
		row.button.Visible = isNext
		if isNext then
			local affordable = money >= upgrade.price
			row.button.Text = if affordable then "Herstellen" else "Te weinig coins"
			row.button.BackgroundColor3 = if affordable then colors.button else colors.buttonDisabled
			row.button.AutoButtonColor = affordable
			row.price.TextColor3 = if affordable then colors.coin else colors.dangerText
		else
			row.price.TextColor3 = colors.textMuted
		end
		row.info.Text = if isDone then upgrade.effect else `{upgrade.change} · {upgrade.effect}`
	end
	-- A new upgrade bought while the menu is open: flash its row and show the next one.
	if shownBought and done > shownBought and rows[done] then
		UiKit.flash(rows[done].frame, colors.good)
		scrollToNext()
	end
	shownBought = done
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "UpgradeMenu"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Enabled = false

	menu = UiKit.menuBoard(gui, Lobby.upgradeMenuSize)
	local title = newLabel(menu, "Het eiland herstellen", Theme.fonts.title, 40, colors.gold)
	title.Position = UDim2.fromOffset(PADDING, 8)
	title.Size = UDim2.new(1, -2 * PADDING - 40, 0, 46)
	local hint = newLabel(menu, "De visser vertelt wat er nog moet gebeuren. Herstel alles op volgorde.", Theme.fonts.body, 18, colors.text)
	hint.Position = UDim2.fromOffset(PADDING, 54)
	hint.Size = UDim2.new(0.62, -PADDING, 0, 26)
	coinsLabel = newLabel(menu, "", Theme.fonts.title, 22, colors.coin)
	coinsLabel.TextXAlignment = Enum.TextXAlignment.Right
	coinsLabel.AnchorPoint = Vector2.new(1, 0)
	coinsLabel.Position = UDim2.new(1, -PADDING, 0, 54)
	coinsLabel.Size = UDim2.new(0.38, -PADDING, 0, 26)

	UiKit.closeButton(menu, function()
		MenuStack.close(MENU_NAME)
	end)

	list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(PADDING, HEADER_HEIGHT)
	list.Size = UDim2.new(1, -2 * PADDING, 1, -(HEADER_HEIGHT + PADDING))
	list.ScrollBarThickness = 6
	list.ScrollBarImageColor3 = colors.gold
	list.CanvasSize = UDim2.new()
	list.Parent = menu
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 2)
	pad.PaddingLeft = UDim.new(0, 2)
	pad.PaddingRight = UDim.new(0, 12)
	pad.PaddingBottom = UDim.new(0, 4)
	pad.Parent = list
	-- The canvas is as high as the rows (AutomaticCanvasSize cut off the last one).
	local function fitCanvas()
		local fit = menu:FindFirstChildOfClass("UIScale") -- the menu shrinks on small screens
		local scale = if fit and fit.Scale > 0 then fit.Scale else 1
		list.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y / scale + 6)
		applyScroll()
	end
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fitCanvas)
	fitCanvas()

	for index, upgrade in Upgrades.list do
		table.insert(rows, buildRow(index, upgrade))
	end

	UiKit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")

	MenuStack.register(MENU_NAME, function(visible: boolean)
		gui.Enabled = visible
		if visible then
			UpgradeMenuController.refresh()
			UiKit.popIn(menu)
			task.delay(Theme.openTime + 0.05, scrollToNext) -- after it has popped open (earlier it stays on top)
		end
	end)
end

function UpgradeMenuController.open()
	if player:GetAttribute(PlayerAttr.DataLoaded) ~= true then
		return
	end
	MenuStack.open(MENU_NAME)
end

function UpgradeMenuController.isOpen(): boolean
	return MenuStack.isOpen(MENU_NAME)
end

function UpgradeMenuController.close()
	MenuStack.close(MENU_NAME)
end

function UpgradeMenuController:Start()
	build()
	player:GetAttributeChangedSignal(PlayerAttr.UpgradesBought):Connect(UpgradeMenuController.refresh)
	player:GetAttributeChangedSignal(PlayerAttr.Coins):Connect(UpgradeMenuController.refresh)
	-- Walking away from the fisherman closes the menu.
	RunService.Heartbeat:Connect(function()
		if not MenuStack.isOpen(MENU_NAME) then
			return
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local offset = root.Position - LobbyModels.fisher.position
			if Vector3.new(offset.X, 0, offset.Z).Magnitude > LobbyModels.fisher.menuDistance then
				MenuStack.close(MENU_NAME)
			end
		end
	end)
end

return UpgradeMenuController
