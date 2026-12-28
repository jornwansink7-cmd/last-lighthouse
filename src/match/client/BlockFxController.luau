--!strict
-- Draws the effects of match/server/BlockFx, and every Explosion, with blocks (this client only).
-- Every effect is a list of blocks from a shared pool plus an update that gets the seconds since its
-- start and returns false when it is over. Values in Config/BlockFx.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BossRage = require(ReplicatedStorage.Shared.Config.BossRage)
local Bosses = require(ReplicatedStorage.Shared.Config.Bosses)
local Config = require(ReplicatedStorage.Shared.Config.BlockFx)
local DefenseMapModels = require(ReplicatedStorage.Shared.Config.DefenseMapModels)
local DefenseMeshParts = require(ReplicatedStorage.Shared.Config.DefenseMeshParts)
local GameState = require(ReplicatedStorage.Shared.GameState)
local MapModelBuilder = require(ReplicatedStorage.Shared.MapModelBuilder)

local HIDDEN = CFrame.new(0, -500, 0)
local UP = Vector3.yAxis
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new()
local TAU = math.pi * 2
local MAX_AGE = 30 -- seconds: an effect whose end never arrived

local BlockFxController = {}

type Effect = { blocks: { Part }, update: (time: number) -> boolean, startAt: number, source: Instance?, extra: Instance? }

local home: Folder
local free: { Part } = {}
local used = 0
local effects: { Effect } = {}

local function noise(n: number): number
	return (math.sin(n * 127.1) * 43758.5453) % 1
end

local function take(list: { Part }, size: Vector3, color: Color3, transparency: number, glowing: boolean): Part
	local block: Part = table.remove(free) or Instance.new("Part")
	if not block.Parent then
		block.Name = "Block"
		block.Anchored = true
		block.CanCollide = false
		block.CanQuery = false
		block.CanTouch = false
		block.CastShadow = false
		block.Parent = home
	end
	block.Material = if glowing then Enum.Material.Neon else Enum.Material.SmoothPlastic
	block.Color = color
	block.Transparency = transparency
	block.Size = size
	used += 1
	table.insert(list, block)
	return block
end

local function release(effect: Effect)
	for _, block in effect.blocks do
		block.CFrame = HIDDEN
		table.insert(free, block)
	end
	used -= #effect.blocks
	if effect.extra then
		effect.extra:Destroy()
	end
end

type Data = { center: Vector3, radius: number, color: Color3, time: number, get: (name: string) -> any }
type Draw = (data: Data, blocks: { Part }) -> ((time: number) -> boolean)

local draw: { [string]: Draw } = {}

function draw.Disc(data: Data, blocks: { Part })
	local look = Config.disc
	local center, radius, color = data.center, data.radius, data.color
	local transparency = data.get("Transparency")
	local pool = data.get("Pool") == true
	local row = math.clamp(math.round(radius / look.rows * 2) / 2, look.minRow, look.maxRow)
	local count = math.max(1, math.round(radius * 2 / row))
	row = radius * 2 / count
	for n = 1, count do
		local z = -radius + (n - 0.5) * row
		local width = math.round(math.sqrt(radius * radius - z * z) * 2 / row) * row
		if width > 0 then
			local shade = if n % 2 == 0 then color else color:Lerp(BLACK, 0.12)
			local block = take(blocks, Vector3.new(width, look.height, row), shade, transparency, not pool)
			block.CFrame = CFrame.new(center + Vector3.new(0, look.height / 2, z))
		end
	end
	local edge: { { block: Part, at: Vector3, turn: number, seed: number } } = {}
	if pool then
		for n = 1, look.poolBlocks do
			local angle, away = noise(n) * TAU, math.sqrt(noise(n + 40)) * radius * 0.8
			local size = 0.7 + noise(n + 7) * 1.3
			local block = take(blocks, Vector3.new(size, size * 0.6, size), color:Lerp(WHITE, 0.15 + noise(n + 3) * 0.3), transparency * 0.6, false)
			table.insert(edge, { block = block, at = center + Vector3.new(math.cos(angle) * away, 0.1, math.sin(angle) * away), turn = 0, seed = noise(n + 11) })
		end
	else
		local around = math.clamp(math.floor(TAU * radius / look.edgeStep), 8, look.maxEdge)
		for n = 1, around do
			local angle = n / around * TAU
			local block = take(blocks, Vector3.one * look.edgeSize, color:Lerp(WHITE, 0.25), transparency * 0.5, true)
			table.insert(edge, { block = block, at = center + Vector3.new(math.cos(angle) * radius, look.edgeSize / 2, math.sin(angle) * radius), turn = -angle, seed = if n % 2 == 0 then 0 else 0.5 })
		end
	end
	return function(time: number): boolean
		for _, item in edge do
			local wave = math.sin((time * (if pool then 0.5 else look.pulse) + item.seed) * TAU)
			item.block.CFrame = CFrame.new(item.at + UP * wave * 0.25) * CFrame.Angles(0, item.turn, 0)
		end
		return time < MAX_AGE
	end
