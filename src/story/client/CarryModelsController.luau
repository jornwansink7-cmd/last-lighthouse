--!strict
-- Puts a small voxel model (Config/CarryModels) round the things you carry in Story, on this client. The
-- blocks follow the part of the map, also in someone's arms; the part itself turns invisible.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CarryModels = require(ReplicatedStorage.Shared.Config.CarryModels)

local CarryModelsController = {}

local function dress(item: BasePart, blocks: { CarryModels.Block })
	item.Transparency = 1
	local model = Instance.new("Model")
	model.Name = "CarryModel"
	local parts: { { part: Part, offset: CFrame } } = {}
	for _, block in blocks do
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = not block.glow
		part.Material = if block.glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
		part.Color = block.color
		part.Size = block.size
		part.Parent = model
		table.insert(parts, { part = part, offset = CFrame.new(block.at) })
	end
	model.Parent = workspace
	local last: CFrame? = nil
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		if not item:IsDescendantOf(workspace) then
			connection:Disconnect()
			model:Destroy()
			return
		end
		local at = item.CFrame
		if at ~= last then
			last = at
			for _, entry in parts do
				entry.part.CFrame = at * entry.offset
			end
		end
	end)
end

function CarryModelsController:Start()
	local function onInstance(instance: Instance)
		local blocks = CarryModels[instance.Name]
		if blocks and instance:IsA("BasePart") and instance.Parent and instance.Parent.Name == "Items" then
			dress(instance, blocks)
		end
	end
	workspace.DescendantAdded:Connect(onInstance)
	for _, instance in workspace:GetDescendants() do
		onInstance(instance)
	end
end

return CarryModelsController
