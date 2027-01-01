--!strict
-- Spawns enemies, runs their role behaviour every frame and hands out coins when they die.
-- Shared by the Defense and Story places; the place tells it the enemy names (theme), the
-- difficulty and the goal (see EnemyService.configure and EnemyService.setGoal).
--   * One module per role in ./Roles; a theme only changes the name (and later the model).
--   * Never more than Enemies.maxAlive enemies at the same time.
--   * A kill gives coins to everyone in the server (the group) and shows a message on the left.
--   * In Studio, the enemy test panel (EnemyTestPanelController) spawns enemies on request.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Bosses = require(ReplicatedStorage.Shared.Config.Bosses)
local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)
local Studio = require(ReplicatedStorage.Shared.Config.Studio)
local GameState = require(ReplicatedStorage.Shared.GameState)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Sounds = require(ReplicatedStorage.Shared.Config.Sounds)
local PotionService = require(script.Parent.PotionService)
local WorldSound = require(script.Parent.WorldSound)
local EnemyArrival = require(script.Parent.EnemyArrival)
local DataService = require(script.Parent.Parent.Common.DataService)
local CombatService = require(script.Parent.CombatService)
local EnemyAI = require(script.Parent.EnemyAI)
local EnemyPath = require(script.Parent.EnemyPath)
local EnemyRoute = require(script.Parent.EnemyRoute)
local WalkGraph = require(script.Parent.WalkGraph)
local BossAttacks = require(script.Parent.BossAttacks)
local BossTricks = require(script.Parent.BossTricks)
local EnemyModels = require(script.Parent.EnemyModels)
local EnemySpeed = require(script.Parent.EnemySpeed)

local ENEMY_TAG = "Enemy"
local FOLDER_NAME = "Enemies"
local MIX_SPAWN_DELAY = 0.3 -- seconds between enemies of a test "Mix"

export type Role = {
	step: (enemy: EnemyAI.Enemy, dt: number) -> (),
	spawnHeight: number?, -- studs above the ground at spawn (flyers)
	onDeath: ((enemy: EnemyAI.Enemy, killer: Player?) -> ())?, -- e.g. the Exploder's blast
}

local roles: { [string]: Role } = {}
for _, module in script.Parent.Roles:GetChildren() do
	if module:IsA("ModuleScript") then
		roles[module.Name] = (require :: any)(module)
	end
end


local EnemyService = {}

-- Fires (model: Model, roleId: string, killer: Player?, coins: number) when an enemy dies; coins is
-- what each player got (0 when it blew itself up). Waves listen to it.
EnemyService.Killed = Instance.new("BindableEvent")

local alive: { [Model]: EnemyAI.Enemy } = {}
local aliveCount = 0
local names: { [string]: string } = {}
local difficulty: Difficulty.DifficultyConfig = Difficulty.list[Difficulty.default]
local NO_SCALING: Difficulty.Scaling = { health = 1, damage = 1, coins = 1 }
local scaling = NO_SCALING -- of the Defense location or story stage
local waveScaling = NO_SCALING -- on top of `scaling`, for enemies that spawn from now on (setWaveScaling)
local bossScale = 1 -- on the boss's health and coins (setBossScale)
local expectedPlayers = 1 -- co-op: how many players the lobby sent along (see setExpectedPlayers)
local spawnPoints: { Vector3 } = {}
local frontPoints: { [number]: boolean } = {} -- indexes in spawnPoints that lie in Map.EnemySpawns.Front (EnemyArrival)
local holePoints: { [number]: Color3 } = {} -- indexes in spawnPoints in Map.EnemySpawns.Holes whose enemies rise out (splash colour)
local glow: Enemies.EnemyGlow? = nil -- light round every enemy (setGlow)
local dropHeight = 0 -- studs: enemies from a spawn point fall in from this high (Map.EnemySpawns.DropHeight)
local folder: Folder
local random = Random.new()

-- Sets the enemy names of this location or island (role id -> name), the difficulty id and the
-- extra multipliers (DefenseLocations.scaling or StoryStages.scaling; default none).
function EnemyService.configure(enemyNames: { [string]: string }, difficultyId: string, newScaling: Difficulty.Scaling?)
	names = enemyNames
	local chosen = Difficulty.list[difficultyId]
	assert(chosen, `Unknown difficulty "{difficultyId}": see Config/Difficulty.luau`)
	difficulty = chosen
	scaling = newScaling or NO_SCALING
