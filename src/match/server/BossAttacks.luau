--!strict
-- The special attacks of bosses (Config/Bosses.attacks). Every attack first shows a red warning on
-- the ground (the caller announces it on screen), then hits. Each function starts the attack in the
-- background and returns how many seconds the boss is busy (it stands still meanwhile).
--   Stomp      - a shockwave ring travels outwards over the ground; jump over it.
--   Laser      - a beam from the eyes sweeps across the ground; walk out of the red line.
--   RocketRain - red circles under every player, then rockets land in them.
--   Charge     - a red lane, then the boss runs along it; step aside.
--   Summon     - red circles around the boss, then enemies of a role appear in them.
-- Bosses.attacks maps an attack id to its kind (one of the above) and its values, so bosses can
-- have their own variants (other names, colours, damage).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Bosses = require(ReplicatedStorage.Shared.Config.Bosses)
local EnemyAI = require(script.Parent.EnemyAI)
local EnemyRoute = require(script.Parent.EnemyRoute)
local WorldSound = require(script.Parent.WorldSound)

local MARKER_HEIGHT = 0.2
local ROCKET_START_HEIGHT = 45 -- studs above the impact
local ROCKET_SIZE = Vector3.new(1.2, 3, 1.2)
local GROUND_HIT_HEIGHT = 6 -- studs above the boss's feet: higher players are not hit by ground attacks
local LASER_BEAM_THICKNESS = 0.8
local DASH_STEP = 2 -- studs between two looks at the ground along a charge
local DASH_MAX_STEP = 3 -- studs the ground may rise or fall in between

local BossAttacks = {}

local function alive(enemy: EnemyAI.Enemy): boolean
	return enemy.humanoid.Health > 0 and enemy.model.Parent ~= nil
end

function BossAttacks.effectPart(name: string, size: Vector3, cframe: CFrame, color: Color3, transparency: number): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Transparency = transparency
	part.Size = size
	part.CFrame = cframe
	part.Parent = workspace
	return part
end

local effectPart = BossAttacks.effectPart

