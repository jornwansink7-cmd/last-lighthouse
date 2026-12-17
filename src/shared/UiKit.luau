--!strict
-- Applies the dark-and-gold skin from Config/UiTheme to a ScreenGui:
--   panels get a gold border, rows a thin dark-gold border, buttons a border that lights up on hover,
--   and outlined text gets a dark outline. New elements added later are skinned too.
-- Also: building blocks every screen shares (labels, buttons, stat boxes, rivets), menus and HUDs
-- that shrink on small screens, and the short animations (a menu popping open, a gold flash).

local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Config.UiTheme)

local UiKit = {}

local colors = Theme.colors

local FIT_ATTRIBUTE = "Fit" -- the scale that makes a menu fit the screen

local function addStroke(target: GuiObject, color: Color3, thickness: number): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Name = "SkinStroke"
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Parent = target
	return stroke
end

local function hasBorder(target: GuiObject): boolean
	for _, child in target:GetChildren() do
		if child:IsA("UIStroke") then -- an element with its own stroke (e.g. a rarity border) keeps it
			return true
		end
	end
	return false
end

local function skinObject(object: Instance)
	if object:IsA("TextLabel") then
		if object.TextStrokeTransparency < 1 then
			object.TextStrokeColor3 = colors.textStroke
		end
	elseif object:IsA("TextButton") then
		if object.TextStrokeTransparency < 1 then
			object.TextStrokeColor3 = colors.textStroke
		end
	end
	if not object:IsA("GuiObject") or object.BackgroundTransparency >= 1 or hasBorder(object) then
		return
	end

	if object:IsA("TextButton") then
		local stroke = addStroke(object, colors.gold, Theme.strokes.button)
		object.MouseEnter:Connect(function()
			stroke.Color = colors.goldHover
		end)
		object.MouseLeave:Connect(function()
			stroke.Color = colors.gold
		end)
	elseif object.BackgroundColor3 == colors.panel then
		addStroke(object, colors.gold, Theme.strokes.panel)
	elseif object.BackgroundColor3 == colors.row then
		addStroke(object, colors.goldDark, Theme.strokes.row)
	end
end

-- Skins everything in `root` now and anything added to it later.
function UiKit.skin(root: Instance)
	skinObject(root)
	for _, descendant in root:GetDescendants() do
		skinObject(descendant)
	end
	root.DescendantAdded:Connect(function(descendant: Instance)
		-- Wait a frame so the creating code has set colors and transparency first.
		task.defer(skinObject, descendant)
	end)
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
		local fit = math.min(1, viewport.X / width, viewport.Y / height)
		scale:SetAttribute(FIT_ATTRIBUTE, fit)
		scale.Scale = fit
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	menu:GetPropertyChangedSignal("Size"):Connect(update)
	update()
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
	TweenService:Create(scale, info, { Scale = target }):Play()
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
			scale.Scale = math.clamp(fit, Theme.hudMinScale, 1)
		end
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	update()
end

-- A short light flash over an element, e.g. after buying something.
function UiKit.flash(target: GuiObject, color: Color3?)
	local overlay = Instance.new("Frame")
	overlay.Name = "Flash"
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BorderSizePixel = 0
	overlay.BackgroundColor3 = color or colors.goldHover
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

-- Green, or red when the health is low.
function UiKit.healthColor(fraction: number): Color3
	return if fraction < Theme.lowHealth then colors.healthEmpty else colors.healthFull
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

-- A small block with a tier letter (F..SSS) on its tier colour, e.g. for attachments.
function UiKit.tierBadge(parent: Instance, tierId: string, color: Color3, position: UDim2, size: UDim2): TextLabel
	local badge = UiKit.label(parent, "Tier", tierId, Theme.fonts.title, math.floor(size.Y.Offset * 0.8), colors.buttonText)
	badge.TextXAlignment = Enum.TextXAlignment.Center
	badge.BackgroundTransparency = 0
	badge.BackgroundColor3 = color
	badge.BorderSizePixel = 0
	badge.Position = position
	badge.Size = size
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 4)
	corner.Parent = badge
	addStroke(badge, color:Lerp(Color3.new(0, 0, 0), 0.45), 1) -- own border: skin leaves it alone
	return badge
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

