--!strict
-- Draws what the enemies arrive in (match/server/EnemyArrival, Config/Arrivals): the metro, boulders,
-- ufos, ice blocks and air bubbles. The server only puts a folder with attributes in the workspace;
-- everything moves here, by the server time. Models: Config/DefenseMeshParts (set DefenseI, made by
-- assets/blender/defense_shapes_i.py); until they are imported plain blocks take their place.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ArrivalUtil = require(ReplicatedStorage.Shared.ArrivalUtil)
local Arrivals = require(ReplicatedStorage.Shared.Config.Arrivals)
local DefenseMapModels = require(ReplicatedStorage.Shared.Config.DefenseMapModels)
local DefenseMeshParts = require(ReplicatedStorage.Shared.Config.DefenseMeshParts)
local MapModelBuilder = require(ReplicatedStorage.Shared.MapModelBuilder)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local VoxelMaterials = require(ReplicatedStorage.Shared.Config.VoxelMaterials)

local rgb = Color3.fromRGB
local UP = Vector3.yAxis

type Piece = { part: BasePart, rest: CFrame, name: string }
type Prop = { model: Model, pieces: { Piece }, middle: Vector3 } -- the pieces of a broken model fly away from `middle`
type View = {
	update: (now: number) -> boolean, -- false = over
	destroy: () -> (),
}
type Box = { name: string, size: Vector3, center: Vector3, color: Color3, neon: boolean? }

-- Plain blocks for a model that is not there yet; the same part names.
local BLOCKS: { [string]: { Box } } = {
	MetroCar = {
		{ name = "Body", size = Vector3.new(22, 1, 7.5), center = Vector3.new(0, 2, 0), color = rgb(90, 96, 112) },
		{ name = "Body", size = Vector3.new(22, 2, 7.5), center = Vector3.new(0, 10.5, 0), color = rgb(196, 202, 216) },
		{ name = "Body", size = Vector3.new(3, 7, 7.5), center = Vector3.new(-9.5, 6, 0), color = rgb(196, 202, 216) },
		{ name = "Body", size = Vector3.new(7, 7, 7.5), center = Vector3.new(0, 6, 0), color = rgb(196, 202, 216) },
		{ name = "Body", size = Vector3.new(3, 7, 7.5), center = Vector3.new(9.5, 6, 0), color = rgb(196, 202, 216) },
		{ name = "BodyGlow", size = Vector3.new(5, 3, 7.7), center = Vector3.new(0, 7.5, 0), color = rgb(232, 196, 106), neon = true },
		{ name = "DoorsA", size = Vector3.new(2, 6.5, 8), center = Vector3.new(-6.5, 5.75, 0), color = rgb(94, 110, 160) },
		{ name = "DoorsA", size = Vector3.new(2, 6.5, 8), center = Vector3.new(4.5, 5.75, 0), color = rgb(94, 110, 160) },
		{ name = "DoorsB", size = Vector3.new(2, 6.5, 8), center = Vector3.new(-4.5, 5.75, 0), color = rgb(94, 110, 160) },
		{ name = "DoorsB", size = Vector3.new(2, 6.5, 8), center = Vector3.new(6.5, 5.75, 0), color = rgb(94, 110, 160) },
	},
	Ufo = {
		{ name = "Body", size = Vector3.new(26, 3, 14), center = Vector3.new(0, 3, 0), color = rgb(168, 174, 190) },
		{ name = "Body", size = Vector3.new(14, 3, 26), center = Vector3.new(0, 3.05, 0), color = rgb(168, 174, 190) },
		{ name = "RimGlow", size = Vector3.new(27, 0.8, 2), center = Vector3.new(0, 3, 0), color = rgb(124, 240, 140), neon = true },
		{ name = "RimGlow", size = Vector3.new(2, 0.8, 27), center = Vector3.new(0, 3, 0), color = rgb(124, 240, 140), neon = true },
		{ name = "Dome", size = Vector3.new(8, 4, 8), center = Vector3.new(0, 6.5, 0), color = rgb(62, 154, 106) },
	},
	AirBubble = {
		{ name = "Skin", size = Vector3.new(9, 5, 5), center = Vector3.new(0, 4.5, 0), color = rgb(156, 216, 240) },
		{ name = "Skin", size = Vector3.new(5, 9, 5), center = Vector3.new(0, 4.5, 0), color = rgb(156, 216, 240) },
		{ name = "Skin", size = Vector3.new(5, 5, 9), center = Vector3.new(0, 4.5, 0), color = rgb(156, 216, 240) },
		{ name = "Shine", size = Vector3.new(1.5, 1.5, 0.5), center = Vector3.new(2, 6.5, -4.6), color = rgb(255, 255, 255) },
	},
}
BLOCKS.MetroHead = BLOCKS.MetroCar
local breaking: { [string]: { size: Vector3, color: Color3, other: Color3 } } = {
	LavaBoulder = { size = Vector3.new(7.6, 7.6, 7.6), color = rgb(92, 74, 70), other = rgb(255, 122, 34) },
	IceBlock = { size = Vector3.new(6, 7.5, 5), color = rgb(140, 200, 236), other = rgb(200, 232, 248) },
}
for id, look in breaking do
	local boxes: { Box } = {}
	for n = 0, 5 do
		local size = Vector3.new(look.size.X / 3, look.size.Y / 2, look.size.Z)
		table.insert(boxes, {
			name = `Piece{n + 1}`,
			size = size,
			center = Vector3.new((n % 3 - 1) * size.X, (math.floor(n / 3) + 0.5) * size.Y, 0),
			color = if n % 4 == 1 then look.other else look.color,
			neon = id == "LavaBoulder" and n % 4 == 1,
		})
	end
	BLOCKS[id] = boxes
