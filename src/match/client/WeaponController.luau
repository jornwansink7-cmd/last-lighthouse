--!strict
-- Shooting input and the combat HUD: crosshair, HP gauge, weapon plate (name, tier, a row of
-- cartridges, loadout slots), shot visuals and floating damage numbers. Only sends requests ("Fire" with the aim
-- direction, "Reload", "Trigger" for the Minigun spin-up, "SwitchWeapon" with keys 1/2);
-- the server decides hits and damage. The viewmodel, aiming and the scope live in ViewmodelController.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local Combat = require(ReplicatedStorage.Shared.Config.Combat)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Controls = require(ReplicatedStorage.Shared.Controls)
local ControlsConfig = require(ReplicatedStorage.Shared.Config.Controls)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Sounds = require(ReplicatedStorage.Shared.Config.Sounds)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Relief = require(ReplicatedStorage.Shared.Relief)
local UiImages = require(ReplicatedStorage.Shared.Config.UiImages)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local WeaponTiers = require(ReplicatedStorage.Shared.Config.WeaponTiers)
local WeaponUtil = require(ReplicatedStorage.Shared.WeaponUtil)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local ModelThumb = require(ReplicatedStorage.Shared.ModelThumb)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ViewmodelController = require(script.Parent.ViewmodelController)

local CROSSHAIR_GAP = 3
local CROSSHAIR_LENGTH = 6
local CROSSHAIR_THICKNESS = 2
local CARD_WIDTH = 344
local CARD_HEIGHT = 144
local SLOT_SIZE = Vector2.new(142, 46) -- a weapon you carry, at the bottom of the plate
local SLOT_GAP = 8
local SLOT_PICTURE = Vector2.new(112, 42)
local CARTRIDGE = Vector2.new(10, 24)
local CARTRIDGE_GAP = 4
local GAUGE_SIZE = 124
local MARGIN = 24
local EDGE = 26 -- pixels: text on the plate, past its screws
local COUNTER = Vector2.new(72, 62)

local colors = Theme.post.colors
local sprites = UiImages.sprites
local player = Players.LocalPlayer

local WeaponController = {}

local triggerHeld = false
local triggerDownAt = 0
local lastShotTime = 0
local card: Frame
local slotsRow: Frame
local shownSlots = "" -- what the pictures show
local crosshair: Frame
local hitmarkerToken = 0
local crosshairBars: { Frame } = {}
local reticle: Frame
local reticleRing: UIStroke
local reticleBars: { Frame } = {}
local hitColor: Color3? = nil -- of the crosshair and the reticle, just after a hit
local ammoLabel: TextLabel
local cartridgeRow: Frame
local cartridges: { ImageLabel } = {}
local reloadLabel: TextLabel
local weaponLabel: TextLabel
local tierLabel: TextLabel
local healthGauge: PostKit.Gauge
local random = Random.new()
local tracerFolder: Folder
local gui: ScreenGui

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

-- The point of a scope or a Vizier: a dot in a ring with four ticks.
local function buildReticle(parent: Instance)
	local settings = Combat.reticle
	local center = Instance.new("Frame")
	center.Name = "Reticle"
	center.AnchorPoint = Vector2.new(0.5, 0.5)
	center.Position = UDim2.fromScale(0.5, 0.5)
	center.BackgroundTransparency = 1
	center.Visible = false
	center.Parent = parent
	local function round(target: Instance)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = target
	end
	round(center)
	local ring = Instance.new("UIStroke")
	ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ring.Thickness = settings.ringThickness
	ring.Parent = center
	local function bar(name: string, position: UDim2, size: Vector2): Frame
		local frame = Instance.new("Frame")
		frame.Name = name
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Position = position
		frame.Size = UDim2.fromOffset(size.X, size.Y)
		frame.BorderSizePixel = 0
		frame.Parent = center
		table.insert(reticleBars, frame)
		return frame
	end
	round(bar("Dot", UDim2.fromScale(0.5, 0.5), Vector2.new(settings.dot, settings.dot)))
	local along, across = settings.tick, settings.ringThickness
	bar("Top", UDim2.fromScale(0.5, 0), Vector2.new(across, along))
	bar("Bottom", UDim2.fromScale(0.5, 1), Vector2.new(across, along))
	bar("Left", UDim2.fromScale(0, 0.5), Vector2.new(along, across))
	bar("Right", UDim2.fromScale(1, 0.5), Vector2.new(along, across))
	reticle, reticleRing = center, ring
