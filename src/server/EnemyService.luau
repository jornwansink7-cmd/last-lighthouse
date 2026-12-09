--!strict
-- Spawns enemies, moves them to the lighthouse door and lets them hit it.
-- Walkers use PathfindingService, flyers go straight over everything, spitters stop at a distance
-- and spit at the door.
-- WaveService decides what to spawn and when; this service only spawns, moves and cleans up enemies.

local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Spawning = require(ReplicatedStorage.Shared.Config.Spawning)
local DoorService = require(script.Parent.DoorService)

local ENEMY_TAG = "Enemy"
local SPIT_SIZE = 1.2
local SPIT_COLOR = Color3.fromRGB(90, 200, 190)
local FLY_DESCENT_DISTANCE = 18 -- horizontal studs from the door at which a flyer starts to dive

type Enemy = {
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	config: Enemies.EnemyConfig,
	damage: number, -- damage per hit on the door, after difficulty
	target: Vector3,
}

local EnemyService = {}

local templates: { [string]: Model } = {}
local active: { [Model]: boolean } = {}
local activeCount = 0
local enemyFolder: Folder
local spawnPoints: { [string]: { BasePart } } = {} -- per side, e.g. spawnPoints.Sea
local random = Random.new()

local function buildTemplate(id: string, config: Enemies.EnemyConfig): Model
	local description = Instance.new("HumanoidDescription")
	description.HeadColor = config.bodyColor
	description.TorsoColor = config.bodyColor
	description.LeftArmColor = config.bodyColor
	description.RightArmColor = config.bodyColor
	description.LeftLegColor = config.bodyColor
	description.RightLegColor = config.bodyColor

	local model = Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R6)
	model.Name = id

	-- The player Animate script is not needed: the server plays the walk animation itself.
	local animate = model:FindFirstChild("Animate")
	if animate then
		animate:Destroy()
	end

	if config.transparency > 0 then
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
				part.Transparency = config.transparency
			end
		end
	end
	if config.glow then
		local torso = model:FindFirstChild("Torso")
		if torso then
			local light = Instance.new("PointLight")
			light.Color = config.bodyColor
			light.Brightness = 3
			light.Range = 12
			light.Parent = torso
		end
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
				part.Material = Enum.Material.Neon
			end
		end
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.RequiresNeck = false -- resizing must never kill an enemy
	humanoid.DisplayName = config.displayName
	humanoid.MaxHealth = config.maxHealth
	humanoid.Health = config.maxHealth
	humanoid.WalkSpeed = config.walkSpeed
	return model
end

local function getTemplate(id: string, config: Enemies.EnemyConfig): Model
	local template = templates[id]
	if not template then
		template = buildTemplate(id, config)
		templates[id] = template
	end
	return template
end

local function setupWalkAnimation(humanoid: Humanoid, animationId: string)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		local newAnimator = Instance.new("Animator")
		newAnimator.Parent = humanoid
		animator = newAnimator
	end

	local animation = Instance.new("Animation")
	animation.AnimationId = animationId
	local track = (animator :: Animator):LoadAnimation(animation)
	track.Looped = true

	humanoid.Running:Connect(function(speed: number)
		if speed > 0.5 then
			if not track.IsPlaying then
				track:Play()
			end
		elseif track.IsPlaying then
			track:Stop()
		end
	end)
end

local function isAlive(enemy: Enemy): boolean
	return active[enemy.model] == true and enemy.humanoid.Health > 0
end

local function shouldKeepGoing(enemy: Enemy): boolean
	return isAlive(enemy) and not DoorService.isDestroyed()
end

