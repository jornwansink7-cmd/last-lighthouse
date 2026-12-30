--!strict
-- Moves the parts of enemies that have a 3D model: plays the motions of Config/EnemyMeshes. The walk
-- follows their real speed, idle motions never stop and every hit (attribute Attacks) plays the
-- attack; a boss also moves with its special attacks (attribute Special). Only the look on this client changes (Motor6D.C0); the server never moves the joints.
-- Placeholders have no joints and are skipped.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Bosses = require(ReplicatedStorage.Shared.Config.Bosses)
local EnemyMeshes = require(ReplicatedStorage.Shared.Config.EnemyMeshes)
local Graphics = require(ReplicatedStorage.Shared.Graphics)
local GraphicsConfig = require(ReplicatedStorage.Shared.Config.Graphics)
local GameState = require(ReplicatedStorage.Shared.GameState)

local Attr = GameState.EnemyAttributes

local ENEMY_TAG = "Enemy"
local WALK_SPEED_MIN = 0.5 -- studs per second: slower counts as standing still
local SPEED_SMOOTHING = 10 -- per second; the server's moves arrive in small jumps
-- Special attacks of bosses, in seconds
local STRIKE_TIME = 0.15 -- from charged to the blow
local STRIKE_HOLD = 0.2
local RECOVER_TIME = 0.6
local SHAKE_SPEED = 22 -- radians per second
local CLIMB_BLEND = 7 -- per second: how fast the arms go up and down again
local CLIMB_ARMS = 135 -- degrees the arms reach up while it climbs
local CLIMB_REACH = 35 -- degrees they go up and down in turns
local CLIMB_SPEED = 9 -- radians per second
local RESCAN_INTERVAL = 1 -- seconds between looking for parts that are not streamed in (or broken off)

