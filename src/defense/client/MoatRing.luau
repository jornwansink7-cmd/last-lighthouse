--!strict
-- The ring round the Defense lighthouse in voxel models (Config/DefenseMapModels.rings, set DefenseL):
-- a moat whose surface slowly goes round, or a wall, trench or fence between the openings. Looks only
-- and on this client: the blocks of the map stay for collisions, slowing and damage. Without the
-- models the blocks stay visible.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local DefenseMapModels = require(ReplicatedStorage.Shared.Config.DefenseMapModels)
local DefenseMeshParts = require(ReplicatedStorage.Shared.Config.DefenseMeshParts)
local MapModelBuilder = require(ReplicatedStorage.Shared.MapModelBuilder)

local MoatRing = {}

type Opening = { angle: number, width: number } -- degrees

local moatConfig = DefenseMapModels.moat
local TAU = math.pi * 2

local function place(modelId: string, origin: CFrame, parent: Instance): Model?
	local ok, result = pcall(MapModelBuilder.place, DefenseMeshParts, modelId, origin, DefenseMapModels.TEXTURE_L)
	if not ok then
		warn(`[MoatRing] {modelId}: {result}`)
		return nil
	end
	result.Parent = parent
	return result
end

-- 0 = the front (+Z), like the generator.
local function around(center: Vector3, angle: number, radius: number, height: number): CFrame
	return CFrame.new(center) * CFrame.Angles(0, math.rad(angle), 0) * CFrame.new(0, height, radius)
end

local function difference(a: number, b: number): number
	return math.abs((a - b + 180) % 360 - 180)
end

local function openingsOf(moat: Instance, center: Vector3): { Opening }
	local openings: { Opening } = {}
	local bridges = moat:FindFirstChild("Bridges")
	for _, bridge in (if bridges then bridges:GetChildren() else {}) :: { Instance } do
		if bridge:IsA("BasePart") then
			local offset = bridge.Position - center
			local radius = Vector3.new(offset.X, 0, offset.Z).Magnitude
			table.insert(openings, {
				angle = math.deg(math.atan2(offset.X, offset.Z)) % 360,
				width = math.deg(2 * math.asin(bridge.Size.X / 2 / radius)),
			})
		end
	end
	table.sort(openings, function(a, b)
		return a.angle < b.angle
	end)
	return openings
end

-- Height of the liquid: the top of the highest part in the moat.
local function surfaceOf(map: Instance): number?
	local surface: number? = nil
	for _, names in { { "Water", "Water" }, { "Lava", "Lava" }, { "PoisonClouds", "Poison" } } do
		local folder = map:FindFirstChild(names[1])
		for _, part in (if folder then folder:GetChildren() else {}) :: { Instance } do
			if part:IsA("BasePart") and part.Name == names[2] then
				surface = math.max(surface or -math.huge, part.Position.Y + part.Size.Y / 2)
			end
		end
	end
	return surface
end

type Moving = { part: BasePart, offset: CFrame }
type Motion = { turn: number, sink: number, rise: number, time: number }

local function dim(model: Model?, glow: number?)
	for _, part in (if model and glow then model:GetChildren() else {}) :: { Instance } do
		if part:IsA("BasePart") and part.Material == Enum.Material.Neon then
			part.Color = Color3.new():Lerp(part.Color, glow :: number)
		end
	end
end

