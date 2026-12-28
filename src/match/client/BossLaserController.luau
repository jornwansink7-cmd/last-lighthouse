--!strict
-- Draws the sweeping attacks of bosses (this client only). The server (BossAttacks.Laser) puts a folder
-- "BossLaser" with attributes in the workspace: first a warning (a red line where it starts, a thin line
-- that shows which way it goes, a ball that charges at the eyes), then one of three looks:
--   Beam   a bright beam with squares racing along it and sparks where it hits
--   Spray  a stream of cubes: fire, frost, water, poison, ink
--   Swing  a blade or arm low over the ground, with fading copies behind it
-- Voxel models (MeshFx, set DefenseM; which one: attribute Model or Config/BlockFx.looks) take the place of
-- the cubes once they are imported.
-- In all three the burning strip on the ground is exactly where it hurts. Sizes in Config/BossFx.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BossFx = require(ReplicatedStorage.Shared.Config.BossFx)
local Bosses = require(ReplicatedStorage.Shared.Config.Bosses)
local LaserPath = require(ReplicatedStorage.Shared.LaserPath)
local MeshFx = require(script.Parent.MeshFx)

local BossLaserController = {}

local WHITE = Color3.new(1, 1, 1)
local UP = Vector3.yAxis
local HIDDEN = CFrame.new(0, -500, 0)

local function cube(parent: Instance, name: string, size: Vector3, color: Color3, transparency: number): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Transparency = transparency
	part.Size = size
	part.CFrame = HIDDEN
	part.Parent = parent
	return part
end

local function cubes(parent: Instance, name: string, count: number, color: Color3, other: Color3, transparency: number): { Part }
	local list = {}
	for n = 1, count do
		table.insert(list, cube(parent, name, Vector3.one, if n % 3 == 0 then other else color, transparency))
	end
	return list
end

-- A fixed pseudo-random number 0..1 for a cube, so that it keeps its own path.
local function noise(n: number): number
	return (math.sin(n * 127.1) * 43758.5453) % 1
end

local function between(part: Part, from: Vector3, to: Vector3, width: number, height: number)
	local length = (to - from).Magnitude
	if length < 0.05 then
		part.CFrame = HIDDEN
		return
	end
	part.Size = Vector3.new(width, height, length)
	part.CFrame = CFrame.lookAt((from + to) / 2, to)
end

