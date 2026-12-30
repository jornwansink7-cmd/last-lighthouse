--!strict
-- Page "Pakket" of the Robux shop: the one weapon pack for your number of upgrades (Config/ShopPacks),
-- with everything that is in it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local Pets = require(ReplicatedStorage.Shared.Config.Pets)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local ShopPacks = require(ReplicatedStorage.Shared.Config.ShopPacks)
local ShopUtil = require(ReplicatedStorage.Shared.ShopUtil)
local Skins = require(ReplicatedStorage.Shared.Config.Skins)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local WeaponTiers = require(ReplicatedStorage.Shared.Config.WeaponTiers)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local ShopParts = require(script.Parent.ShopParts)

local colors = Theme.post.colors
local PHOTO_WIDTH = 440
local RIGHT = PHOTO_WIDTH + 24
local ROW_TOP, ROW_HEIGHT = 76, 74

local player = Players.LocalPlayer

local ShopPackPage = {}

local function rangeText(index: number): string
	local first = (index - 1) * ShopPacks.upgradesPerPack
	local last = math.min(first + ShopPacks.upgradesPerPack - 1, #Upgrades.list)
	return if first >= last then `{#Upgrades.list} upgrades` else `{first} of {last} upgrades`
end

function ShopPackPage.new(parent: Frame, top: number, edge: number): ShopParts.Page
	local root = ShopParts.page(parent, "PackPage", top, edge)
	local photo = ShopParts.weaponPhoto(root, UDim2.fromOffset(0, 10), UDim2.fromOffset(PHOTO_WIDTH, 330))
	local note = PostKit.paragraph(root, "Note", 17, colors.inkMuted, UDim2.fromOffset(4, 354), UDim2.fromOffset(PHOTO_WIDTH - 8, 110))
	local title = PostKit.text(root, "Title", "", 34, colors.red, true)
	title.Position = UDim2.fromOffset(RIGHT, 6)
	title.Size = UDim2.new(1, -RIGHT, 0, 40)
	local range = PostKit.text(root, "Range", "", 17, colors.inkMuted)
	range.Position = UDim2.fromOffset(RIGHT, 46)
	range.Size = UDim2.new(1, -RIGHT, 0, 24)
	local rows = Instance.new("Frame")
	rows.Name = "Rows"
	rows.BackgroundTransparency = 1
	rows.Position = UDim2.fromOffset(RIGHT, ROW_TOP)
	rows.Size = UDim2.new(1, -RIGHT, 1, -ROW_TOP)
	rows.Parent = root
	local current: ShopPacks.Pack = ShopPacks.list[1]
	local buy = PostKit.button(root, "Buy", "", UDim2.new(1, 0, 1, -8), UDim2.fromOffset(220, 58), colors.green)
	buy.AnchorPoint = Vector2.new(1, 1)
	ShopParts.onBuy(buy, function()
		return current.id
	end)

	local function row(index: number, name: string, text: string, tierId: string?, color: Color3)
		local card = PostKit.tile(rows, `Row{index}`, UDim2.fromOffset(0, (index - 1) * (ROW_HEIGHT + 8)), UDim2.new(1, 0, 0, ROW_HEIGHT))
		PostKit.stripe(card, color, 8)
		if tierId then
			PostKit.tierBadge(card, tierId, WeaponTiers.list[tierId].color, UDim2.new(1, -64, 0, 8), UDim2.fromOffset(50, 25))
		end
		local label = PostKit.text(card, "Name", name, 22, colors.ink, true)
		label.Position = UDim2.fromOffset(20, 8)
		label.Size = UDim2.new(1, -94, 0, 28)
		local info = PostKit.paragraph(card, "Info", 16, colors.inkMuted, UDim2.fromOffset(20, 36), UDim2.new(1, -34, 0, 38))
		info.Text = text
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
		title.Text = item.displayName
		range.Text = `Pakket {index} van {#ShopPacks.list}  ·  bij {rangeText(index)}`
		photo.show(pack.weapon, pack.tier, { [pack.slot] = attachment }, pack.skin)

		PostKit.clear(rows)
		local count = 0
		local function add(name: string, text: string, tierId: string?, color: Color3)
			count += 1
			row(count, name, text, tierId, color)
		end
		local weaponName = Weapons[pack.weapon].displayName
		if owned or offer.weapon then
			add(weaponName, Weapons[pack.weapon].description, pack.tier, WeaponTiers.list[pack.tier].color)
		elseif offer.extraSkin then
			local skin = Skins.byId[offer.extraSkin]
			add(`Skin {skin.displayName}`, `In plaats van {weaponName} {pack.tier}: dat wapen heb je al even goed of beter.`, nil, skin.swatch[1])
		end
		add(AttachmentUtil.title(attachment), `{AttachmentUtil.describe(attachment)}. Blijft altijd van jou: niet te ontmantelen of te verloten.`, attachment.tier, AttachmentUtil.color(attachment))
		if pack.skin then
			local skin = Skins.byId[pack.skin]
			add(`Skin {skin.displayName}`, `{skin.text} Voor al je wapens, alleen uit dit pakket.`, nil, skin.swatch[1])
		end
		if pack.pet then
			local pet = Pets.byId[pack.pet]
			add(`Huisdier {pet.displayName}`, "Gaat overal met je mee. Alleen uit dit pakket.", nil, pet.colors[1])
		end

		local nextPack = ShopPacks.list[index + 1]
		local lines = { "Alles ligt vast: wat je hier ziet is precies wat je krijgt. Elk pakket koop je een keer." }
		if nextPack then
			table.insert(lines, `Bij {rangeText(index + 1)} ligt hier {Shop.byId[nextPack.id].displayName}.`)
		end
		if not owned and not offer.weapon and not offer.extraSkin then
			table.insert(lines, "Je hebt dit wapen en alle skins al, dus dit pakket verkopen we je niet.")
		end
		note.Text = table.concat(lines, "\n")
		ShopParts.setBuy(buy, item, owned, not ShopUtil.canBuyOnce(item, goods, ShopParts.upgrades(), collection.tiers))
	end
	return { root = root, refresh = refresh }
end

return ShopPackPage
