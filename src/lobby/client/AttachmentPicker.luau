--!strict
-- What the crow's and the wizard's menu share: the list of all your attachments (also those on a
-- weapon, best first), the photo of the chosen one, its name on a sheet and the sheet the outcome
-- lands on.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local GameState = require(ReplicatedStorage.Shared.GameState)
local ModelWindow = require(ReplicatedStorage.Shared.ModelWindow)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local Viewmodel = require(ReplicatedStorage.Shared.Config.Viewmodel)
local WeaponModels = require(ReplicatedStorage.Shared.WeaponModels)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)

type Attachment = AttachmentUtil.Attachment
type Collection = AttachmentUtil.Collection

export type Photo = { show: (attachment: Attachment?) -> () }
export type Outcome = {
	sheet: Frame,
	-- A line with a stripe in `color`; `stamp` (nil: none yet) slaps on the right in `ink` (red).
	show: (title: string, text: string, color: Color3, stamp: string?, ink: Color3?) -> (),
	hide: () -> (),
}

local colors = Theme.post.colors

local ROW_HEIGHT = 66
local TIER_BADGE = Vector2.new(40, 22)
local VIEW_ANGLE, VIEW_HEIGHT = 0.7, 0.35 -- how you look at the attachment
local STAMP_SIZE = Vector2.new(170, 50)

local AttachmentPicker = {}

-- The layout both menus share, in pixels on the work surface.
AttachmentPicker.EDGE = 20
AttachmentPicker.TOP = 104 -- where the list and the photo start
AttachmentPicker.RIGHT = 474 -- left side of the right half
AttachmentPicker.PHOTO = Vector2.new(160, 130)

-- One line of text; too long texts end in "...".
function AttachmentPicker.line(parent: Instance, name: string, text: string, size: number, color: Color3, position: UDim2, area: UDim2): TextLabel
	local label = PostKit.text(parent, name, text, size, color)
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Position = position
	label.Size = area
	return label
end

function AttachmentPicker.scrap(): number
	local value = Players.LocalPlayer:GetAttribute(GameState.PlayerAttributes.Scrap)
	return if typeof(value) == "number" then value else 0
end

-- "op Pistool" or "in je kist", and the weapon it sits on.
function AttachmentPicker.where(collection: Collection, attachment: Attachment): (string, string?)
	local weaponId = AttachmentUtil.equippedOn(collection, attachment.id)
	if weaponId and Weapons[weaponId] then
		return `op {Weapons[weaponId].displayName}`, weaponId
	end
	return "in je kist", nil
end

local function bestFirst(collection: Collection): { Attachment }
	local items = table.clone(collection.items)
	table.sort(items, function(a, b)
		local ra, rb = AttachmentUtil.rarityRank(a.rarity), AttachmentUtil.rarityRank(b.rarity)
		if ra ~= rb then
			return ra > rb
		end
		local ta, tb = AttachmentUtil.tierRank(a), AttachmentUtil.tierRank(b)
		if ta ~= tb then
			return ta > tb
		end
		return a.id < b.id
	end)
	return items
end

-- The list with its title on the left half.
function AttachmentPicker.newList(surface: Frame): ScrollingFrame
	local edge, top = AttachmentPicker.EDGE, AttachmentPicker.TOP
	local title = PostKit.text(surface, "ListTitle", "Je attachments", 20, colors.cream, true)
	title.Position = UDim2.fromOffset(edge, top - 34)
	title.Size = UDim2.fromOffset(300, 30)
	return PostKit.list(surface, "Attachments", UDim2.fromOffset(edge - 4, top - 4), UDim2.new(0, AttachmentPicker.RIGHT - edge - 6, 1, -top - 10))
end

-- `info` gives the second line of a card, `pick` is called with the id of a clicked one.
function AttachmentPicker.fillList(list: ScrollingFrame, collection: Collection, selectedId: string?, info: (Attachment) -> string, pick: (string) -> ())
	PostKit.clear(list)
	local items = bestFirst(collection)
	if #items == 0 then
		local empty = PostKit.paper(list, "Empty", UDim2.new(), UDim2.new(1, 0, 0, 74))
		local label = PostKit.paragraph(empty, "Text", 18, colors.ink, UDim2.fromOffset(14, 12), UDim2.new(1, -28, 1, -20))
		label.Text = "Je hebt nog geen attachments. Win een potje Verdedigen om er een te krijgen."
		return
	end
	for index, attachment in items do
		local card = PostKit.card(list, `Item{attachment.id}`, UDim2.new(), UDim2.new(1, 0, 0, ROW_HEIGHT))
		card.LayoutOrder = index
		PostKit.choose(card, attachment.id == selectedId)
		PostKit.stripe(card, AttachmentUtil.color(attachment), 8)
		PostKit.gem(card, UDim2.new(1, -24, 0, 22), 27, AttachmentUtil.color(attachment))
		PostKit.tierBadge(card, AttachmentUtil.tierOf(attachment), AttachmentUtil.tierColor(attachment), UDim2.fromOffset(18, 9), UDim2.fromOffset(TIER_BADGE.X, TIER_BADGE.Y))
		AttachmentPicker.line(card, "Title", AttachmentUtil.title(attachment), 20, colors.ink, UDim2.fromOffset(26 + TIER_BADGE.X, 6), UDim2.new(1, -72 - TIER_BADGE.X, 0, 28))
		AttachmentPicker.line(card, "Info", info(attachment), 17, colors.inkMuted, UDim2.fromOffset(18, 34), UDim2.new(1, -28, 0, 28))
		card.Activated:Connect(function()
			pick(attachment.id)
		end)
	end
