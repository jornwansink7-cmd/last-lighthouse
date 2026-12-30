--!strict
-- Ways through tunnels and streets for walking enemies. They normally walk in a straight line, which
-- goes through rock in a mine or a sewer. A map with a folder Map.Nav gets a graph instead:
--   Map.Nav.<name>        a part at walking height (about 3.5 studs above the floor)
--   Map.Nav.<name>.Links  StringValue: names of the nodes you can walk to from here, "2,5"
--   Map.Nav.<name>.Narrow BoolValue: a stair or walkway too small for giants and bosses
--   Map.Nav.Reach         NumberValue: enemies also go for someone this far above or below them (walkways)
--   Map.Nav.FlyHeight     NumberValue: flyers stay this low (they would stick into the ceiling)
-- An enemy that sees its target close by walks straight at it; otherwise it follows the nodes.

local WalkGraph = {}

local EYE_HEIGHT = 3.5 -- studs above the feet where an enemy looks from
local RETHINK = 0.35 -- seconds between two looks per enemy
local ARRIVE = 2.5 -- studs: close enough to a node
local START_CHOICES = 10 -- an enemy picks its first node from this many nearest ones
local HEADING_TIME = 12 -- seconds an enemy keeps going to a node it lost from sight
-- Studs: from further away an enemy follows the nodes even when it sees its target. From a hill it would
-- walk straight down, lose sight and be sent back up again.
local DIRECT_RANGE = 40
local LEVEL_WEIGHT = 3
local STATE_KEY = "walkGraph" -- field in the enemy's own state table

-- `heading`: the node it is on its way to, since `since`.
type Memory = { at: number, point: Vector3?, heading: number?, since: number }

local nodes: { Vector3 } = {}
local costs: { { number } } = {}
local nextHop: { { number } } = {} -- nextHop[a][b]: the node after a on the way to b
local narrow: { [Vector3]: boolean } = {}
local flyHeight: number? = nil
local reach: number? = nil
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function WalkGraph.setMap(map: Instance?)
	nodes, costs, nextHop, narrow, flyHeight, reach = {}, {}, {}, {}, nil, nil
	local nav = map and map:FindFirstChild("Nav")
	if not map or not nav then
		return
	end
	params.FilterDescendantsInstances = { map }
	local height = nav:FindFirstChild("FlyHeight")
	if height and height:IsA("NumberValue") then
		flyHeight = height.Value
	end
	local far = nav:FindFirstChild("Reach")
	if far and far:IsA("NumberValue") then
		reach = far.Value
	end
	local index: { [string]: number } = {}
	local parts: { BasePart } = {}
	for _, part in nav:GetChildren() do
		if part:IsA("BasePart") then
			table.insert(parts, part)
			table.insert(nodes, part.Position)
			index[part.Name] = #nodes
			if part:FindFirstChild("Narrow") then
				narrow[part.Position] = true
			end
		end
	end
	local count = #nodes
	for a = 1, count do
		costs[a], nextHop[a] = table.create(count, math.huge), table.create(count, a)
		costs[a][a] = 0
	end
	for a, part in parts do
		local links = part:FindFirstChild("Links")
		if links and links:IsA("StringValue") then
			for _, name in string.split(links.Value, ",") do
				local b = index[name]
				if b then
					local length = (nodes[a] - nodes[b]).Magnitude
					costs[a][b], costs[b][a] = length, length
					nextHop[a][b], nextHop[b][a] = b, a
				end
			end
		end
	end
	for k = 1, count do
		for a = 1, count do
			for b = 1, count do
				local through = costs[a][k] + costs[k][b]
				if through < costs[a][b] then
					costs[a][b] = through
					nextHop[a][b] = nextHop[a][k]
				end
			end
		end
	end
end

function WalkGraph.active(): boolean
	return #nodes > 0
end

-- The nearest node on the same level: height counts more, or under a walkway you would seem to be on it.
local function closest(point: Vector3): number
	local best, nearest = math.huge, 1
	for i, node in nodes do
		local distance = flat(node - point).Magnitude + math.abs(node.Y - point.Y) * LEVEL_WEIGHT
		if distance < best then
			best, nearest = distance, i
		end
	end
	return nearest
end

-- True for someone on a stair or walkway where giants and bosses do not fit.
function WalkGraph.isNarrow(point: Vector3): boolean
	return next(narrow) ~= nil and narrow[nodes[closest(point)]] == true
