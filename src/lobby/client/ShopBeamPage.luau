--!strict
-- Page "Lichtbundel" of the Robux shop: the colours for the light beam in Defense (Config/Shop.beam).
-- One purchase gives them all; then you choose here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Lighthouse = require(ReplicatedStorage.Shared.Config.Lighthouse)
local Relief = require(ReplicatedStorage.Shared.Relief)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SceneKit = require(ReplicatedStorage.Shared.SceneKit)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local ShopUtil = require(ReplicatedStorage.Shared.ShopUtil)
local UiImages = require(ReplicatedStorage.Shared.Config.UiImages)
local ShopParts = require(script.Parent.ShopParts)
local ShopShelves = require(script.Parent.ShopShelves)

local sprites = UiImages.sprites

local player = Players.LocalPlayer

local ShopBeamPage = {}

function ShopBeamPage.new(board: Frame): ShopParts.Page
	local root = ShopParts.page(board, "BeamPage")
	local item = Shop.byId[Shop.beam.itemId]
	local stage = ShopParts.stage(root, 278, 112)
	stage.title.Text = item.displayName
	stage.text.Text = "Kies zelf de kleur van de lichtbundel in Verdedigen. Je krijgt alle kleuren en wisselt zo vaak je wilt. Speel je samen, dan telt de kleur van de lichtwachter, en anders van wie er het eerst was."
	SceneKit.picture(stage.panel, "BeamLamp", UDim2.new(0.5, -120, 0, 44), UDim2.fromOffset(240, 240)).ZIndex = 2
	ShopParts.onBuy(stage.buy, function()
		return item.id
	end)

	local function choose(id: string)
		if ShopUtil.goods(player).owned[item.id] then
			Remotes.get("SetBeamColor"):FireServer(if id == "Plain" then "" else id)
		end
	end
	local shelves = ShopShelves.new(root, ShopParts.SHELVES, ShopParts.RIGHT - ShopParts.SHELVES, choose)
	local ids: { string } = {}
	local function add(id: string, name: string, color: Color3)
		local cell = shelves.add(id, name, "")
		table.insert(ids, id)
		cell.picture.Image = sprites.night.image
		local beam = Relief.icon(cell.picture, "Beam", sprites.nightBeam, UDim2.new(), UDim2.fromScale(1, 1))
		beam.ScaleType = Enum.ScaleType.Fit
		beam.ImageColor3 = color
		cell.buy.Activated:Connect(function()
			choose(id)
		end)
	end
	add("Plain", "Gewoon", Lighthouse.beamColor)
	for _, color in Shop.beam.list do
		add(color.id, color.displayName, color.color)
	end
	shelves.layout(ids, 4, 2)

	local function refresh()
		local goods = ShopUtil.goods(player)
		local owned = goods.owned[item.id] == true
		ShopParts.setBuy(stage.buy, item, owned)
		local current = if goods.beam == "" then "Plain" else goods.beam
		for id, cell in shelves.cells do
			ShopParts.setChoice(cell.buy, if id == current then "Gekozen" else "Kies", owned and id ~= current, false)
		end
		shelves.choose(current)
	end
	return { root = root, refresh = refresh }
end

return ShopBeamPage
