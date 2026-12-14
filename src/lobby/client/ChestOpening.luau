--!strict
-- The animation of opening a weapon chest at the stall (this player only): the chest lands on the
-- counter, shakes while light in the colour of the tier leaks out, the lid swings open and the weapon
-- floats up. Tier S and higher get a longer wait, fireworks and their own music.
-- A click skips to the weapon; the next click closes. The server has already given the weapon.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local ChestUtil = require(ReplicatedStorage.Shared.ChestUtil)
local Chests = require(ReplicatedStorage.Shared.Config.Chests)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local Viewmodel = require(ReplicatedStorage.Shared.Config.Viewmodel)
local WeaponTiers = require(ReplicatedStorage.Shared.Config.WeaponTiers)
local WeaponUtil = require(ReplicatedStorage.Shared.WeaponUtil)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)

export type Reward = {
	stage: number,
	weaponId: string,
	tier: string,
	result: string, -- "New", "Upgrade" or "Duplicate" (DataService.grantWeapon)
	previousTier: string?,
	refund: number,
}

type Placed = { part: BasePart, offset: CFrame }

local MENU_NAME = "ChestOpening"
local HINGE = CFrame.new(0, 1.1, 0.75) -- back edge of the chest, in chest space (front = -Z)
local WEAPON_LOW, WEAPON_HIGH = 1, 3.5 -- studs above the counter
local WEAPON_FORWARD = 1 -- studs towards the camera, clear of the open lid
local DROP_HEIGHT = 4
local SHAKE_ANGLE = 7 -- degrees at its strongest

local settings = Chests.animation
local player = Players.LocalPlayer
local random = Random.new()

local ChestOpening = {}

local gui: ScreenGui
local card: Frame
local nameLabel: TextLabel
local tierLabel: TextLabel
local resultLabel: TextLabel
local hintLabel: TextLabel
local onClick: (() -> ())? = nil
local onHidden: (() -> ())? = nil -- another menu opened on top: stop the animation

local function newPart(parent: Instance, size: Vector3, color: Color3, material: Enum.Material): BasePart
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Size = size
	part.Color = color
	part.Material = material
	part.Parent = parent
	return part
end

-- The chest of a stage as blocks: `body` relative to the counter, `lid` relative to the hinge.
local function buildChest(parent: Instance, stage: number): ({ Placed }, { Placed })
	local look = Chests.list[stage]
	local body: { Placed } = {}
	local lid: { Placed } = {}
	local function add(list: { Placed }, size: Vector3, offset: Vector3, color: Color3, material: Enum.Material)
		table.insert(list, { part = newPart(parent, size, color, material), offset = CFrame.new(offset) })
	end
	local wood, metal = Enum.Material.WoodPlanks, Enum.Material.Metal
	local dark = look.wood:Lerp(Color3.new(0, 0, 0), 0.6)
	-- Hollow: four sides and a bottom, so you look into it when it is open.
	add(body, Vector3.new(2.3, 0.2, 1.5), Vector3.new(0, 0.1, 0), dark, wood)
	add(body, Vector3.new(2.3, 1.1, 0.2), Vector3.new(0, 0.55, -0.65), look.wood, wood)
	add(body, Vector3.new(2.3, 1.1, 0.2), Vector3.new(0, 0.55, 0.65), look.wood, wood)
	add(body, Vector3.new(0.2, 1.1, 1.1), Vector3.new(-1.05, 0.55, 0), look.wood, wood)
	add(body, Vector3.new(0.2, 1.1, 1.1), Vector3.new(1.05, 0.55, 0), look.wood, wood)
	for _, x in { -0.75, 0.75 } do
		add(body, Vector3.new(0.24, 1.12, 1.6), Vector3.new(x, 0.55, 0), look.metal, metal)
		add(lid, Vector3.new(0.24, 0.62, 1.64), Vector3.new(x, 0.31, -0.75), look.metal, metal)
	end
	add(lid, Vector3.new(2.36, 0.4, 1.56), Vector3.new(0, 0.2, -0.75), look.wood, wood)
	add(lid, Vector3.new(2.1, 0.18, 1.1), Vector3.new(0, 0.48, -0.75), look.wood, wood)
	add(lid, Vector3.new(0.42, 0.5, 0.14), Vector3.new(0, 0.02, -1.6), look.metal, metal) -- lock
	return body, lid
