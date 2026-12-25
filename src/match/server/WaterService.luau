--!strict
-- Slow water (story stage 3, Defense Onderwaterkoepel): parts in Workspace.Map with the attribute SlowWater, or directly in
-- Map.Water or Map.IceWater (stage 7). Whoever stands
-- in one (feet inside its box) walks at StoryStages.waterSlowMultiplier of their speed: players
-- through their WalkSpeed, enemies through EnemySpeed (attribute InWater). Flyers are above it,
-- walkways and islets stand higher than its top. The water itself has no collision or raycasts.
-- Electric water (story stage 9): parts with the attribute ElectricWater, or directly in
-- Map.ElectricWater. Every few seconds it flickers, then shocks the players standing in it
-- (StoryStages.electricWater); it does not slow anyone and does not hurt enemies.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local GameState = require(ReplicatedStorage.Shared.GameState)
local EnemyAI = require(script.Parent.EnemyAI)
local EnemySpeed = require(script.Parent.EnemySpeed)

local SLOW_WATER_ATTRIBUTE = "SlowWater"
local WATER_FOLDERS = { "Water", "IceWater" } -- every part directly in one of these in Map counts as well
local ELECTRIC_ATTRIBUTE = "ElectricWater"
local ELECTRIC_FOLDER = "ElectricWater"
local FLICKER_STEP = 0.15 -- seconds between two flicker frames
local DRY_SPEED_ATTRIBUTE = "DryWalkSpeed" -- a player's speed before the water slowed it
local ENEMY_TAG = "Enemy"
local CHECK_INTERVAL = 0.1 -- seconds
local PLAYER_FEET_OFFSET = 3 -- studs from a player's HumanoidRootPart down to the feet
local SURFACE_MARGIN = 0.1 -- feet must be this far below the water top to count as wading
local POOL_REACH = 2 -- studs above or below a puddle that still count
local DEPTH_MARGIN = 2 -- studs below the water bottom that still count (feet on the mud)

local EnemyAttr = GameState.EnemyAttributes

local WaterService = {}

local waterParts: { BasePart } = {}
local electricParts: { BasePart } = {}

local function collectWater()
	table.clear(waterParts)
	table.clear(electricParts)
	local map = workspace:FindFirstChild("Map")
	if not map then
		return
	end
	for _, item in map:GetDescendants() do
		local inWaterFolder = item.Parent ~= nil and table.find(WATER_FOLDERS, item.Parent.Name) ~= nil and item.Parent.Parent == map
		if item:IsA("BasePart") and (item:GetAttribute(SLOW_WATER_ATTRIBUTE) == true or inWaterFolder) then
			table.insert(waterParts, item)
		end
		local inElectricFolder = item.Parent ~= nil and item.Parent.Name == ELECTRIC_FOLDER and item.Parent.Parent == map
		if item:IsA("BasePart") and (item:GetAttribute(ELECTRIC_ATTRIBUTE) == true or inElectricFolder) then
			table.insert(electricParts, item)
		end
	end
end

export type Pool = { center: Vector3, radius: number }
local pools: { Pool } = {} -- round puddles that come and go during a match

-- A puddle that slows like the water of the map, until removePool.
function WaterService.addPool(center: Vector3, radius: number): Pool
	local pool = { center = center, radius = radius }
	table.insert(pools, pool)
	return pool
end

function WaterService.removePool(pool: Pool)
	local index = table.find(pools, pool)
	if index then
		table.remove(pools, index)
	end
end

local function inPool(feet: Vector3): boolean
	for _, pool in pools do
		local away = feet - pool.center
		if math.abs(away.Y) <= POOL_REACH and Vector2.new(away.X, away.Z).Magnitude <= pool.radius then
			return true
		end
	end
	return false
end

local function inWater(feet: Vector3, parts: { BasePart }?): boolean
	local list: { BasePart } = parts or waterParts
	for _, part in list do
		local localPos = part.CFrame:PointToObjectSpace(feet)
		local half = part.Size / 2
		if
			math.abs(localPos.X) <= half.X
			and math.abs(localPos.Z) <= half.Z
			and localPos.Y <= half.Y - SURFACE_MARGIN
			and localPos.Y >= -half.Y - DEPTH_MARGIN
		then
			return true
		end
	end
	return false
end

local function updatePlayer(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") then
		return
	end
	local feet = root.Position - Vector3.new(0, PLAYER_FEET_OFFSET, 0)
	local wading = humanoid.Health > 0 and (inWater(feet) or inPool(feet))
	local drySpeed = humanoid:GetAttribute(DRY_SPEED_ATTRIBUTE)
	if wading and typeof(drySpeed) ~= "number" then
		humanoid:SetAttribute(DRY_SPEED_ATTRIBUTE, humanoid.WalkSpeed)
		humanoid.WalkSpeed *= StoryStages.waterSlowMultiplier
	elseif not wading and typeof(drySpeed) == "number" then
		humanoid.WalkSpeed = drySpeed
		humanoid:SetAttribute(DRY_SPEED_ATTRIBUTE, nil)
	end
end

local function updateEnemy(model: Instance)
	if not model:IsA("Model") then
		return
	end
	local box, size = model:GetBoundingBox()
	local wading = inWater(box.Position - Vector3.new(0, size.Y / 2, 0))
	if (model:GetAttribute(EnemyAttr.InWater) == true) ~= wading then
		model:SetAttribute(EnemyAttr.InWater, wading)
		EnemySpeed.refresh(model)
	end
end

-- One electric cycle: flicker as a warning, then shock everyone standing in the water.
local function electricPulse()
	local settings = StoryStages.electricWater
	local parts = table.clone(electricParts)
	local original: { [BasePart]: { color: Color3, material: Enum.Material } } = {}
	for _, part in parts do
		original[part] = { color = part.Color, material = part.Material }
	end
	local started = os.clock()
	local bright = false
	while os.clock() - started < settings.warning do
		bright = not bright
		for _, part in parts do
			if part.Parent then
				part.Color = if bright then settings.flickerColor else original[part].color
				part.Material = if bright then Enum.Material.Neon else original[part].material
			end
		end
		task.wait(FLICKER_STEP)
	end
	for _, part in parts do
		if part.Parent then
			part.Color = original[part].color
			part.Material = original[part].material
		end
	end
	for _, player in Players:GetPlayers() do
		local root, humanoid = EnemyAI.playerBody(player)
		if root and humanoid and inWater(root.Position - Vector3.new(0, PLAYER_FEET_OFFSET, 0), parts) then
			EnemyAI.damagePlayer(player, settings.damage)
		end
	end
end

function WaterService:Start()
	workspace.ChildAdded:Connect(function(child)
		if child.Name == "Map" then
			task.defer(collectWater) -- after the whole map is parented
		end
	end)
	workspace.ChildRemoved:Connect(function(child)
		if child.Name == "Map" then
			collectWater()
		end
	end)
	collectWater()

	task.spawn(function()
		local settings = StoryStages.electricWater
		while true do
			task.wait(math.max(settings.interval - settings.warning, 0.1))
			if #electricParts > 0 then
				electricPulse()
			end
		end
	end)

	local elapsed = 0
	local hadPools = false
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < CHECK_INTERVAL then
			return
		end
		elapsed = 0
		if #waterParts == 0 and #pools == 0 and not hadPools then
			return
		end
		hadPools = #pools > 0 -- one more round after the last puddle, to give everyone their speed back
		for _, player in Players:GetPlayers() do
			updatePlayer(player)
		end
		for _, model in CollectionService:GetTagged(ENEMY_TAG) do
			updateEnemy(model)
		end
	end)
end

return WaterService
