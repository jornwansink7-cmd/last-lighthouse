--!strict
-- Builds an enemy body. A model in ServerStorage.EnemyModels.<RoleId> (later: voxel MeshParts)
-- is used when it exists; otherwise a grey placeholder of a few Parts is built from the role's
-- size and colour. Placeholder parts have fixed names (Legs, Torso, Arms, Head, Eyes; the Flyer
-- has Body, LeftWing, RightWing, Head, Eyes), so they can be swapped for MeshParts later.
-- Every body faces -Z, has a HumanoidRootPart as PrimaryPart, and all parts are anchored and
-- non-colliding (enemies are moved by the server and only hit by raycasts).

local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)

local MODELS_FOLDER = "EnemyModels"
local EYE_COLOR = Color3.fromRGB(255, 70, 60)

local EnemyModels = {}

local function makePart(model: Model, name: string, size: Vector3, position: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = CFrame.new(position)
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = model
	return part
end

-- A standing body: legs, torso, arms, head and glowing eyes; feet at the origin.
local function buildWalkerShape(model: Model, size: Vector3, color: Color3)
	local w, h, d = size.X, size.Y, size.Z
	local legsH, torsoH = h * 0.4, h * 0.35
	local headSize = math.min(w * 0.6, h * 0.22)
	local torsoW = w * 0.65
	makePart(model, "Legs", Vector3.new(torsoW * 0.85, legsH, d * 0.8), Vector3.new(0, legsH / 2, 0), color)
	makePart(model, "Torso", Vector3.new(torsoW, torsoH, d), Vector3.new(0, legsH + torsoH / 2, 0), color)
	makePart(model, "Arms", Vector3.new(w, torsoH * 0.3, d * 0.7), Vector3.new(0, legsH + torsoH * 0.8, -d * 0.1), color)
	local headY = legsH + torsoH + headSize / 2
	makePart(model, "Head", Vector3.new(headSize, headSize, headSize), Vector3.new(0, headY, 0), color)
	local eyes = makePart(model, "Eyes", Vector3.new(headSize * 0.7, headSize * 0.15, 0.1), Vector3.new(0, headY + headSize * 0.1, -headSize / 2 - 0.05), EYE_COLOR)
	eyes.Material = Enum.Material.Neon
end

-- A flying body: a body with two wings, a head at the front and glowing eyes; bottom at the origin.
local function buildFlyerShape(model: Model, size: Vector3, color: Color3)
	local w, h, d = size.X, size.Y, size.Z
	makePart(model, "Body", Vector3.new(w * 0.35, h * 0.6, d), Vector3.new(0, h * 0.4, 0), color)
	makePart(model, "LeftWing", Vector3.new(w * 0.33, h * 0.12, d * 0.7), Vector3.new(-w * 0.335, h * 0.55, 0), color)
	makePart(model, "RightWing", Vector3.new(w * 0.33, h * 0.12, d * 0.7), Vector3.new(w * 0.335, h * 0.55, 0), color)
	local headSize = h * 0.45
	makePart(model, "Head", Vector3.new(headSize, headSize, headSize), Vector3.new(0, h * 0.55, -d / 2 - headSize / 2), color)
	local eyes = makePart(model, "Eyes", Vector3.new(headSize * 0.7, headSize * 0.18, 0.1), Vector3.new(0, h * 0.6, -d / 2 - headSize - 0.05), EYE_COLOR)
	eyes.Material = Enum.Material.Neon
end

local function prepare(model: Model)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide = false
			part.CanTouch = false
			part.Massless = true
		end
	end
end

-- Builds the body for a role. Returns the model and the pivot's offset from the feet (bottom
-- centre), so the caller can place it with model:PivotTo(feetCFrame * offset).
function EnemyModels.build(roleId: string): (Model, CFrame)
	local config = Enemies.roles[roleId]
	assert(config, `Unknown enemy role "{roleId}": add it to Config/Enemies.luau`)

	local folder = ServerStorage:FindFirstChild(MODELS_FOLDER)
	local template = folder and folder:FindFirstChild(roleId)
	local model: Model
	if template and template:IsA("Model") then
		model = template:Clone()
	else
		model = Instance.new("Model")
		if roleId == "Flyer" then
			buildFlyerShape(model, config.size, config.color)
		else
			buildWalkerShape(model, config.size, config.color)
		end
		local root = makePart(model, "HumanoidRootPart", Vector3.new(config.size.X * 0.5, config.size.Y * 0.5, config.size.Z), Vector3.new(0, config.size.Y / 2, 0), config.color)
		root.Transparency = 1
		model.PrimaryPart = root
	end
	model.Name = roleId
	prepare(model)

	local root = model:FindFirstChild("HumanoidRootPart")
	assert(root and root:IsA("BasePart"), `Enemy model "{roleId}" needs a HumanoidRootPart`)
	model.PrimaryPart = root

	local boxCFrame, boxSize = model:GetBoundingBox()
	local feet = CFrame.new(boxCFrame.Position - Vector3.new(0, boxSize.Y / 2, 0))
	return model, feet:ToObjectSpace(model:GetPivot())
end

return EnemyModels
