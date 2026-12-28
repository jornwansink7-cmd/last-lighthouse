--!strict
-- How enemies arrive in Defense.
--   * Rides (Config/Arrivals, per map): the metro, a boulder, a ufo, an ice block, an air bubble. A ride
--     is a folder with attributes in the workspace that the clients draw (defense/client/
--     ArrivalController); this module picks the landing spots and moves the passengers. Until its turn a
--     passenger waits out of sight under the ground.
--   * Climbing up out of the ground (or lava, sand, dust) with a splash: the holes of a map, maps without
--     a ride and whoever finds no room to land.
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
local WorldSound = require(script.Parent.WorldSound)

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

-- A ride that others can still join (metro, ufo, whirlwind, coach, eye).
type Ride = {
	folder: Folder,
	capacity: number, -- 1 = of a boss alone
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

local function isBoss(enemy: EnemyAI.Enemy): boolean
	return enemy.roleId == "Boss"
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
	return if radius > Arrivals.clearRadius then pickLanding(zones, Arrivals.clearRadius) else nil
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
	local size = if isBoss(enemy) then enemy.model:GetExtentsSize() else enemy.config.size -- every boss has its own size
	return math.clamp(math.max(size.Y / Arrivals.bodyHeight, size.X / Arrivals.bodyWidth), 1, Arrivals.maxScale)
end

-- Where this enemy lands: a boss needs more room and comes in front.
local function landingFor(enemy: EnemyAI.Enemy, config: Arrivals.Arrival, radius: number?): Vector3?
	if isBoss(enemy) then
		return pickLanding({ config.zones[1] }, Arrivals.bossRadius)
	end
	return pickLanding(config.zones, radius or Arrivals.clearRadius)
end

-- Out of the field, seen from a landing spot at its edge.
local function outwards(spot: Vector3): Vector3
	return if math.abs(spot.X) > 120 and spot.Z < 95 then Vector3.new(math.sign(spot.X), 0, 0) else -INWARDS
end

-- Out of a doorway, down onto the street and on to `spot`, from `start` on.
local function stepOut(start: number, inside: Vector3, door: Vector3, street: Vector3, spot: Vector3, walk: number, jumpTime: number): Passenger
	local stepTime = (door - inside).Magnitude / walk
	local walkTime = (spot - street).Magnitude / walk
	return {
		start = start,
		duration = stepTime + jumpTime + walkTime,
		land = spot,
		path = function(_, time)
			local past = time - start
			if past < stepTime then
				return inside:Lerp(door, past / stepTime), nil
			elseif past < stepTime + jumpTime then
				local jump = (past - stepTime) / jumpTime
				local flat = door:Lerp(street, jump)
				return Vector3.new(flat.X, door.Y + (street.Y - door.Y) * jump ^ 2, flat.Z), nil
			end
			return street:Lerp(spot, math.min((past - stepTime - jumpTime) / walkTime, 1)), nil
		end,
	}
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
		capacity = metro.capacity,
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
		passenger = stepOut(start, inside, inside - Vector3.new(0, 0, 4.5), street, spot, metro.walk, metro.jump)
		train.last = math.max(train.last, start + 4.5 / metro.walk)
	end
	board(enemy, passenger)
	return true
end

function ride.Boulder(enemy: EnemyAI.Enemy, config: Arrivals.Arrival, now: number): boolean
	local boulder = Arrivals.Boulder
	local scale = scaleOf(enemy)
	local land = landingFor(enemy, config)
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

type GroupSettings = { approach: number, leave: number, capacity: number, board: number, most: number }

-- A ride of this kind that still has room, or a new one; a boss gets its own. `place` gives where it
-- stops and where it comes from (nil = no room), `extra` more attributes for the clients.
local function groupRide(kind: string, settings: GroupSettings, now: number, alone: boolean, place: () -> (Vector3?, Vector3?), extra: { [string]: any }): Ride?
	for n = #rides, 1, -1 do
		local one = rides[n]
		if now > one.leaveAt + settings.leave then
			table.remove(rides, n)
		elseif not alone and now < one.closeAt and one.count < one.capacity then
			return one
		end
	end
	if not alone and #rides >= settings.most then
		return nil
	end
	local center, from = place()
	if not center or not from then
		return nil
	end
	local arriveAt = now + settings.approach
	local folder = newRide(kind, { StartAt = now, ArriveAt = arriveAt, Center = center, From = from })
	for name, value in extra do
		folder:SetAttribute(name, value)
	end
	local new: Ride = {
		folder = folder,
		capacity = if alone then 1 else settings.capacity,
		startAt = now,
		arriveAt = arriveAt,
		closeAt = arriveAt + settings.board,
		leaveAt = math.huge,
		center = center,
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
		until not folder.Parent or now >= new.closeAt or new.count >= new.capacity
		if folder.Parent then
			new.closeAt = now
			new.leaveAt = math.max(now, new.last) + 0.3
			folder:SetAttribute("LeaveAt", new.leaveAt)
			show(folder, new.leaveAt + settings.leave + 0.3)
		end
	end)
	return new
end

function ride.Ufo(enemy: EnemyAI.Enemy, config: Arrivals.Arrival, now: number): boolean
	local ufo = Arrivals.Ufo
	local alone = isBoss(enemy)
	local scale = if alone then ufo.bossScale else 1
	local one = groupRide("Ufo", ufo, now, alone, function()
		local spot = landingFor(enemy, config, ufo.around + 2)
		return spot, if spot then spot + ufo.from + Vector3.new(random:NextNumber(-80, 80), 0, 0) else nil
	end, { Color = config.color, Scale = scale })
	if not one then
		return false
	end
	local angle = one.count * math.pi / 2 + 0.6
	local spot = if alone then one.center else one.center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * ufo.around
	local start = math.max(one.arriveAt + ufo.beamDelay + one.count * ufo.gap, now + 0.1)
	one.count += 1
	one.last = math.max(one.last, start + ufo.drop * scale)
	local top = one.center + Vector3.new(0, ufo.hover * scale - (if alone then enemy.model:GetExtentsSize().Y * 0.6 else 0), 0)
	board(enemy, {
		start = start,
		duration = ufo.drop * scale,
		land = spot,
		path = function(t)
			local down = smooth(t)
			return top:Lerp(spot, down), CFrame.Angles(0, (1 - down) * math.pi * 2, 0)
		end,
	})
	return true
end

function ride.Whirlwind(enemy: EnemyAI.Enemy, config: Arrivals.Arrival, now: number): boolean
	local wind = Arrivals.Whirlwind
	local alone = isBoss(enemy)
	local scale = if alone then wind.bossScale else 1
	local one = groupRide("Whirlwind", wind, now, alone, function()
		local spot = landingFor(enemy, config, wind.around + 1)
		return spot, if spot then spot + outwards(spot) * wind.distance else nil
	end, { Color = config.color, Scale = scale })
	if not one then
		return false
	end
	local n = one.count
	local from = one.folder:GetAttribute("From") :: any
	local angle = n * math.pi / 2 + 0.6
	local spot = if alone then one.center else one.center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * wind.around
	local letGo = math.max(one.arriveAt + 0.2 + n * wind.gap, now + 0.3)
	local start = math.min(math.max(now, one.startAt + wind.grow), letGo - 0.1)
	local height = wind.slots[n % #wind.slots + 1]
	local radius = if alone then 0 else wind.orbit + height * wind.flare
	one.count += 1
	one.last = math.max(one.last, letGo + wind.drop)
	board(enemy, {
		start = start,
		duration = letGo + wind.drop - start,
		land = spot,
		path = function(_, time)
			local turn = math.rad(wind.turn) * (time - letGo) + angle
			local fall = smooth((time - letGo) / wind.drop)
			local reach = radius + ((if alone then 0 else wind.around) - radius) * fall
			local middle = ArrivalUtil.wind(time, one.startAt, one.arriveAt, from, one.center)
			local feet = middle + Vector3.new(math.cos(turn) * reach, height * (1 - fall) ^ 1.2, math.sin(turn) * reach)
			return feet:Lerp(spot, fall ^ 2), CFrame.Angles(math.rad(25) * (1 - fall), -turn * 1.5 * (1 - fall), 0)
		end,
	})
	return true
end

local function rideCoach(enemy: EnemyAI.Enemy, config: Arrivals.Arrival, now: number): boolean
	local coach = Arrivals.Coach
	local one = groupRide("Coach", coach, now, false, function()
		local result = workspace:Raycast(Vector3.new(random:NextNumber(-coach.halfWidth, coach.halfWidth), 26, coach.trackZ), Vector3.new(0, -36, 0), clearParams)
		if not result then
			return nil, nil
		end
		return result.Position, result.Position + Vector3.new(coach.way, 0, 0)
	end, { Color = config.color })
	if not one then
		return false
	end
	local x = one.center.X + coach.doorX
	local spot: Vector3? = nil
	for try = 1, Arrivals.tries do
		spot = clearGround(x + random:NextNumber(-try - 4, try + 4), random:NextNumber(106, 119), Arrivals.clearRadius / 2)
		if spot then
			break
		end
	end
	if not spot then
		return false
	end
	enemy.facing = INWARDS
	local start = math.max(one.arriveAt + 0.3 + one.count * coach.gap, now + 0.1)
	one.count += 1
	one.last = math.max(one.last, start + 0.8)
	local inside = Vector3.new(x, one.center.Y + coach.floor, coach.trackZ)
	board(enemy, stepOut(start, inside, inside - Vector3.new(0, 0, 4.2), Vector3.new(x, spot.Y, coach.trackZ - 8), spot, coach.walk, coach.jump))
	return true
end

function ride.Hand(enemy: EnemyAI.Enemy, config: Arrivals.Arrival, now: number): boolean
	local hand = Arrivals.Hand
	local alone = isBoss(enemy)
	if not alone and scaleOf(enemy) < 1.4 then
		local coach = rides[1]
		local open = coach ~= nil and now < coach.closeAt and coach.count < coach.capacity
		local free = coach == nil or now > coach.leaveAt + Arrivals.Coach.leave
		if (open or free and random:NextNumber() < hand.coachChance) and rideCoach(enemy, config, now) then
			return true
		end
	end
	local land = landingFor(enemy, config)
	if not land then
		return false
	end
	local spot = land
	local scale = math.min(scaleOf(enemy), hand.bossScale)
	local out = outwards(spot)
	local base = spot + out * hand.reach * scale -- the hand stands behind the landing spot
	local openAt = now + hand.rise + hand.hold
	local hopAt = openAt + hand.open
	show(newRide("Hand", { StartAt = now, ArriveAt = now + hand.rise, OpenAt = openAt, LeaveAt = hopAt + hand.hop, Center = base, Out = out, Scale = scale, Color = config.color }), hopAt + hand.hop + hand.sink + 0.3)
	enemy.facing = -out
	local palm = hand.palm * scale
	local deep = hand.height * scale
	local top = palm - hand.palm * scale * hand.stay
	board(enemy, {
		start = now,
		duration = hopAt + hand.hop - now,
		land = spot,
		path = function(_, time)
			local up = 1 - (1 - math.clamp((time - now) / hand.rise, 0, 1)) ^ 2
			local onPalm = base + Vector3.new(0, top - deep * (1 - up), 0)
			if time < hopAt then
				return onPalm, nil
			end
			local t = math.min((time - hopAt) / hand.hop, 1)
			return onPalm:Lerp(spot, t) + Vector3.new(0, math.sin(t * math.pi) * hand.jump, 0), nil
		end,
	})
	return true
end

function ride.Liana(enemy: EnemyAI.Enemy, config: Arrivals.Arrival, now: number): boolean
	local liana = Arrivals.Liana
	local land = landingFor(enemy, config)
	if not land then
		return false
	end
	local spot = land
	local scale = math.min(scaleOf(enemy), liana.bossScale)
	local out = outwards(spot)
	local length = liana.length * scale
	local endAngle = ArrivalUtil.swing(liana.letGo) -- past the middle: inside the field
	local anchor = spot + out * (liana.forward - math.sin(endAngle) * length) + Vector3.new(0, length + liana.clearance, 0)
	local swingAt = now + liana.drop
	local letGoAt = swingAt + liana.letGo
	enemy.facing = -out
	show(newRide("Liana", { StartAt = now, ArriveAt = swingAt, LeaveAt = letGoAt, Center = anchor, Out = out, Scale = scale, Color = config.color }), letGoAt + liana.away + 0.3)
	local function knot(time: number): (Vector3, number)
		local angle = ArrivalUtil.swing(time - swingAt)
		return anchor + out * math.sin(angle) * length - Vector3.new(0, math.cos(angle) * length, 0), angle
	end
	local letGoFrom = knot(letGoAt)
	board(enemy, {
		start = swingAt,
		duration = liana.letGo + liana.fly,
		land = spot,
		path = function(_, time)
			if time < letGoAt then
				local feet, angle = knot(time)
				return feet, CFrame.Angles(-angle, 0, 0)
			end
			local t = math.min((time - letGoAt) / liana.fly, 1)
			local flat = letGoFrom:Lerp(spot, t)
			return Vector3.new(flat.X, letGoFrom.Y + (spot.Y - letGoFrom.Y) * t ^ 2, flat.Z), CFrame.Angles(-endAngle * (1 - t), 0, 0)
		end,
	})
	return true
end

function ride.Cloud(enemy: EnemyAI.Enemy, config: Arrivals.Arrival, now: number): boolean
	local cloud = Arrivals.Cloud
	local land = landingFor(enemy, config)
	if not land then
		return false
	end
	local spot = land
	local size = scaleOf(enemy)
	local scale = math.min(size, cloud.bossScale)
	local strikeAt = now + cloud.gather
	show(newRide("Cloud", { StartAt = now, ArriveAt = strikeAt, LeaveAt = strikeAt + cloud.fall, Center = spot, Scale = scale, Color = config.color }), strikeAt + cloud.fall + cloud.fade + 0.3)
	local warning = BlockFx.disc(spot, 3.5 * size, config.color, 0.5)
	task.delay(cloud.gather + cloud.fall, function()
		warning:Destroy()
		BlockFx.smoke(spot + Vector3.new(0, 1, 0), Color3.fromRGB(226, 232, 246))
	end)
	local top = spot + Vector3.new(0, cloud.height * scale, 0)
	board(enemy, {
		start = strikeAt,
		duration = cloud.fall,
		land = spot,
		path = function(t)
			return top:Lerp(spot, t ^ 2), CFrame.Angles(math.sin(t * math.pi) * 0.5, 0, 0)
		end,
	})
	return true
end

function ride.Eye(enemy: EnemyAI.Enemy, config: Arrivals.Arrival, now: number): boolean
	local eye = Arrivals.Eye
	local alone = isBoss(enemy)
	local size = scaleOf(enemy)
	local scale = if alone then eye.bossScale else 1
	local land = landingFor(enemy, config)
	if not land then
		return false
	end
	local spot = land
	local one = groupRide("Eye", eye, now, alone, function()
		for _ = 1, Arrivals.tries do
			local center = Vector3.new(random:NextNumber(-eye.halfWidth, eye.halfWidth), eye.y, eye.z)
			local free = true
			for _, other in rides do
				free = free and math.abs(other.center.X - center.X) > eye.apart
			end
			if free then
				return center, center + eye.from
			end
		end
		return nil, nil
	end, { Color = config.color, Scale = scale })
	if not one then
		return false
	end
	local start = math.max(one.arriveAt + eye.open + one.count * eye.gap, now + 0.1)
	one.count += 1
	one.last = math.max(one.last, start + 0.4)
	local mouth = one.center + Vector3.new(0, eye.middle * scale - 2 * size, -9 * scale)
	local color = config.color
	task.delay(start - 0.3 - now, function()
		if not one.folder.Parent then
			return
		end
		local warning = BlockFx.disc(spot, 3 * size, color, 0.5)
		WorldSound.play("EyeSpit", mouth)
		task.delay(0.3 + eye.fly, warning.Destroy, warning)
	end)
	board(enemy, {
		start = start,
		duration = eye.fly,
		land = spot,
		path = function(t)
			return mouth:Lerp(spot, t) + Vector3.new(0, math.sin(t * math.pi) * eye.arc, 0), CFrame.Angles(-(1 - t) * math.pi * 2, 0, 0)
		end,
	})
	return true
end

function ride.IceBlock(enemy: EnemyAI.Enemy, config: Arrivals.Arrival, now: number): boolean
	local ice = Arrivals.IceBlock
	local land = landingFor(enemy, config)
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
	local land = landingFor(enemy, config)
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
	if not config or not (config.always or isBoss(enemy)) and random:NextNumber() < Arrivals.holeChance then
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
