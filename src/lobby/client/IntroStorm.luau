--!strict
-- The first half of the opening film: the boat in the storm, the ghost ship that rams it and the hands
-- that take the other five. Everything stands far from the island (Config/Intro.place), only on this client,
-- and follows from the time alone: `update(t)` puts it all in place. IntroController runs the clock.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Finds = require(ReplicatedStorage.Shared.Config.Finds)
local Graphics = require(ReplicatedStorage.Shared.Graphics)
local Intro = require(ReplicatedStorage.Shared.Config.Intro)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local StoryMapModels = require(ReplicatedStorage.Shared.Config.StoryMapModels)
local SurvivorFigure = require(ReplicatedStorage.Shared.SurvivorFigure)
local Survivors = require(ReplicatedStorage.Shared.Config.Survivors)
local VoxelMaterials = require(ReplicatedStorage.Shared.Config.VoxelMaterials)
local EnemyPreview = require(script.Parent.EnemyPreview)
local IntroSea = require(script.Parent.IntroSea)
local LobbyModelBuilder = require(script.Parent.LobbyModelBuilder)

local player = Players.LocalPlayer
local origin = CFrame.new(Intro.place)

export type Storm = {
	update: (t: number, dt: number) -> (),
	destroy: () -> (),
}

type Rig = { [string]: { part: BasePart, offset: CFrame } }

local IntroStorm = {}

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function degrees(angles: Vector3): CFrame
	return CFrame.Angles(math.rad(angles.X), math.rad(angles.Y), math.rad(angles.Z))
end

-- The parts of a model with their place in it.
local function rigOf(parts: { BasePart }, scale: number, base: CFrame): Rig
	local rig: Rig = {}
	for _, part in parts do
		local offset = base:ToObjectSpace(part.CFrame)
		part.Size *= scale
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		rig[part.Name] = { part = part, offset = offset.Rotation + offset.Position * scale }
	end
	return rig
end

local function pose(rig: Rig, frame: CFrame)
	for _, piece in rig do
		piece.part.CFrame = frame * piece.offset
	end
end

local function loadRig(modelId: string, texture: string, parent: Instance, scale: number?): Rig
	local parts: { BasePart } = {}
	for _, part in LobbyModelBuilder.build(modelId, CFrame.identity, texture) do
		part.Parent = parent
		table.insert(parts, part)
	end
	return rigOf(parts, scale or 1, CFrame.identity)
end

local function light(parent: Instance, color: Color3, range: number, brightness: number): PointLight
	local lamp = Instance.new("PointLight")
	lamp.Color = color
	lamp.Range = range
	lamp.Brightness = brightness
	lamp.Parent = parent
	return lamp
end

-- Yourself, as others see you.
local function copyOfPlayer(parent: Instance): (Model?, number)
	local character = player.Character
	if not character then
		return nil, 0
	end
	local wasArchivable = character.Archivable
	character.Archivable = true
	local copy = character:Clone()
	character.Archivable = wasArchivable
	if not copy then
		return nil, 0
	end
	for _, item in copy:GetDescendants() do
		if item:IsA("BaseScript") or item:IsA("BillboardGui") or item:IsA("Sound") or item:IsA("ForceField") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
			item.LocalTransparencyModifier = 0
		elseif item:IsA("Decal") then
			item.LocalTransparencyModifier = 0
		end
	end
	local height = 3
	local humanoid = copy:FindFirstChildOfClass("Humanoid")
	local root = copy:FindFirstChild("HumanoidRootPart")
	if humanoid and root and root:IsA("BasePart") then
		height = humanoid.HipHeight + root.Size.Y / 2
		humanoid:Destroy() -- otherwise it wants to stand by itself, and shows a name
		copy.PrimaryPart = root
	end
	copy.Name = "You"
	copy.Parent = parent
	return copy, height
end

local function rainOver(parent: Instance): BasePart
	local cloud = Instance.new("Part")
	cloud.Name = "Rain"
	cloud.Anchored = true
	cloud.CanCollide = false
	cloud.CanQuery = false
	cloud.CanTouch = false
	cloud.Transparency = 1
	cloud.Size = Intro.rain.area
	local drops = Instance.new("ParticleEmitter")
	drops.Texture = VoxelMaterials.particle
	drops.EmissionDirection = Enum.NormalId.Bottom
	drops.Orientation = Enum.ParticleOrientation.FacingCameraWorldUp
	drops.Rate = if Graphics.isLight() then Intro.rain.rate.light else Intro.rain.rate.full
	drops.Speed = NumberRange.new(Intro.rain.speed)
	drops.Lifetime = NumberRange.new(0.6)
	drops.Size = NumberSequence.new(0.35)
	drops.Squash = NumberSequence.new(2.4)
	drops.Transparency = NumberSequence.new(0.45)
	drops.Color = ColorSequence.new(Intro.rain.color)
	drops.LightInfluence = 0.6
	drops.Acceleration = Vector3.new(-30, 0, 0)
	drops.Parent = cloud
	cloud.Parent = parent
	return cloud
