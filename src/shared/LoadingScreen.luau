--!strict
-- The dark screen while travelling between places: a small shining lighthouse with the destination on
-- a paper note under it. The same screen is used when leaving (TeleportScreenController) and when
-- arriving (src/first/ArrivalScreen), so it looks like one. Runs very early: needs only Config.

local TweenService = game:GetService("TweenService")

local Places = require(script.Parent.Config.Places)
local Theme = require(script.Parent.Config.UiTheme)

local LoadingScreen = {}

local colors = Theme.post.colors
local fonts = Theme.post.fonts
local BEAM_SIZE = Vector2.new(620, 34)
local LAMP_Y = -168 -- pixels from the middle of the screen
local TOWER = { 46, 52, 58, 64, 70 } -- width of its white and red rings, from top to bottom
local RING_HEIGHT = 22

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

	local shade = Instance.new("Frame")
	shade.Name = "Shade"
	shade.Active = true
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = colors.shadow
	shade.BorderSizePixel = 0
	shade.Parent = gui

	local function block(name: string, y: number, width: number, height: number, color: Color3): Frame
		local frame = centered(shade, name, "Frame", y, UDim2.fromOffset(width, height)) :: Frame
		frame.BackgroundColor3 = color
		return frame
	end
	-- The light shines to both sides.
	local beam = block("Beam", LAMP_Y, BEAM_SIZE.X, BEAM_SIZE.Y, colors.note)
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
	block("Gallery", LAMP_Y + 24, 60, 8, colors.metal)
	local y = LAMP_Y + 28
	for index, width in TOWER do
		block("Ring", y + RING_HEIGHT / 2, width, RING_HEIGHT, if index % 2 == 1 then colors.paper else colors.red)
		y += RING_HEIGHT
	end
	block("Rock", y + 7, 120, 14, colors.enamelLight)

	local note = block("Note", 70, 0, 96, colors.paper)
	note.AutomaticSize = Enum.AutomaticSize.X
	note.Rotation = -0.8
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 40)
	padding.PaddingRight = UDim.new(0, 40)
	padding.Parent = note
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = note
	local function line(name: string, text: string, font: Font, size: number, color: Color3, order: number)
		local label = Instance.new("TextLabel")
		label.Name = name
		label.BackgroundTransparency = 1
		label.AutomaticSize = Enum.AutomaticSize.X
		label.Size = UDim2.fromOffset(0, size + 10)
		label.FontFace = font
		label.TextSize = size
		label.TextColor3 = color
		label.Text = text
		label.LayoutOrder = order
		label.Parent = note
	end
	line("Title", if destination == "" then "Last Lighthouse" else `Op weg naar {destination}`, fonts.typed, 30, colors.ink, 1)
	line("Hint", "Even geduld…", fonts.body, 18, colors.inkMuted, 2)
	-- Long destinations fit on a phone too.
	local scale = Instance.new("UIScale")
	scale.Scale = math.clamp(workspace.CurrentCamera.ViewportSize.X / Theme.hudSize.X, Theme.hudMinScale, 1)
	scale.Parent = note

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