end

-- The weapon with its middle at the origin, so it turns around itself.
local function buildWeapon(parent: Instance, weaponId: string, tierId: string): { Placed }
	local shape = Viewmodel.shapes[weaponId] or Viewmodel.shapes.Pistol
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, block in shape.blocks do
		low = low:Min(block.offset - block.size / 2)
		high = high:Max(block.offset + block.size / 2)
	end
	local center = (low + high) / 2
	local scale = settings.weaponScale
	local placed: { Placed } = {}
	for _, block in shape.blocks do
		local color, material = WeaponUtil.blockLook(block, WeaponTiers.list[tierId])
		table.insert(placed, { part = newPart(parent, block.size * scale, color, material), offset = CFrame.new((block.offset - center) * scale) })
	end
	return placed
end

local function place(list: { Placed }, origin: CFrame)
	for _, item in list do
		item.part.CFrame = origin * item.offset
	end
end

local function setTransparency(list: { Placed }, transparency: number)
	for _, item in list do
		item.part.Transparency = transparency
	end
end

local function burst(parent: Instance, position: Vector3, color: Color3, count: number, speed: number)
	local anchor = newPart(parent, Vector3.one * 0.1, color, Enum.Material.Neon)
	anchor.Transparency = 1
	anchor.Position = position
	local sparks = Instance.new("ParticleEmitter")
	sparks.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.35), color)
	sparks.LightEmission = 1
	sparks.LightInfluence = 0
	sparks.Size = NumberSequence.new(0.16, 0)
	sparks.Lifetime = NumberRange.new(0.6, 1.2)
	sparks.Speed = NumberRange.new(speed * 0.5, speed)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Acceleration = Vector3.new(0, -4, 0)
	sparks.Drag = 1.5
	sparks.Rate = 0
	sparks.Parent = anchor
	sparks:Emit(count)
end

local function resultText(reward: Reward): (string, Color3)
	if reward.result == "Upgrade" then
		return `Beter! Tier {reward.previousTier} wordt tier {reward.tier}`, Theme.colors.good
	elseif reward.result == "Duplicate" then
		return `Dubbel (je hebt al tier {reward.previousTier}): +{reward.refund} coins`, Theme.colors.coin
	end
	return "Nieuw wapen!", Theme.colors.good
end

local function buildGui()
	gui = Instance.new("ScreenGui")
	gui.Name = MENU_NAME
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 8
	gui.Enabled = false

	local catcher = Instance.new("TextButton")
	catcher.Name = "Skip"
	catcher.Modal = true -- frees the mouse in first person
	catcher.Size = UDim2.fromScale(1, 1)
	catcher.BackgroundTransparency = 1
	catcher.Text = ""
	catcher.Parent = gui
	catcher.Activated:Connect(function()
		if onClick then
			onClick()
		end
	end)

	card = UiKit.frame(gui, "Card", Theme.colors.panel, UDim2.new(0.5, 0, 1, -64), UDim2.fromOffset(560, 150))
	card.AnchorPoint = Vector2.new(0.5, 1)
	card.BackgroundTransparency = 0.1
	UiKit.addRivets(card)
	UiKit.fitToScreen(card)
	local function centred(parent: Instance, name: string, size: number, y: number, height: number): TextLabel
		local label = UiKit.label(parent, name, "", Theme.fonts.title, size, Theme.colors.text)
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.Position = UDim2.fromOffset(0, y)
		label.Size = UDim2.new(1, 0, 0, height)
		return label
	end
	nameLabel = centred(card, "Weapon", 42, 10, 46)
	tierLabel = centred(card, "Tier", 32, 56, 36)
	resultLabel = centred(card, "Result", 26, 100, 34)
	hintLabel = centred(gui, "Hint", 22, 0, 30)
	hintLabel.FontFace = Theme.fonts.body
	hintLabel.TextStrokeTransparency = 0.4
	hintLabel.AnchorPoint = Vector2.new(0, 1)
	hintLabel.Position = UDim2.new(0, 0, 1, -22)

	UiKit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")
	MenuStack.register(MENU_NAME, function(visible: boolean)
		gui.Enabled = visible
		if not visible and onHidden then
			onHidden()
		end
	end)
