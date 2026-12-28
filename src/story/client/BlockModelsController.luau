--!strict
-- Puts the small block models of Config/BlockModels round the parts of the map that ask for one with a
-- StringValue "Blocks", on this client. The blocks follow the part (also in someone's arms, on a lift or
-- on a hinge) and fade with it; the part itself is not drawn, unless the model says `keep`.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BlockModels = require(ReplicatedStorage.Shared.Config.BlockModels)

local BlockModelsController = {}

type Dressed = {
	part: BasePart,
	model: Model,
	blocks: { { part: Part, offset: CFrame } },
	at: CFrame?,
	transparency: number,
}

local dressed: { Dressed } = {}
local seen: { [BasePart]: boolean } = {}

local function dress(part: BasePart, look: BlockModels.BlockModel)
	seen[part] = true
	if not look.keep then
		part.LocalTransparencyModifier = 1
	end
	local model = Instance.new("Model")
	model.Name = "BlockModel"
	local scale = if look.relative then part.Size else Vector3.one
	local blocks = {}
	for _, info in look.blocks do
		local shade = info.shade or 1
		local color = info.color or Color3.new(math.min(part.Color.R * shade, 1), math.min(part.Color.G * shade, 1), math.min(part.Color.B * shade, 1))
		local block = Instance.new("Part")
		block.Anchored = true
		block.CanCollide = false
		block.CanQuery = false
		block.CanTouch = false
		block.CastShadow = not info.glow
		block.Material = if info.glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
		block.Color = color
		block.Size = info.size * scale
		block.Transparency = part.Transparency
		block.Parent = model
		table.insert(blocks, { part = block, offset = CFrame.new(info.at * scale) })
	end
	model.Parent = workspace
	table.insert(dressed, { part = part, model = model, blocks = blocks, at = nil, transparency = part.Transparency })
end

local function update()
	for n = #dressed, 1, -1 do
		local entry = dressed[n]
		local part = entry.part
		if not part:IsDescendantOf(workspace) then
			entry.model:Destroy()
			seen[part] = nil
			table.remove(dressed, n)
			continue
		end
		if part.CFrame ~= entry.at then
			entry.at = part.CFrame
			for _, block in entry.blocks do
				block.part.CFrame = part.CFrame * block.offset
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
