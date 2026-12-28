--!strict
-- How enemies arrive in Defense.
--   * Rides (Config/Arrivals, per map): the metro, a boulder, a ufo, an ice block, an air bubble. A ride
--     is a folder with attributes in the workspace that the clients draw (defense/client/
--     ArrivalController); this module picks the landing spots and moves the passengers. Until its turn a
--     passenger waits out of sight under the ground.
--   * Climbing up out of the ground (or lava, sand, dust) with a splash: the boss, the holes of a map and
--     maps without a ride.
-- Per map in Map.EnemySpawns: NumberValue RiseChance (at the points in Map.EnemySpawns.Front), Color3Value
-- RiseColor (the splash). The other values are in Config/Enemies.arrival. Maps without these values:
-- everyone just walks.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArrivalUtil = require(ReplicatedStorage.Shared.ArrivalUtil)
local Arrivals = require(ReplicatedStorage.Shared.Config.Arrivals)
local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)
local VoxelMaterials = require(ReplicatedStorage.Shared.Config.VoxelMaterials)
local BlockFx = require(script.Parent.BlockFx)
local EnemyAI = require(script.Parent.EnemyAI)

type Rise = {
	from: Vector3, -- the surface it comes up through
	to: Vector3, -- where it stands in the end
	depth: number,
	color: Color3,
	time: number,
	over: boolean, -- pulls itself over the edge
}

-- Someone in a ride: visible from `start`, on its own feet after `duration`. `path` gives the place of
-- its feet and its pose at 0..1.
type Passenger = {
	start: number,
	duration: number,
	path: (t: number, now: number) -> (Vector3, CFrame?),
	land: Vector3,
}

-- A ride that others can still join (metro, ufo).
type Ride = {
	folder: Folder,
	startAt: number,
	arriveAt: number,
	closeAt: number, -- nobody gets on any more
	leaveAt: number,
	center: Vector3,
	count: number,
	big: number,
	last: number, -- when the last passenger so far is off
}

local EnemyArrival = {}

local SETTINGS = Enemies.arrival
local INWARDS = Vector3.new(0, 0, -1) -- the front lies on the +Z side of every Defense map
local riseChance = 0
local riseColor = Color3.fromRGB(200, 220, 255)
local mapFolder: Instance? = nil
local random = Random.new()
local arrival: Arrivals.Arrival? = nil
local rides: { Ride } = {}
local folders: { Folder } = {} -- of every ride that is still in the world
local landings: { Vector3 } = {} -- the last few
local clearParams = RaycastParams.new()
clearParams.FilterType = Enum.RaycastFilterType.Include
clearParams.RespectCanCollide = true

local function numberIn(folder: Instance, name: string): number
	local value = folder:FindFirstChild(name)
	return if value and value:IsA("NumberValue") then value.Value else 0
end

-- Reads the values of this map (Map.EnemySpawns).
function EnemyArrival.setMap(map: Instance, spawns: Instance)
	mapFolder = map
	riseChance = numberIn(spawns, "RiseChance")
	local color = spawns:FindFirstChild("RiseColor")
	if color and color:IsA("Color3Value") then
		riseColor = color.Value
	end
	local mapId = map:GetAttribute("MapId")
	arrival = if typeof(mapId) == "string" then Arrivals.maps[mapId] else nil
	clearParams.FilterDescendantsInstances = { map }
end

local function splash(position: Vector3, color: Color3?)
	local part = Instance.new("Part")
	part.Name = "ArrivalSplash"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.new(1, 1, 1)
	part.Position = position
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = VoxelMaterials.particle
	emitter.Color = ColorSequence.new(color or riseColor)
	emitter.LightEmission = 0.3
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0.15) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	emitter.Lifetime = NumberRange.new(0.5, 1)
	emitter.Speed = NumberRange.new(6, 12)
	emitter.SpreadAngle = Vector2.new(35, 35)
	emitter.Acceleration = Vector3.new(0, -30, 0)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Rate = SETTINGS.bubbleRate
	emitter.Parent = part
	part.Parent = mapFolder or workspace
	emitter:Emit(SETTINGS.splashParticles)
	task.delay(SETTINGS.bubbleTime, function()
		emitter.Enabled = false
	end)
	task.delay(SETTINGS.bubbleTime + 1.2, function()
		part:Destroy()
	end)
