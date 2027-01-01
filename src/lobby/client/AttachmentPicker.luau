--!strict
-- What the crow's and the wizard's menu share: a large button for each of the seven kinds of attachment
-- (and "Alles"), your attachments of that kind as tiles (also those on a weapon, in the chosen order) and
-- the chosen one in 3D.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local Attachments = require(ReplicatedStorage.Shared.Config.Attachments)
local EnchantUtil = require(ReplicatedStorage.Shared.EnchantUtil)
local GameState = require(ReplicatedStorage.Shared.GameState)
local ModelThumb = require(ReplicatedStorage.Shared.ModelThumb)
local ModelWindow = require(ReplicatedStorage.Shared.ModelWindow)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local SceneKit = require(ReplicatedStorage.Shared.SceneKit)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local Viewmodel = require(ReplicatedStorage.Shared.Config.Viewmodel)
local WeaponModels = require(ReplicatedStorage.Shared.WeaponModels)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)

local AttachmentSort = require(script.Parent.AttachmentSort)

type Attachment = AttachmentUtil.Attachment
type Collection = AttachmentUtil.Collection

export type Photo = { show: (attachment: Attachment?) -> () }
export type List = {
	-- Draws the tiles again where something changed, and marks the chosen one.
	update: (collection: Collection, selectedId: string?) -> (),
}

local colors = Theme.post.colors

local VIEW_ANGLE, VIEW_HEIGHT = 0.7, 0.35 -- how you look at the attachment
local STRIPE = 6 -- the rarity along the bottom of a tile
local DOT = 11 -- an enchantment on a tile

local AttachmentPicker = {}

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

-- A button of the seven kinds: `wide` = picture, name and number next to each other, otherwise below each
-- other. Returns it and the label with the number.
local function newKind(parent: Instance, slotId: string?, position: UDim2, size: Vector2, wide: boolean): (TextButton, TextLabel)
	local button = PostKit.card(parent, `Kind{slotId or "All"}`, position, UDim2.fromOffset(size.X, size.Y))
	local name = PostKit.text(button, "Text", if slotId then Attachments.slots[slotId].displayName else "Alles", if wide then 17 else 14, colors.ink)
	name.TextXAlignment = Enum.TextXAlignment.Center
	local count = PostKit.text(button, "Count", "0", if wide or slotId then 16 else 24, if slotId then colors.red else colors.ink)
	if wide then
		local picture = if slotId then size.Y - 2 else 6
		if slotId then
			SceneKit.picture(button, `Kind{slotId}`, UDim2.fromOffset(4, 1), UDim2.fromOffset(picture, picture))
		end
		name.Position, name.Size = UDim2.fromOffset(picture + 2, 0), UDim2.new(1, -picture - 30, 1, 0)
		count.TextColor3 = colors.red
		count.TextXAlignment = Enum.TextXAlignment.Center
		count.Position, count.Size = UDim2.new(1, -30, 0, 0), UDim2.new(0, 26, 1, 0)
	else
		name.Position, name.Size = UDim2.new(0, 0, 1, -21), UDim2.new(1, 0, 0, 18)
		if slotId then
			SceneKit.picture(button, `Kind{slotId}`, UDim2.new(0.5, -26, 0, 1), UDim2.fromOffset(52, 52))
			count.TextXAlignment = Enum.TextXAlignment.Right
			count.Position, count.Size = UDim2.new(1, -34, 0, 1), UDim2.fromOffset(28, 18)
		else
			count.TextXAlignment = Enum.TextXAlignment.Center
			count.Position, count.Size = UDim2.fromOffset(0, 10), UDim2.new(1, 0, 0, 34)
		end
	end
	return button, count
end

-- What stands on a tile; when this changes it is drawn again.
local function signature(collection: Collection, attachment: Attachment): string
	local parts = { attachment.rarity, AttachmentUtil.tierOf(attachment), (AttachmentPicker.where(collection, attachment)) }
	for _, enchant in AttachmentUtil.enchantsOf(attachment) do
		table.insert(parts, enchant.kind)
	end
	return table.concat(parts, ":")
end

local function newTile(parent: Instance, collection: Collection, attachment: Attachment, size: Vector2): TextButton
	local tile = PostKit.card(parent, `Item{attachment.id}`, UDim2.new(), UDim2.fromOffset(size.X, size.Y))
	local _, weaponId = AttachmentPicker.where(collection, attachment)
	local under = STRIPE + (if weaponId then 12 else 0)
	ModelThumb.attachment(tile, attachment, UDim2.fromOffset(6, 6), size - Vector2.new(12, 12 + under))
	local stripe = UiKit.frame(tile, "Rarity", AttachmentUtil.color(attachment), UDim2.new(0, 3, 1, -STRIPE - 1), UDim2.new(1, -6, 0, STRIPE))
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 3)
	corner.Parent = stripe
	PostKit.tierBadge(tile, AttachmentUtil.tierOf(attachment), AttachmentUtil.tierColor(attachment), UDim2.fromOffset(5, 5), UDim2.fromOffset(36, 20)).ZIndex = 3
	for index, enchant in AttachmentUtil.enchantsOf(attachment) do
		local dot = UiKit.frame(tile, "Enchant", EnchantUtil.color(enchant.kind), UDim2.new(1, -DOT - 6, 0, 6 + (index - 1) * (DOT + 4)), UDim2.fromOffset(DOT, DOT))
		dot.ZIndex = 3
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(1, 0)
		round.Parent = dot
		UiKit.border(dot, colors.ink, 1.5)
	end
	if weaponId then
		local name = AttachmentPicker.line(tile, "Weapon", Weapons[weaponId].displayName, 12, colors.ink, UDim2.new(0, 4, 1, -STRIPE - 17), UDim2.new(1, -8, 0, 15))
		name.TextXAlignment = Enum.TextXAlignment.Center
		name.ZIndex = 3
	end
	return tile
