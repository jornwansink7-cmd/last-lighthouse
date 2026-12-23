--!strict
-- Shooting input and the combat HUD: crosshair, HP bar, weapon card (name, rarity, ammo, loadout
-- slots), shot visuals and floating damage numbers. Only sends requests ("Fire" with the aim
-- direction, "Reload", "Trigger" for the Minigun spin-up, "SwitchWeapon" with keys 1/2);
-- the server decides hits and damage. The viewmodel, aiming and the scope live in ViewmodelController.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local Combat = require(ReplicatedStorage.Shared.Config.Combat)
local GameState = require(ReplicatedStorage.Shared.GameState)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Sounds = require(ReplicatedStorage.Shared.Config.Sounds)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local WeaponTiers = require(ReplicatedStorage.Shared.Config.WeaponTiers)
local WeaponUtil = require(ReplicatedStorage.Shared.WeaponUtil)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ViewmodelController = require(script.Parent.ViewmodelController)

local CROSSHAIR_GAP = 3
local CROSSHAIR_LENGTH = 6
local CROSSHAIR_THICKNESS = 2
local CARD_WIDTH = 304
local CARD_HEIGHT = 118
local STRIP_HEIGHT = 32
local HEALTH_HEIGHT = 34
local HUD_GAP = 8
local MARGIN = 24

local player = Players.LocalPlayer

local WeaponController = {}

local triggerHeld = false
local triggerDownAt = 0
local lastShotTime = 0
local slotsLabel: TextLabel
local crosshair: Frame
local hitmarkerToken = 0
local crosshairBars: { Frame } = {}
local ammoLabel: TextLabel
local ammoMaxLabel: TextLabel
local weaponLabel: TextLabel
local tierLabel: TextLabel
local tierGradient: UIGradient
local healthFill: Frame
local healthLabel: TextLabel
local random = Random.new()
local tracerFolder: Folder
local gui: ScreenGui

