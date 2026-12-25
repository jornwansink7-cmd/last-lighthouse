--!strict
-- The special rules of the level 5 bosses (Config/SpecialBosses, Config/Bosses `trick`), and two attacks
-- that go with them (Config/Bosses.attacks, called like those in BossAttacks):
--   Guard  - the boss cannot be hurt until the glowing sources round the lighthouse are shot to pieces;
--            at half its health they come back once
--   Split  - at half its health it breaks into two smaller bosses that share what is left
--   Dive   - goes under the ground and comes up at a player; a red circle shows where
--   Decoys - three of them, and only the real one has glowing weak points

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Bosses = require(ReplicatedStorage.Shared.Config.Bosses)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local BossAttacks = require(script.Parent.BossAttacks)
local CombatService = require(script.Parent.CombatService)
local EnemyAI = require(script.Parent.EnemyAI)
local EnemyRoute = require(script.Parent.EnemyRoute)
local WorldSound = require(script.Parent.WorldSound)

type Enemy = EnemyAI.Enemy

local Attr = GameState.Attributes
local EnemyAttr = GameState.EnemyAttributes

local SOURCE_BASE = Vector3.new(5, 1.5, 5)
local SOURCE_CORE = Vector3.new(2.6, 6, 2.6)
local SOURCE_SPREAD = math.rad(55) -- between two sources, seen from the lighthouse
local SOURCE_TURN = math.rad(8) -- looks this much further when something stands there
local SOURCE_TRIES = 6
local BESIDE_TURN = math.rad(20) -- looks this much further round the boss for a free place
local PUSH_SPEED = 1.3 -- times its walking speed, for stepping aside
local BESIDE_TRIES = 17
local SHOT_GAP = 0.12 -- seconds: all pellets of one shot count once
local FIELD_MARGIN = 9 -- studs outside the moat where a diving boss may come up
local HIT_HEIGHT = 8 -- studs above the ground that coming up still hits

local BossTricks = {}

export type CopyOptions = { health: number, scale: number, damage: number, fake: boolean }
local copySpawner: ((owner: Enemy, position: Vector3, options: CopyOptions) -> Enemy?)? = nil

-- EnemyService hands over its function, like BossAttacks.setSpawner.
function BossTricks.setCopySpawner(spawn: (owner: Enemy, position: Vector3, options: CopyOptions) -> Enemy?)
	copySpawner = spawn
end

local function alive(enemy: Enemy): boolean
	return enemy.humanoid.Health > 0 and enemy.model.Parent ~= nil
end

local function announce(enemy: Enemy, text: string)
	Remotes.get("BossAlert"):FireAllClients((string.gsub(text, "{boss}", enemy.displayName)))
end

-- A puff of smoke that hides something appearing or going away.
local function smoke(position: Vector3, color: Color3)
	local ball = BossAttacks.effectPart("BossSmoke", Vector3.one * 6, CFrame.new(position + Vector3.new(0, 6, 0)), color, 0.2)
	ball.Shape = Enum.PartType.Ball
	ball.Material = Enum.Material.SmoothPlastic
	local tween = TweenService:Create(ball, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.one * 30, Transparency = 1 })
	tween.Completed:Connect(function()
		ball:Destroy()
	end)
	tween:Play()
end

local function setGuarded(enemy: Enemy, guarded: boolean)
	enemy.model:SetAttribute(EnemyAttr.Guarded, guarded)
	ReplicatedStorage:SetAttribute(Attr.BossGuarded, guarded)
end

-- Guard ---------------------------------------------------------------------------------------------

