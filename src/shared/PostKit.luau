--!strict
-- Building blocks of the "Wachtpost" look (colours in Config/UiTheme.post): brass gauges, enamel
-- plates, paper notes, the clipboard every menu hangs on, stamps and photos.
-- General helpers (scaling, bars, number format) stay in UiKit.

local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Config.UiTheme)
local UiKit = require(script.Parent.UiKit)

local Post = Theme.post
local colors = Post.colors
local fonts = Post.fonts

local PostKit = {}

export type Gauge = {
	root: Frame,
	value: TextLabel,
	caption: TextLabel,
	set: (fraction: number, color: Color3) -> (),
}

local function round(target: GuiObject, radius: UDim)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = target
end

local function pad(target: GuiObject, x: number, y: number)
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, x)
	padding.PaddingRight = UDim.new(0, x)
	padding.PaddingTop = UDim.new(0, y)
	padding.PaddingBottom = UDim.new(0, y)
	padding.Parent = target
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

-- The cream line just inside the edge of an enamel plate.
local function addRim(plate: GuiObject)
	local rim = Instance.new("Frame")
	rim.Name = "Rim"
	rim.BackgroundTransparency = 1
	rim.Position = UDim2.fromOffset(4, 4)
	rim.Size = UDim2.new(1, -8, 1, -8)
	rim.Parent = plate
	round(rim, UDim.new(0, Post.corner - 2))
	UiKit.border(rim, colors.cream, 2)
end

-- An enamel plate, e.g. behind the lighthouse's health.
function PostKit.plate(parent: Instance, name: string, position: UDim2, size: UDim2, color: Color3?): Frame
	local plate = UiKit.frame(parent, name, color or colors.enamel, position, size)
	round(plate, UDim.new(0, Post.corner))
	addRim(plate)
	return plate
end

-- A piece of paper.
function PostKit.paper(parent: Instance, name: string, position: UDim2, size: UDim2): Frame
	local paper = UiKit.frame(parent, name, colors.paper, position, size)
	round(paper, UDim.new(0, 2))
	UiKit.border(paper, colors.paperDark, 1)
	return paper
end

-- One line (or a few) on a loose note that is as big as its text, e.g. a story line or a warning.
function PostKit.note(parent: Instance, name: string, position: UDim2, maxWidth: number, size: number, color: Color3): TextLabel
	local note = PostKit.text(parent, name, "", size, colors.ink, true)
	note.BackgroundColor3 = color
	note.BackgroundTransparency = 0
	note.BorderSizePixel = 0
	note.TextXAlignment = Enum.TextXAlignment.Center
	note.TextWrapped = true
	note.AutomaticSize = Enum.AutomaticSize.XY
	note.AnchorPoint = Vector2.new(0.5, 0)
	note.Position = position
	note.Rotation = -0.8
	note.Visible = false
	pad(note, 26, 12)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(maxWidth, math.huge)
	limit.Parent = note
	return note
end

function PostKit.showNote(note: TextLabel, text: string)
	note.Text = text
	note.TextTransparency = 0
	note.BackgroundTransparency = 0
	note.Visible = true
end

-- Fades a note out in `seconds` (nil: at once).
function PostKit.hideNote(note: TextLabel, seconds: number?)
	if not seconds then
		note.Visible = false
		return
	end
	local tween = TweenService:Create(note, TweenInfo.new(seconds), { TextTransparency = 1, BackgroundTransparency = 1 })
	tween.Completed:Connect(function(state: Enum.PlaybackState)
		if state == Enum.PlaybackState.Completed and note.TextTransparency >= 1 then
			note.Visible = false
		end
	end)
	tween:Play()
end

-- A round brass gauge: ticks around a paper dial light up to `fraction`, a hand turns along.
function PostKit.gauge(parent: Instance, name: string, position: UDim2, diameter: number, caption: string): Gauge
	local root = UiKit.frame(parent, name, Color3.new(1, 1, 1), position, UDim2.fromOffset(diameter, diameter))
	round(root, UDim.new(1, 0))
	UiKit.gradient(root, colors.brass, colors.brassDark, 60)
	UiKit.border(root, colors.shadow, 2)
	local rim = math.floor(diameter * 0.055)
	local dial = UiKit.frame(root, "Dial", colors.paper, UDim2.fromOffset(rim, rim), UDim2.new(1, -rim * 2, 1, -rim * 2))
	round(dial, UDim.new(1, 0))

	local radius = diameter * 0.385
	local arc = math.rad(Post.gaugeSweep) * radius
	local tickSize = UDim2.fromOffset(math.max(2, math.floor(arc / Post.gaugeTicks) - 1), math.floor(diameter * 0.1))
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
	local hand = UiKit.frame(root, "Hand", colors.ink, UDim2.new(), UDim2.fromOffset(4, math.floor(diameter * 0.15)))
	hand.AnchorPoint = Vector2.new(0.5, 0.5)
	hand.ZIndex = 3

	local value = PostKit.text(root, "Value", "", math.floor(diameter * 0.27), colors.ink, true)
	value.TextXAlignment = Enum.TextXAlignment.Center
	value.AnchorPoint = Vector2.new(0.5, 0.5)
	value.Position = UDim2.fromScale(0.5, 0.47)
	value.Size = UDim2.fromScale(0.6, 0.3)
	value.ZIndex = 4
	local captionLabel = PostKit.text(root, "Caption", caption, math.floor(diameter * 0.12), colors.ink)
	captionLabel.TextXAlignment = Enum.TextXAlignment.Center
	captionLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	captionLabel.Position = UDim2.fromScale(0.5, 0.67)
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