-- A flat red disc on the ground.
function BossAttacks.marker(center: Vector3, radius: number): Part
	return effectPart(
		"BossMarker",
		Vector3.new(MARKER_HEIGHT, radius * 2, radius * 2),
		CFrame.new(center + Vector3.new(0, MARKER_HEIGHT / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Bosses.markerColor,
		Bosses.markerTransparency
	)
end

local marker = BossAttacks.marker

local function fadeAndDestroy(part: BasePart, time: number)
	local tween = TweenService:Create(part, TweenInfo.new(time), { Transparency = 1 })
	tween.Completed:Connect(function()
		part:Destroy()
	end)
	tween:Play()
end

local function scaled(enemy: EnemyAI.Enemy, damage: number): number
	return damage * enemy.damageMultiplier
end

-- Living players whose root is at most GROUND_HIT_HEIGHT above `groundY`, with their root part.
local function groundPlayers(groundY: number): { [Player]: BasePart }
	local found = {}
	for _, player in Players:GetPlayers() do
		local root = EnemyAI.playerBody(player)
		if root and root.Position.Y - groundY <= GROUND_HIT_HEIGHT then
			found[player] = root
		end
	end
	return found
end

-- Horizontal distance from `point` to the segment a-b.
local function distanceToSegment(point: Vector3, a: Vector3, b: Vector3): number
	local p = Vector2.new(point.X, point.Z)
	local a2 = Vector2.new(a.X, a.Z)
	local ab = Vector2.new(b.X, b.Z) - a2
	local t = if ab.Magnitude > 0 then math.clamp((p - a2):Dot(ab) / ab:Dot(ab), 0, 1) else 0
	return (p - (a2 + ab * t)).Magnitude
end

function BossAttacks.Stomp(enemy: EnemyAI.Enemy, _target: Vector3, attack: any): number
	local config = attack :: Bosses.StompConfig
	local center = enemy.feet
	local warning = marker(center, config.radius)
	task.delay(config.windup, function()
		warning:Destroy()
		if not alive(enemy) then
			return
		end
		WorldSound.play("BossStomp", center)
		local ring = effectPart(
			"BossShockwave",
			Vector3.new(MARKER_HEIGHT * 2, 1, 1),
			CFrame.new(center + Vector3.new(0, MARKER_HEIGHT, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			config.color or Bosses.shockwaveColor,
			0.3
		)
		local hit: { [Player]: boolean } = {}
		local started = os.clock()
		local connection: RBXScriptConnection
		connection = RunService.Heartbeat:Connect(function()
			local progress = math.min((os.clock() - started) / config.travelTime, 1)
			local radius = config.radius * progress
			ring.Size = Vector3.new(MARKER_HEIGHT * 2, radius * 2, radius * 2)
			ring.Transparency = 0.3 + 0.6 * progress
			for player, root in groundPlayers(center.Y) do
				local _, humanoid = EnemyAI.playerBody(player)
				local onGround = humanoid ~= nil and humanoid.FloorMaterial ~= Enum.Material.Air
				if not hit[player] and onGround and math.abs(EnemyAI.horizontalDistance(root.Position, center) - radius) <= config.ringWidth then
					hit[player] = true
					EnemyAI.damagePlayer(player, scaled(enemy, config.damage))
				end
			end
			if progress >= 1 then
				connection:Disconnect()
				ring:Destroy()
			end
		end)
	end)
	return config.windup + config.travelTime
end

function BossAttacks.Laser(enemy: EnemyAI.Enemy, target: Vector3, attack: any): number
	local config = attack :: Bosses.LaserConfig
	local feet = enemy.feet
	local toTarget = Vector3.new(target.X - feet.X, 0, target.Z - feet.Z)
	local aim = if toTarget.Magnitude > 0.1 then toTarget.Unit else enemy.facing
	local startAngle = -math.rad(config.sweepAngle) / 2
	local function groundEnd(angle: number): Vector3
		local direction = CFrame.Angles(0, angle, 0):VectorToWorldSpace(aim)
		local point = feet + direction * config.length
		return EnemyAI.groundAt(point) or point
	end
	local function lineCFrame(from: Vector3, to: Vector3): CFrame
		return CFrame.lookAt((from + to) / 2, to)
	end

	-- Warning: a red line where the sweep starts.
	local startEnd = groundEnd(startAngle)
	local warning = effectPart(
		"BossLaserWarning",
		Vector3.new(config.width * 2, MARKER_HEIGHT, (startEnd - feet).Magnitude),
		lineCFrame(feet + Vector3.new(0, MARKER_HEIGHT, 0), startEnd + Vector3.new(0, MARKER_HEIGHT, 0)),
		Bosses.markerColor,
		Bosses.markerTransparency
	)

	task.delay(config.windup, function()
		warning:Destroy()
		if not alive(enemy) then
			return
		end
		WorldSound.play("BossLaser", feet)
		local eyes = enemy.model:FindFirstChild("Eyes")
		local beam = effectPart("BossLaser", Vector3.one, CFrame.identity, config.color or Bosses.laserColor, 0.1)
		local streak = effectPart("BossLaserGround", Vector3.one, CFrame.identity, config.color or Bosses.laserColor, 0.3)
		local hit: { [Player]: boolean } = {}
		local started = os.clock()
		local connection: RBXScriptConnection
		connection = RunService.Heartbeat:Connect(function()
			local progress = math.min((os.clock() - started) / config.sweepTime, 1)
			local finished = progress >= 1 or not alive(enemy)
			local angle = startAngle + math.rad(config.sweepAngle) * progress
			local endPoint = groundEnd(angle)
			local origin = if eyes and eyes:IsA("BasePart") then eyes.Position else feet + Vector3.new(0, enemy.config.size.Y * 0.9, 0)
			beam.Size = Vector3.new(LASER_BEAM_THICKNESS, LASER_BEAM_THICKNESS, (endPoint - origin).Magnitude)
			beam.CFrame = lineCFrame(origin, endPoint)
			streak.Size = Vector3.new(config.width, MARKER_HEIGHT, (endPoint - feet).Magnitude)
			streak.CFrame = lineCFrame(feet + Vector3.new(0, MARKER_HEIGHT, 0), endPoint + Vector3.new(0, MARKER_HEIGHT, 0))
			for player, root in groundPlayers(feet.Y) do
				if not hit[player] and distanceToSegment(root.Position, feet, endPoint) <= config.width then
					hit[player] = true
					EnemyAI.damagePlayer(player, scaled(enemy, config.damage))
				end
			end
			if finished then
				connection:Disconnect()
				beam:Destroy()
				fadeAndDestroy(streak, 0.3)
			end
		end)
	end)
	return config.windup + config.sweepTime
end

function BossAttacks.RocketRain(enemy: EnemyAI.Enemy, _target: Vector3, attack: any): number
	local config = attack :: Bosses.RocketRainConfig
	local random = Random.new()
	local impacts: { Vector3 } = {}
	for _, player in EnemyAI.playersWithin(enemy.feet, math.huge) do
		local root = EnemyAI.playerBody(player)
		if root then
			for i = 1, config.rocketsPerPlayer do
				local offset = if i == 1
					then Vector3.zero
					else Vector3.new(random:NextNumber(-config.spread, config.spread), 0, random:NextNumber(-config.spread, config.spread))
				local point = root.Position + offset
				table.insert(impacts, EnemyAI.groundAt(point) or point)
			end
		end
	end

	-- The rockets land together and overlap: one volley hurts a player once.
	local hit: { [Player]: boolean } = {}
	for _, impact in impacts do
		local warning = marker(impact, config.radius)
		task.delay(config.windup - config.fallTime, function()
			if not alive(enemy) then
				warning:Destroy()
				return
			end
			local size = config.size or ROCKET_SIZE
			local rocket = effectPart("BossRocket", size, CFrame.new(impact + Vector3.new(0, ROCKET_START_HEIGHT, 0)), config.color or Bosses.rocketColor, 0)
			rocket.Material = if config.glowing then Enum.Material.Neon else Enum.Material.Metal
			local fall = TweenService:Create(rocket, TweenInfo.new(config.fallTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				CFrame = CFrame.new(impact + Vector3.new(0, size.Y / 2, 0)),
			})
			fall.Completed:Connect(function()
				rocket:Destroy()
				warning:Destroy()
				local blast = Instance.new("Explosion")
				blast.Position = impact
				blast.BlastRadius = config.radius
				blast.BlastPressure = 0 -- visual only
				blast.DestroyJointRadiusPercent = 0
				blast.Parent = workspace
				for player in groundPlayers(impact.Y) do
					local root = EnemyAI.playerBody(player)
					if root and not hit[player] and EnemyAI.horizontalDistance(root.Position, impact) <= config.radius then
						hit[player] = true
						EnemyAI.damagePlayer(player, scaled(enemy, config.damage))
					end
				end
			end)
			fall:Play()
		end)
	end
	return config.windup
end

-- The way of a charge: points on the ground from the boss towards `direction`, until `length`, a moat,
-- the lighthouse or an edge.
local function dashPath(feet: Vector3, direction: Vector3, length: number): { Vector3 }
	local path = { feet }
	for distance = DASH_STEP, length, DASH_STEP do
		local last = path[#path]
		local point = EnemyAI.groundAt(Vector3.new(feet.X + direction.X * distance, last.Y, feet.Z + direction.Z * distance))
		if not point or math.abs(point.Y - last.Y) > DASH_MAX_STEP or not EnemyRoute.canDash(feet, point) then
			break
		end
		table.insert(path, point)
	end
	return path
end

function BossAttacks.Charge(enemy: EnemyAI.Enemy, target: Vector3, attack: any): number
	local config = attack :: Bosses.ChargeConfig
	local feet = enemy.feet
	local toTarget = Vector3.new(target.X - feet.X, 0, target.Z - feet.Z)
	local direction = if toTarget.Magnitude > 0.1 then toTarget.Unit else enemy.facing
	local path = dashPath(feet, direction, config.length)
	local finish = path[#path]
	local lane = finish - feet
	local reach = lane.Magnitude + config.width
	local warning = effectPart(
		"BossChargeWarning",
		Vector3.new(config.width * 2, MARKER_HEIGHT, reach),
		CFrame.lookAt(feet, feet + (if lane.Magnitude > 0.1 then lane.Unit else direction)) * CFrame.new(0, MARKER_HEIGHT, -reach / 2),
		Bosses.markerColor,
		Bosses.markerTransparency
	)
	local steps = #path - 1
	local runTime = config.dashTime * math.max(steps * DASH_STEP / config.length, 0.2)
	task.delay(config.windup, function()
		warning:Destroy()
		if not alive(enemy) then
			return
		end
		WorldSound.play("BossCharge", feet)
		local hit: { [Player]: boolean } = {}
		local started = os.clock()
		local connection: RBXScriptConnection
		connection = RunService.Heartbeat:Connect(function()
			local progress = math.min((os.clock() - started) / runTime, 1)
			if not alive(enemy) then
				connection:Disconnect()
				return
			end
			local before = enemy.feet
			local at = progress * steps
			local index = math.min(math.floor(at) + 1, #path)
			enemy.feet = path[index]:Lerp(path[math.min(index + 1, #path)], at % 1)
			enemy.facing = direction
			EnemyAI.place(enemy)
			for player, root in groundPlayers(enemy.feet.Y) do
				if not hit[player] and distanceToSegment(root.Position, before, enemy.feet) <= config.width then
					hit[player] = true
					EnemyAI.damagePlayer(player, scaled(enemy, config.damage))
				end
			end
			if progress >= 1 then
				connection:Disconnect()
			end
		end)
	end)
	return config.windup + runTime + 0.4 -- a moment to catch its breath
end

-- Summon spawns through EnemyService, which requires this module (via the Boss role): it hands
-- over its spawn function instead of being required here.
local spawner: ((roleId: string, position: Vector3?) -> Model?)? = nil

function BossAttacks.setSpawner(spawn: (roleId: string, position: Vector3?) -> Model?)
	spawner = spawn
end

function BossAttacks.Summon(enemy: EnemyAI.Enemy, _target: Vector3, attack: any): number
	local config = attack :: Bosses.SummonConfig
	local random = Random.new()
	local points: { Vector3 } = {}
	for i = 1, config.count do
		local angle = (i / config.count) * math.pi * 2 + random:NextNumber(-0.3, 0.3)
		local point = enemy.feet + Vector3.new(math.cos(angle), 0, math.sin(angle)) * config.distance
		table.insert(points, EnemyAI.groundAt(point) or point)
	end
	local warnings = {}
	for _, point in points do
		table.insert(warnings, marker(point, config.markerRadius))
	end
	task.delay(config.windup, function()
		for _, warning in warnings do
			warning:Destroy()
		end
		local spawn = spawner
		if not alive(enemy) or not spawn then
			return
		end
		WorldSound.play("BossSummon", enemy.feet)
		for _, point in points do
			spawn(config.roleId, point)
		end
	end)
	return config.windup
end

return BossAttacks
