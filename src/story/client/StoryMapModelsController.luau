--!strict
-- Lays the voxel models of Config/StoryMapModels over the blocks of a Story map (this client only):
--   * a marker in Map.Props is named after its model, its blocks are inside it;
--   * a CFrameValue anywhere in the map is named after a model too: it dresses the blocks of the
--     instance it is in (chests, lanterns, the boat, the pier). Glowing cubes stay, the theme and the
--     storm light them; a model part named Lid or Door turns along with the block of that name.
-- Blocks turn invisible once their model has loaded; they stay for collisions. Models that are not
-- imported yet leave the blocks as they are.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapModelBuilder = require(ReplicatedStorage.Shared.MapModelBuilder)
local StoryMapModels = require(ReplicatedStorage.Shared.Config.StoryMapModels)
local StoryMeshParts = require(ReplicatedStorage.Shared.Config.StoryMeshParts)

local StoryMapModelsController = {}

local KEEP = { LanternGlow = true, Lantern = true } -- glowing cubes that stay visible
local MOVING = { "Lid", "Door" }

local function hide(root: Instance, keep: { [string]: boolean }?)
	local parts = root:GetDescendants()
	table.insert(parts, root)
	for _, part in parts do
		if (part:IsA("BasePart") or part:IsA("Decal")) and not (keep and keep[part.Name]) then
			(part :: BasePart).Transparency = 1
		end
	end
end

-- Yields the first time a model is needed. nil when it is not imported or cannot load.
local function place(modelId: string, origin: CFrame): Model?
	local texture = StoryMapModels.textureOf(modelId)
	if texture == "" or not MapModelBuilder.has(StoryMeshParts, modelId) then
		return nil
	end
	local ok, result = pcall(MapModelBuilder.place, StoryMeshParts, modelId, origin, texture)
	if not ok then
		warn(`[StoryMapModels] {modelId}: {result}`)
		return nil
	end
	return result
end

local function dressMarker(marker: BasePart, parent: Instance)
	local model = place(marker.Name, marker.CFrame)
	if model then
		model.Parent = parent
		hide(marker)
	end
end

local function follow(part: BasePart, block: BasePart, closed: CFrame)
	local offset = closed:ToObjectSpace(part.CFrame)
	local function update()
		part.CFrame = block.CFrame * offset
	end
	block:GetPropertyChangedSignal("CFrame"):Connect(update)
	update()
end

local function dressBlocks(value: CFrameValue, parent: Instance)
	local blocks = value.Parent
	if not blocks then
		return
	end
	-- How the moving blocks stand now, before someone opens them while the model loads.
	local closed: { [string]: CFrame } = {}
	for _, name in MOVING do
		local block = blocks:FindFirstChild(name)
		if block and block:IsA("BasePart") then
			closed[name] = block.CFrame
		end
	end
	local model = place(value.Name, value.Value)
	if not model then
		return
	end
	local scale = value:FindFirstChild("Scale")
	if scale and scale:IsA("Vector3Value") then
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") then
				local at = value.Value:ToObjectSpace(part.CFrame)
				part.CFrame = value.Value * CFrame.new(at.Position * scale.Value) * at.Rotation
				part.Size *= scale.Value
			end
		end
	end
	for name, frame in closed do
		local part, block = model:FindFirstChild(name), blocks:FindFirstChild(name)
		if part and part:IsA("BasePart") and block and block:IsA("BasePart") then
			follow(part, block, frame)
		end
	end
	model.Parent = parent
	hide(blocks, KEEP)
end

local function onMap(map: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "VoxelModels"
	folder.Parent = map
	local function visit(child: Instance)
		if child:IsA("CFrameValue") then
			-- one step later: the blocks beside it may still be arriving
			task.defer(dressBlocks, child, folder)
		elseif child:IsA("BasePart") and child.Parent and child.Parent.Name == "Props" and child.Parent.Parent == map then
			task.spawn(dressMarker, child, folder)
		end
	end
	for _, child in map:GetDescendants() do
		visit(child)
	end
	map.DescendantAdded:Connect(visit)
end

function StoryMapModelsController:Start()
	-- The map is replaced on every restart: dress each new one.
	workspace.ChildAdded:Connect(function(child)
		if child.Name == "Map" then
			task.spawn(onMap, child)
		end
	end)
	local current = workspace:FindFirstChild("Map")
	if current then
		task.spawn(onMap, current)
	end
end

return StoryMapModelsController
