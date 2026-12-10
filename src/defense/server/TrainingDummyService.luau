--!strict
-- A training dummy in the Defense map to try weapons on. It counts as an enemy for shooting
-- (tag "Enemy"), never moves, shows damage numbers and stands up again a few seconds after it falls.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Combat = require(ReplicatedStorage.Shared.Config.Combat)

local ENEMY_TAG = "Enemy"
local DUMMY_COLOR = Color3.fromRGB(150, 130, 100)
local POST_COLOR = Color3.fromRGB(90, 66, 44)

local TrainingDummyService = {}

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

local function spawnDummy()
	local settings = Combat.trainingDummy
	local base = CFrame.new(settings.position) * CFrame.Angles(0, math.pi, 0) -- faces the lighthouse

	local model = Instance.new("Model")
	model.Name = "TrainingDummy"
	makePart("Post", Vector3.new(0.6, 3, 0.6), base * CFrame.new(0, 1.5, 0), POST_COLOR, model)
	local root = makePart("HumanoidRootPart", Vector3.new(2, 2, 1), base * CFrame.new(0, 4, 0), DUMMY_COLOR, model)
	root.Transparency = 1
	root.CanCollide = false
	makePart("Torso", Vector3.new(2, 2.4, 1), base * CFrame.new(0, 4.2, 0), DUMMY_COLOR, model)
	makePart("Arms", Vector3.new(4.4, 0.6, 0.6), base * CFrame.new(0, 4.9, 0), DUMMY_COLOR, model)
	local head = makePart("Head", Vector3.new(1.4, 1.4, 1.4), base * CFrame.new(0, 6.1, 0), DUMMY_COLOR, model)
	makePart("Target", Vector3.new(1, 1, 0.1), base * CFrame.new(0, 4.4, -0.55), Color3.fromRGB(200, 60, 55), model).Material =
		Enum.Material.SmoothPlastic
	model.PrimaryPart = head

	local humanoid = Instance.new("Humanoid")
	humanoid.RequiresNeck = false
	humanoid.BreakJointsOnDeath = false
	humanoid.MaxHealth = settings.maxHealth
	humanoid.Health = settings.maxHealth
	humanoid.DisplayName = "Oefenpop"
	humanoid.HealthDisplayDistance = 40
	humanoid.Parent = model

	model.Parent = workspace
	CollectionService:AddTag(model, ENEMY_TAG)

	humanoid.Died:Connect(function()
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") and part.Name ~= "Post" then
				part.Transparency = 1
				part.CanQuery = false
			end
		end
		task.delay(settings.respawnTime, function()
			model:Destroy()
			spawnDummy()
		end)
	end)
end

function TrainingDummyService:Start()
	spawnDummy()
end

return TrainingDummyService
