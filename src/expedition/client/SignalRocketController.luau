--!strict
-- The signal rocket of the Schrootexpeditie, on this client only (values in Config/SignalRocket). It stands
-- on Map.Extraction.Beacon. When the server starts the countdown (attribute ExtractionEndsAt) the fuse
-- burns, it flies up and bursts, and a red flare hangs from a parachute until the boat is there.
-- Everything follows from the server's clock, so everybody sees the same and whoever joins late
-- sees the flare hanging. A new rocket stands on the post once the boat can be called again.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config.SignalRocket)
local ExpeditionMapModels = require(ReplicatedStorage.Shared.Config.ExpeditionMapModels)
local ExpeditionMeshParts = require(ReplicatedStorage.Shared.Config.ExpeditionMeshParts)
local Expeditions = require(ReplicatedStorage.Shared.Config.Expeditions)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Graphics = require(ReplicatedStorage.Shared.Graphics)
local MapModelBuilder = require(ReplicatedStorage.Shared.MapModelBuilder)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)

local Attr = GameState.Attributes
local Models = Config.models
local HIDDEN = CFrame.new(0, -500, 0)

local SignalRocketController = {}

type PiecePart = { part: BasePart, size: Vector3, at: Vector3 }
type Piece = { id: string, parts: { PiecePart }, middle: Vector3 }
type Loose = { -- something that flies on by itself: a spark or a puff of smoke
	piece: Piece,
	position: Vector3,
	velocity: Vector3,
	gravity: number,
	drag: number,
	age: number,
	life: number,
	from: number, -- size at the start and the end, times the model
	to: number,
	turn: CFrame,
	smoke: boolean,
}

local random = Random.new()
local home: Folder
local free: { [string]: { Piece } } = {}
local loose: { Loose } = {}
local shown: { [string]: Piece } = {} -- the rocket, flame, star and parachute in use
local lamp: PointLight -- flies along with the rocket
local lampPart: Part
local glowPart: Part -- the red light above the camera
local glow: PointLight
local flash: ColorCorrectionEffect
local wasAge = -1 -- seconds after the call, last frame
local owed: { [string]: number } = {} -- parts of a spark or puff left over from the last frame

-- ---------------------------------------------------------------- models

local function isImported(id: string): boolean
	return ExpeditionMapModels.textureOf(id) ~= "" and MapModelBuilder.has(ExpeditionMeshParts, id)
end

local function wrap(id: string, parts: { BasePart }): Piece
	local low, high = math.huge, -math.huge
	local list: { PiecePart } = {}
	for _, part in parts do
		low = math.min(low, part.Position.Y - part.Size.Y / 2)
		high = math.max(high, part.Position.Y + part.Size.Y / 2)
		table.insert(list, { part = part, size = part.Size, at = part.Position })
		part.CastShadow = false
		part.CFrame = HIDDEN
		part.Parent = home
	end
	return { id = id, parts = list, middle = Vector3.new(0, (low + high) / 2, 0) }
end

local function build(id: string): Piece
	if isImported(id) and MapModelBuilder.ready(id) then
		local model = MapModelBuilder.place(ExpeditionMeshParts, id, CFrame.identity, ExpeditionMapModels.textureOf(id))
		local parts: { BasePart } = {}
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") then
				table.insert(parts, part)
			end
		end
		local piece = wrap(id, parts)
		model:Destroy()
		return piece
	end
	local block = Config.blocks[id]
	local part = Instance.new("Part")
	part.Name = id
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Size = block.size
	part.Color = block.color
	part.Material = if block.glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.CFrame = CFrame.new(0, block.size.Y / 2, 0)
	return wrap(id, { part })
end

local function take(id: string): Piece
	local pool = free[id]
	return (if pool then table.remove(pool) else nil) or build(id)
end

local function release(piece: Piece)
	for _, item in piece.parts do
		item.part.CFrame = HIDDEN
	end
	local pool = free[piece.id] or {}
	free[piece.id] = pool
	table.insert(pool, piece)
end

