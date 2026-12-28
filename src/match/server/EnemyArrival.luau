--!strict
-- How enemies from a spawn point at the edge of the sea arrive (Defense): they climb out of the water
-- (or lava, sand, dust) with a splash, or come rowing in on a boat that drops them off at the shore;
-- nobody walks over the water. Per map in Map.EnemySpawns: NumberValues RiseChance and BoatChance
-- (how the two are divided), Color3Value RiseColor (the splash). Only points in Map.EnemySpawns.Sea count. The
-- other values are in Config/Enemies.arrival. Maps without these values: everyone just walks.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)
local DefenseMapModels = require(ReplicatedStorage.Shared.Config.DefenseMapModels)
local DefenseMeshParts = require(ReplicatedStorage.Shared.Config.DefenseMeshParts)
local VoxelMaterials = require(ReplicatedStorage.Shared.Config.VoxelMaterials)
local MapModelBuilder = require(ReplicatedStorage.Shared.MapModelBuilder)
local EnemyAI = require(script.Parent.EnemyAI)

type Boat = {
	model: Model,
	to: Vector3, -- the spawn point it rows to
	position: Vector3,
	direction: Vector3,
	departed: number,
	riders: number,
	arrivedAt: number?,
}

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
local SHORE_DIRECTION = Vector3.new(0, 0, -1) -- the sea lies on the +Z side of every Defense map
local riseChance = 0
local boatChance = 0
local riseColor = Color3.fromRGB(200, 220, 255)
local boats: { Boat } = {}
local boatTemplateReady = false
local random = Random.new()
local mapFolder: Instance? = nil

local function numberIn(folder: Instance, name: string): number
	local value = folder:FindFirstChild(name)
	return if value and value:IsA("NumberValue") then value.Value else 0
end

-- Reads the chances of this map (Map.EnemySpawns) and starts loading the boat model.
function EnemyArrival.setMap(map: Instance, spawns: Instance)
	mapFolder = map
	riseChance = numberIn(spawns, "RiseChance")
	boatChance = numberIn(spawns, "BoatChance")
	local color = spawns:FindFirstChild("RiseColor")
	if color and color:IsA("Color3Value") then
		riseColor = color.Value
	end
	if boatChance > 0 and MapModelBuilder.has(DefenseMeshParts :: any, SETTINGS.boatModel) then
		task.spawn(function()
			local ok, copy = pcall(MapModelBuilder.place, DefenseMeshParts :: any, SETTINGS.boatModel, CFrame.new(), DefenseMapModels.TEXTURE_E)
			if ok then
				copy:Destroy()
				boatTemplateReady = true
			else
				warn(`[EnemyArrival] boat model did not load, using a plain boat: {copy}`)
			end
		end)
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

local function plainBoat(): Model
	local model = Instance.new("Model")
	model.Name = SETTINGS.boatModel
	local hull = Instance.new("Part")
	hull.Name = "Hull"
	hull.Anchored = true
	hull.CanCollide = false
	hull.CanQuery = false
	hull.CanTouch = false
	hull.Material = Enum.Material.WoodPlanks
	hull.Color = Color3.fromRGB(90, 62, 40)
	hull.Size = Vector3.new(4.5, 1.4, 11)
	hull.CFrame = CFrame.new(0, 0.5, 0)
	hull.Parent = model
	model.WorldPivot = CFrame.new()
	return model
end

local function newBoat(to: Vector3): Boat
	local from = to + Vector3.new(0, 0, SETTINGS.boatDistance)
	local direction = Vector3.new(0, 0, -1)
	local model = if boatTemplateReady
		then MapModelBuilder.place(DefenseMeshParts :: any, SETTINGS.boatModel, CFrame.new(), DefenseMapModels.TEXTURE_E)
		else plainBoat()
	model:PivotTo(CFrame.lookAt(from, from + direction))
	model.Parent = mapFolder or workspace
	local boat: Boat = { model = model, to = to, position = from, direction = direction, departed = os.clock(), riders = 0 }
	table.insert(boats, boat)
	return boat
