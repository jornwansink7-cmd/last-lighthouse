--!strict
-- Builds an enemy body. A model in ServerStorage.EnemyModels.<model id> is used when it exists (load()
-- makes them from Config/EnemyMeshes; the model id is the role id, or the location's own model from
-- setModels); otherwise the grey placeholder from shared/EnemyShapes is built.
-- A replacement model for the ShieldBearer needs a part named Config/Enemies.shieldPartName.
-- Every body faces -Z, has a HumanoidRootPart as PrimaryPart, and all parts are non-colliding
-- (enemies are moved by the server and only hit by raycasts). Placeholders are anchored completely;
-- a model with joints (Motor6D) only has an anchored root, so the client can swing the rest.

local AssetService = game:GetService("AssetService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)
local EnemyMeshes = require(ReplicatedStorage.Shared.Config.EnemyMeshes)
local EnemyShapes = require(ReplicatedStorage.Shared.EnemyShapes)
local GameState = require(ReplicatedStorage.Shared.GameState)

local MODELS_FOLDER = "EnemyModels"
local ROOT_HEIGHT_ATTRIBUTE = "RootHeight" -- on a template: studs from the feet to the root's centre

local makePart = EnemyShapes.makePart

local EnemyModels = {}

local skin: Enemies.EnemySkin? = nil
local modelIds: { [string]: string } = {} -- role id -> own model of this location
local loading: { [string]: boolean } = {}
local BODY_PARTS = { Legs = true, Torso = true, Arms = true, Head = true, Body = true, LeftWing = true, RightWing = true }

local function prepare(model: Model)
	local hasJoints = model:FindFirstChildWhichIsA("Motor6D", true) ~= nil
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = not hasJoints or part.Name == "HumanoidRootPart"
			part.CanCollide = false
			part.CanTouch = false
			part.Massless = true
		end
	end
end

-- A small themed piece on the head (grey placeholder in the location's colours; fixed name
-- "SkinPiece" so a MeshPart can replace it later).
local function addSkinPiece(model: Model, head: BasePart, piece: string, color: Color3)
	local s = head.Size
	local top = head.Position + Vector3.new(0, s.Y / 2, 0)
	local function piecePart(name: string, size: Vector3, position: Vector3, neon: boolean)
		local part = makePart(model, name, size, position, color)
		if neon then
			part.Material = Enum.Material.Neon
		end
		return part
	end
	if piece == "LavaCrust" then
		-- a dark crust on the head with a glowing crack
		local crust = piecePart("SkinPiece", Vector3.new(s.X * 1.1, s.Y * 0.25, s.Z * 1.1), top + Vector3.new(0, s.Y * 0.1, 0), false)
		crust.Color = Color3.fromRGB(45, 30, 28)
		crust.Material = Enum.Material.Basalt
		piecePart("SkinPieceGlow", Vector3.new(s.X * 0.8, s.Y * 0.08, s.Z * 1.15), top + Vector3.new(0, s.Y * 0.05, 0), true)
	elseif piece == "Antenna" then
		piecePart("SkinPiece", Vector3.new(0.15, s.Y * 0.9, 0.15), top + Vector3.new(0, s.Y * 0.45, 0), false).Color =
			Color3.fromRGB(150, 155, 165)
		piecePart("SkinPieceGlow", Vector3.new(0.4, 0.4, 0.4), top + Vector3.new(0, s.Y * 0.95, 0), true)
	elseif piece == "Icicles" then
		for i, x in { -0.3, 0, 0.3 } do
			local length = s.Y * (if i == 2 then 0.6 else 0.4)
			local spike = piecePart(if i == 2 then "SkinPiece" else `SkinPiece{i}`, Vector3.new(0.25, length, 0.25), top + Vector3.new(x * s.X, length / 2, 0), false)
			spike.Material = Enum.Material.Ice
			spike.Transparency = 0.2
		end
	elseif piece == "Seaweed" then
		for i, x in { -0.35, 0.05, 0.35 } do
			local length = s.Y * (if i == 2 then 0.9 else 0.65)
			-- hangs down over the face side of the head
			piecePart(if i == 2 then "SkinPiece" else `SkinPiece{i}`, Vector3.new(0.3, length, 0.2), top + Vector3.new(x * s.X, 0.1 - length / 2, s.Z * (if i == 2 then 0.55 else -0.55)), false)
		end
	elseif piece == "HeadWrap" then
		piecePart("SkinPiece", Vector3.new(s.X * 1.15, s.Y * 0.3, s.Z * 1.15), top, false)
		piecePart("SkinPieceTail", Vector3.new(s.X * 0.35, s.Y * 1.1, 0.2), top + Vector3.new(s.X * 0.2, -s.Y * 0.45, s.Z * 0.6), false)
	elseif piece == "GhostFlame" then
		piecePart("SkinPiece", Vector3.new(s.X * 0.4, s.Y * 0.4, s.Z * 0.4), top + Vector3.new(0, s.Y * 0.3, 0), true)
		piecePart("SkinPieceTip", Vector3.new(s.X * 0.2, s.Y * 0.35, s.Z * 0.2), top + Vector3.new(0, s.Y * 0.65, 0), true)
	elseif piece == "Leaves" then
		piecePart("SkinPiece", Vector3.new(s.X * 1.3, s.Y * 0.2, s.Z * 0.6), top + Vector3.new(0, s.Y * 0.1, 0), false)
		piecePart("SkinPieceCross", Vector3.new(s.X * 0.6, s.Y * 0.2, s.Z * 1.3), top + Vector3.new(0, s.Y * 0.2, 0), false)
	elseif piece == "Lightning" then
		piecePart("SkinPiece", Vector3.new(s.X * 0.2, s.Y * 0.5, 0.2), top + Vector3.new(s.X * 0.1, s.Y * 0.25, 0), true)
		piecePart("SkinPieceTip", Vector3.new(s.X * 0.2, s.Y * 0.5, 0.2), top + Vector3.new(-s.X * 0.1, s.Y * 0.65, 0), true)
	elseif piece == "Horns" then
		piecePart("SkinPiece", Vector3.new(s.X * 0.18, s.Y * 0.6, s.Z * 0.18), top + Vector3.new(-s.X * 0.4, s.Y * 0.3, 0), true)
		piecePart("SkinPieceRight", Vector3.new(s.X * 0.18, s.Y * 0.6, s.Z * 0.18), top + Vector3.new(s.X * 0.4, s.Y * 0.3, 0), true)
	end
end

-- Paints a placeholder in the location's skin (Config/DefenseLocations). Models from
-- ServerStorage.EnemyModels and the boss keep their own look.
local function applySkin(model: Model, roleId: string)
	local current = skin
	if not current or roleId == "Boss" then
		return
	end
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			if BODY_PARTS[part.Name] then
				part.Color = part.Color:Lerp(current.body, current.bodyMix)
			elseif part.Name == "Eyes" then
				part.Color = current.eyes
			end
		end
	end
	local head = model:FindFirstChild("Head")
	if current.piece and head and head:IsA("BasePart") then
		addSkinPiece(model, head, current.piece, current.pieceColor)
	end
end

-- The look of this place's enemies (nil = plain grey placeholders).
function EnemyModels.setSkin(newSkin: Enemies.EnemySkin?)
	skin = newSkin
end

-- Which roles have an own model here (role id -> key in EnemyMeshes.models). Call before load().
function EnemyModels.setModels(models: { [string]: string }?)
	modelIds = models or {}
end

-- One jointed model from Config/EnemyMeshes, standing at the origin. Yields while the meshes load.
local function buildTemplate(modelId: string, config: EnemyMeshes.ModelConfig): Model
	local model = Instance.new("Model")
	model.Name = modelId
	model:SetAttribute(GameState.EnemyAttributes.ModelId, modelId)
	local root = makePart(model, "HumanoidRootPart", config.rootSize, Vector3.new(0, config.rootHeight, 0), Color3.new())
	root.Transparency = 1
	root.CastShadow = false
	model.PrimaryPart = root
	model:SetAttribute(ROOT_HEIGHT_ATTRIBUTE, config.rootHeight)

	-- All meshes at the same time: one by one would take many seconds.
	local loaded: { [string]: MeshPart } = {}
	local waiting, failure = 0, nil :: string?
	local thread = coroutine.running()
	for name, partConfig in config.parts do
		waiting += 1
		task.defer(function()
			local ok, result = pcall(function()
				return AssetService:CreateMeshPartAsync(Content.fromUri(partConfig.mesh), {
					CollisionFidelity = Enum.CollisionFidelity.Box,
				})
			end)
			if ok then
				loaded[name] = result
			else
				failure = `{name}: {result}`
			end
			waiting -= 1
			if waiting == 0 then
				task.spawn(thread)
			end
		end)
	end
	coroutine.yield()
	assert(not failure, failure)

	local parts: { [string]: BasePart } = {}
	for name, partConfig in config.parts do
		local part = loaded[name]
		part.Name = name
		part.Size = partConfig.size
		part.CFrame = CFrame.new(partConfig.center)
		if partConfig.glow then
			part.Material = Enum.Material.Neon
			part.Color = partConfig.glow
			part.CastShadow = false
			part.CanQuery = false
		else
			part.Material = Enum.Material.SmoothPlastic
			part.TextureID = config.texture
		end
		if EnemyMeshes.hiddenParts[name] then
			part.Transparency = 1
		end
		part.Parent = model
		parts[name] = part
	end
	for name, partConfig in config.parts do
		local parentName = config.parents[name] or string.match(name, "^(.+)Glow%d?$")
		local parent = if parentName then parts[parentName] else root
		assert(parent, `EnemyMeshes.{modelId}.{name}: no part "{parentName}" to hang on`)
		local motor = Instance.new("Motor6D")
		motor.Name = `{name}Joint`
		motor.Part0 = parent
		motor.Part1 = parts[name]
		motor.C0 = parent.CFrame:ToObjectSpace(CFrame.new(partConfig.joint))
		motor.C1 = parts[name].CFrame:ToObjectSpace(CFrame.new(partConfig.joint))
		motor.Parent = parts[name]
	end
	return model
end

-- Starts loading the voxel models of this match (one per role) into ServerStorage.EnemyModels. The
-- place calls it once it knows the location or stage. Until a model is ready, or when it cannot load, the role keeps its placeholder.
function EnemyModels.load()
	local folder = ServerStorage:FindFirstChild(MODELS_FOLDER)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = MODELS_FOLDER
		folder.Parent = ServerStorage
	end
	for _, roleId in Enemies.order do
		local modelId = modelIds[roleId] or roleId
		local config = EnemyMeshes.models[modelId]
		if config and not loading[modelId] then
			loading[modelId] = true
			task.spawn(function()
				local ok, result = pcall(buildTemplate, modelId, config)
				if ok then
					result.Parent = folder
				else
					warn(`[EnemyModels] could not load the model {modelId}, using the placeholder: {result}`)
				end
			end)
		end
	end
end

-- Builds the body for a role. Returns the model and the pivot's offset from the feet (bottom
-- centre), so the caller can place it with model:PivotTo(feetCFrame * offset).
function EnemyModels.build(roleId: string): (Model, CFrame)
	local config = Enemies.roles[roleId]
	assert(config, `Unknown enemy role "{roleId}": add it to Config/Enemies.luau`)

	local folder = ServerStorage:FindFirstChild(MODELS_FOLDER)
	local template = folder and folder:FindFirstChild(modelIds[roleId] or roleId)
	local model: Model
	if template and template:IsA("Model") then
		model = template:Clone()
	else
		local bossId = ReplicatedStorage:GetAttribute(GameState.Attributes.BossId)
		model = EnemyShapes.build(roleId, if typeof(bossId) == "string" then bossId else nil)
		applySkin(model, roleId)
		local root = makePart(model, "HumanoidRootPart", Vector3.new(config.size.X * 0.5, config.size.Y * 0.5, config.size.Z), Vector3.new(0, config.size.Y / 2, 0), config.color)
		root.Transparency = 1
		model.PrimaryPart = root
	end
	model.Name = roleId
	prepare(model)

	local root = model:FindFirstChild("HumanoidRootPart")
	assert(root and root:IsA("BasePart"), `Enemy model "{roleId}" needs a HumanoidRootPart`)
	model.PrimaryPart = root

	local rootHeight = model:GetAttribute(ROOT_HEIGHT_ATTRIBUTE)
	if typeof(rootHeight) == "number" then
		return model, CFrame.new(0, rootHeight, 0)
	end
	local boxCFrame, boxSize = model:GetBoundingBox()
	local feet = CFrame.new(boxCFrame.Position - Vector3.new(0, boxSize.Y / 2, 0))
	return model, feet:ToObjectSpace(model:GetPivot())
end

return EnemyModels
