--!strict
-- The first-person viewmodel: blocky arms and the weapon at the bottom-right of the screen.
-- Visual only and only on this client. Also owns aiming (right mouse button): the weapon moves to
-- the centre and the camera zooms in. WeaponController asks it whether you aim and tells it when
-- you shoot (recoil and muzzle flash).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Viewmodel = require(ReplicatedStorage.Shared.Config.Viewmodel)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)

local player = Players.LocalPlayer

type PlacedPart = { part: BasePart, offset: CFrame }

local ViewmodelController = {}

local model: Model? = nil
local placed: { PlacedPart } = {}
local muzzleOffset = CFrame.new()
local flash: Part? = nil
local flashLight: PointLight? = nil

local aimHeld = false
local aimAlpha = 0 -- 0 = hip, 1 = fully aimed
local swayX, swayY = 0, 0
local lastCameraCFrame: CFrame? = nil
local bobTime = 0
local recoil = 0
local reloadStarted: number? = nil
local currentWeaponId: string? = nil
local lastRootCFrame = CFrame.new()

local function getWeapon(): Weapons.WeaponConfig?
	local weaponId = player:GetAttribute(GameState.PlayerAttributes.WeaponId)
	return if typeof(weaponId) == "string" then Weapons[weaponId] else nil
end

local function isAlive(): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

