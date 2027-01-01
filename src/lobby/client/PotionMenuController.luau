--!strict
-- The menu of the frog at the potion hut. Opens when the server sends "OpenPotions" (prompt "Dranken
-- kopen" at the frog).
-- The hut itself: the frog talks, the five potions (Config/Potions) stand on a shelf, and under it what
-- the chosen one does and its three sizes with the price on the button. The large one also has a button to
-- buy it with Robux (Config/Shop, `potion`). Bottom left the potion you have now; buying another kind
-- throws that one away: the button asks first.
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
local SceneKit = require(ReplicatedStorage.Shared.SceneKit)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiImages = require(ReplicatedStorage.Shared.Config.UiImages)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local OddsPanel = require(script.Parent.OddsPanel)
local FrogBrewer = require(script.Parent.FrogBrewer)
local ShopParts = require(script.Parent.ShopParts)
local ShopPrices = require(script.Parent.Common.ShopPrices)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.post.colors

local MENU_NAME = "Potions"
local X, WIDTH = 376, 818 -- the right part, from the shelf down
local STEP = 164 -- from one bottle on the shelf to the next
local SHELF_Y = 260
local BOTTLE = 142
local SIZE_CARD = Vector2.new(262, 206)
local BOTTLES: { [string]: number } = { Small = 82, Medium = 100, Large = 116 } -- pixels high on their cards
local BUTTON_HEIGHT = 42
local ROBUX_SIZE = "Large" -- the bottle that is also for sale for Robux
local ROBUX_WIDTH = 84
local CONFIRM_SECONDS = 4 -- the second click has to come within this time

local player = Players.LocalPlayer

type SetPrice = (text: string, coins: number?, scrap: number?) -> ()
type Row = { picture: ImageLabel, text: TextLabel, button: TextButton, setPrice: SetPrice }

local PotionMenuController = {}

local gui: ScreenGui
local cards: { [string]: TextButton } = {}
local rows: { [string]: Row } = {}
local title: TextLabel
local summary: TextLabel
local says: TextLabel
local robuxButton: TextButton
local details: TextButton -- all chances of the luck potion
local oddsPanel: OddsPanel.Panel
local current: TextLabel
local currentSheet: Frame
local coinPurse: TextLabel
local scrapPurse: TextLabel
local chosen: string = Potions.order[1]
local confirming: string? = nil -- size whose button now asks "Weggooien?"
local confirmToken = 0

local function number(attribute: string): number
	local value = player:GetAttribute(attribute)
	return if typeof(value) == "number" then value else 0
end

local function state(): PotionUtil.State
	return PotionUtil.decode(player:GetAttribute(PlayerAttr.Potion))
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
		SceneKit.chooseTab(card, kind == chosen)
	end
	local potion, have = Potions.kinds[chosen], state()
	title.Text, summary.Text = potion.displayName, potion.summary
	title.TextColor3 = potion.color:Lerp(colors.shadow, 0.25)
	details.Visible = chosen == "Luck"
	summary.Size = UDim2.new(1, if details.Visible then -150 else -40, 0, 46)
	local win = CoinUtil.winOf(player)
	for size, row in rows do
		local bottle = Potions.sizes[size]
		local coinPrice, scrapPrice = PotionUtil.price(chosen, size, win)
		local after = PotionUtil.after(have, chosen, size)
		local short = if coins < coinPrice then "te weinig coins" elseif scrap < scrapPrice then "te weinig Schroot" else nil
		SceneKit.setPicture(row.picture, `Potion{chosen}`)
		row.text.Text = `{bottle.displayName} · {if not after then "je zit al vol" else short or PotionUtil.matchesText(bottle.matches)}`
		if confirming == size then
			row.setPrice("Weggooien?")
		else
			row.setPrice("", coinPrice, scrapPrice)
		end
		PostKit.setEnabled(row.button, after ~= nil and short == nil, if confirming == size then colors.red else colors.green)
	end
	local item = shopItem(chosen)
	local saved = if item then ShopUtil.credits(player, item.id) else 0 -- paid for and not drunk yet
	robuxButton.Visible = item ~= nil and (saved > 0 or ShopUtil.isAllowed(player, item))
	rows[ROBUX_SIZE].button.Size = UDim2.new(1, if robuxButton.Visible then -ROBUX_WIDTH - 24 else -16, 0, BUTTON_HEIGHT)
	if item then
		ShopParts.setBuy(robuxButton, item, false, not PotionUtil.canDrink(have, chosen))
		if saved > 0 then
			ShopParts.setChoice(robuxButton, "Drinken", PotionUtil.canDrink(have, chosen), false)
		end
	end
	current.Text = if have.matches > 0
		then `Nu actief: {Potions.kinds[have.kind].displayName}, nog {PotionUtil.matchesText(have.matches)}`
		else "Nog geen drank. Eén tegelijk!"
	says.Text = if confirming then `Dan gooi ik je {Potions.kinds[have.kind].displayName} weg. Zeker weten? Klik nog een keer!`
		elseif have.matches > 0 and have.kind == chosen then "Kwaak! Die werkt vanzelf vanaf je volgende potje."
		else `Kwaak! Een {potion.displayName}? Die borrelt precies goed.`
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

local function choose(kind: string)
	chosen = kind
	confirming = nil
	PotionMenuController.refresh()
end

-- The shelf with the five potions.
local function buildShelf(board: Frame)
	SceneKit.shelf(board, X, SHELF_Y, WIDTH)
	for index, kind in Potions.order do
		local x = X + 10 + (index - 1) * STEP
		local bottle = Instance.new("ImageButton")
		bottle.Name = `Bottle{kind}`
		bottle.BackgroundTransparency = 1
		bottle.Position = UDim2.fromOffset(x, SHELF_Y - BOTTLE + 4)
		bottle.Size = UDim2.fromOffset(BOTTLE, BOTTLE)
		bottle.Parent = board
		SceneKit.picture(bottle, `Potion{kind}`, UDim2.new(), UDim2.fromScale(1, 1))
		local card = PostKit.card(board, kind, UDim2.fromOffset(x + 2, SHELF_Y + 30), UDim2.fromOffset(BOTTLE - 4, 32))
		local name = PostKit.text(card, "PotionName", Potions.kinds[kind].displayName, 17, colors.ink)
		name.TextXAlignment = Enum.TextXAlignment.Center
		name.Size = UDim2.fromScale(1, 1)
		for _, target in { bottle, card } :: { GuiButton } do
			target.Activated:Connect(function()
				choose(kind)
			end)
		end
		cards[kind] = card
	end
end

-- What the chosen potion does, and its three sizes.
local function buildSizes(board: Frame)
	local info = PostKit.paper(board, "Info", UDim2.fromOffset(X, 340), UDim2.fromOffset(WIDTH, 98))
	title = PostKit.text(info, "PotionTitle", "", 27, colors.ink, true)
	title.Position, title.Size = UDim2.fromOffset(20, 10), UDim2.new(1, -150, 0, 32)
	summary = PostKit.paragraph(info, "Summary", 17, colors.ink, UDim2.fromOffset(20, 44), UDim2.new(1, -40, 0, 46))
	details = OddsPanel.button(info, UDim2.new(1, -110, 0, 30), function()
		OddsPanel.openLuck(oddsPanel)
	end)
	details.Size = UDim2.fromOffset(94, 36)
	for index, size in Potions.sizeOrder do
		local sheet = PostKit.tile(board, size, UDim2.fromOffset(X + (index - 1) * (SIZE_CARD.X + 16), 458), UDim2.fromOffset(SIZE_CARD.X, SIZE_CARD.Y))
		local high = BOTTLES[size]
		local picture = SceneKit.picture(sheet, `Potion{chosen}`, UDim2.new(0.5, -high / 2, 0, 122 - high), UDim2.fromOffset(high, high))
		local text = PostKit.text(sheet, "Duration", "", 18, colors.ink)
		text.TextXAlignment = Enum.TextXAlignment.Center
		text.Position, text.Size = UDim2.fromOffset(6, 122), UDim2.new(1, -12, 0, 26)
		local button = PostKit.button(sheet, "Buy", "", UDim2.fromOffset(8, 153), UDim2.new(1, -16, 0, BUTTON_HEIGHT), colors.green)
		button.Activated:Connect(function()
			if button.Active then
				buy(size)
			end
		end)
		if size == ROBUX_SIZE then
			robuxButton = PostKit.button(sheet, "Robux", "", UDim2.new(1, -ROBUX_WIDTH - 8, 0, 153), UDim2.fromOffset(ROBUX_WIDTH, BUTTON_HEIGHT), colors.green)
			ShopParts.onBuy(robuxButton, function()
				local item = shopItem(chosen)
				return if item then item.id else nil
			end)
		end
		rows[size] = { picture = picture, text = text, button = button, setPrice = SceneKit.price(button) }
	end
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "Potions"
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Enabled = false
	local menu = SceneKit.board(gui, UiImages.scenes.Hut)
	SceneKit.sign(menu, "Drankenhut", 620, 6, 340)
	coinPurse = PostKit.money(menu, "Coins", UDim2.fromOffset(30, 14), UDim2.fromOffset(160, 40), "Coins")
	scrapPurse = PostKit.money(menu, "Scrap", UDim2.fromOffset(204, 14), UDim2.fromOffset(150, 40), "Scrap")
	PostKit.closeButton(menu, function()
		MenuStack.close(MENU_NAME)
	end)
	SceneKit.picture(menu, "FrogBrewer", UDim2.fromOffset(-4, 236), UDim2.fromOffset(394, 394))
	says = SceneKit.bubble(menu, UDim2.fromOffset(42, 110), UDim2.fromOffset(300, 90), 40)
	currentSheet = PostKit.tile(menu, "Current", UDim2.fromOffset(28, 622), UDim2.fromOffset(330, 42))
	current = PostKit.text(currentSheet, "Have", "", 16, colors.ink)
	current.TextXAlignment = Enum.TextXAlignment.Center
	current.Position, current.Size = UDim2.fromOffset(8, 0), UDim2.new(1, -16, 1, 0)
	buildShelf(menu)
	buildSizes(menu)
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
