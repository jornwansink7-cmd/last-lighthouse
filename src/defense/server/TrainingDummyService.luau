--!strict
-- Training dummies in the Defense map to try weapons on. They count as enemies for shooting
-- (tag "Enemy"), show damage numbers and stand up again a few seconds after they fall.
--   * A still dummy on a post (Config/Combat.trainingDummy).
--   * A walking dummy that paces back and forth (Config/Combat.movingDummy). It has a
--     BaseWalkSpeed like an enemy, so the light beam and the Vuurtorenstraal visibly slow it,
--     and burning (Signaalwerper) shows on it.
-- They only stand there before the first wave: during a match they would block shots.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Combat = require(ReplicatedStorage.Shared.Config.Combat)
local GameState = require(ReplicatedStorage.Shared.GameState)
local EnemySpeed = require(script.Parent.Match.EnemySpeed)

local ENEMY_TAG = "Enemy"
local DUMMY_COLOR = Color3.fromRGB(150, 130, 100)
local MOVING_COLOR = Color3.fromRGB(120, 140, 160)
local POST_COLOR = Color3.fromRGB(90, 66, 44)
local TARGET_COLOR = Color3.fromRGB(200, 60, 55)

local TrainingDummyService = {}

local dummies: { [Model]: boolean } = {}

local function isWaiting(): boolean
	local state = ReplicatedStorage:GetAttribute(GameState.Attributes.MatchState)
	return state == nil or state == GameState.MatchStates.Waiting
end

local function makePart(name: string, size: Vector3, cframe: CFrame, color: Color3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.Fabric
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- Builds the dummy body around `base` (feet). Returns the model and its humanoid.
local function buildBody(name: string, displayName: string, base: CFrame, color: Color3, maxHealth: number, withPost: boolean): (Model, Humanoid)
	local model = Instance.new("Model")
	model.Name = name
	if withPost then
		makePart("Post", Vector3.new(0.6, 3, 0.6), base * CFrame.new(0, 1.5, 0), POST_COLOR, model)
	else
		makePart("Legs", Vector3.new(1.6, 3, 0.8), base * CFrame.new(0, 1.5, 0), color, model)
	end
	local root = makePart("HumanoidRootPart", Vector3.new(2, 2, 1), base * CFrame.new(0, 4, 0), color, model)
	root.Transparency = 1
	root.CanCollide = false
	makePart("Torso", Vector3.new(2, 2.4, 1), base * CFrame.new(0, 4.2, 0), color, model)
	makePart("Arms", Vector3.new(4.4, 0.6, 0.6), base * CFrame.new(0, 4.9, 0), color, model)
	makePart("Head", Vector3.new(1.4, 1.4, 1.4), base * CFrame.new(0, 6.1, 0), color, model)
	makePart("Target", Vector3.new(1, 1, 0.1), base * CFrame.new(0, 4.4, -0.55), TARGET_COLOR, model).Material =
		Enum.Material.SmoothPlastic
	model.PrimaryPart = root

	local humanoid = Instance.new("Humanoid")
	humanoid.RequiresNeck = false
	humanoid.BreakJointsOnDeath = false
	humanoid.MaxHealth = maxHealth
	humanoid.Health = maxHealth
	humanoid.DisplayName = displayName
	humanoid.HealthDisplayDistance = 40
	humanoid.Parent = model
	return model, humanoid
end

-- Hides a fallen dummy and calls `respawn` after the respawn time.
local function onFall(model: Model, humanoid: Humanoid, respawn: () -> ())
	humanoid.Died:Connect(function()
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") and part.Name ~= "Post" then
				part.Transparency = 1
				part.CanQuery = false
			end
		end
		task.delay(Combat.trainingDummy.respawnTime, function()
			if dummies[model] then -- not removed by the start of a match
				dummies[model] = nil
				model:Destroy()
				respawn()
			end
		end)
	end)
end

local function spawnDummy()
	local settings = Combat.trainingDummy
	local base = CFrame.new(settings.position) * CFrame.Angles(0, math.pi, 0) -- faces the lighthouse
	local model, humanoid = buildBody("TrainingDummy", "Oefenpop", base, DUMMY_COLOR, settings.maxHealth, true)
	model.Parent = workspace
	dummies[model] = true
	CollectionService:AddTag(model, ENEMY_TAG)
	onFall(model, humanoid, spawnDummy)
end

local function spawnMovingDummy()
	local settings = Combat.movingDummy
	local from, to = settings.from, settings.to
	local base = CFrame.lookAt(from, to)
	local model, humanoid = buildBody("MovingDummy", "Bewegende oefenpop", base, MOVING_COLOR, settings.maxHealth, false)
	model:SetAttribute(GameState.EnemyAttributes.BaseWalkSpeed, settings.walkSpeed)
	model.Parent = workspace
	dummies[model] = true
	CollectionService:AddTag(model, ENEMY_TAG)
	EnemySpeed.refresh(model)

	-- Anchored and moved by hand: walks at humanoid.WalkSpeed, which EnemySpeed lowers while slowed.
	local feet = from
	local target = to
	local offset = base:ToObjectSpace(model:GetPivot())
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function(dt: number)
		if not model.Parent or humanoid.Health <= 0 then
			connection:Disconnect()
			return
		end
		local toTarget = target - feet
		local step = humanoid.WalkSpeed * dt
		if toTarget.Magnitude <= step then
			feet = target
			target = if target == to then from else to
		else
			feet += toTarget.Unit * step
		end
		model:PivotTo(CFrame.lookAt(feet, feet + (target - feet).Unit) * offset)
	end)
	onFall(model, humanoid, spawnMovingDummy)
end

local function refresh()
	for model in dummies do
		model:Destroy()
	end
	table.clear(dummies)
	if isWaiting() then
		spawnDummy()
		spawnMovingDummy()
	end
end

function TrainingDummyService:Start()
	ReplicatedStorage:GetAttributeChangedSignal(GameState.Attributes.MatchState):Connect(refresh)
	refresh()
end

return TrainingDummyService
