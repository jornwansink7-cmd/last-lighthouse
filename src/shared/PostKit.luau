--!strict
-- Building blocks of the "Wachtpost" look (colours in Config/UiTheme.post): brass gauges, enamel
-- plates, paper notes, the clipboard every menu hangs on, stamps and photos.
-- General helpers (scaling, bars, number format) stay in UiKit.

local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Config.UiTheme)
local UiImages = require(script.Parent.Config.UiImages)
local Relief = require(script.Parent.Relief)
local UiKit = require(script.Parent.UiKit)

local Post = Theme.post
local colors = Post.colors
local fonts = Post.fonts
local sprites = UiImages.sprites

local SCREWS_FROM = Vector2.new(150, 96) -- plates at least this big have screws in their corners
local NAME_MARGIN = 18 -- pixels left and right of the text on a name plate
local STRIP_MARGIN = 16 -- pixels right of the text on a strip
local NOTE_MARGIN = Vector2.new(26, 14)
local NOTE_HEIGHT = 300 -- room for the longest text
local RULER = 100
local TUBE_FROM = 9 -- bars at least this high are a glass tube

local SPEECH_TAIL = Vector2.new(34, 20)

local PostKit = {}

export type Gauge = {
	root: Frame,
	value: TextLabel,
	caption: TextLabel,
	set: (fraction: number, color: Color3) -> (),
}

-- A loose note of paper; move and scale `root`.
export type Note = { root: Frame, label: TextLabel }

local function round(target: GuiObject, radius: UDim)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = target
end

-- Text on enamel (cream) or paper (ink). `typed` = typewriter letters, for titles and big numbers.
function PostKit.text(parent: Instance, name: string, text: string, size: number, color: Color3, typed: boolean?): TextLabel
	return UiKit.label(parent, name, text, if typed then fonts.typed else fonts.body, size, color)
end

-- Loose text over the game (no plate behind it) needs a dark outline.
function PostKit.outline(label: TextLabel)
	label.TextStrokeColor3 = colors.shadow
	label.TextStrokeTransparency = 0.35
end

-- An enamel plate in a brass rim, e.g. behind the lighthouse's health. `screws`: also on a low plate.
function PostKit.plate(parent: Instance, name: string, position: UDim2, size: UDim2, color: Color3?, screws: boolean?): Frame
	local plate = UiKit.frame(parent, name, color or colors.enamel, position, size)
	round(plate, UDim.new(0, Post.corner))
	local big = screws or size.X.Offset >= SCREWS_FROM.X and size.Y.Offset >= SCREWS_FROM.Y
	Relief.shade(plate, 6)
	Relief.over(plate, "Rim", if big then sprites.plate else sprites.plateSmall)
	return plate
end

-- Keeps `target` as big as the text on it plus a margin; without `marginY` its height stays the same.
-- (AutomaticSize would count the pictures of Relief, which stick out.) `property`: AbsoluteSize for a
-- label that grows with its text, TextBounds for one with a fixed box.
local function hug(target: GuiObject, label: TextLabel, marginX: number, marginY: number?, property: string?)
	local measure = property or "AbsoluteSize"
	local ruler = UiKit.frame(target, "Ruler", Color3.new(), UDim2.new(), UDim2.fromOffset(RULER, RULER)) -- measures how far the HUD is shrunk
	ruler.BackgroundTransparency = 1
	local function fit()
		local scale = ruler.AbsoluteSize.X / RULER
		if scale > 0 then
			local measured = (label :: any)[measure] / scale
			target.Size = UDim2.fromOffset(
				math.ceil(measured.X) + marginX,
				if marginY then math.ceil(measured.Y) + marginY else target.Size.Y.Offset
			)
		end
	end
	label:GetPropertyChangedSignal(measure):Connect(fit)
	ruler:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
end

