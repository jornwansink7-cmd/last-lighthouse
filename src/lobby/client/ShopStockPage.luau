--!strict
-- Page "Voorraad" of the Robux shop: coins, Schroot and large potions, a column each. Coins show how many
-- you get now (they grow with you). Coins, Schroot and the luck potion are hidden for players who may
-- not buy paid random items (ShopUtil.isAllowed); they get a note instead.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CoinUtil = require(ReplicatedStorage.Shared.CoinUtil)
local GameState = require(ReplicatedStorage.Shared.GameState)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Potions = require(ReplicatedStorage.Shared.Config.Potions)
local PotionUtil = require(ReplicatedStorage.Shared.PotionUtil)
local Relief = require(ReplicatedStorage.Shared.Relief)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local ShopUtil = require(ReplicatedStorage.Shared.ShopUtil)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiImages = require(ReplicatedStorage.Shared.Config.UiImages)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local OddsPanel = require(script.Parent.OddsPanel)
local ShopParts = require(script.Parent.ShopParts)

local colors = Theme.post.colors
local GAP = 14
local CAPTION = 32
local BUTTON = Vector2.new(112, 42)
local COLUMNS = { { id = "Coins", displayName = "Coins" }, { id = "Scrap", displayName = "Schroot" }, { id = "Potions", displayName = "Grote dranken" } }

local player = Players.LocalPlayer

local ShopStockPage = {}

type Card = { item: Shop.Item, frame: Frame, amount: TextLabel?, status: TextLabel?, buy: TextButton }

