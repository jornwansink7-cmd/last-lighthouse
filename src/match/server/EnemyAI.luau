--!strict
-- Shared building blocks for the enemy role modules (./Roles): the enemy record, choosing a
-- target, moving, facing and hitting.
-- Enemies are anchored and moved by the server every frame (no physics, no Humanoid:MoveTo), so
-- they never get stuck, fall over or fall apart. Their speed is humanoid.WalkSpeed, which
-- EnemySpeed lowers in the light beam and when a weapon slows them.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)
local GameState = require(ReplicatedStorage.Shared.GameState)
local StorySearch = require(ReplicatedStorage.Shared.Config.StorySearch)
local EnemyPath = require(script.Parent.EnemyPath)
local EnemyRoute = require(script.Parent.EnemyRoute)
local WalkGraph = require(script.Parent.WalkGraph)
local WorldSound = require(script.Parent.WorldSound)

local ENEMY_TAG = "Enemy"
local ROLE_ATTRIBUTE = GameState.EnemyAttributes.Role
local CLIMBING_ATTRIBUTE = GameState.EnemyAttributes.Climbing
local ATTACKS_ATTRIBUTE = GameState.EnemyAttributes.Attacks

-- Someone on the players' side who is not a player (Story: the survivors). The owner keeps the
-- record up to date; enemies only go for allies that are `active`.
export type Ally = {
	position: Vector3, -- middle of the body
	active: boolean, -- false = left alone (waiting, down)
	hurt: (damage: number) -> (),
}

export type Target = {
	kind: string, -- "Player", "Ally" or "Goal"
	player: Player?,
	ally: Ally?,
	position: Vector3,
}

export type Enemy = {
	model: Model,
	humanoid: Humanoid,
	roleId: string,
	config: Enemies.RoleConfig,
	displayName: string,
	damageMultiplier: number,
	healthMultiplier: number, -- of its health, compared to Config/Enemies (healing and blasts grow along)
	coinMultiplier: number, -- on the coins of its role
	feet: Vector3, -- bottom centre of the body (in the air for flyers)
	facing: Vector3, -- horizontal unit vector the enemy looks along
	offset: CFrame, -- model pivot relative to the feet
	goalOffset: Vector3, -- this enemy's own spot around the goal
	target: Target?,
	nextThink: number,
	lastAttack: number,
	noReward: boolean, -- true when it died by its own doing (Exploder): no coins
	state: { [string]: any }, -- free per-role state (climbing phase, fuse, ...)
}

-- The tower the Climber climbs: a vertical cylinder around `center` (at ground height).
export type ClimbInfo = {
	center: Vector3,
	radius: number, -- tower wall radius in studs
	top: number, -- Y of the floor at the top (the gallery) where it sits
	edgeRadius: number, -- studs from the centre to the outer edge of the top floor, where it sits
}

-- What enemies walk to when no player is near (Defense: the lighthouse door).
export type Goal = {
	position: Vector3,
	onHit: (damage: number, enemy: Enemy) -> (),
	climb: ClimbInfo?, -- Climber: the tower to climb (nil = the Climber acts like a Walker)
	onLamp: ((enemy: Enemy) -> ())?, -- Climber sits on the gallery edge and hits the lamp
}

local EnemyAI = {}

local BODY_REACH = 1.2 -- studs in front of the middle of the body where it feels for a ledge
local PLAYER_ROOT_HEIGHT = 3 -- studs from a player's feet to their HumanoidRootPart

local goal: Goal? = nil
local allies: { Ally } = {}
local allyDistanceFactor = 1 -- an ally seems this much further away than a player
local huntRange = 0 -- Story: enemies come for players this far away (see EnemyAI.setHuntRange)
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = { workspace.Terrain }

function EnemyAI.setGoal(newGoal: Goal?)
	goal = newGoal
end

-- Story has no lighthouse: enemies hunt players within this many studs (0 = only aggroRange).
function EnemyAI.setHuntRange(range: number)
	huntRange = range
end

-- Who else enemies may attack (an empty list = nobody). The list is read live.
function EnemyAI.setAllies(list: { Ally }, distanceFactor: number)
	allies = list
	allyDistanceFactor = distanceFactor
end

function EnemyAI.getGoal(): Goal?
	return goal
end

-- Only these instances count as ground (so enemies never walk on players or each other).
function EnemyAI.setGround(instances: { Instance })
	groundParams.FilterDescendantsInstances = instances
end

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

function EnemyAI.horizontalDistance(a: Vector3, b: Vector3): number
	return flat(a - b).Magnitude
end

