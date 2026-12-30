--!strict
-- Small helpers shared by the search step modules (story/server/Search).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local StorySearch = require(ReplicatedStorage.Shared.Config.StorySearch)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)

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
	label.TextColor3 = Theme.post.colors.ink
	label.FontFace = Theme.post.fonts.typed
	label.Text = `{title}\n{text}`
	label.Parent = gui
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0.08, 0)
	padding.PaddingBottom = UDim.new(0.08, 0)
	padding.PaddingLeft = UDim.new(0.06, 0)
	padding.PaddingRight = UDim.new(0.06, 0)
	padding.Parent = label
end

local function pointNumber(part: Instance): number
	return tonumber(string.match(part.Name, "%d+")) or 0
end

-- The points P1..Pn of a trail in order, with End (if there is one) last.
function Util.trailPoints(trail: Instance): { BasePart }
	local points: { BasePart } = {}
	for _, child in trail:GetChildren() do
		if child:IsA("BasePart") and string.match(child.Name, "^P%d+$") then
			table.insert(points, child)
		end
	end
	table.sort(points, function(a, b)
		return pointNumber(a) < pointNumber(b)
	end)
	local finish = trail:FindFirstChild("End")
	if finish and finish:IsA("BasePart") then
		table.insert(points, finish)
	end
	return points
end

-- Footprints on the ground along the points (Config/StorySearch.trail), put in `parent`.
function Util.footprints(map: Instance, points: { BasePart }, parent: Instance)
	local settings = StorySearch.trail
	local left = true
	for i = 1, #points - 1 do
		local a, b = points[i].Position, points[i + 1].Position
		local flat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
		local length = flat.Magnitude
		if length > 0.1 then
			local direction = flat.Unit
			local side = Vector3.new(-direction.Z, 0, direction.X)
			local distance = 0
			while distance < length do
				local at = a + direction * distance + side * (if left then -settings.side else settings.side)
				local hit = Util.ground(map, Vector3.new(at.X, math.max(a.Y, b.Y) + 12, at.Z), 40)
				if hit then
					local position = hit.Position + Vector3.new(0, settings.size.Y / 2, 0)
					local mark = Util.ghostPart("Print", settings.size, CFrame.lookAt(position, position + direction), settings.color, parent, true)
					local look = Instance.new("StringValue") -- its voxel model (Config/BlockModels)
					look.Name = "Blocks"
					look.Value = if left then "PrintLeft" else "PrintRight"
					look.Parent = mark
				end
				left = not left
				distance += settings.spacing
			end
		end
	end
end

-- A lock (model with Lock, Door and perhaps Hinge): "Openbreken" starts the timing game; a miss makes
-- noise (`failEnemies`). `opened` runs once the door is open. `ctx` = StoryObjectives.Context.
function Util.pickLock(ctx: any, step: StorySearch.Step, child: Instance, opened: () -> ())
	local settings = StorySearch.lock
	local body = Util.body(child, "Lock")
	if not body then
		return
	end
	local prompt: ProximityPrompt = ctx.prompt(body, "Openbreken", "Slot", 0)
	prompt.Triggered:Connect(function(player: Player)
		if not ctx.alive() or not prompt.Enabled then
			return
		end
		prompt.Enabled = false
		local hits = step.hits or settings.hits
		ctx.minigame(player, {
			kind = "lock",
			hits = hits,
			sweepTime = settings.sweepTime,
			zone = settings.zone,
			shrink = settings.shrink,
			edge = settings.edge,
			grace = settings.grace,
		}, hits * settings.minTime, function(success: boolean, value: any)
			if not ctx.alive() then
				return
			end
			if success then
				ctx.sound("Lever", body.Position)
				Util.swing(child, StorySearch.containers.lidAngle, StorySearch.containers.swingTime)
				local door = child:FindFirstChild("Door")
				if door and door:IsA("BasePart") and not child:FindFirstChild("Hinge") then
					Util.fade(door, 0.6)
				end
				opened()
				return
			end
			prompt.Enabled = true
			if value ~= "cancel" then
				ctx.say(settings.failText)
				ctx.spawnAt(step.failEnemies)
			end
		end)
	end)
end

-- Debris: every piece can be shot `hits` times or pulled away. `cleared` runs after each piece with
-- how many of these pieces are left. Returns what to call when a part is shot.
function Util.debris(ctx: any, pieces: { BasePart }, hits: number, cleared: (left: number) -> ()): (part: BasePart) -> ()
	local settings = StorySearch.debris
	local hitsLeft: { [BasePart]: number } = {}
	local left = #pieces

	local function clear(piece: BasePart)
		if hitsLeft[piece] == nil then
			return
		end
		hitsLeft[piece] = nil
		ctx.sound("DebrisBreak", piece.Position)
		Util.fade(piece, settings.fallTime)
		left -= 1
		cleared(left)
	end

	for _, piece in pieces do
		hitsLeft[piece] = hits
		piece:SetAttribute("ShootTarget", true) -- CombatService.SHOOT_TARGET_ATTRIBUTE: shots on it are reported
		local prompt: ProximityPrompt = ctx.prompt(piece, "Wegtrekken", "Puin", settings.pullTime)
		prompt.Triggered:Connect(function()
			if ctx.alive() then
				clear(piece)
			end
		end)
	end
	return function(part: BasePart)
		local now = hitsLeft[part]
		if now == nil then
			return
		end
		hitsLeft[part] = now - 1
		if now <= 1 then
			clear(part)
		else
			ctx.sound("DebrisBreak", part.Position)
		end
	end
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