end

-- Lets a new enemy climb up out of the water, the sand or a hole at its feet (Map.EnemySpawns.Holes:
-- manholes, lava cracks, ice holes, graves) with a splash of `color`. It ends a bit further on, in the direction it looks.
function EnemyArrival.rise(enemy: EnemyAI.Enemy, color: Color3)
	local surface = enemy.feet
	local out = surface + enemy.facing * SETTINGS.climbOut
	local ground = EnemyAI.groundAt(out)
	if not ground or math.abs(ground.Y - surface.Y) > Enemies.climbStep then
		ground = surface -- a wall or a drop in front: straight up
	end
	local depth = math.max(SETTINGS.riseDepth, enemy.config.size.Y)
	enemy.state.rise = { from = surface, to = ground, depth = depth, color = color, time = 0, over = false } :: Rise
	enemy.feet = surface - Vector3.new(0, depth, 0)
	EnemyAI.setClimbing(enemy, true)
	splash(surface, color)
end

-- Story: a group that appears in water or on soft ground comes up out of it; on a floor it just stands there.
function EnemyArrival.riseFromGround(enemy: EnemyAI.Enemy)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace:FindFirstChild("Map") or workspace.Terrain }
	local result = workspace:Raycast(enemy.feet + Vector3.new(0, 1, 0), Vector3.new(0, -3, 0), params)
	if result and table.find(SETTINGS.softGround, result.Material) then
		EnemyArrival.rise(enemy, (result.Instance :: BasePart).Color)
	end
end

-- Called once for a new enemy that spawned at the front edge of the field.
function EnemyArrival.begin(enemy: EnemyAI.Enemy)
	enemy.facing = INWARDS
	if riseChance > 0 then
		EnemyArrival.rise(enemy, riseColor)
	end
end

local smooth = ArrivalUtil.smooth

