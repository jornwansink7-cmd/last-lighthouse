--!strict
-- The menu of the frog at the potion hut. Opens when the server sends "OpenPotions" (prompt "Dranken
-- kopen" at the frog).
--   Left: the five potions (Config/Potions); click one to choose it.
--   Right: what it does, and three bottles with how long they work and what they cost.
--   The large bottle also has a green button to buy it with Robux (Config/Shop, `potion`).
--   Under it: the potion you have now. Buying another kind throws that one away: the button asks first.
-- Only asks the server ("BuyPotion"); the new potion comes back in the Potion attribute.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CoinUtil = require(ReplicatedStorage.Shared.CoinUtil)
local GameState = require(ReplicatedStorage.Shared.GameState)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Potions = require(ReplicatedStorage.Shared.Config.Potions)
local PotionUtil = require(ReplicatedStorage.Shared.PotionUtil)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local ShopUtil = require(ReplicatedStorage.Shared.ShopUtil)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local OddsPanel = require(script.Parent.OddsPanel)
local FrogBrewer = require(script.Parent.FrogBrewer)
local ShopParts = require(script.Parent.ShopParts)
local ShopPrices = require(script.Parent.Common.ShopPrices)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.post.colors

local MENU_NAME = "Potions"
local EDGE = 24 -- pixels kept free on the workbench
local TOP = 62 -- below the name plate
local COINS_X, SCRAP_X, PRICE_Y = 16, 154, 42 -- the price tags of a bottle
local LIST_WIDTH = 330
local CARD = 84 -- height of a potion in the list
local GAP = 12
local RIGHT = EDGE + LIST_WIDTH + 20
local INFO = 168 -- height of the sheet with what it does
local BOTTLE = 84 -- height of a row with a bottle
local BUTTON = Vector2.new(200, 50)
local ROBUX_SIZE = "Large" -- the bottle that is also for sale for Robux
local ROBUX_WIDTH = 108
local CONFIRM_SECONDS = 4 -- the second click has to come within this time

local player = Players.LocalPlayer

type Row = { duration: TextLabel, coins: TextLabel, scrap: TextLabel, coinTag: GuiObject, scrapTag: GuiObject, button: TextButton }

local PotionMenuController = {}

local gui: ScreenGui
local cards: { [string]: TextButton } = {}
local rows: { [string]: Row } = {}
local title: TextLabel
local summary: TextLabel
local flask: Frame
local robuxButton: TextButton
local details: TextButton -- all chances of the luck potion
local oddsPanel: OddsPanel.Panel
local current: TextLabel
local currentSheet: Frame
local coinPurse: TextLabel
local scrapPurse: TextLabel
local chosen: string = Potions.order[1]
local confirming: string? = nil -- size whose button now asks "Drank weggooien?"
local confirmToken = 0

local function number(attribute: string): number
	local value = player:GetAttribute(attribute)
	return if typeof(value) == "number" then value else 0
end

local function state(): PotionUtil.State
	return PotionUtil.decode(player:GetAttribute(PlayerAttr.Potion))
end

-- A little bottle out of blocks, `size` pixels high. Returns the part that takes the colour.
local function drawBottle(parent: Instance, position: UDim2, size: number, color: Color3): Frame
	local holder = UiKit.frame(parent, "Bottle", color, position, UDim2.fromOffset(size * 0.7, size))
	holder.BackgroundTransparency = 1
	UiKit.frame(holder, "Cork", colors.brass, UDim2.fromScale(0.34, 0), UDim2.fromScale(0.32, 0.14))
	UiKit.frame(holder, "Neck", colors.sea, UDim2.fromScale(0.28, 0.14), UDim2.fromScale(0.44, 0.24))
	local belly = UiKit.frame(holder, "Belly", color, UDim2.fromScale(0, 0.38), UDim2.fromScale(1, 0.62))
	UiKit.frame(belly, "Shine", colors.cream, UDim2.fromScale(0.14, 0.14), UDim2.fromScale(0.14, 0.5)).BackgroundTransparency = 0.35
	return belly
end

-- The large potion of this kind in the Robux shop.
local function shopItem(kind: string): Shop.Item?
	for _, item in Shop.list do
		if item.potion == kind then
			return item
		end
	end
	return nil
end

function PotionMenuController.refresh()
	if not gui then
		return
	end
	local coins, scrap = number(PlayerAttr.Coins), number(PlayerAttr.Scrap)
	coinPurse.Text, scrapPurse.Text = UiKit.formatNumber(coins), UiKit.formatNumber(scrap)
	for kind, card in cards do
		PostKit.choose(card, kind == chosen)
	end
	local potion, have = Potions.kinds[chosen], state()
	title.Text, summary.Text = potion.displayName, potion.summary
	flask.BackgroundColor3 = potion.color
	details.Visible = chosen == "Luck"
	local win = CoinUtil.winOf(player)
	for size, row in rows do
		local bottle = Potions.sizes[size]
		local coinPrice, scrapPrice = PotionUtil.price(chosen, size, win)
		row.duration.Text = `{bottle.displayName}: werkt {PotionUtil.matchesText(bottle.matches)}`
		row.coins.Text, row.scrap.Text = UiKit.formatNumber(coinPrice), UiKit.formatNumber(scrapPrice)
		row.coinTag.Visible, row.scrapTag.Visible = coinPrice > 0, scrapPrice > 0
		row.scrapTag.Position = UDim2.fromOffset(if coinPrice > 0 then SCRAP_X else COINS_X, PRICE_Y)
		local after = PotionUtil.after(have, chosen, size)
		local enough = coins >= coinPrice and scrap >= scrapPrice
		row.button.Text = if not after then "Vol"
			elseif coins < coinPrice then "Te weinig coins"
			elseif scrap < scrapPrice then "Te weinig Schroot"
			elseif confirming == size then "Drank weggooien?"
			else "Kopen"
		PostKit.setEnabled(row.button, after ~= nil and enough, colors.red)
	end
	local item = shopItem(chosen)
	local saved = if item then ShopUtil.credits(player, item.id) else 0 -- paid for and not drunk yet
	robuxButton.Visible = item ~= nil and (saved > 0 or ShopUtil.isAllowed(player, item))
	if item then
		ShopParts.setBuy(robuxButton, item, false, not PotionUtil.canDrink(have, chosen))
		if saved > 0 then
			robuxButton.Text = "Drinken"
		end
	end
	current.Text = if have.matches > 0
		then `Je hebt: {Potions.kinds[have.kind].displayName}, nog {PotionUtil.matchesText(have.matches)}. Hij begint vanzelf bij je volgende potje.`
		else "Je hebt nu geen drank. Je kunt er één tegelijk hebben."
end

local function buy(size: string)
	local replace = PotionUtil.replaces(state(), chosen)
	if replace and confirming ~= size then
		confirming = size
		confirmToken += 1
		local mine = confirmToken
		task.delay(CONFIRM_SECONDS, function()
			if confirmToken == mine then
				confirming = nil
				PotionMenuController.refresh()
			end
		end)
	else
		confirming = nil
		Remotes.get("BuyPotion"):FireServer(chosen, size, replace)
	end
	PotionMenuController.refresh()
end

local function buildList(surface: Frame)
	for index, kind in Potions.order do
		local potion = Potions.kinds[kind]
		local card = PostKit.card(surface, kind, UDim2.fromOffset(EDGE, TOP + (index - 1) * (CARD + GAP)), UDim2.fromOffset(LIST_WIDTH, CARD))
		PostKit.stripe(card, potion.color, 8)
		drawBottle(card, UDim2.fromOffset(28, 16), 52, potion.color)
		local name = PostKit.text(card, "PotionName", potion.displayName, 24, colors.ink)
		name.Position, name.Size = UDim2.fromOffset(84, 0), UDim2.new(1, -92, 1, 0)
		name.TextXAlignment = Enum.TextXAlignment.Left
		card.Activated:Connect(function()
			chosen = kind
			confirming = nil
			PotionMenuController.refresh()
		end)
		cards[kind] = card
	end
end

local function buildRight(surface: Frame)
	local width = UDim2.new(1, -RIGHT - EDGE, 0, INFO)
	local info = PostKit.paper(surface, "Info", UDim2.fromOffset(RIGHT, TOP), width)
	flask = drawBottle(info, UDim2.fromOffset(28, 26), 112, colors.red)
	title = PostKit.text(info, "PotionTitle", "", 32, colors.ink, true)
	title.Position, title.Size = UDim2.fromOffset(132, 14), UDim2.new(1, -150, 0, 42)
	title.TextXAlignment = Enum.TextXAlignment.Left
	summary = PostKit.paragraph(info, "Summary", 20, colors.ink, UDim2.fromOffset(132, 60), UDim2.new(1, -152, 1, -70))
	details = OddsPanel.button(info, UDim2.new(1, -130, 0, 18), function()
		OddsPanel.openLuck(oddsPanel)
	end)
	local y = TOP + INFO + GAP + 4
	for _, size in Potions.sizeOrder do
		local sheet = PostKit.tile(surface, size, UDim2.fromOffset(RIGHT, y), UDim2.new(1, -RIGHT - EDGE, 0, BOTTLE))
		local duration = PostKit.text(sheet, "Duration", "", 21, colors.ink)
		duration.Position, duration.Size = UDim2.fromOffset(18, 8), UDim2.new(1, -BUTTON.X - 44, 0, 30)
		duration.TextXAlignment = Enum.TextXAlignment.Left
		local coins = PostKit.money(sheet, "Coins", UDim2.fromOffset(COINS_X, PRICE_Y), UDim2.fromOffset(130, 32), "Coins")
		local scrap = PostKit.money(sheet, "Scrap", UDim2.fromOffset(SCRAP_X, PRICE_Y), UDim2.fromOffset(110, 32), "Scrap")
		local button = PostKit.button(sheet, "Buy", "Kopen", UDim2.new(1, -BUTTON.X - 14, 0.5, -BUTTON.Y / 2), UDim2.fromOffset(BUTTON.X, BUTTON.Y), colors.red)
		button.Activated:Connect(function()
			buy(size)
		end)
		if size == ROBUX_SIZE then
			robuxButton = PostKit.button(sheet, "Robux", "", UDim2.new(1, -BUTTON.X - ROBUX_WIDTH - 22, 0.5, -BUTTON.Y / 2), UDim2.fromOffset(ROBUX_WIDTH, BUTTON.Y), colors.green)
			ShopParts.onBuy(robuxButton, function()
				local item = shopItem(chosen)
				return if item then item.id else nil
			end)
		end
		rows[size] = { duration = duration, coins = coins, scrap = scrap, coinTag = coins.Parent :: GuiObject, scrapTag = scrap.Parent :: GuiObject, button = button }
		y += BOTTLE + GAP
	end
	currentSheet = PostKit.paper(surface, "Current", UDim2.fromOffset(EDGE, TOP + #Potions.order * (CARD + GAP) + 4), UDim2.new(1, -2 * EDGE, 0, 58))
	current = PostKit.paragraph(currentSheet, "Have", 20, colors.ink, UDim2.fromOffset(18, 4), UDim2.new(1, -36, 1, -8))
	current.TextYAlignment = Enum.TextYAlignment.Center
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "Potions"
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Enabled = false
	local menu, surface = PostKit.workSurface(gui, Potions.menuSize, "Drankenhut", 250)
	scrapPurse = PostKit.purse(menu, "Scrap")
	coinPurse = PostKit.purse(menu, "Coins")
	local tag = coinPurse.Parent :: GuiObject
	tag.Position -= UDim2.fromOffset(tag.Size.X.Offset + 12, 0) -- beside the other one
	PostKit.closeButton(menu, function()
		MenuStack.close(MENU_NAME)
	end)
	buildList(surface)
	buildRight(surface)
	oddsPanel = OddsPanel.new(menu)
	gui.Parent = player:WaitForChild("PlayerGui")
	MenuStack.register(MENU_NAME, function(visible: boolean)
		gui.Enabled = visible
		if visible then
			UiKit.popIn(menu)
		end
	end)
end

function PotionMenuController:Start()
	build()
	PotionMenuController.refresh()
	Remotes.get("OpenPotions").OnClientEvent:Connect(function()
		confirming = nil
		PotionMenuController.refresh()
		MenuStack.open(MENU_NAME)
	end)
	Remotes.get("PotionBought").OnClientEvent:Connect(function(kind: string)
		UiKit.flash(currentSheet, colors.green)
		SoundPlayer.play("PotionDrink")
		FrogBrewer.serve(Potions.kinds[kind].color)
	end)
	for _, name in { PlayerAttr.Potion, PlayerAttr.Coins, PlayerAttr.Scrap, PlayerAttr.DefenseLevels, PlayerAttr.StoryStageCleared, PlayerAttr.PaidChance, PlayerAttr.ShopCredits } do
		player:GetAttributeChangedSignal(name):Connect(PotionMenuController.refresh)
	end
	ShopPrices.Changed.Event:Connect(PotionMenuController.refresh)
	-- Walking away from the frog closes the menu.
	RunService.Heartbeat:Connect(function()
		if not MenuStack.isOpen(MENU_NAME) then
			return
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") and (root.Position - FrogBrewer.position()).Magnitude > LobbyModels.brewer.menuDistance then
			MenuStack.close(MENU_NAME)
		end
	end)
end

return PotionMenuController
