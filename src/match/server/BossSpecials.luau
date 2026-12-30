--!strict
-- The own attacks of the big bosses (Config/BossSpecials), called like those in BossAttacks. The server
-- decides who is hurt; what you see is drawn by match/client/BossSpecialFx, and what happens to your own
-- body or screen (pulled, floating, blinded) by match/client/BossSpecialController, both from the folders
-- BlockFx.show puts in the world. The light keeper steers the beam and cannot walk: attacks that ask
-- everyone to do something leave them alone.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Bosses = require(ReplicatedStorage.Shared.Config.Bosses)
local GameState = require(ReplicatedStorage.Shared.GameState)
local LaserPath = require(ReplicatedStorage.Shared.LaserPath)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local BlockFx = require(script.Parent.BlockFx)
local BossAttacks = require(script.Parent.BossAttacks)
local BossTricks = require(script.Parent.BossTricks)
local CombatService = require(script.Parent.CombatService)
local EnemyAI = require(script.Parent.EnemyAI)
local EnemyRoute = require(script.Parent.EnemyRoute)
local WorldSound = require(script.Parent.WorldSound)

type Enemy = EnemyAI.Enemy

local PlayerAttr = GameState.PlayerAttributes
local HIT_HEIGHT = 8 -- studs above the ground that an attack over the ground still hits
local PATCH = 5 -- studs of ground per piece of a strip
local TOWER_ROOM = 16 -- studs round the middle of the lighthouse where strips and stones stop
local FX_RATE = 0.05 -- seconds between two updates of something that moves on the clients
local SHOT_GAP = 0.12 -- seconds: all pellets of one shot count once
local PATH_STEP = 3 -- studs between two looks at the ground for the wandering light
local PATH_TRIES = 12

local BossSpecials = {}

local function alive(enemy: Enemy): boolean
	return enemy.humanoid.Health > 0 and enemy.model.Parent ~= nil
end

local function hurt(enemy: Enemy, player: Player, damage: number)
	EnemyAI.damagePlayer(player, damage * enemy.damageMultiplier)
end

-- Everyone alive who can walk, with their root part.
local function fighters(): { [Player]: BasePart }
	local found = {}
	for _, player in Players:GetPlayers() do
		local root = EnemyAI.playerBody(player)
		if root and player:GetAttribute(PlayerAttr.IsLightKeeper) ~= true then
			found[player] = root
		end
	end
	return found
end

-- Calls `step` every frame for `duration` seconds, then `finish`; at once when the boss falls (false).
local function during(enemy: Enemy, duration: number, step: ((time: number, dt: number) -> ())?, finish: (completed: boolean) -> ())
	local started = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function(dt: number)
		local time = os.clock() - started
		local living = alive(enemy)
		if not living or time >= duration then
			connection:Disconnect()
			finish(living)
		elseif step then
			step(time, dt)
		end
	end)
end

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

local function nearTower(point: Vector3): boolean
	local middle = EnemyRoute.getMoat()
	return middle ~= nil and flat(point - middle).Magnitude < TOWER_ROOM
end

-- Points on the ground every `step` studs from `from` along `direction`, until the lighthouse.
local function groundLine(from: Vector3, direction: Vector3, first: number, length: number, step: number): { Vector3 }
	local points = {}
	local height = from.Y
	for distance = first, length, step do
		local point = from + direction * distance
		local ground = EnemyAI.groundAt(Vector3.new(point.X, height, point.Z))
		if nearTower(point) then
			break
		elseif ground then
			height = ground.Y
			table.insert(points, ground)
		end
	end
	return points
end

-- A red strip over these points; each piece follows the ground.
local function strip(points: { Vector3 }, direction: Vector3, width: number, step: number): { Part }
	local parts = {}
	for index, point in points do
		local next = points[index + 1] or point + direction * step
		local middle = (point + next) / 2 + Vector3.new(0, 0.25, 0)
		if (next - point).Magnitude < step * 1.6 then
			table.insert(parts, BossAttacks.effectPart(
				"BossStrip",
				Vector3.new(width * 2, 0.2, (next - point).Magnitude),
				CFrame.lookAt(middle, middle + next - point),
				Bosses.markerColor,
				Bosses.markerTransparency
			))
		end
	end
	return parts
end

local function clear(parts: { any })
	for _, part in parts do
		part:Destroy()
	end
end