-- `centred`: `frame` is the middle of the model, otherwise its feet.
local function place(piece: Piece, frame: CFrame, scale: number, centred: boolean, transparency: number?)
	local middle = if centred then piece.middle else Vector3.zero
	for _, item in piece.parts do
		item.part.Size = item.size * scale
		item.part.CFrame = frame * CFrame.new((item.at - middle) * scale)
		item.part.Transparency = transparency or 0
	end
end

-- The one rocket, flame, star or parachute.
local function show(id: string, frame: CFrame, scale: number, centred: boolean)
	local piece = shown[id]
	if not piece then
		piece = take(id)
		shown[id] = piece
	end
	place(piece, frame, scale, centred)
end

local function hide(id: string)
	local piece = shown[id]
	if piece then
		shown[id] = nil
		release(piece)
	end
end

-- ---------------------------------------------------------------- sparks and smoke

local function direction(): Vector3
	return random:NextUnitVector()
end

local function spark(position: Vector3, velocity: Vector3, life: number, size: number, gravity: number, drag: number)
	table.insert(loose, {
		piece = take(if random:NextNumber() < 0.6 then Models.sparkRed else Models.sparkGold),
		position = position,
		velocity = velocity,
		gravity = gravity,
		drag = drag,
		age = 0,
		life = life,
		from = size,
		to = 0.05,
		turn = CFrame.Angles(random:NextNumber(0, 6), random:NextNumber(0, 6), 0),
		smoke = false,
	})
end

local function puff(position: Vector3, velocity: Vector3)
	local rise = Config.rise
	table.insert(loose, {
		piece = take(Models.puff),
		position = position,
		velocity = velocity,
		gravity = -0.6, -- smoke goes up
		drag = 1.6,
		age = 0,
		life = rise.puffLife * random:NextNumber(0.7, 1.2),
		from = rise.puffSize[1],
		to = rise.puffSize[2],
		turn = CFrame.Angles(0, random:NextNumber(0, 6), 0),
		smoke = true,
	})
end

-- How many of `name` to make this frame at `perSecond`.
local function due(name: string, perSecond: number, dt: number): number
	local share = if Graphics.isLight() then Config.lightShare else 1
	local amount = (owed[name] or 0) + perSecond * share * dt
	owed[name] = amount % 1
	return math.floor(amount)
end

