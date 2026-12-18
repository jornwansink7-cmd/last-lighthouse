--!strict
-- Lays the voxel models of Config/DefenseMapModels over the blocks of the Defense map (this client
-- only). A block turns invisible once its model has loaded; it stays for collisions, the Climber and
-- the light beam. Models that are not imported yet leave the blocks as they are.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DefenseMapModels = require(ReplicatedStorage.Shared.Config.DefenseMapModels)
local DefenseMeshParts = require(ReplicatedStorage.Shared.Config.DefenseMeshParts)
local MapModelBuilder = require(ReplicatedStorage.Shared.MapModelBuilder)

local DefenseMapModelsController = {}

local function hide(instance: Instance)
	if instance:IsA("BasePart") then
		instance.Transparency = 1
	end
	for _, part in instance:GetDescendants() do
		if part:IsA("BasePart") then
			part.Transparency = 1
		end
		if part:IsA("Decal") then -- Texture is a Decal too
			part.Transparency = 1
		end
	end
end

-- Places `modelId` at `origin` in `parent`; hides `blocks` when it has loaded.
local function dress(modelId: string?, origin: CFrame, texture: string, parent: Instance, blocks: { Instance })
	if not modelId or not MapModelBuilder.has(DefenseMeshParts, modelId) then
		return
	end
	task.spawn(function()
		local ok, result = pcall(MapModelBuilder.place, DefenseMeshParts, modelId, origin, texture)
		if not ok then
			warn(`[DefenseMapModels] {modelId}: {result}`)
			return
		end
		result.Parent = parent
		for _, block in blocks do
			hide(block)
		end
	end)
end

local function onMap(map: Instance)
	local mapId = map:GetAttribute("MapId")
	local config = if type(mapId) == "string" then DefenseMapModels.maps[mapId] else nil
	if not config then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "VoxelModels"
	folder.Parent = map

	local lighthouse = map:FindFirstChild("Lighthouse")
	local tower = lighthouse and lighthouse:FindFirstChild("Tower")
	if lighthouse and tower and tower:IsA("BasePart") then
		local feet = Vector3.new(tower.Position.X, tower.Position.Y - tower.Size.X / 2, tower.Position.Z)
		local blocks = {}
		for _, name in DefenseMapModels.lighthouseHide do
			local block = lighthouse:FindFirstChild(name)
			if block then
				table.insert(blocks, block)
			end
		end
		dress(config.lighthouse, CFrame.new(feet) * CFrame.Angles(0, math.rad(DefenseMapModels.lighthouseTurn), 0), config.texture, folder, blocks)
	end

	local moat = map:FindFirstChild("Moat")
	local bridges = moat and moat:FindFirstChild("Bridges")
	if bridges then
		for _, bridge in bridges:GetChildren() do
			if bridge:IsA("BasePart") then
				local top = bridge.CFrame * CFrame.new(0, bridge.Size.Y / 2 - DefenseMapModels.bridgeDepth, 0)
				dress(config.bridge, top, config.texture, folder, { bridge })
			end
		end
	end

	local props = map:FindFirstChild("Props")
	if props then
		for _, marker in props:GetChildren() do
			if marker:IsA("BasePart") then
				dress(marker.Name, marker.CFrame, config.texture, folder, { marker })
			end
		end
	end
end

function DefenseMapModelsController:Start()
	task.spawn(function()
		onMap(workspace:WaitForChild("Map"))
	end)
end

return DefenseMapModelsController
