--!strict
-- The Robux shop on the island: the button "Winkel" (bottom-left, or key Shop.menuKey) and its menu with
-- everything from Config/Shop: the stall of Otis with six pages (Shop.pages): ShopPackPage, ShopStockPage,
-- ShopSkinPage, ShopPetPage, ShopBeamPage and ShopExtraPage. Only asks the server ("BuyShopItem"); what you have comes back in
-- attributes. Roblox itself shows the payment window.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Controls = require(ReplicatedStorage.Shared.Controls)
local ControlsConfig = require(ReplicatedStorage.Shared.Config.Controls)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local SceneKit = require(ReplicatedStorage.Shared.SceneKit)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local ShopUtil = require(ReplicatedStorage.Shared.ShopUtil)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiImages = require(ReplicatedStorage.Shared.Config.UiImages)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local ShopPrices = require(script.Parent.Common.ShopPrices)
local ShopBeamPage = require(script.Parent.ShopBeamPage)
local ShopExtraPage = require(script.Parent.ShopExtraPage)
local ShopPackPage = require(script.Parent.ShopPackPage)
local ShopParts = require(script.Parent.ShopParts)
local ShopPetPage = require(script.Parent.ShopPetPage)
local ShopSkinPage = require(script.Parent.ShopSkinPage)
local ShopStockPage = require(script.Parent.ShopStockPage)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.post.colors

local MENU_NAME = "Shop"
local TABS_TOP, TAB_HEIGHT, TAB_GAP = 604, 56, 10
local FOOT = 24 -- height of the line at the bottom
local MARGIN = 24
local OPEN_LEFT = 292 -- next to "Titels"

local player = Players.LocalPlayer

local ShopMenuController = {}

local gui: ScreenGui
local menu: Frame
local pages: { [string]: ShopParts.Page } = {}
local tabs: { [string]: TextButton } = {}
local showItem: { [string]: (itemId: string) -> () } = {} -- pages that can show one thing
local currentPage = Shop.pages[1].id

local function refresh()
	if not gui.Enabled then
		return
	end
	for id, page in pages do
		page.root.Visible = id == currentPage
		SceneKit.chooseTab(tabs[id], id == currentPage)
	end
	pages[currentPage].refresh()
end

-- Something from the shelves of the first page, on its own page.
local function goTo(item: Shop.Item)
	local pageId = if item.section == "Coins" or item.section == "Scrap" or item.section == "Potions" then "Stock"
		elseif pages[item.section] then item.section
		else "Extra"
	if showItem[pageId] then
		showItem[pageId](item.id)
	end
	currentPage = pageId
	refresh()
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "ShopMenu"
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Enabled = false
	local board = SceneKit.board(gui, UiImages.scenes.Stall)
	menu = board
	local middle = Theme.post.sceneSize.X / 2
	SceneKit.awning(board)
	SceneKit.sign(board, "Otis' winkel", middle, 16, 420)
	local width = (ShopParts.RIGHT - ShopParts.LEFT + TAB_GAP) / #Shop.pages
	for index, page in Shop.pages do
		local tab = SceneKit.tab(board, `Tab{page.id}`, page.displayName, page.picture, UDim2.fromOffset(ShopParts.LEFT + (index - 1) * width, TABS_TOP), UDim2.fromOffset(width - TAB_GAP, TAB_HEIGHT))
		tab.Activated:Connect(function()
			currentPage = page.id
			refresh()
		end)
		tabs[page.id] = tab
	end
	pages.Pack = ShopPackPage.new(board, goTo)
	pages.Stock = ShopStockPage.new(board)
	pages.Skins, showItem.Skins = ShopSkinPage.new(board)
	pages.Pets, showItem.Pets = ShopPetPage.new(board)
	pages.Beam = ShopBeamPage.new(board)
	pages.Extra, showItem.Extra = ShopExtraPage.new(board)
	local foot = PostKit.text(board, "Foot", "Robux kosten echt geld, vraag het eerst aan je ouders.", 16, colors.goldText)
	foot.TextXAlignment = Enum.TextXAlignment.Center
	foot.Position = UDim2.new(0, 0, 1, -FOOT - 11)
	foot.Size = UDim2.new(1, 0, 0, FOOT)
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