local function solid(name: string, size: Vector3, position: Vector3, color: Color3, material: Enum.Material, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.Position = position
	part.Color = color
	part.Material = material
	part.Parent = parent
	return part
end

-- Free places on the field round the hill, the middle one in the direction of the boss.
local function sourcePlaces(enemy: Enemy, trick: Bosses.TrickConfig): { Vector3 }
	local center, _, outer = EnemyRoute.getMoat()
	local middle = center or enemy.feet
	local radius = outer + (trick.radius or 16)
	local toBoss = enemy.feet - middle
	local start = math.atan2(toBoss.Z, toBoss.X)
	local count = trick.count or 3
	local places = {}
	for i = 1, count do
		local wanted = start + (i - (count + 1) / 2) * SOURCE_SPREAD
		for try = 0, SOURCE_TRIES do
			local angle = wanted + (if try % 2 == 0 then 1 else -1) * math.ceil(try / 2) * SOURCE_TURN
			local ground = EnemyAI.groundAt(Vector3.new(middle.X + math.cos(angle) * radius, enemy.feet.Y, middle.Z + math.sin(angle) * radius))
			if ground then
				local box = CFrame.new(ground + Vector3.new(0, 5.5, 0))
				if #workspace:GetPartBoundsInBox(box, Vector3.new(6, 7, 6)) == 0 or try == SOURCE_TRIES then
					table.insert(places, ground)
					break
				end
			end
		end
	end
	return places
end

local function guard(enemy: Enemy, trick: Bosses.TrickConfig)
	local places = sourcePlaces(enemy, trick)
	if #places == 0 then
		return
	end
	setGuarded(enemy, true)
	announce(enemy, trick.text)
	local folder = Instance.new("Folder")
	folder.Name = "BossSources"
	folder.Parent = workspace
	local bossRoot = enemy.model.PrimaryPart :: BasePart
	local bossPoint = Instance.new("Attachment")
	bossPoint.Name = "GuardBeam"
	bossPoint.Parent = bossRoot

	local hitsLeft: { [BasePart]: number } = {}
	local lastShot: { [BasePart]: number } = {}
	local left = 0
	for _, place in places do
		local model = Instance.new("Model")
		model.Name = "Source"
		solid("Base", SOURCE_BASE, place + Vector3.new(0, SOURCE_BASE.Y / 2, 0), trick.color:Lerp(Color3.new(), 0.75), Enum.Material.Metal, model)
		local core = solid("SourceCore", SOURCE_CORE, place + Vector3.new(0, SOURCE_BASE.Y + SOURCE_CORE.Y / 2, 0), trick.color, Enum.Material.Neon, model)
		core:SetAttribute(CombatService.SHOOT_TARGET_ATTRIBUTE, true)
		local light = Instance.new("PointLight")
		light.Color = trick.color
		light.Range = 22
		light.Brightness = 0.8
		light.Parent = core
		local top = Instance.new("Attachment")
		top.Position = Vector3.new(0, SOURCE_CORE.Y / 2, 0)
		top.Parent = core
		local beam = Instance.new("Beam")
		beam.Attachment0 = top
		beam.Attachment1 = bossPoint
		beam.Color = ColorSequence.new(trick.color)
		beam.Width0, beam.Width1 = 0.8, 1.6
		beam.LightEmission = 1
		beam.FaceCamera = true
		beam.Transparency = NumberSequence.new(0.35)
		beam.Parent = core
		model.Parent = folder
		hitsLeft[core] = trick.hits or 10
		left += 1
	end

	local connection: RBXScriptConnection
	local function finish()
		connection:Disconnect()
		folder:Destroy()
		bossPoint:Destroy()
	end
	connection = CombatService.TargetShot.Event:Connect(function(part: BasePart, shooter: Player)
		local hits = hitsLeft[part]
		local now = os.clock()
		if not hits or now - (lastShot[part] or 0) < SHOT_GAP then
			return
		end
		lastShot[part] = now
		hits -= 1
		hitsLeft[part] = hits
		Remotes.get("DamageNumber"):FireClient(shooter, part.Position + Vector3.new(0, 4, 0), 0, false, hits)
		if hits > 0 then
			part.Color = trick.color:Lerp(Color3.new(0.15, 0.15, 0.15), 1 - hits / (trick.hits or 10))
			return
		end
		hitsLeft[part] = nil
		left -= 1
		WorldSound.play("ShieldBreak", part.Position)
		smoke(part.Position - Vector3.new(0, 6, 0), trick.color)
		local model = part.Parent
		if model then
			model:Destroy()
		end
		if left > 0 then
			announce(enemy, `Nog {left} van {#places}!`)
			return
		end
		finish()
		if alive(enemy) then
			setGuarded(enemy, false)
			enemy.state.busyUntil = os.clock() + (trick.stun or 3)
			announce(enemy, "{boss} is niet meer beschermd: schieten!")
		end
	end)
	enemy.model.Destroying:Connect(finish)
end

-- Split ---------------------------------------------------------------------------------------------

local function setScale(enemy: Enemy, scale: number)
	local before = enemy.model:GetScale()
	enemy.model:SetAttribute(EnemyAttr.BodyScale, scale)
	enemy.model:ScaleTo(scale)
	enemy.offset = enemy.offset.Rotation + enemy.offset.Position * (scale / before)
end

-- Two places next to the boss, apart from each other: at its sides, or turned further round it when the
-- tower or the moat is there.
local function besideBoss(enemy: Enemy, distance: number): { Vector3 }
	local side = enemy.facing:Cross(Vector3.yAxis)
	local places: { Vector3 } = {}
	for _, sign in { 1, -1 } do
		for try = 0, BESIDE_TRIES do
			local turn = (if try % 2 == 0 then 1 else -1) * math.ceil(try / 2) * BESIDE_TURN
			local offset = CFrame.Angles(0, turn, 0):VectorToWorldSpace(side * (distance * sign))
			local point = EnemyAI.groundAt(enemy.feet + offset)
			local other = places[1]
			if point and EnemyRoute.canStand(point) and not (other and EnemyAI.horizontalDistance(point, other) < distance * 0.9) then
				table.insert(places, point)
				break
			end
		end
	end
	while #places < 2 do
		table.insert(places, enemy.feet)
	end
	return places
end

-- Bodies that belong together do not walk into each other: a body steps aside when another one of its
-- pack is closer than `state.packDistance` (not on a bridge or a hill path: there they queue).
function BossTricks.keepApart(enemy: Enemy, dt: number)
	local push = Vector3.zero
	for _, other: Enemy in enemy.state.pack or {} do
		if other ~= enemy and alive(other) then
			local away = (enemy.feet - other.feet) * Vector3.new(1, 0, 1)
			if away.Magnitude < enemy.state.packDistance then
				push += if away.Magnitude > 0.1 then away.Unit else enemy.facing:Cross(Vector3.yAxis)
			end
		end
	end
	if push.Magnitude < 0.05 then
		return
	end
	local nextFeet = enemy.feet + push.Unit * enemy.humanoid.WalkSpeed * PUSH_SPEED * dt
	local ground = EnemyAI.groundAt(nextFeet)
	if ground and EnemyRoute.canStand(ground) and EnemyRoute.canDash(enemy.feet, ground) then
		enemy.feet = ground
		EnemyAI.place(enemy)
	end
end

local function makePack(bodies: { Enemy }, distance: number)
	for _, body in bodies do
		body.state.pack = bodies
		body.state.packDistance = distance
	end
end

-- The health of the boss stays the sum of both halves, so the bar just goes on. Each half falls when
-- its own share is gone. When the first half falls first, the two change places: the boss lives on in
-- the body of the other half, and the other half falls where the boss stood.
local function split(enemy: Enemy, trick: Bosses.TrickConfig)
	local spawn = copySpawner
	if not spawn then
		return
	end
	announce(enemy, trick.text)
	WorldSound.play("BossRoar", enemy.feet)
	smoke(enemy.feet, trick.color)
	local scale = trick.scale or 0.7
	local places = besideBoss(enemy, trick.radius or 9)
	setScale(enemy, scale)
	enemy.feet = places[1]
	EnemyAI.place(enemy)
	local main = enemy.humanoid
	local twin = spawn(enemy, places[2], { health = main.Health / 2, scale = scale, damage = 1, fake = false })
	if not twin then
		return -- no room for another enemy: it fights on alone, smaller
	end
	makePack({ enemy, twin }, (trick.radius or 9) * 2)
	local now = os.clock()
	enemy.state.busyUntil = now + 1
	twin.state.busyUntil = now + 1
	twin.state.nextSpecial = now + 3.5
	local other = twin.humanoid
	local total = main.Health
	local otherShare = other.Health
	local mainShare = total - otherShare
	local connections: { RBXScriptConnection } = {}
	local function stop()
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
	end
	local function sync()
		if #connections == 0 then
			return
		end
		local otherNow = if twin.model.Parent then math.max(other.Health, 0) else 0
		local otherLoss = otherShare - otherNow
		otherShare = otherNow
		mainShare -= total - main.Health
		total = main.Health
		if total <= 0 then
			stop()
			other.Health = 0
			return
		end
		if mainShare <= 0 and otherShare > 0 then
			stop()
			enemy.feet, twin.feet = twin.feet, enemy.feet
			enemy.facing, twin.facing = twin.facing, enemy.facing
			EnemyAI.place(enemy)
			EnemyAI.place(twin)
			main.Health = otherShare
			other.Health = 0
			WorldSound.play("BossDeath", twin.feet)
			return
		end
		if otherLoss ~= 0 then
			total = math.max(mainShare + otherShare, 0)
			main.Health = total
		end
		if otherShare <= 0 then
			stop()
			WorldSound.play("BossDeath", twin.feet)
		end
	end
	table.insert(connections, main.HealthChanged:Connect(sync))
	table.insert(connections, other.HealthChanged:Connect(sync))
	enemy.model.Destroying:Connect(function()
		stop()
		if twin.model.Parent then
			other.Health = 0
		end
	end)
end

-- Every step of a boss with a trick (Roles/Boss).
function BossTricks.step(enemy: Enemy, trick: Bosses.TrickConfig)
	local state = enemy.state
	local low = enemy.humanoid.Health <= enemy.humanoid.MaxHealth * trick.at
	if trick.kind == "Guard" then
		if not state.guarded then
			state.guarded = 1
			guard(enemy, trick)
		elseif low and state.guarded == 1 and enemy.model:GetAttribute(EnemyAttr.Guarded) ~= true then
			state.guarded = 2
			guard(enemy, trick)
		end
	elseif trick.kind == "Split" and low and not state.divided then
		state.divided = true
		split(enemy, trick)
	end
end

-- Dive ----------------------------------------------------------------------------------------------

-- Where to come up for a player: at their feet on the field, or just outside the moat.
local function surfaceAt(enemy: Enemy, target: Vector3): Vector3
	local center, _, outer = EnemyRoute.getMoat()
	local point = target
	if center then
		local offset = Vector3.new(target.X - center.X, 0, target.Z - center.Z)
		local least = outer + FIELD_MARGIN
		if offset.Magnitude < least then
			local fromBoss = Vector3.new(enemy.feet.X - center.X, 0, enemy.feet.Z - center.Z)
			local direction = if offset.Magnitude > 5 then offset.Unit elseif fromBoss.Magnitude > 0.1 then fromBoss.Unit else Vector3.zAxis
			point = center + direction * least
		end
	end
	return EnemyAI.groundAt(Vector3.new(point.X, enemy.feet.Y, point.Z)) or enemy.feet
end

function BossTricks.Dive(enemy: Enemy, target: Vector3, attack: any): number
	local config = attack :: Bosses.DiveConfig
	local from = enemy.feet
	local depth = enemy.model:GetExtentsSize().Y + 3
	local to = surfaceAt(enemy, target)
	setGuarded(enemy, true) -- nothing reaches it under the ground
	WorldSound.play("BossStomp", from)
	smoke(from - Vector3.new(0, 6, 0), config.color)
	local warning: Part? = nil
	local started = os.clock()
	local up = false
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function()
		local t = os.clock() - started
		if not alive(enemy) then
			connection:Disconnect()
			if warning then
				warning:Destroy()
			end
			return
		end
		if t < config.windup then
			local down = (t / config.windup) ^ 2
			enemy.feet = from - Vector3.new(0, depth * down, 0)
		elseif t < config.windup + config.hidden then
			enemy.feet = to - Vector3.new(0, depth, 0)
			if not warning then
				warning = BossAttacks.marker(to, config.radius)
			end
		else
			if not up then
				up = true
				if warning then
					warning:Destroy()
				end
				WorldSound.play("BossStomp", to)
				smoke(to - Vector3.new(0, 6, 0), config.color)
				for _, player in Players:GetPlayers() do
					local root = EnemyAI.playerBody(player)
					if root and EnemyAI.horizontalDistance(root.Position, to) <= config.radius and root.Position.Y - to.Y <= HIT_HEIGHT then
						EnemyAI.damagePlayer(player, config.damage * enemy.damageMultiplier)
					end
				end
			end
			local rise = math.min((t - config.windup - config.hidden) / config.riseTime, 1)
			enemy.feet = to - Vector3.new(0, depth * (1 - rise) ^ 2, 0)
			if rise >= 1 then
				connection:Disconnect()
				enemy.feet = to
				setGuarded(enemy, false)
			end
		end
		EnemyAI.place(enemy)
	end)
	return config.windup + config.hidden + config.riseTime + 0.6
