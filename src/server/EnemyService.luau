--!strict
-- Spawns enemies, walks them to the lighthouse door with PathfindingService, and lets them hit it.
-- Phase 1: a test spawner keeps sending enemies until the door falls (waves replace it in Phase 3).

local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)
local Spawning = require(ReplicatedStorage.Shared.Config.Spawning)
local DoorService = require(script.Parent.DoorService)

local ENEMY_TAG = "Enemy"

type Enemy = {
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	config: Enemies.EnemyConfig,
	target: Vector3,
}

local EnemyService = {}

local templates: { [string]: Model } = {}
local active: { [Model]: boolean } = {}
local activeCount = 0
local enemyFolder: Folder
local spawnPoints: { BasePart } = {}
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

	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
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

local function walkTo(enemy: Enemy, target: Vector3)
	local path = PathfindingService:CreatePath({
		AgentRadius = Spawning.pathAgentRadius,
		AgentHeight = Spawning.pathAgentHeight,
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
			if not shouldKeepGoing(enemy) then
				return
			end
			if waypoint.Action == Enum.PathWaypointAction.Jump then
				enemy.humanoid.Jump = true
			end
			enemy.humanoid:MoveTo(waypoint.Position)
			enemy.humanoid.MoveToFinished:Wait()
		end
	else
		-- No path found: walk straight at the door and hope for the best.
		enemy.humanoid:MoveTo(target)
		enemy.humanoid.MoveToFinished:Wait()
	end
end

local function runEnemy(enemy: Enemy)
	while shouldKeepGoing(enemy) do
		local distance = horizontalDistance(enemy.root.Position, DoorService.getDoorPosition())
		if distance <= enemy.config.attackRange then
			DoorService.damage(enemy.config.damage)
			task.wait(enemy.config.attackInterval)
		else
			walkTo(enemy, enemy.target)
			task.wait(Spawning.repathDelay)
		end
	end

	-- Stand still once the door has fallen (or the enemy died).
	if enemy.humanoid.Parent then
		enemy.humanoid:MoveTo(enemy.root.Position)
	end
end

function EnemyService:Init()
	enemyFolder = Instance.new("Folder")
	enemyFolder.Name = "Enemies"
	enemyFolder.Parent = workspace

	local spawnFolder = workspace:WaitForChild("Map"):WaitForChild("EnemySpawns")
	for _, child in spawnFolder:GetChildren() do
		if child:IsA("BasePart") then
			table.insert(spawnPoints, child)
		end
	end
	assert(#spawnPoints > 0, "No enemy spawn points found in Workspace.Map.EnemySpawns")
end

function EnemyService.getActiveCount(): number
	return activeCount
end

-- Spawns one enemy at a position. Returns nil when the enemy cap is reached.
function EnemyService.spawn(id: string, position: Vector3): Model?
	if activeCount >= Spawning.maxActiveEnemies then
		return nil
	end
	local config = Enemies[id]
	assert(config, `Unknown enemy id "{id}": add it to Config/Enemies.luau`)

	local model = getTemplate(id, config):Clone()
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart

	local doorPosition = DoorService.getDoorPosition()
	local facing = Vector3.new(doorPosition.X, position.Y, doorPosition.Z)
	model:PivotTo(CFrame.lookAt(position, facing))
	model.Parent = enemyFolder
	root:SetNetworkOwner(nil) -- server controls movement, so clients can't push enemies around
	CollectionService:AddTag(model, ENEMY_TAG)
	setupWalkAnimation(humanoid, config.walkAnimationId)

	active[model] = true
	activeCount += 1

	humanoid.Died:Connect(function()
		removeActive(model)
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
		target = DoorService.getAttackPoint() + Vector3.new(random:NextNumber(-spread, spread), 0, 0),
	}
	task.spawn(runEnemy, enemy)
	return model
end

function EnemyService:Start()
	-- Phase 1 test spawner: one enemy every few seconds until the door falls.
	while not DoorService.isDestroyed() do
		local spawnPoint = spawnPoints[random:NextInteger(1, #spawnPoints)]
		EnemyService.spawn(Spawning.testEnemyId, spawnPoint.Position)
		task.wait(Spawning.testSpawnInterval)
	end
end

return EnemyService