local function addPart(name: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = model
	table.insert(placed, { part = part :: BasePart, offset = offset })
end

local function build(weaponId: string)
	if model then
		model:Destroy()
	end
	table.clear(placed)
	currentWeaponId = weaponId
	local shape = Viewmodel.shapes[weaponId] or Viewmodel.shapes.Pistol

	local newModel = Instance.new("Model")
	newModel.Name = "Viewmodel"
	model = newModel

	for _, block in shape.blocks do
		addPart(block.name, block.size, CFrame.new(block.offset), block.color, block.material)
	end
	-- Arms reach from below the screen to the grip.
	local right = Viewmodel.rightArm
	addPart("RightSleeve", right.size, CFrame.new(right.offset), Viewmodel.sleeveColor, Enum.Material.Fabric)
	addPart("RightHand", Vector3.new(0.4, 0.4, 0.35), CFrame.new(0, -0.15, 0.05), Viewmodel.handColor, Enum.Material.SmoothPlastic)
	local left = Viewmodel.leftArm
	local leftOffset = CFrame.new(left.offset) * CFrame.Angles(0, math.rad(-left.angle), 0)
	addPart("LeftSleeve", left.size, leftOffset, Viewmodel.sleeveColor, Enum.Material.Fabric)
	addPart("LeftHand", Vector3.new(0.4, 0.4, 0.35), CFrame.new(-0.22, -0.2, -0.05), Viewmodel.handColor, Enum.Material.SmoothPlastic)

	muzzleOffset = CFrame.new(shape.muzzle)
	local newFlash = Instance.new("Part")
	flash = newFlash
	newFlash.Name = "MuzzleFlash"
	newFlash.Size = Vector3.one * Viewmodel.flashSize
	newFlash.Color = Viewmodel.flashColor
	newFlash.Material = Enum.Material.Neon
	newFlash.Anchored = true
	newFlash.CanCollide = false
	newFlash.CanQuery = false
	newFlash.CanTouch = false
	newFlash.CastShadow = false
	newFlash.Transparency = 1
	newFlash.Parent = newModel
	local newLight = Instance.new("PointLight")
	flashLight = newLight
	newLight.Color = Viewmodel.flashColor
	newLight.Range = Viewmodel.flashLightRange
	newLight.Brightness = 3
	newLight.Enabled = false
	newLight.Parent = newFlash

	newModel.Parent = workspace.CurrentCamera
end

-- True while the right mouse button is held (and you can aim).
function ViewmodelController.isAiming(): boolean
	return aimHeld and isAlive() and player:GetAttribute("Reloading") ~= true
end

-- World position where bullets and tracers start.
function ViewmodelController.getMuzzlePosition(): Vector3
	return (lastRootCFrame * muzzleOffset).Position
end

-- Called by WeaponController for every shot: recoil and muzzle flash.
function ViewmodelController.kick()
	recoil = math.min(recoil + 1, 2.5)
	local part, light = flash, flashLight
	if not part or not light then
		return
	end
	part.Transparency = 0
	light.Enabled = true
	task.delay(Viewmodel.flashTime, function()
		part.Transparency = 1
		light.Enabled = false
	end)
end

local function step(dt: number)
	local camera = workspace.CurrentCamera
	local weapon = getWeapon()
	local weaponId = player:GetAttribute(GameState.PlayerAttributes.WeaponId)
	if typeof(weaponId) == "string" and weaponId ~= currentWeaponId then
		build(weaponId)
	end
	local current = model
	if not camera or not current then
		return
	end
	current.Parent = if isAlive() then camera else nil
	if not isAlive() then
		return
	end

	-- Aim: move between hip and centre, and zoom.
	local aiming = ViewmodelController.isAiming()
	local blend = math.min(1, dt * Viewmodel.aimSpeed)
	aimAlpha += ((if aiming then 1 else 0) - aimAlpha) * blend
	local aimFov = if weapon then weapon.aimFov else Viewmodel.aimFov
	camera.FieldOfView = Viewmodel.defaultFov + (aimFov - Viewmodel.defaultFov) * aimAlpha
	local swayScale = 1 + (Viewmodel.aimSwayMultiplier - 1) * aimAlpha

	-- Sway: the weapon lags a little behind when you turn.
	local cameraCFrame = camera.CFrame
	if lastCameraCFrame then
		local delta = lastCameraCFrame:ToObjectSpace(cameraCFrame)
		local rx, ry = delta:ToEulerAnglesYXZ()
		swayX = math.clamp(swayX - ry * Viewmodel.swayAmount, -Viewmodel.swayMax, Viewmodel.swayMax)
		swayY = math.clamp(swayY - rx * Viewmodel.swayAmount, -Viewmodel.swayMax, Viewmodel.swayMax)
	end
	lastCameraCFrame = cameraCFrame
	local settle = math.min(1, dt * Viewmodel.swayReturn)
	swayX -= swayX * settle
	swayY -= swayY * settle

	-- Bob: a small figure-of-eight while walking on the ground.
	local humanoid = (player.Character :: Model):FindFirstChildOfClass("Humanoid")
	local walking = humanoid ~= nil and humanoid.MoveDirection.Magnitude > 0.1 and humanoid.FloorMaterial ~= Enum.Material.Air
	if walking and humanoid then
		bobTime += dt * Viewmodel.bobFrequency * math.max(0.5, humanoid.WalkSpeed / 16)
	end
	local bobX = math.sin(bobTime) * Viewmodel.bobSideAmount * (if walking then 1 else 0)
	local bobY = -math.abs(math.cos(bobTime)) * Viewmodel.bobUpAmount * (if walking then 1 else 0)

	-- Recoil settles back.
	recoil -= recoil * math.min(1, dt * Viewmodel.recoilRecover)

	-- Reload: dip down and tilt, as long as the weapon's reload time.
	local reloadDip, reloadTilt = 0, 0
	if player:GetAttribute("Reloading") == true and weapon then
		reloadStarted = reloadStarted or os.clock()
		local progress = math.clamp((os.clock() - (reloadStarted :: number)) / weapon.reloadTime, 0, 1)
		local wave = math.sin(progress * math.pi)
		reloadDip = wave * Viewmodel.reloadDip
		reloadTilt = wave * Viewmodel.reloadTilt
	else
		reloadStarted = nil
	end

	local base = Viewmodel.hipOffset:Lerp(Viewmodel.aimOffset, aimAlpha)
	local offset = base
		* CFrame.new((swayX + bobX) * swayScale, (swayY + bobY) * swayScale - reloadDip, recoil * Viewmodel.recoilBack)
		* CFrame.Angles(math.rad(recoil * Viewmodel.recoilUp), 0, math.rad(reloadTilt))
	local root = cameraCFrame * offset
	lastRootCFrame = root
	for _, entry in placed do
		entry.part.CFrame = root * entry.offset
	end
	if flash then
		flash.CFrame = root * muzzleOffset
	end
end

function ViewmodelController:Start()
	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if not gameProcessed and input.UserInputType == Enum.UserInputType.MouseButton2 then
			aimHeld = true
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			aimHeld = false
		end
	end)
	RunService:BindToRenderStep("Viewmodel", Enum.RenderPriority.Camera.Value + 1, step)
end

return ViewmodelController
