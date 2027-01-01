--!strict
-- Building blocks of the menus that look like the place they belong to: the stall of Otis, the forge,
-- the pegboard above the workbench. A whole picture as background (UiImages.scenes), a sign with the
-- name, shelves, dark panels in a gold rim and pictures of the game's own models (UiImages.pictures).
-- Cards, buttons and papers come from PostKit.

local ContentProvider = game:GetService("ContentProvider")

local PostKit = require(script.Parent.PostKit)
local Relief = require(script.Parent.Relief)
local Theme = require(script.Parent.Config.UiTheme)
local UiImages = require(script.Parent.Config.UiImages)
local UiKit = require(script.Parent.UiKit)

local colors = Theme.post.colors
local sprites = UiImages.sprites

local GOLD_CORNER = UDim.new(0, 12)
local AWNING = Vector2.new(192, 124) -- one red and one white strip
local SIGN_HEIGHT = 56
local PRICE_ICON = 0.5 -- of the height of the button
local TAIL = Vector2.new(30, 18)
local DOT_STEP = 10 -- pixels between the dots of a line

local SceneKit = {}

SceneKit.SHELF_HEIGHT = 24 -- the board of a shelf

local function round(target: GuiObject, radius: UDim)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = target
end

-- The board of a menu with its background. Returns it (for UiKit.popIn); everything lies right on it.
function SceneKit.board(gui: ScreenGui, scene: string): Frame
	local size = Theme.post.sceneSize
	UiKit.backdrop(gui)
	local board = UiKit.frame(UiKit.page(gui), "Menu", colors.wood, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(size.X, size.Y))
	board.AnchorPoint = Vector2.new(0.5, 0.5)
	board.BackgroundTransparency = 1
	board.Active = true
	local picture = Instance.new("ImageLabel")
	picture.Name = "Scene"
	picture.BackgroundTransparency = 1
	picture.Image = scene
	picture.Size = UDim2.fromScale(1, 1)
	picture.ZIndex = 0
	picture.Parent = board
	UiKit.fitToScreen(board)
	return board
end

-- The sign with the name of the place, hanging at the top; `middle` = x of its middle.
function SceneKit.sign(board: Frame, text: string, middle: number, y: number, width: number): TextLabel
	local sign = SceneKit.panel(board, "Sign", UDim2.fromOffset(middle - width / 2, y), UDim2.fromOffset(width, SIGN_HEIGHT), colors.enamel)
	sign.ZIndex = 4
	local label = PostKit.text(sign, "Text", text, 34, colors.goldText, true)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.Position = UDim2.fromOffset(0, 3)
	label.Size = UDim2.fromScale(1, 1)
	return label
end

-- The red and white awning along the top of a stall.
function SceneKit.awning(board: Frame)
	local awning = Relief.icon(board, "Awning", sprites.awning, UDim2.fromOffset(-4, -6), UDim2.new(1, 8, 0, AWNING.Y))
	awning.ScaleType = Enum.ScaleType.Tile
	awning.TileSize = UDim2.fromOffset(AWNING.X, AWNING.Y)
	awning.ZIndex = 3
end

-- A panel in a gold rim.
function SceneKit.panel(parent: Instance, name: string, position: UDim2, size: UDim2, color: Color3): Frame
	local panel = UiKit.frame(parent, name, color, position, size)
	round(panel, GOLD_CORNER)
	Relief.shade(panel, 3, GOLD_CORNER)
	Relief.over(panel, "Rim", sprites.goldRim, 2)
	return panel
end

-- The purple panel with rays on which the chosen product stands.
function SceneKit.stage(parent: Instance, name: string, position: UDim2, size: UDim2): Frame
	local stage = SceneKit.panel(parent, name, position, size, colors.night)
	Relief.icon(stage, "Burst", sprites.burst, UDim2.new(), UDim2.fromScale(1, 1))
	return stage
end

-- A wooden shelf; things stand on `y`.
function SceneKit.shelf(parent: Instance, x: number, y: number, width: number): ImageLabel
	return Relief.icon(parent, "Shelf", sprites.shelf, UDim2.fromOffset(x - 8, y - 4), UDim2.fromOffset(width + 16, 40))