-- An own border: UiKit.skin leaves elements that already have one alone.
function UiKit.border(target: GuiObject, color: Color3, thickness: number): UIStroke
	return addStroke(target, color, thickness)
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

-- Four small brass diamonds on the corners of a panel.
function UiKit.addRivets(panel: GuiObject)
	for x = 0, 1 do
		for y = 0, 1 do
			local rivet = UiKit.frame(panel, "Rivet", colors.gold, UDim2.fromScale(x, y), UDim2.fromOffset(7, 7))
			rivet.AnchorPoint = Vector2.new(0.5, 0.5)
			rivet.Rotation = 45
			rivet.ZIndex = 5
		end
	end
end

-- A dark box with a big value and a small caption under it. Returns both labels.
function UiKit.statBox(parent: Instance, name: string, caption: string, position: UDim2, size: UDim2): (TextLabel, TextLabel)
	local box = UiKit.frame(parent, name, colors.panel, position, size)
	addStroke(box, colors.goldDark, 2)
	local value = UiKit.label(box, "Value", "", Theme.fonts.title, 30, colors.text)
	value.TextXAlignment = Enum.TextXAlignment.Center
	value.Position = UDim2.fromOffset(0, 6)
	value.Size = UDim2.new(1, 0, 0.5, 0)
	local captionLabel = UiKit.label(box, "Caption", caption, Theme.fonts.body, 18, colors.textMuted)
	captionLabel.TextXAlignment = Enum.TextXAlignment.Center
	captionLabel.AnchorPoint = Vector2.new(0, 1)
	captionLabel.Position = UDim2.new(0, 0, 1, -6)
	captionLabel.Size = UDim2.new(1, 0, 0.4, 0)
	return value, captionLabel
end

-- Darkens the game behind a menu. Put it in the menu's ScreenGui before the menu itself.
function UiKit.backdrop(gui: ScreenGui)
	gui.IgnoreGuiInset = true
	local shade = UiKit.frame(gui, "Backdrop", Color3.new(0, 0, 0), UDim2.new(), UDim2.fromScale(1, 1))
	shade.BackgroundTransparency = 0.45
	shade.ZIndex = 0
end

-- The wooden board every menu is built on, centred and shrinking on small screens.
function UiKit.menuBoard(gui: ScreenGui, size: Vector2): Frame
	UiKit.backdrop(gui)
	local menu = UiKit.frame(gui, "Menu", colors.wood, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(size.X, size.Y))
	menu.AnchorPoint = Vector2.new(0.5, 0.5)
	menu.Active = true -- clicks on the board do not reach the game behind it
	addStroke(menu, colors.gold, 3)
	UiKit.fitToScreen(menu)
	return menu
end

-- The red close button on the corner of a menu. Modal frees the mouse in first person.
function UiKit.closeButton(menu: GuiObject, onClose: () -> ()): TextButton
	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.Modal = true
	close.AnchorPoint = Vector2.new(0.5, 0.5)
	close.Position = UDim2.fromScale(1, 0)
	close.Size = UDim2.fromOffset(44, 44)
	close.BackgroundColor3 = colors.danger
	close.FontFace = Theme.fonts.title
	close.TextSize = 26
	close.TextColor3 = colors.text
	close.Text = "X"
	close.ZIndex = 10
	close.Parent = menu
	close.Activated:Connect(onClose)
	return close
end

-- 12345 -> "12.345"
function UiKit.formatNumber(value: number): string
	local text = tostring(math.floor(value))
	local formatted = string.reverse((string.gsub(string.reverse(text), "(%d%d%d)", "%1.")))
	return if string.sub(formatted, 1, 1) == "." then string.sub(formatted, 2) else formatted
end

return UiKit