end

local PRELOAD = { Metro = { "MetroHead", "MetroCar" }, Boulder = { "LavaBoulder" }, Ufo = { "Ufo" }, IceBlock = { "IceBlock" }, Bubble = { "AirBubble" } }

local ArrivalController = {}

local views: { [Instance]: View } = {}

local function plain(id: string): Model
	local model = Instance.new("Model")
	model.Name = id
	for _, box in BLOCKS[id] do
		local part = Instance.new("Part")
		part.Name = box.name
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Material = if box.neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		part.Color = box.color
		part.Size = box.size
		part.CFrame = CFrame.new(box.center)
		part.Parent = model
	end
	model.WorldPivot = CFrame.identity
	return model
end

-- A copy of the model, `scale` times as big. Yields the first time a model loads.
local function build(id: string, scale: number?): Prop
	local model: Model? = nil
	if MapModelBuilder.has(DefenseMeshParts, id) then
		local ok, result = pcall(MapModelBuilder.place, DefenseMeshParts :: any, id, CFrame.identity, DefenseMapModels.TEXTURE_I)
		if ok then
			model = result
		else
			warn(`[ArrivalController] {id}: {result}`)
		end
	end
	local body = model or plain(id)
	if scale and scale ~= 1 then
		body:ScaleTo(scale)
	end
	local pieces: { Piece } = {}
	for _, part in body:GetChildren() do
		if part:IsA("BasePart") then
			table.insert(pieces, { part = part, rest = part.CFrame, name = part.Name })
		end
	end
	return { model = body, pieces = pieces, middle = UP * 3 }
end

-- An invisible block that sprays cubes.
local function sprayer(color: Color3, rate: number, size: number, speed: number, life: number, gravity: number): (Part, ParticleEmitter)
	local part = Instance.new("Part")
	part.Name = "ArrivalSparks"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one * 3
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = VoxelMaterials.particle
	emitter.Color = ColorSequence.new(color)
	emitter.LightEmission = 0.3
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, size * 0.2) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	emitter.Lifetime = NumberRange.new(life * 0.6, life)
	emitter.Speed = NumberRange.new(speed * 0.5, speed)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = Vector3.new(0, -gravity, 0)
	emitter.Rate = rate
	emitter.Parent = part
	return part, emitter
end

local function get(folder: Instance, name: string): any
	return folder:GetAttribute(name)
end