-- True when `point` lies inside something solid of the map.
local function insideRock(point: Vector3): boolean
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = groundParams.FilterDescendantsInstances
	overlap.MaxParts = 1
	return #workspace:GetPartBoundsInBox(CFrame.new(point), Vector3.new(0.1, 0.1, 0.1), overlap) > 0
end

-- The ground point under `position`, or nil over a hole. Looks a little upwards first so enemies
-- can walk up small steps. In a tunnel wall that look starts inside the rock, which a ray does not
-- see: it would find the level below. There the enemy keeps its height and walks on out of the wall.
function EnemyAI.groundAt(position: Vector3): Vector3?
	local probe = Enemies.groundProbeHeight
	local from = position + Vector3.new(0, probe, 0)
	local result = workspace:Raycast(from, Vector3.new(0, -probe - 60, 0), groundParams)
	if WalkGraph.active() and (not result or position.Y - result.Position.Y > Enemies.otherLevelHeight) and insideRock(from) then
		return position
	end
	return if result then result.Position else nil
end

-- A living player's root part and humanoid, or nil.
function EnemyAI.playerBody(player: Player): (BasePart?, Humanoid?)
	if player:GetAttribute(GameState.PlayerAttributes.Untargetable) == true then
		return nil, nil -- downed or got away (Schrootexpeditie)
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root, humanoid
	end
	return nil, nil
end

-- Every living player whose root is within `radius` of `position`.
-- `maxHeight` limits how far above or below `position` they may be (nil = any height).
function EnemyAI.playersWithin(position: Vector3, radius: number, maxHeight: number?): { Player }
	local found = {}
	for _, player in Players:GetPlayers() do
		local root = EnemyAI.playerBody(player)
		if root then
			local offset = root.Position - position
			if flat(offset).Magnitude <= radius and (maxHeight == nil or math.abs(offset.Y) <= maxHeight) then
				table.insert(found, player)
			end
		end
	end
	return found
end

-- The nearest living player within `range` (horizontal) of `from`, and their root position.
local function nearestPlayer(from: Vector3, range: number, maxHeight: number?): (Player?, Vector3?)
	local best: Player? = nil
	local bestPosition: Vector3? = nil
	local bestDistance = range
	for _, player in EnemyAI.playersWithin(from, range, maxHeight) do
		local root = EnemyAI.playerBody(player)
		if root and maxHeight and EnemyRoute.inDitch(root.Position) then
			continue -- nobody who has to come close goes into the moat after a player
		end
		if root then
			local distance = EnemyAI.horizontalDistance(root.Position, from)
			local carrying = player:GetAttribute(GameState.PlayerAttributes.Carrying) -- Story: they go for whoever carries
			if typeof(carrying) == "string" and carrying ~= "" then
				distance *= StorySearch.carry.aggro
			end
			if distance <= bestDistance then
				best, bestPosition, bestDistance = player, root.Position, distance
			end
		end
	end
	return best, bestPosition
end

