--!strict
-- Harpoon turrets on the fixed pads in Workspace.Map.TurretSpots.
-- The Harpoon upgrade level that counts in this server unlocks pads and sets damage
-- and fire rate. Turrets aim at the nearest living enemy in range and shoot on their own.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Turrets = require(ReplicatedStorage.Shared.Config.Turrets)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local CombatService = require(script.Parent.CombatService)
local UpgradeService = require(script.Parent.UpgradeService)

local ENEMY_TAG = "Enemy"
local BARREL_LENGTH = 4

type Turret = {
	model: Model,
	barrel: BasePart,
	pivot: Vector3,
	lastShotTime: number,
}

local TurretService = {}

local spots: { BasePart } = {}
local turrets: { [number]: Turret } = {} -- by spot index
local turretFolder: Folder

local function makePart(name: string, size: Vector3, color: Color3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.Color = color
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function buildTurret(spot: BasePart): Turret
	local model = Instance.new("Model")
	model.Name = `Harpoon{spot.Name}`

	local padTop = spot.Position + Vector3.yAxis * (spot.Size.Y / 2)
	local base = makePart("Base", Vector3.new(3, Turrets.height - 1, 3), Turrets.baseColor, model)
	base.Material = Enum.Material.Wood
	base.Position = padTop + Vector3.yAxis * ((Turrets.height - 1) / 2)

	local pivot = padTop + Vector3.yAxis * Turrets.height
	local barrel = makePart("Barrel", Vector3.new(0.8, 0.8, BARREL_LENGTH), Turrets.barrelColor, model)
	barrel.Material = Enum.Material.Metal
	barrel.CanCollide = false
	barrel.CFrame = CFrame.lookAt(pivot, pivot + Vector3.zAxis) * CFrame.new(0, 0, -BARREL_LENGTH / 2)

	model.PrimaryPart = base
	model.Parent = turretFolder
	return { model = model, barrel = barrel, pivot = pivot, lastShotTime = 0 }
end

-- Creates or removes turrets to match the Harpoon level that counts right now.
local function syncTurrets()
	local level = UpgradeService.getEffectiveLevel("Harpoon")
	for index, spot in spots do
		local unlockLevel = Turrets.unlockLevels[index]
		local unlocked = unlockLevel ~= nil and level >= unlockLevel
		local existing = turrets[index]
		if unlocked and not existing then
			turrets[index] = buildTurret(spot)
		elseif not unlocked and existing then
			existing.model:Destroy()
			turrets[index] = nil
		end
	end
end

local function findTarget(from: Vector3): (Model?, Vector3?)
	local bestModel: Model? = nil
	local bestPosition: Vector3? = nil
	local bestDistance = Turrets.range
	for _, model in CollectionService:GetTagged(ENEMY_TAG) do
		if not model:IsA("Model") then
			continue
		end
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local root = model:FindFirstChild("HumanoidRootPart")
		if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
			local distance = (root.Position - from).Magnitude
			if distance <= bestDistance then
				bestDistance = distance
				bestModel = model
				bestPosition = root.Position
			end
		end
	end
	return bestModel, bestPosition
end

local function step()
	local level = UpgradeService.getEffectiveLevel("Harpoon")
	if level <= 0 then
		return
	end
	local damage = Turrets.baseDamage + Turrets.damagePerLevel * (level - 1)
	local fireRate = Turrets.baseFireRate + Turrets.fireRatePerLevel * (level - 1)
	local now = os.clock()

	for _, turret in turrets do
		local target, targetPosition = findTarget(turret.pivot)
		if not target or not targetPosition then
			continue
		end
		local aim = CFrame.lookAt(turret.pivot, targetPosition)
		turret.barrel.CFrame = aim * CFrame.new(0, 0, -BARREL_LENGTH / 2)

		if now - turret.lastShotTime >= 1 / fireRate then
			turret.lastShotTime = now
			CombatService.damageEnemy(target, damage, nil)
			local muzzle = (aim * CFrame.new(0, 0, -BARREL_LENGTH)).Position
			Remotes.get("ShotFired"):FireAllClients(nil, muzzle, { targetPosition })
		end
	end
end

function TurretService:Init()
	turretFolder = Instance.new("Folder")
	turretFolder.Name = "Turrets"
	turretFolder.Parent = workspace

	local spotFolder = workspace:WaitForChild("Map"):WaitForChild("TurretSpots")
	for _, child in spotFolder:GetChildren() do
		if child:IsA("BasePart") then
			table.insert(spots, child)
		end
	end
	table.sort(spots, function(a: BasePart, b: BasePart)
		return a.Name < b.Name
	end)

	UpgradeService.Changed.Event:Connect(syncTurrets)
end

function TurretService:Start()
	syncTurrets()
	while true do
		task.wait(Turrets.updateInterval)
		step()
	end
end

return TurretService
