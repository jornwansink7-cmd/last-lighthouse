--!strict
-- The Ghost Captain boss fight, started by WaveService after the last night.
-- The captain stands on his ship in the sea: shoot him to win. Meanwhile he summons
-- drowned and fires cannonballs at the door (a red circle warns where they land).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Bosses = require(ReplicatedStorage.Shared.Config.Bosses)
local GameState = require(ReplicatedStorage.Shared.GameState)
local CoastService = require(script.Parent.CoastService)
local DifficultyService = require(script.Parent.DifficultyService)
local DoorService = require(script.Parent.DoorService)
local EnemyService = require(script.Parent.EnemyService)

local Attr = GameState.Attributes

local ENEMY_TAG = "Enemy" -- so guns, turrets and lenses can hit the captain
local POLL_INTERVAL = 0.1
local HULL_SIZE = Vector3.new(34, 6, 12)
local GROUND_HEIGHT = 0.2

local BossService = {}

local bossFolder: Folder
local fightToken = 0

local function setState(name: string, value: any)
	ReplicatedStorage:SetAttribute(name, value)
end

local function makePart(name: string, size: Vector3, cframe: CFrame, color: Color3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function buildShip(position: Vector3): Model
	local ship = Instance.new("Model")
	ship.Name = "GhostShip"
	local hullCenter = position + Vector3.yAxis * (HULL_SIZE.Y / 2)
	local hull = makePart("Hull", HULL_SIZE, CFrame.new(hullCenter), Color3.fromRGB(58, 46, 40), ship)
	hull.Material = Enum.Material.Wood
	local deckY = position.Y + HULL_SIZE.Y
	local mast = makePart("Mast", Vector3.new(1.2, 26, 1.2), CFrame.new(position.X - 6, deckY + 13, position.Z), Color3.fromRGB(70, 56, 46), ship)
	mast.Material = Enum.Material.Wood
	local sail = makePart("Sail", Vector3.new(14, 12, 0.3), CFrame.new(position.X - 6, deckY + 16, position.Z - 0.8), Color3.fromRGB(200, 210, 205), ship)
	sail.Transparency = 0.35
	sail.CanCollide = false
	ship.PrimaryPart = hull
	ship.Parent = bossFolder
	return ship
end

local function buildCaptain(config: typeof(Bosses.GhostCaptain), maxHealth: number, deckPosition: Vector3): (Model, Humanoid)
	local description = Instance.new("HumanoidDescription")
	description.HeightScale = config.scale
	description.WidthScale = config.scale
	description.DepthScale = config.scale
	description.HeadScale = config.scale
	description.HeadColor = config.color
	description.TorsoColor = config.color
	description.LeftArmColor = config.color
	description.RightArmColor = config.color
	description.LeftLegColor = config.color
	description.RightLegColor = config.color

	local model = Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R15)
	model.Name = "GhostCaptain"
	local animate = model:FindFirstChild("Animate")
	if animate then
		animate:Destroy()
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Transparency = math.max(part.Transparency, config.transparency)
		end
	end

	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.DisplayName = config.displayName
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.MaxHealth = maxHealth
	humanoid.Health = maxHealth

	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	root.Anchored = true
	local _, size = model:GetBoundingBox()
	local doorPosition = DoorService.getDoorPosition()
	local standAt = deckPosition + Vector3.yAxis * (size.Y / 2)
	model:PivotTo(CFrame.lookAt(standAt, Vector3.new(doorPosition.X, standAt.Y, doorPosition.Z)))
	CollectionService:AddTag(model, ENEMY_TAG)
	model.Parent = bossFolder
	return model, humanoid
end