-- The nearest ally within `range`, and how far away they seem (compare with a player's distance).
local function nearestAlly(from: Vector3, range: number, maxHeight: number?): (Ally?, number)
	local best: Ally? = nil
	local bestDistance = range
	for _, ally in allies do
		if ally.active and (maxHeight == nil or math.abs(ally.position.Y - from.Y) <= maxHeight) then
			local distance = EnemyAI.horizontalDistance(ally.position, from) * allyDistanceFactor
			if distance <= bestDistance then
				best, bestDistance = ally, distance
			end
		end
	end
	return best, bestDistance
end

-- Chooses what the enemy goes for: a player within `aggroRange`, otherwise the goal.
-- Re-chosen every Enemies.thinkInterval; in between it follows a player's live position.
-- `maxHeight`: how far above or below the enemy a player may be (nil = any height, for flyers).
function EnemyAI.updateTarget(enemy: Enemy, aggroRange: number, maxHeight: number?): Target?
	local now = os.clock()
	if maxHeight then
		maxHeight = math.max(maxHeight, WalkGraph.reach() or 0)
	end
	local current = enemy.target
	if current and now < enemy.nextThink then
		if current.kind == "Ally" then
			if current.ally and current.ally.active then
				current.position = current.ally.position
				return current
			end
		elseif current.kind ~= "Player" then
			return current
		end
		local root = current.player and EnemyAI.playerBody(current.player)
		if root then
			current.position = root.Position
			return current
		end
	end

	enemy.nextThink = now + Enemies.thinkInterval
	local eyes = enemy.feet + Vector3.new(0, PLAYER_ROOT_HEIGHT, 0)
	local player, position = nearestPlayer(eyes, math.max(aggroRange, huntRange), maxHeight)
	local reach = if position then math.min(EnemyAI.horizontalDistance(position, eyes), math.max(aggroRange, huntRange)) else math.max(aggroRange, huntRange)
	local ally = nearestAlly(eyes, reach, maxHeight)
	if ally then
		enemy.target = { kind = "Ally", ally = ally, position = ally.position }
	elseif player and position then
		enemy.target = { kind = "Player", player = player, position = position }
	elseif goal then
		enemy.target = { kind = "Goal", player = nil, position = goal.position + enemy.goalOffset }
	else
		enemy.target = nil
	end
	return enemy.target
end

-- Moves the model to the enemy's feet, looking along `facing`. `pose` turns the body around its feet.
function EnemyAI.place(enemy: Enemy, pose: CFrame?)
	enemy.model:PivotTo(CFrame.lookAt(enemy.feet, enemy.feet + enemy.facing) * (pose or CFrame.identity) * enemy.offset)
end

-- Shows (on every client) that it climbs with its arms.
function EnemyAI.setClimbing(enemy: Enemy, climbing: boolean)
	if (enemy.state.climbing == true) ~= climbing then
		enemy.state.climbing = climbing
		enemy.model:SetAttribute(CLIMBING_ATTRIBUTE, climbing or nil)
	end
end

-- Turns to look at `point` (horizontally).
function EnemyAI.face(enemy: Enemy, point: Vector3)
	local direction = flat(point - enemy.feet)
	if direction.Magnitude > 0.01 then
		enemy.facing = direction.Unit
	end
end

-- One step of `length` studs along `direction` over the ground: climbs up a ledge (Enemies.climbStep)
-- instead of sticking through it, and falls off one.
local function stepAlong(enemy: Enemy, direction: Vector3, length: number, dt: number)
	local ledge = enemy.state.ledge :: Vector3?
	if ledge then
		if enemy.feet.Y < ledge.Y - 0.01 then
			enemy.feet = Vector3.new(enemy.feet.X, math.min(ledge.Y, enemy.feet.Y + Enemies.climbSpeed * dt), enemy.feet.Z)
			return
		end
		local over = flat(ledge - enemy.feet)
		if over.Magnitude > length then
			enemy.feet += over.Unit * length
			return
		end
		enemy.feet = ledge
		enemy.state.ledge = nil
		EnemyAI.setClimbing(enemy, false)
		return
	end
	local ahead = EnemyAI.groundAt(enemy.feet + direction * (BODY_REACH + length))
	if ahead and ahead.Y - enemy.feet.Y > Enemies.climbStep then
		enemy.state.ledge = ahead
		EnemyAI.setClimbing(enemy, true)
		return
	end
	local nextFeet = enemy.feet + direction * length
	local ground = EnemyAI.groundAt(nextFeet) or nextFeet
	enemy.feet = Vector3.new(ground.X, math.max(ground.Y, enemy.feet.Y - Enemies.fallSpeed * dt), ground.Z)
end

-- Walks over the ground towards `point` at the humanoid's WalkSpeed and stops `stopDistance`
-- studs short of it. Returns the horizontal distance that is left. Across a moat it walks to a
-- bridge first (EnemyRoute); the returned distance is then still the straight one to `point`.
function EnemyAI.walkTowards(enemy: Enemy, point: Vector3, dt: number, stopDistance: number): number
	local toPoint = flat(point - enemy.feet)
	local distance = toPoint.Magnitude
	if WalkGraph.active() then
		-- Tunnels: someone on another level is not close, even right above or below.
		local height = math.abs(point.Y - enemy.feet.Y)
		if height > Enemies.otherLevelHeight then
			distance += height
		end
	end
	if enemy.state.ledge then
		-- Halfway up a ledge: gets onto it first, also when its target is already close enough.
		stepAlong(enemy, enemy.facing, enemy.humanoid.WalkSpeed * dt, dt)
		EnemyAI.place(enemy)
		return distance
	end
	local waypoint = nil
	if distance > stopDistance and (enemy.roleId == "Giant" or enemy.roleId == "Boss") and distance > toPoint.Magnitude and WalkGraph.isNarrow(point) then
		-- Too big for the stair to its target: comes to the edge of the walkway and stays below.
		EnemyAI.face(enemy, point)
		local left = toPoint.Magnitude - Enemies.belowWalkway
		if left > 0 then
			stepAlong(enemy, enemy.facing, math.min(enemy.humanoid.WalkSpeed * dt, left), dt)
		end
		EnemyAI.place(enemy)
		return distance
	end
	if distance > stopDistance then
		waypoint = EnemyRoute.waypoint(enemy.feet, point, enemy.state) or WalkGraph.waypoint(enemy.feet, point, enemy.state, Enemies.otherLevelHeight)
		if not EnemyRoute.isCrossing(enemy.feet) then
			local big = enemy.roleId == "Giant" or enemy.roleId == "Boss"
			waypoint = EnemyPath.waypoint(enemy.feet, waypoint or point, enemy.state, EnemyAI.groundAt, big) or waypoint
		end
	end
	if waypoint then
		local toWaypoint = flat(waypoint - enemy.feet)
		local left = toWaypoint.Magnitude
		if left > 0.01 then
			enemy.facing = toWaypoint.Unit
			stepAlong(enemy, enemy.facing, math.min(enemy.humanoid.WalkSpeed * dt, left), dt)
		end
		EnemyAI.place(enemy)
		return distance
	end
	if toPoint.Magnitude > 0.01 then
		enemy.facing = toPoint.Unit
	end
	if distance > stopDistance and toPoint.Magnitude > 0.01 then
		local step = math.min(enemy.humanoid.WalkSpeed * dt, distance - stopDistance)
		stepAlong(enemy, enemy.facing, step, dt)
		distance -= step
	end
	EnemyAI.place(enemy)
	return distance
end

function EnemyAI.damage(enemy: Enemy): number
	return enemy.config.damage * enemy.damageMultiplier
end

function EnemyAI.attackReady(enemy: Enemy): boolean
	return os.clock() - enemy.lastAttack >= enemy.config.attackInterval
end

-- A place can take over what happens to a player's damage (Schrootexpeditie: falling down instead of
-- dying). The handler returns true when it dealt with the damage.
type DamageHandler = (player: Player, humanoid: Humanoid, damage: number) -> boolean
local damageHandler: DamageHandler? = nil