type Joint = { motor: Motor6D, rest: CFrame, scale: number, motion: EnemyMeshes.Motion }
type Rig = {
	model: Model,
	config: EnemyMeshes.ModelConfig,
	root: BasePart,
	joints: { [string]: Joint },
	missing: boolean, -- some parts were not found yet
	nextScan: number,
	lastPosition: Vector3,
	speed: number,
	waited: number, -- seconds since it last moved, when it may skip frames (light graphics)
	waitedFrames: number,
	scale: number, -- of the body (attribute BodyScale)
	phase: number, -- radians of the walk cycle
	walk: number, -- 0 = standing, 1 = walking
	climb: number, -- 0..1: climbs with its arms (attribute Climbing)
	attackStart: number,
	special: any, -- values of the special attack (Config/Bosses.attacks), nil = none yet
	specialStart: number,
	offset: number, -- random, so a group does not move in step
	connections: { RBXScriptConnection },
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
				rig.joints[name] = { motor = motor, rest = motor.C0, scale = rig.scale, motion = motion }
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
		scale = (model:GetAttribute(Attr.BodyScale) :: number?) or 1,
		phase = random:NextNumber(0, 2 * math.pi),
		waited = 0,
		waitedFrames = 0,
		walk = 0,
		climb = 0,
		attackStart = -math.huge,
		special = nil,
		specialStart = -math.huge,
		offset = random:NextNumber(0, 10),
		connections = {
			model:GetAttributeChangedSignal(Attr.BodyScale):Connect(function()
				rig.scale = (model:GetAttribute(Attr.BodyScale) :: number?) or 1
			end),
			model:GetAttributeChangedSignal(Attr.Attacks):Connect(function()
				rig.attackStart = os.clock()
			end),
			model:GetAttributeChangedSignal(Attr.Special):Connect(function()
				local value = model:GetAttribute(Attr.Special)
				local attackId = if typeof(value) == "string" then string.match(value, "^(%w+):") else nil
				rig.special = if attackId then (Bosses.attacks :: any)[attackId] else nil
				rig.specialStart = os.clock()
			end),
		},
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

-- How far a special attack is after `t` seconds: `charge` (0..1: angles, move, shake), `strike`
-- (0..1: hit, hitMove) and `turn` (degrees, along with the beam of a Laser). nil = over.
local function specialAmounts(special: any, t: number): (number?, number, number)
	local windup: number = special.windup
	local function rampDown(start: number, time: number): number
		return 1 - math.clamp((t - start) / time, 0, 1)
	end
	if special.kind == "Stomp" then
		if t > windup + STRIKE_HOLD + RECOVER_TIME then
			return nil, 0, 0
		end
		local charge = math.sin(math.min(t / windup, 1) * math.pi / 2) * rampDown(windup - STRIKE_TIME, STRIKE_TIME)
		local strike = math.clamp((t - windup + STRIKE_TIME) / STRIKE_TIME, 0, 1) * rampDown(windup + STRIKE_HOLD, RECOVER_TIME)
		return charge, strike, 0
	end
	local ready = windup * 0.5
	local ending = windup + (special.sweepTime or special.dashTime or special.hidden or special.hold or 0)
	if t > ending + RECOVER_TIME then
		return nil, 0, 0
	end
	local charge = math.sin(math.min(t / ready, 1) * math.pi / 2) * rampDown(ending, RECOVER_TIME)
	local turn = 0
	if special.sweepTime then
		-- The beam goes from -sweepAngle / 2 to +sweepAngle / 2 (match/server/BossAttacks).
		turn = (math.clamp((t - windup) / special.sweepTime, 0, 1) - 0.5) * special.sweepAngle * charge
	end
	local strike = math.clamp((t - ending + STRIKE_TIME) / STRIKE_TIME, 0, 1) * rampDown(ending + STRIKE_HOLD, RECOVER_TIME - STRIKE_HOLD)
	return charge, strike, turn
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
	local charge: number?, strike, turn = nil, 0, 0
	if rig.special then
		charge, strike, turn = specialAmounts(rig.special, now - rig.specialStart)
		if not charge then
			rig.special = nil
		end
	end
	rig.climb += ((if rig.model:GetAttribute(Attr.Climbing) then 1 else 0) - rig.climb) * math.min(1, dt * CLIMB_BLEND)
	for name, joint in rig.joints do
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
		if rig.climb > 0.01 and (name == "LeftArm" or name == "RightArm") then
			local reach = math.sin(now * CLIMB_SPEED + (if name == "LeftArm" then 0 else math.pi))
			angles = angles * (1 - rig.climb) + Vector3.new(CLIMB_ARMS + reach * CLIMB_REACH, 0, 0) * rig.climb
		end
		if motion.spin then
			angles += motion.spin * time
		end
		if hit > 0 then
			angles += (motion.attack or Vector3.zero) * hit
			move += (motion.attackMove or Vector3.zero) * hit
		end
		local special = if charge and motion.special then motion.special[rig.special.pose or rig.special.kind] else nil
		if charge and special then
			angles += (special.angles or Vector3.zero) * charge + (special.hit or Vector3.zero) * strike
			angles += (special.shake or Vector3.zero) * (math.sin(now * SHAKE_SPEED) * charge)
			angles += Vector3.new(0, (special.turn or 0) * turn, 0)
			move += (special.move or Vector3.zero) * charge + (special.hitMove or Vector3.zero) * strike
		end
		if motion.fall then
			move -= Vector3.new(0, time * EnemyMeshes.fallsPerSecond % 1 * motion.fall, 0)
		end
		local rest = joint.rest
		if rig.scale ~= joint.scale then -- made smaller after its joints were read
			rest = rest.Rotation + rest.Position * (rig.scale / joint.scale)
		end
		joint.motor.C0 = rest * CFrame.new(move * rig.scale) * CFrame.Angles(math.rad(angles.X), math.rad(angles.Y), math.rad(angles.Z))
	end
end

local function remove(model: Model)
	local rig = rigs[model]
	if rig then
		for _, connection in rig.connections do
			connection:Disconnect()
		end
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
		local light = Graphics.isLight()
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
				current.waited += dt
				current.waitedFrames += 1
				local far = light and (current.root.Position - cameraPosition).Magnitude > GraphicsConfig.farEnemies
				if not far or current.waitedFrames >= GraphicsConfig.farFrames then
					animate(current, math.max(current.waited, 1e-3), now, cameraPosition)
					current.waited, current.waitedFrames = 0, 0
				end
			end
		end
	end)
end

return EnemyAnimationController