end

-- How far above or below an enemy its target may be on this map, or nil.
function WalkGraph.reach(): number?
	return reach
end

-- The height flyers keep above the ground on this map, or nil.
function WalkGraph.flyHeight(): number?
	return flyHeight
end

local function clear(from: Vector3, to: Vector3): boolean
	return workspace:Raycast(from, to - from, params) == nil
end

-- The nearest node seen from `eyes`; when none is in sight simply the nearest one.
local function nearestNode(eyes: Vector3): number
	local order: { { node: number, distance: number } } = {}
	for i, node in nodes do
		table.insert(order, { node = i, distance = (node - eyes).Magnitude })
	end
	table.sort(order, function(a, b)
		return a.distance < b.distance
	end)
	for i = 1, math.min(#order, 5) do
		if clear(eyes, nodes[order[i].node]) then
			return order[i].node
		end
	end
	return order[1].node
end

-- The node to walk to first on the way to node `goal`: of the nearest nodes in sight the one with the
-- shortest whole way. (Simply the nearest one may lie behind the enemy, so that it keeps turning back.)
-- `heading` counts as in sight: the top of a hill can hide the node it is walking to.
local function firstNode(eyes: Vector3, goal: number, heading: number?): number
	local order: { { node: number, distance: number } } = {}
	for i, node in nodes do
		table.insert(order, { node = i, distance = (node - eyes).Magnitude })
	end
	table.sort(order, function(a, b)
		return a.distance < b.distance
	end)
	local near = {}
	for i, choice in order do
		if i <= START_CHOICES or choice.node == heading then
			table.insert(near, choice)
		end
	end
	table.sort(near, function(a, b)
		return a.distance + costs[a.node][goal] < b.distance + costs[b.node][goal]
	end)
	for _, choice in near do
		if costs[choice.node][goal] < math.huge and (choice.node == heading or clear(eyes, nodes[choice.node])) then
			return choice.node
		end
	end
	return order[1].node
end

-- Where an enemy with its feet at `from` should walk to now to reach `to` (a player's root part), or
-- nil when it can walk straight there (DIRECT_RANGE). `levelHeight`: someone more than this above or below is never
-- walked to in a straight line (they may be in sight on top of a cliff); nil for flyers.
function WalkGraph.waypoint(from: Vector3, to: Vector3, state: { [string]: any }, levelHeight: number?): Vector3?
	if #nodes == 0 then
		return nil
	end
	local now = os.clock()
	local memory: Memory? = state[STATE_KEY]
	if memory and now - memory.at < RETHINK then
		if not memory.point or flat(memory.point - from).Magnitude > ARRIVE then
			return memory.point
		end
	end
	local point: Vector3? = nil
	local heading = if memory and now - memory.since < HEADING_TIME then memory.heading else nil
	local nextHeading: number? = nil
	local eyes = from + Vector3.new(0, EYE_HEIGHT, 0)
	local otherLevel = levelHeight ~= nil and math.abs(to.Y - eyes.Y) > levelHeight
	-- On and to a walkway from node to node: a straight line would go over the edge.
	local above = if WalkGraph.isNarrow(to) then closest(to) else nil
	if above and closest(eyes) ~= above then
		otherLevel = true
	end
	if otherLevel or (to - eyes).Magnitude > DIRECT_RANGE or not clear(eyes, to) then
		local goal = above or nearestNode(to)
		-- On a walkway no short cuts through the air: on to the next node, or back to the nearest one.
		local up = WalkGraph.isNarrow(eyes)
		local start = if up then heading or closest(eyes) else firstNode(eyes, goal, heading)
		if start ~= goal and costs[start][goal] < math.huge then
			local hop = nextHop[start][goal]
			local after = nodes[hop]
			local atStart = flat(nodes[start] - from).Magnitude <= ARRIVE
			nextHeading = if atStart or (not up and clear(eyes, after)) then hop else start
			point = nodes[nextHeading :: number]
		elseif start == goal and flat(nodes[start] - from).Magnitude > ARRIVE then
			nextHeading = start
			point = nodes[start]
		end
	end
	local since = if memory and memory.heading == nextHeading then memory.since else now
	state[STATE_KEY] = { at = now, point = point, heading = nextHeading, since = since } :: Memory
	return point
end

return WalkGraph