local function fireCannonball(config: typeof(Bosses.GhostCaptain), from: Vector3, damageMultiplier: number)
	local door = DoorService.getDoorPosition()
	local spread = config.cannonSpread
	local random = Random.new()
	local target = Vector3.new(
		door.X + random:NextNumber(-spread, spread),
		GROUND_HEIGHT,
		door.Z + random:NextNumber(0, spread) -- in front of the door, never inside the tower
	)

	local warning = makePart(
		"CannonWarning",
		Vector3.new(0.2, config.cannonRadius * 2, config.cannonRadius * 2),
		CFrame.new(target) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(230, 40, 40),
		bossFolder
	)
	warning.Shape = Enum.PartType.Cylinder
	warning.Material = Enum.Material.Neon
	warning.Transparency = 0.5
	warning.CanCollide = false
	warning.CanQuery = false
	warning.CanTouch = false

	task.wait(config.cannonTelegraphTime - config.cannonFlightTime)
	local ball = makePart("Cannonball", Vector3.new(2.5, 2.5, 2.5), CFrame.new(from), Color3.fromRGB(30, 30, 34), bossFolder)
	ball.Shape = Enum.PartType.Ball
	ball.CanCollide = false
	ball.CanQuery = false
	local flight = TweenService:Create(ball, TweenInfo.new(config.cannonFlightTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Position = target,
	})
	flight:Play()
	flight.Completed:Wait()

	local explosion = Instance.new("Explosion")
	explosion.Position = target
	explosion.BlastPressure = 0 -- visual only; damage is handled below
	explosion.DestroyJointRadiusPercent = 0
	explosion.BlastRadius = config.cannonRadius
	explosion.Parent = workspace

	-- The door is hit if the circle reaches it.
	local flatDistance = Vector2.new(target.X - door.X, target.Z - door.Z).Magnitude
	if flatDistance <= config.cannonRadius + 3 then
		DoorService.damage(config.cannonDoorDamage * damageMultiplier)
	end
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if humanoid and root and root:IsA("BasePart") and (root.Position - target).Magnitude <= config.cannonRadius then
			humanoid:TakeDamage(config.cannonPlayerDamage)
		end
	end

	ball:Destroy()
	warning:Destroy()
end

-- Runs the boss fight. Returns true when the boss is beaten, false when the door falls.
function BossService.run(): boolean
	fightToken += 1
	local token = fightToken
	local function running(): boolean
		return token == fightToken and not DoorService.isDestroyed()
	end

	local config = Bosses.GhostCaptain
	local difficulty = DifficultyService.get()
	local playerCount = math.max(1, #Players:GetPlayers())
	local maxHealth = config.maxHealth
		* difficulty.enemyHealth
		* CoastService.get().bossHealth
		* (1 + config.healthPerExtraPlayer * (playerCount - 1))

	local ship = buildShip(config.shipPosition)
	local deck = config.shipPosition + Vector3.yAxis * HULL_SIZE.Y
	local captain, humanoid = buildCaptain(config, maxHealth, deck)
	local cannonOrigin = deck + Vector3.new(HULL_SIZE.X / 2 - 2, 2, 0)

	setState(Attr.BossName, config.displayName)
	setState(Attr.BossMaxHealth, maxHealth)
	setState(Attr.BossHealth, maxHealth)

	-- Attack 1: summon drowned.
	task.spawn(function()
		task.wait(config.summonFirstDelay)
		while running() and humanoid.Health > 0 do
			for _ = 1, config.summonCount do
				if not running() or humanoid.Health <= 0 then
					break
				end
				EnemyService.spawnAtSide(config.summonEnemy, "Sea", difficulty.enemyHealth, difficulty.enemyDamage)
				task.wait(config.summonSpawnInterval)
			end
			task.wait(config.summonInterval)
		end
	end)

	-- Attack 2: cannonballs at the door.
	task.spawn(function()
		task.wait(config.cannonFirstDelay)
		while running() and humanoid.Health > 0 do
			task.spawn(fireCannonball, config, cannonOrigin, difficulty.enemyDamage)
			task.wait(config.cannonInterval)
		end
	end)

	local won = false
	while true do
		setState(Attr.BossHealth, math.max(0, humanoid.Health))
		if humanoid.Health <= 0 then
			won = true
			break
		end
		if DoorService.isDestroyed() then
			break
		end
		task.wait(POLL_INTERVAL)
	end

	fightToken += 1 -- stops both attack loops
	setState(Attr.BossMaxHealth, 0)
	if won then
		EnemyService.clearAll() -- the summoned drowned sink with their captain
	end
	task.delay(2, function()
		captain:Destroy()
		ship:Destroy()
		for _, child in bossFolder:GetChildren() do
			child:Destroy()
		end
	end)
	return won
end

function BossService:Init()
	bossFolder = Instance.new("Folder")
	bossFolder.Name = "Boss"
	bossFolder.Parent = workspace
	setState(Attr.BossMaxHealth, 0)
	setState(Attr.BossHealth, 0)
	setState(Attr.BossName, "")
end

return BossService
