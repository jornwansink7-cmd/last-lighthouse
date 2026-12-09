--!strict
-- Shooting input and feedback: crosshair, hitmarker, ammo counter and tracers.
-- Only sends requests ("Fire" with the aim direction, "Reload"); the server decides hits and damage.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Combat = require(ReplicatedStorage.Shared.Config.Combat)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Theme = require(ReplicatedStorage.Shared.Config.Theme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local CROSSHAIR_GAP = 6
local CROSSHAIR_LENGTH = 8
local CROSSHAIR_THICKNESS = 2

local player = Players.LocalPlayer

local WeaponController = {}

local triggerHeld = false
local lastShotTime = 0
local hitmarkerToken = 0
local crosshairBars: { Frame } = {}
local ammoLabel: TextLabel
local weaponLabel: TextLabel
local random = Random.new()
local tracerFolder: Folder

local function buildCrosshair(parent: Instance)
	local center = Instance.new("Frame")
	center.Name = "Crosshair"
	center.AnchorPoint = Vector2.new(0.5, 0.5)
	center.Position = UDim2.fromScale(0.5, 0.5)
	center.Size = UDim2.fromOffset(0, 0)
	center.BackgroundTransparency = 1
	center.Parent = parent

	local offset = CROSSHAIR_GAP + CROSSHAIR_LENGTH / 2
	local bars = {
		{ Vector2.new(0, -offset), Vector2.new(CROSSHAIR_THICKNESS, CROSSHAIR_LENGTH) },
		{ Vector2.new(0, offset), Vector2.new(CROSSHAIR_THICKNESS, CROSSHAIR_LENGTH) },
		{ Vector2.new(-offset, 0), Vector2.new(CROSSHAIR_LENGTH, CROSSHAIR_THICKNESS) },
		{ Vector2.new(offset, 0), Vector2.new(CROSSHAIR_LENGTH, CROSSHAIR_THICKNESS) },
	}
	for _, bar in bars do
		local frame = Instance.new("Frame")
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Position = UDim2.fromOffset(bar[1].X, bar[1].Y)
		frame.Size = UDim2.fromOffset(bar[2].X, bar[2].Y)
		frame.BackgroundColor3 = Theme.colors.crosshair
		frame.BorderSizePixel = 0
		frame.Parent = center
		table.insert(crosshairBars, frame)
	end
end

local function buildGui()
	local gui = Instance.new("ScreenGui")
	gui.Name = "WeaponHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true

	buildCrosshair(gui)

	ammoLabel = Instance.new("TextLabel")
	ammoLabel.Name = "Ammo"
	ammoLabel.AnchorPoint = Vector2.new(1, 1)
	ammoLabel.Position = UDim2.new(1, -24, 1, -24)
	ammoLabel.Size = UDim2.fromOffset(220, 48)
	ammoLabel.BackgroundTransparency = 1
	ammoLabel.FontFace = Theme.fonts.title
	ammoLabel.TextSize = 36
	ammoLabel.TextXAlignment = Enum.TextXAlignment.Right
	ammoLabel.TextColor3 = Theme.colors.text
	ammoLabel.TextStrokeTransparency = 0.5
	ammoLabel.Text = ""
	ammoLabel.Parent = gui

	weaponLabel = Instance.new("TextLabel")
	weaponLabel.Name = "WeaponName"
	weaponLabel.AnchorPoint = Vector2.new(1, 1)
	weaponLabel.Position = UDim2.new(1, -24, 1, -72)
	weaponLabel.Size = UDim2.fromOffset(320, 22)
	weaponLabel.BackgroundTransparency = 1
	weaponLabel.FontFace = Theme.fonts.title
	weaponLabel.TextSize = 18
	weaponLabel.TextXAlignment = Enum.TextXAlignment.Right
	weaponLabel.TextColor3 = Theme.colors.gold
	weaponLabel.TextStrokeTransparency = 0.5
	weaponLabel.Text = ""
	weaponLabel.Parent = gui

	UiKit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")
end

local function setCrosshairColor(color: Color3)
	for _, bar in crosshairBars do
		bar.BackgroundColor3 = color
	end
end

local function showHitmarker(killed: boolean)
	hitmarkerToken += 1
	local token = hitmarkerToken
	setCrosshairColor(if killed then Theme.colors.kill else Theme.colors.hit)
	task.delay(Combat.hitmarkerTime, function()
		if hitmarkerToken == token then
			setCrosshairColor(Theme.colors.crosshair)
		end
	end)
end

local function getAmmo(): number
	local ammo = player:GetAttribute("Ammo")
	return if typeof(ammo) == "number" then ammo else 0
end

local function isReloading(): boolean
	return player:GetAttribute("Reloading") == true
end

local function refreshWeaponName()
	local weaponId = player:GetAttribute(GameState.PlayerAttributes.WeaponId)
	local weapon = if typeof(weaponId) == "string" then Weapons[weaponId] else nil
	weaponLabel.Text = if weapon then `[{weapon.slot}] {weapon.displayName}` else ""
end

local function refreshAmmo()
	local magazineSize = player:GetAttribute("MagazineSize")
	if isReloading() then
		ammoLabel.Text = "Herladen…"
		ammoLabel.TextColor3 = Theme.colors.textMuted
	elseif typeof(magazineSize) == "number" then
		ammoLabel.Text = `{getAmmo()} / {magazineSize}`
		ammoLabel.TextColor3 = if getAmmo() > 0 then Theme.colors.text else Theme.colors.danger
	end
end

local function drawTracer(from: Vector3, to: Vector3)
	local length = (to - from).Magnitude
	if length < 0.1 then
		return
	end
	local tracer = Instance.new("Part")
	tracer.Anchored = true
	tracer.CanCollide = false
	tracer.CanQuery = false
	tracer.CanTouch = false
	tracer.CastShadow = false
	tracer.Material = Enum.Material.Neon
	tracer.Color = Combat.tracerColor
	tracer.Size = Vector3.new(Combat.tracerWidth, Combat.tracerWidth, length)
	tracer.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -length / 2)
	tracer.Parent = tracerFolder
	task.delay(Combat.tracerLifetime, function()
		tracer:Destroy()
	end)