end

-- A picture of one of the game's models, e.g. "PetCrab" (UiImages.pictures).
function SceneKit.picture(parent: Instance, id: string, position: UDim2, size: UDim2): ImageLabel
	local image = Instance.new("ImageLabel")
	image.Name = "Picture"
	image.BackgroundTransparency = 1
	image.ScaleType = Enum.ScaleType.Fit
	image.Position = position
	image.Size = size
	image.Parent = parent
	SceneKit.setPicture(image, id)
	return image
end

function SceneKit.setPicture(image: ImageLabel, id: string)
	local picture = UiImages.pictures[id]
	image.Image = if picture then picture.image else ""
	if picture then
		image.ImageRectOffset = picture.offset
		image.ImageRectSize = picture.size
	end
end

-- Shows the picture of a Robux in front of the text of a button while `isPrice` says so. Returns the
-- function that says it.
function SceneKit.priceIcon(button: TextButton): (isPrice: boolean) -> ()
	local size = math.floor(button.Size.Y.Offset * PRICE_ICON)
	local icon = Relief.icon(button, "Robux", sprites.robux, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(size, size))
	icon.AnchorPoint = Vector2.new(1, 0.5)
	icon.Visible = false
	local function place()
		icon.Position = UDim2.new(0.5, -button.TextBounds.X / UiKit.menuScale(button) / 2 + 5, 0.5, 0)
	end
	button:GetPropertyChangedSignal("TextBounds"):Connect(place)
	return function(isPrice: boolean)
		icon.Visible = isPrice
		if isPrice then
			button.Text = `   {button.Text}` -- room for it
			place()
		end
	end
end

-- A price on a button, with the pictures of coins and Schroot. Returns the function that shows it: a word
-- (may be ""), the coins and the Schroot (0 or nil = not shown). The letters take the colour of the button.
function SceneKit.price(button: TextButton): (text: string, coins: number?, scrap: number?) -> ()
	button.Text = ""
	local row = UiKit.frame(button, "Price", colors.shadow, UDim2.new(), UDim2.fromScale(1, 1))
	row.BackgroundTransparency = 1
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.Parent = row
	local labels: { TextLabel } = {}
	local function label(name: string, order: number): TextLabel
		local text = PostKit.text(row, name, "", button.TextSize, button.TextColor3)
		text.AutomaticSize = Enum.AutomaticSize.X
		text.Size = UDim2.fromScale(0, 1)
		text.LayoutOrder = order
		table.insert(labels, text)
		return text
	end
	local high = button.TextSize + 6
	local function icon(name: string, sprite: UiImages.Sprite, order: number): ImageLabel
		local image = Relief.icon(row, name, sprite, UDim2.new(), UDim2.fromOffset(high, high))
		image.ScaleType = Enum.ScaleType.Fit
		image.LayoutOrder = order
		return image
	end
	local word = label("Word", 1)
	local coinIcon, coinText = icon("Coin", sprites.coin, 2), label("Coins", 3)
	local scrapIcon, scrapText = icon("Nut", sprites.scrap, 4), label("Scrap", 5)
	button:GetPropertyChangedSignal("TextColor3"):Connect(function()
		for _, text in labels do
			text.TextColor3 = button.TextColor3
		end
	end)
	return function(text: string, coins: number?, scrap: number?)
		word.Visible, word.Text = text ~= "", text
		local hasCoins, hasScrap = (coins or 0) > 0, (scrap or 0) > 0
		coinIcon.Visible, coinText.Visible = hasCoins, hasCoins
		coinText.Text = UiKit.formatNumber(coins or 0)
		scrapIcon.Visible, scrapText.Visible = hasScrap, hasScrap
		scrapText.Text = UiKit.formatNumber(scrap or 0)
	end
end