end

function draw.Ring(data: Data, blocks: { Part })
	local look = Config.ring
	local center, radius, duration = data.center, data.radius, math.max(data.time, 0.05)
	local height = data.get("Height") or 1.4
	local count = math.clamp(math.floor(TAU * radius / look.step), look.minBlocks, look.maxBlocks)
	local front, back = {}, {}
	for n = 1, count do
		table.insert(front, take(blocks, Vector3.one, data.color:Lerp(BLACK, if n % 3 == 0 then Config.dim * 0.5 else Config.dim), 1, true))
		if height > 1 then
			table.insert(back, take(blocks, Vector3.one, data.color:Lerp(BLACK, 0.5), 1, false))
		end
	end
	return function(time: number): boolean
		local progress = time / duration
		if progress >= 1 then
			return false
		end
		local fade = look.transparency + (1 - look.transparency) * progress ^ 2
		for n, block in front do
			local angle = n / count * TAU
			local r = radius * progress
			local tall = height * (0.6 + 0.8 * noise(n)) * (1 - progress * 0.5)
			block.Size = Vector3.new(math.max(0.3, TAU * r / count * 0.8), tall, look.depth)
			block.CFrame = CFrame.new(center) * CFrame.Angles(0, angle, 0) * CFrame.new(0, tall / 2, r)
			block.Transparency = fade
			local behind = back[n]
			if behind then
				local r2 = math.max(0, r - look.trail)
				behind.Size = Vector3.new(math.max(0.3, TAU * r2 / count * 0.6), tall * 0.5, look.depth)
				behind.CFrame = CFrame.new(center) * CFrame.Angles(0, angle + 0.5 / count * TAU, 0) * CFrame.new(0, tall * 0.25, r2)
				behind.Transparency = fade
			end
		end
		return true
	end
end

-- What a boss lets fall, as a voxel model (set DefenseK). nil when it is not imported; not loaded yet:
-- nil too, but it will be there the next time.
local function fallingModel(modelId: string): Model?
	if DefenseMapModels.TEXTURE_K == "" or not MapModelBuilder.has(DefenseMeshParts, modelId) then
		return nil
	elseif MapModelBuilder.ready(modelId) then
		return MapModelBuilder.place(DefenseMeshParts, modelId, CFrame.identity, DefenseMapModels.TEXTURE_K)
	end
	task.spawn(function()
		local ok, result = pcall(MapModelBuilder.place, DefenseMeshParts, modelId, CFrame.identity, DefenseMapModels.TEXTURE_K)
		if ok then
			result:Destroy()
		else
			warn(`[BlockFx] {modelId}: {result}`)
		end
	end)
	return nil
end

