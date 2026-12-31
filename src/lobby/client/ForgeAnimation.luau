--!strict
-- The ghost smith forges the weapon of a chest (this player only). He breaks the lock on the anvil,
-- the glowing metal inside is forged blow by blow: every blow can lift its colour one tier. It hisses
-- in the water and the finished weapon floats up. Tier A brings flames, S lightning and fireworks, SS
-- darkness, SSS a pillar of light.
-- A click skips to the weapon; the next click closes. The server has already given the weapon.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local ChestUtil = require(ReplicatedStorage.Shared.ChestUtil)
local Chests = require(ReplicatedStorage.Shared.Config.Chests)
local ChestModels = require(ReplicatedStorage.Shared.ChestModels)
local GhostSmith = require(script.Parent.GhostSmith)
local Controls = require(ReplicatedStorage.Shared.Controls)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local WeaponTiers = require(ReplicatedStorage.Shared.Config.WeaponTiers)
local WeaponModels = require(ReplicatedStorage.Shared.WeaponModels)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local VoxelMaterials = require(ReplicatedStorage.Shared.Config.VoxelMaterials)

export type Reward = {
	stage: number,
	difficultyId: string,
	weaponId: string,
	tier: string,
	result: string, -- "New", "Upgrade" or "Duplicate" (DataService.grantWeapon)
	previousTier: string?,
	refund: number,
}

type Placed = { part: BasePart, offset: CFrame, size: Vector3 }
type Blow = { start: number, impact: number, tier: number, step: boolean, lock: boolean }

local MENU_NAME = "ForgeAnimation"
local HINGE = CFrame.new(0, 1.1, 0.75) -- back edge of the simple chest, in chest space (front = -Z)
local DROP_HEIGHT = 4
local METAL_START, METAL_END = Vector3.new(0.6, 0.5, 0.6), Vector3.new(2.3, 0.2, 0.42) -- the metal before and after forging

local settings = Chests.animation
local player = Players.LocalPlayer
local random = Random.new()

local ForgeAnimation = {}

local gui: ScreenGui
local card: Frame
local nameLabel: TextLabel
local tierLabel: TextLabel
local resultLabel: TextLabel
local hintLabel: TextLabel
local tierLetter: TextLabel -- the tier of the metal while he forges
local letterScale: UIScale
local whiteFlash: Frame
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

-- The chest of a stage: `body` relative to the anvil, `lid` relative to the hinge (third result).
local function buildChest(parent: Instance, stage: number): ({ Placed }, { Placed }, CFrame)
	local look = Chests.list[stage]
	local body: { Placed } = {}
	local lid: { Placed } = {}
	local chest = ChestModels.pieces(stage, parent)
	if chest then
		for list, pieces in { [body] = chest.body, [lid] = chest.lid } do
			for _, piece in pieces do
				table.insert(list, { part = piece.part, offset = CFrame.new(piece.offset), size = piece.part.Size })
			end
		end
		return body, lid, CFrame.new(chest.hinge)
	end
	local function add(list: { Placed }, size: Vector3, offset: Vector3, color: Color3, material: Enum.Material)
		table.insert(list, { part = newPart(parent, size, color, material), offset = CFrame.new(offset), size = size })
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
	return body, lid, HINGE
end

-- The weapon with its middle at the origin, so it turns around itself.
local function buildWeapon(parent: Instance, weaponId: string, tierId: string): { Placed }
	local pieces = WeaponModels.build(weaponId, tierId)
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, piece in pieces do
		low = low:Min(piece.offset - piece.part.Size / 2)
		high = high:Max(piece.offset + piece.part.Size / 2)
	end
	local center = (low + high) / 2
	local scale = settings.weaponScale
	local placed: { Placed } = {}
	for _, piece in pieces do
		table.insert(placed, { part = piece.part, offset = CFrame.new((piece.offset - center) * scale), size = piece.part.Size * scale })
		piece.part.Parent = parent
	end
	return placed
end

local function place(list: { Placed }, origin: CFrame, scale: number?)
	local factor = scale or 1
	for _, item in list do
		item.part.Size = item.size * factor
		item.part.CFrame = origin * CFrame.new(item.offset.Position * factor)
	end
