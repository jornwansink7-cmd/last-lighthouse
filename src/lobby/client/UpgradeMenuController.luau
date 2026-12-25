--!strict
-- The upgrade menu of the ghost fisherman by the lighthouse (GhostFisherController opens it).
-- A work list with all 14 upgrades in order: restored ones have a stamp KLAAR, the next one its
-- price and a button "Herstellen", the rest is locked. Only asks the server ("BuyUpgrade"); the result comes back in the
-- UpgradesBought and Coins attributes. Walking away from the fisherman closes it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Relief = require(ReplicatedStorage.Shared.Relief)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiImages = require(ReplicatedStorage.Shared.Config.UiImages)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.post.colors

local MENU_NAME = "Upgrades"
local EDGE = 24 -- pixels kept free on the paper
local HEADER_HEIGHT = 90
local ROW_HEIGHT, ROW_GAP = 78, Theme.post.listGap
local BUTTON_SIZE = Vector2.new(170, 40)

local player = Players.LocalPlayer

type Row = { frame: Frame, border: UIStroke, stone: Frame, lock: ImageLabel, title: TextLabel, info: TextLabel, price: TextLabel, coin: ImageLabel, button: TextButton, stamp: TextLabel? }

local UpgradeMenuController = {}

local gui: ScreenGui
local menu: Frame
local list: ScrollingFrame
local coinsLabel: TextLabel
local rows: { Row } = {}
local shownBought: number? = nil

local function bought(): number
	local value = player:GetAttribute(PlayerAttr.UpgradesBought)
	return if typeof(value) == "number" then value else 0
end

local function coins(): number
	local value = player:GetAttribute(PlayerAttr.Coins)
	return if typeof(value) == "number" then value else 0
end

local function buildRow(index: number, upgrade: Upgrades.UpgradeConfig): Row
	local frame = PostKit.tile(list, upgrade.id, UDim2.new(), UDim2.new(1, 0, 0, ROW_HEIGHT))
	frame.LayoutOrder = index
	local border = UiKit.border(frame, colors.red, 3) -- only around the next one

	local stone = PostKit.stone(frame, UDim2.new(0, 36, 0.5, -1), 44, tostring(index))
	local lock = Relief.icon(frame, "Lock", UiImages.sprites.lock, UDim2.new(0, 54, 0.5, 14), UDim2.fromOffset(23, 26))
	lock.AnchorPoint = Vector2.new(0.5, 0.5)
	lock.ZIndex = 3

	local textWidth = -(74 + BUTTON_SIZE.X + 26)
	local title = PostKit.text(frame, "Title", upgrade.displayName, 21, colors.ink)
	title.Position = UDim2.fromOffset(74, 8)
	title.Size = UDim2.new(1, textWidth, 0, 24)
	local info = PostKit.paragraph(frame, "Info", 15, colors.inkMuted, UDim2.fromOffset(74, 35), UDim2.new(1, textWidth, 0, 38))

	local right = UDim2.new(1, -(BUTTON_SIZE.X + 12), 0, 6)
	local price = PostKit.text(frame, "Price", UiKit.formatNumber(upgrade.price), 20, colors.ink, true)
	price.TextXAlignment = Enum.TextXAlignment.Center
	price.Position = right
	price.Size = UDim2.fromOffset(BUTTON_SIZE.X, 24)
	local coin = Relief.icon(price, "Coin", UiImages.sprites.coin, UDim2.new(0, 34, 0.5, 0), UDim2.fromOffset(25, 26))
	coin.AnchorPoint = Vector2.new(0.5, 0.5)

	local button = PostKit.button(frame, "Restore", "Herstellen", right + UDim2.fromOffset(0, 27), UDim2.fromOffset(BUTTON_SIZE.X, BUTTON_SIZE.Y), colors.red)
	button.TextSize = 18
	button.Activated:Connect(function()
		if index == bought() + 1 and coins() >= upgrade.price then
			Remotes.get("BuyUpgrade"):FireServer(index)
		end
	end)

	return { frame = frame, border = border, stone = stone, lock = lock, title = title, info = info, price = price, coin = coin, button = button, stamp = nil }
end

local stampedUpTo: number? = nil -- upgrades with a stamp when the menu was last open
local wantScroll = false -- scroll to the next upgrade as soon as the list knows its height