-- Lets the pieces of a broken model fly apart; `t` in seconds since it broke.
local function scatter(prop: Prop, from: CFrame, t: number, speed: number, time: number, start: number)
	for n, piece in prop.pieces do
		local out = (piece.rest.Position - prop.middle) * Vector3.new(1, 0.5, 1)
		local direction = (if out.Magnitude > 0.1 then out.Unit else Vector3.xAxis) + UP * 0.7
		local base = from * piece.rest
		piece.part.CFrame = CFrame.new(from:VectorToWorldSpace(direction) * speed * t - UP * 26 * t * t) * base * CFrame.Angles(t * (3 + n % 3), n * t, t * 2)
		piece.part.Transparency = start + (1 - start) * math.clamp((t / time - 0.4) / 0.6, 0, 1)
	end
end

local draw: { [string]: (folder: Instance) -> View } = {}

function draw.Metro(folder: Instance): View
	local metro = Arrivals.Metro
	local startAt, arriveAt = get(folder, "StartAt"), get(folder, "ArriveAt")
	local train = Instance.new("Model")
	train.Name = "Metro"
	local cars: { { prop: Prop, x: number, turn: CFrame } } = {}
	for n, x in metro.cars do -- the cab of MetroHead looks towards -X, the way it drives
		local prop = build(if n == 2 then "MetroCar" else "MetroHead")
		table.insert(cars, { prop = prop, x = x, turn = if n == 3 then CFrame.Angles(0, math.pi, 0) else CFrame.identity })
	end
	local stop = Vector3.new(0, metro.trackY, metro.trackZ)
	local rolling, opened, leaving = false, false, false
	return {
		update = function(now)
			local leaveAt = get(folder, "LeaveAt")
			local x = ArrivalUtil.trainX(now, startAt, arriveAt, leaveAt)
			local open = ArrivalUtil.smooth((now - arriveAt - metro.doorDelay) / metro.doorTime)
			if leaveAt then
				open = math.min(open, ArrivalUtil.smooth((leaveAt - 0.1 - now) / metro.doorTime))
			end
			for _, car in cars do
				local place = x + car.x
				local seen = math.abs(place) < metro.tunnelX and now >= startAt
				car.prop.model.Parent = if seen then train else nil
				if seen then
					local origin = CFrame.new(stop + Vector3.new(place, 0, 0)) * car.turn
					for _, piece in car.prop.pieces do
						local slide = if piece.name == "DoorsA" then -open elseif piece.name == "DoorsB" then open else 0
						piece.part.CFrame = origin * CFrame.new(slide * metro.doorSlide, 0, 0) * piece.rest
					end
				end
			end
			if not train.Parent then
				train.Parent = workspace
			end
			if not rolling and now >= startAt then
				rolling = true
				SoundPlayer.play("MetroArrive", { position = stop })
			end
			if not opened and now >= arriveAt then
				opened = true
				SoundPlayer.play("MetroDoors", { position = stop })
			end
			if not leaving and leaveAt and now >= leaveAt then
				leaving = true
				SoundPlayer.play("MetroLeave", { position = stop })
			end
			return not leaveAt or now < leaveAt + metro.leave
		end,
		destroy = function()
			for _, car in cars do
				car.prop.model:Destroy()
			end
			train:Destroy()
		end,
	}
end

function draw.Boulder(folder: Instance): View
	local config = Arrivals.Boulder
	local startAt, arriveAt = get(folder, "StartAt"), get(folder, "ArriveAt")
	local from, land, scale = get(folder, "From"), get(folder, "Center"), get(folder, "Scale")
	local prop = build("LavaBoulder", scale)
	local half = 4 * scale
	prop.middle = UP * half
	local sparks, emitter = sprayer(get(folder, "Color"), 45, 1.3 * scale, 5, 0.9, 4)
	local down = false
	local last = CFrame.new(land)
	return {
		update = function(now)
			local t = math.clamp((now - startAt) / (arriveAt - startAt), 0, 1)
			if now < arriveAt then
				local place = from:Lerp(land + UP * half, t ^ 1.25)
				local angle = math.rad(config.tumble) * (now - startAt)
				last = CFrame.new(place) * CFrame.Angles(-angle, angle * 0.3, 0) * CFrame.new(0, -half, 0)
				for _, piece in prop.pieces do
					piece.part.CFrame = last * piece.rest
				end
				sparks.Position = place
			else
				if not down then
					down = true
					last = CFrame.new(land)
					sparks.Position = land + UP
					emitter:Emit(30)
					emitter.Enabled = false
					SoundPlayer.play("BoulderLand", { position = land })
				end
				scatter(prop, last, now - arriveAt, config.pieceSpeed * math.sqrt(scale), config.pieceTime, 0)
			end
			if not prop.model.Parent then
				prop.model.Parent = workspace
				sparks.Parent = workspace
			end
			return now < arriveAt + config.pieceTime
		end,
		destroy = function()
			prop.model:Destroy()
			sparks:Destroy()
		end,
	}
