--!strict
-- A trail of small lights over the ground from the player to a place, and an arrow above that place
-- (this client only). Used by GuideController; values in Config/Guide.trail.

local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Guide = require(ReplicatedStorage.Shared.Config.Guide)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local PostKit = require(ReplicatedStorage.Shared.PostKit)

local config = Guide.trail

local GuideTrail = {}

local lights: { BasePart } = {}
local marker: BillboardGui
local markerAnchor: BasePart
local markerLabel: TextLabel
local route: { Vector3 } = {} -- points on the ground, player first
local routeFrom: Vector3? = nil
local routeTo: Vector3? = nil
local lastLook = 0
local working = false
local time = 0

local function newPart(name: string, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = parent
	return part
end

function GuideTrail.create()
	local folder = Instance.new("Folder")
	folder.Name = "GuideTrail"
	for _ = 1, config.count do
		local light = newPart("Light", folder)
		light.Material = Enum.Material.Neon
		light.Color = config.color
		light.Size = Vector3.one * config.size
		light.Transparency = 1
		table.insert(lights, light)
	end
	markerAnchor = newPart("Marker", folder)
	markerAnchor.Transparency = 1
	markerAnchor.Size = Vector3.one
	marker = Instance.new("BillboardGui")
	marker.Name = "GuideMarker"
	marker.AlwaysOnTop = true
	marker.LightInfluence = 0
	marker.Size = UDim2.fromOffset(120, 60)
	marker.Adornee = markerAnchor
	marker.ResetOnSpawn = false
	marker.Enabled = false
	markerLabel = PostKit.text(marker, "Text", "", 24, Theme.post.colors.note)
	markerLabel.Size = UDim2.fromScale(1, 1)
	markerLabel.TextXAlignment = Enum.TextXAlignment.Center
	PostKit.outline(markerLabel)
	marker.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	folder.Parent = workspace
end

local function findRoute(from: Vector3, to: Vector3)
	working = true
	routeFrom, routeTo = from, to
	task.spawn(function()
		local points: { Vector3 } = {}
		local path = PathfindingService:CreatePath({ AgentRadius = 1.5, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 4 })
		local ok = pcall(function()
			path:ComputeAsync(from, to)
		end)
		if ok and path.Status == Enum.PathStatus.Success then
			for _, waypoint in path:GetWaypoints() do
				table.insert(points, waypoint.Position)
			end
		end
		if #points < 2 then -- no way found (a boat in the water): straight at it
			local ground = from - Vector3.new(0, 3, 0)
			points = { ground, Vector3.new(to.X, ground.Y, to.Z) }
		end
		if routeTo == to then
			route = points
		end
		working = false
	end)
end

-- How far along the route the player is.
local function progress(position: Vector3): number
	local best, bestDistance, length = 0, math.huge, 0
	for index = 1, #route - 1 do
		local a, b = route[index], route[index + 1]
		local step = b - a
		local size = step.Magnitude
		if size > 0.01 then
			local t = math.clamp((position - a):Dot(step) / (size * size), 0, 1)
			local offset = position - (a + step * t)
			if offset.Magnitude < bestDistance then
				best, bestDistance = length + size * t, offset.Magnitude
			end
		end
		length += size
	end
	return best
end

-- The point this far along the route, or nil past its end.
local function pointAt(distance: number): Vector3?
	for index = 1, #route - 1 do
		local a, b = route[index], route[index + 1]
		local size = (b - a).Magnitude
		if distance <= size and size > 0 then
			return a:Lerp(b, distance / size)
		end
		distance -= size
	end
	return nil
end

function GuideTrail.hide()
	marker.Enabled = false
	for _, light in lights do
		light.Transparency = 1
	end
end

-- Every frame: from `position` (the player's root) to `target`.
function GuideTrail.update(dt: number, position: Vector3, target: Vector3)
	time += dt
	lastLook += dt
	local newTarget = routeTo == nil or (routeTo - target).Magnitude > 1
	if newTarget then
		route = {}
	end
	if not working and (newTarget or lastLook >= config.repath) then
		lastLook = 0
		if newTarget or routeFrom == nil or (routeFrom - position).Magnitude > config.repathDistance then
			findRoute(position, target)
		end
	end

	local flat = Vector3.new(target.X - position.X, 0, target.Z - position.Z).Magnitude
	marker.Enabled = true
	markerAnchor.Position = target + Vector3.new(0, Guide.markerHeight + math.sin(time * 3) * 0.4, 0)
	markerLabel.Text = `{math.floor(flat + 0.5)} m\n▼`

	local start = progress(position) + config.startGap
	local flow = (time * config.speed) % config.spacing
	for index, light in lights do
		local point = if #route > 1 and flat > config.arrive then pointAt(start + (index - 1) * config.spacing + flow) else nil
		if point then
			light.Position = point + Vector3.new(0, config.height + math.sin(time * 2 + index) * 0.15, 0)
			-- further lights fade out
			light.Transparency = config.transparency + (1 - config.transparency) * (index / #lights) ^ 2
		else
			light.Transparency = 1
		end
	end
end

return GuideTrail