local function buildMoat(map: Instance, name: string, glow: number?, center: Vector3, openings: { Opening }, parent: Instance)
	local surface = surfaceOf(map)
	if not surface or not MapModelBuilder.has(DefenseMeshParts, name .. "Flow") then
		return
	end
	local step = 360 / moatConfig.pieces
	local layers: { { config: Motion, parts: { Moving } } } = {}
	for _, suffix in { "Flow", "Drift" } do
		local config: Motion = if suffix == "Flow" then moatConfig.flow else moatConfig.drift
		local parts: { Moving } = {}
		for n = 0, moatConfig.pieces - 1 do
			local origin = around(Vector3.zero, n * step, moatConfig.radius, 0)
			local model = place(name .. suffix, origin, parent)
			if not model then
				return
			end
			dim(model, glow)
			for _, part in model:GetChildren() do
				if part:IsA("BasePart") then
					table.insert(parts, { part = part, offset = part.CFrame })
				end
			end
		end
		table.insert(layers, { config = config, parts = parts })
	end
	for n = 0, moatConfig.pieces - 1 do
		local angle = (n + 0.5) * step
		local bank = false
		for _, opening in openings do
			bank = bank or difference(opening.angle, angle) < moatConfig.bridgeRoom
		end
		dim(place(name .. (if bank then "Bank" else "Shore"), around(center, angle, moatConfig.radius, moatConfig.bankFeet), parent), glow)
	end
	-- The plates, crusts and foam of blocks on top are no longer needed.
	for _, old in { "MoatTop", "Foam" } do
		local model = map:FindFirstChild(old)
		if model then
			model:Destroy()
		end
	end

	local parts: { BasePart } = {}
	for _, layer in layers do
		for _, moving in layer.parts do
			table.insert(parts, moving.part)
		end
	end
	local frames: { CFrame } = table.create(#parts, CFrame.identity)
	local connection
	connection = RunService.RenderStepped:Connect(function()
		if not parent.Parent then
			connection:Disconnect()
			return
		end
		local now = workspace:GetServerTimeNow() % 36000
		local index = 0
		for _, layer in layers do
			local config = layer.config
			local height = surface - config.sink + config.rise * math.sin(now / config.time * TAU)
			local frame = CFrame.new(center.X, height, center.Z) * CFrame.Angles(0, math.rad(now * config.turn % 360), 0)
			for _, moving in layer.parts do
				index += 1
				frames[index] = frame * moving.offset
			end
		end
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

local function hideNamed(map: Instance, names: { string })
	for _, part in map:GetDescendants() do
		if part:IsA("BasePart") and table.find(names, part.Name) then
			part.Transparency = 1
			for _, texture in part:GetChildren() do
				if texture:IsA("Decal") then
					texture.Transparency = 1
				end
			end
		end
	end
end

local function buildWall(map: Instance, ring: DefenseMapModels.Ring, center: Vector3, openings: { Opening }, parent: Instance)
	local pieces = ring.pieces :: { string }
	for _, id in pieces do
		if not MapModelBuilder.has(DefenseMeshParts, id) then
			return
		end
	end
	local radius, feet = ring.radius or moatConfig.radius, ring.feet or 0
	local count = 0
	for index, opening in openings do
		local after = openings[index % #openings + 1]
		local from = opening.angle + opening.width / 2
		local to = after.angle - after.width / 2 + (if index == #openings then 360 else 0)
		local amount = math.max(1, math.round((to - from) / (ring.width or 18)))
		for n = 1, amount do
			count += 1
			-- every other piece a little lower, so that two that overlap do not flicker
			local origin = around(center, from + (n - 0.5) * (to - from) / amount, radius, feet - (n % 2) * 0.04)
			if not place(pieces[(count - 1) % #pieces + 1], origin, parent) then
				return
			end
		end
		if ring.finish then
			for _, angle in { from, to } do
				place(ring.finish, around(center, angle, radius, feet), parent)
			end
		end
	end
	hideNamed(map, ring.hide or {})

	if ring.sides and MapModelBuilder.has(DefenseMeshParts, ring.sides) then
		for _, plank in map:GetDescendants() do
			if plank:IsA("BasePart") and plank.Name == "TrenchPlank" then
				-- its posts stand in the trench: away from the middle of the entrance
				local offset = plank.Position - center
				local angle = math.deg(math.atan2(offset.X, offset.Z)) % 360
				local nearest = openings[1]
				for _, opening in openings do
					if difference(opening.angle, angle) < difference(nearest.angle, angle) then
						nearest = opening
					end
				end
				local clockwise = (angle - nearest.angle + 180) % 360 - 180 > 0
				local frame = plank.CFrame * CFrame.new(0, -plank.Size.Y / 2, 0)
				place(ring.sides, if clockwise then frame else frame * CFrame.Angles(0, math.pi, 0), parent)
				plank.Transparency = 1
			end
		end
	end
end

function MoatRing.build(map: Instance, mapId: string, parent: Instance)
	local ring = DefenseMapModels.rings[mapId]
	local moat = map:FindFirstChild("Moat")
	local middle = moat and moat:FindFirstChild("Center")
	if DefenseMapModels.TEXTURE_L == "" or not ring or not moat or not middle or not middle:IsA("Vector3Value") then
		return
	end
	local center = middle.Value
	local openings = openingsOf(moat, center)
	if #openings == 0 then
		return
	end
	task.spawn(function()
		if ring.flow then
			buildMoat(map, ring.flow, ring.glow, center, openings, parent)
		elseif ring.pieces then
			buildWall(map, ring, center, openings, parent)
		end
	end)
end

return MoatRing