end

local function sprayAt(parent: Instance): ParticleEmitter
	local spot = Instance.new("Part")
	spot.Name = "Spray"
	spot.Anchored = true
	spot.CanCollide = false
	spot.CanQuery = false
	spot.CanTouch = false
	spot.Transparency = 1
	spot.Size = Vector3.new(8, 1, 14)
	spot.CFrame = origin
	local spray = Instance.new("ParticleEmitter")
	spray.Texture = VoxelMaterials.particle
	spray.Enabled = false
	spray.Color = ColorSequence.new(Color3.fromRGB(215, 235, 245), Color3.fromRGB(150, 110, 70))
	spray.Size = NumberSequence.new(1.4, 0.5)
	spray.Speed = NumberRange.new(18, 42)
	spray.SpreadAngle = Vector2.new(60, 60)
	spray.Lifetime = NumberRange.new(0.8, 1.6)
	spray.Acceleration = Vector3.new(0, -45, 0)
	spray.LightInfluence = 0.8
	spray.Parent = spot
	spot.Parent = parent
	return spray
end

-- Keeps the values of the storm apart from those of the island.
local function moodSwitch(): (() -> (), (number, number) -> ())
	local before: { { object: Instance, values: { [string]: any } } } = {}
	local atmosphere: Atmosphere? = nil
	for class, wanted in Intro.mood do
		local object: Instance? = if class == "Lighting" then Lighting else Lighting:FindFirstChildOfClass(class)
		if object then
			local values = {}
			for name, value in wanted do
				values[name] = (object :: any)[name];
				(object :: any)[name] = value
			end
			table.insert(before, { object = object, values = values })
			if object:IsA("Atmosphere") then
				atmosphere = object
			end
		end
	end
	local sky = Lighting:FindFirstChildOfClass("Sky")
	local madeSky = sky == nil
	local storm: Sky = sky or Instance.new("Sky")
	local stars, bodies = storm.StarCount, storm.CelestialBodiesShown
	storm.StarCount = 0 -- nothing but clouds
	storm.CelestialBodiesShown = false
	storm.Parent = Lighting
	local calm = Intro.mood.Lighting
	local function update(mist: number, flash: number)
		if atmosphere then
			atmosphere.Color = Intro.mood.Atmosphere.Color:Lerp(Intro.ghostShip.mist, mist)
		end
		Lighting.Brightness = calm.Brightness + (Intro.flashMood.Brightness - calm.Brightness) * flash
		Lighting.Ambient = calm.Ambient:Lerp(Intro.flashMood.Ambient, flash)
		Lighting.OutdoorAmbient = calm.OutdoorAmbient:Lerp(Intro.flashMood.OutdoorAmbient, flash)
	end
	local function restore()
		if madeSky then
			storm:Destroy()
		else
			storm.StarCount = stars
			storm.CelestialBodiesShown = bodies
		end
		for _, entry in before do
			for name, value in entry.values do
				(entry.object :: any)[name] = value
			end
		end
	end
	return restore, update
end