end

function draw.Ufo(folder: Instance): View
	local config = Arrivals.Ufo
	local startAt, arriveAt = get(folder, "StartAt"), get(folder, "ArriveAt")
	local from, land = get(folder, "From"), get(folder, "Center")
	local color = get(folder, "Color")
	local prop = build("Ufo")
	local above = land + UP * config.hover
	local beam: { Part } = {}
	for turn = 0, 1 do -- two crossed blocks: eight sides
		local part = Instance.new("Part")
		part.Name = "UfoBeam"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.Neon
		part.Color = color:Lerp(Color3.new(), 0.35)
		part.Transparency = 1
		part.Size = Vector3.new(config.beamWidth, config.hover, config.beamWidth * 0.55)
		part.CFrame = CFrame.new(land + UP * config.hover / 2) * CFrame.Angles(0, turn * math.pi / 2, 0)
		part.Parent = prop.model
		table.insert(beam, part)
	end
	local sparks, emitter = sprayer(color, 22, 0.7, 5, 2, -6)
	sparks.Size = Vector3.new(config.beamWidth, 1, config.beamWidth)
	sparks.Position = land + UP
	emitter.Enabled = false
	local came = false
	return {
		update = function(now)
			local leaveAt = get(folder, "LeaveAt")
			local place: Vector3
			local tilt = 0
			if leaveAt and now > leaveAt then
				local t = math.clamp((now - leaveAt) / config.leave, 0, 1) ^ 2
				place = above:Lerp(from + UP * 60, t)
				tilt = -t
			else
				local t = ArrivalUtil.smooth((now - startAt) / (arriveAt - startAt))
				place = from:Lerp(above, t) + UP * math.sin(now * 2.2) * 0.5
				tilt = 1 - t
			end
			local origin = CFrame.new(place) * CFrame.Angles(-tilt * 0.35, 0, 0)
			local spin = CFrame.Angles(0, math.rad(config.spin) * (now - startAt), 0)
			for _, piece in prop.pieces do
				local turning = piece.name == "Rim" or piece.name == "RimGlow"
				piece.part.CFrame = if turning then origin * spin * piece.rest else origin * piece.rest
			end
			local shine = math.min((now - arriveAt) / 0.3, if leaveAt then (leaveAt - now) / 0.3 else 1)
			emitter.Enabled = shine > 0.5
			for n, part in beam do
				part.Transparency = 1 - math.clamp(shine, 0, 1) * (0.24 + 0.05 * math.sin(now * 7 + n))
			end
			if not came then
				came = true
				SoundPlayer.play("UfoHum", { position = above })
				prop.model.Parent = workspace
				sparks.Parent = workspace
			end
			return not leaveAt or now < leaveAt + config.leave
		end,
		destroy = function()
			prop.model:Destroy()
			sparks:Destroy()
		end,
	}
end

-- The feet of the enemy inside, nil when it is gone or was beaten on the way.
local function riderFeet(folder: Instance): CFrame?
	local value = folder:FindFirstChild("Rider")
	local model = if value and value:IsA("ObjectValue") then value.Value else nil
	if not model or not model:IsA("Model") or not model.Parent then
		return nil
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health <= 0 then
		return nil
	end
	return model:GetPivot() * (get(folder, "Offset") :: CFrame):Inverse()
end

