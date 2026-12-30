--!strict
-- The first-person viewmodel: the keeper's hands and the weapon at the bottom-right of the screen.
-- Visual only and only on this client. Also owns aiming (right mouse button): the weapon moves to
-- the centre and the camera zooms in. A weapon with a scope (Sluipschuttergeweer) instead hides
-- the viewmodel and shows a scope overlay at its aimFov. WeaponController asks it whether you aim
-- and tells it when you shoot (recoil and muzzle flash) and how far the Minigun has spun up.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Controls = require(ReplicatedStorage.Shared.Controls)
local ControlsConfig = require(ReplicatedStorage.Shared.Config.Controls)
local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local Combat = require(ReplicatedStorage.Shared.Config.Combat)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Viewmodel = require(ReplicatedStorage.Shared.Config.Viewmodel)
local WeaponModels = require(ReplicatedStorage.Shared.WeaponModels)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)

local AimAssist = require(script.Parent.AimAssist)

local MAX_PITCH = math.rad(79) -- just inside the limit of Roblox (80)

local player = Players.LocalPlayer

-- `spin` parts turn around the shape's spin axis (Minigun barrels).
type PlacedPart = { part: BasePart, offset: CFrame, spin: boolean }

local ViewmodelController = {}

local model: Model? = nil
local placed: { PlacedPart } = {}
local muzzleOffset = CFrame.new()
local flash: Part? = nil
local flashLight: PointLight? = nil
local sparks: ParticleEmitter? = nil -- of a weapon from tier S

local aimHeld = false
local turnX, turnY = 0, 0 -- radians still to turn (the finger on the fire button of a touch screen)
local aimAlpha = 0 -- 0 = hip, 1 = fully aimed
local swayX, swayY = 0, 0
local lastCameraCFrame: CFrame? = nil
local bobTime = 0
local recoil = 0
local reloadStarted: number? = nil
local currentWeaponId: string? = nil
local currentSkin: string? = nil
local currentTier: string? = nil -- its tier (Config/WeaponTiers); known once the data is loaded
local quietHeld: Instance? = nil -- the weapon in your character's hand, whose sparks are off for you
local lastRootCFrame = CFrame.new()
local spinAxis = Vector3.zero
local spin = 0 -- 0..1, set by WeaponController
local spinAngle = 0
local scoped = false
local scopeGui: ScreenGui
local defaultSensitivity = 1

-- The weapon in your hands, including its attachment bonuses (reload time, recoil).
local function getWeapon(): Weapons.WeaponConfig?
	local weaponId = player:GetAttribute(GameState.PlayerAttributes.WeaponId)
	return if typeof(weaponId) == "string" and Weapons[weaponId]
		then AttachmentUtil.stats(AttachmentUtil.forPlayer(player), weaponId)
		else nil
end

local function isAlive(): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

local function addPiece(part: BasePart, offset: CFrame, spins: boolean)
	part.Parent = model
	table.insert(placed, { part = part, offset = offset, spin = spins })
end

-- A plain part: the simple arms (while the voxel hands load) and the holder of the light.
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
	addPiece(part, offset, false)
end

local function addArms(leftPalm: Vector3)
	local hands = WeaponModels.hands()
	if hands then
		local leftHand = CFrame.new(leftPalm)
		local places: { [string]: CFrame } = { RightHand = CFrame.identity, RightSleeve = Viewmodel.rightWrist, LeftHand = leftHand, LeftSleeve = leftHand * Viewmodel.leftWrist }
		for name, place in places do
			addPiece(hands[name].part, place * CFrame.new(hands[name].offset), false)
		end
		return
	end
	local right = Viewmodel.rightArm
	addPart("RightSleeve", right.size, CFrame.new(right.offset), Viewmodel.sleeveColor, Enum.Material.Fabric)
	addPart("RightHand", Vector3.new(0.4, 0.4, 0.35), CFrame.new(0, -0.15, 0.05), Viewmodel.handColor, Enum.Material.SmoothPlastic)
	local left = Viewmodel.leftArm
	local leftOffset = CFrame.new(left.offset) * CFrame.Angles(0, math.rad(-left.angle), 0)
	addPart("LeftSleeve", left.size, leftOffset, Viewmodel.sleeveColor, Enum.Material.Fabric)
	addPart("LeftHand", Vector3.new(0.4, 0.4, 0.35), CFrame.new(-0.22, -0.2, -0.05), Viewmodel.handColor, Enum.Material.SmoothPlastic)
