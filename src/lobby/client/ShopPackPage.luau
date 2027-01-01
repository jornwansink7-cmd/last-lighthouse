--!strict
-- Page "Pakketten" of the Robux shop: on the panel the one weapon pack for your number of upgrades
-- (Config/ShopPacks) with everything that is in it, on the shelves a few other things (Shop.highlights).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local Pets = require(ReplicatedStorage.Shared.Config.Pets)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local SceneKit = require(ReplicatedStorage.Shared.SceneKit)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local ShopPacks = require(ReplicatedStorage.Shared.Config.ShopPacks)
local ShopUtil = require(ReplicatedStorage.Shared.ShopUtil)
local Skins = require(ReplicatedStorage.Shared.Config.Skins)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local WeaponTiers = require(ReplicatedStorage.Shared.Config.WeaponTiers)
local ShopParts = require(script.Parent.ShopParts)
local ShopShelves = require(script.Parent.ShopShelves)

local colors = Theme.post.colors
local VIEW_TOP, VIEW_HEIGHT = 74, 160
local CARD = Vector2.new(198, 62)
local CARDS_TOP, CARD_GAP = 240, 8
local ON_SHELVES = 8

local player = Players.LocalPlayer

local ShopPackPage = {}

local function rangeText(index: number): string
	local first = (index - 1) * ShopPacks.upgradesPerPack
	local last = math.min(first + ShopPacks.upgradesPerPack - 1, #Upgrades.list)
	return if first >= last then `{#Upgrades.list} upgrades` else `{first} of {last} upgrades`
end

-- `goTo`: shows a thing from the shelves on its own page.
function ShopPackPage.new(board: Frame, goTo: (item: Shop.Item) -> ()): ShopParts.Page
	local root = ShopParts.page(board, "PackPage")
	local stage = ShopParts.stage(root, 377, 38)
	stage.text.TextSize = 14
	local range = PostKit.text(stage.panel, "Range", "", 15, colors.cream)
	range.TextXAlignment = Enum.TextXAlignment.Center
	range.Position = UDim2.fromOffset(0, 50)
	range.Size = UDim2.new(1, 0, 0, 20)
	local weapon = ShopParts.weaponView(stage.panel, UDim2.fromOffset(20, VIEW_TOP), UDim2.new(1, -40, 0, VIEW_HEIGHT))
	local pet = SceneKit.picture(stage.panel, "PetOwl", UDim2.new(1, -112, 0, VIEW_TOP + VIEW_HEIGHT - 84), UDim2.fromOffset(92, 92))
	pet.ZIndex = 3
	local cards = Instance.new("Frame")
	cards.Name = "Contents"
	cards.BackgroundTransparency = 1
	cards.Size = UDim2.fromScale(1, 1)
	cards.ZIndex = 2
	cards.Parent = stage.panel
	local current: ShopPacks.Pack = ShopPacks.list[1]
	ShopParts.onBuy(stage.buy, function()
		return current.id
	end)

	local shelves = ShopShelves.new(root, ShopParts.SHELVES, ShopParts.RIGHT - ShopParts.SHELVES, function(id: string)
		goTo(Shop.byId[id])
	end)
	for _, id in Shop.highlights do
		local cell = shelves.add(id, ShopParts.shortName(Shop.byId[id]), id)
		ShopParts.onBuy(cell.buy, function()
			return id
		end)
	end

	type Content = { name: string, text: string, tierId: string?, color: Color3 }
	local function drawContents(list: { Content })
		PostKit.clear(cards)
		for index, content in list do
			local column, row = (index - 1) % 2, (index - 1) // 2
			-- The last one of an odd number lies in the middle.
			local x = if index == #list and column == 0 then (ShopParts.STAGE_WIDTH - CARD.X) / 2 else 18 + column * (CARD.X + CARD_GAP)
			local y = CARDS_TOP + row * (CARD.Y + CARD_GAP)
			local card = PostKit.tile(cards, `Content{index}`, UDim2.fromOffset(x, y), UDim2.fromOffset(CARD.X, CARD.Y))
			PostKit.stripe(card, content.color, 6)
			local badge = if content.tierId then 44 else 0
			if content.tierId then
				PostKit.tierBadge(card, content.tierId, WeaponTiers.list[content.tierId].color, UDim2.new(1, -46, 0, 5), UDim2.fromOffset(40, 20))
			end
			local label = PostKit.text(card, "Name", content.name, 16, colors.ink)
			label.TextTruncate = Enum.TextTruncate.AtEnd
			label.Position = UDim2.fromOffset(14, 5)
			label.Size = UDim2.new(1, -20 - badge, 0, 21)
			PostKit.paragraph(card, "Info", 13, colors.inkMuted, UDim2.fromOffset(14, 27), UDim2.new(1, -20, 0, 32)).Text = content.text
		end
	end

	local function refresh()
		local goods = ShopUtil.goods(player)
		local collection = AttachmentUtil.forPlayer(player)
		local pack, index = ShopUtil.currentPack(ShopParts.upgrades())
		current = pack
		local item = Shop.byId[pack.id]
		local owned = ShopUtil.ownsItem(item, goods)
		local offer = ShopUtil.packOffer(pack, collection.tiers, goods)
		local attachment = ShopUtil.packAttachment(pack)
		stage.title.Text = item.displayName
		range.Text = `Pakket {index} van {#ShopPacks.list}  ·  bij {rangeText(index)}`
		weapon.show(pack.weapon, pack.tier, { [pack.slot] = attachment }, pack.skin)
		pet.Visible = pack.pet ~= nil
		if pack.pet then
			SceneKit.setPicture(pet, `Pet{pack.pet}`)
		end

		local contents: { Content } = {}
		local weaponName = Weapons[pack.weapon].displayName
		if owned or offer.weapon then
			table.insert(contents, { name = weaponName, text = "Een wapen dat meteen klaarligt.", tierId = pack.tier, color = WeaponTiers.list[pack.tier].color })
		elseif offer.extraSkin then
			local skin = Skins.byId[offer.extraSkin]
			table.insert(contents, { name = `Skin {skin.displayName}`, text = `In plaats van {weaponName} {pack.tier}: die heb je al.`, color = skin.swatch[1] })
		end
		table.insert(contents, { name = AttachmentUtil.title(attachment), text = AttachmentUtil.describe(attachment), tierId = attachment.tier, color = AttachmentUtil.color(attachment) })
		if pack.skin then
			local skin = Skins.byId[pack.skin]
			table.insert(contents, { name = `Skin {skin.displayName}`, text = "Voor al je wapens, alleen uit dit pakket.", color = skin.swatch[1] })
		end
		if pack.pet then
			local animal = Pets.byId[pack.pet]
			table.insert(contents, { name = animal.displayName, text = "Een huisdier dat overal met je meegaat.", color = animal.colors[1] })
		end
		drawContents(contents)

		local nextPack = ShopPacks.list[index + 1]
		if not owned and not offer.weapon and not offer.extraSkin then
			stage.text.Text = "Je hebt dit wapen en alle skins al, dus dit pakket verkopen we je niet."
		else
			stage.text.Text = "Je krijgt precies wat je ziet, en het blijft altijd van jou."
				.. (if nextPack then ` Bij {rangeText(index + 1)} ligt hier {Shop.byId[nextPack.id].displayName}.` else "")
		end
		ShopParts.setBuy(stage.buy, item, owned, not ShopUtil.canBuyOnce(item, goods, ShopParts.upgrades(), collection.tiers))

		local shown: { string } = {}
		for _, id in Shop.highlights do
			local other = Shop.byId[id]
			if #shown < ON_SHELVES and ShopUtil.isAllowed(player, other) then
				table.insert(shown, id)
				local has = if other.kind == "Pass" then ShopUtil.hasPass(player, id) else ShopUtil.ownsItem(other, goods)
				ShopParts.setBuy(shelves.cells[id].buy, other, has)
			end
		end
		shelves.layout(shown, ON_SHELVES / 2, 2)
	end
	return { root = root, refresh = refresh }
end

return ShopPackPage
