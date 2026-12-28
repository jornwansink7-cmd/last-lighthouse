--!strict
-- The crystals that protect a boss (match/server/BossTricks, trick Guard), drawn by this client: a big
-- crystal of blocks that floats and turns on its base, small ones round its foot, cubes that circle
-- round it, rise from the ground and travel to the boss. It flashes and dims with every hit and breaks
-- into pieces. The voxel model of the map (Config/BossFx.crystal.models) takes the place of the blocks once
-- it has loaded. The server only has the base and an invisible block "SourceCore" that takes the shots.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BossFx = require(ReplicatedStorage.Shared.Config.BossFx)
local DefenseMapModels = require(ReplicatedStorage.Shared.Config.DefenseMapModels)
local DefenseMeshParts = require(ReplicatedStorage.Shared.Config.DefenseMeshParts)
local MapModelBuilder = require(ReplicatedStorage.Shared.MapModelBuilder)

local config = BossFx.crystal
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new()
local UP = Vector3.yAxis
local SMALL = { { 0, 2.4, 3, 18 }, { 75, 2.5, 2, 25 }, { 140, 2.3, 3.6, 14 }, { 215, 2.6, 2.4, 22 }, { 290, 2.4, 3.2, 17 } } -- angle, distance, height, tilt

local BossSourceController = {}

local function cube(parent: Instance, name: string, size: Vector3, color: Color3, glowing: boolean): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = if glowing then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.Color = color
	part.Size = size
	part.Parent = parent
	return part
end

local function noise(n: number): number
	return (math.sin(n * 127.1) * 43758.5453) % 1
end

local function burst(position: Vector3, color: Color3)
	local model = Instance.new("Model")
	model.Name = "CrystalBurst"
	local pieces = {}
	for n = 1, config.burst do
		local around = noise(n) * math.pi * 2
		local out = Vector3.new(math.cos(around), 0.3 + noise(n + 9), math.sin(around)) * config.burstSpeed * (0.4 + 0.6 * noise(n + 4))
		local part = cube(model, "Piece", Vector3.one * (0.5 + noise(n + 2)), if n % 3 == 0 then color:Lerp(WHITE, 0.6) else color, true)
		table.insert(pieces, { part = part, out = out, from = position + UP * (noise(n + 6) - 0.5) * 6, size = part.Size })
	end
	model.Parent = workspace
	local started = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - started
		if t >= config.burstTime then
			connection:Disconnect()
			model:Destroy()
			return
		end
		for n, piece in pieces do
			piece.part.Size = piece.size * (1 - t / config.burstTime * 0.9)
			piece.part.CFrame = CFrame.new(piece.from + piece.out * t - UP * 25 * t * t) * CFrame.Angles(t * 8 + n, n, t * 6)
		end
	end)
end

type MeshPiece = { part: MeshPart, offset: CFrame, glow: boolean, color: Color3 }

-- The voxel model of this map's crystal; nil when it is not imported or cannot load. Yields.
local function loadCrystal(): Model?
	local map = workspace:FindFirstChild("Map")
	local modelId = config.models[tostring(map and map:GetAttribute("MapId"))]
	if not modelId or DefenseMapModels.TEXTURE_K == "" or not MapModelBuilder.has(DefenseMeshParts, modelId) then
		return nil
	end
	local ok, result = pcall(MapModelBuilder.place, DefenseMeshParts, modelId, CFrame.identity, DefenseMapModels.TEXTURE_K)
	if not ok then
		warn(`[BossSource] {modelId}: {result}`)
		return nil
	end
	return result
end

