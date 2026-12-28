--!strict
-- How enemies arrive in Defense: they climb up out of the ground (or lava, sand, dust) with a splash.
-- Per map in Map.EnemySpawns: NumberValue RiseChance (at the points in Map.EnemySpawns.Front), Color3Value
-- RiseColor (the splash). The other values are in Config/Enemies.arrival. Maps without these values:
-- everyone just walks.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)
local VoxelMaterials = require(ReplicatedStorage.Shared.Config.VoxelMaterials)
local EnemyAI = require(script.Parent.EnemyAI)

type Rise = {
	from: Vector3, -- the surface it comes up through
	to: Vector3, -- where it stands in the end
	depth: number,
	color: Color3,
	time: number,
	over: boolean, -- pulls itself over the edge
}

local EnemyArrival = {}

local SETTINGS = Enemies.arrival
local INWARDS = Vector3.new(0, 0, -1) -- the front lies on the +Z side of every Defense map
local riseChance = 0
local riseColor = Color3.fromRGB(200, 220, 255)
local mapFolder: Instance? = nil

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

local function smooth(t: number): number
	return t * t * (3 - 2 * t)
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
	local rise = enemy.state.rise :: Rise?
	if rise then
		stepRise(enemy, rise, dt)
		return true
	end
	return false
end

return EnemyArrival