-- Loads what the boss of this match lets fall before its first attack.
local function preload()
	local config = Bosses.list[tostring(ReplicatedStorage:GetAttribute(GameState.Attributes.BossId))]
	local attacks: { any } = {}
	for _, id in (if config then config.attacks else {}) :: { string } do
		table.insert(attacks, (Bosses.attacks :: any)[id])
	end
	local danger = BossRage.byLocation[tostring(ReplicatedStorage:GetAttribute(GameState.Attributes.LocationId))]
	table.insert(attacks, danger and danger.rain)
	for _, attack in attacks do
		if attack.model then
			local model = fallingModel(attack.model)
			if model then
				model:Destroy()
			end
		end
	end
end

function draw.Rocket(data: Data, blocks: { Part })
	local look = Config.rocket
	local size: Vector3 = data.get("Size") or look.size
	local color, glowing = data.color, data.get("Glowing") == true
	local w, h = (size.X + size.Z) / 2, size.Y
	local pieces: { { block: Part, at: CFrame } } = {}
	local function piece(px: number, py: number, pz: number, sx: number, sy: number, sz: number, tint: Color3, neon: boolean)
		table.insert(pieces, { block = take(blocks, Vector3.new(sx, sy, sz), tint, 0, neon), at = CFrame.new(px, py, pz) })
	end
	local lump = h < w * 1.8
	local modelId = data.get("Model")
	local model = if modelId then fallingModel(modelId) else nil
	local meshes: { MeshPart } = {}
	local places: { CFrame } = {}
	if model then
		local scale = data.get("Scale") or 1
		for _, part in model:GetChildren() do
			if part:IsA("MeshPart") then
				part.Size *= scale
				table.insert(meshes, part)
				table.insert(places, CFrame.new(part.Position * scale - UP * h / 2))
			end
		end
		model.Parent = home
	elseif lump then -- a boulder, crate or barrel: blocks of different sizes against each other
		piece(0, 0, 0, w * 0.8, h * 0.8, w * 0.8, color, glowing)
		for n = 1, 6 do
			local side = ({ Vector3.xAxis, -Vector3.xAxis, UP, -UP, Vector3.zAxis, -Vector3.zAxis })[n]
			local s = 0.35 + noise(n) * 0.25
			local at = side * 0.36 + Vector3.new(noise(n + 5) - 0.5, noise(n + 6) - 0.5, noise(n + 8) - 0.5) * 0.25
			piece(at.X * w, at.Y * h, at.Z * w, w * s, h * s, w * s, color:Lerp(if n % 2 == 0 then WHITE else BLACK, 0.2), glowing)
		end
	elseif glowing then -- a spike of light, ice or fire: thinner towards the point
		piece(0, h * 0.3, 0, w, h * 0.4, w, color:Lerp(BLACK, Config.dim), true)
		piece(0, -h * 0.05, 0, w * 0.7, h * 0.35, w * 0.7, color:Lerp(BLACK, Config.dim * 0.6), true)
		piece(0, -h * 0.35, 0, w * 0.4, h * 0.3, w * 0.4, color:Lerp(BLACK, Config.dim * 0.2), true)
	else -- a rocket with a nose, a band and four fins
		piece(0, h * 0.05, 0, w * 0.75, h * 0.65, w * 0.75, color, false)
		piece(0, h * 0.05, 0, w * 0.82, h * 0.1, w * 0.82, color:Lerp(WHITE, 0.6), false)
		piece(0, -h * 0.35, 0, w * 0.5, h * 0.15, w * 0.5, color:Lerp(BLACK, 0.35), false)
		piece(0, -h * 0.46, 0, w * 0.25, h * 0.08, w * 0.25, look.flame, true)
		for n = 0, 3 do
			local x, z = math.round(math.cos(n * math.pi / 2)), math.round(math.sin(n * math.pi / 2))
			piece(x * w * 0.5, h * 0.36, z * w * 0.5, if x ~= 0 then w * 0.35 else w * 0.15, h * 0.25, if z ~= 0 then w * 0.35 else w * 0.15, color:Lerp(BLACK, 0.4), false)
		end
	end
	local tail = {}
	for n = 1, 6 do
		table.insert(tail, take(blocks, Vector3.one * w * (0.75 - n * 0.09), if glowing then color:Lerp(BLACK, Config.dim) else look.flame:Lerp(Color3.fromRGB(90, 84, 82), (n - 1) / 5), 0.1 + n * 0.1, glowing or n <= 3))
	end
	local land = data.center + UP * h / 2
	local duration = math.max(data.time, 0.05)
	return function(time: number): boolean
		local progress = time / duration
		if progress >= 1 then
			if model then
				model:Destroy()
			end
			return false
		end
		local at = land + UP * look.height * (1 - progress * progress)
		local turn = if lump then CFrame.Angles(math.rad(time * look.spin), math.rad(time * look.spin * 0.6), 0) else CFrame.Angles(0, math.rad(time * look.spin), 0)
		for _, item in pieces do
			item.block.CFrame = CFrame.new(at) * turn * item.at
		end
		for n, part in meshes do
			part.CFrame = CFrame.new(at) * turn * places[n]
		end
		for n, block in tail do
			local wobble = Vector3.new(noise(n + math.floor(time * 20)) - 0.5, 0, noise(n + 3 + math.floor(time * 20)) - 0.5) * w * 0.5
			block.CFrame = CFrame.new(at + UP * (h * 0.5 + n * w * 0.7 * (0.3 + progress)) + wobble)
		end
		return true
	end