end

-- Decoys --------------------------------------------------------------------------------------------

function BossTricks.Decoys(enemy: Enemy, _target: Vector3, attack: any): number
	local config = attack :: Bosses.DecoysConfig
	for _, old in enemy.state.decoys or {} do
		old.humanoid.Health = 0
	end
	local decoys: { Enemy } = {}
	enemy.state.decoys = decoys
	task.delay(config.windup, function()
		local spawn = copySpawner
		if not alive(enemy) or not spawn then
			return
		end
		WorldSound.play("BossSummon", enemy.feet)
		local places = besideBoss(enemy, config.distance)
		table.insert(places, enemy.feet)
		local own = table.remove(places, Random.new():NextInteger(1, #places)) :: Vector3
		smoke(own, config.color)
		enemy.feet = own
		EnemyAI.place(enemy)
		for _, place in places do
			smoke(place, config.color)
			local decoy = spawn(enemy, place, { health = enemy.humanoid.MaxHealth * config.health, scale = 1, damage = config.damageScale, fake = true })
			if decoy then
				table.insert(decoys, decoy)
			end
		end
		makePack({ enemy, table.unpack(decoys) }, config.distance)
		local function clear()
			for _, decoy in decoys do
				if alive(decoy) then
					smoke(decoy.feet, config.color)
					decoy.humanoid.Health = 0
				end
			end
		end
		local gone = enemy.model.Destroying:Connect(clear)
		task.delay(config.duration, function()
			gone:Disconnect()
			clear()
		end)
	end)
	return config.windup + 0.4
end

return BossTricks
