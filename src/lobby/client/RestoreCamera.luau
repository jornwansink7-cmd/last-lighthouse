--!strict
-- After buying an upgrade at the ghost fisherman: the camera flies to the building, you watch the
-- restore animation (RestoreAnimation), and it flies back. A click (or tap) skips the flight. The
-- player stands still meanwhile. Times and distances in Config/Lobby.restoreCamera.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Controls = require(ReplicatedStorage.Shared.Controls)
local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)

local player = Players.LocalPlayer
local config = Lobby.restoreCamera

local RestoreCamera = {}

type Flight = { home: CFrame, view: CFrame, oldType: Enum.CameraType, root: BasePart?, wasAnchored: boolean, skipped: boolean }

local flight: Flight? = nil

-- The box around the visible parts of these models near `focus` (nil when there are none). Pieces
-- further away (a slice of the square that belongs to the same upgrade) are left out.
local function boxOf(models: { Model }, focus: Vector3): (Vector3?, Vector3?)
	local low: Vector3?, high: Vector3? = nil, nil
	for _, model in models do
		for _, part in model:GetDescendants() do
			local away = if part:IsA("BasePart") then part.Position - focus else Vector3.zero
			if part:IsA("BasePart") and part.Transparency < 1 and Vector3.new(away.X, 0, away.Z).Magnitude < config.focusRadius then
				local half = part.Size / 2
				for _, corner in { Vector3.new(-1, -1, -1), Vector3.new(1, 1, 1), Vector3.new(-1, 1, 1), Vector3.new(1, -1, -1) } do
					local point = part.CFrame:PointToWorldSpace(half * corner)
					low = if low then low:Min(point) else point
					high = if high then high:Max(point) else point
				end
			end
		end
	end
	return low, high
end

-- Whether the line from `eye` to `target` passes the lighthouse in the middle of the island.
local function crossesTower(eye: Vector3, target: Vector3): boolean
	local from, to = Vector3.new(eye.X, 0, eye.Z), Vector3.new(target.X, 0, target.Z)
	local line = to - from
	local along = math.clamp(-from:Dot(line) / math.max(line:Dot(line), 0.01), 0, 1)
	return (from + line * along).Magnitude < config.towerRadius
end

-- Where the camera looks from: on the side of the square (buildings face it), a bit above.
-- Turns further round the building when the lighthouse or another building stands in between.
local function viewOf(low: Vector3, high: Vector3, focus: Vector3, ignore: { Instance }): CFrame
	local center = Vector3.new(focus.X, (low.Y + high.Y) / 2, focus.Z)
	local size = high - low
	local flat = Vector3.new(-center.X, 0, -center.Z)
	local towardSquare = if flat.Magnitude > config.middleRadius then flat.Unit else Vector3.new(0, 0, -1)
	local distance = math.max(config.minDistance, math.max(size.X, size.Y, size.Z) * config.sizeFactor + config.padding)
	local angle = math.rad(config.elevation)
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = ignore
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = ignore
	local watchesTower = flat.Magnitude <= config.middleRadius
	local first: Vector3? = nil
	for _, turn in config.turns do
		local side = CFrame.Angles(0, math.rad(turn), 0) * towardSquare
		local eye = center + side * distance * math.cos(angle) + Vector3.new(0, distance * math.sin(angle), 0)
		first = first or eye
		if
			(watchesTower or not crossesTower(eye, center))
			and #workspace:GetPartBoundsInRadius(eye, config.clearance, overlap) == 0
			and not workspace:Raycast(eye, center - eye, rayParams)
		then
			return CFrame.lookAt(eye, center)
		end
	end
	-- Nowhere free: from close by, on the side of the square.
	local near = math.max(math.min(distance, flat.Magnitude - config.towerRadius), config.clearance)
	local eye = if watchesTower then first :: Vector3 else center + towardSquare * near + Vector3.new(0, distance * math.sin(angle), 0)
	return CFrame.lookAt(eye, center)
end

-- The camera on its way: round the middle of the island instead of through the lighthouse.
local function between(from: CFrame, to: CFrame, t: number): CFrame
	local a, b = from.Position, to.Position
	local angleA, angleB = math.atan2(a.Z, a.X), math.atan2(b.Z, b.X)
	local turn = (angleB - angleA + math.pi) % (2 * math.pi) - math.pi
	local radiusA, radiusB = Vector3.new(a.X, 0, a.Z).Magnitude, Vector3.new(b.X, 0, b.Z).Magnitude
	local angle, radius = angleA + turn * t, radiusA + (radiusB - radiusA) * t
	local up = if (b - a).Magnitude > config.arcFrom then math.sin(t * math.pi) * config.arcHeight else 0
	local position = Vector3.new(math.cos(angle) * radius, a.Y + (b.Y - a.Y) * t + up, math.sin(angle) * radius)
	return from.Rotation:Lerp(to.Rotation, t) + position
end

-- Moves the camera from `from` to `to` in `time` seconds (smooth), unless the flight is skipped.
local function glide(camera: Camera, from: CFrame, to: CFrame, time: number, current: Flight)
	local elapsed = 0
	while elapsed < time and not current.skipped do
		elapsed += RunService.RenderStepped:Wait()
		local t = math.clamp(elapsed / time, 0, 1)
		camera.CFrame = between(from, to, t * t * (3 - 2 * t))
	end
	if not current.skipped then
		camera.CFrame = to
	end
end

-- Flies to what `broken` and `restored` show (together) around `focus` (the spot). Returns at once; call `finish`
-- when the building stands.
function RestoreCamera.start(broken: Model, restored: Model, focus: Vector3)
	if flight then
		return
	end
	local low, high = boxOf({ broken, restored }, focus) -- both: the new building may be much higher
	if not low or not high then
		return
	end
	local camera = workspace.CurrentCamera
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local current: Flight = {
		home = camera.CFrame,
		view = viewOf(low, high, focus, if character then { broken, restored, character } else { broken, restored }),
		oldType = camera.CameraType,
		root = if root and root:IsA("BasePart") then root else nil,
		wasAnchored = if root and root:IsA("BasePart") then root.Anchored else false,
		skipped = false,
	}
	flight = current
	if current.root then
		current.root.Anchored = true
	end
	camera.CameraType = Enum.CameraType.Scriptable
	task.spawn(glide, camera, current.home, current.view, config.flyTime, current)
end

-- After the animation: a moment to look, then back (or at once when skipped).
function RestoreCamera.finish()
	local current = flight
	if not current then
		return
	end
	local camera = workspace.CurrentCamera
	local waited = 0
	while waited < config.holdTime and not current.skipped do
		waited += task.wait()
	end
	if not current.skipped then
		glide(camera, camera.CFrame, current.home, config.backTime, current)
		camera.CameraType = current.oldType
		if current.root then
			current.root.Anchored = current.wasAnchored
		end
	end
	flight = nil
end

function RestoreCamera.isFlying(): boolean
	return flight ~= nil
end

-- A click or a tap skips: the camera goes straight back (the animation keeps playing).
UserInputService.InputBegan:Connect(function(input: InputObject)
	local current = flight
	local clicked = input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
	if current and (clicked or Controls.is(input, "accept") or Controls.is(input, "back")) then
		current.skipped = true
		local camera = workspace.CurrentCamera
		camera.CFrame = current.home
		camera.CameraType = current.oldType
		if current.root then
			current.root.Anchored = current.wasAnchored
		end
	end
end)

return RestoreCamera