-- Something on the screen or the body of one player.
local function personal(kind: string, player: Player, time: number, attributes: { [string]: any }?): Folder
	local all: { [string]: any } = { Center = Vector3.zero, UserId = player.UserId, Time = time }
	if attributes then
		for name, value in attributes do
			all[name] = value
		end
	end
	return BlockFx.show(kind, all, time)
end

local function eyesOf(enemy: Enemy): Vector3
	local eyes = enemy.model:FindFirstChild("Eyes")
	return if eyes and eyes:IsA("BasePart") then eyes.Position else enemy.feet + Vector3.new(0, enemy.config.size.Y * 0.9, 0)
end

local function middleOf(enemy: Enemy): Vector3
	return enemy.feet + Vector3.new(0, enemy.model:GetExtentsSize().Y * 0.4, 0)
end

-- Magnet --------------------------------------------------------------------------------------------

function BossSpecials.Magnet(enemy: Enemy, _target: Vector3, config: any): number
	local center = enemy.feet
	local total = config.windup + config.hold
	local warning = BossAttacks.marker(center, config.radius)
	local fx = BlockFx.show("Magnet", {
		Center = center, Middle = middleOf(enemy), Color = config.color, Radius = config.range, Time = total,
		Windup = config.windup, Pull = config.pull,
	})
	during(enemy, total, nil, function(completed: boolean)
		warning:Destroy()
		fx:Destroy()
		if not completed then
			return
		end
		WorldSound.play("BossStomp", center)
		BlockFx.ring(center, config.radius, 0.35, config.color, 3, "WaveSpark")
		for player, root in fighters() do
			if EnemyAI.horizontalDistance(root.Position, center) <= config.radius and root.Position.Y - center.Y <= HIT_HEIGHT * 2 then
				hurt(enemy, player, config.damage)
			end
		end
	end)
	return total + 0.6
end

-- FireFlight ----------------------------------------------------------------------------------------

