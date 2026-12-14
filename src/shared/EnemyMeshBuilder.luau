--!strict
-- Builds the voxel model of an enemy from Config/EnemyMeshes. Used by the server (match/server/EnemyModels,
-- one template per model) and by the boat menus in the lobby (lobby/client/EnemyPreview).

local AssetService = game:GetService("AssetService")

local Bosses = require(script.Parent.Config.Bosses)
local EnemyMeshes = require(script.Parent.Config.EnemyMeshes)
local EnemyShapes = require(script.Parent.EnemyShapes)
local GameState = require(script.Parent.GameState)

local EnemyMeshBuilder = {}

local WEAK_POINTS = { Core = true, LeftVent = true, RightVent = true } -- glowing parts of a boss that take extra damage

EnemyMeshBuilder.ROOT_HEIGHT_ATTRIBUTE = "RootHeight" -- on a model: studs from the feet to the root's centre

-- One jointed model from Config/EnemyMeshes, standing at the origin. Yields while the
-- meshes load; errors when one cannot load.
function EnemyMeshBuilder.build(modelId: string): Model
	local config = EnemyMeshes.models[modelId]
	assert(config, `No model "{modelId}" in Config/EnemyMeshes`)
	local model = Instance.new("Model")
	model.Name = modelId
	model:SetAttribute(GameState.EnemyAttributes.ModelId, modelId)
	local root = EnemyShapes.makePart(model, "HumanoidRootPart", config.rootSize, Vector3.new(0, config.rootHeight, 0), Color3.new())
	root.Transparency = 1
	root.CastShadow = false
	root.CanQuery = not config.precise -- its box would cover weak points from the side
	model.PrimaryPart = root
	model:SetAttribute(EnemyMeshBuilder.ROOT_HEIGHT_ATTRIBUTE, config.rootHeight)

	-- All meshes at the same time: one by one would take many seconds.
	local loaded: { [string]: MeshPart } = {}
	local waiting, failure = 0, nil :: string?
	local thread = coroutine.running()
	for name, partConfig in config.parts do
		waiting += 1
		task.defer(function()
			local ok, result = pcall(function()
				return AssetService:CreateMeshPartAsync(Content.fromUri(partConfig.mesh), {
					CollisionFidelity = if config.precise and not partConfig.glow
						then Enum.CollisionFidelity.PreciseConvexDecomposition
						else Enum.CollisionFidelity.Box,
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
			part.CanQuery = WEAK_POINTS[name] == true
			if WEAK_POINTS[name] then
				part:SetAttribute(Bosses.WEAK_POINT_ATTRIBUTE, true)
			end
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

return EnemyMeshBuilder