local function applyScroll()
	local row = rows[math.min(bought() + 1, #rows)]
	if not wantScroll or not row or list.CanvasSize.Y.Offset <= 0 then
		return
	end
	wantScroll = false
	list.CanvasPosition = Vector2.new(0, math.max(0, (row.frame.LayoutOrder - 3) * (ROW_HEIGHT + ROW_GAP))) -- Roblox keeps it inside the canvas
end

-- Scrolls so the next upgrade is in view.
local function scrollToNext()
	wantScroll = true
	applyScroll()
end

local function addStamp(row: Row, animate: boolean)
	row.stamp = PostKit.stamp(row.frame, "KLAAR", UDim2.new(1, -(BUTTON_SIZE.X / 2 + 12), 0.5, 0), UDim2.fromOffset(112, 38), animate)
end

-- The upgrade you just bought gets its stamp when the menu is back and stands still.
local function stampNewest()
	local done = bought()
	local row = rows[done]
	if row and not row.stamp then
		addStamp(row, true)
		UiKit.flash(row.frame, colors.green)
	end
	stampedUpTo = done
end

function UpgradeMenuController.refresh()
	if not gui then
		return
	end
	local done = bought()
	local money = coins()
	coinsLabel.Text = UiKit.formatNumber(money)
	for index, row in rows do
		local upgrade = Upgrades.list[index]
		local isDone = index <= done
		local isNext = index == done + 1
		local color = if isDone or isNext then colors.ink else colors.inkMuted
		row.frame.BackgroundColor3 = if isNext then colors.note elseif isDone then colors.card else colors.paper
		row.border.Enabled = isNext
		row.stone.BackgroundColor3 = if isDone then colors.green elseif isNext then colors.red else colors.inkMuted
		row.lock.Visible = not isDone and not isNext
		row.coin.ImageTransparency = if isNext then 0 else 0.4
		row.title.TextColor3 = color
		row.price.Visible = not isDone
		-- Without a button the price stands in the middle of the row.
		row.price.Position = UDim2.new(1, -(BUTTON_SIZE.X + 12), 0, if isNext then 6 else (ROW_HEIGHT - 24) / 2)
		row.price.TextColor3 = color
		row.button.Visible = isNext
		if isNext then
			local affordable = money >= upgrade.price
			row.button.Text = if affordable then "Herstellen" else "Te weinig coins"
			PostKit.setEnabled(row.button, affordable, colors.red)
		end
		if isDone and not row.stamp and (index < done or not stampedUpTo or stampedUpTo >= done) then
			addStamp(row, false)
		elseif not isDone and row.stamp then
			row.stamp:Destroy()
			row.stamp = nil
		end
		row.info.Text = if isDone then upgrade.effect else `{upgrade.change} · {upgrade.effect}`
	end
	-- A new upgrade bought while the menu is open: flash its row and show the next one.
	if shownBought and done > shownBought and rows[done] then
		UiKit.flash(rows[done].frame, colors.green)
		scrollToNext()
	end
	shownBought = done
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "UpgradeMenu"
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Enabled = false

	local board, paper = PostKit.clipboard(gui, Lobby.upgradeMenuSize, "Het eiland herstellen")
	menu = board
	local hint = PostKit.text(paper, "Hint", "Werklijst van de visser. Herstel alles op volgorde.", 17, colors.inkMuted)
	hint.Position = UDim2.fromOffset(EDGE, 56)
	hint.Size = UDim2.new(1, -EDGE * 2, 0, 24)
	coinsLabel = PostKit.purse(board, "Coins")
	PostKit.closeButton(board, function()
		MenuStack.close(MENU_NAME)
	end)

	list = PostKit.list(paper, "List", UDim2.fromOffset(EDGE - 4, HEADER_HEIGHT), UDim2.new(1, -EDGE * 2 + 14, 1, -(HEADER_HEIGHT + 18)))
	list:GetPropertyChangedSignal("CanvasSize"):Connect(applyScroll)

	for index, upgrade in Upgrades.list do
		table.insert(rows, buildRow(index, upgrade))
	end

	gui.Parent = player:WaitForChild("PlayerGui")

	MenuStack.register(MENU_NAME, function(visible: boolean)
		gui.Enabled = visible
		if visible then
			UpgradeMenuController.refresh()
			UiKit.popIn(menu)
			task.delay(Theme.openTime + 0.05, function()
				if gui.Enabled then
					scrollToNext() -- after it has popped open (earlier it stays on top)
					stampNewest()
				end
			end)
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