end

local function setTransparency(list: { Placed }, transparency: number)
	for _, item in list do
		item.part.Transparency = transparency
		local sparks = item.part:FindFirstChildOfClass("ParticleEmitter")
		if sparks then
			sparks.Enabled = transparency < 1
		end
	end
end

local function burst(parent: Instance, position: Vector3, color: Color3, count: number, speed: number)
	local anchor = newPart(parent, Vector3.one * 0.1, color, Enum.Material.Neon)
	anchor.Transparency = 1
	anchor.Position = position
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = VoxelMaterials.particle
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
		return `Beter! Tier {reward.previousTier} wordt tier {reward.tier}`, Theme.post.colors.green
	elseif reward.result == "Duplicate" then
		return `Dubbel (je hebt al tier {reward.previousTier}): +{UiKit.formatNumber(reward.refund)} coins`, Theme.post.colors.brassDark
	end
	return "Nieuw wapen!", Theme.post.colors.green
end

local function buildGui()
	gui = Instance.new("ScreenGui")
	gui.Name = MENU_NAME
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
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
	local function click()
		if onClick then
			onClick()
		end
	end
	catcher.Activated:Connect(click)

	local colors = Theme.post.colors
	card = PostKit.paper(gui, "Card", UDim2.new(0.5, 0, 1, -64), UDim2.fromOffset(620, 150))
	card.AnchorPoint = Vector2.new(0.5, 1)
	UiKit.fitToScreen(card)
	local function centred(parent: Instance, name: string, size: number, y: number, height: number, color: Color3, typed: boolean?): TextLabel
		local label = PostKit.text(parent, name, "", size, color, typed)
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.Position = UDim2.fromOffset(0, y)
		label.Size = UDim2.new(1, 0, 0, height)
		return label
	end
	nameLabel = centred(card, "Weapon", 40, 14, 46, colors.ink, true)
	tierLabel = centred(card, "Tier", 28, 60, 36, colors.ink)
	resultLabel = centred(card, "Result", 22, 102, 34, colors.ink)
	PostKit.outline(tierLabel) -- in the tier colour
	hintLabel = centred(gui, "Hint", 19, 0, 30, colors.cream)
	hintLabel.TextStrokeTransparency = 0.4
	hintLabel.AnchorPoint = Vector2.new(0, 1)
	hintLabel.Position = UDim2.new(0, 0, 1, -22)

	tierLetter = centred(gui, "TierLetter", 120, 0, 130, colors.cream)
	tierLetter.AnchorPoint = Vector2.new(0.5, 0.5)
	tierLetter.Position = UDim2.fromScale(0.5, 0.15)
	tierLetter.TextStrokeTransparency = 0.3
	letterScale = Instance.new("UIScale")
	letterScale.Parent = tierLetter
	whiteFlash = UiKit.frame(gui, "Flash", Color3.new(1, 1, 1), UDim2.new(), UDim2.fromScale(1, 1))
	whiteFlash.BackgroundTransparency = 1
	whiteFlash.ZIndex = 0

	gui.Parent = player:WaitForChild("PlayerGui")
	MenuStack.register(MENU_NAME, function(visible: boolean)
		gui.Enabled = visible
		if not visible and onHidden then
			onHidden()
		end
	end, { noCursor = true, accept = click, back = click })
end

local function tierIndex(tierId: string): number
	return table.find(WeaponTiers.order, tierId) or 1
end

-- All blows of the hammer: first the lock, then from tier F up to `target`.
local function planBlows(target: string): { Blow }
	local blows: { Blow } = {}
	local time = settings.drop + settings.pause
	local function add(length: number, tier: number, step: boolean, lock: boolean)
		table.insert(blows, { start = time, impact = time + length, tier = tier, step = step, lock = lock })
		time += length
	end
	for _ = 1, settings.lockBlows do
		add(settings.lockBlowTime, 1, false, true)
	end
	time += settings.pour
	local last, slowFrom = tierIndex(target), tierIndex(settings.firesFrom)
	for tier = 2, last do
		local length = if tier >= slowFrom then settings.slowBlowTime else settings.blowTime
		if random:NextNumber() < settings.dudChance then
			add(length, tier - 1, false, false)
		end
		add(if tier == last then settings.lastBlowTime[target] or length else length, tier, true, false)
	end
	if last == 1 then
		for _ = 1, settings.duds do
			add(settings.blowTime, 1, false, false)
		end
	end
	return blows