function BossSpecials.FireFlight(enemy: Enemy, target: Vector3, config: any): number
	local home = enemy.feet
	local away = flat(target - home)
	local direction = if away.Magnitude > 0.1 then away.Unit else enemy.facing
	local points = groundLine(home, direction, PATCH, config.length, PATCH)
	local warning = strip(points, direction, config.width, PATCH)
	local reach = math.max(#points * PATCH, PATCH * 2)
	local out = config.hold / 2
	local burning: { Vector3 } = {}
	local fires: { Folder } = {}
	local struck: { [Player]: boolean } = {}
	local lit = 0
	local over = config.windup + config.hold
	during(enemy, over, function(time: number)
		local up = math.clamp((time - config.windup * 0.4) / (config.windup * 0.6), 0, 1)
		local along = 0
		if time > config.windup then
			local t = (time - config.windup) / out
			along = if t <= 1 then t else 2 - t
			enemy.facing = if t <= 1 then direction else -direction
			up = math.min(1, (over - time) / 0.7)
			-- The fire comes down right behind it on the way out.
			while t <= 1.2 and lit < #points and (lit + 1) / #points <= t do
				lit += 1
				local point = points[lit]
				if warning[lit] then
					warning[lit]:Destroy()
				end
				table.insert(burning, point)
				table.insert(fires, BlockFx.show("FirePatch", { Center = point, Color = config.color, Radius = config.width, Turn = CFrame.lookAlong(Vector3.zero, direction) }))
				for player, root in fighters() do
					if not struck[player] and EnemyAI.horizontalDistance(root.Position, point) <= config.width and math.abs(root.Position.Y - point.Y) <= HIT_HEIGHT then
						struck[player] = true
						hurt(enemy, player, config.damage)
					end
				end
			end
		end
		enemy.feet = home + direction * (reach * along) + Vector3.new(0, config.height * math.sin(up * math.pi / 2), 0)
		EnemyAI.place(enemy)
	end, function(completed: boolean)
		clear(warning)
		if completed then
			enemy.feet = home
			enemy.facing = direction
			EnemyAI.place(enemy)
			WorldSound.play("BossStomp", home)
		end
	end)
	task.delay(config.windup, function()
		if alive(enemy) then
			WorldSound.play("BossCharge", home)
		end
	end)
	-- The strip keeps burning when it has landed again (or has fallen).
	task.spawn(function()
		local ends = os.clock() + config.windup + out + config.burnTime
		while os.clock() < ends do
			task.wait(config.tick)
			for player, root in fighters() do
				for _, point in burning do
					if EnemyAI.horizontalDistance(root.Position, point) <= config.width * 0.8 and math.abs(root.Position.Y - point.Y) <= 5 then
						hurt(enemy, player, config.burnDamage)
						break
					end
				end
			end
		end
		clear(fires)
	end)
	return over + 0.5
end

-- ZeroGravity ---------------------------------------------------------------------------------------

-- A place to stand near `from`, not in the moat.
local function spotNear(from: Vector3, near: number, far: number, taken: { Vector3 }, room: number, random: Random): Vector3?
	for _ = 1, 16 do
		local angle, away = random:NextNumber(0, math.pi * 2), random:NextNumber(near, far)
		local point = from + Vector3.new(math.cos(angle) * away, 0, math.sin(angle) * away)
		local ground = EnemyAI.groundAt(point)
		if ground and math.abs(ground.Y - from.Y) <= 6 and not EnemyRoute.inDitch(ground) and not nearTower(ground) then
			local free = true
			for _, other in taken do
				free = free and EnemyAI.horizontalDistance(other, ground) >= room
			end
			if free then
				return ground
			end
		end
	end
	return nil
end

function BossSpecials.ZeroGravity(enemy: Enemy, _target: Vector3, config: any): number
	local random = Random.new()
	local spots: { Vector3 } = {}
	local fx: { Folder } = {}
	for _, root in fighters() do
		for n = 1, config.circles do
			local spot = spotNear(root.Position, config.near, config.far, spots, config.radius * 2, random)
			if not spot and n == 1 then
				spot = EnemyAI.groundAt(root.Position) -- nowhere else to go
			end
			if spot then
				table.insert(spots, spot)
				table.insert(fx, BlockFx.disc(spot, config.radius, config.color, 0.4))
				table.insert(fx, BlockFx.show("Beacon", { Center = spot, Radius = config.radius, Color = config.color }))
			end
		end
	end
	during(enemy, config.windup, nil, function(completed: boolean)
		if not completed then
			clear(fx)
			return
		end
		WorldSound.play("BossLaser", enemy.feet)
		local floating: { Player } = {}
		for player, root in fighters() do
			local safe = false
			for _, spot in spots do
				safe = safe or EnemyAI.horizontalDistance(root.Position, spot) <= config.radius + 0.7
			end
			if not safe then
				table.insert(floating, player)
				personal("Float", player, config.hold, { Speed = config.riseSpeed })
			end
		end
		task.delay(config.hold, function()
			clear(fx)
			task.wait(0.35) -- they fall
			for _, player in floating do
				local root = EnemyAI.playerBody(player)
				if root then
					BlockFx.smoke(EnemyAI.groundAt(root.Position) or root.Position, config.color)
					hurt(enemy, player, config.damage)
				end
			end
			if #floating > 0 then
				WorldSound.play("GiantSlam", enemy.feet)
			end
		end)
	end)
	return config.windup + config.hold + 0.6
end

-- Freeze --------------------------------------------------------------------------------------------

function BossSpecials.Freeze(enemy: Enemy, _target: Vector3, config: any): number
	local last: { [Player]: Vector3 } = {}
	local speeds: { [Player]: number } = {}
	local cold: { [Player]: number } = {}
	local done: { [Player]: boolean } = {}
	local shown = 0
	local storm = BlockFx.show("Snow", { Center = middleOf(enemy), Color = config.color, Radius = 40, Time = config.windup + config.hold })
	during(enemy, config.windup + config.hold, function(time: number, dt: number)
		local show = time - shown >= 0.1
		if show then
			shown = time
		end
		for player, root in fighters() do
			local before = last[player]
			last[player] = root.Position
			if not before or done[player] then
				continue
			end
			local speed = flat(root.Position - before).Magnitude / math.max(dt, 1e-3)
			speeds[player] = (speeds[player] or speed) + (speed - (speeds[player] or speed)) * math.min(1, dt * 6)
			if time < config.windup then
				continue
			end
			local change = if speeds[player] < config.minSpeed then dt / config.coldTime else -dt * 2
			cold[player] = math.clamp((cold[player] or 0) + change, 0, 1)
			if show then
				player:SetAttribute(PlayerAttr.BossCold, math.round(cold[player] * 10) / 10)
			end
			if cold[player] >= 1 then
				done[player] = true
				player:SetAttribute(PlayerAttr.BossCold, 1)
				root.Anchored = true
				BlockFx.show("IceBlock", { Center = root.Position, Color = config.color, Time = config.frozen }, config.frozen)
				WorldSound.play("BossCharge", root.Position)
				hurt(enemy, player, config.damage)
				task.delay(config.frozen, function()
					root.Anchored = false
					player:SetAttribute(PlayerAttr.BossCold, nil)
				end)
			end
		end
	end, function()
		storm:Destroy()
		for player in cold do
			if not done[player] then
				player:SetAttribute(PlayerAttr.BossCold, nil)
			end
		end
	end)
	return config.windup + config.hold -- it does not hit who is frozen
end

-- Grab ----------------------------------------------------------------------------------------------

local function squeeze(enemy: Enemy, player: Player, root: BasePart, config: any)
	local look = flat(root.CFrame.LookVector)
	local ahead = if look.Magnitude > 0.1 then look.Unit else Vector3.zAxis
	local held = root.Position + Vector3.new(0, config.lift, 0)
	local base = root.Position + ahead * config.distance
	local foot = EnemyAI.groundAt(base) or base - Vector3.new(0, 3, 0)
	root.Anchored = true
	root.CFrame = root.CFrame.Rotation + held

	local core = Instance.new("Part")
	core.Name = "TentacleCore"
	core.Size = Vector3.new(4.5, 16, 4.5)
	core.Position = foot + Vector3.new(0, 8, 0)
	core.Transparency = 1
	core.Anchored = true
	core.CanCollide = false
	core.CanTouch = false
	core:SetAttribute(CombatService.SHOOT_TARGET_ATTRIBUTE, true)
	core.Parent = workspace
	local fx = BlockFx.show("Tentacle", { Center = foot, Toward = held, Color = config.color, HitsLeft = config.hits })
	WorldSound.play("BossSummon", foot)
	hurt(enemy, player, config.damage)

	local hits = config.hits
	local lastShot = 0
	local lastSqueeze = os.clock()
	local free = false
	local shots = CombatService.TargetShot.Event:Connect(function(part: BasePart, shooter: Player)
		local now = os.clock()
		if part ~= core or now - lastShot < SHOT_GAP then
			return
		end
		lastShot = now
		hits -= 1
		fx:SetAttribute("HitsLeft", hits)
		Remotes.get("DamageNumber"):FireClient(shooter, core.Position + Vector3.new(0, 4, 0), 0, false, hits)
		if hits <= 0 then
			free = true
			WorldSound.play("ShieldBreak", core.Position)
			BlockFx.smoke(foot, config.color)
		end
	end)
	local started = os.clock()
	while not free and alive(enemy) and os.clock() - started < config.hold and EnemyAI.playerBody(player) == root do
		if os.clock() - lastSqueeze >= config.tick then
			lastSqueeze = os.clock()
			hurt(enemy, player, config.squeeze)
		end
		task.wait()
	end
	shots:Disconnect()
	core:Destroy()
	fx:Destroy()
	if root.Parent then
		root.Anchored = false
	end
end

function BossSpecials.Grab(enemy: Enemy, target: Vector3, config: any): number
	local spot = EnemyAI.groundAt(target) or target
	local warning = BossAttacks.marker(spot, config.radius)
	during(enemy, config.windup, nil, function(completed: boolean)
		warning:Destroy()
		if not completed then
			return
		end
		local caught: Player?, body: BasePart?, best = nil, nil, config.radius
		for player, root in fighters() do
			local distance = EnemyAI.horizontalDistance(root.Position, spot)
			if distance <= best and root.Position.Y - spot.Y <= HIT_HEIGHT then
				caught, body, best = player, root, distance
			end
		end
		WorldSound.play("BossStomp", spot)
		if caught and body then
			task.spawn(function()
				squeeze(enemy, caught, body, config)
				enemy.state.busyUntil = os.clock() + 0.5 -- it stood still as long as it held someone
			end)
		else -- slams on the empty ground
			enemy.state.busyUntil = os.clock() + 1
			BlockFx.show("Tentacle", { Center = spot, Toward = spot + Vector3.new(0, 18, 0), Color = config.color, Time = 0.9 }, 0)
			BlockFx.smoke(spot - Vector3.new(0, 5, 0), config.color)
		end
	end)
	return config.windup + config.hold + 0.5
end

-- Gaze ----------------------------------------------------------------------------------------------

function BossSpecials.Gaze(enemy: Enemy, _target: Vector3, config: any): number
	local eyes = eyesOf(enemy)
	local fx = BlockFx.show("Gaze", { Center = eyes, Color = config.color, Time = config.windup + config.hold, Windup = config.windup })
	local params = LaserPath.params()
	local looked: { [Player]: number } = {}
	local least = math.cos(math.rad(config.angle))
	local flashed = false
	during(enemy, config.windup + config.hold, function(time: number, dt: number)
		if time < config.windup then
			return
		end
		if not flashed then
			flashed = true
			WorldSound.play("BossLaser", eyes)
		end
		for player, root in fighters() do
			local toBoss = flat(eyes - root.Position)
			local look = flat(root.CFrame.LookVector)
			if toBoss.Magnitude > 0.1 and look.Magnitude > 0.1 and look.Unit:Dot(toBoss.Unit) >= least then
				local head = root.Position + Vector3.new(0, 1.5, 0)
				if not workspace:Raycast(head, eyes - head, params) then
					local before = looked[player] or 0
					looked[player] = before + dt
					if before < config.grace and before + dt >= config.grace then
						personal("Blind", player, config.blind, { Color = config.color })
						hurt(enemy, player, config.damage)
					end
				end
			end
		end
	end, function()
		fx:Destroy()
	end)
	return config.windup + config.hold + 0.4
end

-- SoulLight -----------------------------------------------------------------------------------------

-- The way of a light over even ground, as long as possible.
local function wander(from: Vector3, length: number, random: Random): { Vector3 }
	local best: { Vector3 } = { from }
	for _ = 1, PATH_TRIES do
		local angle = random:NextNumber(0, math.pi * 2)
		local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local path = { from }
		while #path * PATH_STEP < length + PATH_STEP do
			local last = path[#path]
			local point = EnemyAI.groundAt(last + direction * PATH_STEP)
			if not point or math.abs(point.Y - last.Y) > 2.5 or EnemyRoute.inDitch(point) or nearTower(point) then
				break
			end
			table.insert(path, point)
		end
		if #path > #best then
			best = path
		end
	end
	return best
end

function BossSpecials.SoulLight(enemy: Enemy, _target: Vector3, config: any): number
	local random = Random.new()
	local total = config.windup + config.hold
	local lights: { { path: { Vector3 }, at: Vector3, fx: Folder } } = {}
	for _, root in fighters() do
		local shared = false
		for _, light in lights do
			shared = shared or EnemyAI.horizontalDistance(light.at, root.Position) <= config.share
		end
		if not shared then
			local at = EnemyAI.groundAt(root.Position) or root.Position
			local fx = BlockFx.show("SoulLight", { Center = at, Color = config.color, Radius = config.radius, Time = total })
			table.insert(lights, { path = wander(at, config.hold * config.speed, random), at = at, fx = fx })
		end
	end
	local dim = BlockFx.show("Dim", { Center = enemy.feet, Time = total }, total)
	local shown, lastTick = 0, config.windup
	during(enemy, total, function(time: number)
		if time < config.windup then
			return
		end
		local steps = (time - config.windup) * config.speed / PATH_STEP
		for _, light in lights do
			local at = math.min(steps, #light.path - 1)
			local index = math.floor(at) + 1
			light.at = light.path[index]:Lerp(light.path[math.min(index + 1, #light.path)], at % 1)
			if time - shown >= FX_RATE then
				light.fx:SetAttribute("Center", light.at)
			end
		end
		if time - shown >= FX_RATE then
			shown = time
		end
		if time - lastTick >= config.tick then
			lastTick = time
			for player, root in fighters() do
				local inside = false
				for _, light in lights do
					inside = inside or EnemyAI.horizontalDistance(root.Position, light.at) <= config.radius
				end
				if not inside then
					hurt(enemy, player, config.damage)
				end
			end
		end
	end, function()
		dim:Destroy()
		for _, light in lights do
			light.fx:Destroy()
		end
	end)
	return config.windup + 1.5
end

-- Boulders ------------------------------------------------------------------------------------------

function BossSpecials.Boulders(enemy: Enemy, target: Vector3, config: any): number
	local home = enemy.feet
	local away = flat(target - home)
	local direction = if away.Magnitude > 0.1 then away.Unit else enemy.facing
	local side = direction:Cross(Vector3.yAxis)
	local half = (config.lanes - 1) / 2
	-- Never where the nearest player stands: you have to move, but not far.
	local gap = Random.new():NextInteger(1, 2) * (if Random.new():NextInteger(0, 1) == 0 then 1 else -1)
	local speed = config.length / config.hold
	local warnings: { Part } = {}
	local stones: { { points: { Vector3 }, from: Vector3 } } = {}
	for lane = -half, half do
		if lane ~= gap then
			local start = home + side * (lane * config.spacing)
			local points = groundLine(start, direction, 4, config.length, PATCH)
			if #points >= 3 then
				for _, part in strip(points, direction, config.radius, PATCH) do
					table.insert(warnings, part)
				end
				table.insert(stones, { points = points, from = start })
			end
		end
	end
	local rolling: { Folder } = {}
	local hit: { [Player]: boolean } = {}
	local begun = false
	during(enemy, config.windup + config.hold, function(time: number)
		if time < config.windup then
			return
		end
		if not begun then
			begun = true
			clear(warnings)
			WorldSound.play("BossCharge", home)
			for _, stone in stones do
				local first = stone.points[1]
				table.insert(rolling, BlockFx.show("Boulder", {
					Center = first, Direction = direction, Color = config.color, Radius = config.radius,
					Speed = speed, Time = (#stone.points - 1) * PATCH / speed,
				}))
			end
		end
		local index = (time - config.windup) * speed / PATCH + 1
		for _, stone in stones do
			local now = stone.points[math.floor(index)]
			local next = stone.points[math.floor(index) + 1]
			if now and next then
				local at = now:Lerp(next, index % 1)
				for player, root in fighters() do
					if not hit[player] and EnemyAI.horizontalDistance(root.Position, at) <= config.radius + 0.8 and math.abs(root.Position.Y - at.Y) <= HIT_HEIGHT then
						hit[player] = true
						hurt(enemy, player, config.damage)
					end
				end
			end
		end
	end, function()
		clear(warnings)
		clear(rolling)
	end)
	return config.windup + config.hold
end

-- StormShield ---------------------------------------------------------------------------------------

function BossSpecials.StormShield(enemy: Enemy, _target: Vector3, config: any): number
	local fx = BlockFx.show("StormShield", {
		Center = middleOf(enemy), Color = config.color, Radius = config.radius, Time = config.windup + config.hold, Windup = config.windup,
	})
	local shocked: { [Player]: number } = {}
	local up = false
	local shots = CombatService.GuardedShot.Event:Connect(function(model: Model, shooter: Player)
		local now = os.clock()
		if not up or model ~= enemy.model or now - (shocked[shooter] or 0) < config.gap then
			return
		end
		shocked[shooter] = now
		local root = EnemyAI.playerBody(shooter)
		if root then
			WorldSound.play("EnchantZap", root.Position)
			personal("Shock", shooter, 0.25, { Color = config.color })
			hurt(enemy, shooter, config.damage)
		end
	end)
	during(enemy, config.windup + config.hold, function(time: number)
		if not up and time >= config.windup then
			up = true
			BossTricks.setGuarded(enemy, true)
			WorldSound.play("BossLaser", enemy.feet)
		end
	end, function(completed: boolean)
		shots:Disconnect()
		fx:Destroy()
		if up and completed then
			BossTricks.setGuarded(enemy, false)
		end
	end)
	return config.windup + config.hold + 0.4
end

-- ShadowHunt ----------------------------------------------------------------------------------------

function BossSpecials.ShadowHunt(enemy: Enemy, _target: Vector3, config: any): number
	type Hunt = { trail: { { time: number, at: Vector3 } }, first: number, hitAt: number }
	local hunts: { [Player]: Hunt } = {}
	local fx: { Folder } = {}
	for player in fighters() do
		hunts[player] = { trail = {}, first = 1, hitAt = -math.huge }
		table.insert(fx, BlockFx.show("Shadow", { Center = enemy.feet, UserId = player.UserId, Delay = config.delay, Windup = config.windup, Color = config.color, Time = config.windup + config.hold }))
	end
	during(enemy, config.windup + config.hold, function(time: number)
		local bodies = fighters()
		for player, hunt in hunts do
			local root = bodies[player]
			if not root then
				continue
			end
			table.insert(hunt.trail, { time = time, at = root.Position })
			while hunt.trail[hunt.first + 1] and hunt.trail[hunt.first + 1].time <= time - config.delay do
				hunt.first += 1
			end
			local shadow = hunt.trail[hunt.first].at
			if time >= config.windup + 0.4 and time - hunt.hitAt >= config.gap
				and EnemyAI.horizontalDistance(shadow, root.Position) <= config.radius
				and math.abs(shadow.Y - root.Position.Y) <= 5 then
				hunt.hitAt = time
				BlockFx.smoke(root.Position - Vector3.new(0, 6, 0), config.color)
				WorldSound.play("BossCharge", root.Position)
				hurt(enemy, player, config.damage)
			end
		end
	end, function()
		clear(fx)
	end)
	return config.windup + 1.5
end

return BossSpecials
