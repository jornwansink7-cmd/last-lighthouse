--!strict
-- Small helpers shared by the search step modules (story/server/Search).

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Util = {}

-- The BaseParts directly inside `folder`, or inside its child `childName`.
function Util.parts(folder: Instance?, childName: string?): { BasePart }
	local holder = if folder and childName then folder:FindFirstChild(childName) else folder
	local list: { BasePart } = {}
	if holder then
		for _, child in holder:GetChildren() do
			if child:IsA("BasePart") then
				table.insert(list, child)
			end
		end
	end
	return list
end

-- The children (parts or models) inside `folder`'s child `childName`.
function Util.children(folder: Instance, childName: string): { Instance }
	local holder = folder:FindFirstChild(childName)
	return if holder then holder:GetChildren() else {}
end

-- The part a prompt goes on: the child itself, or its Body, or its first part.
function Util.body(child: Instance, bodyName: string?): BasePart?
	if child:IsA("BasePart") then
		return child
	end
	local named = child:FindFirstChild(bodyName or "Body")
	if named and named:IsA("BasePart") then
		return named
	end
	return child:FindFirstChildWhichIsA("BasePart")
end

function Util.shuffle<T>(list: { T }, random: Random)
	for i = #list, 2, -1 do
		local j = random:NextInteger(1, i)
		list[i], list[j] = list[j], list[i]
	end
end

-- Parts with the same name are spots for one thing: keeps one random part per name and removes
-- the others, so the thing lies somewhere else every match.
function Util.onePerName(list: { BasePart }, random: Random): { BasePart }
	local byName: { [string]: { BasePart } } = {}
	local order: { string } = {}
	for _, part in list do
		if not byName[part.Name] then
			byName[part.Name] = {}
			table.insert(order, part.Name)
		end
		table.insert(byName[part.Name], part)
	end
	local kept: { BasePart } = {}
	for _, name in order do
		local spots = byName[name]
		local pick = random:NextInteger(1, #spots)
		for i, part in spots do
			if i == pick then
				table.insert(kept, part)
			else
				part:Destroy()
			end
		end
	end
	return kept
end

-- Swings the child's Lid (round its Hinge's X axis) or Door (round its Hinge's Y axis) open.
-- Hinge is an invisible part on the hinge line made by the map generator.
function Util.swing(child: Instance, angle: number, seconds: number)
	local hinge = child:FindFirstChild("Hinge")
	if not hinge or not hinge:IsA("BasePart") then
		return
	end
	for _, name in { "Lid", "Door" } do
		local moving = child:FindFirstChild(name)
		if moving and moving:IsA("BasePart") then
			local start = moving.CFrame
			local pivot = hinge.CFrame
			local relative = pivot:ToObjectSpace(start)
			local turn = if name == "Lid" then CFrame.Angles(-math.rad(angle), 0, 0) else CFrame.Angles(0, math.rad(angle), 0)
			local value = Instance.new("NumberValue")
			value.Changed:Connect(function(t: number)
				local partial = CFrame.new():Lerp(turn, t)
				moving.CFrame = pivot * partial * relative
			end)
			TweenService:Create(value, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Value = 1 }):Play()
			task.delay(seconds + 0.1, function()
				value:Destroy()
			end)
		end
	end
end

-- Fades a part out (sinking a little) and removes it.
function Util.fade(part: BasePart, seconds: number)
	part.CanCollide = false
	part.CanQuery = false
	TweenService:Create(part, TweenInfo.new(seconds), { Transparency = 1, CFrame = part.CFrame * CFrame.new(0, -0.6, 0) }):Play()
	task.delay(seconds, function()
		part:Destroy()
	end)
end

-- Writes `title` and `text` on the front face of a part (a note, a board).
function Util.note(part: BasePart, title: string, text: string)
	local old = part:FindFirstChild("Note")
	if old then
		old:Destroy()
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Note"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 60
	gui.LightInfluence = 0.4
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(45, 30, 20)
	label.FontFace = Font.new("rbxasset://fonts/families/Fondamento.json", Enum.FontWeight.Bold)
	label.Text = `{title}\n{text}`
	label.Parent = gui
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0.08, 0)
	padding.PaddingBottom = UDim.new(0.08, 0)
	padding.PaddingLeft = UDim.new(0.06, 0)
	padding.PaddingRight = UDim.new(0.06, 0)
	padding.Parent = label
end

-- True when `position` lies inside the box part.
function Util.inside(box: BasePart, position: Vector3): boolean
	local relative = box.CFrame:PointToObjectSpace(position)
	local half = box.Size / 2
	return math.abs(relative.X) <= half.X and math.abs(relative.Y) <= half.Y and math.abs(relative.Z) <= half.Z
end

-- A random point inside a box part (local space), at its top.
function Util.pointIn(box: BasePart, random: Random): Vector3
	local half = box.Size / 2
	return box.CFrame:PointToWorldSpace(Vector3.new(random:NextNumber(-half.X, half.X), half.Y, random:NextNumber(-half.Z, half.Z)))
end

-- The ground below a point (only the map counts), or nil.
function Util.ground(map: Instance, from: Vector3, depth: number): RaycastResult?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { map }
	return workspace:Raycast(from, Vector3.new(0, -depth, 0), params)
end

-- Living players with their root parts.
function Util.roots(): { { player: Player, root: BasePart, humanoid: Humanoid } }
	local list = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
			table.insert(list, { player = player, root = root, humanoid = humanoid })
		end
	end
	return list
end

-- A plain anchored part that does not get in the way (spots, prints, mounds).
function Util.ghostPart(name: string, size: Vector3, cframe: CFrame, color: Color3, parent: Instance, visible: boolean): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Transparency = if visible then 0 else 1
	part.Parent = parent
	return part
end

return Util