end

-- The scope and the Vizier have their own point instead of the crosshair.
local function updateReticle()
	local scoped = ViewmodelController.isScoped()
	local sight = ViewmodelController.getSight()
	local own = scoped or sight ~= nil
	crosshair.Visible = not own
	reticle.Visible = own
	if not own then
		return
	end
	local size = if scoped then Combat.reticle.scopeRing else Combat.reticle.ring
	reticle.Size = UDim2.fromOffset(size, size)
	local color = hitColor or (if sight then AttachmentUtil.color(sight) else Combat.reticle.color)
	reticleRing.Color = color
	for _, bar in reticleBars do
		bar.BackgroundColor3 = color
	end
end

-- Bottom-left: your HP on a brass gauge. Bottom-right: the plate of the weapon in your hands.
local function buildCorners(parent: Instance)
	healthGauge = PostKit.gauge(parent, "Health", UDim2.new(0, MARGIN, 1, -MARGIN - GAUGE_SIZE), GAUGE_SIZE, "HP")

	card = PostKit.plate(parent, "WeaponCard", UDim2.new(1, -MARGIN, 1, -MARGIN), UDim2.fromOffset(CARD_WIDTH, CARD_HEIGHT))
	card.AnchorPoint = Vector2.new(1, 1)
	weaponLabel = PostKit.text(card, "WeaponName", "", 20, colors.cream)
	weaponLabel.Position = UDim2.fromOffset(EDGE, 13)
	weaponLabel.Size = UDim2.fromOffset(0, 24)
	weaponLabel.AutomaticSize = Enum.AutomaticSize.X
	tierLabel = PostKit.tierBadge(card, "F", colors.enamelLight, UDim2.new(), UDim2.fromOffset(38, 22))
	weaponLabel:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local scale = if card.AbsoluteSize.X > 0 then card.AbsoluteSize.X / CARD_WIDTH else 1
		tierLabel.Position = UDim2.fromOffset(EDGE + 10 + weaponLabel.AbsoluteSize.X / scale, 14)
	end)

	local counter = UiKit.frame(card, "Counter", colors.shadow, UDim2.new(1, -20, 0, 17), UDim2.fromOffset(COUNTER.X, COUNTER.Y))
	counter.AnchorPoint = Vector2.new(1, 0)
	counter.BackgroundTransparency = 1
	Relief.over(counter, "Window", sprites.counter)
	ammoLabel = PostKit.text(counter, "Ammo", "", 42, colors.cream, true)
	ammoLabel.TextXAlignment = Enum.TextXAlignment.Center
	ammoLabel.Position = UDim2.fromOffset(9, 9)
	ammoLabel.Size = UDim2.new(1, -18, 1, -16)
	ammoLabel.TextScaled = true -- three figures fit too
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 42
	limit.Parent = ammoLabel
	cartridgeRow = UiKit.frame(card, "Cartridges", colors.enamel, UDim2.fromOffset(EDGE, 50), UDim2.fromOffset(210, CARTRIDGE.Y))
	cartridgeRow.BackgroundTransparency = 1
	reloadLabel = PostKit.text(card, "Reload", "Herladen…", 20, colors.creamMuted)
	reloadLabel.Position = cartridgeRow.Position
	reloadLabel.Size = cartridgeRow.Size
	reloadLabel.Visible = false

	-- Under it: the weapons you carry (keys 1 and 2), the one in your hands bright.
	slotsRow = UiKit.frame(card, "Slots", colors.enamel, UDim2.new(0, EDGE - 4, 1, -SLOT_SIZE.Y - 12), UDim2.fromOffset(SLOT_SIZE.X * 2 + SLOT_GAP, SLOT_SIZE.Y))
	slotsRow.BackgroundTransparency = 1
end

