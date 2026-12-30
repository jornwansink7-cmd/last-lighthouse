--!strict
-- General helpers every screen shares: frames, borders, labels and bars, menus and HUDs that shrink on
-- small screens, and the short animations (a menu popping open, a flash). The look itself is in PostKit.

local TweenService = game:GetService("TweenService")

local GuiService = game:GetService("GuiService")
local ControlsConfig = require(script.Parent.Config.Controls)
local NumberFormat = require(script.Parent.NumberFormat)
local Theme = require(script.Parent.Config.UiTheme)
local Controls = require(script.Parent.Controls)

local UiKit = {}

UiKit.WHOLE = "Whole" -- attribute on a menu that must always be on the screen as a whole, also on a phone

local FIT_ATTRIBUTE = "Fit" -- the scale that makes a menu or HUD fit the screen
local OPENED_ATTRIBUTE = "OpenedAt" -- when a menu last finished popping open
local BASE_ATTRIBUTE = "BaseTextSize" -- a text's size before growTexts

-- On a small screen everything shrinks (attribute Fit of `scale`); then every text in `root` grows
-- again as far as its box allows (Theme.smallScreen), also texts that are added or change later.
local function growTexts(root: Instance, scale: UIScale)
	local function isSmall(): boolean
		local fit = scale:GetAttribute(FIT_ATTRIBUTE)
		return typeof(fit) == "number" and fit < Theme.smallScreen.below
	end
	local function fits(label: TextLabel): boolean
		-- A button keeps some space between its text and its rim.
		local isButton = label.ClassName == "TextButton"
		return label.TextFits and (not isButton or label.TextBounds.X <= label.AbsoluteSize.X * 0.86)
	end
	local function grow(label: TextLabel) -- or a TextButton: it has the same text properties
		local saved = label:GetAttribute(BASE_ATTRIBUTE)
		local base = if typeof(saved) == "number" then saved else label.TextSize
		label:SetAttribute(BASE_ATTRIBUTE, base)
		label.TextSize = base
		if not isSmall() or base > Theme.smallScreen.upTo then
			return
		end
		local size = math.floor(base * Theme.smallScreen.grow)
		if label.AutomaticSize ~= Enum.AutomaticSize.None then
			label.TextSize = size -- its box grows along
			return
		end
		while size > base do
			label.TextSize = size
			if fits(label) then
				return
			end
			size -= 1
		end
		label.TextSize = base
	end
	local function watch(object: Instance)
		if not (object:IsA("TextLabel") or object:IsA("TextButton")) or object.TextScaled then
			return
		end
		local label = object :: any
		grow(label)
		object:GetPropertyChangedSignal("Text"):Connect(function()
			if isSmall() then
				grow(label)
			end
		end)
	end
	for _, object in root:GetDescendants() do
		watch(object)
	end
	root.DescendantAdded:Connect(function(object: Instance)
		-- Wait until the creating code has set the size and the text.
		task.defer(watch, object)
	end)
	local function growAll()
		for _, object in root:GetDescendants() do
			if object:GetAttribute(BASE_ATTRIBUTE) then
				grow(object :: any)
			end
		end
	end
	scale:GetAttributeChangedSignal(FIT_ATTRIBUTE):Connect(growAll)
	-- Letters are drawn in whole pixels: while a menu pops open they measure a bit different.
	scale:GetAttributeChangedSignal(OPENED_ATTRIBUTE):Connect(function()
		if isSmall() then
			growAll()
		end
	end)
end

-- How much larger than drawn a menu or HUD may be: only on a TV, seen from the couch.
local function largest(): number
	return if GuiService:IsTenFootInterface() then ControlsConfig.tvScale else 1
end

-- The page a menu lies on: as large as the screen. On a phone the menu is higher than the screen and you
-- slide the page; everywhere else it does nothing. For fitToScreen.
function UiKit.page(gui: ScreenGui): ScrollingFrame
	local page = Instance.new("ScrollingFrame")
	page.Name = "Page"
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.Size = UDim2.fromScale(1, 1)
	page.CanvasSize = UDim2.new()
	page.ScrollingDirection = Enum.ScrollingDirection.Y
	page.ScrollBarImageColor3 = Theme.post.colors.brass
	page.ScrollBarThickness = 0
	page.ScrollingEnabled = false
	page.Active = false
	page.Parent = gui
	gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		page.CanvasPosition = Vector2.zero
	end)
	return page
end

-- On a phone: slides the page of a menu until `object` is on the screen.
function UiKit.reveal(object: GuiObject)
	local page = object:FindFirstAncestor("Page")
	if not page or not page:IsA("ScrollingFrame") or not page.ScrollingEnabled then
		return
	end
	local under = object.AbsolutePosition.Y + object.AbsoluteSize.Y + 8 - page.AbsolutePosition.Y - page.AbsoluteSize.Y
	if under > 0 then
		TweenService:Create(page, TweenInfo.new(Theme.barTime), { CanvasPosition = page.CanvasPosition + Vector2.new(0, under) }):Play()
	end
end