end

local function getWeapon(): Weapons.WeaponConfig?
	local weaponId = player:GetAttribute(GameState.PlayerAttributes.WeaponId)
	return if typeof(weaponId) == "string" then Weapons[weaponId] else nil
end

local function isAlive(): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

local function tryFire()
	local weapon = getWeapon()
	local camera = workspace.CurrentCamera
	if not weapon or not camera or not isAlive() or isReloading() or getAmmo() <= 0 then
		return
	end
	if player:GetAttribute(GameState.PlayerAttributes.IsLightKeeper) == true then
		return -- the Light Keeper steers the beam instead of shooting
	end
	local fireRate = player:GetAttribute(GameState.PlayerAttributes.FireRate)
	local shotsPerSecond = if typeof(fireRate) == "number" and fireRate > 0 then fireRate else weapon.fireRate
	local now = os.clock()
	if now - lastShotTime < 1 / shotsPerSecond then
		return
	end
	lastShotTime = now

	local direction = camera.CFrame.LookVector
	Remotes.get("Fire"):FireServer(direction)

	-- Instant local tracers (visual only; the server rolls its own spread and decides hits).
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character :: Instance, tracerFolder }
	local from = camera.CFrame:PointToWorldSpace(Combat.tracerOriginOffset)
	for _ = 1, weapon.pellets do
		local pelletDirection = direction
		if weapon.pellets > 1 then
			local aim = CFrame.lookAt(Vector3.zero, direction)
			local roll = CFrame.Angles(0, 0, random:NextNumber(0, 2 * math.pi))
			local tilt = CFrame.Angles(math.rad(random:NextNumber(0, weapon.spread)), 0, 0)
			pelletDirection = (aim * roll * tilt).LookVector
		end
		local result = workspace:Raycast(camera.CFrame.Position, pelletDirection * weapon.range, params)
		local hitPosition = if result then result.Position else camera.CFrame.Position + pelletDirection * weapon.range
		drawTracer(from, hitPosition)
	end
end

function WeaponController:Init()
	buildGui()
	tracerFolder = Instance.new("Folder")
	tracerFolder.Name = "Tracers"
	tracerFolder.Parent = workspace
end

function WeaponController:Start()
	UserInputService.MouseIconEnabled = false

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			triggerHeld = true
			tryFire()
		elseif input.KeyCode == Enum.KeyCode.R then
			Remotes.get("Reload"):FireServer()
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			triggerHeld = false
		end
	end)
	RunService.RenderStepped:Connect(function()
		if triggerHeld then
			tryFire()
		end
	end)

	Remotes.get("HitConfirmed").OnClientEvent:Connect(showHitmarker)
	Remotes.get("ShotFired").OnClientEvent:Connect(function(shooter: Player?, origin: Vector3, hitPositions: { Vector3 })
		if shooter ~= player then
			for _, hitPosition in hitPositions do
				drawTracer(origin, hitPosition)
			end
		end
	end)

	for _, attribute in { "Ammo", "MagazineSize", "Reloading" } do
		player:GetAttributeChangedSignal(attribute):Connect(refreshAmmo)
	end
	refreshAmmo()
	player:GetAttributeChangedSignal(GameState.PlayerAttributes.WeaponId):Connect(refreshWeaponName)
	refreshWeaponName()
end

return WeaponController
