--!strict
-- Page "Voorraad" of the Robux shop: coins, Schroot and large potions on two long shelves. Coins show how
-- many you get now (they grow with you). Coins, Schroot and the luck potion are hidden for players who
-- may not buy paid random items (ShopUtil.isAllowed); they get a note instead.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CoinUtil = require(ReplicatedStorage.Shared.CoinUtil)
local GameState = require(ReplicatedStorage.Shared.GameState)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local PotionUtil = require(ReplicatedStorage.Shared.PotionUtil)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local ShopUtil = require(ReplicatedStorage.Shared.ShopUtil)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local OddsPanel = require(script.Parent.OddsPanel)
local ShopParts = require(script.Parent.ShopParts)
local ShopShelves = require(script.Parent.ShopShelves)

local colors = Theme.post.colors
local COLUMNS = 6
local WIDTH = ShopParts.RIGHT - ShopParts.LEFT

local player = Players.LocalPlayer

local ShopStockPage = {}

function ShopStockPage.new(board: Frame): ShopParts.Page
	local root = ShopParts.page(board, "StockPage")
	local shelves = ShopShelves.new(root, ShopParts.LEFT, WIDTH)
	local panel = OddsPanel.new(board)
	local items: { Shop.Item } = {}
	for _, section in { "Coins", "Scrap", "Potions" } do
		for _, item in Shop.list do
			if item.section == section then
				table.insert(items, item)
			end
		end
	end
	for _, item in items do
		local cell = shelves.add(item.id, ShopParts.shortName(item), item.id)
		ShopParts.onBuy(cell.buy, function()
			return item.id
		end)
		if item.chance and item.potion then -- all odds before you pay
			local details = OddsPanel.button(cell.root, UDim2.fromOffset(0, 2), function()
				OddsPanel.openLuck(panel)
			end)
			details.Size = UDim2.fromOffset(66, 26)
			details.TextSize = 14
			details.ZIndex = 4
		end
	end
	-- In the free place after the last potion, or over the empty shelf.
	local note = PostKit.paper(root, "Note", UDim2.new(), UDim2.new())
	local noteText = PostKit.paragraph(note, "Text", 16, colors.ink, UDim2.fromOffset(14, 10), UDim2.new(1, -28, 1, -20))
	noteText.TextYAlignment = Enum.TextYAlignment.Center

	local function refresh()
		local win = CoinUtil.winOf(player)
		local state = PotionUtil.decode(player:GetAttribute(GameState.PlayerAttributes.Potion))
		local allowed = player:GetAttribute(GameState.PlayerAttributes.PaidChance) == true
		local shown: { string } = {}
		for _, item in items do
			local cell = shelves.cells[item.id]
			local saved = ShopUtil.credits(player, item.id)
			if ShopUtil.isAllowed(player, item) or saved > 0 then
				table.insert(shown, item.id)
			end
			local blocked = false
			if item.potion then
				blocked = not PotionUtil.canDrink(state, item.potion)
				cell.info.Text = if not blocked then item.text elseif PotionUtil.replaces(state, item.potion) then "Kan als je andere drank op is" else "Je hebt er al genoeg"
			else
				cell.amount.Text = "+" .. UiKit.formatNumber(if item.coins then ShopUtil.coinAmount(item, win) else item.scrap or 0)
				cell.info.Text = if item.coins then `Zoveel als {item.coins} gewonnen potjes` else "Voor de kraai en de tovenaar"
			end
			cell.count.Visible = saved > 0
			cell.count.Text = tostring(saved)
			if saved > 0 then
				ShopParts.setChoice(cell.buy, "Drinken", not blocked, true)
			else
				ShopParts.setBuy(cell.buy, item, false, blocked)
			end
		end
		shelves.layout(shown, if allowed then COLUMNS else math.max(#shown, 4), 2, true)
		if allowed then
			local width = WIDTH / COLUMNS
			note.Position = UDim2.fromOffset(ShopParts.RIGHT - width + 12, ShopParts.TOP + ShopParts.HEIGHT - 148)
			note.Size = UDim2.fromOffset(width - 18, 136)
			noteText.Text = "Coins, Schroot en dranken krijg je ook gewoon door te spelen."
		else
			note.Position = UDim2.fromOffset(ShopParts.LEFT + 190, ShopParts.TOP + ShopParts.HEIGHT / 2 + 62)
			note.Size = UDim2.fromOffset(WIDTH - 380, 104)
			noteText.Text = "Coins, Schroot en de Geluksdrank zijn voor jou niet te koop. Daarmee koop je kansen, en Roblox staat dat niet overal en voor iedereen toe. Je verdient ze gewoon door te spelen."
		end
	end
	return { root = root, refresh = refresh }
end

return ShopStockPage
