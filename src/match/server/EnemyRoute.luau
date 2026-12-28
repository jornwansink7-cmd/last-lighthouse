--!strict
-- Routes walking enemies round a moat (Defense: the lighthouse stands on a hill inside a ring of
-- water or lava that can only be crossed over bridges). Flyers do not walk, so they fly over it.
-- The map describes the moat in Map.Moat:
--   values Center (Vector3Value), InnerRadius, OuterRadius (NumberValues, studs, horizontal);
--   values rather than attributes, because Rojo's live sync drops attributes
--   Map.Moat.Bridges: one part per bridge, its centre on the ring
-- Without Map.Moat every enemy walks straight, as before.
-- An enemy outside the ring walks round it (over the tangent, then along the edge) to the bridge
-- that makes the shortest way, crosses it and only then heads for its target.

local EnemyRoute = {}

type Crossing = {
	outside: Vector3, -- just outside the ring, in line with the bridge
	inside: Vector3, -- just inside the ring
	angle: number,
	direction: Vector3, -- from the centre along the bridge
	halfWidth: number,
}

local ROUTE_KEY = "routeCrossing" -- enemy.state field: the crossing it is heading for
local ON_KEY = "routeOnBridge" -- enemy.state field: true once it reached the bridge end and crosses
local EDGE_MARGIN = 3 -- studs outside the outer radius that enemies walk round the ring at
local END_MARGIN = 2 -- studs past the ring edges where a bridge's ends lie
local ARRIVE = 1.5 -- studs: close enough to a waypoint
local TOWER_RADIUS = 16 -- studs round the centre of the hill where nobody runs through (canDash)
local ORBIT_STEP = math.rad(20) -- how far ahead along the edge the next waypoint lies

local center: Vector3? = nil
local innerRadius = 0
local outerRadius = 0
local crossings: { Crossing } = {}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function angleOf(offset: Vector3): number
	return math.atan2(offset.Z, offset.X)
end

-- Signed smallest difference b - a, in -pi..pi.
local function angleDiff(a: number, b: number): number
	return (b - a + math.pi) % (2 * math.pi) - math.pi
end

local function onCircle(middle: Vector3, radius: number, angle: number, y: number): Vector3
	return Vector3.new(middle.X + math.cos(angle) * radius, y, middle.Z + math.sin(angle) * radius)
end

function EnemyRoute.setMoat(moat: Instance?)
	center, crossings = nil, {}
	if not moat then
		return
	end
	local function value(name: string): any
		local holder = moat:FindFirstChild(name)
		if holder and (holder:IsA("Vector3Value") or holder:IsA("NumberValue")) then
			return (holder :: any).Value
		end
		return moat:GetAttribute(name)
	end
	local c = value("Center")
	local inner = value("InnerRadius")
	local outer = value("OuterRadius")
	local bridges = moat:FindFirstChild("Bridges")
	if typeof(c) ~= "Vector3" or type(inner) ~= "number" or type(outer) ~= "number" or not bridges then
		warn("Map.Moat needs Center, InnerRadius, OuterRadius and a Bridges folder")
		return
	end
	center, innerRadius, outerRadius = c, inner, outer
	for _, bridge in bridges:GetChildren() do
		if bridge:IsA("BasePart") then
			local offset = flat(bridge.Position - c)
			if offset.Magnitude > 0.1 then
				local direction = offset.Unit
				table.insert(crossings, {
					outside = c + direction * (outer + END_MARGIN),
					inside = c + direction * (inner - END_MARGIN),
					angle = angleOf(direction),
					direction = direction,
					halfWidth = math.min(bridge.Size.X, bridge.Size.Z) / 2,
				})
			end
		end
	end
end

-- Centre and radii of the moat; nil, 0, 0 without one.
function EnemyRoute.getMoat(): (Vector3?, number, number)
	return center, innerRadius, outerRadius
end

-- "in" (on the hill), "out" (the field) or "ring" (on a bridge or in the moat).
local function side(position: Vector3): string
	local middle = center :: Vector3
	local r = flat(position - middle).Magnitude
	if r < innerRadius then
		return "in"
	elseif r > outerRadius then
		return "out"
	end
	return "ring"
