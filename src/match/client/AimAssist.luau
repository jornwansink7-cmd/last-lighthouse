--!strict
-- A little help with aiming for a touch screen and a controller (never for the mouse): turning goes
-- slower while the crosshair is on or right next to an enemy. Also finds the enemy the automatic
-- trigger of the touch screen may shoot at. Values in Config/Controls (`assist`, `touch`).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Controls)
local GameState = require(ReplicatedStorage.Shared.GameState)

local ENEMY_TAG = "Enemy"

local AimAssist = {}

local checkedAt = -math.huge
local slowed = false

local function rayParams(camera: Camera): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { Players.LocalPlayer.Character :: any, camera, workspace:FindFirstChild("Tracers") :: any }
	return params
end

-- Enemies in the mist are only hidden on the client: do not give them away.
local function isHidden(enemy: Model): boolean
	for _, part in enemy:GetChildren() do
		if part:IsA("BasePart") and part ~= enemy.PrimaryPart and part.Transparency < 1 then
			return part.LocalTransparencyModifier >= 1
		end
	end
	return false
end

local function enemyOf(part: Instance): Model?
	local current: Instance? = part
	while current and current ~= workspace do
		if current:IsA("Model") and CollectionService:HasTag(current, ENEMY_TAG) then
			return current
		end
		current = current.Parent
	end
	return nil
end

-- Whether a shot straight ahead hits something that may be shot by itself: an enemy you can see and
-- hurt, or a crystal that guards a boss. Not the bell: that starts a wave.
function AimAssist.onTarget(range: number): boolean
	local camera = workspace.CurrentCamera
	local result = workspace:Raycast(camera.CFrame.Position, camera.CFrame.LookVector * range, rayParams(camera))
	if not result then
		return false
	end
	if result.Instance.Name == "SourceCore" then
		return true
	end
	local enemy = enemyOf(result.Instance)
	return enemy ~= nil and enemy:GetAttribute(GameState.EnemyAttributes.Guarded) ~= true and not isHidden(enemy)
end

local function nearEnemy(camera: Camera): boolean
	local origin, look = camera.CFrame.Position, camera.CFrame.LookVector
	for _, enemy in CollectionService:GetTagged(ENEMY_TAG) do
		local root = if enemy:IsA("Model") then enemy.PrimaryPart else nil
		if not root then
			continue
		end
		local offset = root.Position - origin
		local distance = offset.Magnitude
		if distance < 1 or distance > Config.assist.range then
			continue
		end
		local radius = math.max(root.Size.X, root.Size.Y) / 2
		local reach = math.atan(radius / distance) + math.rad(Config.assist.margin)
		if math.acos(math.clamp(look:Dot(offset / distance), -1, 1)) > reach or isHidden(enemy :: Model) then
			continue
		end
		local wall = workspace:Raycast(origin, offset, rayParams(camera))
		if not wall or wall.Instance:IsDescendantOf(enemy) or (wall.Position - origin).Magnitude > distance - radius then
			return true
		end
	end
	return false
end

-- How much of a turn counts now: 1, or less close to an enemy.
function AimAssist.turnShare(): number
	local now = os.clock()
	if now - checkedAt >= Config.assist.interval then
		checkedAt = now
		slowed = nearEnemy(workspace.CurrentCamera)
	end
	return if slowed then Config.assist.turn else 1
end

return AimAssist