-- A plate with one line of text, always as wide as that text. Returns the text.
function PostKit.namePlate(parent: Instance, name: string, position: UDim2, height: number, size: number): TextLabel
	local plate = PostKit.plate(parent, name, position, UDim2.fromOffset(NAME_MARGIN * 2, height))
	local label = PostKit.text(plate, "Text", "", size, colors.cream)
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Position = UDim2.fromOffset(NAME_MARGIN, 0)
	label.Size = UDim2.new(0, 0, 1, 0)
	hug(plate, label, NAME_MARGIN * 2)
	return label
end

-- A strip of paper with one line, as wide as that text, `left` pixels free before it (for an icon).
function PostKit.strip(parent: Instance, name: string, height: number, size: number, left: number): (Frame, TextLabel)
	local strip = PostKit.paper(parent, name, UDim2.new(), UDim2.fromOffset(left, height))
	local label = PostKit.text(strip, "Text", "", size, colors.ink)
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Position = UDim2.fromOffset(left, 0)
	label.Size = UDim2.new(0, 0, 1, 0)
	hug(strip, label, left + STRIP_MARGIN)
	return strip, label
end

-- A stack of paper.
function PostKit.paper(parent: Instance, name: string, position: UDim2, size: UDim2): Frame
	local paper = UiKit.frame(parent, name, colors.paper, position, size)
	round(paper, UDim.new(0, 2))
	Relief.over(paper, "Sheets", sprites.paper)
	return paper
end

-- One line (or a few) on a loose note that is as big as its text, e.g. a story line or a warning.
function PostKit.note(parent: Instance, name: string, position: UDim2, maxWidth: number, size: number, color: Color3): Note
	local root = PostKit.paper(parent, name, position, UDim2.new())
	root.BackgroundColor3 = color
	root.AnchorPoint = Vector2.new(0.5, 0)
	root.Rotation = -0.8
	root.Visible = false
	local label = PostKit.text(root, "Text", "", size, colors.ink, true)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextWrapped = true
	-- A box as wide as the note may get; the note itself is as big as the text in it.
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.new(0.5, 0, 0, NOTE_MARGIN.Y)
	label.Size = UDim2.fromOffset(maxWidth - NOTE_MARGIN.X * 2, NOTE_HEIGHT)
	hug(root, label, NOTE_MARGIN.X * 2, NOTE_MARGIN.Y * 2, "TextBounds")
	PostKit.pin(root).Position = UDim2.new(0.5, 0, 0, 1)
	return { root = root, label = label }
end

-- What makes a kind of object see-through.
local function transparencyOf(object: Instance): string?
	return if object:IsA("ImageLabel") then "ImageTransparency"
		elseif object:IsA("TextLabel") then "TextTransparency"
		elseif object:IsA("Frame") then "BackgroundTransparency"
		else nil
end

-- Fades something out with everything on it. Returns a function that stops and shows it again.
function PostKit.fadeOut(root: GuiObject, seconds: number, onDone: () -> ()): () -> ()
	local info = TweenInfo.new(seconds)
	local objects = root:GetDescendants()
	table.insert(objects, root)
	local before: { [Instance]: number } = {}
	local tweens: { Tween } = {}
	for _, object in objects do
		local property = transparencyOf(object)
		if property then
			before[object] = (object :: any)[property]
			local tween = TweenService:Create(object, info, { [property] = 1 } :: any)
			table.insert(tweens, tween)
			tween:Play()
		end
	end
	local stopped = false
	task.delay(seconds, function()
		if not stopped then
			onDone()
		end
	end)
	return function()
		stopped = true
		for _, tween in tweens do
			tween:Cancel()
		end
		for object, value in before do
			(object :: any)[transparencyOf(object) :: string] = value
		end
	end
end

local fades: { [Frame]: () -> () } = setmetatable({}, { __mode = "k" }) :: any -- notes fading out (or faded), and how to undo that

function PostKit.showNote(note: Note, text: string)
	local undo = fades[note.root]
	if undo then
		undo()
		fades[note.root] = nil
	end
	note.label.Text = text
	note.root.Visible = true
end

-- Fades a note out in `seconds` (nil: at once).
function PostKit.hideNote(note: Note, seconds: number?)
	if not seconds or not note.root.Visible then
		note.root.Visible = false
	elseif not fades[note.root] then
		fades[note.root] = PostKit.fadeOut(note.root, seconds, function()
			note.root.Visible = false
		end)
	end