end

-- The side a target counts as: a player on a bridge belongs to the nearest bank.
local function targetSide(position: Vector3): string
	local s = side(position)
	if s ~= "ring" then
		return s
	end
	local r = flat(position - (center :: Vector3)).Magnitude
	return if r < (innerRadius + outerRadius) / 2 then "in" else "out"
end

-- Length of the way from `from` (field side) round the ring to the outside end of `crossing`.
local function wayAround(from: Vector3, crossing: Crossing): number
	local middle = center :: Vector3
	local offset = flat(from - middle)
	local radius = outerRadius + EDGE_MARGIN
	local turn = math.abs(angleDiff(angleOf(offset), crossing.angle))
	return math.max(0, offset.Magnitude - radius) + turn * radius
end

local function chooseCrossing(from: Vector3, to: Vector3, fromSide: string): Crossing?
	local best, bestCost = nil, math.huge
	for _, crossing in crossings do
		local cost
		if fromSide == "out" then
			cost = wayAround(from, crossing) + (to - crossing.inside).Magnitude
		else
			cost = (from - crossing.inside).Magnitude + wayAround(to, crossing)
		end
		if cost < bestCost then
			best, bestCost = crossing, cost
		end
	end
	return best
end

local function nearestCrossing(position: Vector3): Crossing?
	local middle = center :: Vector3
	local angle = angleOf(flat(position - middle))
	local best, bestTurn = nil, math.huge
	for _, crossing in crossings do
		local turn = math.abs(angleDiff(angle, crossing.angle))
		if turn < bestTurn then
			best, bestTurn = crossing, turn
		end
	end
	return best
end

-- True when the straight line from `a` to `b` stays outside the ring (on the field).
local function clearOfRing(a: Vector3, b: Vector3): boolean
	local middle = flat(center :: Vector3)
	local p, q = flat(a), flat(b)
	local line = q - p
	local t = if line.Magnitude > 0.001 then math.clamp((middle - p):Dot(line) / line:Dot(line), 0, 1) else 0
	return (p + line * t - middle).Magnitude >= outerRadius + 0.5
end

-- On the field: the next point on the way round the ring to `goal` (also on the field).
local function aroundTo(from: Vector3, goal: Vector3): Vector3
	if clearOfRing(from, goal) then
		return goal
	end
	local middle = center :: Vector3
	local offset = flat(from - middle)
	local distance = offset.Magnitude
	local radius = outerRadius + EDGE_MARGIN
	local fromAngle, goalAngle = angleOf(offset), angleOf(flat(goal - middle))
	local turn = angleDiff(fromAngle, goalAngle)
	local direction = if turn >= 0 then 1 else -1
	if distance > radius + 0.5 then
		-- To the tangent point on the side of the goal.
		local reach = math.acos(math.clamp(radius / distance, -1, 1))
		return onCircle(middle, radius, fromAngle + reach * direction, from.Y)
	end
	-- Along the edge. Aim a little further out than the edge: walking at a point ORBIT_STEP ahead on
	-- a circle of this size keeps the enemy at `radius` instead of spiralling inwards.
	return onCircle(middle, radius / math.cos(ORBIT_STEP), fromAngle + ORBIT_STEP * direction, from.Y)
end

-- Whether `position` is on one of the crossings (seen from above).
local function onCrossing(position: Vector3): boolean
	local across = flat(position - (center :: Vector3))
	for _, crossing in crossings do
		local along = across:Dot(crossing.direction)
		if along > 0 and (across - crossing.direction * along).Magnitude <= crossing.halfWidth + 1 then
			return true
		end
	end
	return false
end

-- On a bridge or stepping onto it: here an enemy only goes straight on.
function EnemyRoute.isCrossing(position: Vector3): boolean
	if not center or #crossings == 0 then
		return false
	end
	local r = flat(position - center).Magnitude
	return r > innerRadius - END_MARGIN - ARRIVE and r < outerRadius + EDGE_MARGIN - 0.5
