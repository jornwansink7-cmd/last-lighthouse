--!strict
-- After buying an upgrade at the ghost fisherman: the camera flies to the building, you watch the
-- restore animation (RestoreAnimation), and it flies back. A click (or tap) skips the flight. The
-- player stands still meanwhile. Times and distances in Config/Lobby.restoreCamera.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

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

-- Where the camera looks from: on the side of the square (buildings face it), a bit above.
local function viewOf(low: Vector3, high: Vector3, focus: Vector3): CFrame
	local center = Vector3.new(focus.X, (low.Y + high.Y) / 2, focus.Z)
	local size = high - low
	local flat = Vector3.new(-center.X, 0, -center.Z)
	local towardSquare = if flat.Magnitude > config.middleRadius then flat.Unit else Vector3.new(0, 0, -1)
	local distance = math.max(config.minDistance, math.max(size.X, size.Y, size.Z) * config.sizeFactor + config.padding)
	local angle = math.rad(config.elevation)
	local eye = center + towardSquare * distance * math.cos(angle) + Vector3.new(0, distance * math.sin(angle), 0)
	return CFrame.lookAt(eye, center)
end

-- Moves the camera from `from` to `to` in `time` seconds (smooth), unless the flight is skipped.
local function glide(camera: Camera, from: CFrame, to: CFrame, time: number, current: Flight)
	local elapsed = 0
	while elapsed < time and not current.skipped do
		elapsed += RunService.RenderStepped:Wait()
		local t = math.clamp(elapsed / time, 0, 1)
		camera.CFrame = from:Lerp(to, t * t * (3 - 2 * t))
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
		view = viewOf(low, high, focus),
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
	if current and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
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
