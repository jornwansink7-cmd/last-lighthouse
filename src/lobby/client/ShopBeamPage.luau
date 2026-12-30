--!strict
-- Page "Lichtbundel" of the Robux shop: the colours for the light beam in Defense (Config/Shop.beam).
-- One purchase gives them all; then you choose here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Lighthouse = require(ReplicatedStorage.Shared.Config.Lighthouse)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local ShopUtil = require(ReplicatedStorage.Shared.ShopUtil)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local ShopParts = require(script.Parent.ShopParts)

local colors = Theme.post.colors
local COLUMNS = 4
local CARD = Vector2.new(224, 122)
local GAP = 14

local player = Players.LocalPlayer

local ShopBeamPage = {}

function ShopBeamPage.new(parent: Frame, top: number, edge: number): ShopParts.Page
	local root = ShopParts.page(parent, "BeamPage", top, edge)
	local item = Shop.byId[Shop.beam.itemId]
	local title = PostKit.text(root, "Title", item.displayName, 34, colors.red, true)
	title.Position = UDim2.fromOffset(0, 6)
	title.Size = UDim2.new(1, -240, 0, 40)
	local text = PostKit.paragraph(root, "Info", 18, colors.ink, UDim2.fromOffset(0, 50), UDim2.new(1, -240, 0, 72))
	text.Text = "Kies zelf de kleur van de lichtbundel in Verdedigen. Je krijgt alle kleuren en wisselt zo vaak je wilt. Speel je samen, dan telt de kleur van de lichtwachter, en anders van wie er het eerst was."
	local buy = PostKit.button(root, "Buy", "", UDim2.new(1, 0, 0, 14), UDim2.fromOffset(200, 58), colors.green)
	buy.AnchorPoint = Vector2.new(1, 0)
	ShopParts.onBuy(buy, function()
		return item.id
	end)

	type Card = { id: string, card: TextButton, status: TextLabel }
	local cards: { Card } = {}
	local function add(index: number, id: string, name: string, color: Color3)
		local column, row = (index - 1) % COLUMNS, (index - 1) // COLUMNS
		local card = PostKit.card(root, `Color{index}`, UDim2.fromOffset(column * (CARD.X + GAP), 142 + row * (CARD.Y + GAP)), UDim2.fromOffset(CARD.X, CARD.Y))
		-- The night with the beam in it.
		local night = UiKit.frame(card, "Night", Color3.fromRGB(24, 30, 48), UDim2.fromOffset(12, 12), UDim2.new(1, -24, 0, 60))
		local light = UiKit.frame(night, "Light", color, UDim2.new(), UDim2.fromScale(1, 1))
		local fade = Instance.new("UIGradient")
		fade.Transparency = NumberSequence.new(0, 0.9)
		fade.Parent = light
		local label = PostKit.text(card, "Name", name, 20, colors.ink, true)
		label.Position = UDim2.fromOffset(14, 80)
		label.Size = UDim2.new(1, -110, 0, 30)
		local status = PostKit.text(card, "Status", "", 16, colors.red)
		status.TextXAlignment = Enum.TextXAlignment.Right
		status.Position = UDim2.new(1, -104, 0, 80)
		status.Size = UDim2.fromOffset(90, 30)
		card.Activated:Connect(function()
			if ShopUtil.goods(player).owned[item.id] then
				Remotes.get("SetBeamColor"):FireServer(id)
			end
		end)
		table.insert(cards, { id = id, card = card, status = status })
	end
	add(1, "", "Gewoon", Lighthouse.beamColor)
	for index, color in Shop.beam.list do
		add(index + 1, color.id, color.displayName, color.color)
	end

	local function refresh()
		local goods = ShopUtil.goods(player)
		local owned = goods.owned[item.id] == true
		ShopParts.setBuy(buy, item, owned)
		for _, entry in cards do
			local chosen = goods.beam == entry.id
			entry.status.Text = if chosen then "Gekozen" else ""
			PostKit.choose(entry.card, chosen)
		end
	end
	return { root = root, refresh = refresh }
end

return ShopBeamPage