function draw.IceBlock(folder: Instance): View
	local config = Arrivals.IceBlock
	local arriveAt, breakAt = get(folder, "ArriveAt"), get(folder, "BreakAt")
	local scale, land = get(folder, "Scale"), get(folder, "Center")
	local prop = build("IceBlock", scale)
	prop.middle = UP * 3.7 * scale
	for _, piece in prop.pieces do
		piece.part.Transparency = 0.45
	end
	local sparks, emitter = sprayer(get(folder, "Color"), 40, 0.9 * scale, 8, 0.7, 20)
	local place = CFrame.new(get(folder, "From"))
	local broke: number? = nil
	local seen = false
	return {
		update = function(now)
			local feet = riderFeet(folder)
			if feet then
				seen = true
			end
			if not broke and (now >= breakAt or (seen and not feet)) then
				broke = now
				sparks.Position = place.Position + UP * 3
				emitter:Emit(30)
				emitter.Enabled = false
				SoundPlayer.play("IceBreak", { position = place.Position })
			end
			if broke then
				scatter(prop, place, now - broke, config.pieceSpeed * math.sqrt(scale), config.pieceTime, 0.45)
				return now < broke + config.pieceTime
			end
			if feet then
				local tremble = if now > arriveAt then math.sin(now * 70) * 0.12 else 0
				place = CFrame.new(feet.Position + Vector3.new(tremble, 0, 0))
			end
			for _, piece in prop.pieces do
				piece.part.CFrame = place * piece.rest
			end
			sparks.Position = place.Position
			emitter.Enabled = now < arriveAt - 0.3
			if not prop.model.Parent and feet then
				prop.model.Parent = workspace
				sparks.Parent = workspace
				SoundPlayer.play("IceSlide", { position = land })
			end
			return true
		end,
		destroy = function()
			prop.model:Destroy()
			sparks:Destroy()
		end,
	}
end

function draw.Bubble(folder: Instance): View
	local config = Arrivals.Bubble
	local breakAt, scale = get(folder, "BreakAt"), get(folder, "Scale")
	local prop = build("AirBubble", scale)
	for _, piece in prop.pieces do
		piece.part.Transparency = if piece.name == "Shine" then 0.15 else 0.65
		piece.part.CastShadow = false
	end
	local sparks, emitter = sprayer(get(folder, "Color"), 6, 0.8 * scale, 14, 0.8, -8)
	local place = Vector3.zero
	local popped: number? = nil
	local seen = false
	return {
		update = function(now)
			local feet = riderFeet(folder)
			if feet then
				seen = true
			end
			if not popped and (now >= breakAt or (seen and not feet)) then
				popped = now
				prop.model.Parent = nil
				emitter:Emit(36)
				emitter.Enabled = false
				SoundPlayer.play("BubblePop", { position = place })
			end
			if popped then
				return now < popped + 0.9
			end
			if feet then
				place = feet.Position - UP * config.lift * scale
			end
			local wobble = math.sin(now * 4) * 0.04
			local origin = CFrame.new(place) * CFrame.Angles(wobble, now * 0.4, wobble)
			for _, piece in prop.pieces do
				piece.part.CFrame = origin * piece.rest
			end
			sparks.Position = place + UP * 4.5 * scale
			if not prop.model.Parent and feet then
				prop.model.Parent = workspace
				sparks.Parent = workspace
			end
			return true
		end,
		destroy = function()
			prop.model:Destroy()
			sparks:Destroy()
		end,
	}
end

local function onArrival(folder: Instance)
	local make = draw[get(folder, "Kind")]
	if not make or views[folder] then
		return
	end
	local view = make(folder)
	if folder.Parent then
		views[folder] = view
	else
		view.destroy()
	end
end

local function onRemoved(folder: Instance)
	local view = views[folder]
	if view then
		views[folder] = nil
		view.destroy()
	end
end

function ArrivalController:Start()
	CollectionService:GetInstanceAddedSignal(Arrivals.tag):Connect(onArrival)
	CollectionService:GetInstanceRemovedSignal(Arrivals.tag):Connect(onRemoved)
	for _, folder in CollectionService:GetTagged(Arrivals.tag) do
		task.spawn(onArrival, folder)
	end
	RunService.RenderStepped:Connect(function()
		local now = workspace:GetServerTimeNow()
		for folder, view in views do
			if not view.update(now) then
				views[folder] = nil
				view.destroy()
			end
		end
	end)
	-- Load the models of this map before the first wave.
	task.spawn(function()
		local map = workspace:WaitForChild("Map")
		local mapId = map:GetAttribute("MapId")
		local config = if typeof(mapId) == "string" then Arrivals.maps[mapId] else nil
		for _, id in if config then PRELOAD[config.kind] else {} do
			build(id).model:Destroy()
		end
	end)
end

return ArrivalController
