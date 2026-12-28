--!strict
-- Builds voxel models from a table of mesh parts (Config/DefenseMeshParts and the like): loaded once
-- per model, then copied. The parts do not collide; the blocks they stand on stay for that.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MeshLoader = require(ReplicatedStorage.Shared.MeshLoader)

export type MeshPart = {
	mesh: string,
	size: Vector3,
	center: Vector3,
	joint: Vector3,
	glow: Color3?,
}
export type Library = { [string]: { [string]: MeshPart } }

local MapModelBuilder = {}

type Template = { model: Model?, failure: string?, waiting: { thread } }
local templates: { [string]: Template } = {}

local function build(library: Library, modelId: string, texture: string): Model
	local config = library[modelId]
	assert(config, `No model "{modelId}"`)
	local meshes: { [string]: string } = {}
	for name, part in config do
		meshes[name] = part.mesh
	end
	local parts = MeshLoader.load(meshes, function()
		return Enum.CollisionFidelity.Box
	end)
	local model = Instance.new("Model")
	model.Name = modelId
	for name, part in parts do
		local partConfig = config[name]
		part.Name = name
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Size = partConfig.size
		part.CFrame = CFrame.new(partConfig.center)
		if partConfig.glow then
			part.Material = Enum.Material.Neon
			part.Color = partConfig.glow
			part.CastShadow = false
		else
			part.Material = Enum.Material.SmoothPlastic
			part.TextureID = texture
		end
		part.Parent = model
	end
	return model
end

-- True when the library has this model (its meshes were imported).
function MapModelBuilder.has(library: Library, modelId: string): boolean
	return library[modelId] ~= nil
end

-- True when place() gives this model at once.
function MapModelBuilder.ready(modelId: string): boolean
	local template = templates[modelId]
	return template ~= nil and template.model ~= nil
end

-- A copy of the model with its feet at `origin`. Yields the first time; errors when a mesh cannot load.
function MapModelBuilder.place(library: Library, modelId: string, origin: CFrame, texture: string): Model
	local template = templates[modelId]
	if not template then
		local new: Template = { waiting = {} }
		templates[modelId] = new
		template = new
		local ok, result = pcall(build, library, modelId, texture)
		if ok then
			new.model = result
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
	for _, part in copy:GetChildren() do
		if part:IsA("BasePart") then
			part.CFrame = origin * part.CFrame
		end
	end
	copy.WorldPivot = origin
	return copy
end

return MapModelBuilder
