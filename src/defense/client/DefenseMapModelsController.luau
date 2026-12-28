--!strict
-- Lays the voxel models of Config/DefenseMapModels over the blocks of the Defense map (this client
-- only). A block turns invisible once its model has loaded; it stays for collisions, the Climber and
-- the light beam. Models that are not imported yet leave the blocks as they are.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local DefenseMapModels = require(ReplicatedStorage.Shared.Config.DefenseMapModels)
local DefenseMeshParts = require(ReplicatedStorage.Shared.Config.DefenseMeshParts)
local MapModelBuilder = require(ReplicatedStorage.Shared.MapModelBuilder)

local LighthouseDoor = require(script.Parent.LighthouseDoor)
local MoatRing = require(script.Parent.MoatRing)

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

-- Places `modelId` at `origin` in `parent`; hides `blocks` when it has loaded, then calls `loaded`.
local function dress(modelId: string?, origin: CFrame, texture: string, parent: Instance, blocks: { Instance }, loaded: ((Model) -> ())?)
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
		if loaded then
			loaded(result)
		end
	end)
end

-- The bell meshes (Bell, BellGlow) follow the Bell block, which the server swings when it is hit.
local function followBell(model: Model, bellBlock: BasePart)
	local followers: { { part: BasePart, offset: CFrame } } = {}
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and string.sub(part.Name, 1, 4) == "Bell" then
			table.insert(followers, { part = part, offset = bellBlock.CFrame:ToObjectSpace(part.CFrame) })
		end
	end
	local connection
	connection = RunService.RenderStepped:Connect(function()
		if not model.Parent then
			connection:Disconnect()
			return
		end
		for _, follower in followers do
			follower.part.CFrame = bellBlock.CFrame * follower.offset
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
		dress(config.lighthouse, CFrame.new(feet) * CFrame.Angles(0, math.rad(DefenseMapModels.lighthouseTurn), 0), config.texture, folder, blocks, function()
			local door = DefenseMapModels.doors[mapId :: string]
			if door then
				LighthouseDoor.build(feet, door, folder)
			end
		end)
	end

	local waveBell = map:FindFirstChild("WaveBell")
	local post = waveBell and waveBell:FindFirstChild("Post")
	local bellBlock = waveBell and waveBell:FindFirstChild("Bell")
	if waveBell and post and post:IsA("BasePart") and bellBlock and bellBlock:IsA("BasePart") then
		local blocks = {}
		for _, name in DefenseMapModels.bellHide do
			local block = waveBell:FindFirstChild(name)
			if block then
				table.insert(blocks, block)
			end
		end
		local feet = CFrame.new(post.Position - Vector3.new(0, post.Size.Y / 2, 0))
		dress(config.bell, feet, config.texture, folder, blocks, function(model)
			followBell(model, bellBlock)
			local lamp = bellBlock:FindFirstChildWhichIsA("PointLight")
			if lamp and config.bellLight then
				lamp.Brightness = config.bellLight
			end
		end)
	end

	-- Lanterns and the post of the light keeper: only the post is hidden, the glowing cube stays.
	local function dressPost(post: Instance?, modelId: string?)
		if post and post:IsA("BasePart") and DefenseMapModels.TEXTURE_N ~= "" then
			dress(modelId, post.CFrame * CFrame.new(0, -post.Size.Y / 2, 0) * CFrame.Angles(0, math.pi, 0), DefenseMapModels.TEXTURE_N, folder, { post })
		end
	end
	dressPost(lighthouse and lighthouse:FindFirstChild("LightPost"), DefenseMapModels.lightConsole)
	local lanterns = map:FindFirstChild("Lanterns")
	for _, lantern in (if lanterns then lanterns:GetChildren() else {}) :: { Instance } do
		dressPost(lantern:FindFirstChild("Post"), DefenseMapModels.lanterns[mapId :: string])
		local light = lantern:FindFirstChildWhichIsA("Light", true)
		if light then
			light.Brightness *= DefenseMapModels.lanternLight[mapId :: string] or 1
		end
	end

	MoatRing.build(map, mapId :: string, folder)

	local moat = map:FindFirstChild("Moat")
	local bridges = moat and moat:FindFirstChild("Bridges")
	-- With streaming, far bridges and markers arrive later: dress each one when it comes in.
	local function each(container: Instance?, fn: (BasePart) -> ())
		if not container then
			return
		end
		local done: { [Instance]: boolean } = {}
		local function visit(child: Instance)
			if child:IsA("BasePart") and not done[child] then
				done[child] = true
				fn(child)
			end
		end
		for _, child in container:GetChildren() do
			visit(child)
		end
		container.ChildAdded:Connect(visit)
	end
	-- A crossing may name its own model (StringValue Model: a gate, a rope bridge); an opening
	-- without a model (Gap) stays as it is.
	each(bridges, function(bridge)
		local own = bridge:FindFirstChild("Model")
		local modelId = if own and own:IsA("StringValue") then own.Value elseif bridge.Name:match("^Bridge") then config.bridge else nil
		if modelId then
			local top = bridge.CFrame * CFrame.new(0, bridge.Size.Y / 2 - DefenseMapModels.bridgeDepth, 0)
			dress(modelId, top, DefenseMapModels.textureOf(config, modelId), folder, { bridge })
		end
	end)
	each(map:FindFirstChild("Props"), function(marker)
		dress(marker.Name, marker.CFrame, DefenseMapModels.textureOf(config, marker.Name), folder, { marker })
	end)
	each(map:FindFirstChild("Scenery"), function(marker)
		dress(marker.Name, marker.CFrame, DefenseMapModels.TEXTURE_N, folder, { marker }, function(model)
			local scale = marker:FindFirstChild("Scale")
			if scale and scale:IsA("NumberValue") then
				model:ScaleTo(scale.Value)
			end
			for _, part in model:GetChildren() do
				if part:IsA("BasePart") then
					part.CastShadow = false
				end
			end
		end)
	end)
end

function DefenseMapModelsController:Start()
	task.spawn(function()
		onMap(workspace:WaitForChild("Map"))
	end)
end

return DefenseMapModelsController
