--!strict
-- What the crow's and the wizard's menu share: the weapon on which you choose a kind of attachment
-- (AttachmentKinds), the list of your attachments (also those on a
-- weapon, in the chosen order), the photo of the chosen one, its name on a sheet and the sheet the outcome
-- lands on.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local Attachments = require(ReplicatedStorage.Shared.Config.Attachments)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local ModelThumb = require(ReplicatedStorage.Shared.ModelThumb)
local ModelWindow = require(ReplicatedStorage.Shared.ModelWindow)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local Viewmodel = require(ReplicatedStorage.Shared.Config.Viewmodel)
local WeaponModels = require(ReplicatedStorage.Shared.WeaponModels)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)

local AttachmentKinds = require(script.Parent.AttachmentKinds)
local AttachmentSort = require(script.Parent.AttachmentSort)

type Attachment = AttachmentUtil.Attachment
type Collection = AttachmentUtil.Collection

export type Photo = { show: (attachment: Attachment?) -> () }
export type List = {
	frame: ScrollingFrame,
	kind: string?, -- slot id: only these are in the list; nil = all
	update: (counts: { [string]: number }, total: number) -> (),
}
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
local ROW_PICTURE = Vector2.new(74, 56) -- the attachment on its card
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

-- The left half: the weapon with the kinds, and under it the list with its title. `refresh` fills it
-- again in another order or with another kind.
function AttachmentPicker.newList(surface: Frame, refresh: () -> ()): List
	local edge, top = AttachmentPicker.EDGE, AttachmentPicker.TOP
	local self: List
	local function pick(slotId: string?)
		self.kind = if self.kind == slotId then nil else slotId
		self.frame.CanvasPosition = Vector2.zero
		refresh()
	end
	local title = PostKit.text(surface, "ListTitle", "Kies een onderdeel", 20, colors.cream, true)
	title.Position = UDim2.fromOffset(edge, top - 34)
	title.Size = UDim2.fromOffset(260, 30)
	AttachmentSort.button(surface, UDim2.fromOffset(AttachmentPicker.RIGHT - 158, top - 38), UDim2.fromOffset(140, 30), refresh)
	local width, photoHeight = AttachmentPicker.RIGHT - edge - 18, Lobby.attachmentKinds.photoHeight
	local kinds = AttachmentKinds.new(surface, UDim2.fromOffset(edge, top), Vector2.new(width, photoHeight), pick)
	local under = top + photoHeight + 10
	local shown = PostKit.text(surface, "Shown", "", 20, colors.cream, true)
	shown.Position = UDim2.fromOffset(edge, under + 2)
	shown.Size = UDim2.fromOffset(280, 30)
	local all = PostKit.button(surface, "ShowAll", "Alles tonen", UDim2.fromOffset(edge + width - 140, under), UDim2.fromOffset(140, 30))
	all.TextSize = 15
	all.Activated:Connect(function()
		pick(nil)
	end)
	local listTop = under + 42
	self = {
		frame = PostKit.list(surface, "Attachments", UDim2.fromOffset(edge - 4, listTop - 4), UDim2.new(0, width + 12, 1, -listTop - 10)),
		kind = nil :: string?,
		update = function(counts: { [string]: number }, total: number)
			local kind = self.kind
			shown.Text = if kind then `{Attachments.slots[kind].displayName}  {counts[kind] or 0}` else `Alles  {total}`
			all.Visible = kind ~= nil
			kinds.update(counts, kind)
		end,
	}
	return self
end

-- `info` gives the second line of a card, `pick` is called with the id of a clicked one.
function AttachmentPicker.fillList(view: List, collection: Collection, selectedId: string?, info: (Attachment) -> string, pick: (string) -> ())
	local list = view.frame
	PostKit.clear(list)
	local counts: { [string]: number } = {}
	local items: { Attachment } = {}
	for _, attachment in collection.items do
		counts[attachment.slot] = (counts[attachment.slot] or 0) + 1
		if view.kind == nil or attachment.slot == view.kind then
			table.insert(items, attachment)
		end
	end
	view.update(counts, #collection.items)
	AttachmentSort.apply(items)
	if #items == 0 then
		local empty = PostKit.paper(list, "Empty", UDim2.new(), UDim2.new(1, 0, 0, 74))
		local label = PostKit.paragraph(empty, "Text", 18, colors.ink, UDim2.fromOffset(14, 12), UDim2.new(1, -28, 1, -20))
		label.Text = `Je hebt nog geen {if view.kind then string.lower(Attachments.slots[view.kind].displayName) else "attachments"}. Win een potje Verdedigen om er een te krijgen.`
		return
	end
	for index, attachment in items do
		local card = PostKit.card(list, `Item{attachment.id}`, UDim2.new(), UDim2.new(1, 0, 0, ROW_HEIGHT))
		card.LayoutOrder = index
		PostKit.choose(card, attachment.id == selectedId)
		PostKit.stripe(card, AttachmentUtil.color(attachment), 8)
		ModelThumb.attachment(card, attachment, UDim2.new(1, -ROW_PICTURE.X - 8, 0.5, -ROW_PICTURE.Y / 2), ROW_PICTURE)
		PostKit.tierBadge(card, AttachmentUtil.tierOf(attachment), AttachmentUtil.tierColor(attachment), UDim2.fromOffset(18, 9), UDim2.fromOffset(TIER_BADGE.X, TIER_BADGE.Y))
		AttachmentPicker.line(card, "Title", AttachmentUtil.title(attachment), 20, colors.ink, UDim2.fromOffset(26 + TIER_BADGE.X, 6), UDim2.new(1, -40 - TIER_BADGE.X - ROW_PICTURE.X, 0, 28))
		AttachmentPicker.line(card, "Info", info(attachment), 17, colors.inkMuted, UDim2.fromOffset(18, 34), UDim2.new(1, -30 - ROW_PICTURE.X, 0, 28))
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
			if not sheet.Visible then
				sheet.Visible = true
				UiKit.reveal(sheet)
			end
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
