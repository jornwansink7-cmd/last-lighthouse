--!strict
-- Swamp water (story stage 3): parts in Workspace.Map with the attribute SlowWater, or directly in
-- Map.Water. Whoever stands
-- in one (feet inside its box) walks at StoryStages.waterSlowMultiplier of their speed: players
-- through their WalkSpeed, enemies through EnemySpeed (attribute InWater). Flyers are above it,
-- walkways and islets stand higher than its top. The water itself has no collision or raycasts.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local GameState = require(ReplicatedStorage.Shared.GameState)
local EnemySpeed = require(script.Parent.Match.EnemySpeed)

local SLOW_WATER_ATTRIBUTE = "SlowWater"
local WATER_FOLDER = "Water" -- every part directly in Map.Water counts as well
local DRY_SPEED_ATTRIBUTE = "DryWalkSpeed" -- a player's speed before the water slowed it
local ENEMY_TAG = "Enemy"
local CHECK_INTERVAL = 0.1 -- seconds
local PLAYER_FEET_OFFSET = 3 -- studs from a player's HumanoidRootPart down to the feet
local SURFACE_MARGIN = 0.1 -- feet must be this far below the water top to count as wading
local DEPTH_MARGIN = 2 -- studs below the water bottom that still count (feet on the mud)

local EnemyAttr = GameState.EnemyAttributes

local WaterService = {}

local waterParts: { BasePart } = {}

local function collectWater()
	table.clear(waterParts)
	local map = workspace:FindFirstChild("Map")
	if not map then
		return
	end
	for _, item in map:GetDescendants() do
		local inWaterFolder = item.Parent ~= nil and item.Parent.Name == WATER_FOLDER and item.Parent.Parent == map
		if item:IsA("BasePart") and (item:GetAttribute(SLOW_WATER_ATTRIBUTE) == true or inWaterFolder) then
			table.insert(waterParts, item)
		end
	end
end

local function inWater(feet: Vector3): boolean
	for _, part in waterParts do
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
	local wading = humanoid.Health > 0 and inWater(root.Position - Vector3.new(0, PLAYER_FEET_OFFSET, 0))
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

	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < CHECK_INTERVAL then
			return
		end
		elapsed = 0
		if #waterParts == 0 then
			return
		end
		for _, player in Players:GetPlayers() do
			updatePlayer(player)
		end
		for _, model in CollectionService:GetTagged(ENEMY_TAG) do
			updateEnemy(model)
		end
	end)
end

return WaterService
