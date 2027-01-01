--!strict
-- Page "Huisdieren" of the Robux shop: the pets for sale and the ones you got with a pack (Config/Pets)
-- on the shelves, the chosen one in 3D on the panel. Buy one, and choose who walks along with you.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ModelWindow = require(ReplicatedStorage.Shared.ModelWindow)
local PetFigure = require(ReplicatedStorage.Shared.PetFigure)
local Pets = require(ReplicatedStorage.Shared.Config.Pets)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local SceneKit = require(ReplicatedStorage.Shared.SceneKit)
local ShopUtil = require(ReplicatedStorage.Shared.ShopUtil)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local ShopParts = require(script.Parent.ShopParts)
local ShopShelves = require(script.Parent.ShopShelves)

local colors = Theme.post.colors
local VIEW_ANGLE = math.rad(28)
local VIEW_HEIGHT = 0.28
local OTIS_TOP = 356

local player = Players.LocalPlayer

local ShopPetPage = {}

function ShopPetPage.new(board: Frame): (ShopParts.Page, (itemId: string) -> ())
	local root = ShopParts.page(board, "PetPage")
	local stage = ShopParts.stage(root, 312, 74)
	local view = ModelWindow.new(stage.panel, "Pet")
	view.Position = UDim2.fromOffset(40, 58)
	view.Size = UDim2.new(1, -80, 0, 246)
	view.ZIndex = 2
	local selected: Pets.Pet = Pets.list[1]
	local shown = ""
	local refresh: () -> ()

	ShopParts.onBuy(stage.buy, function()
		return selected.item
	end)
	local take = PostKit.button(stage.panel, "Take", "", stage.buy.Position, stage.buy.Size, colors.red)
	take.AnchorPoint = stage.buy.AnchorPoint
	take.TextSize = 22
	local function setPet(pet: Pets.Pet)
		Remotes.get("SetPet"):FireServer(if ShopUtil.goods(player).pet == pet.id then "" else pet.id)
	end
	take.Activated:Connect(function()
		setPet(selected)
	end)

	local function pick(id: string)
		selected = Pets.byId[id]
		refresh()
	end
	local shelves = ShopShelves.new(root, ShopParts.SHELVES, ShopParts.RIGHT - ShopParts.SHELVES, pick)
	for _, pet in Pets.list do
		local cell = shelves.add(pet.id, pet.displayName, `Pet{pet.id}`)
		cell.buy.Activated:Connect(function()
			if ShopUtil.hasPet(pet.id, ShopUtil.goods(player)) then
				selected = pet
				setPet(pet)
				refresh()
			elseif cell.buy.Active and pet.item then
				ShopParts.buy(pet.item)
			end
		end)
	end

	-- Otis himself stands on the lower shelf as long as there is room.
	local otis = SceneKit.picture(root, "ShopOtter", UDim2.fromOffset(ShopParts.SHELVES + 60, OTIS_TOP), UDim2.fromOffset(142, 142))
	local says = SceneKit.bubble(root, UDim2.fromOffset(ShopParts.SHELVES + 196, OTIS_TOP + 18), UDim2.fromOffset(330, 66), 24)
	says.Text = "Ze eten niets en blijven altijd bij je. Zeggen ze."

	local function show(pet: Pets.Pet)
		if shown == pet.id then
			return
		end
		shown = pet.id
		view:ClearAllChildren()
		task.spawn(function()
			local figure = PetFigure.build(pet)
			if shown == pet.id then
				ModelWindow.show(view, figure.model, VIEW_ANGLE, VIEW_HEIGHT)
				PostKit.sway(view)
			else
				figure.model:Destroy()
			end
		end)
	end

	function refresh()
		local goods = ShopUtil.goods(player)
		local here: { string } = {}
		for _, pet in Pets.list do
			local mine = ShopUtil.hasPet(pet.id, goods)
			local item = Shop.byId[pet.item or ""]
			if item or mine then -- one from a pack you do not have is not here
				table.insert(here, pet.id)
			end
			local button = shelves.cells[pet.id].buy
			if mine then
				ShopParts.setChoice(button, if goods.pet == pet.id then "Thuis laten" else "Meenemen", true, goods.pet == pet.id)
			elseif item then
				ShopParts.setBuy(button, item, false)
			end
		end
		shelves.layout(here, 3, 2)
		otis.Visible = #here <= 3
		local bubble = says.Parent :: Frame
		bubble.Visible = otis.Visible
		shelves.choose(selected.id)
		show(selected)
		stage.title.Text = selected.displayName
		stage.text.Text = selected.text .. " Gaat overal met je mee, ook in een potje. Alleen voor de sier."
		local mine = ShopUtil.hasPet(selected.id, goods)
		stage.buy.Visible = not mine
		take.Visible = mine
		if mine then
			take.Text = if goods.pet == selected.id then "Thuis laten" else "Meenemen"
		elseif selected.item then
			ShopParts.setBuy(stage.buy, Shop.byId[selected.item], false)
		end
	end
	return { root = root, refresh = refresh }, function(itemId: string)
		for _, pet in Pets.list do
			if pet.item == itemId then
				selected = pet
			end
		end
	end
end

return ShopPetPage
