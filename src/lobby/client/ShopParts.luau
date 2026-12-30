--!strict
-- What the pages of the Robux shop share (ShopMenuController): the state of a buy button and the weapon
-- in 3D on a photo.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local ModelWindow = require(ReplicatedStorage.Shared.ModelWindow)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local ShopUtil = require(ReplicatedStorage.Shared.ShopUtil)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local Viewmodel = require(ReplicatedStorage.Shared.Config.Viewmodel)
local WeaponModels = require(ReplicatedStorage.Shared.WeaponModels)
local ShopPrices = require(script.Parent.Common.ShopPrices)

local colors = Theme.post.colors
local SIDE = math.rad(90) -- weapons are seen from the side, muzzle to the right
local VIEW_HEIGHT = 0.3

export type Page = { root: Frame, refresh: () -> () }
export type WeaponPhoto = {
	photo: Frame,
	show: (weaponId: string, tierId: string?, worn: { [string]: AttachmentUtil.Attachment }, skinId: string?) -> (),
}

local ShopParts = {}

function ShopParts.page(parent: Frame, name: string, top: number, edge: number): Frame
	local page = Instance.new("Frame")
	page.Name = name
	page.BackgroundTransparency = 1
	page.Position = UDim2.fromOffset(edge, top)
	page.Size = UDim2.new(1, -edge * 2, 1, -top - 44) -- the line at the bottom of the menu
	page.Parent = parent
	return page
end

-- "Van jou", the price, or "Binnenkort". `blocked`: cannot be bought now.
function ShopParts.setBuy(button: TextButton, item: Shop.Item, owned: boolean, blocked: boolean?)
	button.Text = if owned then "Van jou" elseif ShopUtil.isForSale(item) then ShopPrices.text(item) else "Binnenkort"
	PostKit.setEnabled(button, not owned and not blocked and ShopUtil.isForSale(item), colors.green)
end

function ShopParts.onBuy(button: TextButton, itemId: () -> string?)
	button.Activated:Connect(function()
		local id = itemId()
		if button.Active and id then
			Remotes.get("BuyShopItem"):FireServer(id)
		end
	end)
end

function ShopParts.upgrades(): number
	local value = Players.LocalPlayer:GetAttribute("UpgradesBought")
	return if typeof(value) == "number" then value else 0
end

function ShopParts.weaponPhoto(parent: Frame, position: UDim2, size: UDim2): WeaponPhoto
	local photo, window = PostKit.photo(parent, "Photo", position, size)
	local view = ModelWindow.new(window, "Weapon")
	view.Size = UDim2.fromScale(1, 1)
	local shown = ""
	local wanted = ""
	local function show(weaponId: string, tierId: string?, worn: { [string]: AttachmentUtil.Attachment }, skinId: string?)
		local slots: { string } = {}
		for slotId in worn do
			table.insert(slots, slotId)
		end
		table.sort(slots)
		local loaded = WeaponModels.isLoaded(weaponId)
		wanted = `{weaponId}:{tierId}:{skinId}:{table.concat(slots, ",")}`
		local mine = wanted
		if shown ~= `{wanted}:{loaded}` then
			shown = `{wanted}:{loaded}`
			ModelWindow.show(view, ModelWindow.fromPieces(WeaponModels.build(weaponId, tierId, worn, skinId)), SIDE, VIEW_HEIGHT)
			PostKit.sway(photo)
		end
		if not loaded then
			task.spawn(function()
				if WeaponModels.load(weaponId, Viewmodel.loadTimeout) and wanted == mine then
					show(weaponId, tierId, worn, skinId)
				end
			end)
		end
	end
	return { photo = photo, show = show }
end

return ShopParts
