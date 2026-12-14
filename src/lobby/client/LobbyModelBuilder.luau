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
		end
	end
	return parts
end

local function dressModel(model: Model, position: Vector3, placements: { LobbyModels.Placement })
	local blocks: { BasePart } = {}
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			table.insert(blocks, descendant)
		end
	end
	local built: { Model } = {}
	for _, placement in placements do
		local origin = CFrame.new(position + (placement.offset or Vector3.zero))
		local holder = Instance.new("Model")
		holder.Name = placement.model
		for _, part in LobbyModelBuilder.build(placement.model, origin) do
			part.Parent = holder
		end
		table.insert(built, holder)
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
			local ok, err = (pcall :: any)(dressModel, model, spot.position, placements)
			if not ok then
				warn(`[LobbyModelBuilder] {upgradeId}.{model.Name} keeps its blocks: {err}`)
			end
		end)
	end
end

return LobbyModelBuilder
