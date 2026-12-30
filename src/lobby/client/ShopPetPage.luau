--!strict
-- Page "Huisdieren" of the Robux shop: the pets for sale and the ones you got with a pack (Config/Pets).
-- Buy one, and choose who walks along with you.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ModelWindow = require(ReplicatedStorage.Shared.ModelWindow)
local PetFigure = require(ReplicatedStorage.Shared.PetFigure)
local Pets = require(ReplicatedStorage.Shared.Config.Pets)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local ShopUtil = require(ReplicatedStorage.Shared.ShopUtil)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local ShopPrices = require(script.Parent.Common.ShopPrices)
local ShopParts = require(script.Parent.ShopParts)

local colors = Theme.post.colors
local LIST_WIDTH = 390
local RIGHT = LIST_WIDTH + 24
local ROW_HEIGHT = 74
local PHOTO_HEIGHT = 290
local VIEW_ANGLE = math.rad(28)
local VIEW_HEIGHT = 0.28

local player = Players.LocalPlayer

local ShopPetPage = {}

type Row = { card: TextButton, status: TextLabel }

function ShopPetPage.new(parent: Frame, top: number, edge: number): ShopParts.Page
	local root = ShopParts.page(parent, "PetPage", top, edge)
	local list = PostKit.list(root, "List", UDim2.fromOffset(-4, 4), UDim2.new(0, LIST_WIDTH, 1, -8))
	local photo, window = PostKit.photo(root, "Photo", UDim2.fromOffset(RIGHT, 10), UDim2.new(1, -RIGHT, 0, PHOTO_HEIGHT))
	local view = ModelWindow.new(window, "Pet")
	view.Size = UDim2.fromScale(1, 1)
	local selected: Pets.Pet = Pets.list[1]
	local shown = ""
	local rows: { [string]: Row } = {}
	local refresh: () -> ()

	local title = PostKit.text(root, "Title", "", 30, colors.red, true)
	title.Position = UDim2.fromOffset(RIGHT, PHOTO_HEIGHT + 20)
	title.Size = UDim2.new(1, -RIGHT, 0, 36)
	local text = PostKit.paragraph(root, "Info", 18, colors.ink, UDim2.fromOffset(RIGHT, PHOTO_HEIGHT + 58), UDim2.new(1, -RIGHT, 0, 66))
	local buy = PostKit.button(root, "Buy", "", UDim2.new(1, 0, 1, -8), UDim2.fromOffset(220, 54), colors.green)
	buy.AnchorPoint = Vector2.new(1, 1)
	ShopParts.onBuy(buy, function()
		return selected.item
	end)
	local take = PostKit.button(root, "Take", "", UDim2.new(1, 0, 1, -8), UDim2.fromOffset(220, 54), colors.red)
	take.AnchorPoint = Vector2.new(1, 1)
	take.Activated:Connect(function()
		Remotes.get("SetPet"):FireServer(if ShopUtil.goods(player).pet == selected.id then "" else selected.id)
	end)

	for index, pet in Pets.list do
		local card = PostKit.card(list, pet.id, UDim2.new(), UDim2.new(1, 0, 0, ROW_HEIGHT))
		card.LayoutOrder = index
		for swatch, color in pet.colors do
			UiKit.frame(card, `Swatch{swatch}`, color, UDim2.fromOffset(12 + (swatch - 1) * 20, 20), UDim2.fromOffset(20, 32))
		end
		local name = PostKit.text(card, "Name", pet.displayName, 21, colors.ink, true)
		name.Position = UDim2.fromOffset(66, 21)
		name.Size = UDim2.new(1, -190, 0, 30)
		local status = PostKit.text(card, "Status", "", 16, colors.inkMuted)
		status.TextXAlignment = Enum.TextXAlignment.Right
		status.Position = UDim2.new(1, -122, 0, 21)
		status.Size = UDim2.fromOffset(108, 30)
		card.Activated:Connect(function()
			selected = pet
			refresh()
		end)
		rows[pet.id] = { card = card, status = status }
	end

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
				PostKit.sway(photo)
			else
				figure.model:Destroy()
			end
		end)
	end

	function refresh()
		local goods = ShopUtil.goods(player)
		for _, pet in Pets.list do
			local row = rows[pet.id]
			local mine = ShopUtil.hasPet(pet.id, goods)
			local item = Shop.byId[pet.item or ""]
			row.card.Visible = item ~= nil or mine -- one from a pack you do not have is not here
			row.status.Text = if goods.pet == pet.id then "Gaat mee" elseif mine then "Van jou" elseif item then ShopPrices.text(item) else ""
			row.status.TextColor3 = if goods.pet == pet.id then colors.red elseif mine then colors.green else colors.inkMuted
			PostKit.choose(row.card, pet == selected)
		end
		show(selected)
		title.Text = selected.displayName
		text.Text = selected.text .. " Gaat overal met je mee, ook in een potje. Alleen voor de sier."
		local mine = ShopUtil.hasPet(selected.id, goods)
		buy.Visible = not mine
		take.Visible = mine
		if mine then
			take.Text = if goods.pet == selected.id then "Thuis laten" else "Meenemen"
		elseif selected.item then
			ShopParts.setBuy(buy, Shop.byId[selected.item], false)
		end
	end
	return { root = root, refresh = refresh }
end

return ShopPetPage
