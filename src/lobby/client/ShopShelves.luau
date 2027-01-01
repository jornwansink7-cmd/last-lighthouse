--!strict
-- The wooden shelves of the Robux shop: pictures of products standing on them, each with a price tag
-- hanging under it. A page adds its things once (`add`) and says which ones are there now (`layout`).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PostKit = require(ReplicatedStorage.Shared.PostKit)
local SceneKit = require(ReplicatedStorage.Shared.SceneKit)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local ShopParts = require(script.Parent.ShopParts)

local colors = Theme.post.colors
local GAP = 12 -- between two tags
local TAG_GAP = 11 -- between the shelf and the tags under it
local ROW_GAP = 8
local INFO_HEIGHT = 34 -- two small lines under the name
local WEAPON_ZOOM = 1.55 -- a weapon is wide and low in its picture
local LOW_ROWS = 3 -- with this many shelves everything is smaller

export type Cell = {
	root: Frame,
	picture: ImageLabel,
	zoom: number,
	tag: Frame,
	name: TextLabel,
	info: TextLabel,
	amount: TextLabel, -- large, over the picture
	count: TextLabel, -- a red mark on the picture
	buy: TextButton,
}
export type Shelves = {
	cells: { [string]: Cell },
	add: (id: string, name: string, picture: string) -> Cell,
	layout: (ids: { string }, columns: number, rows: number, withInfo: boolean?) -> (),
	choose: (id: string?) -> (),
}

local ShopShelves = {}

-- `onPick`: someone clicks the thing itself, not its price.
function ShopShelves.new(parent: Frame, x: number, width: number, onPick: ((id: string) -> ())?): Shelves
	local top, height = ShopParts.TOP, ShopParts.HEIGHT
	local cells: { [string]: Cell } = {}
	local boards = {}
	for index = 1, LOW_ROWS do
		boards[index] = SceneKit.shelf(parent, x, top, width)
	end

	local function add(id: string, name: string, picture: string): Cell
		local root = Instance.new("Frame")
		root.Name = id
		root.BackgroundTransparency = 1
		root.Visible = false
		root.Parent = parent
		local image = SceneKit.picture(root, picture, UDim2.new(), UDim2.new())
		image.ZIndex = 2
		local tag = PostKit.tile(root, "Tag", UDim2.new(), UDim2.new())
		local hook = UiKit.frame(tag, "Hook", colors.brass, UDim2.new(0.5, -4, 0, -TAG_GAP - 3), UDim2.fromOffset(8, 13))
		hook.ZIndex = 2
		local title = PostKit.text(tag, "Name", name, 17, colors.ink)
		title.TextXAlignment = Enum.TextXAlignment.Center
		title.TextTruncate = Enum.TextTruncate.AtEnd
		local info = PostKit.paragraph(tag, "Info", 14, colors.inkMuted, UDim2.fromOffset(6, 27), UDim2.new(1, -12, 0, INFO_HEIGHT))
		info.TextXAlignment = Enum.TextXAlignment.Center
		local pick = Instance.new("TextButton")
		pick.Name = "Pick"
		pick.Text = ""
		pick.BackgroundTransparency = 1
		pick.ZIndex = 3
		pick.Size = UDim2.fromScale(1, 1)
		pick.Visible = onPick ~= nil
		pick.Parent = root
		if onPick then
			pick.Activated:Connect(function()
				onPick(id)
			end)
		end
		tag.ZIndex = 2
		local buy = PostKit.button(root, "Buy", "", UDim2.new(), UDim2.fromOffset(100, 32), colors.green)
		buy.AnchorPoint = Vector2.new(0.5, 1)
		buy.ZIndex = 4
		buy.TextSize = 18
		local amount = PostKit.text(root, "Amount", "", 25, colors.cream, true)
		amount.TextXAlignment = Enum.TextXAlignment.Center
		amount.ZIndex = 3
		PostKit.outline(amount)
		local count = SceneKit.count(root, UDim2.new(1, -18, 0, 16))
		count.Visible = false
		local cell: Cell = { root = root, picture = image, zoom = if picture == "Vip" or picture:sub(1, 4) == "Skin" then WEAPON_ZOOM else 1, tag = tag, name = title, info = info, amount = amount, count = count, buy = buy }
		cells[id] = cell
		return cell
	end

	local function layout(ids: { string }, columns: number, rows: number, withInfo: boolean?)
		local low = rows >= LOW_ROWS
		local rowHeight = math.floor(height / rows)
		local cellWidth = width / columns
		local buttonHeight = if low then 24 else 32
		local nameHeight = if low then 20 else 24
		local tagHeight = nameHeight + buttonHeight + (if low then 9 else 13) + (if withInfo then INFO_HEIGHT else 0)
		local pictureHeight = rowHeight - SceneKit.SHELF_HEIGHT - TAG_GAP - tagHeight - ROW_GAP
		for index, board in boards do
			board.Visible = index <= (if withInfo or low then math.ceil(#ids / columns) else rows)
			board.Position = UDim2.fromOffset(x - 8, top + (index - 1) * rowHeight + pictureHeight - 4)
		end
		for _, cell in cells do
			cell.root.Visible = false
		end
		for index, id in ids do
			local cell = cells[id]
			local column, row = (index - 1) % columns, (index - 1) // columns
			cell.root.Visible = true
			cell.root.Position = UDim2.fromOffset(x + column * cellWidth + GAP / 2, top + row * rowHeight)
			cell.root.Size = UDim2.fromOffset(cellWidth - GAP, rowHeight - ROW_GAP)
			cell.picture.AnchorPoint = Vector2.new(0.5, 0.5)
			cell.picture.Position = UDim2.new(0.5, 0, 0, (pictureHeight + 6) * (if cell.zoom > 1 then 0.64 else 0.5))
			local zoom = if low then cell.zoom * 1.2 else cell.zoom
			cell.picture.Size = UDim2.new(zoom, 0, 0, (pictureHeight + 6) * zoom)
			cell.amount.Position = UDim2.fromOffset(0, pictureHeight - 26)
			cell.amount.Size = UDim2.new(1, 0, 0, 28)
			cell.tag.Position = UDim2.new(0, 0, 1, -tagHeight)
			cell.tag.Size = UDim2.new(1, 0, 0, tagHeight)
			cell.name.TextSize = if low then 15 else 17
			cell.name.Position = UDim2.fromOffset(4, 3)
			cell.name.Size = UDim2.new(1, -8, 0, nameHeight)
			cell.info.Visible = withInfo == true
			cell.buy.TextSize = if low then 15 else 18
			cell.buy.Position = UDim2.new(0.5, 0, 1, if low then -5 else -7)
			cell.buy.Size = UDim2.new(1, -16, 0, buttonHeight)
		end
	end

	return {
		cells = cells,
		add = add,
		layout = layout,
		choose = function(chosen: string?)
			for id, cell in cells do
				cell.tag.BackgroundColor3 = if id == chosen then colors.note else colors.card
			end
		end,
	}
end

return ShopShelves
