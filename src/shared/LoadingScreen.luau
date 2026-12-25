--!strict
-- The dark screen while travelling between places: a small shining lighthouse with the destination on
-- a paper note under it. The same screen is used when leaving (TeleportScreenController) and when
-- arriving (src/first/ArrivalScreen), so it looks like one. Runs very early: needs only Config.

local TweenService = game:GetService("TweenService")

local Places = require(script.Parent.Config.Places)
local Theme = require(script.Parent.Config.UiTheme)
local UiImages = require(script.Parent.Config.UiImages)

local LoadingScreen = {}

local colors = Theme.post.colors
local fonts = Theme.post.fonts
local BEAM_SIZE = Vector2.new(620, 34)
local LAMP_Y = -168 -- pixels from the middle of the screen
local TOWER = { 46, 52, 58, 64, 70 } -- width of its white and red rings, from top to bottom
local RING_HEIGHT = 26
local PICTURE = { size = Vector2.new(260, 320), lampY = 92 } -- of the drawn lighthouse
local NOTE_HEIGHT, NOTE_MARGIN = 96, 40

local function centered(parent: Instance, name: string, class: string, y: number, size: UDim2): any
	local object = Instance.new(class :: any) :: any
	object.Name = name
	object.AnchorPoint = Vector2.new(0.5, 0.5)
	object.Position = UDim2.new(0.5, 0, 0.5, y)
	object.Size = size
	object.BorderSizePixel = 0
	object.Parent = parent
	return object
end

-- `destination`: e.g. "Vulkaanvuurtoren (Normaal)"; "" shows only the name of the game.
function LoadingScreen.build(destination: string): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = "LoadingScreen"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 1000
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local shade = Instance.new("Frame")
	shade.Name = "Shade"
	shade.Active = true
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = Color3.new(1, 1, 1)
	shade.BorderSizePixel = 0
	shade.Parent = gui
	local night = Instance.new("UIGradient")
	night.Rotation = 90
	night.Color = ColorSequence.new(colors.enamel, colors.shadow)
	night.Parent = shade
	-- Simple blocks until the drawn lighthouse is there; it covers them completely.
	local blocks = Instance.new("Frame")
	blocks.Name = "Blocks"
	blocks.BackgroundTransparency = 1
	blocks.Size = UDim2.fromScale(1, 1)
	blocks.ZIndex = 2
	blocks.Parent = shade

	local function block(name: string, y: number, width: number, height: number, color: Color3, parent: Instance?): Frame
		local frame = centered(parent or blocks, name, "Frame", y, UDim2.fromOffset(width, height)) :: Frame
		frame.BackgroundColor3 = color
		return frame
	end
	-- The light shines to both sides.
	local beam = block("Beam", LAMP_Y, BEAM_SIZE.X, BEAM_SIZE.Y, colors.note, shade)
	beam.BackgroundTransparency = 0.75
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	fade.Parent = beam
	block("Roof", LAMP_Y - 26, 40, 12, colors.red)
	block("RoofTop", LAMP_Y - 37, 18, 10, colors.red)
	block("Lamp", LAMP_Y, 30, 40, colors.note)
	block("Gallery", LAMP_Y + 32, 60, 12, colors.metal)
	local y = LAMP_Y + 38
	for index, width in TOWER do
		block("Ring", y + RING_HEIGHT / 2, width, RING_HEIGHT, if index % 2 == 1 then colors.paper else colors.red)
		y += RING_HEIGHT
	end
	block("Rock", y + 14, 110, 20, colors.enamelLight)

	local picture = centered(shade, "Lighthouse", "ImageLabel", LAMP_Y + PICTURE.size.Y / 2 - PICTURE.lampY, UDim2.fromOffset(PICTURE.size.X, PICTURE.size.Y)) :: ImageLabel
	picture.BackgroundTransparency = 1
	picture.ZIndex = 2
	picture.Image = UiImages.sprites.tower.image

	-- A stack of paper as wide as the text on it.
	local note = block("Note", 118, 300, NOTE_HEIGHT, colors.paper, shade)
	note.Rotation = -0.8
	note.ZIndex = 3
	local sheet = UiImages.sprites.paper
	local sheets = centered(note, "Sheets", "ImageLabel", 0, UDim2.new(1, sheet.margin * 2, 1, sheet.margin * 2)) :: ImageLabel
	sheets.BackgroundTransparency = 1
	sheets.Image = sheet.image
	sheets.ScaleType = Enum.ScaleType.Slice
	sheets.SliceCenter = sheet.slice :: Rect
	sheets.SliceScale = UiImages.scale
	sheets.ZIndex = 0
	local function line(name: string, text: string, font: Font, size: number, color: Color3, y: number): TextLabel
		local label = Instance.new("TextLabel")
		label.Name = name
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromOffset(0, y)
		label.Size = UDim2.new(1, 0, 0, size + 10)
		label.FontFace = font
		label.TextSize = size
		label.TextColor3 = color
		label.Text = text
		label.Parent = note
		return label
	end
	local title = line("Title", if destination == "" then "Last Lighthouse" else `Op weg naar {destination}`, fonts.typed, 30, colors.ink, 14)
	line("Hint", "Even geduld…", fonts.body, 18, colors.inkMuted, 54)
	-- Long destinations fit on a phone too.
	local scale = Instance.new("UIScale")
	scale.Scale = math.clamp(workspace.CurrentCamera.ViewportSize.X / Theme.hudSize.X, Theme.hudMinScale, 1)
	scale.Parent = note
	local function fit()
		note.Size = UDim2.fromOffset(math.max(260, title.TextBounds.X / scale.Scale + NOTE_MARGIN * 2), NOTE_HEIGHT)
	end
	title:GetPropertyChangedSignal("TextBounds"):Connect(fit)
	fit()

	local pulse = TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	TweenService:Create(beam, pulse, { BackgroundTransparency = 0.25 }):Play()
	return gui
end

-- Fades the screen out and removes it.
function LoadingScreen.remove(gui: ScreenGui)
	local info = TweenInfo.new(Places.screenFade)
	for _, object in gui:GetDescendants() do
		if object:IsA("Frame") then
			TweenService:Create(object, info, { BackgroundTransparency = 1 }):Play()
		elseif object:IsA("ImageLabel") then
			TweenService:Create(object, info, { ImageTransparency = 1 }):Play()
		elseif object:IsA("TextLabel") then
			TweenService:Create(object, info, { TextTransparency = 1 }):Play()
		elseif object:IsA("UIStroke") then
			TweenService:Create(object, info, { Transparency = 1 }):Play()
		end
	end
	task.delay(Places.screenFade, function()
		gui:Destroy()
	end)
end

return LoadingScreen