end

-- Endless mode: enemies that spawn from now on are this much stronger (nil = normal).
function EnemyService.setWaveScaling(newScaling: Difficulty.Scaling?)
	waveScaling = newScaling or NO_SCALING
end

-- Defense levels: how much of its health and coins the boss of this level has.
function EnemyService.setBossScale(newScale: number)
	bossScale = newScale
end

-- How many players this match is for (teleport data `party`). Enemy health goes up by
-- Difficulty.coopHealthPerPlayer for every player beyond the first; the players actually in the
-- server count too when there are more of them.
function EnemyService.setExpectedPlayers(count: number)
	expectedPlayers = math.max(1, count)
end

local function coopHealthScale(): number
	local count = math.max(expectedPlayers, #Players:GetPlayers())
	return 1 + Difficulty.coopHealthPerPlayer * (count - 1)
end

-- A soft light round every enemy from now on (nil = none), so they can be seen coming in the dark.
function EnemyService.setGlow(newGlow: Enemies.EnemyGlow?)
	glow = newGlow
end

-- Where enemies walk to when no player is near, and what happens when they hit it.
function EnemyService.setGoal(goal: EnemyAI.Goal?)
	EnemyAI.setGoal(goal)
end

-- The points enemies spawn around (if not set: every part in workspace.Map.EnemySpawns).
function EnemyService.setSpawnPoints(points: { Vector3 })
	spawnPoints = points
end

function EnemyService.count(): number
	return aliveCount
end

function EnemyService.getName(roleId: string): string
	return names[roleId] or Enemies.roles[roleId].displayName
end

local function fadeAway(model: Model)
	local tweenInfo = TweenInfo.new(Enemies.corpseTime)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanQuery = false
			if part.Transparency < 1 then
				TweenService:Create(part, tweenInfo, { Transparency = 1 }):Play()
			end
		end
	end
	local pivot = model:GetPivot()
	model:PivotTo(pivot * CFrame.Angles(math.rad(-80), 0, 0) + Vector3.new(0, -0.5, 0)) -- falls over
	task.delay(Enemies.corpseTime, function()
		model:Destroy()
	end)
end

-- Gives every player in the server the kill coins and counts the kill for the killer. Returns the coins.
local function rewardGroup(enemy: EnemyAI.Enemy, killer: Player?): number
	local coins = math.floor(enemy.config.coins * enemy.coinMultiplier + 0.5)
	local text = if killer then `{killer.DisplayName} versloeg {enemy.displayName}` else `{enemy.displayName} verslagen`
	for _, player in Players:GetPlayers() do
		local own = PotionService.coins(player, coins)
		DataService.addCoins(player, own)
		Remotes.get("Toast"):FireClient(player, `{text}  +{NumberFormat.short(own)}`, GameState.AnnouncementKinds.Good)
	end
	if killer then
		DataService.addKill(killer)
	end
	return coins
end

local function onDeath(enemy: EnemyAI.Enemy, killer: Player?)
	local model = enemy.model
	if alive[model] == nil then
		return
	end
	alive[model] = nil
	aliveCount -= 1
	CollectionService:RemoveTag(model, ENEMY_TAG)
	local coins = if enemy.noReward then 0 else rewardGroup(enemy, killer)
	EnemyService.Killed:Fire(model, enemy.roleId, killer, coins)
	if enemy.roleId == "Boss" then
		WorldSound.play("BossDeath", enemy.feet)
	elseif enemy.roleId ~= "Exploder" then -- its blast is the sound
		WorldSound.play("EnemyDeath", enemy.feet, Sounds.deathPitch[enemy.roleId])
	end
	local onRoleDeath = roles[enemy.roleId].onDeath
	if onRoleDeath then
		onRoleDeath(enemy, killer)
	end
	fadeAway(model)
end

-- A spot near a random spawn point, and that point when it is one at the front (for EnemyArrival).
local function randomSpawnPoint(): (Vector3, Vector3?, Color3?)
	if #spawnPoints == 0 then
		return Vector3.zero, nil, nil
	end
	local index = random:NextInteger(1, #spawnPoints)
	local point = spawnPoints[index]
	local angle = random:NextNumber(0, 2 * math.pi)
	local distance = random:NextNumber(0, Enemies.spawnSpread)
	local hole = holePoints[index]
	if hole then
		return point, nil, hole -- out of the middle of the hole, crack or grave
	end
	return point + Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance), if frontPoints[index] then point else nil, nil
end

-- Spawns an enemy of this role at `position` (nil = a random spawn point).
-- Returns nil when Enemies.maxAlive enemies are already alive.
function EnemyService.spawn(roleId: string, position: Vector3?, heldFacing: Vector3?): Model?
	local config = Enemies.roles[roleId]
	local role = roles[roleId]
	assert(config, `Unknown enemy role "{roleId}": add it to Config/Enemies.luau`)
	assert(role, `Enemy role "{roleId}" has no behaviour module in match/server/Roles`)
	if aliveCount >= Enemies.maxAlive then
		return nil
	end

	local isBoss = roleId == "Boss" or roleId == "BossCopy"
	local model, offset = EnemyModels.build(roleId)
	local bossConfig: Bosses.BossConfig? = nil
	local displayName = EnemyService.getName(if isBoss then "Boss" else roleId)
	local healthMultiplier = difficulty.enemyHealth * scaling.health * waveScaling.health * coopHealthScale()
	local health = config.maxHealth * healthMultiplier
	if isBoss then
		local bossId = ReplicatedStorage:GetAttribute(GameState.Attributes.BossId)
		local boss = (if typeof(bossId) == "string" then Bosses.list[bossId] else nil) or Bosses.list[Bosses.default]
		health *= boss.healthScale * bossScale * (scaling.bossHealth or 1)
		bossConfig = boss
		if boss.attackRange or boss.speedScale then
			config = table.clone(config)
			config.attackRange = boss.attackRange or config.attackRange
			config.walkSpeed *= boss.speedScale or 1
		end
		model:SetAttribute(Bosses.WEAK_POINT_MARGIN_ATTRIBUTE, boss.weakPointMargin)
		local shield = model:FindFirstChild(Enemies.shieldPartName)
		if shield and boss.shieldHits then
			shield:SetAttribute(Enemies.shieldHitsAttribute, boss.shieldHits)
		end
	end

	local humanoid = Instance.new("Humanoid")
	humanoid.RequiresNeck = false
	humanoid.BreakJointsOnDeath = false
	humanoid.EvaluateStateMachine = false -- only health and name, no physics
	humanoid.MaxHealth = health
	humanoid.Health = health
	humanoid.DisplayName = displayName
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff -- match/client/EnemyHealthBarController draws it
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.Parent = model

	local start, frontPoint, holeSplash = randomSpawnPoint()
	if position then
		start, frontPoint, holeSplash = position, nil, nil
	end
	local feet = EnemyAI.groundAt(start) or start
	feet += Vector3.new(0, role.spawnHeight or 0, 0)
	local landing: Vector3? = nil
	if position == nil and dropHeight > 0 and not role.spawnHeight and roleId ~= "Boss" then
		landing = feet
		feet += Vector3.new(0, dropHeight, 0)
	end
	local goal = EnemyAI.getGoal()
	local towards = if goal then goal.position - feet else Vector3.new(0, 0, -1)
	local flatTowards = Vector3.new(towards.X, 0, towards.Z)
	local spreadAngle = random:NextNumber(0, 2 * math.pi)
	local spread = random:NextNumber(0, Enemies.goalSpread)

	local enemy: EnemyAI.Enemy = {
		model = model,
		humanoid = humanoid,
		roleId = roleId,
		config = config,
		displayName = displayName,
		damageMultiplier = difficulty.enemyDamage * scaling.damage * waveScaling.damage * (if bossConfig then bossConfig.damageScale or 1 else 1),
		healthMultiplier = healthMultiplier,
		coinMultiplier = difficulty.coins * scaling.coins * waveScaling.coins * (if roleId == "Boss" then bossScale else 1),
		feet = feet,
		facing = if flatTowards.Magnitude > 0.01 then flatTowards.Unit else Vector3.new(0, 0, -1),
		offset = offset,
		goalOffset = Vector3.new(math.cos(spreadAngle) * spread, 0, math.sin(spreadAngle) * spread),
		target = nil,
		nextThink = 0,
		lastAttack = 0,
		noReward = false,
		state = {},
	}
	if heldFacing then
		enemy.state.held = true -- waits until EnemyService.release (a zombie in a cell)
		enemy.facing = heldFacing
		model:SetAttribute(GameState.EnemyAttributes.Guarded, true)
	elseif position == nil and not role.spawnHeight and roleId ~= "BossCopy" and EnemyArrival.arrive(enemy) then
		-- in the metro, a boulder, a ufo...: its passenger state moves it
	elseif landing then
		enemy.state.dropTo = landing
		enemy.state.dropSpeed = 0
	elseif frontPoint and not role.spawnHeight then
		EnemyArrival.begin(enemy) -- climbs out of the ground
	elseif holeSplash and not role.spawnHeight and roleId ~= "Boss" then
		EnemyArrival.rise(enemy, holeSplash) -- climbs out of a manhole, crack, ice hole or grave
	elseif position and not role.spawnHeight and not isBoss then
		EnemyArrival.riseFromGround(enemy) -- Story: out of the sand, mud or water it appears on
	end

	model:SetAttribute(GameState.EnemyAttributes.Role, if isBoss then "Boss" else roleId)
	local root = model:FindFirstChild("HumanoidRootPart")
	local glowRange = if bossConfig then bossConfig.glowRange else 1 -- nil = none (the real bosses)
	if glow and root and glowRange then
		local light = Instance.new("PointLight")
		light.Name = "EnemyGlow"
		light.Color = glow.color
		light.Range = glow.range * glowRange
		light.Brightness = glow.brightness
		light.Shadows = false
		light.Parent = root
	end
	local walkSpeed = config.walkSpeed * (scaling.speed or 1)
	if scaling.topSpeed then
		walkSpeed = math.min(walkSpeed, math.max(scaling.topSpeed, config.walkSpeed))
	end
	model:SetAttribute(GameState.EnemyAttributes.BaseWalkSpeed, walkSpeed)
	EnemyAI.place(enemy)
	model.Parent = folder
	CollectionService:AddTag(model, ENEMY_TAG)
	-- A new Humanoid makes the Torso solid once, which would push players around.
	task.defer(function()
		local torso = model:FindFirstChild("Torso")
		if torso and torso:IsA("BasePart") then
			torso.CanCollide = false
		end
	end)
	EnemySpeed.refresh(model)

	alive[model] = enemy
	aliveCount += 1
	return model
end

-- An enemy spawned with `heldFacing` stands still and cannot be hurt until this.
function EnemyService.release(model: Model)
	local enemy = alive[model]
	if enemy and enemy.state.held then
		enemy.state.held = nil
		model:SetAttribute(GameState.EnemyAttributes.Guarded, false)
	end
end

-- Another body of the boss `owner` (match/server/BossTricks), without coins. A fake one has no weak points.
local function spawnCopy(owner: EnemyAI.Enemy, position: Vector3, options: BossTricks.CopyOptions): EnemyAI.Enemy?
	local model = EnemyService.spawn("BossCopy", position)
	local copy = if model then alive[model] else nil
	if not model or not copy then
		return nil
	end
	copy.noReward = true
	copy.damageMultiplier = owner.damageMultiplier * options.damage
	copy.facing = owner.facing
	copy.state.fake = options.fake
	copy.humanoid.MaxHealth = options.health
	copy.humanoid.Health = options.health
	if options.scale ~= 1 then
		model:SetAttribute(GameState.EnemyAttributes.BodyScale, options.scale)
		model:ScaleTo(options.scale)
		copy.offset = copy.offset.Rotation + copy.offset.Position * options.scale
	end
	if options.fake then
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") and part:GetAttribute(Bosses.WEAK_POINT_ATTRIBUTE) == true then
				part:SetAttribute(Bosses.WEAK_POINT_ATTRIBUTE, nil)
				part.Material = Enum.Material.SmoothPlastic
				part.Color = Color3.new(0.08, 0.08, 0.1)
			end
		end
	end
	EnemyAI.place(copy)
	return copy
end

-- Removes every enemy at once (no coins).
function EnemyService.clear()
	for model in alive do
		model:Destroy()
	end
	table.clear(alive)
	aliveCount = 0
	EnemyArrival.clear()
end

local function step(dt: number)
	for _, enemy in alive do
		if enemy.humanoid.Health <= 0 or not enemy.model.Parent then
			onDeath(enemy, nil)
		elseif enemy.state.held then
			continue
		elseif enemy.state.dropTo then
			-- Falling in from the clouds or over the edge of the pit: no walking or attacking yet.
			local landing = enemy.state.dropTo :: Vector3
			enemy.state.dropSpeed += Enemies.dropGravity * dt
			local y = enemy.feet.Y - enemy.state.dropSpeed * dt
			if y <= landing.Y then
				enemy.feet = landing
				enemy.state.dropTo = nil
			else
				enemy.feet = Vector3.new(landing.X, y, landing.Z)
			end
			EnemyAI.place(enemy)
		elseif not EnemyArrival.step(enemy, dt) then
			roles[enemy.roleId].step(enemy, dt)
		end
	end
end

local function onDevSpawn(_player: Player, request: any)
	if typeof(request) ~= "string" then
		return
	end
	if request == "Clear" then
		EnemyService.clear()
	elseif request == "Mix" then
		local roleIds = table.clone(Studio.enemyTestRoles)
		local bossIndex = table.find(roleIds, "Boss")
		if bossIndex then
			table.remove(roleIds, bossIndex)
		end
		for i = 1, Studio.enemyTestMixCount do
			task.delay((i - 1) * MIX_SPAWN_DELAY, function()
				EnemyService.spawn(roleIds[random:NextInteger(1, #roleIds)])
			end)
		end
	elseif table.find(Studio.enemyTestRoles, request) then
		EnemyService.spawn(request)
	end
end

function EnemyService:Init()
	BossAttacks.setSpawner(EnemyService.spawn) -- bosses that summon enemies
	BossTricks.setCopySpawner(spawnCopy)
	folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	folder.Parent = workspace
end

function EnemyService:Start()
	-- The map may be cloned in later (Defense: once the location is known).
	local function useMap(map: Instance)
		EnemyAI.setGround({ map, workspace.Terrain })
		EnemyRoute.setMoat(map:FindFirstChild("Moat"))
		WalkGraph.setMap(map)
		EnemyPath.setMap(map, WalkGraph.active())
		local spawns = map:FindFirstChild("EnemySpawns")
		if spawns and #spawnPoints == 0 then
			local drop = spawns:FindFirstChild("DropHeight")
			dropHeight = if drop and drop:IsA("NumberValue") then drop.Value else 0
			for _, part in spawns:GetDescendants() do
				if part:IsA("BasePart") then
					table.insert(spawnPoints, part.Position)
					local group = part.Parent
					if group and group.Name == "Front" then
						frontPoints[#spawnPoints] = true
					elseif group and group.Name == "Holes" then
						-- StringValue Mode "rise" (climb out) or "walk"; Color3Value Splash
						local mode = group:FindFirstChild("Mode")
						local splash = group:FindFirstChild("Splash")
						if mode and mode:IsA("StringValue") and mode.Value == "rise" then
							holePoints[#spawnPoints] = if splash and splash:IsA("Color3Value") then splash.Value else Color3.new(0.5, 0.5, 0.5)
						end
					end
				end
			end
			EnemyArrival.setMap(map, spawns)
		end
	end
	local map = workspace:FindFirstChild("Map")
	if map then
		useMap(map)
	else
		local connection: RBXScriptConnection
		connection = workspace.ChildAdded:Connect(function(child)
			if child.Name == "Map" then
				connection:Disconnect()
				task.defer(useMap, child) -- after the whole map is parented
			end
		end)
	end

	CombatService.EnemyKilled.Event:Connect(function(model: Model, attacker: Player?)
		local enemy = alive[model]
		if enemy then
			onDeath(enemy, attacker)
		end
	end)
	RunService.Heartbeat:Connect(step)

	if RunService:IsStudio() and Studio.enemyTestPanel then
		Remotes.get("DevSpawnEnemy").OnServerEvent:Connect(onDevSpawn)
	end
end

return EnemyService