end

-- The photo of the chosen attachment in 3D. The model loads the first time you look at it.
function AttachmentPicker.newPhoto(surface: Frame): Photo
	local size = AttachmentPicker.PHOTO
	local photo, window = PostKit.photo(surface, "Photo", UDim2.fromOffset(AttachmentPicker.RIGHT, AttachmentPicker.TOP), UDim2.fromOffset(size.X, size.Y))
	local view = ModelWindow.new(window, "Attachment")
	view.Size = UDim2.fromScale(1, 1)
	local shown = "" -- id, rarity and tier of what is on it
	local shownId = ""
	local wanted: Attachment? = nil

	local function draw(): boolean
		local attachment = wanted
		local pieces = if attachment then WeaponModels.buildAttachment(attachment.slot, attachment.rarity, AttachmentUtil.tierOf(attachment)) else nil
		view:ClearAllChildren()
		if pieces then
			ModelWindow.show(view, ModelWindow.fromPieces(pieces), VIEW_ANGLE, VIEW_HEIGHT)
		end
		return attachment == nil or pieces ~= nil
	end

	return {
		show = function(attachment: Attachment?)
			local key = if attachment then `{attachment.id}:{attachment.rarity}:{AttachmentUtil.tierOf(attachment)}` else ""
			if key == shown then
				return
			end
			local id = if attachment then attachment.id else ""
			if id ~= shownId then
				PostKit.sway(photo)
			end
			shown, shownId, wanted = key, id, attachment
			if not draw() then
				task.spawn(function()
					-- The attachments load together with a weapon.
					WeaponModels.load("Pistol", Viewmodel.loadTimeout)
					draw()
				end)
			end
		end,
	}
end

-- The sheet next to the photo with the name of the chosen attachment. Returns the function that fills it.
function AttachmentPicker.newNameSheet(surface: Frame): (attachment: Attachment?, title: string, text: string) -> ()
	local left = AttachmentPicker.RIGHT + AttachmentPicker.PHOTO.X + 14
	local sheet = PostKit.paper(surface, "Chosen", UDim2.fromOffset(left, AttachmentPicker.TOP), UDim2.new(1, -left - AttachmentPicker.EDGE, 0, AttachmentPicker.PHOTO.Y))
	local stripe = UiKit.frame(sheet, "Stripe", colors.paperDark, UDim2.new(), UDim2.new(0, 9, 1, 0))
	local title = AttachmentPicker.line(sheet, "Title", "", 22, colors.ink, UDim2.fromOffset(24, 12), UDim2.new(1, -34, 0, 28))
	local text = PostKit.paragraph(sheet, "Text", 18, colors.ink, UDim2.fromOffset(24, 46), UDim2.new(1, -38, 1, -54))
	local gem = PostKit.gem(sheet, UDim2.new(1, -26, 0, 26), 32, colors.paper)
	local badge: TextLabel? = nil
	return function(attachment: Attachment?, name: string, info: string)
		if badge then
			badge:Destroy()
			badge = nil
		end
		title.Text = name
		text.Text = info
		stripe.BackgroundColor3 = if attachment then AttachmentUtil.color(attachment) else colors.paperDark
		gem.Visible = attachment ~= nil
		gem.ImageColor3 = stripe.BackgroundColor3
		local indent = 24
		if attachment then
			badge = PostKit.tierBadge(sheet, AttachmentUtil.tierOf(attachment), AttachmentUtil.tierColor(attachment), UDim2.fromOffset(24, 14), UDim2.fromOffset(TIER_BADGE.X + 4, TIER_BADGE.Y + 2))
			indent += TIER_BADGE.X + 12
		end
		title.Position = UDim2.fromOffset(indent, 12)
		title.Size = UDim2.new(1, -indent - (if attachment then 48 else 10), 0, 28)
	end
end

-- The sheet at the bottom right, from `top` down, hidden until something was rolled.
function AttachmentPicker.newOutcome(surface: Frame, top: number): Outcome
	local left = AttachmentPicker.RIGHT
	local sheet = PostKit.paper(surface, "Outcome", UDim2.fromOffset(left, top), UDim2.new(1, -left - AttachmentPicker.EDGE, 1, -top - 14))
	sheet.Visible = false
	local stripe = UiKit.frame(sheet, "Stripe", colors.paperDark, UDim2.new(), UDim2.new(0, 12, 1, 0))
	local title = PostKit.text(sheet, "Title", "", 25, colors.ink, true)
	title.TextTruncate = Enum.TextTruncate.AtEnd
	title.Position = UDim2.fromOffset(28, 10)
	title.Size = UDim2.new(1, -40, 0, 34)
	local text = PostKit.paragraph(sheet, "Text", 18, colors.ink, UDim2.fromOffset(28, 48), UDim2.new(1, -STAMP_SIZE.X - 60, 1, -54))
	local stamped: TextLabel? = nil
	local function removeStamp()
		if stamped then
			stamped:Destroy()
			stamped = nil
		end
	end
	return {
		sheet = sheet,
		show = function(name: string, info: string, color: Color3, stamp: string?, ink: Color3?)
			removeStamp()
			sheet.Visible = true
			title.Text = name
			text.Text = info
			stripe.BackgroundColor3 = color
			if stamp then
				stamped = PostKit.stamp(sheet, stamp, UDim2.new(1, -STAMP_SIZE.X / 2 - 18, 0.5, 16), UDim2.fromOffset(STAMP_SIZE.X, STAMP_SIZE.Y), true, ink)
			end
		end,
		hide = function()
			removeStamp()
			sheet.Visible = false
		end,
	}
end

return AttachmentPicker