local function horizontalDistance(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

local function removeActive(model: Model)
	if active[model] then
		active[model] = nil
		activeCount -= 1
	end
end

-- Moves towards a point and waits until it is reached, the enemy is removed, or a timeout.
-- (Waiting on MoveToFinished alone would hang forever if the enemy is destroyed mid-walk.)
local function moveAndWait(humanoid: Humanoid, position: Vector3)
	humanoid:MoveTo(position)
	local finished = false
	local connection = humanoid.MoveToFinished:Once(function()
		finished = true
	end)
	local deadline = os.clock() + Spawning.moveTimeout
	while not finished and humanoid.Parent and os.clock() < deadline do
		task.wait()
	end
	connection:Disconnect()
end

local function inAttackRange(enemy: Enemy): boolean
	return horizontalDistance(enemy.root.Position, DoorService.getDoorPosition()) <= enemy.config.attackRange
end

local function walkTo(enemy: Enemy, target: Vector3)
	local path = PathfindingService:CreatePath({
		AgentRadius = Spawning.pathAgentRadius * math.max(1, enemy.config.scale),
		AgentHeight = Spawning.pathAgentHeight * math.max(1, enemy.config.scale),
		AgentCanJump = true,
	})
	local ok = pcall(function()
		path:ComputeAsync(enemy.root.Position, target)
	end)

	if ok and path.Status == Enum.PathStatus.Success then
		for index, waypoint in path:GetWaypoints() do
			if index == 1 then
				continue
			end
			if not shouldKeepGoing(enemy) or inAttackRange(enemy) then
				return -- spitters stop as soon as the door is within reach
			end
			if waypoint.Action == Enum.PathWaypointAction.Jump then
				enemy.humanoid.Jump = true
			end
			moveAndWait(enemy.humanoid, waypoint.Position)
		end
	else
		-- No path found: walk straight at the door and hope for the best.
		moveAndWait(enemy.humanoid, target)
	end
end

-- A ball of seawater that flies from the spitter to the door and hurts it on arrival.
local function spit(enemy: Enemy)
	local head = enemy.model:FindFirstChild("Head")
	local from = if head and head:IsA("BasePart") then head.Position else enemy.root.Position
	local to = DoorService.getDoorPosition()
	local ball = Instance.new("Part")
	ball.Name = "Spit"
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.one * SPIT_SIZE
	ball.Color = SPIT_COLOR
	ball.Material = Enum.Material.Neon
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CanTouch = false
	ball.Position = from
	ball.Parent = enemyFolder

	local travelTime = (to - from).Magnitude / enemy.config.projectileSpeed
	local tween = TweenService:Create(ball, TweenInfo.new(travelTime, Enum.EasingStyle.Linear), { Position = to })
	tween.Completed:Once(function()
		ball:Destroy()
		if not DoorService.isDestroyed() then
			DoorService.damage(enemy.damage)
		end
	end)
	tween:Play()
end

-- Flyers ignore paths: they fly straight towards the door at flyHeight and dive down near it.
-- Their root is anchored and moved by the server; the light still slows them (WalkSpeed).
-- Returns true once the flyer has arrived at the door (ready to attack).
local function flyToDoor(enemy: Enemy): boolean
	local groundY = enemy.root.Position.Y - enemy.config.flyHeight
	local nextLog = os.clock()
	while shouldKeepGoing(enemy) and not inAttackRange(enemy) do
		local dt = RunService.Heartbeat:Wait()
		if RunService:IsStudio() and os.clock() >= nextLog then
			nextLog = os.clock() + 2
			local p = enemy.root.Position
			print(`[EnemyService] {enemy.config.displayName} vliegt: {math.floor(p.X)}, {math.floor(p.Y)}, {math.floor(p.Z)}  snelheid {enemy.humanoid.WalkSpeed}`)
		end
		local position = enemy.root.Position
		local distance = horizontalDistance(position, enemy.target)
		local height = enemy.config.flyHeight * math.clamp(distance / FLY_DESCENT_DISTANCE, 0, 1)
		local goal = Vector3.new(enemy.target.X, math.max(enemy.target.Y, groundY + height), enemy.target.Z)
		local offset = goal - position
		if offset.Magnitude < 0.5 then
			return true -- reached its spot at the door
		end
		local speed = math.max(enemy.humanoid.WalkSpeed, 1) -- never stall completely
		local step = math.min(offset.Magnitude, speed * dt)
		local nextPosition = position + offset.Unit * step
		local look = Vector3.new(enemy.target.X, nextPosition.Y, enemy.target.Z)
		local rootCFrame = if (look - nextPosition).Magnitude > 0.1 then CFrame.lookAt(nextPosition, look) else CFrame.new(nextPosition)
		-- Move the model so that its ROOT lands on rootCFrame (the model's pivot may sit elsewhere).
		local pivotFromRoot = enemy.root.CFrame:ToObjectSpace(enemy.model:GetPivot())
		enemy.model:PivotTo(rootCFrame * pivotFromRoot)
	end
	return inAttackRange(enemy)
end

local function runEnemy(enemy: Enemy)
	local arrived = false -- flyers: hovering at the door
	while shouldKeepGoing(enemy) do
		if arrived or inAttackRange(enemy) then
			if enemy.config.behavior == "Spit" then
				spit(enemy)
			else
				DoorService.damage(enemy.damage)
			end
			task.wait(enemy.config.attackInterval)
		elseif enemy.config.behavior == "Fly" then
			arrived = flyToDoor(enemy)
		else
			walkTo(enemy, enemy.target)
			task.wait(Spawning.repathDelay)
		end
	end

	-- Stand still once the door has fallen (or the enemy died).
	if enemy.humanoid.Parent and not enemy.root.Anchored then
		enemy.humanoid:MoveTo(enemy.root.Position)
	end
end

function EnemyService:Init()
	enemyFolder = Instance.new("Folder")
	enemyFolder.Name = "Enemies"
	enemyFolder.Parent = workspace

	-- Every folder in Map.EnemySpawns is a side ("Sea", "Cliffs", ...) holding spawn parts.
	local spawnFolder = workspace:WaitForChild("Map"):WaitForChild("EnemySpawns")
	for _, side in spawnFolder:GetChildren() do
		local points: { BasePart } = {}
		for _, child in side:GetChildren() do
			if child:IsA("BasePart") then
				table.insert(points, child)
			end
		end
		if #points > 0 then
			spawnPoints[side.Name] = points
		end
	end
	assert(next(spawnPoints), "No enemy spawn points found in Workspace.Map.EnemySpawns")
end

function EnemyService.getActiveCount(): number
	return activeCount
end

-- Spawns one enemy at a position. Returns nil when the enemy cap is reached.
-- healthMultiplier scales the enemy's max health (harder nights, difficulty);
-- damageMultiplier scales its damage to the door (difficulty).
function EnemyService.spawn(id: string, position: Vector3, healthMultiplier: number?, damageMultiplier: number?): Model?
	if activeCount >= Spawning.maxActiveEnemies then
		return nil
	end
	local config = Enemies[id]
	assert(config, `Unknown enemy id "{id}": add it to Config/Enemies.luau`)

	local model = getTemplate(id, config):Clone()
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	local maxHealth = config.maxHealth * (healthMultiplier or 1)
	humanoid.MaxHealth = maxHealth
	humanoid.Health = maxHealth
	humanoid.WalkSpeed = config.walkSpeed
	-- LighthouseService slows enemies in the beam relative to this speed.
	model:SetAttribute(GameState.EnemyAttributes.BaseWalkSpeed, config.walkSpeed)
	model:SetAttribute(GameState.EnemyAttributes.Armor, config.armor)
	model:SetAttribute(GameState.EnemyAttributes.RewardMultiplier, config.rewardMultiplier)
	local flying = config.behavior == "Fly"
	if flying then
		position += Vector3.yAxis * config.flyHeight
	end

	local doorPosition = DoorService.getDoorPosition()
	local facing = Vector3.new(doorPosition.X, position.Y, doorPosition.Z)
	model.PrimaryPart = root -- the model's pivot is its root part
	model.Parent = enemyFolder
	-- Resize once the model is in the world (resizing a loose template can break its joints).
	if config.scale ~= 1 then
		model:ScaleTo(config.scale)
	end
	model:PivotTo(CFrame.lookAt(position, facing))
	if flying then
		-- Anchor the whole body: the server moves it, and no part may drop to the ground.
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				part.Anchored = true
			end
		end
	end
	if not flying then
		root:SetNetworkOwner(nil) -- server controls movement, so clients can't push enemies around
		setupWalkAnimation(humanoid, config.walkAnimationId)
	end
	CollectionService:AddTag(model, ENEMY_TAG)
	if RunService:IsStudio() and id ~= "Drowned" then
		print(`[EnemyService] {config.displayName} verschenen op {math.floor(position.X)}, {math.floor(position.Y)}, {math.floor(position.Z)}`)
	end

	active[model] = true
	activeCount += 1

	local spawnTime = os.clock()
	humanoid.Died:Connect(function()
		if RunService:IsStudio() and id ~= "Drowned" then
			print(`[EnemyService] {config.displayName} dood na {string.format("%.1f", os.clock() - spawnTime)}s`)
		end
		removeActive(model)
		if flying then
			-- A shot-down flyer falls out of the sky.
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") then
					part.Anchored = false
				end
			end
		end
		task.delay(Spawning.corpseLifetime, function()
			model:Destroy()
		end)
	end)
	model.Destroying:Connect(function()
		removeActive(model)
	end)

	local spread = Spawning.targetSpread
	local enemy: Enemy = {
		model = model,
		humanoid = humanoid,
		root = root,
		config = config,
		damage = config.damage * (damageMultiplier or 1),
		target = DoorService.getAttackPoint() + Vector3.new(random:NextNumber(-spread, spread), 0, 0),
	}
	task.spawn(runEnemy, enemy)
	return model
end

-- Spawns one enemy at a random spawn point on the given side ("Sea", "Cliffs", ...).
function EnemyService.spawnAtSide(id: string, side: string, healthMultiplier: number?, damageMultiplier: number?): Model?
	local points = spawnPoints[side]
	assert(points, `Unknown spawn side "{side}": add a folder with that name to Workspace.Map.EnemySpawns`)
	local point = points[random:NextInteger(1, #points)]
	return EnemyService.spawn(id, point.Position, healthMultiplier, damageMultiplier)
end

-- Removes every enemy, alive or dead (used when a run restarts).
function EnemyService.clearAll()
	for _, model in enemyFolder:GetChildren() do
		model:Destroy()
	end
end

return EnemyService
