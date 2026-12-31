--!strict
-- Ways round buildings, walls and rocks for walking enemies on maps without Map.Nav (WalkGraph).
-- An enemy walks straight as long as the way ahead is open; otherwise PathfindingService looks for a
-- way round, through doors and up ramps. Without any way it walks straight after all (and climbs up
-- low ledges, see EnemyAI), so nobody ever gets stuck. Lava, poison and electric water cost extra;
-- ordinary water does not (it only slows players). Values in Config/Enemies.path.

local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)

local SETTINGS = Enemies.path
local STATE_KEY = "path" -- field in the enemy's own state table
local AVOID_LABEL = "Avoid" -- PathfindingModifier label of water, lava and poison
local AVOID_FOLDERS = { "ElectricWater", "Lava", "PoisonClouds" } -- folders of the map
local WATER_FOLDERS = { "Water", "IceWater" } -- enemies wade through these, except in a moat
local WADE_VALUE = "Wade" -- BoolValue in a map of low boardwalks: they come straight at you and climb on

export type GroundAt = (position: Vector3) -> Vector3?

type Memory = {
	at: number, -- when it last looked ahead
	open: boolean, -- it can walk straight
	points: { Vector3 }?, -- the way round
	index: number, -- the next point on it
	goal: Vector3, -- where that way leads
	computedAt: number,
	busy: boolean,
	tooNarrow: boolean, -- its body does not fit through (a giant and a house door)
}

local EnemyPath = {}

local active = false
local waterCost = SETTINGS.avoidCost
local wade = false -- this map has WADE_VALUE
local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Include
overlap.RespectCanCollide = true
overlap.MaxParts = 1

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- Uses this map from now on; `off` = it has its own graph (Map.Nav).
function EnemyPath.setMap(map: Instance, off: boolean)
	active = not off
	if off then
		return
	end
	overlap.FilterDescendantsInstances = { map }
	-- Round a moat EnemyRoute leads them over the bridges: never through the water.
	local moat = map:FindFirstChild("Moat") ~= nil
	waterCost = if moat then math.huge else SETTINGS.avoidCost
	wade = map:FindFirstChild(WADE_VALUE) ~= nil
	local folders = table.clone(AVOID_FOLDERS)
	if moat then
		table.move(WATER_FOLDERS, 1, #WATER_FOLDERS, #folders + 1, folders)
	end
	local zones = Instance.new("Folder")
	zones.Name = "AvoidZones"
	for _, name in folders do
		local folder = map:FindFirstChild(name)
		local parts: { Instance } = if folder then folder:GetDescendants() else {}
		for _, part in parts do
			if part:IsA("BasePart") then
				local zone = Instance.new("Part")
				zone.Name = "Avoid"
				zone.Anchored = true
				zone.CanCollide = false
				zone.CanQuery = false
				zone.CanTouch = false
				zone.Transparency = 1
				zone.Size = part.Size + Vector3.new(0, SETTINGS.avoidDepth, 0)
				zone.CFrame = part.CFrame * CFrame.new(0, -SETTINGS.avoidDepth / 2, 0)
				local modifier = Instance.new("PathfindingModifier")
				modifier.Label = AVOID_LABEL
				modifier.Parent = zone
				zone.Parent = zones
			end
		end
	end
	zones.Parent = map
end

-- Whether a body can walk from `from` straight to `to` (as far as it looks ahead).
local function isOpen(from: Vector3, to: Vector3, groundAt: GroundAt, width: number): boolean
	local way = flat(to - from)
	local length = math.min(way.Magnitude - SETTINGS.endMargin, SETTINGS.lookAhead)
	if length <= 0 then
		return true
	end
	local direction = way.Unit
	local height = from.Y
	local step = if wade then SETTINGS.wadeStep else Enemies.climbStep
	local bottom = if wade then SETTINGS.wadeBottom else SETTINGS.bodyBottom
	local size = Vector3.new(width, SETTINGS.bodyTop - bottom, width)
	local walked = 0
	while walked < length do
		walked = math.min(walked + SETTINGS.sampleStep, length)
		local spot = from + direction * walked
		local ground = groundAt(Vector3.new(spot.X, height, spot.Z))
		if not ground or ground.Y - height > step or height - ground.Y > SETTINGS.maxDrop then
			return false
		end
		height = ground.Y
		local body = CFrame.lookAt(Vector3.zero, direction) + ground + Vector3.new(0, (SETTINGS.bodyTop + bottom) / 2, 0)
		if #workspace:GetPartBoundsInBox(body, size, overlap) > 0 then
			return false
		end
	end
	return true
end

local function compute(memory: Memory, from: Vector3, goal: Vector3, first: number)
	memory.busy = true
	memory.goal = goal
	task.spawn(function()
		local found: { Vector3 }? = nil
		local fits = false
		for i = first, 1, -1 do -- the widest body first, then narrower
			-- A Path object holds one answer at a time, so every request has its own.
			local path = PathfindingService:CreatePath({
				AgentRadius = SETTINGS.radii[i],
				AgentHeight = 5,
				AgentCanJump = wade, -- then it also knows the ways up onto a boardwalk
				WaypointSpacing = 5,
				Costs = { [AVOID_LABEL] = waterCost },
			})
			local ok = pcall(function()
				path:ComputeAsync(from + Vector3.new(0, 1, 0), goal)
			end)
			if ok and path.Status == Enum.PathStatus.Success then
				local points = {}
				for _, waypoint in path:GetWaypoints() do
					table.insert(points, waypoint.Position)
				end
				found = points
				fits = i == first
				break
			end
		end
		memory.points = found
		memory.tooNarrow = not fits
		memory.index = 2 -- the first point is where it stands
		memory.computedAt = os.clock()
		memory.busy = false
	end)
end

-- Where an enemy at `from` should walk to now to reach `to`, or nil when it can walk straight there.
-- `big`: a Giant or a boss, which keeps further from the walls.
function EnemyPath.waypoint(from: Vector3, to: Vector3, state: { [string]: any }, groundAt: GroundAt, big: boolean): Vector3?
	if not active then
		return nil
	end
	local now = os.clock()
	local memory: Memory = state[STATE_KEY]
	if not memory then
		-- Not everybody looks in the same frame.
		memory = { at = now - math.random() * SETTINGS.rethink, open = true, points = nil, index = 1, goal = to, computedAt = 0, busy = false, tooNarrow = false }
		state[STATE_KEY] = memory
	end
	local size = if big then #SETTINGS.radii else 1
	if now - memory.at >= SETTINGS.rethink then
		memory.at = now
		memory.open = isOpen(from, to, groundAt, SETTINGS.radii[size] * 1.4)
		if memory.open then
			memory.points = nil
			memory.tooNarrow = false
		elseif not memory.busy then
			local age = now - memory.computedAt
			local moved = flat(memory.goal - to).Magnitude > SETTINGS.goalMoved
			if age > SETTINGS.maxAge or (moved and age > SETTINGS.minAge) then
				local ground = groundAt(to) -- (a player's middle, or in the air)
				compute(memory, from, if ground then ground + Vector3.new(0, 1, 0) else to, size)
			end
		end
	end
	if big and memory.tooNarrow and flat(to - from).Magnitude < SETTINGS.waitOutside then
		return from -- too big for the door: it waits outside
	end
	local points = memory.points
	if memory.open or not points then
		return nil
	end
	while points[memory.index] and flat(points[memory.index] - from).Magnitude < SETTINGS.arrive do
		memory.index += 1
	end
	return points[memory.index]
end

return EnemyPath