local function play(folder: Instance)
	local function get(name: string): any
		return folder:GetAttribute(name)
	end
	local feet: Vector3, eyesAtRest: Vector3, aim: Vector3 = get("Feet"), get("Eyes"), get("Aim")
	local startAt: number, windup: number, sweepTime: number = get("StartAt"), get("Windup"), get("SweepTime")
	local sweep: number, length: number, width: number = get("Sweep"), get("Length"), get("Width")
	local color: Color3, style: string = get("Color"), get("Style")
	if not (feet and eyesAtRest and aim and startAt) then
		return
	end
	local bossValue = folder:FindFirstChild("Boss") :: ObjectValue?
	local swing = style == "Swing"
	local look = BossFx.models
	local modelId = MeshFx.look(if swing then "swing" elseif style == "Spray" then "spray" else "beam", get("Model"))
	local models: { MeshFx.Piece } = {}
	local function takeAll(id: string?, count: number, tint: Color3?): { MeshFx.Piece }?
		local list = MeshFx.takeMany(id, count, tint)
		if list then
			table.move(list, 1, #list, #models + 1, models)
		end
		return list
	end
	local light = color:Lerp(WHITE, 0.55)
	local params = LaserPath.params()
	local line = BossFx.line

	local model = Instance.new("Model")
	model.Name = "BossLaserFx"
	model.Parent = workspace

	local function eyes(): Vector3
		local boss = bossValue and bossValue.Value
		local part = boss and boss:FindFirstChild("Eyes")
		return if part and part:IsA("BasePart") then part.Position else eyesAtRest
	end
	local function groundY(point: Vector3): number
		local hit = workspace:Raycast(Vector3.new(point.X, feet.Y + line.look, point.Z), Vector3.new(0, -line.look - 40, 0), params)
		return if hit then hit.Position.Y else point.Y
	end
	local pieces = math.ceil(length / line.step)
	-- Lays a strip from the boss to `finish`, piece by piece over the ground. Returns the points.
	local function lay(strip: { Part }, finish: Vector3, stripWidth: number): { Vector3 }
		local flat = Vector3.new(finish.X, feet.Y, finish.Z)
		local points = {}
		for n = 0, pieces do
			local point = feet:Lerp(flat, n / pieces)
			table.insert(points, Vector3.new(point.X, groundY(point) + line.height / 2, point.Z))
		end
		for n, part in strip do
			between(part, points[n], points[n + 1], stripWidth, line.height)
		end
		return points
	end
	local function strip(name: string, stripColor: Color3, transparency: number): { Part }
		local list = {}
		for _ = 1, pieces do
			table.insert(list, cube(model, name, Vector3.one, stripColor, transparency))
		end
		return list
	end
	local function hide(list: { Part })
		for _, part in list do
			part.CFrame = HIDDEN
		end
	end
	local function finishAt(progress: number): Vector3
		local direction = LaserPath.direction(aim, sweep * (progress - 0.5))
		return LaserPath.finish(feet, eyesAtRest, direction, length, swing, params)
	end

	-- The warning.
	local warning = strip("Warning", Bosses.markerColor, line.warningTransparency)
	lay(warning, finishAt(0), width * 2)
	local preview = strip("Preview", Bosses.markerColor, 0.35)
	local charge = BossFx.charge
	local stars = takeAll("FxStar", 2, color)
	local chargers = takeAll("FxSplash", charge.cubes, color)
	local ball = { cube(model, "Charge", Vector3.one, color, 0.25), cube(model, "Charge", Vector3.one, light, 0) }
	local pulled = cubes(model, "Pulled", charge.cubes, color, light, 0.1)
	local glow = Instance.new("PointLight")
	glow.Color = color
	glow.Range = 18
	glow.Brightness = 0
	glow.Parent = ball[2]

	local function drawWarning(t: number) -- 0..1
		local origin = eyes()
		if t < 0.999 then
			lay(preview, finishAt(t), line.previewWidth)
		end
		for _, part in warning do
			part.Transparency = line.warningTransparency + 0.2 * math.sin(t * windup * 14)
		end
		local spin = t * windup * charge.spin
		if stars then
			MeshFx.place(stars[1], CFrame.new(origin) * CFrame.Angles(spin, spin * 0.7, 0), Vector3.one * math.max(0.05, look.charge * t), 0, true)
		end
		ball[1].Size = Vector3.one * (if stars then 0.05 else charge.size * t)
		ball[1].CFrame = CFrame.new(origin) * CFrame.Angles(spin, spin * 0.7, 0)
		ball[2].Size = Vector3.one * (if stars then 0.05 else charge.size * 0.6 * t)
		ball[2].CFrame = CFrame.new(origin) * CFrame.Angles(-spin, 0, spin)
		glow.Brightness = 1.5 * t
		for n, part in pulled do
			local age = (t * windup * 1.4 + noise(n)) % 1
			local out = CFrame.Angles(0, noise(n + 20) * math.pi * 2, 0) * CFrame.Angles(noise(n + 40) * math.pi * 2, 0, 0)
			local frame = CFrame.new(origin + out.LookVector * charge.distance * (1 - age)) * CFrame.Angles(spin * 2, n, 0)
			if chargers then
				MeshFx.place(chargers[n], frame, Vector3.one * (0.25 + 0.35 * age), 0, true)
			else
				part.Size = Vector3.one * (0.25 + 0.35 * age)
				part.CFrame = frame
			end
		end
	end

	-- The attack itself.
	local active = false
	local current: { Part } = {}
	local flames: { Part } = {}
	local fires: { MeshFx.Piece }? = nil
	local trails: { { parts: { Part }, born: number } } = {}
	local lastTrail = 0
	local draw: (origin: Vector3, finish: Vector3, t: number, direction: Vector3) -> ()

	local function makeBeam()
		local config = BossFx.beam
		local beam = takeAll(modelId, math.ceil((length + 25) / look.beamPiece), color)
		local drops = takeAll("FxSplash", config.sparks, color)
		if beam and drops and stars then
			local flicker = look.flicker[modelId :: string]
			draw = function(origin, finish, t)
				local total = math.max((finish - origin).Magnitude, 0.5)
				local along = CFrame.lookAt(origin, finish)
				local count = math.clamp(math.round(total / look.beamPiece), 1, #beam)
				local one = total / count
				for n, piece in beam do
					if n > count then
						MeshFx.hide(piece)
						continue
					end
					local roll = if flicker then math.floor(noise(n + math.floor(t * flicker)) * 4) * math.pi / 2 else t * look.beamSpin
					MeshFx.place(piece, along * CFrame.new(0, 0, -(n - 0.5) * one) * CFrame.Angles(0, 0, roll), Vector3.new(1, 1, one / look.beamPiece), 0, true)
				end
				local pulse = look.beamEnd * (1 + 0.15 * math.sin(t * 45))
				MeshFx.place(stars[1], CFrame.new(origin) * CFrame.Angles(t * 7, t * 5, 0), Vector3.one * pulse, 0, true)
				MeshFx.place(stars[2], CFrame.new(finish) * CFrame.Angles(t * 6, 0, t * 8), Vector3.one * pulse, 0, true)
				for n, drop in drops do
					local clock = t / config.sparkTime + noise(n)
					local seconds = (clock % 1) * config.sparkTime
					local seed = n + math.floor(clock) * 31
					local around = noise(seed) * math.pi * 2
					local out = Vector3.new(math.cos(around), 0.6 + noise(seed + 7), math.sin(around)) * config.sparkSpeed * (0.4 + noise(seed + 3) * 0.6)
					MeshFx.place(drop, CFrame.new(finish + out * seconds - UP * 40 * seconds * seconds) * CFrame.Angles(seed, t * 9, 0), Vector3.one * 0.6 * (1 - clock % 1 * 0.8), 0, true)
				end
			end
			return
		end
		local core = cube(model, "Core", Vector3.one, WHITE, 0)
		local shell = cube(model, "Shell", Vector3.one, color, 0.45)
		local rings = cubes(model, "Ring", config.rings, color, light, 0.25)
		local muzzle = cubes(model, "Muzzle", 3, color, light, 0.2)
		local sparks = cubes(model, "Spark", config.sparks, light, color, 0)
		local birth: { Vector3 } = {}
		local round: { number } = {}
		draw = function(origin, finish, t)
			local pulse = 1 + 0.15 * math.sin(t * 45)
			between(core, origin, finish, config.core, config.core)
			between(shell, origin, finish, config.shell * pulse, config.shell * pulse)
			shell.CFrame *= CFrame.Angles(0, 0, t * 6)
			local total = (finish - origin).Magnitude
			local along = if total > 0.1 then CFrame.lookAt(origin, finish) else CFrame.new(origin)
			for n, part in rings do
				local at = ((n / config.rings) * total + t * config.ringSpeed) % math.max(total, 1)
				local size = config.ringSize * (if n % 2 == 0 then 1 else 0.75)
				part.Size = Vector3.new(size, size, 0.5)
				part.CFrame = along * CFrame.new(0, 0, -at) * CFrame.Angles(0, 0, t * 5 + n)
			end
			for n, part in muzzle do
				part.Size = Vector3.one * config.muzzle * (1 - n * 0.18) * pulse
				part.CFrame = CFrame.new(origin) * CFrame.Angles(t * 7 + n, t * 5 * (if n == 2 then -1 else 1), n)
			end
			for n, part in sparks do
				local clock = t / config.sparkTime + noise(n)
				local turn, age = math.floor(clock), clock % 1
				if round[n] ~= turn then
					round[n] = turn
					birth[n] = finish
				end
				local seed = n + turn * 31
				local around = noise(seed) * math.pi * 2
				local seconds = age * config.sparkTime
				local out = Vector3.new(math.cos(around), 0.6 + noise(seed + 7), math.sin(around)) * config.sparkSpeed * (0.4 + noise(seed + 3) * 0.6)
				part.Size = Vector3.one * 0.9 * (1 - age * 0.8)
				part.CFrame = CFrame.new(birth[n] + out * seconds - UP * 40 * seconds * seconds) * CFrame.Angles(seed, t * 9, 0)
			end
		end
	end

	local function makeSpray()
		local config = BossFx.spray
		local meshes = takeAll(modelId, look.drops)
		local drops = if meshes then {} else cubes(model, "Drop", config.cubes, color, light, 0.2)
		local count = if meshes then look.drops else config.cubes
		draw = function(origin, finish, t, direction)
			local side = direction:Cross(UP)
			for n = 1, count do
				local age = (n / count + t * config.speed) % 1
				local wide = config.wobble * age
				local point = origin:Lerp(finish, age) + UP * math.sin(age * math.pi) * config.arc
				point += side * math.sin(n * 2.4 + t * 6) * wide + UP * math.cos(n * 1.7 + t * 5) * wide * 0.6
				local size = (config.from + (config.to - config.from) * age) * (0.55 + 0.45 * noise(n))
				local frame = CFrame.new(point) * CFrame.Angles(t * 5 + n, n * 2, t * 4)
				if meshes then
					MeshFx.place(meshes[n], frame, Vector3.one * size * look.dropSize, 0.3 * age, true)
				else
					local part = drops[n]
					part.Size = Vector3.one * size
					part.Transparency = 0.1 + 0.45 * age
					part.CFrame = frame
				end
			end
		end
	end

	local function makeSwing()
		local config = BossFx.swing
		local drawn = if modelId then look.swings[modelId] else nil
		local arms = if drawn then takeAll(modelId, look.swingTrails + 1) else nil
		if arms and drawn then
			draw = function(_, finish, t, direction)
				local reach = Vector3.new(finish.X - feet.X, 0, finish.Z - feet.Z).Magnitude
				local turned = t / sweepTime * math.abs(sweep)
				for n, arm in arms do
					local back = math.min(math.rad(config.trailAngle) * (n - 1), turned)
					local way = LaserPath.direction(direction, if sweep > 0 then -back else back)
					local base = CFrame.lookAt(feet + UP * config.height, feet + UP * config.height + way)
					MeshFx.place(arm, base, Vector3.new(1, 1, reach / drawn), if n == 1 then 0 else 0.45 + 0.5 * (n - 1) / #arms, true)
				end
			end
			return
		end
		local blades = {}
		for copy = 0, config.trails do
			local fade = copy / (config.trails + 1)
			local blade = {}
			for _ = 1, config.blocks do
				table.insert(blade, cube(model, "Blade", Vector3.one, if copy == 0 then light else color, if copy == 0 then 0 else 0.35 + 0.6 * fade))
			end
			table.insert(blades, { parts = blade, tip = cube(model, "Tip", Vector3.one, color, 0.05 + 0.9 * fade), turn = math.rad(config.trailAngle) * copy })
		end
		draw = function(_, finish, t, direction)
			local reach = Vector3.new(finish.X - feet.X, 0, finish.Z - feet.Z).Magnitude
			local turned = t / sweepTime * math.abs(sweep)
			local one = (reach - config.start) / config.blocks
			for _, blade in blades do
				local back = math.min(blade.turn, turned)
				local way = LaserPath.direction(direction, if sweep > 0 then -back else back)
				local base = CFrame.lookAt(feet + UP * config.height, feet + UP * config.height + way)
				for n, part in blade.parts do
					local size = config.from + (config.to - config.from) * n / config.blocks
					part.Size = Vector3.new(size * 0.5, size, one)
					part.CFrame = base * CFrame.new(0, 0, -(config.start + (n - 0.5) * one))
				end
				blade.tip.Size = Vector3.one * math.max(width * config.tip, 1)
				blade.tip.CFrame = base * CFrame.new(0, 0, -reach) * CFrame.Angles(t * 6, 0, math.rad(45))
			end
		end
	end

	local function begin()
		active = true
		hide(warning)
		hide(preview)
		hide(ball)
		for _, piece in models do
			MeshFx.hide(piece)
		end
		fires = takeAll("FxFlame", line.flames, color)
		hide(pulled)
		glow.Brightness = 0
		current = strip("Strip", color, 0.25)
		flames = cubes(model, "Flame", line.flames, light, color, 0.15)
		for _ = 1, line.trails do
			table.insert(trails, { parts = strip("Trail", color, 1), born = -1 })
		end
		if swing then
			makeSwing()
		elseif style == "Spray" then
			makeSpray()
		else
			makeBeam()
		end
	end

	local function drawAttack(t: number)
		local progress = math.min(t / sweepTime, 1)
		local finish = finishAt(progress)
		local points = lay(current, finish, width)
		if t - lastTrail >= line.trailTime / line.trails then
			lastTrail = t
			local oldest = table.remove(trails, 1)
			if oldest then
				oldest.born = t
				for n, part in oldest.parts do
					part.Size, part.CFrame = current[n].Size, current[n].CFrame
				end
				table.insert(trails, oldest)
			end
		end
		for _, trail in trails do
			local age = (t - trail.born) / line.trailTime
			for _, part in trail.parts do
				part.Transparency = if trail.born < 0 then 1 else math.min(0.7 + 0.3 * age, 1)
			end
		end
		for n, part in flames do
			local age = (t * 2.2 + noise(n + 60)) % 1
			local at = (n - 0.5) / line.flames * pieces
			local index = math.clamp(math.floor(at) + 1, 1, pieces)
			local point = points[index]:Lerp(points[index + 1], at % 1)
			local spot = CFrame.new(point + UP * age * line.flameHeight + Vector3.new(noise(n) - 0.5, 0, noise(n + 5) - 0.5) * width)
			if fires then
				MeshFx.place(fires[n], spot * CFrame.Angles(0, n + t * 2, 0), Vector3.one * (1.1 - 0.8 * age))
			else
				part.Size = Vector3.one * (1.1 - 0.8 * age)
				part.CFrame = spot * CFrame.Angles(t * 4, n, 0)
			end
		end
		draw(eyes(), finish, t, LaserPath.direction(aim, sweep * (progress - 0.5)))
	end

	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local t = workspace:GetServerTimeNow() - startAt
		if not folder.Parent or t > sweepTime then
			connection:Disconnect()
			model:Destroy()
			MeshFx.releaseAll(models)
			return
		end
		if t < 0 then
			drawWarning(math.clamp(1 + t / windup, 0, 1))
			return
		end
		if not active then
			begin()
		end
		drawAttack(t)
	end)
end

function BossLaserController:Start()
	workspace.ChildAdded:Connect(function(child: Instance)
		if child.Name == "BossLaser" and child:IsA("Folder") then
			play(child)
		end
	end)
end

return BossLaserController
