--!strict
-- Depth for the UI: lays the pictures of Config/UiImages over ordinary frames and buttons. The object
-- keeps its own BackgroundColor3 (so everything can still be coloured), the pictures only add light,
-- shadow, thickness and brass.

local UiImages = require(script.Parent.Config.UiImages)
local Theme = require(script.Parent.Config.UiTheme)

local PRESS_DEPTH = 3 -- pixels a button goes down
local LIP_SHADE = 0.45 -- how much darker the thickness under a button is
local LIGHT, DARK = 0.2, 0.2 -- how strong the light at the top and the shade at the bottom of a surface are

local sprites = UiImages.sprites

local Relief = {}

-- A loose picture, e.g. a coin.
function Relief.icon(parent: Instance, name: string, sprite: UiImages.Sprite, position: UDim2, size: UDim2): ImageLabel
	local image = Instance.new("ImageLabel")
	image.Name = name
	image.BackgroundTransparency = 1
	image.Image = sprite.image
	image.Position = position
	image.Size = size
	local slice = sprite.slice
	if slice then
		image.ScaleType = Enum.ScaleType.Slice
		image.SliceCenter = slice
		image.SliceScale = UiImages.scale
	end
	image.Parent = parent
	return image
end

-- A picture over the whole of `target`, under its other contents (unless `zIndex` says otherwise).
function Relief.over(target: GuiObject, name: string, sprite: UiImages.Sprite, zIndex: number?): ImageLabel
	local margin = sprite.margin
	local image = Relief.icon(
		target,
		name,
		sprite,
		UDim2.fromOffset(-margin, -margin),
		UDim2.new(1, margin * 2, 1, margin * 2)
	)
	image.ZIndex = zIndex or 0
	return image
end

-- Light from above over a surface, `inset` pixels from its edge. (Not in the pictures: there it would
-- stretch in steps.) `radius`: of its corners, if not the usual one.
function Relief.shade(target: GuiObject, inset: number, radius: UDim?)
	local shade = Instance.new("Frame")
	shade.Name = "Shade"
	shade.BorderSizePixel = 0
	shade.BackgroundColor3 = Color3.new(1, 1, 1)
	shade.Position = UDim2.fromOffset(inset, inset)
	shade.Size = UDim2.new(1, -inset * 2, 1, -inset * 2)
	shade.ZIndex = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius or UDim.new(0, Theme.post.corner)
	corner.Parent = shade
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.501, Color3.new()),
		ColorSequenceKeypoint.new(1, Color3.new()),
	})
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1 - LIGHT),
		NumberSequenceKeypoint.new(0.5, 1),
		NumberSequenceKeypoint.new(1, 1 - DARK),
	})
	gradient.Parent = shade
	shade.Parent = target
end

local function isLight(color: Color3): boolean
	local _, saturation, value = color:ToHSV()
	return value > 0.75 and saturation < 0.6
end

-- Makes `target` stick out: light on top, a thick edge in a darker shade of its colour below.
function Relief.raise(target: GuiObject)
	Relief.shade(target, 0)
	Relief.over(target, "Raised", sprites.raised)
	local lip = Relief.over(target, "Lip", sprites.lip)
	local function tint()
		lip.ImageColor3 = target.BackgroundColor3:Lerp(if isLight(target.BackgroundColor3) then Theme.post.colors.wood else Theme.post.colors.shadow, LIP_SHADE)
	end
	target:GetPropertyChangedSignal("BackgroundColor3"):Connect(tint)
	tint()
end

-- Something pushed into the paper instead (a chosen card, an empty place), or sticking out again.
function Relief.setSunken(target: GuiObject, sunken: boolean)
	for _, name in { "Shade", "Raised", "Lip" } do
		local image = target:FindFirstChild(name)
		if image and image:IsA("GuiObject") then
			image.Visible = not sunken
		end
	end
	local hollow = target:FindFirstChild("Sunken") :: ImageLabel?
	if sunken and not hollow then
		hollow = Relief.over(target, "Sunken", sprites.sunken)
	end
	if hollow then
		hollow.Visible = sunken
	end
end

-- The button goes down while you hold it.
function Relief.pressable(button: GuiButton)
	local down = false
	button:GetPropertyChangedSignal("GuiState"):Connect(function()
		local held = button.GuiState == Enum.GuiState.Press and button.Active
		if held == down then
			return
		end
		down = held
		button.Position += UDim2.fromOffset(0, if held then PRESS_DEPTH else -PRESS_DEPTH)
		local lip = button:FindFirstChild("Lip")
		if lip and lip:IsA("ImageLabel") then
			lip.ImageTransparency = if held then 1 else 0
		end
	end)
end

return Relief
