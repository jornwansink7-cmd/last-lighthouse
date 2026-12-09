--!strict
-- Applies the nautical skin from Config/Theme to a ScreenGui:
--   panels get a brass border, rows a thin dark-brass border, buttons a border that lights up on hover,
--   and outlined text gets a dark wood outline. New elements added later are skinned too.
-- Also lets menus shrink to fit small screens.

local Theme = require(script.Parent.Config.Theme)

local UiKit = {}

local colors = Theme.colors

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
		local stroke = addStroke(object, colors.brass, Theme.strokes.button)
		object.MouseEnter:Connect(function()
			stroke.Color = colors.brassHover
		end)
		object.MouseLeave:Connect(function()
			stroke.Color = colors.brass
		end)
	elseif object.BackgroundColor3 == colors.panel then
		addStroke(object, colors.brass, Theme.strokes.panel)
	elseif object.BackgroundColor3 == colors.row then
		addStroke(object, colors.brassDark, Theme.strokes.row)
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
		scale.Scale = math.min(1, viewport.X / width, viewport.Y / height)
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	menu:GetPropertyChangedSignal("Size"):Connect(update)
	update()
end

return UiKit