-- Shrinks a centered menu (pixel-sized) when the screen is too small for it.
function UiKit.fitToScreen(menu: GuiObject)
	local scale = Instance.new("UIScale")
	scale.Name = "FitScale"
	scale.Parent = menu
	local camera = workspace.CurrentCamera
	local function update()
		local viewport = camera.ViewportSize
		local size = menu.Size
		local width = size.X.Offset + Theme.menuMargin * 2
		local height = size.Y.Offset + Theme.menuMargin * 2
		if viewport.X <= 0 or viewport.Y <= 0 then
			return
		end
		local fit = math.min(largest(), viewport.X / width, viewport.Y / height)
		local page = menu.Parent
		if page and page:IsA("ScrollingFrame") then
			if Controls.isTouch() and fit < Theme.phoneBelow and not menu:GetAttribute(UiKit.WHOLE) then
				fit = math.min(largest(), viewport.X / (size.X.Offset + Theme.phoneMargin * 2), fit * Theme.phoneGrow)
			end
			local high = height * fit
			local slides = high > viewport.Y + 1
			page.ScrollingEnabled = slides
			page.ScrollBarThickness = if slides then 5 else 0
			page.CanvasSize = UDim2.fromOffset(0, if slides then high else 0)
			menu.Position = if slides then UDim2.new(0.5, 0, 0, high / 2) else UDim2.fromScale(0.5, 0.5)
		end
		scale.Scale = fit
		scale:SetAttribute(FIT_ATTRIBUTE, fit) -- after Scale: growTexts measures at the new size
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	menu:GetPropertyChangedSignal("Size"):Connect(update)
	menu:GetAttributeChangedSignal(UiKit.WHOLE):Connect(update)
	Controls.follow(update)
	growTexts(menu, scale)
end

-- How far the menu around `object` is shrunk now. Measured sizes (TextBounds, AbsoluteSize) are in
-- pixels of the screen: divide them by this to get back to the menu's own pixels.
function UiKit.menuScale(object: Instance): number
	local menu = object:FindFirstAncestor("Menu")
	local scale = if menu then menu:FindFirstChild("FitScale") else nil
	return if scale and scale:IsA("UIScale") and scale.Scale > 0 then scale.Scale else 1
end

-- A menu that just became visible pops open (needs fitToScreen first).
function UiKit.popIn(menu: GuiObject)
	local scale = menu:FindFirstChild("FitScale")
	if not scale or not scale:IsA("UIScale") then
		return
	end
	local fit = scale:GetAttribute(FIT_ATTRIBUTE)
	local target = if typeof(fit) == "number" then fit else 1
	scale.Scale = target * Theme.openScale
	local info = TweenInfo.new(Theme.openTime, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	local tween = TweenService:Create(scale, info, { Scale = target })
	tween.Completed:Connect(function()
		scale:SetAttribute(OPENED_ATTRIBUTE, os.clock())
	end)
	tween:Play()
end

-- Shrinks a HUD (a whole ScreenGui or one corner of it) on screens smaller than Theme.hudSize.
function UiKit.scaleHud(target: Instance)
	local scale = Instance.new("UIScale")
	scale.Name = "HudScale"
	scale.Parent = target
	local camera = workspace.CurrentCamera
	local function update()
		local viewport = camera.ViewportSize
		if viewport.X > 0 and viewport.Y > 0 then
			local fit = math.min(viewport.X / Theme.hudSize.X, viewport.Y / Theme.hudSize.Y)
			scale.Scale = math.clamp(fit, if Controls.isTouch() then Theme.touchHudMinScale else Theme.hudMinScale, largest())
			scale:SetAttribute(FIT_ATTRIBUTE, scale.Scale)
		end
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	Controls.follow(update)
	growTexts(target, scale)
end

-- A short light flash over an element, e.g. after buying something.
function UiKit.flash(target: GuiObject, color: Color3?)
	local overlay = Instance.new("Frame")
	overlay.Name = "Flash"
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BorderSizePixel = 0
	overlay.BackgroundColor3 = color or Theme.post.colors.note
	overlay.BackgroundTransparency = 0.25
	overlay.ZIndex = 20
	overlay.Parent = target
	local tween = TweenService:Create(overlay, TweenInfo.new(Theme.flashTime), { BackgroundTransparency = 1 })
	tween.Completed:Connect(function()
		overlay:Destroy()
	end)
	tween:Play()
end

-- Slides a bar's fill to `fraction` of its track.
function UiKit.setBar(fill: GuiObject, fraction: number)
	TweenService:Create(fill, TweenInfo.new(Theme.barTime), { Size = UDim2.fromScale(math.clamp(fraction, 0, 1), 1) }):Play()
end

function UiKit.label(parent: Instance, name: string, text: string, font: Font, size: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.FontFace = font
	label.TextSize = size
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = text
	label.Parent = parent
	return label
end

function UiKit.frame(parent: Instance, name: string, color: Color3, position: UDim2, size: UDim2): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = color
	frame.Position = position
	frame.Size = size
	frame.Parent = parent
	return frame
end

function UiKit.border(target: GuiObject, color: Color3, thickness: number): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Parent = target
	return stroke
end

-- A vertical (or horizontal) colour gradient over a whole element.
function UiKit.gradient(target: GuiObject, from: Color3, to: Color3, rotation: number?): UIGradient
	target.BackgroundColor3 = Color3.new(1, 1, 1)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(from, to)
	gradient.Rotation = rotation or 90
	gradient.Parent = target
	return gradient
end

-- Darkens the game behind a menu. Put it in the menu's ScreenGui before the menu itself.
function UiKit.backdrop(gui: ScreenGui)
	gui.IgnoreGuiInset = true
	local shade = UiKit.frame(gui, "Backdrop", Color3.new(0, 0, 0), UDim2.new(), UDim2.fromScale(1, 1))
	shade.BackgroundTransparency = 0.45
	shade.ZIndex = 0
end

-- 12345 -> "12.345", 1234567 -> "1,23M"
UiKit.formatNumber = NumberFormat.short

return UiKit