-- One brass cartridge per shot, or per few shots with a big magazine.
local function buildCartridges(count: number)
	for _, cartridge in cartridges do
		cartridge:Destroy()
	end
	table.clear(cartridges)
	for index = 1, count do
		local x = (index - 1) * (CARTRIDGE.X + CARTRIDGE_GAP)
		local margin = sprites.cartridge.margin
		local cartridge = Relief.icon(
			cartridgeRow,
			"Cartridge",
			sprites.cartridge,
			UDim2.fromOffset(x - margin, -margin),
			UDim2.fromOffset(CARTRIDGE.X + margin * 2, CARTRIDGE.Y + margin * 2)
		)
		cartridges[index] = cartridge
	end
end

local function buildGui()
	gui = Instance.new("ScreenGui")
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Name = "CombatHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	buildCrosshair(gui)
	buildReticle(gui)
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Own ScreenGui, so it shrinks on small screens with its margins (the crosshair keeps its size).
	local cardGui = Instance.new("ScreenGui")
	cardGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	cardGui.Name = "WeaponHud"
	cardGui.ResetOnSpawn = false
	cardGui.IgnoreGuiInset = true
	buildCorners(cardGui)
	UiKit.scaleHud(cardGui)
	-- On a touch screen the corners belong to the thumbs.
	Controls.follow(function()
		local touch = Controls.isTouch()
		healthGauge.root.Position = if touch then ControlsConfig.touch.gauge else UDim2.new(0, MARGIN, 1, -MARGIN - GAUGE_SIZE)
		card.Position = if touch then ControlsConfig.touch.card else UDim2.new(1, -MARGIN, 1, -MARGIN)
	end)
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
	local color = if killed then Theme.colors.kill else Theme.colors.hit
	hitColor = color
	setCrosshairColor(color)
	task.delay(Combat.hitmarkerTime, function()
		if hitmarkerToken == token then
			hitColor = nil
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
	local label = PostKit.text(billboard, "Damage", "", 24, Theme.colors.hit)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.Size = UDim2.fromScale(1, 1)
	PostKit.outline(label)
	if damage <= 0 then
		-- The shot was blocked (ShieldBearer's shield).
		SoundPlayer.play("Blocked")
		label.Text = if shieldHitsLeft == 0 then "Kapot!" elseif shieldHitsLeft == -1 then "Beschermd!" else `Schild: nog {shieldHitsLeft}`
		label.TextColor3 = if shieldHitsLeft == 0 then Theme.colors.weakPoint else Theme.colors.textMuted
		billboard.Size = UDim2.fromOffset(180, 30)
	elseif weakPoint then
		SoundPlayer.play("WeakPoint")
		-- A boss weak point (more damage), maybe also critical.
		label.Text = `{if critical then "Kritiek! " else ""}Zwakke plek! {UiKit.formatNumber(damage + 0.5)}`
		label.TextColor3 = Theme.colors.weakPoint
		billboard.Size = UDim2.fromOffset(if critical then 300 else 220, 30)
	elseif critical then
		-- A critical hit (Laser attachment).
		SoundPlayer.play("WeakPoint")
		label.Text = `Kritiek! {UiKit.formatNumber(damage + 0.5)}`
		label.TextColor3 = Theme.colors.critical
		billboard.Size = UDim2.fromOffset(160, 30)
	else
		label.Text = UiKit.formatNumber(damage + 0.5)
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

-- A picture of every weapon you carry, with its key when there are two.
local function refreshSlots()
	local loadout = getLoadout()
	local active = player:GetAttribute(GameState.PlayerAttributes.ActiveSlot)
	local key = `{table.concat(loadout, ",")}|{active}|{player:GetAttribute(GameState.PlayerAttributes.AttachmentData)}`
	if key == shownSlots then
		return
	end
	shownSlots = key
	PostKit.clear(slotsRow)
	local collection = AttachmentUtil.forPlayer(player)
	for slot, weaponId in loadout do
		if not Weapons[weaponId] then
			continue
		end
		local held = slot == active or #loadout == 1
		local place = UiKit.frame(slotsRow, `Slot{slot}`, if held then colors.cream else colors.enamelLight, UDim2.fromOffset((slot - 1) * (SLOT_SIZE.X + SLOT_GAP), 0), UDim2.fromOffset(SLOT_SIZE.X, SLOT_SIZE.Y))
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, Theme.post.corner)
		corner.Parent = place
		if #loadout > 1 then
			local number = PostKit.text(place, "Key", tostring(slot), 18, if held then colors.ink else colors.creamMuted)
			number.Position = UDim2.fromOffset(8, 0)
			number.Size = UDim2.new(0, 16, 1, 0)
		end
		local picture = ModelThumb.weapon(place, collection, weaponId, UDim2.new(1, -SLOT_PICTURE.X - 4, 0, 2), SLOT_PICTURE)
		picture.ImageTransparency = if held then 0 else 0.35
	end
end

-- The card shows the tier of the weapon, in its colour.
local function refreshWeaponCard()
	local weapon = getWeapon()
	weaponLabel.Text = if weapon then weapon.displayName else ""
	local heldId = player:GetAttribute(GameState.PlayerAttributes.WeaponId)
	local tierId = if typeof(heldId) == "string" then AttachmentUtil.forPlayer(player).tiers[heldId] else nil
	tierLabel.Visible = tierId ~= nil
	if tierId then
		tierLabel.Text = tierId
		tierLabel.BackgroundColor3 = WeaponTiers.list[tierId].color
	end

	refreshSlots()
end

local function refreshAmmo()
	local magazineSize = player:GetAttribute("MagazineSize")
	local reloading = isReloading()
	reloadLabel.Visible = reloading
	cartridgeRow.Visible = not reloading
	if typeof(magazineSize) ~= "number" or magazineSize <= 0 then
		ammoLabel.Text = ""
		return
	end
	local ammo = getAmmo()
	ammoLabel.Text = if reloading then "-" else tostring(ammo)
	ammoLabel.TextColor3 = if ammo > 0 or reloading then colors.cream else Theme.colors.dangerText
	local count = math.min(magazineSize, Theme.post.cartridges)
	if #cartridges ~= count then
		buildCartridges(count)
	end
	local full = math.ceil(ammo / magazineSize * count)
	for index, cartridge in cartridges do
		cartridge.Image = (if index <= full then sprites.cartridge else sprites.cartridgeEmpty).image
	end
end

local function refreshHealth()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local ratio = if humanoid.MaxHealth > 0 then math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1) else 0
	healthGauge.set(ratio, PostKit.healthColor(ratio))
	healthGauge.value.Text = tostring(math.ceil(humanoid.Health))
	healthGauge.caption.Text = `/ {math.floor(humanoid.MaxHealth)} HP`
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

