--!strict
-- How enemies from a spawn point in the sea in front arrive (Defense): some climb out of the water
-- (or lava, sand, dust: they rise up from below with a splash), some come rowing in on a boat that
-- drops them off at the spawn point. Per map in Map.EnemySpawns: NumberValues RiseChance and
-- BoatChance, Color3Value RiseColor (the splash). Only points in Map.EnemySpawns.Sea count. The
-- other values are in Config/Enemies.arrival. Maps without these values: everyone just walks.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)
local DefenseMapModels = require(ReplicatedStorage.Shared.Config.DefenseMapModels)
local DefenseMeshParts = require(ReplicatedStorage.Shared.Config.DefenseMeshParts)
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

local EnemyArrival = {}

local SETTINGS = Enemies.arrival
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
	emitter.Color = ColorSequence.new(color or riseColor)
	emitter.LightEmission = 0.3
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0.2) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	emitter.Lifetime = NumberRange.new(0.5, 1)
	emitter.Speed = NumberRange.new(6, 12)
	emitter.SpreadAngle = Vector2.new(35, 35)
	emitter.Acceleration = Vector3.new(0, -30, 0)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Rate = 0
	emitter.Parent = part
	part.Parent = mapFolder or workspace
	emitter:Emit(SETTINGS.splashParticles)
	task.delay(2, function()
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

-- Called once for a new enemy that spawned at `point` (an unspread spawn point) in the sea. May set
-- enemy.state.boat or enemy.state.riseTo and move enemy.feet.
function EnemyArrival.begin(enemy: EnemyAI.Enemy, point: Vector3)
	local roll = random:NextNumber()
	if roll < boatChance then
		local boat = boatTo((EnemyAI.groundAt(point) or point) - Vector3.new(0, SETTINGS.boatDraft, 0))
		boat.riders += 1
		enemy.state.boat = boat
		enemy.state.seat = SETTINGS.boatSeats[boat.riders]
		enemy.facing = boat.direction
		enemy.feet = seatPosition(boat, enemy.state.seat)
	elseif roll < boatChance + riseChance then
		enemy.state.riseTo = enemy.feet
		enemy.feet -= Vector3.new(0, SETTINGS.riseDepth, 0)
		splash(enemy.state.riseTo :: Vector3)
	end
end

-- Lets a new enemy climb up out of a hole in the ground (Map.EnemySpawns.Holes: manholes, lava cracks,
-- ice holes, graves) with a splash of `color`.
function EnemyArrival.rise(enemy: EnemyAI.Enemy, color: Color3)
	enemy.state.riseTo = enemy.feet
	enemy.feet -= Vector3.new(0, SETTINGS.riseDepth, 0)
	splash(enemy.state.riseTo :: Vector3, color)
end

-- Moves an enemy that is still arriving. Returns false when it walks on its own (again).
function EnemyArrival.step(enemy: EnemyAI.Enemy, dt: number): boolean
	local boat = enemy.state.boat :: Boat?
	if boat then
		if boat.arrivedAt then
			local off = seatPosition(boat, enemy.state.seat :: Vector3)
			enemy.feet = EnemyAI.groundAt(off) or off
			enemy.state.boat = nil
			enemy.state.seat = nil
		else
			enemy.feet = seatPosition(boat, enemy.state.seat :: Vector3)
			enemy.facing = boat.direction
		end
		EnemyAI.place(enemy)
		return true
	end
	local riseTo = enemy.state.riseTo :: Vector3?
	if riseTo then
		local y = enemy.feet.Y + SETTINGS.riseSpeed * dt
		if y >= riseTo.Y then
			enemy.feet = riseTo
			enemy.state.riseTo = nil
		else
			enemy.feet = Vector3.new(riseTo.X, y, riseTo.Z)
		end
		EnemyAI.place(enemy)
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