end

function draw.Shot(data: Data, blocks: { Part })
	local look = Config.shot
	local size, velocity: Vector3 = data.radius, data.get("Velocity")
	local core = take(blocks, Vector3.one * size, data.color:Lerp(BLACK, Config.dim), 0, true)
	local other = take(blocks, Vector3.one * size * 0.8, data.color:Lerp(BLACK, Config.dim * 0.3), 0, true)
	local tail = {}
	for n = 1, look.tail do
		table.insert(tail, take(blocks, Vector3.one * size * (0.7 - n * 0.15), data.color:Lerp(BLACK, Config.dim), 0.15 * n, true))
	end
	return function(time: number): boolean
		local at = data.center + velocity * time
		local turn = CFrame.Angles(math.rad(time * look.spin), math.rad(time * look.spin * 0.7), 0)
		core.CFrame = CFrame.new(at) * turn
		other.CFrame = CFrame.new(at) * turn * CFrame.new(size * 0.35, size * 0.3, 0)
		for n, block in tail do
			block.CFrame = CFrame.new(data.center + velocity * math.max(0, time - n * 0.02 * (1 + size)))
		end
		return time < MAX_AGE
	end
end

-- Blocks that fly apart and shrink; `rise` = studs per second they float up.
local function burst(blocks: { Part }, center: Vector3, count: number, spread: number, size: number, duration: number, rise: number, paint: (n: number) -> (Color3, boolean)): (time: number) -> boolean
	local pieces: { { block: Part, out: Vector3, size: number, spin: CFrame } } = {}
	for n = 1, count do
		local angle, lift = noise(n) * TAU, noise(n + 17) * 1.6 - 0.5
		local out = Vector3.new(math.cos(angle), lift, math.sin(angle)).Unit * spread * (0.35 + 0.65 * noise(n + 5))
		local color, glowing = paint(n)
		local s = size * (0.45 + 0.55 * noise(n + 9))
		table.insert(pieces, { block = take(blocks, Vector3.one * s, color, 0, glowing), out = out, size = s, spin = CFrame.Angles(noise(n + 2) * TAU, noise(n + 4) * TAU, 0) })
	end
	return function(time: number): boolean
		local progress = time / duration
		if progress >= 1 then
			return false
		end
		local far = 1 - (1 - progress) ^ 3
		local scale = if progress < 0.15 then 0.4 + progress * 4 else math.max(0.05, 1 - ((progress - 0.15) / 0.85) ^ 2)
		for _, piece in pieces do
			piece.block.Size = Vector3.one * piece.size * scale
			piece.block.CFrame = CFrame.new(center + piece.out * far + UP * rise * time) * piece.spin
		end
		return true
	end