local function grow(source: Instance)
	local core = source:WaitForChild("SourceCore", 5)
	if not core or not core:IsA("BasePart") then
		return
	end
	local color = (core:GetAttribute("CrystalColor") or WHITE) :: Color3
	local hits = (core:GetAttribute("Hits") or 1) :: number
	local light, dark = color:Lerp(WHITE, 0.15), color:Lerp(BLACK, 0.62)
	color = color:Lerp(BLACK, 0.4)
	local foot = core.Position - UP * core.Size.Y / 2
	local model = Instance.new("Model")
	model.Name = "Crystal"

	-- Every layer is two crossed blocks, which gives the big crystal eight sides.
	local layers: { { part: Part, offset: CFrame, color: Color3 } } = {}
	for n, wide in config.layers do
		for turn = 0, 1 do
			local shade = if (n + turn) % 3 == 0 then light elseif (n + turn) % 3 == 1 then color else dark
			local size = if turn == 0 then Vector3.new(wide, 1, wide * 0.6) else Vector3.new(wide * 0.6, 1, wide)
			local part = cube(model, "Layer", size, shade, shade ~= dark)
			table.insert(layers, { part = part, offset = CFrame.new(0, n - 0.5, 0), color = shade })
		end
	end
	for n, small in SMALL do
		local turn = CFrame.new(foot) * CFrame.Angles(0, math.rad(small[1]), 0) * CFrame.new(0, 0, -small[2]) * CFrame.Angles(-math.rad(small[4]), 0, 0)
		cube(model, "Small", Vector3.new(0.9, small[3], 0.9), if n % 2 == 0 then dark else color, n % 2 == 1).CFrame = turn * CFrame.new(0, small[3] / 2 - 0.3, 0)
		cube(model, "Small", Vector3.new(0.5, 0.6, 0.5), light, true).CFrame = turn * CFrame.new(0, small[3], 0)
	end
	local function loose(name: string, count: number): { Part }
		local list = {}
		for n = 1, count do
			table.insert(list, cube(model, name, Vector3.one * 0.5, if n % 2 == 0 then light else color, true))
		end
		return list
	end
	local shards = loose("Shard", config.shards)
	local rising = loose("Rising", config.rising)
	local feeds = loose("Feed", config.feeds)
	model.Parent = workspace

	local ground = foot
	local base = source:FindFirstChild("Base")
	if base and base:IsA("BasePart") then
		ground = base.Position - UP * base.Size.Y / 2
	end
	local meshes: { MeshPiece } = {}
	task.spawn(function()
		local crystal = loadCrystal()
		if not crystal then
			return
		elseif not model.Parent then
			crystal:Destroy()
			return
		end
		for _, part in crystal:GetChildren() do
			if not part:IsA("MeshPart") then
				continue
			elseif string.sub(part.Name, 1, 4) == "Base" then
				part.CFrame += ground
			else
				table.insert(meshes, { part = part, offset = part.CFrame, glow = part.Material == Enum.Material.Neon, color = part.Color })
			end
		end
		crystal.Parent = model
		table.clear(layers)
		for _, part in model:GetChildren() do
			if part.Name == "Layer" or part.Name == "Small" then
				part:Destroy()
			end
		end
		if base and base:IsA("BasePart") then
			base.LocalTransparencyModifier = 1
		end
	end)

	local bossValue = source:FindFirstChild("Boss") :: ObjectValue?
	local flashUntil = 0
	local left = hits
	core:GetAttributeChangedSignal("HitsLeft"):Connect(function()
		left = (core:GetAttribute("HitsLeft") or 0) :: number
		flashUntil = os.clock() + config.flash
	end)

	local started = os.clock()
	local angle = 0
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function(dt: number)
		if not source:IsDescendantOf(workspace) then
			connection:Disconnect()
			model:Destroy()
			if left <= 2 then -- the last hits often do not arrive before it is gone
				burst(foot + UP * (config.float + #config.layers / 2), color)
			end
			return
		end
		local now = os.clock()
		local t = now - started
		local broken = 1 - left / hits
		local flash = now < flashUntil
		angle += dt * (1 + 2 * broken)
		local shake = if flash then Vector3.new(noise(t) - 0.5, 0, noise(t + 3) - 0.5) * 0.5 else Vector3.zero
		local bottom = CFrame.new(foot + UP * (config.float + math.sin(t * 2) * config.bob) + shake) * CFrame.Angles(0, math.rad(config.spin) * t, 0)
		for _, layer in layers do
			layer.part.CFrame = bottom * layer.offset
			layer.part.Color = if flash then WHITE else layer.color:Lerp(BLACK, broken * 0.45)
		end
		local turning = bottom - bottom.Position + ground + UP * math.sin(t * 2) * config.bob + shake
		for _, piece in meshes do
			piece.part.CFrame = turning * piece.offset
			if piece.glow then
				piece.part.Color = if flash then WHITE else piece.color:Lerp(BLACK, broken * 0.6)
			end
		end
		for n, part in shards do
			local around = math.rad(config.shardSpeed) * angle * (if n % 2 == 0 then 1 else -0.7) + n * 2.1
			local radius = config.shardRadius * (0.8 + 0.4 * noise(n))
			local height = config.float + 1 + noise(n + 8) * (#config.layers - 2) + math.sin(t * 1.7 + n) * 0.6
			part.Size = Vector3.one * (0.4 + 0.5 * noise(n + 3))
			part.CFrame = CFrame.new(foot + Vector3.new(math.cos(around) * radius, height, math.sin(around) * radius)) * CFrame.Angles(t * 2 + n, t * 3, n)
		end
		for n, part in rising do
			local age = (t * (0.35 + 0.3 * noise(n)) + noise(n + 11)) % 1
			local around = noise(n + 17) * math.pi * 2 + age * 2
			local radius = 1.2 + 2 * noise(n + 23)
			part.Size = Vector3.one * 0.45 * (1 - age)
			part.CFrame = CFrame.new(foot + Vector3.new(math.cos(around) * radius, age * 11, math.sin(around) * radius)) * CFrame.Angles(t * 3, n, 0)
		end
		local boss = bossValue and bossValue.Value
		local root = if boss and boss:IsA("Model") then boss.PrimaryPart else nil
		local top = bottom.Position + UP * #config.layers
		for n, part in feeds do
			if root then
				local age = (t * config.feedSpeed + n / config.feeds) % 1
				part.Size = Vector3.one * (0.5 + 0.4 * math.sin(age * math.pi))
				part.CFrame = CFrame.new(top:Lerp(root.Position, age) + UP * math.sin(age * math.pi) * 5) * CFrame.Angles(t * 4 + n, t * 3, 0)
			else
				part.Size = Vector3.one * 0.05
				part.CFrame = bottom
			end
		end
	end)
end

function BossSourceController:Start()
	local function onChild(child: Instance)
		if child.Name ~= "BossSources" then
			return
		end
		for _, source in child:GetChildren() do
			task.spawn(grow, source)
		end
		child.ChildAdded:Connect(grow)
	end
	workspace.ChildAdded:Connect(onChild)
	for _, child in workspace:GetChildren() do
		onChild(child)
	end
end

return BossSourceController