end

export type Layout = {
	list: ScrollingFrame, -- where the tiles go (PostKit.list with cells, or SceneKit.row)
	tile: Vector2,
	sort: { position: UDim2, size: UDim2 },
	kinds: { { position: UDim2, size: Vector2 } }, -- "Alles" first, then Attachments.slotOrder
	wide: boolean,
	pick: (id: string) -> (),
}

function AttachmentPicker.newList(board: Frame, layout: Layout): List
	local list = layout.list
	local kind: string? = nil -- slot id: only these are in the list; nil = all
	local tiles: { [string]: { button: TextButton, signature: string } } = {}
	local lastCollection: Collection? = nil
	local lastSelected: string? = nil
	local buttons: { { slotId: string?, button: TextButton, count: TextLabel } } = {}
	local empty: Frame? = nil

	local function update(collection: Collection, selectedId: string?)
		lastCollection, lastSelected = collection, selectedId
		local counts: { [string]: number } = {}
		local items: { Attachment } = {}
		for _, attachment in collection.items do
			counts[attachment.slot] = (counts[attachment.slot] or 0) + 1
			if kind == nil or attachment.slot == kind then
				table.insert(items, attachment)
			end
		end
		for _, entry in buttons do
			entry.count.Text = tostring(if entry.slotId then counts[entry.slotId] or 0 else #collection.items)
			SceneKit.chooseTab(entry.button, entry.slotId == kind)
		end
		AttachmentSort.apply(items)
		local seen: { [string]: boolean } = {}
		for index, attachment in items do
			local id = attachment.id
			local now = signature(collection, attachment)
			local known = tiles[id]
			if not known or known.signature ~= now then
				if known then
					known.button:Destroy()
				end
				local button = newTile(list, collection, attachment, layout.tile)
				button.Activated:Connect(function()
					layout.pick(id)
				end)
				tiles[id] = { button = button, signature = now }
			end
			tiles[id].button.LayoutOrder = index
			SceneKit.chooseTab(tiles[id].button, id == selectedId)
			seen[id] = true
		end
		for id, tile in tiles do
			if not seen[id] then
				tile.button:Destroy()
				tiles[id] = nil
			end
		end
		if empty then
			empty:Destroy()
			empty = nil
		end
		if #items == 0 then
			local paper = PostKit.paper(board, "Empty", list.Position + UDim2.fromOffset(4, 10), UDim2.fromOffset(292, 84))
			local label = PostKit.paragraph(paper, "Text", 16, colors.ink, UDim2.fromOffset(14, 10), UDim2.new(1, -28, 1, -16))
			label.Text = `Je hebt nog geen {if kind then string.lower(Attachments.slots[kind].displayName) else "attachments"}. Win een potje Verdedigen om er een te krijgen.`
			empty = paper
		end
	end

	local function again()
		list.CanvasPosition = Vector2.zero
		if lastCollection then
			update(lastCollection, lastSelected)
		end
	end
	for index, place in layout.kinds do
		local slotId: string? = if index == 1 then nil else Attachments.slotOrder[index - 1]
		local button, count = newKind(board, slotId, place.position, place.size, layout.wide)
		button.Activated:Connect(function()
			kind = if kind == slotId then nil else slotId
			again()
		end)
		table.insert(buttons, { slotId = slotId, button = button, count = count })
	end
	AttachmentSort.button(board, layout.sort.position, layout.sort.size, again)
	return { update = update }
end

-- The chosen attachment in 3D, without a frame. The model loads the first time you look at it.
function AttachmentPicker.newPhoto(board: Frame, position: UDim2, size: Vector2): Photo
	local view = ModelWindow.new(board, "Attachment")
	view.Position = position
	view.Size = UDim2.fromOffset(size.X, size.Y)
	view.ZIndex = 2
	local shown = "" -- id, rarity and tier of what is on it
	local wanted: Attachment? = nil

	local function draw(): boolean
		local attachment = wanted
		local pieces = if attachment then WeaponModels.buildAttachment(attachment.slot, attachment.rarity, AttachmentUtil.tierOf(attachment)) else nil
		view:ClearAllChildren()
		if pieces then
			ModelWindow.show(view, ModelWindow.fromPieces(pieces), VIEW_ANGLE, VIEW_HEIGHT, size.X / size.Y)
		end
		return attachment == nil or pieces ~= nil
	end

	return {
		show = function(attachment: Attachment?)
			local key = if attachment then `{attachment.id}:{attachment.rarity}:{AttachmentUtil.tierOf(attachment)}` else ""
			if key == shown then
				return
			end
			shown, wanted = key, attachment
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

return AttachmentPicker
