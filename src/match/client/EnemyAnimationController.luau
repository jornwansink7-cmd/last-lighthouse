--!strict
-- Moves the parts of enemies that have a 3D model: plays the motions of Config/EnemyMeshes. The walk
-- follows their real speed, idle motions never stop and every hit (attribute Attacks) plays the
-- attack. Only the look on this client changes (Motor6D.C0); the server never moves the joints.
-- Placeholders have no joints and are skipped.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local EnemyMeshes = require(ReplicatedStorage.Shared.Config.EnemyMeshes)
local GameState = require(ReplicatedStorage.Shared.GameState)

local Attr = GameState.EnemyAttributes

local ENEMY_TAG = "Enemy"
local WALK_SPEED_MIN = 0.5 -- studs per second: slower counts as standing still
local SPEED_SMOOTHING = 10 -- per second; the server's moves arrive in small jumps
local RESCAN_INTERVAL = 1 -- seconds between looking for parts that are not streamed in (or broken off)

type Joint = { motor: Motor6D, rest: CFrame, motion: EnemyMeshes.Motion }
type Rig = {
	model: Model,
	config: EnemyMeshes.ModelConfig,
	root: BasePart,
	joints: { [string]: Joint },
	missing: boolean, -- some parts were not found yet
	nextScan: number,
	lastPosition: Vector3,
	speed: number,
	phase: number, -- radians of the walk cycle
	walk: number, -- 0 = standing, 1 = walking
	attackStart: number,
	offset: number, -- random, so a group does not move in step
	connection: RBXScriptConnection,
}

local EnemyAnimationController = {}

local rigs: { [Model]: Rig } = {}
local random = Random.new()

local function findJoints(rig: Rig, now: number)
	rig.missing = false
	rig.nextScan = now + RESCAN_INTERVAL
	for name, motion in rig.config.motions do
		if not rig.joints[name] then
			local part = rig.model:FindFirstChild(name)
			local motor = part and part:FindFirstChildOfClass("Motor6D")
			if motor then
				rig.joints[name] = { motor = motor, rest = motor.C0, motion = motion }
			else
				rig.missing = true
			end
		end
	end
end

-- nil for a placeholder, or while the model is not streamed in yet.
local function buildRig(model: Model, now: number): Rig?
	local modelId = model:GetAttribute(Attr.ModelId)
	local config = if typeof(modelId) == "string" then EnemyMeshes.models[modelId] else nil
	local root = model:FindFirstChild("HumanoidRootPart")
	if not config or not root or not root:IsA("BasePart") or not model:FindFirstChildWhichIsA("Motor6D", true) then
		return nil
	end
	local rig: Rig
	rig = {
		model = model,
		config = config,
		root = root,
		joints = {},
		missing = true,
		nextScan = 0,
		lastPosition = root.Position,
		speed = 0,
		phase = random:NextNumber(0, 2 * math.pi),
		walk = 0,
		attackStart = -math.huge,
		offset = random:NextNumber(0, 10),
		connection = model:GetAttributeChangedSignal(Attr.Attacks):Connect(function()
			rig.attackStart = os.clock()
		end),
	}
	findJoints(rig, now)
	return rig
end

-- 0 -> 1 (arms up) in the first part of a hit, then quickly back to 0.
local function attackAmount(progress: number): number
	local peak = EnemyMeshes.attackPeak
	if progress >= 1 then
		return 0
	elseif progress < peak then
		return math.sin(progress / peak * math.pi / 2)
	end
	return (1 - (progress - peak) / (1 - peak)) ^ 2
end

local function animate(rig: Rig, dt: number, now: number, cameraPosition: Vector3)
	local config = rig.config
	local position = rig.root.Position
	local moved = (position - rig.lastPosition).Magnitude -- up the tower counts too
	rig.lastPosition = position
	rig.speed += (moved / dt - rig.speed) * math.min(1, dt * SPEED_SMOOTHING)
	rig.phase = (rig.phase + moved / config.strideLength * 2 * math.pi) % (2 * math.pi)
	local walking = if rig.speed > WALK_SPEED_MIN then 1 else 0
	rig.walk += (walking - rig.walk) * math.min(1, dt * EnemyMeshes.blendSpeed)
	if (position - cameraPosition).Magnitude > EnemyMeshes.maxDistance then
		return
	end
	if rig.missing and now >= rig.nextScan then
		findJoints(rig, now)
	end

	local time = now + rig.offset
	local hit = attackAmount((now - rig.attackStart) / config.attackTime)
	for _, joint in rig.joints do
		local motion = joint.motion
		local angles, move = Vector3.zero, Vector3.zero
		local phase = rig.phase + (motion.walkPhase or 0) * 2 * math.pi
		if motion.walk then
			angles += motion.walk * (math.sin(phase) * rig.walk)
		end
		if motion.walkLift then
			angles += motion.walkLift * (math.max(0, math.cos(phase)) * rig.walk)
		end
		if motion.lean then
			angles += motion.lean * rig.walk
		end
		if motion.idle or motion.idleMove then
			local idle = math.sin(time * (motion.idleSpeed or EnemyMeshes.idleSpeed))
			angles += (motion.idle or Vector3.zero) * idle
			move += (motion.idleMove or Vector3.zero) * idle
		end
		if motion.spin then
			angles += motion.spin * time
		end
		if hit > 0 then
			angles += (motion.attack or Vector3.zero) * hit
			move += (motion.attackMove or Vector3.zero) * hit
		end
		if motion.fall then
			move -= Vector3.new(0, time * EnemyMeshes.fallsPerSecond % 1 * motion.fall, 0)
		end
		joint.motor.C0 = joint.rest * CFrame.new(move) * CFrame.Angles(math.rad(angles.X), math.rad(angles.Y), math.rad(angles.Z))
	end
end

local function remove(model: Model)
	local rig = rigs[model]
	if rig then
		rig.connection:Disconnect()
		rigs[model] = nil
	end
end

function EnemyAnimationController:Start()
	CollectionService:GetInstanceRemovedSignal(ENEMY_TAG):Connect(function(instance)
		remove(instance :: Model)
	end)
	RunService.PreRender:Connect(function(dt: number)
		local now = os.clock()
		local cameraPosition = workspace.CurrentCamera.CFrame.Position
		for _, model in CollectionService:GetTagged(ENEMY_TAG) do
			if not model:IsA("Model") then
				continue
			end
			local rig: Rig? = rigs[model]
			if rig and not rig.root.Parent then -- streamed out
				remove(model)
				rig = nil
			end
			local current = rig or buildRig(model, now)
			if current then
				rigs[model] = current
				animate(current, math.max(dt, 1e-3), now, cameraPosition)
			end
		end
	end)
end

return EnemyAnimationController