end

-- Plays the animation on top of `spot` (the counter); yields until the player closes it.
function ChestOpening.play(spot: BasePart, reward: Reward)
	if not gui then
		buildGui()
	end
	local camera = workspace.CurrentCamera
	local tier = WeaponTiers.list[reward.tier]
	local base = CFrame.new(spot.Position - Vector3.new(0, spot.Size.Y / 2, 0))
	local folder = Instance.new("Folder")
	folder.Name = "ChestOpening"
	folder.Parent = workspace
	local body, lid = buildChest(folder, reward.stage)
	local weapon = buildWeapon(folder, reward.weaponId, reward.tier)
	setTransparency(weapon, 1)
	local glow = newPart(folder, Vector3.new(2.34, 0.07, 1.54), tier.color, Enum.Material.Neon) -- light in the seam
	glow.Transparency = 1
	local inside = newPart(folder, Vector3.new(1.88, 0.05, 1.08), tier.color, Enum.Material.Neon)
	inside.Transparency = 1
	local light = Instance.new("PointLight")
	light.Color = tier.color
	light.Range = 14
	light.Brightness = 0
	light.Parent = glow
	-- Soft light from the camera's side, so the weapon is not a dark shape.
	local lampPart = newPart(folder, Vector3.one * 0.1, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
	lampPart.Transparency = 1
	lampPart.Position = base.Position + Vector3.new(-1.5, 3.5, -5)
	local lamp = Instance.new("PointLight")
	lamp.Color = Color3.fromRGB(255, 235, 205)
	lamp.Range = 14
	lamp.Brightness = settings.frontLight
	lamp.Parent = lampPart

	card.Visible = false
	nameLabel.Text = Weapons[reward.weaponId].displayName
	tierLabel.Text = `Tier {reward.tier}`
	tierLabel.TextColor3 = tier.color
	resultLabel.Text, resultLabel.TextColor3 = resultText(reward)
	hintLabel.Text = `{ChestUtil.displayName(reward.stage)}  ·  klik om over te slaan`

	-- The player stands still and out of view; everything is put back at the end.
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local wasAnchored = false
	if root and root:IsA("BasePart") then
		wasAnchored = root.Anchored
		root.Anchored = true
	end
	local oldType, oldFov, oldFrame = camera.CameraType, camera.FieldOfView, camera.CFrame
	camera.CameraType = Enum.CameraType.Scriptable
	local view = CFrame.lookAt(base.Position + settings.cameraOffset, base.Position + settings.lookOffset)
	ProximityPromptService.Enabled = false
	MenuStack.open(MENU_NAME)

	local shakeEnd = settings.drop + (settings.bestShake[reward.tier] or settings.shake)
	local openEnd = shakeEnd + settings.open
	local time = 0
	local landed, shaking, opened, revealed, closed = false, false, false, false, false
	local fireworksLeft = settings.fireworks[reward.tier] or 0
	local nextFirework = openEnd
	local shakeSound: Sound? = nil

	onClick = function()
		if revealed then
			closed = true
		else
			time = math.max(time, shakeEnd + settings.open * 0.5)
		end
	end

	onHidden = function()
		closed = true
	end

	local hidden: { [BasePart]: boolean } = {}
	local function hideCharacters()
		for _, other in Players:GetPlayers() do
			local model = other.Character
			if model and (model:GetPivot().Position - base.Position).Magnitude < settings.hideRange then
				for _, part in model:GetDescendants() do
					if part:IsA("BasePart") then
						part.LocalTransparencyModifier = 1
						hidden[part] = true
					end
				end
			end
		end
	end

	local function update(dt: number)
		time += dt
		hideCharacters()
		local moved = math.clamp(time / settings.drop, 0, 1)
		camera.CFrame = oldFrame:Lerp(view, TweenService:GetValue(moved, Enum.EasingStyle.Quad, Enum.EasingDirection.Out))
		camera.FieldOfView = oldFov + (settings.fieldOfView - oldFov) * moved

		-- Falls, shakes harder and harder, then stands still with the lid open.
		local height = (1 - moved * moved) * DROP_HEIGHT
		local shake = math.clamp((time - settings.drop) / (shakeEnd - settings.drop), 0, 1)
		local tilt = CFrame.identity
		if time > settings.drop and time < shakeEnd then
			local strength = math.rad(SHAKE_ANGLE) * shake
			tilt = CFrame.Angles(math.sin(time * 37) * strength * 0.5, math.sin(time * 23) * strength * 0.4, math.sin(time * 43) * strength)
			height = math.abs(math.sin(time * 31)) * 0.14 * shake
		end
		if moved >= 1 and not landed then
			landed = true
			SoundPlayer.play("ChestLand")
		end
		if landed and not shaking and time < shakeEnd then
			shaking = true
			shakeSound = SoundPlayer.play("ChestShake")
		end
		local chest = base * CFrame.new(0, height, 0) * tilt
		local lidOpen = math.clamp((time - shakeEnd) / settings.open, 0, 1)
		local swing = TweenService:GetValue(lidOpen, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		place(body, chest)
		place(lid, chest * HINGE * CFrame.Angles(math.rad(settings.lidAngle) * swing, 0, 0))
		glow.CFrame = chest * CFrame.new(0, 1.1, 0)
		glow.Transparency = if lidOpen > 0 then 1 else 1 - shake
		inside.CFrame = chest * CFrame.new(0, 0.55, 0)
		inside.Transparency = if lidOpen > 0 then 0.1 else 1
		light.Brightness = shake * settings.seamLight + lidOpen * settings.openLight

		if lidOpen > 0 and not opened then
			opened = true
			if shakeSound then
				shakeSound:Stop()
			end
			SoundPlayer.play("ChestOpen")
			SoundPlayer.play(if settings.fireworks[reward.tier] then "ChestBest" else "ChestReveal")
			burst(folder, base.Position + Vector3.new(0, 1.3, 0), tier.color, 50, 9)
			setTransparency(weapon, 0)
		end

		local risen = math.clamp((time - shakeEnd - settings.open * 0.4) / settings.rise, 0, 1)
		local rise = TweenService:GetValue(risen, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		local bob = if risen >= 1 then math.sin((time - openEnd) * 2) * 0.06 else 0
		-- Its side faces the camera at the moment it has risen.
		local turn = math.rad(90 + settings.spinSpeed * (time - openEnd - settings.rise * 0.8))
		place(weapon, base * CFrame.new(0, WEAPON_LOW + (WEAPON_HIGH - WEAPON_LOW) * rise + bob, -WEAPON_FORWARD * rise) * CFrame.Angles(0, turn, 0))

		if risen >= 1 and not revealed then
			revealed = true
			card.Visible = true
			UiKit.popIn(card)
			hintLabel.Text = "Klik om verder te gaan"
		end
		if opened and fireworksLeft > 0 and time >= nextFirework then
			fireworksLeft -= 1
			nextFirework = time + settings.fireworkGap
			local side = if fireworksLeft % 2 == 0 then 1 else -1
			local offset = Vector3.new(side * random:NextNumber(1.2, 3.2), random:NextNumber(2, 4.4), random:NextNumber(-1, 1))
			burst(folder, base.Position + offset, tier.color:Lerp(Color3.fromHSV(random:NextNumber(), 0.6, 1), 0.4), 45, 7)
			SoundPlayer.play("Firework")
		end
	end

	while not closed do
		-- An error may never leave the player stuck with a frozen camera.
		local ok, err = (pcall :: any)(update, RunService.RenderStepped:Wait())
		if not ok then
			warn(`[ChestOpening] {err}`)
			break
		end
	end

	onClick = nil
	onHidden = nil
	if shakeSound then
		shakeSound:Stop()
	end
	for part in hidden do
		part.LocalTransparencyModifier = 0
	end
	if root and root:IsA("BasePart") then
		root.Anchored = wasAnchored
	end
	camera.CFrame = oldFrame
	camera.FieldOfView = oldFov
	camera.CameraType = oldType
	ProximityPromptService.Enabled = true
	folder:Destroy()
	MenuStack.close(MENU_NAME)
end

return ChestOpening
