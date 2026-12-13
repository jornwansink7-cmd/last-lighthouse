--!strict
-- The cliff cannon (Config/CliffCannon): when any player in the match has lobby upgrade
-- CliffCannon, a cannon next to the lighthouse fires by itself every few seconds at the enemy
-- closest to the lighthouse door (within range). The cannonball explodes where it lands and
-- damages every enemy in the blast (a shield facing the cannon blocks it). Its kills give coins to
-- the whole group like any other kill, but count for nobody's kill total.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local CliffCannon = require(ReplicatedStorage.Shared.Config.CliffCannon)
local GameState = require(ReplicatedStorage.Shared.GameState)
local CombatService = require(script.Parent.Match.CombatService)
local WorldSound = require(script.Parent.Match.WorldSound)
local DataService = require(script.Parent.Common.DataService)

local ENEMY_TAG = "Enemy" -- set by EnemyService
local MODEL_NAME = "CliffCannon"

local CliffCannonService = {}

local cannon: Model? = nil
local barrel: BasePart? = nil
local doorPosition = Vector3.zero

local function anyoneHasIt(): boolean
	for _, player in Players:GetPlayers() do
		if DataService.isLoaded(player) and DataService.hasUpgrade(player, CliffCannon.upgradeId) then
			return true
		end
	end
	return false
end

local function isRunning(): boolean
	local state = ReplicatedStorage:GetAttribute(GameState.Attributes.MatchState)
	return state == GameState.MatchStates.Playing or state == GameState.MatchStates.Waiting
end

-- A grey placeholder: a base and a barrel (replace it by putting a model Map.CliffCannon in the map).
local function buildPlaceholder(map: Instance, tower: BasePart): Model
	local ground = Vector3.new(tower.Position.X, tower.Position.Y - tower.Size.X / 2, tower.Position.Z)
	local at = ground + CliffCannon.offset
	local model = Instance.new("Model")
	model.Name = MODEL_NAME
	local base = Instance.new("Part")
	base.Name = "Base"
	base.Anchored = true
	base.Size = Vector3.new(4, 2, 4)
	base.CFrame = CFrame.new(at + Vector3.new(0, 1, 0))
	base.Color = CliffCannon.color
	base.Material = Enum.Material.Slate
	base.Parent = model
	local tube = Instance.new("Part")
	tube.Name = "Barrel"
	tube.Anchored = true
	tube.CanCollide = false
	tube.Size = Vector3.new(1.4, 1.4, 5)
	tube.CFrame = CFrame.new(at + Vector3.new(0, 2.8, 0))
	tube.Color = CliffCannon.ballColor
	tube.Material = Enum.Material.Metal
	tube.Parent = model
	model.PrimaryPart = base
	model.Parent = map
	return model
end

local function setup()
	local map = workspace:WaitForChild("Map")
	local tower = map:WaitForChild("Lighthouse"):WaitForChild("Tower") :: BasePart
	local door = map:WaitForChild("Lighthouse"):WaitForChild("Door"):WaitForChild("AttackPoint")
	doorPosition = if door:IsA("BasePart") then door.Position elseif door:IsA("Attachment") then door.WorldPosition else tower.Position
	local existing = map:FindFirstChild(MODEL_NAME)
	local model = if existing and existing:IsA("Model") then existing else buildPlaceholder(map, tower)
	cannon = model
	local tube = model:FindFirstChild("Barrel")
	barrel = if tube and tube:IsA("BasePart") then tube else nil
end

local function setVisible(visible: boolean)
	local model = cannon
	if not model then
		return
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = 0
			part.Transparency = if visible then 0 else 1
			part.CanCollide = visible and part.Name ~= "Barrel"
		end
	end
end

local function enemyPosition(model: Model): Vector3?
	local root = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

-- The living enemy closest to the door, within range of the cannon.
local function pickTarget(from: Vector3): Vector3?
	local best: Vector3? = nil
	local bestDistance = math.huge
	for _, model in CollectionService:GetTagged(ENEMY_TAG) do
		local humanoid = if model:IsA("Model") then model:FindFirstChildOfClass("Humanoid") else nil
		local position = if model:IsA("Model") then enemyPosition(model) else nil
		if humanoid and humanoid.Health > 0 and position and (position - from).Magnitude <= CliffCannon.range then
			local distance = (position - doorPosition).Magnitude
			if distance < bestDistance then
				best, bestDistance = position, distance
			end
		end
	end
	return best
end

local function explode(at: Vector3, from: Vector3)
	local blast = Instance.new("Explosion")
	blast.Position = at
	blast.BlastRadius = 0 -- visual only: damage is done below
	blast.BlastPressure = 0
	blast.DestroyJointRadiusPercent = 0
	blast.Parent = workspace
	for _, model in CollectionService:GetTagged(ENEMY_TAG) do
		local position = if model:IsA("Model") then enemyPosition(model) else nil
		if position and (position - at).Magnitude <= CliffCannon.blastRadius then
			CombatService.damageEnemy(model :: Model, CliffCannon.damage, nil, from)
		end
	end
end

local function fire(target: Vector3)
	local tube = barrel
	local model = cannon
	if not tube or not model then
		return
	end
	tube.CFrame = CFrame.lookAt(tube.Position, target)
	local muzzle = tube.Position + tube.CFrame.LookVector * (tube.Size.Z / 2)
	WorldSound.play("CannonShot", muzzle)
	local ball = Instance.new("Part")
	ball.Name = "Cannonball"
	ball.Shape = Enum.PartType.Ball
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.Size = Vector3.one * CliffCannon.ballSize
	ball.Color = CliffCannon.ballColor
	ball.Material = Enum.Material.Metal
	ball.Position = muzzle
	ball.Parent = workspace
	local tween = TweenService:Create(ball, TweenInfo.new(CliffCannon.flightTime, Enum.EasingStyle.Linear), { Position = target })
	tween:Play()
	tween.Completed:Once(function()
		ball:Destroy()
		explode(target, muzzle)
	end)
end

function CliffCannonService:Start()
	task.spawn(function()
		setup()
		local wasVisible: boolean? = nil
		while true do
			local active = anyoneHasIt()
			if active ~= wasVisible then
				setVisible(active)
				wasVisible = active
			end
			local tube = barrel
			if active and tube and isRunning() then
				local target = pickTarget(tube.Position)
				if target then
					fire(target)
					task.wait(CliffCannon.interval)
					continue
				end
			end
			task.wait(0.5)
		end
	end)
end

return CliffCannonService