end

-- A boat to `point` that still takes riders, or a new one.
local function boatTo(point: Vector3): Boat
	for _, boat in boats do
		if boat.to == point and not boat.arrivedAt and boat.riders < #SETTINGS.boatSeats and os.clock() - boat.departed < SETTINGS.boatJoinTime then
			return boat
		end
	end
	return newBoat(point)
end

local function seatPosition(boat: Boat, seat: Vector3): Vector3
	return CFrame.lookAt(boat.position, boat.position + boat.direction):PointToWorldSpace(seat)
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

-- Called once for a new enemy that spawned at `point` (an unspread spawn point) at the edge of the sea:
-- it comes in on a boat or climbs out of the water.
function EnemyArrival.begin(enemy: EnemyAI.Enemy, point: Vector3, noBoat: boolean)
	enemy.facing = SHORE_DIRECTION
	if riseChance <= 0 and boatChance <= 0 then
		return
	end
	if not noBoat and random:NextNumber() < boatChance / (boatChance + riseChance) then
		local boat = boatTo((EnemyAI.groundAt(point) or point) - Vector3.new(0, SETTINGS.boatDraft, 0))
		boat.riders += 1
		enemy.state.boat = boat
		enemy.state.seat = SETTINGS.boatSeats[boat.riders]
		enemy.facing = boat.direction
		enemy.feet = seatPosition(boat, enemy.state.seat)
	else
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
	local boat = enemy.state.boat :: Boat?
	if boat then
		if boat.arrivedAt then
			-- Over the bow onto the shore.
			local off = seatPosition(boat, enemy.state.seat :: Vector3)
			local shore = off + boat.direction * SETTINGS.stepAshore
			enemy.state.rise = {
				from = off,
				to = EnemyAI.groundAt(shore) or shore,
				depth = 0,
				color = riseColor,
				time = SETTINGS.riseTime,
				over = true,
			} :: Rise
			enemy.state.boat = nil
			enemy.state.seat = nil
		else
			enemy.feet = seatPosition(boat, enemy.state.seat :: Vector3)
			enemy.facing = boat.direction
		end
		EnemyAI.place(enemy)
		return true
	end
	local rise = enemy.state.rise :: Rise?
	if rise then
		stepRise(enemy, rise, dt)
		return true
	end
	return false
end

-- Removes the boats (end of a match).
function EnemyArrival.clear()
	for _, boat in boats do
		boat.model:Destroy()
	end
	table.clear(boats)
end

RunService.Heartbeat:Connect(function(dt: number)
	local now = os.clock()
	for i = #boats, 1, -1 do
		local boat = boats[i]
		if boat.arrivedAt then
			local sinking = now - boat.arrivedAt - SETTINGS.boatWait
			if sinking > SETTINGS.boatSinkTime then
				boat.model:Destroy()
				table.remove(boats, i)
			elseif sinking > 0 then
				local pos = boat.to - Vector3.new(0, sinking / SETTINGS.boatSinkTime * SETTINGS.boatSinkDepth, 0)
				boat.model:PivotTo(CFrame.lookAt(pos, pos + boat.direction) * CFrame.Angles(math.rad(sinking * 8), 0, 0))
			end
		else
			local left = boat.to - boat.position
			local move = SETTINGS.boatSpeed * dt
			if left.Magnitude <= move then
				boat.position = boat.to
				boat.arrivedAt = now
			else
				boat.position += left.Unit * move
			end
			local bob = math.sin(now * 2.2 + i) * SETTINGS.boatBob
			local pos = boat.position + Vector3.new(0, bob, 0)
			boat.model:PivotTo(CFrame.lookAt(pos, pos + boat.direction) * CFrame.Angles(0, 0, math.rad(bob * 6)))
		end
	end
end)

return EnemyArrival
