--!strict
-- The Robux shop on the island: the button "Winkel" (bottom-left, or key Shop.menuKey) and its menu with
-- everything from Config/Shop, on six pages (Shop.pages): ShopPackPage, ShopStockPage, ShopSkinPage, ShopPetPage, ShopBeamPage and
-- here the list of the other things. Only asks the server ("BuyShopItem"); what you have comes back in
-- attributes. Roblox itself shows the payment window.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Controls = require(ReplicatedStorage.Shared.Controls)
local ControlsConfig = require(ReplicatedStorage.Shared.Config.Controls)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local ShopUtil = require(ReplicatedStorage.Shared.ShopUtil)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local ShopPrices = require(script.Parent.Common.ShopPrices)
local ShopBeamPage = require(script.Parent.ShopBeamPage)
local ShopPackPage = require(script.Parent.ShopPackPage)
local ShopParts = require(script.Parent.ShopParts)
local ShopPetPage = require(script.Parent.ShopPetPage)
local ShopSkinPage = require(script.Parent.ShopSkinPage)
local ShopStockPage = require(script.Parent.ShopStockPage)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.post.colors

local MENU_NAME = "Shop"
local EDGE = 24 -- pixels kept free on the paper
local PAGE_TOP = 116
local TAB = Vector2.new(148, 44)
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
local pages: { [string]: ShopParts.Page } = {}
local tabs: { [string]: TextButton } = {}
local currentPage = Shop.pages[1].id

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
	ShopParts.onBuy(buy, function()
		return item.id
	end)
	rows[item.id] = { card = card, status = status, buy = buy }
end

local function refreshExtra()
	for id, row in rows do
		local item = Shop.byId[id]
		local owned = if item.kind == "Pass" then ShopUtil.hasPass(player, item.id) else ShopUtil.ownsItem(item, ShopUtil.goods(player))
		local saved = ShopUtil.credits(player, item.id)
		row.status.Text = if saved > 0 then `Je hebt er nog {saved}` else ""
		ShopParts.setBuy(row.buy, item, owned)
		row.card.BackgroundColor3 = if owned then colors.note else colors.card
	end
end

local function refresh()
	if not gui.Enabled then
		return
	end
	for id, page in pages do
		page.root.Visible = id == currentPage
		tabs[id].BackgroundColor3 = if id == currentPage then colors.red else colors.enamel
	end
	pages[currentPage].refresh()
end

-- Passes and products for in a match, in a list.
local function buildExtra(paper: Frame): ShopParts.Page
	local root = ShopParts.page(paper, "ExtraPage", PAGE_TOP, EDGE)
	local list = PostKit.list(root, "List", UDim2.fromOffset(-4, 0), UDim2.new(1, 8, 1, 0))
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
	return { root = root, refresh = refreshExtra }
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
	for index, page in Shop.pages do
		local tab = PostKit.button(paper, `Tab{page.id}`, page.displayName, UDim2.fromOffset(EDGE + (index - 1) * (TAB.X + 8), 62), UDim2.fromOffset(TAB.X, TAB.Y))
		tab.TextSize = 19
		tab.Activated:Connect(function()
			currentPage = page.id
			refresh()
		end)
		tabs[page.id] = tab
	end
	pages.Pack = ShopPackPage.new(paper, PAGE_TOP, EDGE)
	pages.Stock = ShopStockPage.new(board, paper, PAGE_TOP, EDGE)
	pages.Skins = ShopSkinPage.new(paper, PAGE_TOP, EDGE)
	pages.Pets = ShopPetPage.new(paper, PAGE_TOP, EDGE)
	pages.Beam = ShopBeamPage.new(paper, PAGE_TOP, EDGE)
	pages.Extra = buildExtra(paper)
	local foot = PostKit.text(paper, "Foot", "Robux kosten echt geld, vraag het eerst aan je ouders. Coins, Schroot en dranken krijg je ook gewoon door te spelen.", 17, colors.ink)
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

-- Everything bought together, to hear when something came in.
local function boughtCount(): number
	local count = 0
	for _, item in Shop.list do
		count += ShopUtil.credits(player, item.id)
		if ShopUtil.hasPass(player, item.id) or ShopUtil.goods(player).owned[item.id] then
			count += 1
		end
	end
	return count
end

-- Not on top of another menu.
local function toggle()
	if MenuStack.isOpen(MENU_NAME) or not MenuStack.isAnyOpen() then
		MenuStack.toggle(MENU_NAME)
	end
end

-- From the shop boat (ShopBoatController).
function ShopMenuController.open()
	if not MenuStack.isAnyOpen() then
		MenuStack.toggle(MENU_NAME)
	end
end

function ShopMenuController:Start()
	build()
	local buttonGui = Instance.new("ScreenGui")
	buttonGui.Name = "ShopButton"
	buttonGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	buttonGui.ResetOnSpawn = false
	local button = PostKit.button(buttonGui, "Open", "", UDim2.new(0, OPEN_LEFT, 1, -MARGIN), UDim2.fromOffset(128, 42), colors.green)
	button.AnchorPoint = Vector2.new(0, 1)
	button.TextSize = 18
	Controls.caption(button, "Winkel", "shop", Shop.menuKey)
	Controls.follow(function()
		local touch = Controls.isTouch()
		button.AnchorPoint = Vector2.new(0, if touch then 0 else 1)
		button.Size = if touch then ControlsConfig.touch.lobbyButton else UDim2.fromOffset(128, 42)
		button.Position = if touch then UDim2.fromOffset(ControlsConfig.touch.lobbyLeft + ControlsConfig.touch.lobbyStep * 2, ControlsConfig.touch.lobbyTop) else UDim2.new(0, OPEN_LEFT, 1, -MARGIN)
	end)
	button.Activated:Connect(toggle)
	UiKit.scaleHud(buttonGui)
	buttonGui.Parent = player:WaitForChild("PlayerGui")

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		-- The controller moves through an open menu with the same buttons, so there it only opens.
		if not gameProcessed and Controls.is(input, "shop", Shop.menuKey) and (input.KeyCode == Shop.menuKey or not MenuStack.isAnyOpen()) then
			toggle()
		end
	end)
	local bought = boughtCount()
	for _, attribute in { PlayerAttr.Passes, PlayerAttr.ShopCredits, PlayerAttr.ShopGoods, PlayerAttr.AttachmentData, PlayerAttr.UpgradesBought, PlayerAttr.PaidChance, PlayerAttr.Potion, PlayerAttr.DefenseLevels } do
		player:GetAttributeChangedSignal(attribute):Connect(function()
			local now = boughtCount()
			if gui.Enabled and now > bought then
				SoundPlayer.play("WheelPrize")
			end
			bought = now
			refresh()
		end)
	end
	ShopPrices.Changed.Event:Connect(refresh)
end

return ShopMenuController
