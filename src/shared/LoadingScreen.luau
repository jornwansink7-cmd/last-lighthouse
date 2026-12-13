--!strict
-- The dark screen while travelling between places: a small shining lighthouse lamp with the
-- destination under it. The same screen is used when leaving (TeleportScreenController) and when
-- arriving (src/first/ArrivalScreen), so it looks like one.

local TweenService = game:GetService("TweenService")

local Places = require(script.Parent.Config.Places)
local Theme = require(script.Parent.Config.UiTheme)

local LoadingScreen = {}

local LAMP_SIZE = 56
local GLOW_SIZE = 110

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
	shade.BackgroundColor3 = Theme.colors.panel
	shade.BorderSizePixel = 0
	shade.Parent = gui

	-- Diamonds, like the wave lantern in the HUD.
	local glow = centered(shade, "Glow", "Frame", -70, UDim2.fromOffset(GLOW_SIZE, GLOW_SIZE)) :: Frame
	glow.Rotation = 45
	glow.BackgroundColor3 = Theme.colors.waveLight
	glow.BackgroundTransparency = 0.9
	local lamp = centered(shade, "Lamp", "Frame", -70, UDim2.fromOffset(LAMP_SIZE, LAMP_SIZE)) :: Frame
	lamp.Rotation = 45
	lamp.BackgroundColor3 = Theme.colors.waveLight
	local rim = Instance.new("UIStroke")
	rim.Color = Theme.colors.gold
	rim.Thickness = 3
	rim.Parent = lamp

	local title = centered(shade, "Title", "TextLabel", 40, UDim2.new(1, -40, 0, 50)) :: TextLabel
	title.BackgroundTransparency = 1
	title.FontFace = Theme.fonts.title
	title.TextSize = 38
	title.TextColor3 = Theme.colors.text
	title.TextWrapped = true
	title.Text = if destination == "" then "Last Lighthouse" else `Op weg naar {destination}`
	local hint = centered(shade, "Hint", "TextLabel", 84, UDim2.new(1, -40, 0, 30)) :: TextLabel
	hint.BackgroundTransparency = 1
	hint.FontFace = Theme.fonts.body
	hint.TextSize = 22
	hint.TextColor3 = Theme.colors.textMuted
	hint.Text = "Even geduld…"

	local pulse = TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	TweenService:Create(glow, pulse, { BackgroundTransparency = 0.6 }):Play()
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