local function newLabel(parent: Instance, name: string, font: Font, size: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.FontFace = font
	label.TextSize = size
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.5
	label.Text = ""
	label.Parent = parent
	return label
end

local function buildCrosshair(parent: Instance)
	local center = Instance.new("Frame")
	center.Name = "Crosshair"
	center.AnchorPoint = Vector2.new(0.5, 0.5)
	center.Position = UDim2.fromScale(0.5, 0.5)
	center.Size = UDim2.fromOffset(0, 0)
	center.BackgroundTransparency = 1
	center.Parent = parent
	crosshair = center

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

-- Bottom-right: HP bar with the weapon card under it.
local function buildBottomRight(parent: Instance)
	local corner = Instance.new("Frame")
	corner.Name = "BottomRight"
	corner.BackgroundTransparency = 1
	corner.AnchorPoint = Vector2.new(1, 1)
	corner.Position = UDim2.new(1, -MARGIN, 1, -MARGIN)
	corner.Size = UDim2.fromOffset(CARD_WIDTH, CARD_HEIGHT + HUD_GAP + HEALTH_HEIGHT)
	corner.Parent = parent

	local card = UiKit.frame(corner, "WeaponCard", Theme.colors.panel, UDim2.fromScale(0, 1), UDim2.new(1, 0, 0, CARD_HEIGHT))
	card.AnchorPoint = Vector2.new(0, 1)
	card.BackgroundTransparency = 0.12
	UiKit.addRivets(card)

	-- Top strip: weapon name and tier on a tier-coloured gradient.
	local strip = UiKit.frame(card, "TierStrip", Color3.new(1, 1, 1), UDim2.new(), UDim2.new(1, 0, 0, STRIP_HEIGHT))
	tierGradient = Instance.new("UIGradient")
	tierGradient.Parent = strip

	weaponLabel = newLabel(strip, "WeaponName", Theme.fonts.title, 22, Theme.colors.text)
	weaponLabel.Position = UDim2.fromOffset(12, 0)
	weaponLabel.Size = UDim2.new(0.6, -12, 1, 0)
	weaponLabel.TextXAlignment = Enum.TextXAlignment.Left
	tierLabel = newLabel(strip, "Tier", Theme.fonts.title, 20, Theme.colors.text)
	tierLabel.AnchorPoint = Vector2.new(1, 0)
	tierLabel.Position = UDim2.new(1, -12, 0, 0)
	tierLabel.Size = UDim2.new(0.4, 0, 1, 0)
	tierLabel.TextXAlignment = Enum.TextXAlignment.Right

	-- Ammo: the maximum sits against the right edge, the number left of it however wide it is.
	local ammo = Instance.new("Frame")
	ammo.Name = "AmmoRow"
	ammo.BackgroundTransparency = 1
	ammo.AnchorPoint = Vector2.new(1, 1)
	ammo.Position = UDim2.new(1, -12, 1, -8)
	ammo.Size = UDim2.fromOffset(160, 60)
	ammo.Parent = card
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 4)
	layout.Parent = ammo
	ammoLabel = newLabel(ammo, "Ammo", Theme.fonts.title, 50, Theme.colors.text)
	ammoLabel.AutomaticSize = Enum.AutomaticSize.X
	ammoLabel.Size = UDim2.fromOffset(0, 60)
	ammoLabel.LayoutOrder = 1
	ammoMaxLabel = newLabel(ammo, "AmmoMax", Theme.fonts.title, 24, Theme.colors.textMuted)
	ammoMaxLabel.AutomaticSize = Enum.AutomaticSize.X
	ammoMaxLabel.Size = UDim2.fromOffset(0, 46)
	ammoMaxLabel.LayoutOrder = 2

	-- Left in the card: the loadout slots (keys 1 and 2), the active one in gold.
	slotsLabel = newLabel(card, "Slots", Theme.fonts.body, 18, Theme.colors.textMuted)
	slotsLabel.AnchorPoint = Vector2.new(0, 1)
	slotsLabel.Position = UDim2.new(0, 12, 1, -12)
	slotsLabel.Size = UDim2.fromOffset(160, 50)
	slotsLabel.TextXAlignment = Enum.TextXAlignment.Left
	slotsLabel.TextYAlignment = Enum.TextYAlignment.Center
	slotsLabel.LineHeight = 1.15
	slotsLabel.RichText = true

	local health = UiKit.frame(corner, "Health", Theme.colors.panel, UDim2.new(), UDim2.new(1, 0, 0, HEALTH_HEIGHT))
	health.BackgroundTransparency = 0.12
	healthFill = UiKit.frame(health, "Fill", Theme.colors.healthFull, UDim2.new(), UDim2.fromScale(1, 1))
	local healthTitle = newLabel(health, "Title", Theme.fonts.title, 22, Theme.colors.text)
	healthTitle.Position = UDim2.fromOffset(12, 0)
	healthTitle.Size = UDim2.new(0.5, 0, 1, 0)
	healthTitle.TextXAlignment = Enum.TextXAlignment.Left
	healthTitle.Text = "HP"
	healthLabel = newLabel(health, "Value", Theme.fonts.title, 22, Theme.colors.text)
	healthLabel.AnchorPoint = Vector2.new(1, 0)
	healthLabel.Position = UDim2.new(1, -12, 0, 0)
	healthLabel.Size = UDim2.new(0.5, 0, 1, 0)
	healthLabel.TextXAlignment = Enum.TextXAlignment.Right
end

local function buildGui()
	gui = Instance.new("ScreenGui")
	gui.Name = "CombatHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	buildCrosshair(gui)
	UiKit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Own ScreenGui, so it shrinks on small screens with its margins (the crosshair keeps its size).
	local cardGui = Instance.new("ScreenGui")
	cardGui.Name = "WeaponHud"
	cardGui.ResetOnSpawn = false
	cardGui.IgnoreGuiInset = true
	buildBottomRight(cardGui)
	UiKit.scaleHud(cardGui)
	UiKit.skin(cardGui)
	cardGui.Parent = player:WaitForChild("PlayerGui")
end

local function setCrosshairColor(color: Color3)
	for _, bar in crosshairBars do
		bar.BackgroundColor3 = color
	end
end

local function showHitmarker(killed: boolean)
	SoundPlayer.play(if killed then "Kill" else "Hit")
	hitmarkerToken += 1
	local token = hitmarkerToken
	setCrosshairColor(if killed then Theme.colors.kill else Theme.colors.hit)
	task.delay(Combat.hitmarkerTime, function()
		if hitmarkerToken == token then
			setCrosshairColor(Theme.colors.crosshair)
		end
	end)
end