function EnemyAI.setPlayerDamageHandler(handler: DamageHandler?)
	damageHandler = handler
end

function EnemyAI.damagePlayer(player: Player, damage: number)
	local _, humanoid = EnemyAI.playerBody(player)
	if humanoid then
		local handler = damageHandler
		if handler and handler(player, humanoid, damage) then
			return
		end
		humanoid:TakeDamage(damage)
	end
end

-- A blast or slam also hurts the allies within `radius` (`maxHeight` like playersWithin).
-- Returns true when it hit someone.
function EnemyAI.hurtAlliesWithin(position: Vector3, radius: number, maxHeight: number?, damage: number): boolean
	local hit = false
	for _, ally in allies do
		if ally.active then
			local offset = ally.position - position
			if flat(offset).Magnitude <= radius and (maxHeight == nil or math.abs(offset.Y) <= maxHeight) then
				ally.hurt(damage)
				hit = true
			end
		end
	end
	return hit
end

function EnemyAI.damageGoal(enemy: Enemy, damage: number)
	if goal then
		goal.onHit(damage, enemy)
	end
end

-- Every other living enemy of EnemyService (training dummies excluded) within `radius` of `position`.
function EnemyAI.enemiesWithin(position: Vector3, radius: number, except: Model?): { Model }
	local found = {}
	for _, model in CollectionService:GetTagged(ENEMY_TAG) do
		if model ~= except and model:IsA("Model") and model:GetAttribute(ROLE_ATTRIBUTE) ~= nil then
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			local root = model.PrimaryPart
			if humanoid and humanoid.Health > 0 and root and (root.Position - position).Magnitude <= radius then
				table.insert(found, model)
			end
		end
	end
	return found
end

-- Starts the attack cooldown and lets the clients play the attack motion.
function EnemyAI.markAttack(enemy: Enemy)
	enemy.lastAttack = os.clock()
	local attacks = enemy.model:GetAttribute(ATTACKS_ATTRIBUTE)
	enemy.model:SetAttribute(ATTACKS_ATTRIBUTE, (if typeof(attacks) == "number" then attacks else 0) + 1)
end

-- One melee hit on the current target; starts the attack cooldown.
function EnemyAI.hitTarget(enemy: Enemy, target: Target, damage: number)
	EnemyAI.markAttack(enemy)
	WorldSound.play("EnemyAttack", enemy.feet)
	if target.kind == "Player" and target.player then
		EnemyAI.damagePlayer(target.player, damage)
	elseif target.kind == "Ally" and target.ally then
		target.ally.hurt(damage)
	elseif target.kind == "Goal" then
		EnemyAI.damageGoal(enemy, damage)
	end
end

return EnemyAI
