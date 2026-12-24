--!strict
-- Ways through tunnels and streets for walking enemies. They normally walk in a straight line, which
-- goes through rock in a mine or a sewer. A map with a folder Map.Nav gets a graph instead:
--   Map.Nav.<name>        a part at walking height (about 3.5 studs above the floor)
--   Map.Nav.<name>.Links  StringValue: names of the nodes you can walk to from here, "2,5"
--   Map.Nav.FlyHeight     NumberValue: flyers stay this low (they would stick into the ceiling)
-- An enemy that sees its target walks straight at it; otherwise it follows the nodes.

local WalkGraph = {}

local EYE_HEIGHT = 3.5 -- studs above the feet where an enemy looks from
local RETHINK = 0.35 -- seconds between two looks per enemy
local ARRIVE = 2.5 -- studs: close enough to a node
local STATE_KEY = "walkGraph" -- field in the enemy's own state table

type Memory = { at: number, point: Vector3? }

local nodes: { Vector3 } = {}
local costs: { { number } } = {}
local nextHop: { { number } } = {} -- nextHop[a][b]: the node after a on the way to b
local flyHeight: number? = nil
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function WalkGraph.setMap(map: Instance?)
	nodes, costs, nextHop, flyHeight = {}, {}, {}, nil
	local nav = map and map:FindFirstChild("Nav")
	if not map or not nav then
		return
	end
	params.FilterDescendantsInstances = { map }
	local height = nav:FindFirstChild("FlyHeight")
	if height and height:IsA("NumberValue") then
		flyHeight = height.Value
	end
	local index: { [string]: number } = {}
	local parts: { BasePart } = {}
	for _, part in nav:GetChildren() do
		if part:IsA("BasePart") then
			table.insert(parts, part)
			table.insert(nodes, part.Position)
			index[part.Name] = #nodes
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

-- Where an enemy with its feet at `from` should walk to now to reach `to` (a player's root part), or
-- nil when it can walk straight there. `levelHeight`: someone more than this above or below is never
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
	local eyes = from + Vector3.new(0, EYE_HEIGHT, 0)
	if (levelHeight and math.abs(to.Y - eyes.Y) > levelHeight) or not clear(eyes, to) then
		local start, goal = nearestNode(eyes), nearestNode(to)
		if start ~= goal and costs[start][goal] < math.huge then
			local after = nodes[nextHop[start][goal]]
			local atStart = flat(nodes[start] - from).Magnitude <= ARRIVE
			point = if atStart or clear(eyes, after) then after else nodes[start]
		elseif start == goal and flat(nodes[start] - from).Magnitude > ARRIVE then
			point = nodes[start]
		end
	end
	state[STATE_KEY] = { at = now, point = point } :: Memory
	return point
end

return WalkGraph
