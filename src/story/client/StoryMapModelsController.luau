--!strict
-- Lays the voxel models of Config/StoryMapModels over the markers in Map.Props of a Story map (this
-- client only). A marker's blocks turn invisible once its model has loaded; they stay for collisions.
-- Models that are not imported yet leave the blocks as they are.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapModelBuilder = require(ReplicatedStorage.Shared.MapModelBuilder)
local StoryMapModels = require(ReplicatedStorage.Shared.Config.StoryMapModels)
local StoryMeshParts = require(ReplicatedStorage.Shared.Config.StoryMeshParts)

local StoryMapModelsController = {}

local function hide(marker: BasePart)
	marker.Transparency = 1
	for _, part in marker:GetDescendants() do
		if part:IsA("BasePart") then
			part.Transparency = 1
		elseif part:IsA("Decal") then
			part.Transparency = 1
		end
	end
end

local function dress(marker: BasePart, parent: Instance)
	local modelId = marker.Name
	local texture = StoryMapModels.textureOf(modelId)
	if texture == "" or not MapModelBuilder.has(StoryMeshParts, modelId) then
		return
	end
	task.spawn(function()
		local ok, result = pcall(MapModelBuilder.place, StoryMeshParts, modelId, marker.CFrame, texture)
		if not ok then
			warn(`[StoryMapModels] {modelId}: {result}`)
			return
		end
		result.Parent = parent
		hide(marker)
	end)
end

local function onMap(map: Instance)
	local props = map:WaitForChild("Props", 10)
	if not props then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "VoxelModels"
	folder.Parent = map
	local done: { [Instance]: boolean } = {}
	local function visit(child: Instance)
		if child:IsA("BasePart") and not done[child] then
			done[child] = true
			dress(child, folder)
		end
	end
	for _, child in props:GetChildren() do
		visit(child)
	end
	props.ChildAdded:Connect(visit)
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
