--!strict
-- The Robux shop on the island: the button "Winkel" (bottom-left, or key Shop.menuKey) and its menu with
-- everything from Config/Shop. Only asks the server ("BuyShopItem"); what you have comes back in
-- attributes. Roblox itself shows the payment window.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local GameState = require(ReplicatedStorage.Shared.GameState)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local ShopUtil = require(ReplicatedStorage.Shared.ShopUtil)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local ShopPrices = require(script.Parent.Common.ShopPrices)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.post.colors

local MENU_NAME = "Shop"
local EDGE = 24 -- pixels kept free on the paper
local LIST_TOP = 92
local FOOT = 44 -- height of the line at the bottom
local ROW_HEIGHT = 84
local CAPTION_HEIGHT = 30
local BUTTON_SIZE = Vector2.new(160, 48)
local MARGIN = 24
local OPEN_LEFT = 292 -- next to "Titels"

local player = Players.LocalPlayer

type Row = { card: Frame, status: TextLabel, buy: TextButton }

local ShopMenuController = {}

local gui: ScreenGui
local menu: Frame
local rows: { [string]: Row } = {}

local function buildRow(list: ScrollingFrame, order: number, item: Shop.Item)
	local card = PostKit.tile(list, item.id, UDim2.new(), UDim2.new(1, 0, 0, ROW_HEIGHT))
	card.LayoutOrder = order
	local textWidth = UDim2.new(1, -(BUTTON_SIZE.X + 56), 0, 28)
	local name = PostKit.text(card, "Name", item.displayName, 23, colors.ink, true)
	name.Position = UDim2.fromOffset(18, 8)
	name.Size = textWidth
	local status = PostKit.text(card, "Status", "", 16, colors.green)
	status.TextXAlignment = Enum.TextXAlignment.Right
	status.Position = name.Position
	status.Size = textWidth
	local text = PostKit.paragraph(card, "Info", 17, colors.inkMuted, UDim2.fromOffset(18, 38), UDim2.new(1, -(BUTTON_SIZE.X + 56), 0, 42))
	text.Text = item.text
	local buy = PostKit.button(card, "Buy", "", UDim2.new(1, -16, 0.5, 0), UDim2.fromOffset(BUTTON_SIZE.X, BUTTON_SIZE.Y), colors.green)
	buy.AnchorPoint = Vector2.new(1, 0.5)
	buy.Activated:Connect(function()
		if buy.Active then
			Remotes.get("BuyShopItem"):FireServer(item.id)
		end
	end)
	rows[item.id] = { card = card, status = status, buy = buy }
end

local function refresh()
	if not gui.Enabled then
		return
	end
	for _, item in Shop.list do
		local row = rows[item.id]
		local owned = item.kind == "Pass" and ShopUtil.hasPass(player, item.id)
		local saved = ShopUtil.credits(player, item.id)
		row.status.Text = if saved > 0 then `Je hebt er nog {saved}` else ""
		row.buy.Text = if owned then "Van jou" elseif ShopUtil.isForSale(item) then ShopPrices.text(item) else "Binnenkort"
		PostKit.setEnabled(row.buy, not owned and ShopUtil.isForSale(item), colors.green)
		row.card.BackgroundColor3 = if owned then colors.note else colors.card
	end
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "ShopMenu"
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Enabled = false
	local board, paper = PostKit.clipboard(gui, Shop.menuSize, "Winkel")
	menu = board
	local intro = PostKit.text(paper, "Intro", "Je ziet altijd precies wat je krijgt. Coins en Schroot zijn niet te koop: die verdien je.", 17, colors.inkMuted)
	intro.Position = UDim2.fromOffset(EDGE, 58)
	intro.Size = UDim2.new(1, -EDGE * 2, 0, 24)
	local list = PostKit.list(paper, "List", UDim2.fromOffset(EDGE - 4, LIST_TOP), UDim2.new(1, -EDGE * 2 + 8, 1, -LIST_TOP - FOOT))
	local order = 0
	for _, section in Shop.sections do
		order += 1
		local caption = PostKit.text(list, `Section{section.id}`, section.displayName, 20, colors.red, true)
		caption.LayoutOrder = order
		caption.Size = UDim2.new(1, 0, 0, CAPTION_HEIGHT)
		for _, item in Shop.list do
			if item.section == section.id then
				order += 1
				buildRow(list, order, item)
			end
		end
	end
	local foot = PostKit.text(paper, "Foot", "Robux kosten echt geld. Vraag het eerst aan je ouders.", 17, colors.ink)
	foot.Position = UDim2.new(0, EDGE, 1, -FOOT + 6)
	foot.Size = UDim2.new(1, -EDGE * 2, 0, 24)
	PostKit.closeButton(board, function()
		MenuStack.close(MENU_NAME)
	end)
	gui.Parent = player:WaitForChild("PlayerGui")
	MenuStack.register(MENU_NAME, function(visible: boolean)
		gui.Enabled = visible
		if visible then
			refresh()
			UiKit.popIn(menu)
		end
	end)
end

-- Not on top of another menu.
local function toggle()
	if MenuStack.isOpen(MENU_NAME) or not MenuStack.isAnyOpen() then
		MenuStack.toggle(MENU_NAME)
	end
end

function ShopMenuController:Start()
	build()
	local buttonGui = Instance.new("ScreenGui")
	buttonGui.Name = "ShopButton"
	buttonGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	buttonGui.ResetOnSpawn = false
	local button = PostKit.button(buttonGui, "Open", `Winkel [{Shop.menuKey.Name}]`, UDim2.new(0, OPEN_LEFT, 1, -MARGIN), UDim2.fromOffset(128, 42), colors.green)
	button.AnchorPoint = Vector2.new(0, 1)
	button.TextSize = 18
	button.Activated:Connect(toggle)
	UiKit.scaleHud(buttonGui)
	buttonGui.Parent = player:WaitForChild("PlayerGui")

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if not gameProcessed and input.KeyCode == Shop.menuKey then
			toggle()
		end
	end)
	for _, attribute in { PlayerAttr.Passes, PlayerAttr.ShopCredits } do
		player:GetAttributeChangedSignal(attribute):Connect(function()
			if gui.Enabled then -- something was bought here
				SoundPlayer.play("WheelPrize")
			end
			refresh()
		end)
	end
	ShopPrices.Changed.Event:Connect(refresh)
end

return ShopMenuController
