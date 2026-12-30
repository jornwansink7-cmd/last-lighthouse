--!strict
-- Puts the small block models of Config/BlockModels round the parts of the map that ask for one with a
-- StringValue "Blocks", on this client. The blocks follow the part (also in someone's arms, on a lift or
-- on a hinge) and fade with it; the part itself is not drawn, unless the model says `keep`.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BlockModels = require(ReplicatedStorage.Shared.Config.BlockModels)
local MapModelBuilder = require(ReplicatedStorage.Shared.MapModelBuilder)
local StoryMapModels = require(ReplicatedStorage.Shared.Config.StoryMapModels)
local StoryMeshParts = require(ReplicatedStorage.Shared.Config.StoryMeshParts)

local BlockModelsController = {}

type Block = { part: BasePart, offset: CFrame, shade: number? }
type Dressed = {
	part: BasePart,
	model: Model,
	blocks: { Block },
	drift: number,
	whole: boolean,
	at: CFrame?,
	color: Color3,
	material: Enum.Material,
	transparency: number,
}

local dressed: { Dressed } = {}
-- Clouds further away than this stand still.
local DRIFT_RANGE = 130
local DRIFT_TIME = 5 -- seconds up and down

-- How light the Tint parts of a voxel model are against the colour of the part.
local TINTS = { { name = "TintLight", shade = 1.2 }, { name = "TintDark", shade = 0.76 }, { name = "Tint", shade = 1 } }

local seen: { [BasePart]: boolean } = {}

local function tinted(color: Color3, shade: number): Color3
	return Color3.new(math.min(color.R * shade, 1), math.min(color.G * shade, 1), math.min(color.B * shade, 1))
end

local function tintOf(name: string): number?
	for _, tint in TINTS do
		if string.sub(name, 1, #tint.name) == tint.name then
			return tint.shade
		end
	end
	return nil
end

-- Puts the voxel model in the place of the blocks. Yields.
local function useMesh(entry: Dressed, mesh: BlockModels.Mesh, keep: boolean)
	local texture = StoryMapModels.textureOf(mesh.id)
	if texture == "" or not MapModelBuilder.has(StoryMeshParts, mesh.id) then
		return
	end
	local ok, result = pcall(MapModelBuilder.place, StoryMeshParts, mesh.id, CFrame.identity, texture)
	if not ok then
		warn(`[BlockModels] {mesh.id}: {result}`)
		return
	elseif not entry.model.Parent then
		result:Destroy()
		return
	end
	local scale = if mesh.fit then entry.part.Size / mesh.fit else Vector3.one
	local blocks: { Block } = {}
	for _, piece in result:GetChildren() do
		if not piece:IsA("MeshPart") then
			continue
		end
		local tint = tintOf(piece.Name)
		local shade = if tint then tint * (mesh.shade or 1) else nil
		if shade then
			piece.TextureID = ""
			piece.Color = tinted(entry.color, shade)
			piece.Material = if entry.material == Enum.Material.Neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
		piece.Transparency = entry.transparency
		piece.Size *= scale
		table.insert(blocks, { part = piece :: BasePart, offset = CFrame.new((piece.Position - Vector3.new(0, mesh.bottom, 0)) * scale), shade = shade })
	end
	entry.model:ClearAllChildren()
	for _, block in blocks do
		block.part.Parent = entry.model
	end
	result:Destroy()
	entry.blocks = blocks
	entry.at = nil
	if not keep then
		entry.part.LocalTransparencyModifier = 1
	end
end

local function dress(part: BasePart, look: BlockModels.BlockModel)
	seen[part] = true
	if not look.keep and #look.blocks > 0 then
		part.LocalTransparencyModifier = 1
	end
	local model = Instance.new("Model")
	model.Name = "BlockModel"
	local scale = if look.relative then part.Size else Vector3.one
	local blocks: { Block } = {}
	for _, info in look.blocks do
		local shade = if info.color then nil else info.shade or 1
		local glow = info.glow or (shade ~= nil and part.Material == Enum.Material.Neon)
		local block = Instance.new("Part")
		block.Anchored = true
		block.CanCollide = false
		block.CanQuery = false
		block.CanTouch = false
		block.CastShadow = not glow and part.CastShadow
		block.Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
		block.Color = info.color or tinted(part.Color, shade or 1)
		block.Size = info.size * scale
		block.Transparency = part.Transparency
		block.Parent = model
		table.insert(blocks, { part = block :: BasePart, offset = CFrame.new(info.at * scale), shade = shade })
	end
	model.Parent = workspace
	local entry: Dressed = { part = part, model = model, blocks = blocks, drift = look.drift or 0, whole = look.whole == true, at = nil, color = part.Color, material = part.Material, transparency = part.Transparency }
	table.insert(dressed, entry)
	if look.mesh then
		task.spawn(useMesh, entry, look.mesh, look.keep == true)
	end
end

local function update()
	local now, eye = os.clock(), workspace.CurrentCamera.CFrame.Position
	for n = #dressed, 1, -1 do
		local entry = dressed[n]
		local part = entry.part
		if not part:IsDescendantOf(workspace) then
			entry.model:Destroy()
			seen[part] = nil
			table.remove(dressed, n)
			continue
		end
		if entry.drift > 0 and entry.at and (part.Position - eye).Magnitude < DRIFT_RANGE then
			for i, block in entry.blocks do
				local wave = math.sin((now / DRIFT_TIME + (if entry.whole then 0 else i * 0.23) + part.Position.X * 0.05) * math.pi * 2)
				block.part.CFrame = part.CFrame * block.offset + Vector3.new(0, wave * entry.drift, 0)
			end
		elseif part.CFrame ~= entry.at then
			entry.at = part.CFrame
			for _, block in entry.blocks do
				block.part.CFrame = part.CFrame * block.offset
			end
		end
		if part.Color ~= entry.color or part.Material ~= entry.material then
			entry.color, entry.material = part.Color, part.Material
			for _, block in entry.blocks do
				if block.shade then
					block.part.Color = tinted(part.Color, block.shade)
					block.part.Material = if part.Material == Enum.Material.Neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
				end
			end
		end
		if part.Transparency ~= entry.transparency then
			entry.transparency = part.Transparency
			for _, block in entry.blocks do
				block.part.Transparency = part.Transparency
			end
		end
	end
end

function BlockModelsController:Start()
	local function onInstance(instance: Instance)
		if instance.Name ~= "Blocks" or not instance:IsA("StringValue") then
			return
		end
		local part = instance.Parent
		local look = BlockModels[instance.Value]
		if look and part and part:IsA("BasePart") and not seen[part] then
			dress(part, look)
		end
	end
	workspace.DescendantAdded:Connect(onInstance)
	for _, instance in workspace:GetDescendants() do
		onInstance(instance)
	end
	RunService.RenderStepped:Connect(update)
end

return BlockModelsController
