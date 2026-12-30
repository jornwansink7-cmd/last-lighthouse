--!strict
-- Page "Skins" of the Robux shop: all skins for sale, those from passes and the ones you have from a
-- pack. Look at one on every weapon, buy it, and put it on one weapon or on all of them.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local ShopUtil = require(ReplicatedStorage.Shared.ShopUtil)
local Skins = require(ReplicatedStorage.Shared.Config.Skins)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local WeaponUtil = require(ReplicatedStorage.Shared.WeaponUtil)
local WeaponModels = require(ReplicatedStorage.Shared.WeaponModels)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local ShopPrices = require(script.Parent.Common.ShopPrices)
local ShopParts = require(script.Parent.ShopParts)

local colors = Theme.post.colors
local LIST_WIDTH = 370
local RIGHT = LIST_WIDTH + 24
local ROW_HEIGHT = 62
local PHOTO_HEIGHT = 270
local BUTTON_HEIGHT = 54

local player = Players.LocalPlayer

local ShopSkinPage = {}

type Row = { card: TextButton, status: TextLabel }

function ShopSkinPage.new(parent: Frame, top: number, edge: number): ShopParts.Page
	local root = ShopParts.page(parent, "SkinPage", top, edge)
	local list = PostKit.list(root, "List", UDim2.fromOffset(-4, 4), UDim2.new(0, LIST_WIDTH, 1, -8))
	local photo = ShopParts.weaponPhoto(root, UDim2.fromOffset(RIGHT, 10), UDim2.new(1, -RIGHT, 0, PHOTO_HEIGHT))
	local weaponIds = WeaponUtil.ordered()
	local weaponIndex = 1
	local selected = Skins.list[1]
	local rows: { [string]: Row } = {}
	local refresh: () -> ()

	local y = PHOTO_HEIGHT + 22
	local weaponName = PostKit.text(root, "Weapon", "", 19, colors.ink, true)
	weaponName.TextXAlignment = Enum.TextXAlignment.Center
	weaponName.Position = UDim2.fromOffset(RIGHT + 56, y)
	weaponName.Size = UDim2.new(1, -RIGHT - 112, 0, 40)
	for name, step in { Previous = -1, Next = 1 } :: { [string]: number } do
		local arrow = PostKit.button(root, name, if step < 0 then "<" else ">", if step < 0 then UDim2.fromOffset(RIGHT, y) else UDim2.new(1, -48, 0, y), UDim2.fromOffset(48, 40))
		arrow.Activated:Connect(function()
			weaponIndex = (weaponIndex - 1 + step) % #weaponIds + 1
			refresh()
		end)
	end
	local title = PostKit.text(root, "Title", "", 28, colors.red, true)
	title.Position = UDim2.fromOffset(RIGHT, y + 50)
	title.Size = UDim2.new(1, -RIGHT, 0, 34)
	local text = PostKit.paragraph(root, "Info", 17, colors.ink, UDim2.fromOffset(RIGHT, y + 86), UDim2.new(1, -RIGHT, 0, 44))
	local buy = PostKit.button(root, "Buy", "", UDim2.new(1, 0, 1, -8), UDim2.fromOffset(200, BUTTON_HEIGHT), colors.green)
	buy.AnchorPoint = Vector2.new(1, 1)
	ShopParts.onBuy(buy, function()
		return selected.item or selected.pass
	end)
	local half = UDim2.new(0.5, -RIGHT / 2 - 5, 0, BUTTON_HEIGHT)
	local all = PostKit.button(root, "WearAll", "", UDim2.new(0, RIGHT, 1, -8), half, colors.red)
	all.AnchorPoint = Vector2.new(0, 1)
	local one = PostKit.button(root, "WearOne", "", UDim2.new(1, 0, 1, -8), half)
	one.AnchorPoint = Vector2.new(1, 1)
	all.TextSize, one.TextSize = 18, 18

	local function wornOnAll(skinId: string): boolean
		local skins = AttachmentUtil.forPlayer(player).skins
		for _, weaponId in weaponIds do
			if skins[weaponId] ~= skinId then
				return false
			end
		end
		return true
	end
	all.Activated:Connect(function()
		Remotes.get("SetSkin"):FireServer("All", if wornOnAll(selected.id) then "" else selected.id)
	end)
	one.Activated:Connect(function()
		local weaponId = weaponIds[weaponIndex]
		local worn = AttachmentUtil.forPlayer(player).skins[weaponId] == selected.id
		Remotes.get("SetSkin"):FireServer(weaponId, if worn then "" else selected.id)
	end)

	for index, skin in Skins.list do
		local card = PostKit.card(list, skin.id, UDim2.new(), UDim2.new(1, 0, 0, ROW_HEIGHT))
		card.LayoutOrder = index
		for swatch, color in skin.swatch do
			UiKit.frame(card, `Swatch{swatch}`, color, UDim2.fromOffset(12 + (swatch - 1) * 24, 14), UDim2.fromOffset(24, 32))
		end
		local name = PostKit.text(card, "Name", skin.displayName, 21, colors.ink, true)
		name.Position = UDim2.fromOffset(98, 15)
		name.Size = UDim2.new(1, -230, 0, 30)
		local status = PostKit.text(card, "Status", "", 16, colors.inkMuted)
		status.TextXAlignment = Enum.TextXAlignment.Right
		status.Position = UDim2.new(1, -142, 0, 15)
		status.Size = UDim2.fromOffset(128, 30)
		card.Activated:Connect(function()
			selected = skin
			refresh()
		end)
		rows[skin.id] = { card = card, status = status }
	end

	function refresh()
		local goods = ShopUtil.goods(player)
		local collection = AttachmentUtil.forPlayer(player)
		local function has(skin: Skins.Skin): boolean
			return ShopUtil.canWear(skin.id, goods, function(passId: string)
				return ShopUtil.hasPass(player, passId)
			end)
		end
		for _, skin in Skins.list do
			local row = rows[skin.id]
			local worn = false
			for _, skinId in collection.skins do
				worn = worn or skinId == skin.id
			end
			local item = Shop.byId[skin.item or skin.pass or ""]
			row.card.Visible = item ~= nil or has(skin) -- a skin of a pack you do not have is not here
			row.status.Text = if worn then "In gebruik" elseif has(skin) then "Van jou" elseif item then `{if skin.pass then "VIP  ·  " else ""}{ShopPrices.text(item)}` else ""
			row.status.TextColor3 = if worn then colors.red elseif has(skin) then colors.green else colors.inkMuted
			PostKit.choose(row.card, skin == selected)
		end
		local weaponId = weaponIds[weaponIndex]
		weaponName.Text = Weapons[weaponId].displayName
		photo.show(weaponId, collection.tiers[weaponId], AttachmentUtil.onWeapon(collection, weaponId), selected.id)
		title.Text = selected.displayName
		text.Text = selected.text .. (if selected.pass then " Hoort bij de VIP-pas." else " Voor al je wapens, ook die je later vindt.")
		local mine = has(selected)
		buy.Visible = not mine
		all.Visible = mine
		one.Visible = mine
		if mine then
			all.Text = if wornOnAll(selected.id) then "Overal afhalen" else "Op alle wapens"
			one.Text = if collection.skins[weaponId] == selected.id then "Hier afhalen" else "Alleen op dit wapen"
		else
			ShopParts.setBuy(buy, Shop.byId[(selected.item or selected.pass) :: string], false)
		end
	end
	task.spawn(function() -- so none of them shows up black
		for _, skin in Skins.list do
			WeaponModels.loadSkin(skin.id)
		end
	end)
	return { root = root, refresh = refresh }
end

return ShopSkinPage