-- For the buttons of a touch screen (TouchController).
function WeaponController.hold()
	setTrigger(true)
	tryFire()
end

function WeaponController.release()
	setTrigger(false)
end

-- The player presses the trigger: a click when there is nothing to shoot with.
function WeaponController.press()
	if getAmmo() <= 0 and isAlive() and not MenuStack.isAnyOpen() then
		SoundPlayer.play("EmptyMagazine")
	end
	WeaponController.hold()
end

function WeaponController.switchNext()
	switchToSlot(if player:GetAttribute(GameState.PlayerAttributes.ActiveSlot) == 1 then 2 else 1)
end

local promptsShown = 0 -- the controller button of a prompt also reloads: the prompt goes first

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
		if input.UserInputType == Enum.UserInputType.MouseButton1 or Controls.is(input, "fire") then
			WeaponController.press()
		elseif input.KeyCode == Enum.KeyCode.R or (Controls.is(input, "reload") and promptsShown == 0 and not MenuStack.isBusy()) then
			Remotes.get("Reload"):FireServer()
		elseif Controls.is(input, "switch") and not MenuStack.isBusy() then
			WeaponController.switchNext()
		elseif SLOT_KEYS[input.KeyCode] then
			switchToSlot(SLOT_KEYS[input.KeyCode])
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or Controls.is(input, "fire") then
			setTrigger(false)
		end
	end)
	ProximityPromptService.PromptShown:Connect(function()
		promptsShown += 1
	end)
	ProximityPromptService.PromptHidden:Connect(function()
		promptsShown = math.max(0, promptsShown - 1)
	end)
	RunService.RenderStepped:Connect(function()
		if triggerHeld then
			tryFire()
		end
		updateReticle()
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