-- A number that floats up from where an enemy was hit.
local function showDamageNumber(position: Vector3, damage: number, weakPoint: boolean?, shieldHitsLeft: number?, critical: boolean?)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.2
	anchor.Position = position + Vector3.new(random:NextNumber(-0.8, 0.8), 0, random:NextNumber(-0.8, 0.8))
	anchor.Parent = tracerFolder

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(80, 30)
	billboard.AlwaysOnTop = true
	billboard.LightInfluence = 0
	billboard.Parent = anchor
	local label = newLabel(billboard, "Damage", Theme.fonts.title, 24, Theme.colors.hit)
	label.Size = UDim2.fromScale(1, 1)
	label.TextStrokeColor3 = Theme.colors.textStroke
	if damage <= 0 then
		-- The shot was blocked (ShieldBearer's shield).
		SoundPlayer.play("Blocked")
		label.Text = if shieldHitsLeft == 0 then "Schild kapot!" else `Schild: nog {shieldHitsLeft}`
		label.TextColor3 = if shieldHitsLeft == 0 then Theme.colors.weakPoint else Theme.colors.textMuted
		billboard.Size = UDim2.fromOffset(180, 30)
	elseif weakPoint then
		SoundPlayer.play("WeakPoint")
		-- A boss weak point (more damage), maybe also critical.
		label.Text = `{if critical then "Kritiek! " else ""}Zwakke plek! {math.floor(damage + 0.5)}`
		label.TextColor3 = Theme.colors.weakPoint
		billboard.Size = UDim2.fromOffset(if critical then 260 else 180, 30)
	elseif critical then
		-- A critical hit (Laser attachment).
		SoundPlayer.play("WeakPoint")
		label.Text = `Kritiek! {math.floor(damage + 0.5)}`
		label.TextColor3 = Theme.colors.critical
		billboard.Size = UDim2.fromOffset(160, 30)
	else
		label.Text = tostring(math.floor(damage + 0.5))
	end

	local info = TweenInfo.new(Combat.damageNumberTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(anchor, info, { Position = anchor.Position + Vector3.new(0, 2.5, 0) }):Play()
	TweenService:Create(label, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(Combat.damageNumberTime, function()
		anchor:Destroy()
	end)
end

local function getAmmo(): number
	local ammo = player:GetAttribute("Ammo")
	return if typeof(ammo) == "number" then ammo else 0
end

local function isReloading(): boolean
	return player:GetAttribute("Reloading") == true
end

-- The weapon in your hands, including its attachment bonuses (the same numbers the server uses).
local function getWeapon(): Weapons.WeaponConfig?
	local weaponId = player:GetAttribute(GameState.PlayerAttributes.WeaponId)
	return if typeof(weaponId) == "string" and Weapons[weaponId]
		then AttachmentUtil.stats(AttachmentUtil.forPlayer(player), weaponId)
		else nil
end

local function getLoadout(): { string }
	return WeaponUtil.splitList(player:GetAttribute(GameState.PlayerAttributes.Loadout))
end

-- The card shows the tier of the weapon, in its colour.
local function refreshWeaponCard()
	local weapon = getWeapon()
	weaponLabel.Text = if weapon then weapon.displayName else ""
	local heldId = player:GetAttribute(GameState.PlayerAttributes.WeaponId)
	local tierId = if typeof(heldId) == "string" then AttachmentUtil.forPlayer(player).tiers[heldId] else nil
	tierLabel.Text = if tierId then `Tier {tierId}` else ""
	tierGradient.Color = ColorSequence.new(Theme.colors.row, if tierId then WeaponTiers.list[tierId].color else Theme.colors.row)

	-- Only with two weapons is there something to switch between.
	local loadout = getLoadout()
	local active = player:GetAttribute(GameState.PlayerAttributes.ActiveSlot)
	local lines: { string } = {}
	if #loadout > 1 then
		for slot, weaponId in loadout do
			local name = if Weapons[weaponId] then Weapons[weaponId].displayName else weaponId
			local gold = Theme.colors.gold
			local color = string.format("#%02X%02X%02X", gold.R * 255, gold.G * 255, gold.B * 255)
			table.insert(lines, if slot == active then `<font color="{color}">{slot}  {name}</font>` else `{slot}  {name}`)
		end
	end
	slotsLabel.Text = table.concat(lines, "\n")
end

local function refreshAmmo()
	local magazineSize = player:GetAttribute("MagazineSize")
	if isReloading() then
		ammoLabel.Text = "Herladen…"
		ammoLabel.TextSize = 32
		ammoLabel.TextColor3 = Theme.colors.textMuted
	elseif typeof(magazineSize) == "number" then
		ammoLabel.Text = tostring(getAmmo())
		ammoLabel.TextSize = 50
		ammoLabel.TextColor3 = if getAmmo() > 0 then Theme.colors.text else Theme.colors.danger
	end
	ammoMaxLabel.Text = if typeof(magazineSize) == "number" then `/ {magazineSize}` else ""
end

local function refreshHealth()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local ratio = if humanoid.MaxHealth > 0 then math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1) else 0
	UiKit.setBar(healthFill, ratio)
	healthFill.BackgroundColor3 = UiKit.healthColor(ratio)
	healthLabel.Text = `{math.ceil(humanoid.Health)} / {math.floor(humanoid.MaxHealth)}`
end

-- Draws one shot from `from` to `to` in the weapon's style (Config/Combat.shotVisuals).
local function drawShot(weaponId: string?, from: Vector3, to: Vector3)
	local length = (to - from).Magnitude
	if length < 0.1 then
		return
	end
	local weapon = if weaponId then Weapons[weaponId] else nil
	local visual = Combat.shotVisuals[if weapon then weapon.shotVisual else "Tracer"] or Combat.shotVisuals.Tracer
	local tracer = Instance.new("Part")
	tracer.Anchored = true
	tracer.CanCollide = false
	tracer.CanQuery = false
	tracer.CanTouch = false
	tracer.CastShadow = false
	tracer.Material = Enum.Material.Neon
	tracer.Color = visual.color
	tracer.Size = Vector3.new(visual.width, visual.width, length)
	tracer.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -length / 2)
	tracer.Parent = tracerFolder
	TweenService:Create(tracer, TweenInfo.new(visual.lifetime), { Transparency = 0.6 }):Play()
	task.delay(visual.lifetime, function()
		tracer:Destroy()
	end)
end

-- Seconds the Minigun has been spinning. Like on the server, a pause without shots (e.g. while
-- reloading) makes it start over.
local function spinSeconds(weapon: Weapons.WeaponConfig, now: number): number
	if weapon.spinUpTime <= 0 or not triggerHeld then
		return 0
	end
	local pause = 1 / (weapon.fireRate * weapon.spinUpStartRate) + Combat.triggerReleaseGrace
	if now - lastShotTime > pause and now - triggerDownAt > pause then
		triggerDownAt = now
	end
	return now - triggerDownAt
end

-- 0..1: how far the Minigun has spun up (drives the barrel animation).
function WeaponController.getSpin(): number
	local weapon = getWeapon()
	if not weapon or weapon.spinUpTime <= 0 or not triggerHeld then
		return 0
	end
	return math.clamp(spinSeconds(weapon, os.clock()) / weapon.spinUpTime, 0, 1)
end

local function isAlive(): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

-- "Shot_" + weapon id; a new weapon without a sound stays silent.
local function playShot(weaponId: any, position: Vector3?)
	local name = `Shot_{weaponId}`
	if Sounds.effects[name] then
		SoundPlayer.play(name, if position then { position = position, volume = Sounds.otherPlayersShotVolume } else nil)
	end
end

local function tryFire()
	local weapon = getWeapon()
	local camera = workspace.CurrentCamera
	if not weapon or not camera or not isAlive() or isReloading() or getAmmo() <= 0 or MenuStack.isAnyOpen() then
		return
	end
	if player:GetAttribute(GameState.PlayerAttributes.IsLightKeeper) == true or player:GetAttribute(GameState.PlayerAttributes.Downed) == true then
		return -- the Light Keeper steers the beam instead of shooting
	end
	local carrying = player:GetAttribute(GameState.PlayerAttributes.Carrying) -- Story: hands full
	if typeof(carrying) == "string" and carrying ~= "" then
		return
	end
	local fireRate = player:GetAttribute(GameState.PlayerAttributes.FireRate)
	local shotsPerSecond = if typeof(fireRate) == "number" and fireRate > 0 then fireRate else weapon.fireRate
	local now = os.clock()
	-- Spin-up scales the rate the same way the server does.
	shotsPerSecond *= WeaponUtil.fireRateAt(weapon, spinSeconds(weapon, now)) / weapon.fireRate
	if now - lastShotTime < 1 / shotsPerSecond then
		return
	end
	lastShotTime = now

	local aiming = ViewmodelController.isAiming()
	local direction = camera.CFrame.LookVector
	Remotes.get("Fire"):FireServer(direction, aiming, camera.CFrame.Position)
	ViewmodelController.kick()
	playShot(player:GetAttribute(GameState.PlayerAttributes.WeaponId))

	-- Instant local tracers from the muzzle (visual only; the server rolls its own spread and decides hits).
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character :: Instance, tracerFolder, camera }
	local from = ViewmodelController.getMuzzlePosition()
	local spread = if aiming then weapon.aimSpread else weapon.spread
	for _ = 1, weapon.pellets do
		local pelletDirection = direction
		if spread > 0 then
			local aim = CFrame.lookAt(Vector3.zero, direction)
			local roll = CFrame.Angles(0, 0, random:NextNumber(0, 2 * math.pi))
			local tilt = CFrame.Angles(math.rad(random:NextNumber(0, spread)), 0, 0)
			pelletDirection = (aim * roll * tilt).LookVector
		end
		local result = workspace:Raycast(camera.CFrame.Position, pelletDirection * weapon.range, params)
		local hitPosition = if result then result.Position else camera.CFrame.Position + pelletDirection * weapon.range
		local weaponId = player:GetAttribute(GameState.PlayerAttributes.WeaponId)
		drawShot(if typeof(weaponId) == "string" then weaponId else nil, from, hitPosition)
	end
