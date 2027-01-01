--!strict
-- Page "Skins" of the Robux shop: on the shelves all skins for sale, those from passes and the ones you
-- have from a pack. On the panel you see the chosen one on every weapon; put it on one weapon or on all.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local ShopUtil = require(ReplicatedStorage.Shared.ShopUtil)
local Skins = require(ReplicatedStorage.Shared.Config.Skins)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local WeaponModels = require(ReplicatedStorage.Shared.WeaponModels)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local WeaponUtil = require(ReplicatedStorage.Shared.WeaponUtil)
local ShopParts = require(script.Parent.ShopParts)
local ShopShelves = require(script.Parent.ShopShelves)

local colors = Theme.post.colors
local VIEW_HEIGHT = 210
local WIDTH = ShopParts.RIGHT - ShopParts.SHELVES
local FEW = 8 -- up to this many on two shelves, more on three

local player = Players.LocalPlayer

local ShopSkinPage = {}

function ShopSkinPage.new(board: Frame): (ShopParts.Page, (itemId: string) -> ())
	local root = ShopParts.page(board, "SkinPage")
	local stage = ShopParts.stage(root, 322, 66)
	local photo = ShopParts.weaponView(stage.panel, UDim2.fromOffset(16, 56), UDim2.new(1, -32, 0, VIEW_HEIGHT))
	local weaponIds = WeaponUtil.ordered()
	local weaponIndex = 1
	local selected = Skins.list[1]
	local refresh: () -> ()

	local y = 56 + VIEW_HEIGHT + 6
	local weaponName = PostKit.text(stage.panel, "WeaponName", "", 19, colors.cream, true)
	weaponName.TextXAlignment = Enum.TextXAlignment.Center
	weaponName.Position = UDim2.fromOffset(84, y)
	weaponName.Size = UDim2.new(1, -168, 0, 38)
	PostKit.outline(weaponName)
	for name, step in { Previous = -1, Next = 1 } :: { [string]: number } do
		local arrow = PostKit.button(stage.panel, name, if step < 0 then "<" else ">", if step < 0 then UDim2.fromOffset(28, y) else UDim2.new(1, -76, 0, y), UDim2.fromOffset(48, 38))
		arrow.Activated:Connect(function()
			weaponIndex = (weaponIndex - 1 + step) % #weaponIds + 1
			refresh()
		end)
	end
	ShopParts.onBuy(stage.buy, function()
		return selected.item or selected.pass
	end)
	local half = UDim2.new(0.5, -29, 0, 46)
	local all = PostKit.button(stage.panel, "WearAll", "", UDim2.new(0, 24, 1, -18), half, colors.red)
	all.AnchorPoint = Vector2.new(0, 1)
	local one = PostKit.button(stage.panel, "WearOne", "", UDim2.new(1, -24, 1, -18), half)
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
	local function has(skin: Skins.Skin): boolean
		return ShopUtil.canWear(skin.id, ShopUtil.goods(player), function(passId: string)
			return ShopUtil.hasPass(player, passId)
		end)
	end

	local function pick(id: string)
		selected = Skins.byId[id]
		refresh()
	end
	local shelves = ShopShelves.new(root, ShopParts.SHELVES, WIDTH, pick)
	for _, skin in Skins.list do
		local cell = shelves.add(skin.id, skin.displayName, if skin.pass then skin.pass else `Skin{skin.id}`)
		cell.buy.Activated:Connect(function()
			if not cell.buy.Active then
				return
			elseif has(skin) then
				pick(skin.id) -- put it on with the buttons on the panel
			else
				ShopParts.buy((skin.item or skin.pass) :: string)
			end
		end)
	end

	function refresh()
		local collection = AttachmentUtil.forPlayer(player)
		local shown: { string } = {}
		for _, skin in Skins.list do
			local item = Shop.byId[skin.item or skin.pass or ""]
			local mine = has(skin)
			if item or mine then -- a skin of a pack you do not have is not here
				table.insert(shown, skin.id)
			end
			local worn = false
			for _, skinId in collection.skins do
				worn = worn or skinId == skin.id
			end
			local button = shelves.cells[skin.id].buy
			if mine then
				ShopParts.setChoice(button, if worn then "In gebruik" else "Van jou", true, worn)
			elseif item then
				ShopParts.setBuy(button, item, false)
			end
		end
		if #shown > FEW then
			shelves.layout(shown, 5, 3)
		else
			shelves.layout(shown, 4, 2)
		end
		shelves.choose(selected.id)
		local weaponId = weaponIds[weaponIndex]
		weaponName.Text = Weapons[weaponId].displayName
		photo.show(weaponId, collection.tiers[weaponId], AttachmentUtil.onWeapon(collection, weaponId), selected.id)
		stage.title.Text = `Skin {selected.displayName}`
		stage.text.Text = selected.text .. (if selected.pass then " Hoort bij de VIP-pas." else " Voor al je wapens, ook die je later vindt.")
		local mine = has(selected)
		stage.buy.Visible = not mine
		all.Visible = mine
		one.Visible = mine
		if mine then
			all.Text = if wornOnAll(selected.id) then "Overal afhalen" else "Op alle wapens"
			one.Text = if collection.skins[weaponId] == selected.id then "Hier afhalen" else "Alleen op deze"
		else
			ShopParts.setBuy(stage.buy, Shop.byId[(selected.item or selected.pass) :: string], false)
		end
	end
	task.spawn(function() -- so none of them shows up black
		for _, skin in Skins.list do
			WeaponModels.loadSkin(skin.id)
		end
	end)
	return { root = root, refresh = refresh }, function(itemId: string)
		for _, skin in Skins.list do
			if skin.item == itemId then
				selected = skin
			end
		end
	end
end

return ShopSkinPage