end

-- Down in the moat (not on a bridge): enemies never go in there.
function EnemyRoute.inDitch(position: Vector3): boolean
	return center ~= nil and #crossings > 0 and side(position) == "ring" and not onCrossing(position)
end

local function forget(state: { [string]: any })
	state[ROUTE_KEY] = nil
	state[ON_KEY] = nil
end

-- Where an enemy at `from` should walk to now to reach `to`, or nil when it can walk straight.
-- `state` is the enemy's own state table (remembers the chosen bridge).
function EnemyRoute.waypoint(from: Vector3, to: Vector3, state: { [string]: any }): Vector3?
	if not center or #crossings == 0 then
		return nil
	end
	local fromSide = side(from)
	if fromSide ~= "ring" and EnemyRoute.inDitch(to) then
		-- Someone in the moat: to the bank next to them, never in after them.
		forget(state)
		local middle = center :: Vector3
		local angle = angleOf(flat(to - middle))
		if fromSide == "in" then
			return onCircle(middle, innerRadius - END_MARGIN, angle, from.Y)
		end
		return aroundTo(from, onCircle(middle, outerRadius + EDGE_MARGIN, angle, from.Y))
	end
	if fromSide == "ring" then
		-- On a bridge (or fell in): walk off it at the target's end.
		forget(state)
		if side(to) == "ring" and onCrossing(to) then
			return nil
		end
		local crossing = nearestCrossing(from)
		if not crossing then
			return nil
		end
		return if targetSide(to) == "in" then crossing.inside else crossing.outside
	end
	if side(to) == "ring" then
		-- The target stands on a bridge: go to that bridge's end on this side first.
		forget(state)
		local crossing = nearestCrossing(to)
		if not crossing then
			return nil
		end
		local across = flat(to - (center :: Vector3))
		local sideways = (across - crossing.direction * across:Dot(crossing.direction)).Magnitude
		if sideways > crossing.halfWidth + 1 then
			return nil
		end
		local entry = if fromSide == "out" then crossing.outside else crossing.inside
		if flat(entry - from).Magnitude <= ARRIVE * 2 then
			return nil
		end
		return if fromSide == "out" then aroundTo(from, entry) else entry
	end
	local toSide = targetSide(to)
	if fromSide == toSide then
		forget(state)
		if fromSide == "out" then
			local next = aroundTo(from, to)
			return if next == to then nil else next
		end
		return nil -- the hill is round, so every straight line on it stays on it
	end
	local crossing: Crossing? = state[ROUTE_KEY]
	if not crossing then
		crossing = chooseCrossing(from, to, fromSide)
		state[ROUTE_KEY] = crossing
	end
	if not crossing then
		return nil
	end
	local entry = if fromSide == "out" then crossing.outside else crossing.inside
	local exit = if fromSide == "out" then crossing.inside else crossing.outside
	if state[ON_KEY] or flat(entry - from).Magnitude <= ARRIVE then
		state[ON_KEY] = true -- keep crossing, even when a step takes it back out of ARRIVE
		return exit
	end
	if fromSide == "out" then
		return aroundTo(from, entry)
	end
	return entry
end

-- Whether a big enemy can appear at `point`: not in the ring and not against the lighthouse.
function EnemyRoute.canStand(point: Vector3): boolean
	return center == nil or (side(point) ~= "ring" and flat(point - center).Magnitude >= TOWER_RADIUS)
end

-- Whether an enemy may run straight from `from` to `to` without a bridge: both on the field, clear of
-- the ring, or both on the hill and not into the lighthouse. Without a moat always.
function EnemyRoute.canDash(from: Vector3, to: Vector3): boolean
	local middle = center
	if not middle then
		return true
	end
	local start = side(from)
	if start == "ring" or side(to) ~= start then
		return false
	end
	if start == "out" then
		return clearOfRing(from, to)
	end
	local now, next = flat(from - middle).Magnitude, flat(to - middle).Magnitude
	return next >= TOWER_RADIUS or next >= now
end

return EnemyRoute