-- A bar on a plate. Returns the fill (move it with UiKit.setBar).
function PostKit.bar(parent: Instance, position: UDim2, size: UDim2, color: Color3): Frame
	local track = UiKit.frame(parent, "Bar", colors.enamelLight, position, size)
	return UiKit.frame(track, "Fill", color, UDim2.new(), UDim2.fromScale(1, 1))
end

-- Green, or red when it is low.
function PostKit.healthColor(fraction: number): Color3
	return if fraction < Theme.lowHealth then colors.red else colors.green
end

-- An enamel button: red for the main choice, blue enamel (default) for the others.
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
	UiKit.border(button, colors.shadow, 1)
	addRim(button)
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

-- The clipboard a menu hangs on: wood with a metal clip and a sheet of paper with a title.
-- Returns the board (for UiKit.popIn) and the paper (put the contents there).
function PostKit.clipboard(gui: ScreenGui, size: Vector2, title: string): (Frame, Frame)
	UiKit.backdrop(gui)
	local board = UiKit.frame(gui, "Menu", colors.wood, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(size.X, size.Y))
	board.AnchorPoint = Vector2.new(0.5, 0.5)
	board.Active = true -- clicks on the board do not reach the game behind it
	round(board, UDim.new(0, 12))
	UiKit.border(board, colors.shadow, 2)
	UiKit.fitToScreen(board)

	local paper = PostKit.paper(board, "Paper", UDim2.fromOffset(18, 26), UDim2.new(1, -36, 1, -44))
	local titleLabel = PostKit.text(paper, "Title", title, 32, colors.ink, true)
	titleLabel.Position = UDim2.fromOffset(24, 16)
	titleLabel.Size = UDim2.new(1, -48, 0, 40)

	local clip = UiKit.frame(board, "Clip", colors.metal, UDim2.new(0.5, 0, 0, -16), UDim2.fromOffset(150, 48))
	clip.AnchorPoint = Vector2.new(0.5, 0)
	clip.ZIndex = 3
	round(clip, UDim.new(0, 8))
	UiKit.gradient(clip, colors.metal:Lerp(Color3.new(1, 1, 1), 0.4), colors.metal:Lerp(Color3.new(), 0.2))
	return board, paper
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

-- A paper card with a big value and a small caption under it. Returns both labels.
function PostKit.statCard(parent: Instance, name: string, position: UDim2, size: UDim2): (TextLabel, TextLabel)
	local card = UiKit.frame(parent, name, colors.card, position, size)
	UiKit.border(card, colors.paperDark, 1)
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
	PostKit.outline(badge)
	return badge
end

-- A red ink stamp ("KLAAR"). With `animate` it slaps onto the paper.
function PostKit.stamp(parent: Instance, text: string, position: UDim2, size: UDim2, animate: boolean?): TextLabel
	local stamp = PostKit.text(parent, "Stamp", text, math.floor(size.Y.Offset * 0.55), colors.red)
	stamp.TextXAlignment = Enum.TextXAlignment.Center
	stamp.AnchorPoint = Vector2.new(0.5, 0.5)
	stamp.Position = position
	stamp.Size = size
	stamp.Rotation = -6
	stamp.ZIndex = 5
	round(stamp, UDim.new(0, 3))
	UiKit.border(stamp, colors.red, 3)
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

-- A photo hung up with a red pin. Returns the photo and the window inside its white border, which
-- leaves `bottom` pixels free under it (default: enough for the caption).
function PostKit.photo(parent: Instance, name: string, position: UDim2, size: UDim2, caption: string?, bottom: number?): (Frame, Frame)
	local photo = UiKit.frame(parent, name, Color3.new(1, 1, 1), position, size)
	UiKit.border(photo, colors.paperDark, 1)
	local space = bottom or (if caption then 46 else 12)
	local window = UiKit.frame(photo, "Window", colors.blue, UDim2.fromOffset(12, 12), UDim2.new(1, -24, 1, -12 - space))
	window.ClipsDescendants = true
	UiKit.gradient(window, Color3.fromRGB(146, 184, 196), Color3.fromRGB(216, 208, 170))
	if caption then
		local label = PostKit.text(photo, "Caption", caption, 22, colors.ink, true)
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.AnchorPoint = Vector2.new(0, 1)
		label.Position = UDim2.fromScale(0, 1)
		label.Size = UDim2.new(1, 0, 0, 44)
	end
	local pin = UiKit.frame(photo, "Pin", colors.red, UDim2.new(0.5, 0, 0, 2), UDim2.fromOffset(22, 22))
	pin.AnchorPoint = Vector2.new(0.5, 0.5)
	pin.ZIndex = 4
	round(pin, UDim.new(1, 0))
	return photo, window
end

-- Lets a photo sway for a moment, e.g. when it shows something new.
function PostKit.sway(photo: GuiObject)
	photo.Rotation = Post.swayAngle
	local info = TweenInfo.new(0.7, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out)
	TweenService:Create(photo, info, { Rotation = 0 }):Play()
end

return PostKit