function ShopStockPage.new(board: Frame, parent: Frame, top: number, edge: number): ShopParts.Page
	local root = ShopParts.page(parent, "StockPage", top, edge)
	local cards: { Card } = {}
	local panel = OddsPanel.new(board)
	local columns: { [string]: Frame } = {}

	for index, column in COLUMNS do
		local frame = Instance.new("Frame")
		frame.Name = column.id
		frame.BackgroundTransparency = 1
		frame.Position = UDim2.new((index - 1) / 3, (index - 1) * GAP / 3, 0, 0)
		frame.Size = UDim2.new(1 / 3, -GAP * 2 / 3, 1, 0)
		frame.Parent = root
		columns[column.id] = frame
		local caption = PostKit.text(frame, "Caption", column.displayName, 22, colors.red, true)
		caption.Size = UDim2.new(1, 0, 0, CAPTION - 4)
		local items: { Shop.Item } = {}
		for _, item in Shop.list do
			if item.section == column.id then
				table.insert(items, item)
			end
		end
		for n, item in items do
			local share = 1 / #items
			local card = PostKit.tile(frame, item.id, UDim2.new(0, 0, share * (n - 1), CAPTION - CAPTION * share * (n - 1)), UDim2.new(1, 0, share, -CAPTION * share - 10))
			local buy = PostKit.button(card, "Buy", "", UDim2.new(1, -12, 1, -14), UDim2.fromOffset(BUTTON.X, BUTTON.Y), colors.green)
			buy.AnchorPoint = Vector2.new(1, 1)
			buy.TextSize = 19
			ShopParts.onBuy(buy, function()
				return item.id
			end)
			local entry: Card = { item = item, frame = card, amount = nil, status = nil, buy = buy }
			if item.potion then
				PostKit.stripe(card, Potions.kinds[item.potion].color, 6)
				buy.Position = UDim2.new(1, -12, 0.5, 0)
				buy.AnchorPoint = Vector2.new(1, 0.5)
				local name = PostKit.text(card, "Name", item.displayName:gsub("^Grote ", ""), 20, colors.ink, true)
				name.Position = UDim2.fromOffset(18, if item.chance then 2 else 6)
				name.Size = UDim2.new(1, -(BUTTON.X + 36), 0, 24)
				local status = PostKit.paragraph(card, "Info", 15, colors.inkMuted, UDim2.fromOffset(18, 30), UDim2.new(1, -(BUTTON.X + 36), 1, -36))
				entry.status = status
				if item.chance then -- all odds before you pay; the text goes on one line above it
					status.Size = UDim2.new(1, -(BUTTON.X + 36), 0, 18)
					status.Position = UDim2.fromOffset(18, 26)
					OddsPanel.button(card, UDim2.new(0, 18, 1, -32), function()
						OddsPanel.openLuck(panel)
					end)
				end
			else
				local mark = Relief.icon(card, "Icon", if item.coins then UiImages.sprites.coin else UiImages.sprites.scrap, UDim2.fromOffset(38, 38), UDim2.fromOffset(44, 46))
				mark.AnchorPoint = Vector2.new(0.5, 0.5)
				local amount = PostKit.text(card, "Amount", "", 30, colors.ink, true)
				amount.Position = UDim2.fromOffset(70, 18)
				amount.Size = UDim2.new(1, -84, 0, 38)
				entry.amount = amount
				local name = PostKit.text(card, "Name", item.displayName, 18, colors.ink)
				name.Position = UDim2.new(0, 16, 1, -54)
				name.Size = UDim2.new(1, -(BUTTON.X + 36), 0, 22)
				local info = PostKit.text(card, "Info", if item.coins then `{item.coins} gewonnen potjes` else "", 15, colors.inkMuted)
				info.Position = UDim2.new(0, 16, 1, -32)
				info.Size = UDim2.new(1, -(BUTTON.X + 36), 0, 20)
			end
			table.insert(cards, entry)
		end
	end

	local closed = PostKit.paragraph(root, "Closed", 18, colors.ink, UDim2.new(0, 4, 0.8, CAPTION * 0.2 + 4), UDim2.new(1, -8, 0.2, -10))
	closed.Text = "Coins, Schroot en de Geluksdrank zijn voor jou niet te koop. Daarmee koop je kansen, en Roblox staat dat niet overal en voor iedereen toe. Je verdient ze gewoon door te spelen."

	local function refresh()
		local win = CoinUtil.winOf(player)
		local state = PotionUtil.decode(player:GetAttribute(GameState.PlayerAttributes.Potion))
		local allowed = player:GetAttribute(GameState.PlayerAttributes.PaidChance) == true
		for _, card in cards do
			local item = card.item
			local saved = ShopUtil.credits(player, item.id)
			local may = ShopUtil.isAllowed(player, item)
			card.frame.Visible = may or saved > 0
			local blocked = false
			if card.amount then
				card.amount.Text = "+" .. UiKit.formatNumber(if item.coins then ShopUtil.coinAmount(item, win) else item.scrap or 0)
			end
			if item.potion and card.status then
				blocked = not PotionUtil.canDrink(state, item.potion)
				card.status.Text = if not blocked then (if allowed then item.text else Potions.kinds[item.potion].summary .. ` {PotionUtil.matchesText(Potions.sizes.Large.matches)} lang.`)
					elseif PotionUtil.replaces(state, item.potion) then "Kan als je andere drank op is"
					else "Je hebt er al genoeg"
			end
			ShopParts.setBuy(card.buy, item, false, blocked)
			if saved > 0 then
				card.buy.Text = "Drinken"
				PostKit.setEnabled(card.buy, not blocked, colors.red)
			end
		end
		-- Without the first two columns the potions get the whole page; the note takes the place of the last one.
		columns.Potions.Position = if allowed then UDim2.new(2 / 3, GAP * 2 / 3, 0, 0) else UDim2.new()
		columns.Potions.Size = if allowed then UDim2.new(1 / 3, -GAP * 2 / 3, 1, 0) else UDim2.fromScale(1, 1)
		columns.Coins.Visible = allowed
		columns.Scrap.Visible = allowed
		closed.Visible = not allowed
	end
	return { root = root, refresh = refresh }
end

return ShopStockPage