end

function draw.Smoke(data: Data, blocks: { Part })
	local look = Config.smoke
	return burst(blocks, data.center + UP * 6, look.blocks, look.spread, look.size, look.time, 4, function(n: number)
		return data.color:Lerp(if n % 2 == 0 then WHITE else BLACK, 0.1 + noise(n + 30) * 0.15), false
	end)
end

local function start(kind: string, data: Data, startAt: number, source: Instance?, extra: Instance?)
	local make = draw[kind]
	if not make then
		return
	end
	local blocks: { Part } = {}
	table.insert(effects, { blocks = blocks, update = make(data, blocks), startAt = startAt, source = source, extra = extra })
end

function draw.Blast(data: Data, blocks: { Part })
	local look = Config.blast
	local count = math.clamp(math.floor(data.radius * look.blocksPerStud), look.minBlocks, look.maxBlocks)
	return burst(blocks, data.center, count, data.radius, math.max(0.6, data.radius * look.size), look.time, 3, function(n: number)
		local color = look.colors[(n - 1) % #look.colors + 1]
		return color, n % #look.colors ~= 0
	end)
end

local function onExplosion(blast: Explosion)
	blast.Visible = false
	if used > Config.maxBlocks then
		return
	end
	local anchor = Instance.new("Attachment")
	anchor.WorldPosition = blast.Position
	anchor.Parent = workspace.Terrain
	local light = Instance.new("PointLight")
	light.Color = Config.blast.colors[2]
	light.Range = math.clamp(blast.BlastRadius * 2.5, 10, 40)
	light.Brightness = Config.blast.light
	light.Parent = anchor
	task.delay(0.15, function()
		light.Brightness *= 0.4
	end)
	start("Blast", { center = blast.Position, radius = blast.BlastRadius, color = WHITE, time = 0, get = function(): any
		return nil
	end }, workspace:GetServerTimeNow(), nil, anchor)
end

local function onEffect(folder: Instance)
	local kind = folder:GetAttribute("Kind")
	local center = folder:GetAttribute("Center")
	if type(kind) ~= "string" or typeof(center) ~= "Vector3" or not folder:IsDescendantOf(workspace) then
		return
	end
	start(kind, {
		center = center,
		radius = (folder:GetAttribute("Radius") or 1) :: number,
		color = (folder:GetAttribute("Color") or WHITE) :: Color3,
		time = (folder:GetAttribute("Time") or 1) :: number,
		get = function(name: string): any
			return folder:GetAttribute(name)
		end,
	}, (folder:GetAttribute("StartAt") or workspace:GetServerTimeNow()) :: number, folder)
end

function BlockFxController:Start()
	home = Instance.new("Folder")
	home.Name = "BlockFxBlocks"
	home.Parent = workspace

	CollectionService:GetInstanceAddedSignal(Config.tag):Connect(onEffect)
	for _, folder in CollectionService:GetTagged(Config.tag) do
		onEffect(folder)
	end
	workspace.ChildAdded:Connect(function(child: Instance)
		if child:IsA("Explosion") then
			onExplosion(child)
		end
	end)

	task.spawn(preload)
	ReplicatedStorage:GetAttributeChangedSignal(GameState.Attributes.BossId):Connect(preload)
	ReplicatedStorage:GetAttributeChangedSignal(GameState.Attributes.LocationId):Connect(preload)

	RunService.RenderStepped:Connect(function()
		local now = workspace:GetServerTimeNow()
		for n = #effects, 1, -1 do
			local effect = effects[n]
			local source = effect.source
			if (source and not source.Parent) or not effect.update(math.max(0, now - effect.startAt)) then
				table.remove(effects, n)
				release(effect)
			end
		end
	end)
end

return BlockFxController
