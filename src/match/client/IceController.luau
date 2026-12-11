--!strict
-- Slippery ice (story stage 7, Defense Poolvuurtoren: ground with material Ice): the player keeps sliding. Every frame the
-- movement only turns towards where the keys point (WASD/arrows or a gamepad stick, camera-relative)
-- by StoryStages.iceGrip per second. On touch-only devices ice stays normal ground. Movement is the client's own
-- (it owns its character), so this needs no server; enemies walk normally.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)

local BIND_NAME = "IceSlide"
local MIN_SLIDE_SPEED = 0.5 -- studs/s: slower than this counts as standing still
local STICK_DEADZONE = 0.2
local KEYS: { [Enum.KeyCode]: Vector3 } = {
	[Enum.KeyCode.W] = Vector3.new(0, 0, -1),
	[Enum.KeyCode.Up] = Vector3.new(0, 0, -1),
	[Enum.KeyCode.S] = Vector3.new(0, 0, 1),
	[Enum.KeyCode.Down] = Vector3.new(0, 0, 1),
	[Enum.KeyCode.A] = Vector3.new(-1, 0, 0),
	[Enum.KeyCode.Left] = Vector3.new(-1, 0, 0),
	[Enum.KeyCode.D] = Vector3.new(1, 0, 0),
	[Enum.KeyCode.Right] = Vector3.new(1, 0, 0),
}

local IceController = {}

local slide = Vector3.zero -- current horizontal velocity while on ice
local normalSpeed: number? = nil -- WalkSpeed before stepping on the ice

-- Where the keys point, flat in the world (length 0..1).
local function wantedDirection(): Vector3
	local move = Vector3.zero
	if not UserInputService:GetFocusedTextBox() then
		for key, direction in KEYS do
			if UserInputService:IsKeyDown(key) then
				move += direction
			end
		end
	end
	if UserInputService.GamepadEnabled then
		for _, input in UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1) do
			if input.KeyCode == Enum.KeyCode.Thumbstick1 and input.Position.Magnitude > STICK_DEADZONE then
				move += Vector3.new(input.Position.X, 0, -input.Position.Y)
			end
		end
	end
	if move.Magnitude < 0.01 then
		return Vector3.zero
	end
	local world = workspace.CurrentCamera.CFrame:VectorToWorldSpace(move)
	local flat = Vector3.new(world.X, 0, world.Z)
	return if flat.Magnitude > 0.01 then flat.Unit * math.min(move.Magnitude, 1) else Vector3.zero
end

local function step(dt: number)
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") or humanoid.Health <= 0 then
		return
	end
	local onIce = humanoid.FloorMaterial == Enum.Material.Ice
	if not onIce then
		if normalSpeed then
			humanoid.WalkSpeed = normalSpeed
			normalSpeed = nil
		end
		-- Remember the speed so stepping onto the ice carries it on.
		local velocity = root.AssemblyLinearVelocity
		slide = Vector3.new(velocity.X, 0, velocity.Z)
		return
	end
	local baseSpeed = normalSpeed or humanoid.WalkSpeed
	normalSpeed = baseSpeed
	local wanted = wantedDirection() * baseSpeed
	local blend = math.min(StoryStages.iceGrip * dt, 1)
	slide += (wanted - slide) * blend
	if slide.Magnitude < MIN_SLIDE_SPEED and wanted.Magnitude == 0 then
		slide = Vector3.zero
		humanoid.WalkSpeed = baseSpeed
		humanoid:Move(Vector3.zero)
		return
	end
	humanoid.WalkSpeed = slide.Magnitude
	humanoid:Move(if slide.Magnitude > 0 then slide.Unit else Vector3.zero)
end

function IceController:Start()
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled and not UserInputService.GamepadEnabled then
		return -- touch controls are not read here: ice stays normal ground
	end
	-- After the built-in controls (Input priority) have moved the character this frame.
	RunService:BindToRenderStep(BIND_NAME, Enum.RenderPriority.Input.Value + 1, step)
end

return IceController
