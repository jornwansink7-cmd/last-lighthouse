--!strict
-- Puts the voxel models of Config/LobbyModels on the spots of the upgrades (this client only). The
-- blocks they replace become invisible, but stay: for collisions, lights and prompts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LobbyMeshParts = require(ReplicatedStorage.Shared.Config.LobbyMeshParts)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local MeshLoader = require(ReplicatedStorage.Shared.MeshLoader)

local LobbyModelBuilder = {}

-- The parts of one model, not parented yet. Yields; errors when a mesh cannot load.
function LobbyModelBuilder.build(modelId: string, origin: CFrame, texture: string?): { [string]: MeshPart }
	local config = LobbyMeshParts[modelId]
	assert(config, `No model "{modelId}" in Config/LobbyMeshParts`)
	local meshes: { [string]: string } = {}
	for name, part in config do
		meshes[name] = part.mesh
	end
	local parts = MeshLoader.load(meshes, function()
		return Enum.CollisionFidelity.Box
	end)
	for name, part in parts do
		local partConfig = config[name]
		part.Name = name
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Size = partConfig.size
		part.CFrame = origin * CFrame.new(partConfig.center)
		if partConfig.glow then
			part.Material = Enum.Material.Neon
			part.Color = partConfig.glow
			part.CastShadow = false
		else
			part.Material = Enum.Material.SmoothPlastic
			part.TextureID = texture or LobbyModels.texture
			part.Transparency = LobbyModels.transparency[name] or 0
		end
	end
	return parts
end

type Template = { model: Model?, failure: string?, waiting: { thread } }
local templates: { [string]: Template } = {}

-- A model that can stand in many places: loaded once, then copied. `origin` is where its feet are.
-- Yields the first time; errors when a mesh cannot load.
function LobbyModelBuilder.place(modelId: string, origin: CFrame, texture: string?, scale: number?): Model
	local template = templates[modelId]
	if not template then
		local new: Template = { waiting = {} }
		templates[modelId] = new
		template = new
		local ok, result = (pcall :: any)(LobbyModelBuilder.build, modelId, CFrame.identity, texture)
		if ok then
			local model = Instance.new("Model")
			model.Name = modelId
			for _, part in result do
				part.Parent = model
			end
			new.model = model
		else
			new.failure = tostring(result)
		end
		for _, thread in new.waiting do
			task.spawn(thread)
		end
	elseif not template.model and not template.failure then
		table.insert(template.waiting, coroutine.running())
		coroutine.yield()
	end
	local source = template.model
	assert(source, template.failure)
	local copy = source:Clone()
	local factor = scale or 1
	for _, part in copy:GetChildren() do
		if part:IsA("BasePart") then
			part.Size *= factor
			part.CFrame = origin * CFrame.new(part.Position * factor)
		end
	end
	copy.WorldPivot = origin
	return copy
end

local function dressModel(model: Model, spot: LobbyModels.Spot, placements: { LobbyModels.Placement })
	local blocks: { BasePart } = {}
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			table.insert(blocks, descendant)
		end
	end
	local built: { Model } = {}
	for _, placement in placements do
		local origin = CFrame.new(spot.position + (placement.offset or Vector3.zero)) * CFrame.Angles(0, math.rad(placement.turn or 0), 0)
		table.insert(built, LobbyModelBuilder.place(placement.model, origin, spot.texture))
	end
	for _, holder in built do
		holder.Parent = model
	end
	for _, block in blocks do
		block.LocalTransparencyModifier = 1
		block.CastShadow = false
	end
end

-- Replaces the blocks of a spot, when it has models. Returns at once; they appear when they have loaded.
function LobbyModelBuilder.dress(upgradeId: string, broken: Model, restored: Model)
	local spot = LobbyModels.spots[upgradeId]
	if not spot then
		return
	end
	for model, placements in { [broken] = spot.broken, [restored] = spot.restored } do
		task.spawn(function()
			local ok, err = (pcall :: any)(dressModel, model, spot, placements)
			if not ok then
				warn(`[LobbyModelBuilder] {upgradeId}.{model.Name} keeps its blocks: {err}`)
			end
		end)
	end
end

return LobbyModelBuilder