end

-- A round brass gauge: ticks around a paper dial light up to `fraction`, a hand turns along.
function PostKit.gauge(parent: Instance, name: string, position: UDim2, diameter: number, caption: string): Gauge
	local root = UiKit.frame(parent, name, Color3.new(1, 1, 1), position, UDim2.fromOffset(diameter, diameter))
	round(root, UDim.new(1, 0))
	root.BackgroundTransparency = 1
	local rim = math.floor(diameter * 0.085)
	local dial = UiKit.frame(root, "Dial", colors.paper, UDim2.fromOffset(rim, rim), UDim2.new(1, -rim * 2, 1, -rim * 2))
	round(dial, UDim.new(1, 0))
	Relief.icon(dial, "Face", sprites.gaugeFace, UDim2.new(), UDim2.fromScale(1, 1))
	-- The brass ring sticks out a bit, and has its shadow below.
	local ring = Relief.icon(root, "Ring", sprites.gaugeRing, UDim2.fromScale(-0.06, -0.06), UDim2.fromScale(1.12, 1.16))
	ring.ZIndex = 5
	local glass = Relief.icon(root, "Glass", sprites.gaugeGlass, UDim2.fromScale(0.1, 0.1), UDim2.fromScale(0.8, 0.8))
	glass.ZIndex = 5

	local radius = diameter * 0.335
	local arc = math.rad(Post.gaugeSweep) * radius
	local tickSize = UDim2.fromOffset(math.max(2, math.floor(arc / Post.gaugeTicks) - 1), math.floor(diameter * 0.095))
	local ticks: { Frame } = {}
	local function placeAt(object: GuiObject, distance: number, angle: number)
		local turn = math.rad(angle)
		object.Position = UDim2.new(0.5, math.sin(turn) * distance, 0.5, -math.cos(turn) * distance)
		object.Rotation = angle
	end
	for index = 1, Post.gaugeTicks do
		local tick = UiKit.frame(root, "Tick", colors.paperDark, UDim2.new(), tickSize)
		tick.AnchorPoint = Vector2.new(0.5, 0.5)
		tick.ZIndex = 2
		placeAt(tick, radius, ((index - 0.5) / Post.gaugeTicks - 0.5) * Post.gaugeSweep)
		ticks[index] = tick
	end
	local hand = UiKit.frame(root, "Hand", colors.red, UDim2.new(), UDim2.fromOffset(4, math.floor(diameter * 0.15)))
	hand.AnchorPoint = Vector2.new(0.5, 0.5)
	hand.ZIndex = 3

	local value = PostKit.text(root, "Value", "", math.floor(diameter * 0.25), colors.ink, true)
	value.TextXAlignment = Enum.TextXAlignment.Center
	value.AnchorPoint = Vector2.new(0.5, 0.5)
	value.Position = UDim2.fromScale(0.5, 0.47)
	value.Size = UDim2.fromScale(0.6, 0.3)
	value.ZIndex = 4
	local captionLabel = PostKit.text(root, "Caption", caption, math.floor(diameter * 0.12), colors.ink)
	captionLabel.TextXAlignment = Enum.TextXAlignment.Center
	captionLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	captionLabel.Position = UDim2.fromScale(0.5, 0.72)
	captionLabel.Size = UDim2.fromScale(0.6, 0.14)
	captionLabel.ZIndex = 4

	-- The hand's place; tweened, so ticks and hand move together.
	local shown = Instance.new("NumberValue")
	shown.Name = "Shown"
	shown.Parent = root
	local lit = colors.green
	local target = -1
	local function draw()
		local count = math.ceil(shown.Value * Post.gaugeTicks - 0.01)
		for index, tick in ticks do
			tick.BackgroundColor3 = if index <= count then lit else colors.paperDark
		end
		placeAt(hand, radius, (shown.Value - 0.5) * Post.gaugeSweep)
	end
	shown.Changed:Connect(draw)
	draw()

	return {
		root = root,
		value = value,
		caption = captionLabel,
		set = function(fraction: number, color: Color3)
			local goal = math.clamp(fraction, 0, 1)
			if color ~= lit then
				lit = color
				draw()
			end
			if goal ~= target then
				target = goal
				local info = TweenInfo.new(Post.gaugeTime, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
				TweenService:Create(shown, info, { Value = goal }):Play()
			end
		end,
	}
end

-- A bar, a glass tube if it is high enough. `empty`: colour of the empty part (dark, for on a plate).
-- Returns the fill (move it with UiKit.setBar).
function PostKit.bar(parent: Instance, position: UDim2, size: UDim2, color: Color3, empty: Color3?): Frame
	local isTube = size.Y.Offset >= TUBE_FROM
	local track = UiKit.frame(parent, "Bar", empty or (if isTube then colors.shadow else colors.enamelLight), position, size)
	round(track, UDim.new(1, 0))
	local fill = UiKit.frame(track, "Fill", color, UDim2.new(), UDim2.fromScale(1, 1))
	round(fill, UDim.new(1, 0))
	if isTube then
		Relief.over(track, "Glass", sprites.tube, 2)
	end
	return fill
end

-- Green, or red when it is low.
function PostKit.healthColor(fraction: number): Color3
	return if fraction < Theme.lowHealth then colors.red else colors.green
end

-- A thick enamel button: red for the main choice, blue enamel (default) for the others.
function PostKit.button(parent: Instance, name: string, text: string, position: UDim2, size: UDim2, color: Color3?): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.AutoButtonColor = false
	button.BorderSizePixel = 0
	button.BackgroundColor3 = color or colors.enamel
	button.Position = position
	button.Size = size
	button.FontFace = fonts.body
	button.TextSize = 20
	button.TextColor3 = colors.cream
	button.Text = text
	button.Parent = parent
	round(button, UDim.new(0, Post.corner))
	Relief.raise(button)
	Relief.over(button, "Rim", sprites.rim)
	Relief.pressable(button)
	local shine = UiKit.frame(button, "Shine", Color3.new(1, 1, 1), UDim2.new(), UDim2.fromScale(1, 1))
	shine.BackgroundTransparency = 0.85
	shine.Visible = false
	round(shine, UDim.new(0, Post.corner))
	button.MouseEnter:Connect(function()
		shine.Visible = button.Active
	end)
	button.MouseLeave:Connect(function()
		shine.Visible = false
	end)
	return button
end

-- The wooden board every menu lies on (for UiKit.popIn). Clicks on it do not reach the game behind it.
local function newBoard(gui: ScreenGui, size: Vector2): Frame
	UiKit.backdrop(gui)
	local board = UiKit.frame(UiKit.page(gui), "Menu", colors.wood, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(size.X, size.Y))
	board.AnchorPoint = Vector2.new(0.5, 0.5)
	board.Active = true
	round(board, UDim.new(0, 14))
	Relief.over(board, "Wood", sprites.board)
	UiKit.fitToScreen(board)
	return board
end

-- The clipboard a menu hangs on: wood with a metal clip and a sheet of paper with a title.
-- Returns the board (for UiKit.popIn) and the paper (put the contents there).
function PostKit.clipboard(gui: ScreenGui, size: Vector2, title: string): (Frame, Frame)
	local board = newBoard(gui, size)
	local paper = PostKit.paper(board, "Paper", UDim2.fromOffset(18, 26), UDim2.new(1, -36, 1, -44))
	local titleLabel = PostKit.text(paper, "Title", title, 32, colors.ink, true)
	titleLabel.Position = UDim2.fromOffset(24, 16)
	titleLabel.Size = UDim2.new(1, -48, 0, 40)

	local clip = Relief.icon(board, "Clip", sprites.clip, UDim2.new(0.5, 0, 0, -22), UDim2.fromOffset(173, 72))
	clip.AnchorPoint = Vector2.new(0.5, 0)
	clip.ZIndex = 3
	return board, paper
end

-- A workbench seen from above, for menus where you make things: planks with an enamel name plate.
-- Returns the board (for UiKit.popIn) and the surface (put cards and sheets of paper there).
function PostKit.workSurface(gui: ScreenGui, size: Vector2, title: string, titleWidth: number): (Frame, Frame)
	local board = newBoard(gui, size)
	local surface = UiKit.frame(board, "Surface", colors.plank, UDim2.fromOffset(18, 18), UDim2.new(1, -36, 1, -36))
	local planks = Relief.icon(surface, "Planks", sprites.planks, UDim2.new(), UDim2.fromScale(1, 1))
	planks.ZIndex = 0
	Relief.over(surface, "Edge", sprites.sunken)
	local name = PostKit.plate(surface, "TitlePlate", UDim2.fromOffset(20, 14), UDim2.fromOffset(titleWidth, 46))
	local label = PostKit.text(name, "Title", title, 28, colors.cream, true)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.Position = UDim2.fromOffset(0, 2)
	label.Size = UDim2.fromScale(1, 1)
	return board, surface
end

-- A paper tag with a small icon and an amount. `kind`: "Coins" or "Scrap". Returns the amount.
function PostKit.money(parent: Instance, name: string, position: UDim2, size: UDim2, kind: string): TextLabel
	local tag = PostKit.paper(parent, name, position, size)
	local isCoin = kind == "Coins"
	local mark = Relief.icon(tag, "Icon", if isCoin then sprites.coin else sprites.scrap, UDim2.new(0, 25, 0.5, 1), UDim2.fromOffset(32, 34))
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	local amount = PostKit.text(tag, "Amount", "…", 25, colors.ink, true)
	amount.TextXAlignment = Enum.TextXAlignment.Right
	amount.Position = UDim2.fromOffset(44, 2)
	amount.Size = UDim2.new(1, -58, 1, 0)
	return amount
end

-- What you have, on a tag stuck to the top edge of a menu, left of the close button.
function PostKit.purse(board: Frame, kind: string): TextLabel
	local amount = PostKit.money(board, "Purse", UDim2.new(1, -52, 0, -14), UDim2.fromOffset(176, 40), kind)
	local tag = amount.Parent :: Frame
	tag.AnchorPoint = Vector2.new(1, 0)
	tag.ZIndex = 4
	return amount
end

-- A scrolling list, or a grid when `cell` gives the size of its cards.
function PostKit.list(parent: Instance, name: string, position: UDim2, size: UDim2, cell: Vector2?): ScrollingFrame
	local list = Instance.new("ScrollingFrame")
	list.Name = name
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = position
	list.Size = size
	list.ScrollBarThickness = 7
	list.ScrollBarImageColor3 = colors.brassDark
	list.CanvasSize = UDim2.new()
	list.Parent = parent
	local padding = Instance.new("UIPadding") -- room for the border of a chosen card
	padding.PaddingTop = UDim.new(0, 4)
	padding.PaddingBottom = UDim.new(0, 4)
	padding.PaddingLeft = UDim.new(0, 4)
	padding.PaddingRight = UDim.new(0, 12)
	padding.Parent = list
	local layout: UIGridStyleLayout
	if cell then
		local grid = Instance.new("UIGridLayout")
		grid.CellSize = UDim2.fromOffset(cell.X, cell.Y)
		grid.CellPadding = UDim2.fromOffset(8, 8)
		layout = grid
	else
		local rows = Instance.new("UIListLayout")
		rows.Padding = UDim.new(0, Post.listGap)
		layout = rows
	end
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	-- The canvas is as high as the contents (AutomaticCanvasSize cuts off the last row in a shrunken menu).
	local function fit()
		list.CanvasSize = UDim2.fromOffset(0, math.ceil(layout.AbsoluteContentSize.Y / UiKit.menuScale(list)) + 10)
	end
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
	fit()
	return list
end

-- A thick card that is not a button, e.g. a row of a list.
function PostKit.tile(parent: Instance, name: string, position: UDim2, size: UDim2, color: Color3?): Frame
	local tile = UiKit.frame(parent, name, color or colors.card, position, size)
	round(tile, UDim.new(0, Post.corner))
	Relief.raise(tile)
	return tile
end

-- A hollow in the wood, for a place where nothing lies yet.
function PostKit.hollow(parent: Instance, name: string, position: UDim2, size: UDim2): Frame
	local hollow = UiKit.frame(parent, name, colors.shadow, position, size)
	hollow.BackgroundTransparency = 0.55
	round(hollow, UDim.new(0, Post.corner))
	Relief.setSunken(hollow, true)
	return hollow
end

-- A coloured stripe along the left side of a card.
function PostKit.stripe(card: GuiObject, color: Color3, width: number): Frame
	return UiKit.frame(card, "Stripe", color, UDim2.fromOffset(0, 4), UDim2.new(0, width, 1, -8))
end

-- A cut stone in a colour, e.g. of a rarity. `middle`: where its middle is.
function PostKit.gem(parent: Instance, middle: UDim2, size: number, color: Color3): ImageLabel
	local gem = Relief.icon(parent, "Gem", sprites.gem, middle, UDim2.fromOffset(size, size * 1.08))
	gem.AnchorPoint = Vector2.new(0.5, 0.5)
	gem.ImageColor3 = color
	return gem
end

-- A round stone with a number. Colour it with the BackgroundColor3 of the frame. Returns both.
function PostKit.stone(parent: Instance, middle: UDim2, size: number, text: string): (Frame, TextLabel)
	local stone = UiKit.frame(parent, "Stone", colors.green, middle, UDim2.fromOffset(size, size))
	stone.AnchorPoint = Vector2.new(0.5, 0.5)
	round(stone, UDim.new(1, 0))
	-- The pictures are 64 x 68 around a stone of 56.
	local at, area = UDim2.fromScale(-4 / 56, -4 / 56), UDim2.fromScale(64 / 56, 68 / 56)
	local lip = Relief.icon(stone, "Lip", sprites.stoneLip, at, area)
	lip.ZIndex = 0
	Relief.icon(stone, "Light", sprites.stone, at, area)
	local function tint()
		lip.ImageColor3 = stone.BackgroundColor3:Lerp(colors.shadow, 0.5)
	end
	stone:GetPropertyChangedSignal("BackgroundColor3"):Connect(tint)
	tint()
	local number = PostKit.text(stone, "Number", text, math.floor(size * 0.48), colors.cream)
	number.TextXAlignment = Enum.TextXAlignment.Center
	number.Size = UDim2.fromScale(1, 1)
	number.ZIndex = 2
	PostKit.outline(number)
	return stone, number
end

-- A card you can click, e.g. a chest or a weapon; `PostKit.choose` marks the chosen one.
function PostKit.card(parent: Instance, name: string, position: UDim2, size: UDim2): TextButton
	local card = Instance.new("TextButton")
	card.Name = name
	card.Text = ""
	card.AutoButtonColor = true
	card.BorderSizePixel = 0
	card.BackgroundColor3 = colors.card
	card.Position = position
	card.Size = size
	card.Parent = parent
	round(card, UDim.new(0, Post.corner))
	UiKit.border(card, colors.paperDark, 1)
	Relief.raise(card)
	Relief.pressable(card)
	return card
end

function PostKit.choose(card: GuiObject, chosen: boolean)
	card.BackgroundColor3 = if chosen then colors.note else colors.card
	local border = card:FindFirstChildOfClass("UIStroke")
	if border then
		border.Color = if chosen then colors.red else colors.paperDark
		border.Thickness = if chosen then 3 else 1
	end
	Relief.setSunken(card, chosen)
end

-- Switches an enamel button on (in `color`) or off (grey, no clicks).
function PostKit.setEnabled(button: TextButton, enabled: boolean, color: Color3)
	button.Active = enabled
	button.BackgroundColor3 = if enabled then color else colors.inkMuted
	button.TextColor3 = if not enabled then colors.creamMuted elseif color == colors.gold then colors.ink else colors.cream
end

-- What someone in the world says: a note of paper `lift` studs above `anchor`. Returns it (switched
-- off) and its text. `forward`: studs towards the camera, so nothing hangs in front of it.
function PostKit.speech(anchor: BasePart, lift: number, forward: number?): (BillboardGui, TextLabel)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Speech"
	gui.Size = UDim2.fromOffset(300, 78 + SPEECH_TAIL.Y)
	gui.StudsOffset = Vector3.new(0, lift, forward or 0)
	gui.MaxDistance = 60
	gui.LightInfluence = 0
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Adornee = anchor
	gui.Enabled = false
	local paper = PostKit.paper(gui, "Paper", UDim2.fromOffset(2, 2), UDim2.new(1, -4, 1, -4 - SPEECH_TAIL.Y))
	local tail = Relief.icon(gui, "Tail", sprites.speechTail, UDim2.new(0.5, 0, 1, -SPEECH_TAIL.Y - 3), UDim2.fromOffset(SPEECH_TAIL.X, SPEECH_TAIL.Y))
	tail.AnchorPoint = Vector2.new(0.5, 0)
	tail.ImageColor3 = colors.paper
	tail.ZIndex = 2
	local label = PostKit.text(paper, "Text", "", 18, colors.ink)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextWrapped = true
	label.Position = UDim2.fromOffset(12, 4)
	label.Size = UDim2.new(1, -24, 1, -8)
	gui.Parent = anchor
	return gui, label
end

-- Several lines of normal text, from the top.
function PostKit.paragraph(parent: Instance, name: string, size: number, color: Color3, position: UDim2, area: UDim2): TextLabel
	local label = PostKit.text(parent, name, "", size, color)
	label.TextWrapped = true
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.Position = position
	label.Size = area
	return label
end

-- Removes everything drawn in a container (its layout stays).
function PostKit.clear(container: Instance)
	for _, child in container:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

-- The red button on the corner of a menu. Modal frees the mouse in first person.
function PostKit.closeButton(board: GuiObject, onClose: () -> ()): TextButton
	local close = PostKit.button(board, "Close", "X", UDim2.new(1, -10, 0, 10), UDim2.fromOffset(46, 46), colors.red)
	close.AnchorPoint = Vector2.new(0.5, 0.5)
	close.Modal = true
	close.ZIndex = 10
	close.Activated:Connect(onClose)
	return close
end

-- A paper card with a big value and a small caption under it, and a stripe in its own colour. Returns
-- both labels.
function PostKit.statCard(parent: Instance, name: string, position: UDim2, size: UDim2, stripe: Color3): (TextLabel, TextLabel)
	local card = UiKit.frame(parent, name, colors.card, position, size)
	round(card, UDim.new(0, Post.corner))
	Relief.raise(card)
	UiKit.frame(card, "Stripe", stripe, UDim2.fromOffset(0, 4), UDim2.new(0, 6, 1, -8))
	local value = PostKit.text(card, "Value", "", 26, colors.ink, true)
	value.TextXAlignment = Enum.TextXAlignment.Center
	value.Position = UDim2.fromOffset(0, 8)
	value.Size = UDim2.new(1, 0, 0.5, 0)
	local caption = PostKit.text(card, "Caption", "", 15, colors.inkMuted)
	caption.TextXAlignment = Enum.TextXAlignment.Center
	caption.AnchorPoint = Vector2.new(0, 1)
	caption.Position = UDim2.new(0, 0, 1, -6)
	caption.Size = UDim2.new(1, 0, 0, 20)
	return value, caption
end

-- The face of a player in a brass ring; fill it with PostKit.setPortrait.
function PostKit.portrait(parent: Instance, position: UDim2, size: number): ImageLabel
	local face = Instance.new("ImageLabel")
	face.Name = "Portrait"
	face.BorderSizePixel = 0
	face.BackgroundColor3 = colors.sea
	face.Position = position
	face.Size = UDim2.fromOffset(size, size)
	face.Parent = parent
	round(face, UDim.new(1, 0))
	UiKit.border(face, colors.brass, 3)
	return face
end

function PostKit.setPortrait(face: ImageLabel, owner: Player)
	face.Image = `rbxthumb://type=AvatarHeadShot&id={math.max(owner.UserId, 1)}&w=100&h=100`
end

-- A round badge with a tier letter.
function PostKit.tierBadge(parent: Instance, tierId: string, color: Color3, position: UDim2, size: UDim2): TextLabel
	local badge = PostKit.text(parent, "Tier", tierId, math.floor(size.Y.Offset * 0.7), colors.cream)
	badge.TextXAlignment = Enum.TextXAlignment.Center
	badge.BackgroundTransparency = 0
	badge.BackgroundColor3 = color
	badge.BorderSizePixel = 0
	badge.Position = position
	badge.Size = size
	round(badge, UDim.new(1, 0))
	Relief.shade(badge, 0, UDim.new(1, 0))
	local rim = UiKit.border(badge, color, 1.5)
	local function tint()
		rim.Color = badge.BackgroundColor3:Lerp(colors.shadow, 0.5)
	end
	badge:GetPropertyChangedSignal("BackgroundColor3"):Connect(tint)
	tint()
	PostKit.outline(badge)
	return badge
end

-- A red ink stamp ("KLAAR"). With `animate` it slaps onto the paper.
function PostKit.stamp(parent: Instance, text: string, position: UDim2, size: UDim2, animate: boolean?, color: Color3?): TextLabel
	local ink = color or colors.red
	local stamp = PostKit.text(parent, "Stamp", text, math.floor(size.Y.Offset * 0.55), ink)
	stamp.TextXAlignment = Enum.TextXAlignment.Center
	stamp.AnchorPoint = Vector2.new(0.5, 0.5)
	stamp.Position = position
	stamp.Size = size
	stamp.Rotation = -6
	stamp.ZIndex = 5
	round(stamp, UDim.new(0, 3))
	UiKit.border(stamp, ink, 3)
	if animate then
		local scale = Instance.new("UIScale")
		scale.Scale = 2.2
		scale.Parent = stamp
		stamp.TextTransparency = 1
		local info = TweenInfo.new(Post.stampTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(scale, info, { Scale = 1 }):Play()
		TweenService:Create(stamp, info, { TextTransparency = 0 }):Play()
	end
	return stamp
end

-- A red pin at the top of something that hangs on the board.
function PostKit.pin(target: GuiObject): ImageLabel
	local pin = Relief.icon(target, "Pin", sprites.pin, UDim2.new(0.5, 0, 0, 9), UDim2.fromOffset(42, 42))
	pin.AnchorPoint = Vector2.new(0.5, 0.5)
	pin.ZIndex = 4
	return pin
end

-- A photo hung up with a red pin. Returns the photo and the window inside its white border, which
-- leaves `bottom` pixels free under it (default: enough for the caption).
function PostKit.photo(parent: Instance, name: string, position: UDim2, size: UDim2, caption: string?, bottom: number?): (Frame, Frame)
	local photo = UiKit.frame(parent, name, Color3.new(1, 1, 1), position, size)
	Relief.over(photo, "Sheets", sprites.paper)
	local space = bottom or (if caption then 46 else 12)
	local window = UiKit.frame(photo, "Window", colors.blue, UDim2.fromOffset(12, 12), UDim2.new(1, -24, 1, -12 - space))
	window.ClipsDescendants = true
	UiKit.gradient(window, Color3.fromRGB(146, 184, 196), Color3.fromRGB(216, 208, 170))
	Relief.over(window, "Edge", sprites.sunken, 2)
	if caption then
		local label = PostKit.text(photo, "Caption", caption, 22, colors.ink, true)
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.AnchorPoint = Vector2.new(0, 1)
		label.Position = UDim2.fromScale(0, 1)
		label.Size = UDim2.new(1, 0, 0, 44)
	end
	PostKit.pin(photo)
	return photo, window
end

-- Lets a photo sway for a moment, e.g. when it shows something new.
function PostKit.sway(photo: GuiObject)
	photo.Rotation = Post.swayAngle
	local info = TweenInfo.new(0.7, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out)
	TweenService:Create(photo, info, { Rotation = 0 }):Play()
end

return PostKit
