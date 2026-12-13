--!strict
-- Moves the arms, legs, body and head of enemies that have a 3D model (Config/EnemyMeshes): a walk
-- that follows their real speed, slow breathing while standing and a slam for every hit (attribute
-- Attacks). Only the look on this client changes (Motor6D.C0); the server never moves the joints.
-- Placeholders have no joints and are skipped.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local EnemyMeshes = require(ReplicatedStorage.Shared.Config.EnemyMeshes)
local GameState = require(ReplicatedStorage.Shared.GameState)

local Attr = GameState.EnemyAttributes
local config = EnemyMeshes.animation

local ENEMY_TAG = "Enemy"
local WALK_SPEED_MIN = 0.5 -- studs per second: slower counts as standing still
local SPEED_SMOOTHING = 10 -- per second; the server's moves arrive in small jumps

type Joint = { motor: Motor6D, rest: CFrame }
type Rig = {
	root: BasePart,
	joints: { [string]: Joint },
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

-- nil while the model is a placeholder or not completely streamed in yet.
local function buildRig(model: Model): Rig?
	local role = model:GetAttribute(Attr.Role)
	local modelConfig = if typeof(role) == "string" then EnemyMeshes.models[role] else nil
	local root = model:FindFirstChild("HumanoidRootPart")
	if not modelConfig or not root or not root:IsA("BasePart") then
		return nil
	end
	local joints: { [string]: Joint } = {}
	for name in modelConfig.parts do
		local part = model:FindFirstChild(name)
		local motor = part and part:FindFirstChildOfClass("Motor6D")
		if not motor then
			return nil
		end
		joints[name] = { motor = motor, rest = motor.C0 }
	end
	local rig: Rig
	rig = {
		root = root,
		joints = joints,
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
	return rig
end

local function turn(rig: Rig, name: string, rotation: CFrame)
	local joint = rig.joints[name]
	if joint then
		joint.motor.C0 = joint.rest * rotation
	end
end

-- 0 -> 1 (arms up) in the first part of a hit, then quickly back to 0.
local function attackAmount(progress: number): number
	if progress >= 1 then
		return 0
	elseif progress < 0.45 then
		return math.sin(progress / 0.45 * math.pi / 2)
	end
	return (1 - (progress - 0.45) / 0.55) ^ 2
end

local function animate(rig: Rig, dt: number, now: number, cameraPosition: Vector3)
	local position = rig.root.Position
	local moved = (position - rig.lastPosition) * Vector3.new(1, 0, 1)
	rig.lastPosition = position
	rig.speed += (moved.Magnitude / dt - rig.speed) * math.min(1, dt * SPEED_SMOOTHING)
	rig.phase = (rig.phase + moved.Magnitude / config.strideLength * 2 * math.pi) % (2 * math.pi)
	local walking = if rig.speed > WALK_SPEED_MIN then 1 else 0
	rig.walk += (walking - rig.walk) * math.min(1, dt * config.blendSpeed)
	if (position - cameraPosition).Magnitude > config.maxDistance then
		return
	end

	local swing = math.sin(rig.phase) * rig.walk
	local idle = math.sin((now + rig.offset) * config.idleSpeed)
	local hit = attackAmount((now - rig.attackStart) / config.attackTime)
	local lift = math.rad(config.attackArmLift) * hit
	local arm = math.rad(config.armSwing) * swing
	local idleArm = math.rad(config.idleArmSwing) * idle
	local leg = math.rad(config.legSwing) * swing

	turn(rig, "LeftLeg", CFrame.Angles(leg, 0, 0))
	turn(rig, "RightLeg", CFrame.Angles(-leg, 0, 0))
	turn(rig, "LeftArm", CFrame.Angles(-arm + idleArm + lift, 0, 0))
	turn(rig, "RightArm", CFrame.Angles(arm - idleArm + lift, 0, 0))
	turn(rig, "Torso", CFrame.Angles(-math.rad(config.attackLean) * hit, 0, math.rad(config.bodySway) * swing))
	turn(rig, "Head", CFrame.Angles(0, 0, math.rad(config.headTilt) * idle))
	turn(rig, "Drips", CFrame.new(0, -((now + rig.offset) * config.dripSpeed % 1) * config.dripFall, 0))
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
			if model:IsA("Model") then
				local rig = rigs[model]
				if rig and not rig.root.Parent then -- streamed out
					remove(model)
					rig = nil :: any
				end
				if not rig then
					local built = buildRig(model)
					if not built then
						continue
					end
					rigs[model] = built
					rig = built
				end
				animate(rig, math.max(dt, 1e-3), now, cameraPosition)
			end
		end
	end)
end

return EnemyAnimationController