-- Loads and builds everything. Yields; errors when a model cannot load.
function IntroStorm.build(): Storm
	local folder = Instance.new("Folder")
	folder.Name = "IntroStorm"

	local sea: IntroSea.Sea
	local boat: Rig, ship: Rig, tower: Rig, bolt: Rig
	local hands: { Rig } = {}
	local figures: { SurvivorFigure.Figure } = {}
	local drift: { Rig } = {}
	local captain: Rig? = nil

	-- All at the same time: one after another takes too long.
	local jobs: { () -> () } = {
		function()
			sea = IntroSea.build(Intro.place, folder)
		end,
		function()
			boat = loadRig("StormBoat", Finds.texture, folder)
		end,
		function()
			ship = loadRig("GhostShip", StoryMapModels.textureOf("GhostShip"), folder)
		end,
		function()
			tower = loadRig("Lighthouse", LobbyModels.spots.Lighthouse.texture or LobbyModels.texture, folder, Intro.lighthouse.scale)
		end,
		function()
			bolt = loadRig("StormBolt", Finds.texture, folder)
		end,
		function()
			local settings = Intro.ghostShip.captain
			local body = EnemyPreview.voxelBody(settings.model)
			if not body then
				return
			end
			local base = body:GetPivot()
			local feet = body:FindFirstChild("Torso", true) :: BasePart?
			local kept: { BasePart } = {}
			for _, item in body:GetDescendants() do
				if item:IsA("BasePart") and table.find(settings.parts, (string.gsub(item.Name, "Glow$", ""))) then
					table.insert(kept, item)
				end
			end
			if feet then -- his belt is the middle: he rises out of the bow
				base = base.Rotation + feet.Position - Vector3.new(0, feet.Size.Y / 2, 0)
			end
			for _, part in kept do
				for _, joint in part:GetChildren() do
					if joint:IsA("JointInstance") then
						joint:Destroy()
					end
				end
				part.Parent = folder
			end
			captain = rigOf(kept, settings.scale, base)
		end,
	}
	for index in Intro.taken do
		table.insert(jobs, function()
			hands[index] = loadRig("GhostHand", Finds.texture, folder)
		end)
		table.insert(jobs, function()
			local figure = SurvivorFigure.build(Survivors.list[index].model, origin * CFrame.new(Intro.boat.crew[index].at), folder)
			assert(figure, `no figure {index}`)
			figures[index] = figure
		end)
	end
	for index, item in Intro.crash.drift do
		table.insert(jobs, function()
			drift[index] = loadRig(item.model, Finds.texture, folder)
		end)
	end
	local thread, waiting, failure = coroutine.running(), #jobs, nil :: string?
	for _, job in jobs do
		task.defer(function()
			local ok, err = (pcall :: any)(job)
			if not ok then
				failure = tostring(err)
			end
			waiting -= 1
			if waiting == 0 then
				task.spawn(thread)
			end
		end)
	end
	coroutine.yield()
	if failure then
		folder:Destroy()
		error(failure)
	end

	local you, yourHeight = copyOfPlayer(folder)
	local rain = rainOver(folder)
	local spray = sprayAt(folder)
	local lampGlow = tower.LampGlow.part
	lampGlow.Material = Enum.Material.Neon
	light(boat.BowGlow.part, Color3.fromRGB(255, 180, 90), 22, 0.8)
	if boat.SternGlow then
		light(boat.SternGlow.part, Color3.fromRGB(255, 170, 90), 16, 0.8)
	end
	local shipLight = Intro.ghostShip.light
	light(ship.BodyGlow.part, shipLight.color, shipLight.range, shipLight.brightness)
	for _, hand in hands do
		light(hand.HandGlow.part, shipLight.color, 14, Intro.hand.light)
	end
	bolt.Core.part.Color = Color3.fromRGB(205, 225, 255)

	-- The beam of the lighthouse sweeps round
	local from = Instance.new("Attachment")
	local to = Instance.new("Attachment")
	from.Parent = lampGlow
	to.Parent = lampGlow
	local beam = Instance.new("Beam")
	beam.Attachment0 = from
	beam.Attachment1 = to
	beam.Width0 = 3
	beam.Width1 = Intro.lighthouse.beamWidth
	beam.FaceCamera = true
	beam.LightInfluence = 0
	beam.LightEmission = 0.6
	beam.Color = ColorSequence.new(Color3.fromRGB(255, 226, 150))
	beam.Transparency = NumberSequence.new(0.35, 1)
	beam.Parent = lampGlow

	pose(tower, origin * CFrame.new(Intro.lighthouse.at))
	local restoreMood, setMood = moodSwitch()
	folder.Parent = workspace

	local boatConfig, crash, taken, handConfig = Intro.boat, Intro.crash, Intro.taken, Intro.hand
	local away = CFrame.new(Intro.place + Vector3.new(0, -300, 0))
	local soundsDone, flashesDone, thunderDone = 0, 0, 0
	local boomed = false

	-- Floats on the waves: height and slope measured at four points.
	local function floating(x: number, z: number, turn: number, long: number, wide: number, t: number): CFrame
		local facing = CFrame.new(x, 0, z) * CFrame.Angles(0, turn, 0)
		local function at(dx: number, dz: number): number
			local point = facing * Vector3.new(dx, 0, dz)
			return IntroSea.height(point.X, point.Z, t)
		end
		local front, back, right, left = at(0, -long / 2), at(0, long / 2), at(wide / 2, 0), at(-wide / 2, 0)
		return CFrame.new(0, (front + back + right + left) / 4, 0)
			* facing
			* CFrame.Angles(math.atan2(front - back, long), 0, math.atan2(right - left, wide) * 0.6)
	end

	local function shipFrame(t: number): CFrame
		local path = Intro.ghostShip.path
		local first = path[1]
		if t <= first.at then
			return CFrame.new(0, -300, 0)
		end
		for index = 1, #path - 1 do
			local a, b = path[index], path[index + 1]
			if t < b.at then
				local k = (t - a.at) / (b.at - a.at)
				if index == 1 or index == #path - 1 then
					k = if index == 1 then smooth(k) else k * k
				end
				local place = a.place:Lerp(b.place, k)
				local turn = if b.at - a.at < 0.1 then b.turn else a.turn + (b.turn - a.turn) * k
				return CFrame.new(place + Vector3.new(0, math.sin(t * 1.1) * 0.8, 0))
					* CFrame.Angles(0, math.rad(turn), 0)
					* CFrame.Angles(math.rad(math.sin(t * 0.9) * 2), 0, math.rad(math.sin(t * 0.7) * 3))
			end
		end
		return CFrame.new(path[#path].place) * CFrame.Angles(0, math.rad(path[#path].turn), 0)
	end

	local function update(t: number, dt: number)
		local broken = t >= crash.at + crash.black * 0.5
		local boatFrame = floating(0, 0, 0, boatConfig.length, boatConfig.width, t) * CFrame.new(0, -boatConfig.sink, 0)
		if t > crash.at and not broken then -- the blow
			boatFrame *= CFrame.new(-(t - crash.at) * 14, 0, 0) * CFrame.Angles(0, 0, (t - crash.at) * 1.6)
		end
		local eye = (origin:Inverse() * IntroStorm.camera(t)).Position
		sea.update(t, if broken
			then function(x: number, z: number): number? -- no wave right in front of your eyes
				local distance = Vector2.new(x - eye.X, z - eye.Z).Magnitude
				return if distance > Intro.sea.calmRange then nil else eye.Y - Intro.sea.eyeAbove + distance * Intro.sea.calmSlope
			end
			else function(x: number, z: number): number?
				if math.abs(x) > 9 or math.abs(z) > 17 then
					return nil
				end
				return (boatFrame * Vector3.new(x, boatConfig.sink + 0.1, z)).Y
			end)

		if not broken then
			pose(boat, origin * boatFrame)
		else
			local since = t - crash.at
			for _, name in { "Bow", "Stern" } do
				local half = if name == "Bow" then crash.bow else crash.stern
				local place = half.place
				local frame = floating(place.X, place.Z, 0, 10, 8, t) * CFrame.new(0, place.Y - half.sink * since, 0) * degrees(half.lean * math.min(1, 0.6 + since * 0.06))
				-- a half turns around its own middle
				local middle = CFrame.new(0, 1, if name == "Bow" then -7 else 7)
				for _, partName in { name, name .. "Glow" } do
					local piece = boat[partName]
					if piece then
						piece.part.CFrame = origin * frame * middle:Inverse() * piece.offset
					end
				end
			end
			-- the mast floats
			local mast = floating(-14, -9, 0.7, 14, 6, t) * CFrame.Angles(math.rad(-82), 0, 0) * CFrame.new(0, -12, 0)
			for name, piece in boat do
				if string.sub(name, 1, 4) == "Mast" then
					piece.part.CFrame = origin * mast * piece.offset
				end
			end
		end
		for index, item in crash.drift do
			local rig = drift[index]
			pose(rig, if broken then origin * floating(item.at.X, item.at.Z, math.rad(item.turn) + t * 0.05, 5, 4, t) * CFrame.new(0, -0.7, 0) else away)
		end

		local shipAt = shipFrame(t)
		pose(ship, origin * shipAt)
		if captain then
			pose(captain, origin * shipAt * CFrame.new(Intro.ghostShip.captain.at) * CFrame.Angles(0, math.sin(t * 1.3) * 0.12, math.sin(t * 1.7) * 0.03))
		end

		-- Everyone on board, then in the water, then in a hand
		local mouth = origin * Vector3.new(0, 6, -24)
		if you then
			local spot = boatConfig.you
			you:PivotTo(if broken then away else origin * boatFrame * CFrame.new(spot.at + Vector3.new(0, boatConfig.deck + yourHeight, 0)) * CFrame.Angles(0, math.rad(spot.turn), 0))
		end
		local shipMoved = shipAt.Position - shipFrame(handConfig.away).Position
		for index, person in taken do
			local figure = figures[index]
			local spot = boatConfig.crew[index]
			if not broken then
				local look = if t > Intro.ghostShip.path[1].at then origin * shipAt.Position else mouth
				figure.update(origin * boatFrame * CFrame.new(spot.at + Vector3.new(0, boatConfig.deck, 0)) * CFrame.Angles(0, math.rad(spot.turn), 0), dt, look, false)
				pose(hands[index], away)
				continue
			end
			local water = IntroSea.height(person.at.X, person.at.Z, t)
			local rise = smooth((t - person.from) / handConfig.rise)
			local palm = Vector3.new(person.at.X, water - 4 + (handConfig.height + 4 - water) * rise, person.at.Z)
			palm += Vector3.new(0, math.sin(t * 1.4 + index) * 0.5 * rise, 0)
			if t > handConfig.away then
				palm += Vector3.new(shipMoved.X, 0, shipMoved.Z)
			end
			local facing = CFrame.Angles(0, math.rad(80 + index * 9), 0)
			pose(hands[index], if t < person.from - 0.1 then away else origin * CFrame.new(palm - Vector3.new(0, handConfig.palm, 0)) * facing)
			local lying = CFrame.new(palm) * facing * CFrame.Angles(math.rad(-22 * rise), 0, 0)
			figure.update(origin * lying, dt, workspace.CurrentCamera.CFrame.Position, index == 1 and t > Intro.lines[#Intro.lines].at)
		end

		-- The lighthouse
		local burning = t < Intro.lighthouse.lightOut and not (t > Intro.lighthouse.lightOut - 0.7 and math.floor(t * 14) % 3 == 0)
		beam.Enabled = burning
		lampGlow.Color = if burning then Color3.fromRGB(255, 214, 120) else Color3.fromRGB(26, 28, 36)
		lampGlow.Material = if burning then Enum.Material.Neon else Enum.Material.SmoothPlastic
		local sweep = math.sin(t * Intro.lighthouse.sweep) * 0.9
		to.WorldPosition = lampGlow.Position + Vector3.new(math.sin(sweep), -0.06, math.cos(sweep)) * Intro.lighthouse.beamLength

		-- Lightning
		local flash = 0
		pose(bolt, away)
		for index, at in Intro.flashes do
			local since = t - at
			if since >= 0 and since < Intro.flashTime then
				flash = (1 - since / Intro.flashTime) * (if math.floor(since * 24) % 3 == 1 then 0.35 else 1)
				pose(bolt, origin * CFrame.new(Intro.bolts[index]) * CFrame.Angles(0, index * 1.7, 0))
			end
			if since >= 0 and index > flashesDone then
				flashesDone = index
			end
			if since >= Intro.thunderDelay and index > thunderDone then
				thunderDone = index
				SoundPlayer.play("Thunder")
			end
		end
		setMood(smooth((t - Intro.ghostShip.mistFrom) / Intro.ghostShip.mistTime), flash)

		if t >= crash.at and not boomed then
			boomed = true
			spray:Emit(if Graphics.isLight() then 70 else 200)
		end
		while soundsDone < #Intro.sounds and t >= Intro.sounds[soundsDone + 1].at do
			soundsDone += 1
			SoundPlayer.play(Intro.sounds[soundsDone].name)
		end
		rain.CFrame = CFrame.new(workspace.CurrentCamera.CFrame.Position + Vector3.new(8, Intro.rain.height, 0))
	end

	return {
		update = update,
		destroy = function()
			restoreMood()
			folder:Destroy()
		end,
	}
end

-- The camera at time t.
function IntroStorm.camera(t: number): (CFrame, number)
	local shots = Intro.shots
	local index = 1
	while shots[index + 1] and t >= shots[index + 1].start do
		index += 1
	end
	local shot = shots[index]
	local stop = if shots[index + 1] then shots[index + 1].start else Intro.stormEnd
	local k = smooth((t - shot.start) / (stop - shot.start))
	local eye = shot.eye[1]:Lerp(shot.eye[2], k)
	local look = shot.look[1]:Lerp(shot.look[2], k)
	local roll = math.sin(t * 0.9) * 0.02
	if shot.afloat then
		eye += Vector3.new(0, IntroSea.height(eye.X, eye.Z, t) * 0.5, 0)
		roll = math.sin(t * 1.1) * 0.07
	end
	local since = t - Intro.crash.at
	if since > -0.1 and since < 1 then
		local shake = 1 - math.abs(since)
		eye += Vector3.new(math.noise(t * 22, 1), math.noise(t * 22, 2), math.noise(t * 22, 3)) * shake * 2.4
	end
	return origin * CFrame.lookAt(eye, look) * CFrame.Angles(0, 0, roll), shot.fov
end

return IntroStorm