local function moveLoose(dt: number)
	for index = #loose, 1, -1 do
		local item = loose[index]
		item.age += dt
		if item.age >= item.life then
			release(item.piece)
			loose[index] = loose[#loose]
			loose[#loose] = nil
		else
			item.velocity = item.velocity * math.exp(-item.drag * dt) - Vector3.new(0, item.gravity * dt, 0)
			item.position += item.velocity * dt
			local p = item.age / item.life
			-- Smoke grows fast and then fades, a spark keeps its size and shrinks at the end.
			local size = if item.smoke then item.from + (item.to - item.from) * math.sqrt(p) else item.from + (item.to - item.from) * p * p
			place(item.piece, CFrame.new(item.position) * item.turn, size, true, if item.smoke then 0.25 + 0.75 * p else 0)
		end
	end
end

-- ---------------------------------------------------------------- the flight

-- Where the rocket's feet are, `p` = 0..1 of the way up: slow at first, fast, and slow at the top.
local function flightAt(post: Vector3, p: number): Vector3
	local rise = Config.rise
	local up = 2.5 * p ^ 1.5 - 1.5 * p ^ 2.5
	local wobble = math.sin(p * 20) * rise.wobble * p
	return post + Vector3.new(wobble, rise.height * up, math.cos(p * 17) * rise.wobble * p) + rise.lean * (p * p)
end

local function burst(position: Vector3)
	local config = Config.burst
	local count = math.floor(config.sparks * (if Graphics.isLight() then Config.lightShare else 1))
	for _ = 1, count do
		spark(position, direction() * config.speed * random:NextNumber(0.55, 1), random:NextNumber(config.life[1], config.life[2]), config.sparkSize, config.gravity, config.drag)
	end
	for _ = 1, 6 do
		puff(position, direction() * 7)
	end
	SoundPlayer.play("FlareBurst", { position = position })
	flash.TintColor = config.tint
	flash.Brightness = config.flash
	TweenService:Create(flash, TweenInfo.new(config.flashTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0, TintColor = Color3.new(1, 1, 1) }):Play()
end

local function lightAt(position: Vector3, brightness: number)
	lampPart.CFrame = CFrame.new(position)
	lamp.Brightness = brightness
	lamp.Enabled = brightness > 0
end

-- The burning fuse: `p` = 0..1.
local function playFuse(post: Vector3, p: number, dt: number)
	local fuse = Config.fuse
	local shake = fuse.shake * p
	show(Models.rocket, CFrame.new(post + Vector3.new(random:NextNumber(-shake, shake), 0, random:NextNumber(-shake, shake))), 1, false)
	for _ = 1, due("fuse", fuse.sparksPerSecond, dt) do
		local out = direction() * Vector3.new(1, 0.5, 1)
		spark(post + out * 0.7, out * fuse.sparkSpeed, fuse.sparkLife, 0.7, 20, 1)
	end
	lightAt(post, Config.rise.light.brightness * (0.25 + 0.35 * random:NextNumber()))
end

local function playRise(post: Vector3, p: number, dt: number)
	local rise = Config.rise
	local feet = flightAt(post, p)
	local ahead = flightAt(post, math.min(p + 0.02, 1)) - feet
	local up = if p < 0.97 and ahead.Magnitude > 0.01 then ahead.Unit else Vector3.yAxis
	local frame = CFrame.new(feet) * CFrame.fromAxisAngle(Vector3.new(up.Z, 0, -up.X) + Vector3.new(1e-4, 0, 0), math.acos(math.clamp(up.Y, -1, 1)))
	show(Models.rocket, frame, 1, false)
	local flicker = rise.flameScale * random:NextNumber(0.8, 1.15) * math.min(1, (1 - p) * 6 + 0.2)
	show(Models.flame, frame * CFrame.new(0, -rise.flameBelow * flicker, 0), flicker, false)
	local tail = frame * Vector3.new(0, -3, 0)
	for _ = 1, due("trail", rise.puffsPerSecond, dt) do
		puff(tail, Vector3.new(random:NextNumber(-1.5, 1.5), -3, random:NextNumber(-1.5, 1.5)))
	end
	for _ = 1, due("jet", rise.sparksPerSecond, dt) do
		spark(tail, -up * random:NextNumber(8, 20) + direction() * 5, random:NextNumber(0.4, 0.9), 1.3, 14, 0.8)
	end
	lightAt(tail, rise.light.brightness * random:NextNumber(0.8, 1.1))
end

-- The flare under its parachute: `age` seconds after the burst, `left` seconds before the boat is there.
local function playHang(post: Vector3, age: number, left: number, dt: number)
	local hang = Config.hang
	local p = age / math.max(age + left, 0.1)
	local top = flightAt(post, 1) - Vector3.new(0, hang.sink * p, 0) + hang.drift * p
	local swing = math.rad(hang.sway) * math.sin(age * 2 * math.pi / hang.swayTime)
	local open = math.clamp(age / hang.openTime, 0, 1)
	open = 1 - (1 - open) ^ 3
	local fire = math.clamp(left / hang.fadeTime, 0, 1)
	local frame = CFrame.new(top) * CFrame.Angles(swing, age * 0.25, swing * 0.6)
	show(Models.parachute, frame, math.max(hang.parachuteScale * open, 0.05), false)
	local star = frame * Vector3.new(0, -hang.starBelow, 0)
	local pulse = random:NextNumber(0.85, 1.15)
	show(Models.star, CFrame.new(star) * CFrame.Angles(age * 0.9, age * 1.3, 0), math.max(hang.starScale * fire * pulse, 0.05), true)
	for _ = 1, due("drip", hang.sparksPerSecond * fire, dt) do
		spark(star, direction() * 4, hang.sparkLife, 1.4, hang.sparkFall, 0.4)
	end
	for _ = 1, due("smoke", hang.puffsPerSecond * fire, dt) do
		puff(star, Vector3.new(0, 3, 0))
	end
	lightAt(star, hang.light * fire * pulse)

	local camera = workspace.CurrentCamera
	if camera then
		local settings = Config.glow
		glowPart.CFrame = CFrame.new(camera.CFrame.Position + Vector3.new(0, settings.height, 0))
		local wave = 0.5 + 0.5 * math.noise(age * 3.1, 4.2) * 2
		glow.Brightness = settings.brightness * fire * open * (1 - settings.flicker * math.clamp(wave, 0, 1))
		glow.Enabled = fire > 0
	end
end

local function clearFlight()
	hide(Models.flame)
	hide(Models.star)
	hide(Models.parachute)
	lamp.Enabled = false
	glow.Enabled = false
end

local function beaconFoot(): Vector3?
	local map = workspace:FindFirstChild("Map")
	local extraction = map and map:FindFirstChild("Extraction")
	local beacon = extraction and extraction:FindFirstChild("Beacon")
	return if beacon and beacon:IsA("BasePart") then beacon.Position - Vector3.new(0, beacon.Size.Y / 2, 0) else nil
end

local function numberOf(name: string): number
	local value = ReplicatedStorage:GetAttribute(name)
	return if typeof(value) == "number" then value else 0
end

local function update(dt: number)
	moveLoose(dt)
	local foot = beaconFoot()
	local endsAt = numberOf(Attr.ExtractionEndsAt)
	if not foot or endsAt <= 0 then
		clearFlight()
		wasAge = -1
		if foot and numberOf(Attr.BoatLeavesAt) <= 0 then
			show(Models.rocket, CFrame.new(foot + Vector3.new(0, Config.postHeight, 0)), 1, false)
		else
			hide(Models.rocket)
		end
		return
	end

	local post = foot + Vector3.new(0, Config.postHeight, 0)
	local left = endsAt - workspace:GetServerTimeNow()
	local age = math.max(Expeditions.extractionTime - left, 0)
	local launchAt = Config.fuse.time
	local burstAt = launchAt + Config.rise.time
	-- What just happened; `age - dt` guards somebody who joins in the middle.
	local function passed(moment: number): boolean
		return age >= moment and wasAge < moment and age - moment < 0.5
	end
	if passed(0) then
		SoundPlayer.play("Fuse", { position = post })
	end
	if passed(launchAt) then
		SoundPlayer.play("FlareLaunch", { position = post })
		for _ = 1, Config.rise.launchPuffs do
			puff(post, direction() * Vector3.new(1, 0.3, 1) * Config.rise.launchSpeed)
		end
	end
	if passed(burstAt) then
		burst(flightAt(post, 1))
	end
	wasAge = age

	if age < launchAt then
		playFuse(post, age / launchAt, dt)
	elseif age < burstAt then
		playRise(post, (age - launchAt) / Config.rise.time, dt)
	else
		hide(Models.rocket)
		hide(Models.flame)
		playHang(post, age - burstAt, math.max(left, 0), dt)
	end
end

local function lightPart(name: string): (Part, PointLight)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.CFrame = HIDDEN
	local light = Instance.new("PointLight")
	light.Enabled = false
	light.Shadows = false
	light.Parent = part
	part.Parent = home
	return part, light
end

function SignalRocketController:Start()
	home = Instance.new("Folder")
	home.Name = "SignalRocket"
	home.Parent = workspace
	lampPart, lamp = lightPart("Lamp")
	lamp.Range, lamp.Color = Config.rise.light.range, Config.rise.light.color
	glowPart, glow = lightPart("Glow")
	glow.Range, glow.Color = Config.glow.range, Config.glow.color
	flash = Instance.new("ColorCorrectionEffect")
	flash.Name = "FlareFlash"
	flash.Parent = Lighting

	task.spawn(function()
		-- Load every model first: before that a plain block would come into the pool.
		for _, id in Models :: { [string]: string } do
			if isImported(id) then
				local ok, result = pcall(MapModelBuilder.place, ExpeditionMeshParts, id, CFrame.identity, ExpeditionMapModels.textureOf(id))
				if ok then
					result:Destroy()
				else
					warn(`[SignalRocket] {id}: {result}`)
				end
			end
		end
		RunService.RenderStepped:Connect(update)
	end)
end

return SignalRocketController