-- What someone says: a bubble with its point at the bottom, `tail` pixels from the left.
function SceneKit.bubble(parent: Instance, position: UDim2, size: UDim2, tail: number): TextLabel
	local bubble = PostKit.tile(parent, "Bubble", position, size)
	local corner = bubble:FindFirstChildOfClass("UICorner")
	if corner then
		corner.CornerRadius = UDim.new(0, 8)
	end
	local point = Relief.icon(bubble, "Tail", sprites.speechTail, UDim2.new(0, tail, 1, -2), UDim2.fromOffset(TAIL.X, TAIL.Y))
	point.ImageColor3 = colors.card
	point.ZIndex = 2
	local label = PostKit.paragraph(bubble, "Text", 17, colors.ink, UDim2.fromOffset(16, 8), UDim2.new(1, -32, 1, -16))
	label.TextYAlignment = Enum.TextYAlignment.Center
	return label
end

-- A round red mark with a number on the corner of something.
function SceneKit.count(parent: Instance, middle: UDim2): TextLabel
	local mark = PostKit.text(parent, "Count", "", 17, colors.cream)
	mark.TextXAlignment = Enum.TextXAlignment.Center
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.BackgroundTransparency = 0
	mark.BackgroundColor3 = colors.red
	mark.BorderSizePixel = 0
	mark.Position = middle
	mark.Size = UDim2.fromOffset(30, 30)
	mark.ZIndex = 5
	round(mark, UDim.new(1, 0))
	UiKit.border(mark, colors.goldText, 2)
	return mark
end

-- A button with a picture in front of its text; `chooseTab` marks the one that is open.
function SceneKit.tab(parent: Instance, name: string, text: string, picture: string, position: UDim2, size: UDim2): TextButton
	local tab = PostKit.card(parent, name, position, size)
	local height = size.Y.Offset
	SceneKit.picture(tab, picture, UDim2.fromOffset(4, 1), UDim2.fromOffset(height - 2, height - 2))
	local label = PostKit.text(tab, "Text", text, 18, colors.ink)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.Position = UDim2.fromOffset(height + 2, 0)
	label.Size = UDim2.new(1, -height - 8, 1, 0)
	SceneKit.chooseTab(tab, false)
	return tab
end

function SceneKit.chooseTab(tab: GuiObject, chosen: boolean)
	tab.BackgroundColor3 = if chosen then colors.gold else colors.paper
	local border = tab:FindFirstChildOfClass("UIStroke")
	if border then
		border.Color = if chosen then colors.goldText else colors.paperDark
		border.Thickness = if chosen then 3 else 1
	end
end

-- A row of cards next to each other that slides sideways.
function SceneKit.row(parent: Instance, name: string, position: UDim2, size: UDim2, gap: number): ScrollingFrame
	local row = Instance.new("ScrollingFrame")
	row.Name = name
	row.BackgroundTransparency = 1
	row.BorderSizePixel = 0
	row.Position = position
	row.Size = size
	row.ScrollingDirection = Enum.ScrollingDirection.X
	row.ScrollBarThickness = 5
	row.ScrollBarImageColor3 = colors.brass
	row.CanvasSize = UDim2.new()
	row.Parent = parent
	local padding = Instance.new("UIPadding") -- room for a thick border and a mark on the corner
	padding.PaddingLeft = UDim.new(0, 6)
	padding.PaddingRight = UDim.new(0, 12)
	padding.PaddingTop = UDim.new(0, 12)
	padding.Parent = row
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, gap)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = row
	local function fit()
		row.CanvasSize = UDim2.fromOffset(math.ceil(layout.AbsoluteContentSize.X / UiKit.menuScale(row)) + 18, 0)
	end
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
	fit()
	return row
end

-- A dotted line between two places on the board.
function SceneKit.dotted(parent: Instance, from: Vector2, to: Vector2): ImageLabel
	local way = to - from
	local length = math.floor(way.Magnitude / DOT_STEP) * DOT_STEP
	local middle = (from + to) / 2
	local line = Relief.icon(parent, "Line", sprites.dots, UDim2.fromOffset(middle.X, middle.Y), UDim2.fromOffset(length, 6))
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.ScaleType = Enum.ScaleType.Tile
	line.TileSize = UDim2.fromOffset(DOT_STEP * 2, 6)
	line.Rotation = math.deg(math.atan2(way.Y, way.X))
	return line
end

-- Loads pictures before a menu opens the first time.
function SceneKit.preload(images: { string })
	task.spawn(function()
		ContentProvider:PreloadAsync(images)
	end)
end

return SceneKit