-- The ground at (x, z) when nothing stands within `radius`.
local function clearGround(x: number, z: number, radius: number): Vector3?
	local middle: Vector3? = nil
	for _, offset in { Vector3.zero, Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
		local result = workspace:Raycast(Vector3.new(x, 26, z) + offset * radius, Vector3.new(0, -36, 0), clearParams)
		if not result or (middle and math.abs(result.Position.Y - middle.Y) > Arrivals.clearStep) or result.Position.Y > 3 then
			return nil
		end
		middle = middle or result.Position
	end
	return middle
end

local function pickLanding(zones: { Arrivals.Zone }, radius: number): Vector3?
	for try = 1, Arrivals.tries do
		local zone = zones[random:NextInteger(1, #zones)]
		local spot = clearGround(random:NextNumber(zone.x0, zone.x1), random:NextNumber(zone.z0, zone.z1), radius)
		if spot then
			local free = true
			for _, other in landings do
				free = free and (try > Arrivals.tries / 2 or (other - spot).Magnitude > Arrivals.spacing + radius)
			end
			if free then
				table.insert(landings, spot)
				if #landings > Arrivals.remember then
					table.remove(landings, 1)
				end
				return spot
			end
		end
	end
	return nil
end

local function newRide(kind: string, attributes: { [string]: any }): Folder
	local folder = Instance.new("Folder")
	folder.Name = "Arrival"
	folder:SetAttribute("Kind", kind)
	for name, value in attributes do
		folder:SetAttribute(name, value)
	end
	CollectionService:AddTag(folder, Arrivals.tag)
	table.insert(folders, folder)
	return folder
end

-- Puts the folder in the world and takes it out again at server time `endAt`.
local function show(folder: Folder, endAt: number)
	folder.Parent = workspace
	task.delay(endAt - workspace:GetServerTimeNow(), function()
		local index = table.find(folders, folder)
		if index then
			table.remove(folders, index)
		end
		folder:Destroy()
	end)
end

local function board(enemy: EnemyAI.Enemy, passenger: Passenger)
	enemy.state.passenger = passenger
	enemy.feet = passenger.land - Vector3.new(0, Arrivals.hiddenDepth, 0)
end

-- How many times bigger than an ordinary enemy.
local function scaleOf(enemy: EnemyAI.Enemy): number
	return math.max(1, enemy.config.size.Y / Arrivals.bodyHeight, enemy.config.size.X / Arrivals.bodyWidth)
end

local ride: { [string]: (enemy: EnemyAI.Enemy, config: Arrivals.Arrival, now: number) -> boolean } = {}

-- The train of this moment, or the next one: there is only one track.
local function currentTrain(now: number): Ride
	local metro = Arrivals.Metro
	local last = rides[#rides]
	if last and now < last.closeAt and last.count < metro.capacity then
		return last
	end
	local startAt = if last then math.max(now, last.leaveAt + metro.leave + 0.3) else now
	local arriveAt = startAt + metro.approach
	local folder = newRide("Metro", { StartAt = startAt, ArriveAt = arriveAt })
	local new: Ride = {
		folder = folder,
		startAt = startAt,
		arriveAt = arriveAt,
		closeAt = arriveAt + metro.board,
		leaveAt = arriveAt + metro.board + metro.minStay, -- at the latest, until it is known
		center = Vector3.zero,
		count = 0,
		big = 0,
		last = arriveAt + metro.minStay,
	}
	rides = { new }
	folder.Parent = workspace
	task.spawn(function()
		repeat
			task.wait(0.2)
			now = workspace:GetServerTimeNow()
		until not folder.Parent or now >= new.closeAt or new.count >= metro.capacity
		if folder.Parent then
			new.closeAt = now
			new.leaveAt = math.max(now, new.last) + metro.doorTime + 0.4
			folder:SetAttribute("LeaveAt", new.leaveAt)
			show(folder, new.leaveAt + metro.leave + 0.5)
		end
	end)
	return new
end

function ride.Metro(enemy: EnemyAI.Enemy, config: Arrivals.Arrival, now: number): boolean
	local metro = Arrivals.Metro
	local train = currentTrain(now)
	local big = scaleOf(enemy) > 1.4
	local seats: { number } = {}
	if big then
		seats = metro.roofSeats
	else
		for _, car in metro.cars do
			for _, door in metro.doors do
				table.insert(seats, car + door)
			end
		end
	end
	local n = if big then train.big else train.count - train.big
	local x = seats[(if big then n else n * 5) % #seats + 1]
	local zone = config.zones[1]
	local land: Vector3? = nil
	for try = 1, Arrivals.tries do
		land = clearGround(x + random:NextNumber(-try, try), random:NextNumber(zone.z0 + 6, zone.z1), Arrivals.clearRadius / 2)
		if land then
			break
		end
	end
	if not land then
		return false
	end
	local spot = land :: Vector3
	train.count += 1
	enemy.facing = INWARDS
	local street = Vector3.new(x, spot.Y, metro.trackZ - 9)
	local walkTime = (spot - street).Magnitude / metro.walk
	local floorY = metro.trackY + (if big then metro.roof else metro.floor)
	local passenger: Passenger
	if big then
		-- On the roof: it rides along from the tunnel and jumps off.
		train.big += 1
		local jumpAt = train.arriveAt + metro.doorDelay + n * 0.5
		local start = math.max(now, train.startAt)
		-- first moment this part of the train is out of the tunnel
		while ArrivalUtil.trainX(start, train.startAt, train.arriveAt) + x > metro.tunnelX - 16 do
			start += 0.05
		end
		jumpAt = math.max(jumpAt, now + 0.3)
		local finish = jumpAt + metro.jump * 2 + walkTime
		passenger = {
			start = start,
			duration = finish - start,
			land = spot,
			path = function(_, time)
				if time < jumpAt then
					return Vector3.new(ArrivalUtil.trainX(time, train.startAt, train.arriveAt) + x, floorY, metro.trackZ), nil
				end
				local jump = math.min((time - jumpAt) / (metro.jump * 2), 1)
				if jump < 1 then
					return Vector3.new(x, floorY + (spot.Y - floorY) * jump ^ 2 + math.sin(jump * math.pi) * 3, metro.trackZ + (street.Z - metro.trackZ) * jump), nil
				end
				return street:Lerp(spot, math.clamp((time - jumpAt - metro.jump * 2) / walkTime, 0, 1)), nil
			end,
		}
		train.last = math.max(train.last, jumpAt + metro.jump * 2)
	else
		local start = math.max(train.arriveAt + metro.doorDelay + metro.doorTime + math.floor(n / 2) * metro.exitGap, now + 0.1)
		local inside = Vector3.new(x, floorY, metro.trackZ)
		local door = Vector3.new(x, floorY, metro.trackZ - 4.5)
		local stepTime = 4.5 / metro.walk
		passenger = {
			start = start,
			duration = stepTime + metro.jump + walkTime,
			land = spot,
			path = function(_, time)
				local past = time - start
				if past < stepTime then
					return inside:Lerp(door, past / stepTime), nil
				elseif past < stepTime + metro.jump then
					local jump = (past - stepTime) / metro.jump
					local flat = door:Lerp(street, jump)
					return Vector3.new(flat.X, floorY + (spot.Y - floorY) * jump ^ 2, flat.Z), nil
				end
				return street:Lerp(spot, math.min((past - stepTime - metro.jump) / walkTime, 1)), nil
			end,
		}
		train.last = math.max(train.last, start + stepTime)
	end
	board(enemy, passenger)
	return true
end

function ride.Boulder(enemy: EnemyAI.Enemy, config: Arrivals.Arrival, now: number): boolean
	local boulder = Arrivals.Boulder
	local scale = scaleOf(enemy)
	local land = pickLanding(config.zones, Arrivals.clearRadius)
	if not land then
		return false
	end
	local spot = land
	local arriveAt = now + boulder.fall
	local from = spot + boulder.from + Vector3.new(random:NextNumber(-1, 1) * boulder.sideways, 0, 0)
	show(newRide("Boulder", { StartAt = now, ArriveAt = arriveAt, Center = spot, From = from, Scale = scale, Color = config.color }), arriveAt + boulder.pieceTime + 0.5)
	local warning = BlockFx.disc(spot, 4 * scale, config.color, 0.4)
	task.delay(boulder.fall, function()
		warning:Destroy()
		BlockFx.smoke(spot + Vector3.new(0, 2, 0), Color3.fromRGB(110, 98, 94))
	end)
	board(enemy, {
		start = arriveAt,
		duration = boulder.stand,
		land = spot,
		path = function(t)
			local up = smooth(t)
			return spot - Vector3.new(0, (1 - up) * 1.6 * scale, 0), CFrame.Angles(-math.rad(50) * (1 - up), 0, 0)
		end,
	})
	return true
end

local function currentUfo(config: Arrivals.Arrival, now: number): Ride?
	local ufo = Arrivals.Ufo
	for n = #rides, 1, -1 do
		local one = rides[n]
		if now > one.leaveAt + ufo.leave then
			table.remove(rides, n)
		elseif now < one.closeAt and one.count < ufo.capacity then
			return one
		end
	end
	local spot = if #rides < ufo.most then pickLanding(config.zones, ufo.around + 2) else nil
	if not spot then
		return nil
	end
	local arriveAt = now + ufo.approach
	local from = spot + ufo.from + Vector3.new(random:NextNumber(-80, 80), 0, 0)
	local folder = newRide("Ufo", { StartAt = now, ArriveAt = arriveAt, Center = spot, From = from, Color = config.color })
	local new: Ride = {
		folder = folder,
		startAt = now,
		arriveAt = arriveAt,
		closeAt = arriveAt + ufo.board,
		leaveAt = math.huge,
		center = spot,
		count = 0,
		big = 0,
		last = arriveAt + 1,
	}
	table.insert(rides, new)
	folder.Parent = workspace
	task.spawn(function()
		repeat
			task.wait(0.2)
			now = workspace:GetServerTimeNow()
		until not folder.Parent or now >= new.closeAt or new.count >= ufo.capacity
		if folder.Parent then
			new.closeAt = now
			new.leaveAt = math.max(now, new.last) + 0.3
			folder:SetAttribute("LeaveAt", new.leaveAt)
			show(folder, new.leaveAt + ufo.leave + 0.3)
		end
	end)
	return new
end

function ride.Ufo(enemy: EnemyAI.Enemy, config: Arrivals.Arrival, now: number): boolean
	local ufo = Arrivals.Ufo
	local one = currentUfo(config, now)
	if not one then
		return false
	end
	local angle = one.count * math.pi / 2 + 0.6
	local spot = one.center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * ufo.around
	local start = math.max(one.arriveAt + ufo.beamDelay + one.count * ufo.gap, now + 0.1)
	one.count += 1
	one.last = math.max(one.last, start + ufo.drop)
	local top = one.center + Vector3.new(0, ufo.hover, 0)
	board(enemy, {
		start = start,
		duration = ufo.drop,
		land = spot,
		path = function(t)
			local down = smooth(t)
			return top:Lerp(spot, down), CFrame.Angles(0, (1 - down) * math.pi * 2, 0)
		end,
	})
	return true
end

function ride.IceBlock(enemy: EnemyAI.Enemy, config: Arrivals.Arrival, now: number): boolean
	local ice = Arrivals.IceBlock
	local land = pickLanding(config.zones, Arrivals.clearRadius)
	if not land then
		return false
	end
	local spot = land
	local from = Vector3.new(spot.X, spot.Y, 127 + ice.distance)
	local breakAt = now + ice.slide + ice.shake
	enemy.facing = INWARDS
	local folder = newRide("IceBlock", { StartAt = now, ArriveAt = now + ice.slide, BreakAt = breakAt, Center = spot, From = from, Scale = scaleOf(enemy), Color = config.color, Offset = enemy.offset })
	local rider = Instance.new("ObjectValue")
	rider.Name = "Rider"
	rider.Value = enemy.model
	rider.Parent = folder
	show(folder, breakAt + ice.pieceTime + 0.5)
	board(enemy, {
		start = now,
		duration = ice.slide + ice.shake + ice.stand,
		land = spot,
		path = function(_, time)
			local t = math.clamp((time - now) / ice.slide, 0, 1)
			return from:Lerp(spot, 1 - (1 - t) ^ 2), nil
		end,
	})
	return true
end

function ride.Bubble(enemy: EnemyAI.Enemy, config: Arrivals.Arrival, now: number): boolean
	local bubble = Arrivals.Bubble
	local scale = scaleOf(enemy)
	local land = pickLanding(config.zones, Arrivals.clearRadius)
	if not land then
		return false
	end
	local spot = land
	local popAt = now + bubble.sink
	local swing = random:NextNumber(0, math.pi * 2)
	local folder = newRide("Bubble", { StartAt = now, ArriveAt = popAt, BreakAt = popAt, Center = spot, Scale = scale, Color = config.color, Offset = enemy.offset })
	local rider = Instance.new("ObjectValue")
	rider.Name = "Rider"
	rider.Value = enemy.model
	rider.Parent = folder
	show(folder, popAt + 1.2)
	local warning = BlockFx.disc(spot, 3 * scale, config.color, 0.6)
	task.delay(bubble.sink, function()
		warning:Destroy()
	end)
	board(enemy, {
		start = now,
		duration = bubble.sink + bubble.drop,
		land = spot,
		path = function(_, time)
			local t = (time - now) / bubble.sink
			if t < 1 then
				local sway = math.sin(time * 1.9 + swing) * bubble.sway * (1 - t)
				local y = bubble.height + (bubble.pop - bubble.height) * t
				return spot + Vector3.new(sway, y, sway * 0.6), CFrame.Angles(math.sin(time * 2.3) * 0.2, 0, math.sin(time * 1.7 + swing) * 0.25)
			end
			local drop = math.min((time - popAt) / bubble.drop, 1)
			return spot + Vector3.new(0, bubble.pop * (1 - drop ^ 2), 0), nil
		end,
	})
	return true
end

-- Lets a new enemy arrive in the way of this map (Config/Arrivals). False: it has none, there was no
-- room, or it is one of the few that come out of a hole.
function EnemyArrival.arrive(enemy: EnemyAI.Enemy): boolean
	local config = arrival
	if not config or random:NextNumber() < Arrivals.holeChance then
		return false
	end
	return ride[config.kind](enemy, config, workspace:GetServerTimeNow())
end

-- Every ride out of the world (the match starts again, or a test clears the field).
function EnemyArrival.clear()
	for _, folder in folders do
		folder:Destroy()
	end
	table.clear(folders)
	table.clear(rides)
	table.clear(landings)
end

-- Moves an enemy that climbs out; false when it stands.
local function stepRise(enemy: EnemyAI.Enemy, rise: Rise, dt: number)
	rise.time += dt
	local hang = rise.from - Vector3.new(0, SETTINGS.hangDepth * rise.depth / SETTINGS.riseDepth, 0)
	if rise.time < SETTINGS.riseTime then
		-- Head and arms come up, rocking from side to side.
		local t = rise.time / SETTINGS.riseTime
		local bottom = rise.from - Vector3.new(0, rise.depth, 0)
		enemy.feet = bottom:Lerp(hang, 1 - (1 - t) ^ 2)
		EnemyAI.place(enemy, CFrame.Angles(0, 0, math.rad(math.sin(rise.time * 9) * SETTINGS.riseSway)))
		return
	end
	if not rise.over then
		rise.over = true
		splash(rise.from, rise.color)
	end
	local t = math.min((rise.time - SETTINGS.riseTime) / SETTINGS.pullTime, 1)
	-- First up, then forwards; bent over the edge halfway.
	local up, forward = smooth(math.min(t / 0.7, 1)), smooth(math.clamp((t - 0.25) / 0.75, 0, 1))
	enemy.feet = Vector3.new(
		hang.X + (rise.to.X - hang.X) * forward,
		hang.Y + (rise.to.Y - hang.Y) * up,
		hang.Z + (rise.to.Z - hang.Z) * forward
	)
	EnemyAI.place(enemy, CFrame.Angles(-math.rad(SETTINGS.pullLean) * math.sin(t * math.pi), 0, 0))
	if t >= 1 then
		enemy.state.rise = nil
		EnemyAI.setClimbing(enemy, false)
	end
end

-- Moves an enemy that is still arriving. Returns false when it walks on its own (again).
function EnemyArrival.step(enemy: EnemyAI.Enemy, dt: number): boolean
	local passenger = enemy.state.passenger :: Passenger?
	if passenger then
		local now = workspace:GetServerTimeNow()
		if now < passenger.start then
			return true
		end
		local t = math.min((now - passenger.start) / passenger.duration, 1)
		local feet, pose = passenger.path(t, now)
		enemy.feet = feet
		if t >= 1 then
			enemy.feet = passenger.land
			enemy.state.passenger = nil
			pose = nil
		end
		EnemyAI.place(enemy, pose)
		return true
	end
	local rise = enemy.state.rise :: Rise?
	if rise then
		stepRise(enemy, rise, dt)
		return true
	end
	return false
end

return EnemyArrival