end

-- A jagged bolt that hits `target`; fades by itself.
local function lightning(parent: Instance, target: Vector3, color: Color3)
	local from = target + Vector3.new(random:NextNumber(-3.5, 3.5), 5.5, random:NextNumber(-0.5, 1.5))
	local steps = 8
	local previous = from
	for step = 1, steps do
		local point = from:Lerp(target, step / steps)
		if step < steps then
			point += Vector3.new(random:NextNumber(-0.6, 0.6), random:NextNumber(-0.2, 0.2), random:NextNumber(-0.4, 0.4))
		end
		local bolt = newPart(parent, Vector3.new(0.14, 0.14, (point - previous).Magnitude + 0.1), color:Lerp(Color3.new(1, 1, 1), 0.6), Enum.Material.Neon)
		bolt.CFrame = CFrame.lookAt((previous + point) / 2, point)
		TweenService:Create(bolt, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
		previous = point
	end
end

local function steam(parent: Instance, position: Vector3)
	local anchor = newPart(parent, Vector3.new(1.6, 0.1, 1.6), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
	anchor.Transparency = 1
	anchor.Position = position
	local cloud = Instance.new("ParticleEmitter")
	cloud.Texture = VoxelMaterials.particle
	cloud.Color = ColorSequence.new(Color3.fromRGB(225, 240, 250))
	cloud.LightInfluence = 0.3
	cloud.Size = NumberSequence.new(0.4, 1.5)
	cloud.Transparency = NumberSequence.new(0.45, 1)
	cloud.Lifetime = NumberRange.new(0.8, 1.5)
	cloud.Speed = NumberRange.new(2.5, 5)
	cloud.SpreadAngle = Vector2.new(22, 22)
	cloud.Rate = 0
	cloud.Parent = anchor
	cloud:Emit(34)
end

-- A block at `name` in the smithy, or a place next to the anvil when it is missing.
local function spotNear(spot: BasePart, name: string, otherwise: Vector3): Vector3
	local part = spot.Parent and spot.Parent:FindFirstChild(name)
	return if part and part:IsA("BasePart") then part.Position else spot.CFrame:PointToWorldSpace(otherwise)
end

-- Plays the animation on top of `spot` (the anvil); yields until the player closes it.
function ForgeAnimation.play(spot: BasePart, reward: Reward)
	if not gui then
		buildGui()
	end
	task.spawn(WeaponModels.load, reward.weaponId, settings.loadTimeout) -- at the same time as the chest
	ChestModels.load(reward.stage, settings.loadTimeout)
	WeaponModels.load(reward.weaponId, settings.loadTimeout)
	local camera = workspace.CurrentCamera
	local finalTier = WeaponTiers.list[reward.tier]
	local finalIndex = tierIndex(reward.tier)
	local base = spot.CFrame * CFrame.new(0, -spot.Size.Y / 2, 0) -- turns with the smithy
	local water = spotNear(spot, "QuenchSpot", Vector3.new(-5, 0, 0))
	local furnace = spotNear(spot, "FireSpot", Vector3.new(4, 0, 4))
	local folder = Instance.new("Folder")
	folder.Name = "ForgeAnimation"
	folder.Parent = workspace
	local body, lid, hinge = buildChest(folder, reward.stage)
	local weapon = buildWeapon(folder, reward.weaponId, reward.tier)
	setTransparency(weapon, 1)
	local metal = newPart(folder, METAL_START, WeaponTiers.list.F.color, Enum.Material.Neon)
	metal.Transparency = 1
	local light = Instance.new("PointLight")
	light.Range = 14
	light.Brightness = 0
	light.Parent = metal
	-- Soft light from the camera's side, so the weapon is not a dark shape.
	local lampPart = newPart(folder, Vector3.one * 0.1, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
	lampPart.Transparency = 1
	lampPart.Position = base:PointToWorldSpace(Vector3.new(-1.5, 3.5, -5))
	local lamp = Instance.new("PointLight")
	lamp.Color = Color3.fromRGB(255, 235, 205)
	lamp.Range = 14
	lamp.Brightness = settings.frontLight
	lamp.Parent = lampPart
	local darkness = Instance.new("ColorCorrectionEffect")
	darkness.Name = "ForgeAnimation"
	darkness.Parent = Lighting

	card.Visible = false
	nameLabel.Text = Weapons[reward.weaponId].displayName
	tierLabel.Text = `Tier {reward.tier}`
	tierLabel.TextColor3 = finalTier.color
	resultLabel.Text, resultLabel.TextColor3 = resultText(reward)
	hintLabel.Text = `{ChestUtil.displayName(reward.stage, reward.difficultyId)}  ·  {Controls.text("klik om over te slaan")}`
	tierLetter.Visible = false
	whiteFlash.BackgroundTransparency = 1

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
	local view = CFrame.lookAt(base:PointToWorldSpace(settings.cameraOffset), base:PointToWorldSpace(settings.lookOffset))
	ProximityPromptService.Enabled = false
	MenuStack.open(MENU_NAME)

	local blows = planBlows(reward.tier)
	local lockOpen = blows[settings.lockBlows].impact
	local flyStart = blows[#blows].impact + settings.hold
	local quenchStart = flyStart + settings.fly
	local riseStart = quenchStart + settings.quench
	local time, nextBlow, currentTier = 0, 1, 1
	local landed, quenched, risen, revealed, closed = false, false, false, false, false
	local flash, shake, white, zoom, dark = 0, 0, 0, 0, 0 -- 1 at the impact, then fading
	local fireworksLeft = settings.fireworks[reward.tier] or 0
	local nextFirework = 0
	local lidSpin = CFrame.Angles(random:NextNumber(-9, -6), random:NextNumber(-3, 3), random:NextNumber(-3, 3))
	local pillar: BasePart? = nil

	onClick = function()
		if revealed then
			closed = true
		elseif time < riseStart then
			time = riseStart
			nextBlow = #blows + 1
			zoom = 0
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

	local function setTier(index: number)
		currentTier = index
		tierLetter.Text = WeaponTiers.order[index]
		tierLetter.TextColor3 = WeaponTiers.list[WeaponTiers.order[index]].color
	end

	-- What a blow does the moment the hammer lands.
	local function impact(blow: Blow, number: number)
		local top = base.Position + Vector3.new(0, 0.3, 0)
		SoundPlayer.play("SmithBlow")
		shake = math.max(shake, 0.25)
		if blow.lock then
			burst(folder, top + Vector3.new(0, 0.9, -1.2), Color3.fromRGB(255, 205, 120), 14, 8)
			if number == settings.lockBlows then
				SoundPlayer.play("ChestOpen")
				burst(folder, top + Vector3.new(0, 0.5, 0), WeaponTiers.list.F.color, 30, 7)
				metal.Transparency = 0
			end
			return
		end
		setTier(blow.tier)
		local color = WeaponTiers.list[WeaponTiers.order[blow.tier]].color
		if not blow.step then
			burst(folder, top, Color3.fromRGB(255, 190, 100), 16, 9)
			return
		end
		flash = 1
		burst(folder, top, color, 18 + blow.tier * 9, 7 + blow.tier)
		if blow.tier >= tierIndex(settings.firesFrom) then
			white = 0.45
			shake = 0.6
			burst(folder, furnace, Color3.fromRGB(255, 140, 50), 60, 9)
		end
		if blow.tier >= tierIndex(settings.lightningFrom) then
			lightning(folder, top, color)
			lightning(folder, top, color)
			SoundPlayer.play("Thunder")
			shake = 0.9
			white = 0.6
		end
		if blow.tier >= tierIndex(settings.darkFrom) then
			shake = 1.4
		end
		if blow.tier >= tierIndex(settings.pillarFrom) then
			local column = newPart(folder, Vector3.new(90, 0.4, 0.4), color:Lerp(Color3.new(1, 1, 1), 0.35), Enum.Material.Neon) :: Part
			column.CFrame = CFrame.new(base.Position + Vector3.new(0, 45, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			column.Transparency = 0.25
			TweenService:Create(column, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = Vector3.new(90, 2.4, 2.4) }):Play()
			pillar = column
			shake = 2
			white = 0.85
		end
		if blow.tier == finalIndex and settings.fireworks[reward.tier] then
			nextFirework = time + 0.25
		end
	end

	local function update(dt: number)
		time += dt
		hideCharacters()

		-- The hammer
		local raise = 0
		while nextBlow <= #blows and time >= blows[nextBlow].impact do
			impact(blows[nextBlow], nextBlow)
			nextBlow += 1
		end
		local blow = blows[nextBlow]
		local best = false -- the long swing towards one of the best tiers
		if blow and time > blow.start then
			raise = GhostSmith.swing((time - blow.start) / (blow.impact - blow.start))
			if blow.lock then
				raise = settings.lockRaise + (1 - settings.lockRaise) * raise
			end
			best = blow.step and blow.tier == finalIndex and settings.lastBlowTime[reward.tier] ~= nil
		end
		GhostSmith.control(raise)

		-- Camera, flashes and darkness
		local fade = math.exp(-dt * 6)
		flash *= fade
		shake *= fade
		white *= math.exp(-dt * 5)
		zoom += ((if best then 1 else 0) - zoom) * math.min(1, dt * (if best then 1.6 else 8))
		local darkest = finalIndex >= tierIndex(settings.darkFrom) and (best or currentTier >= tierIndex(settings.darkFrom)) and time < riseStart
		dark += ((if darkest then 1 else 0) - dark) * math.min(1, dt * 3)
		darkness.Brightness = -0.12 * dark
		darkness.Contrast = 0.45 * dark
		whiteFlash.BackgroundTransparency = 1 - white
		local moved = math.clamp(time / settings.drop, 0, 1)
		local wobble = Vector3.new(math.noise(time * 25, 1), math.noise(time * 25, 9), 0) * (shake * settings.shakeAmount * 2)
		camera.CFrame = oldFrame:Lerp(view, TweenService:GetValue(moved, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)) * CFrame.new(wobble)
		camera.FieldOfView = oldFov + (settings.fieldOfView - oldFov) * moved + (settings.zoomFieldOfView - settings.fieldOfView) * zoom

		-- The chest: falls, jolts at every blow, then its lid flies off and it falls apart
		if moved >= 1 and not landed then
			landed = true
			SoundPlayer.play("ChestLand")
		end
		local gone = time - lockOpen
		if gone < settings.pour then
			local height = (1 - moved * moved) * DROP_HEIGHT
			local jolt = if landed then CFrame.Angles(0, 0, math.sin(time * 40) * shake * 0.25) else CFrame.identity
			local chest = base * CFrame.new(0, height, 0) * jolt
			place(body, chest)
			if gone <= 0 then
				place(lid, chest * hinge)
			else
				local arc = Vector3.new(2.6 * gone, 7 * gone - 12 * gone * gone, 5 * gone)
				place(lid, chest * CFrame.new(arc) * hinge * CFrame.identity:Lerp(lidSpin, math.min(gone, 1)))
				local clear = math.clamp((gone - 0.25) / 0.3, 0, 1)
				setTransparency(body, clear)
				setTransparency(lid, clear)
			end
		else
			setTransparency(body, 1)
			setTransparency(lid, 1)
		end

		-- The metal: rises out of the chest, lies down on the anvil, gets longer, goes into the water
		local color = WeaponTiers.list[WeaponTiers.order[currentTier]].color
		metal.Color = color:Lerp(Color3.new(1, 1, 1), 0.12 + flash * 0.75)
		light.Color = color
		local worked = math.clamp((nextBlow - 1 - settings.lockBlows) / (#blows - settings.lockBlows), 0, 1)
		local size = METAL_START:Lerp(METAL_END, worked) * (1 + flash * 0.15)
		if gone > 0 and not quenched then
			local pour = math.clamp(gone / settings.pour, 0, 1)
			local height = 0.6 + math.sin(pour * math.pi) * 1.2 - pour * 0.6
			local position = base.Position + Vector3.new(0, height + size.Y / 2, 0)
			local fly = math.clamp((time - flyStart) / settings.fly, 0, 1)
			position = position:Lerp(water, fly) + Vector3.new(0, math.sin(fly * math.pi) * 1.8, 0)
			metal.Size = size
			metal.CFrame = CFrame.new(position) * CFrame.Angles(0, (1 - pour) * 4, fly * 1.4)
			light.Brightness = settings.metalLight + flash * settings.flashLight
			tierLetter.Visible = pour >= 1
			if pour >= 1 and tierLetter.Text == "" then
				setTier(1)
			end
		end
		letterScale.Scale = 1 + flash * 0.7

		-- Into the water
		if time >= quenchStart and not quenched then
			quenched = true
			metal.Transparency = 1
			light.Brightness = 0
			SoundPlayer.play("SmithQuench")
			steam(folder, water)
		end

		-- The finished weapon
		if time >= riseStart then
			if not risen then
				risen = true
				setTier(finalIndex)
				tierLetter.Visible = false
				setTransparency(weapon, 0)
				steam(folder, water)
				SoundPlayer.play(if settings.fireworks[reward.tier] then "ChestBest" else "ChestReveal")
				burst(folder, water + Vector3.new(0, 0.5, 0), finalTier.color, 50, 9)
				if fireworksLeft > 0 then
					nextFirework = math.max(nextFirework, time)
				end
				if pillar then
					TweenService:Create(pillar, TweenInfo.new(1.2), { Transparency = 1 }):Play()
				end
			end
			local progress = math.clamp((time - riseStart) / settings.rise, 0, 1)
			local eased = TweenService:GetValue(progress, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			local target = base:PointToWorldSpace(settings.weaponOffset)
			local position = water:Lerp(target, eased) + Vector3.new(0, math.sin(progress * math.pi) * 1.2, 0)
			local bob = if progress >= 1 then math.sin((time - riseStart) * 2) * 0.06 else 0
			-- Its side faces the camera at the moment it has risen.
			local turn = math.rad(90 + settings.spinSpeed * (time - riseStart - settings.rise * 0.8))
			place(weapon, CFrame.new(position + Vector3.new(0, bob, 0)) * base.Rotation * CFrame.Angles(0, turn, 0), 0.35 + 0.65 * math.max(eased, 0))
			if progress >= 1 and not revealed then
				revealed = true
				card.Visible = true
				UiKit.popIn(card)
				hintLabel.Text = Controls.text("Klik om verder te gaan")
			end
		end
		if nextFirework > 0 and fireworksLeft > 0 and time >= nextFirework then
			fireworksLeft -= 1
			nextFirework = time + settings.fireworkGap
			local side = if fireworksLeft % 2 == 0 then 1 else -1
			local offset = Vector3.new(side * random:NextNumber(1.2, 3.2), random:NextNumber(2, 4.4), random:NextNumber(-3, -1))
			burst(folder, base:PointToWorldSpace(offset), finalTier.color:Lerp(Color3.fromHSV(random:NextNumber(), 0.6, 1), 0.4), 45, 7)
			SoundPlayer.play("Firework")
		end
	end

	tierLetter.Text = ""
	while not closed do
		-- An error may never leave the player stuck with a frozen camera.
		local ok, err = (pcall :: any)(update, RunService.RenderStepped:Wait())
		if not ok then
			warn(`[ForgeAnimation] {err}`)
			break
		end
	end

	onClick = nil
	onHidden = nil
	GhostSmith.control(nil)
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
	darkness:Destroy()
	folder:Destroy()
	MenuStack.close(MENU_NAME)
end

return ForgeAnimation