end

local build: (weaponId: string) -> ()
function build(weaponId: string)
	if model then
		model:Destroy()
	end
	table.clear(placed)
	currentWeaponId = weaponId
	currentTier = AttachmentUtil.forPlayer(player).tiers[weaponId]
	currentSkin = AttachmentUtil.forPlayer(player).skins[weaponId]
	local shape = Viewmodel.shapes[weaponId] or Viewmodel.shapes.Pistol

	local newModel = Instance.new("Model")
	newModel.Name = "Viewmodel"
	model = newModel

	spinAxis = shape.spinAxis or Vector3.zero
	sparks = nil
	local worn = AttachmentUtil.onWeapon(AttachmentUtil.forPlayer(player), weaponId)
	for _, piece in WeaponModels.build(weaponId, currentTier, worn, currentSkin) do
		sparks = sparks or piece.part:FindFirstChildOfClass("ParticleEmitter")
		addPiece(piece.part, CFrame.new(piece.offset), piece.spin)
	end
	addArms(shape.leftHand)
	local look = Viewmodel.fillLight
	addPart("FillLight", Vector3.one * 0.05, CFrame.new(look.offset), look.color, Enum.Material.SmoothPlastic)
	local holder = placed[#placed].part
	holder.Transparency = 1
	local fill = Instance.new("PointLight")
	fill.Color = look.color
	fill.Brightness = look.brightness
	fill.Range = look.range
	fill.Parent = holder

	muzzleOffset = CFrame.new(shape.muzzle + WeaponModels.muzzleShift(worn)) -- in front of a barrel attachment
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

	local hadWeapon, hadHands = WeaponModels.isLoaded(weaponId), WeaponModels.isLoaded(WeaponModels.HANDS)
	if not (hadWeapon and hadHands) then
		task.spawn(function()
			task.spawn(WeaponModels.load, WeaponModels.HANDS, Viewmodel.loadTimeout) -- both at the same time
			local newWeapon = WeaponModels.load(weaponId, Viewmodel.loadTimeout) and not hadWeapon
			local newHands = WeaponModels.load(WeaponModels.HANDS, Viewmodel.loadTimeout) and not hadHands
			if (newWeapon or newHands) and model == newModel then
				build(weaponId) -- replaces the simple blocks
			end
		end)
	end
end

-- The sparks of the weapon in your own character's hand would float in front of your camera.
local function quietOwnHeldWeapon()
	local character = player.Character
	local held = character and character:FindFirstChild("HeldWeapon")
	if held == quietHeld then
		return
	end
	quietHeld = held
	if not held then
		return
	end
	local function quiet(descendant: Instance)
		if descendant:IsA("ParticleEmitter") then
			descendant.Enabled = false
			descendant:Clear()
		end
	end
	held.DescendantAdded:Connect(quiet)
	for _, descendant in held:GetDescendants() do
		quiet(descendant)
	end
end

-- True while the right mouse button is held (and you can aim).
function ViewmodelController.isAiming(): boolean
	return aimHeld and isAlive() and player:GetAttribute("Reloading") ~= true
end

-- For the button of a touch screen, which stays on until you press it again.
function ViewmodelController.setAim(on: boolean)
	aimHeld = on
end

function ViewmodelController.isAimHeld(): boolean
	return aimHeld
end

-- Turns the view (radians, left and up), on top of what Roblox does itself.
function ViewmodelController.turn(yaw: number, pitch: number)
	turnX += yaw
	turnY += pitch
end

-- True while you look through a sniper scope (the viewmodel is hidden then).
function ViewmodelController.isScoped(): boolean
	return scoped
end

-- The Vizier on the weapon in your hands, while you look through it.
function ViewmodelController.getSight(): AttachmentUtil.Attachment?
	local weaponId = currentWeaponId
	if not weaponId or not (scoped or ViewmodelController.isAiming() and aimAlpha >= Combat.reticle.showAt) then
		return nil
	end
	return AttachmentUtil.onWeapon(AttachmentUtil.forPlayer(player), weaponId).Sight
end

-- How far the Minigun has spun up, 0..1 (WeaponController sets it every frame).
function ViewmodelController.setSpin(value: number)
	spin = value
end

-- A black screen with a round window and a reticle. The circle is a transparent frame with
-- rounded corners and a very thick border: the border fills everything outside the circle.
local function buildScope()
	scopeGui = Instance.new("ScreenGui")
	scopeGui.Name = "Scope"
	scopeGui.IgnoreGuiInset = true
	scopeGui.ResetOnSpawn = false
	scopeGui.DisplayOrder = -1 -- under the HUD
	scopeGui.Enabled = false

	local window = Instance.new("Frame")
	window.Name = "Window"
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Position = UDim2.fromScale(0.5, 0.5)
	window.Size = UDim2.fromScale(Combat.scopeSize, Combat.scopeSize)
	window.BackgroundTransparency = 1
	window.Parent = scopeGui
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = 1
	ratio.DominantAxis = Enum.DominantAxis.Height
	ratio.Parent = window
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = window
	local mask = Instance.new("UIStroke")
	mask.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	mask.Color = Combat.scopeColor
	mask.Thickness = 4000
	mask.Parent = window

	-- Four thin lines from the edge towards the centre; the point itself is WeaponController's Reticle.
	local gap = Combat.reticle.scopeRing / 2 + Combat.reticle.tick
	local bars = {
		{ size = UDim2.new(0, 2, 0.5, -gap), position = UDim2.new(0.5, 0, 0.25, -gap / 2) }, -- top
		{ size = UDim2.new(0, 2, 0.5, -gap), position = UDim2.new(0.5, 0, 0.75, gap / 2) }, -- bottom
		{ size = UDim2.new(0.5, -gap, 0, 2), position = UDim2.new(0.25, -gap / 2, 0.5, 0) }, -- left
		{ size = UDim2.new(0.5, -gap, 0, 2), position = UDim2.new(0.75, gap / 2, 0.5, 0) }, -- right
	}
	for _, info in bars do
		local bar = Instance.new("Frame")
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Size = info.size
		bar.Position = info.position
		bar.BackgroundColor3 = Combat.scopeReticleColor
		bar.BorderSizePixel = 0
		bar.Parent = window
	end
	scopeGui.Parent = player:WaitForChild("PlayerGui")
end

local function setScoped(value: boolean)
	if value == scoped then
		return
	end
	scoped = value
	scopeGui.Enabled = value
	if value then
		defaultSensitivity = UserInputService.MouseDeltaSensitivity
		UserInputService.MouseDeltaSensitivity = defaultSensitivity * Combat.scopeSensitivity
	else
		UserInputService.MouseDeltaSensitivity = defaultSensitivity
	end
end

-- World position where bullets and tracers start.
function ViewmodelController.getMuzzlePosition(): Vector3
	return (lastRootCFrame * muzzleOffset).Position
end

-- Called by WeaponController for every shot: recoil and muzzle flash.
function ViewmodelController.kick()
	local weapon = getWeapon()
	recoil = math.min(recoil + (if weapon then weapon.recoil else 1), 2.5)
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
	if typeof(weaponId) == "string" and (weaponId ~= currentWeaponId or currentTier == nil and AttachmentUtil.forPlayer(player).tiers[weaponId]) then
		build(weaponId)
	end
	quietOwnHeldWeapon()
	local current = model
	if not camera or not current then
		return
	end
	if not isAlive() then
		current.Parent = nil
		setScoped(false)
		return
	end

	-- Aim: move between hip and centre, and zoom.
	local aiming = ViewmodelController.isAiming()
	local blend = math.min(1, dt * Viewmodel.aimSpeed)
	aimAlpha += ((if aiming then 1 else 0) - aimAlpha) * blend
	if sparks then
		sparks.Enabled = not aiming -- they would fly through the sights
	end
	local aimFov = if weapon then weapon.aimFov else Viewmodel.aimFov
	camera.FieldOfView = Viewmodel.defaultFov + (aimFov - Viewmodel.defaultFov) * aimAlpha

	-- Sniper scope: once nearly aimed, hide the weapon and look through the scope.
	setScoped(weapon ~= nil and weapon.scope and aiming and aimAlpha >= Combat.scopeShowAt)
	current.Parent = if scoped then nil else camera

	-- Minigun barrels turn faster the further it has spun up.
	spinAngle = (spinAngle + dt * spin * Viewmodel.spinSpeed * 2 * math.pi) % (2 * math.pi)
	local swayScale = 1 + (Viewmodel.aimSwayMultiplier - 1) * aimAlpha

	-- Sway: the weapon lags a little behind when you turn.
	local cameraCFrame = camera.CFrame
	local own = camera.CameraType == Enum.CameraType.Custom
	if own and (turnX ~= 0 or turnY ~= 0) then
		local pitch, yaw = cameraCFrame:ToOrientation()
		cameraCFrame = CFrame.new(cameraCFrame.Position) * CFrame.fromOrientation(math.clamp(pitch + turnY, -MAX_PITCH, MAX_PITCH), yaw + turnX, 0)
		camera.CFrame = cameraCFrame
	end
	turnX, turnY = 0, 0
	local help = if own and (Controls.isPad() or Controls.isTouch()) then AimAssist.turnShare() else 1
	if lastCameraCFrame and own and (Controls.isPad() or Controls.isTouch()) and (aiming or help < 1) then
		-- The camera turns on from where it looks now, so holding it back a little is a lower sensitivity.
		local share = 1 + ((if scoped then ControlsConfig.scopeTurn else ControlsConfig.aimTurn) - 1) * aimAlpha
		share *= help
		local look = lastCameraCFrame.LookVector:Lerp(cameraCFrame.LookVector, share)
		cameraCFrame = CFrame.lookAt(cameraCFrame.Position, cameraCFrame.Position + look)
		camera.CFrame = cameraCFrame
	end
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
	local spinTurn = CFrame.new(spinAxis) * CFrame.Angles(0, 0, spinAngle) * CFrame.new(-spinAxis)
	for _, entry in placed do
		entry.part.CFrame = if entry.spin then root * spinTurn * entry.offset else root * entry.offset
	end
	if flash then
		flash.CFrame = root * muzzleOffset
	end
end

function ViewmodelController:Start()
	buildScope()
	-- The skin of a pass is known a little later than the weapon.
	player:GetAttributeChangedSignal(GameState.PlayerAttributes.AttachmentData):Connect(function()
		local weaponId = currentWeaponId
		if model and weaponId and AttachmentUtil.forPlayer(player).skins[weaponId] ~= currentSkin then
			build(weaponId)
		end
	end)
	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if not gameProcessed and (input.UserInputType == Enum.UserInputType.MouseButton2 or Controls.is(input, "aim")) then
			aimHeld = true
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton2 or Controls.is(input, "aim") then
			aimHeld = false
		end
	end)
	RunService:BindToRenderStep("Viewmodel", Enum.RenderPriority.Camera.Value + 1, step)
end

return ViewmodelController
