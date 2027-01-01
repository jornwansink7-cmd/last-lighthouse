--!strict
-- What the pages of the Robux shop share (ShopMenuController): where things are, the state of a buy
-- button, the purple panel for the chosen thing and a weapon in 3D.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local ModelWindow = require(ReplicatedStorage.Shared.ModelWindow)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SceneKit = require(ReplicatedStorage.Shared.SceneKit)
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
export type WeaponView = {
	view: ViewportFrame,
	show: (weaponId: string, tierId: string?, worn: { [string]: AttachmentUtil.Attachment }, skinId: string?) -> (),
}
export type Stage = { panel: Frame, title: TextLabel, text: TextLabel, buy: TextButton }

local ShopParts = {
	-- On the board of the menu (UiTheme.post.sceneSize): the panel on the left, the shelves next to it
	TOP = 124,
	HEIGHT = 466,
	LEFT = 34,
	STAGE_WIDTH = 440,
	SHELVES = 496,
	RIGHT = 1206,
}

local priceIcons: { [TextButton]: (isPrice: boolean) -> () } = setmetatable({}, { __mode = "k" }) :: any

-- A page as large as the whole board.
function ShopParts.page(board: Frame, name: string): Frame
	local page = Instance.new("Frame")
	page.Name = name
	page.BackgroundTransparency = 1
	page.Size = UDim2.fromScale(1, 1)
	page.Visible = false
	page.Parent = board
	return page
end

-- "Van jou", the price, or "Binnenkort". `blocked`: cannot be bought now.
function ShopParts.setBuy(button: TextButton, item: Shop.Item, owned: boolean, blocked: boolean?)
	local isPrice = not owned and ShopUtil.isForSale(item)
	button.Text = if owned then "Van jou" elseif isPrice then ShopPrices.amount(item) else "Binnenkort"
	local setIcon = priceIcons[button]
	if not setIcon then
		setIcon = SceneKit.priceIcon(button)
		priceIcons[button] = setIcon
	end
	setIcon(isPrice)
	PostKit.setEnabled(button, not owned and not blocked and ShopUtil.isForSale(item), colors.green)
end

-- The same button for something you have: no price on it.
function ShopParts.setChoice(button: TextButton, text: string, enabled: boolean, chosen: boolean)
	local setIcon = priceIcons[button]
	if setIcon then
		setIcon(false)
	end
	button.Text = text
	PostKit.setEnabled(button, enabled, if chosen then colors.red else colors.enamel)
end

function ShopParts.buy(itemId: string)
	Remotes.get("BuyShopItem"):FireServer(itemId)
end

function ShopParts.onBuy(button: TextButton, itemId: () -> string?)
	button.Activated:Connect(function()
		local id = itemId()
		if button.Active and id then
			ShopParts.buy(id)
		end
	end)
end

-- The name on a price tag: without "Huisdier" or "Grote" in front.
function ShopParts.shortName(item: Shop.Item): string
	local name = item.displayName:gsub("^Huisdier ", "")
	if item.potion then
		name = name:gsub("^Grote ", "")
	end
	return name:sub(1, 1):upper() .. name:sub(2)
end

function ShopParts.upgrades(): number
	local value = Players.LocalPlayer:GetAttribute("UpgradesBought")
	return if typeof(value) == "number" then value else 0
end

-- The panel on the left: a title, room for what you look at, a few lines from `textTop` and a big button.
function ShopParts.stage(parent: Frame, textTop: number, textHeight: number): Stage
	local panel = SceneKit.stage(parent, "Stage", UDim2.fromOffset(ShopParts.LEFT, ShopParts.TOP), UDim2.fromOffset(ShopParts.STAGE_WIDTH, ShopParts.HEIGHT))
	local title = PostKit.text(panel, "Title", "", 32, colors.goldText, true)
	title.TextXAlignment = Enum.TextXAlignment.Center
	title.Position = UDim2.fromOffset(12, 12)
	title.Size = UDim2.new(1, -24, 0, 40)
	PostKit.outline(title)
	local text = PostKit.paragraph(panel, "Info", 17, colors.cream, UDim2.fromOffset(24, textTop), UDim2.new(1, -48, 0, textHeight))
	text.TextXAlignment = Enum.TextXAlignment.Center
	PostKit.outline(text)
	local buy = PostKit.button(panel, "Buy", "", UDim2.new(0.5, 0, 1, -18), UDim2.fromOffset(260, 46), colors.green)
	buy.AnchorPoint = Vector2.new(0.5, 1)
	buy.TextSize = 25
	return { panel = panel, title = title, text = text, buy = buy }
end

function ShopParts.weaponView(parent: Instance, position: UDim2, size: UDim2): WeaponView
	local view = ModelWindow.new(parent, "Weapon")
	view.Position = position
	view.Size = size
	view.ZIndex = 2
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
			PostKit.sway(view)
		end
		if not loaded then
			task.spawn(function()
				if WeaponModels.load(weaponId, Viewmodel.loadTimeout) and wanted == mine then
					show(weaponId, tierId, worn, skinId)
				end
			end)
		end
	end
	return { view = view, show = show }
end

return ShopParts