end

local function setTrigger(held: boolean)
	if held == triggerHeld then
		return
	end
	triggerHeld = held
	if held then
		triggerDownAt = os.clock()
	end
	Remotes.get("Trigger"):FireServer(held)
end

local function switchToSlot(slot: number)
	if slot <= #getLoadout() and slot ~= player:GetAttribute(GameState.PlayerAttributes.ActiveSlot) then
		setTrigger(false)
		Remotes.get("SwitchWeapon"):FireServer(slot)
	end
end

local SLOT_KEYS: { [Enum.KeyCode]: number } = {
	[Enum.KeyCode.One] = 1,
	[Enum.KeyCode.Two] = 2,
}

local function watchCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local lastHealth = humanoid.Health
	humanoid.HealthChanged:Connect(function(health: number)
		if health < lastHealth then
			SoundPlayer.play("PlayerHurt")
		end
		lastHealth = health
		refreshHealth()
	end)
	humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(refreshHealth)
	refreshHealth()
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
			setTrigger(true)
			if getAmmo() <= 0 and isAlive() and not MenuStack.isAnyOpen() then
				SoundPlayer.play("EmptyMagazine")
			end
			tryFire()
		elseif input.KeyCode == Enum.KeyCode.R then
			Remotes.get("Reload"):FireServer()
		elseif SLOT_KEYS[input.KeyCode] then
			switchToSlot(SLOT_KEYS[input.KeyCode])
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			setTrigger(false)
		end
	end)
	RunService.RenderStepped:Connect(function()
		if triggerHeld then
			tryFire()
		end
		-- The scope has its own reticle.
		crosshair.Visible = not ViewmodelController.isScoped()
		ViewmodelController.setSpin(WeaponController.getSpin())
	end)

	Remotes.get("HitConfirmed").OnClientEvent:Connect(showHitmarker)
	Remotes.get("DamageNumber").OnClientEvent:Connect(showDamageNumber)
	Remotes.get("ShotFired").OnClientEvent:Connect(function(shooter: Player?, origin: Vector3, hitPositions: { Vector3 }, weaponId: string?)
		if shooter ~= player then
			playShot(weaponId, origin)
			for _, hitPosition in hitPositions do
				drawShot(weaponId, origin, hitPosition)
			end
		end
	end)

	for _, attribute in { "Ammo", "MagazineSize", "Reloading" } do
		player:GetAttributeChangedSignal(attribute):Connect(refreshAmmo)
	end
	refreshAmmo()
	local wasReloading = isReloading()
	player:GetAttributeChangedSignal("Reloading"):Connect(function()
		if isReloading() ~= wasReloading then
			wasReloading = isReloading()
			SoundPlayer.play(if wasReloading then "ReloadStart" else "ReloadDone")
		end
	end)
	player:GetAttributeChangedSignal(GameState.PlayerAttributes.ActiveSlot):Connect(function()
		SoundPlayer.play("SwitchWeapon")
	end)
	for _, attribute in
		{ GameState.PlayerAttributes.WeaponId, GameState.PlayerAttributes.Loadout, GameState.PlayerAttributes.ActiveSlot }
	do
		player:GetAttributeChangedSignal(attribute):Connect(refreshWeaponCard)
	end
	refreshWeaponCard()

	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		task.spawn(watchCharacter, player.Character)
	end
end

return WeaponController
