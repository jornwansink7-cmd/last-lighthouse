--!strict
-- Draws the light beam, the oil bar and the in-light glow on enemies, and lets the
-- Light Keeper aim the beam with the crosshair. All of this is visual or a request:
-- the server decides where the beam points, who is in the light and how much oil is left.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Lenses = require(ReplicatedStorage.Shared.Config.Lenses)
local Lighthouse = require(ReplicatedStorage.Shared.Config.Lighthouse)
local Theme = require(ReplicatedStorage.Shared.Config.Theme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Attr = GameState.Attributes
local EnemyAttr = GameState.EnemyAttributes
local PlayerAttr = GameState.PlayerAttributes

local ENEMY_TAG = "Enemy"
local GROUND_HEIGHT = 0.2 -- top of the beach, where the beam ends
local POOL_HEIGHT = 10 -- studs above the ground for the light pools
local POOL_DISTANCES = { 0.35, 0.7 } -- fractions of the beam range

local player = Players.LocalPlayer

local LightController = {}

local lampPosition: Vector3
local endPart: Part
local beam: Beam
local pools: { Part } = {}
local displayYaw = 0
local shownLens: string? = nil
local lastAimSent = 0

local oilFill: Frame
local oilLabel: TextLabel
local keeperHint: TextLabel

local function makeAnchoredPart(name: string, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	part.Parent = parent
	return part
end

local function buildBeam()
	local folder = Instance.new("Folder")
	folder.Name = "LightBeamFx"
	folder.Parent = workspace

	local startPart = makeAnchoredPart("BeamStart", folder)
	startPart.Position = lampPosition
	endPart = makeAnchoredPart("BeamEnd", folder)

	local attachment0 = Instance.new("Attachment")
	attachment0.Parent = startPart
	local attachment1 = Instance.new("Attachment")
	attachment1.Parent = endPart

	local endWidth = 2 * Lighthouse.beamRange * math.tan(math.rad(Lighthouse.beamAngle / 2))
	beam = Instance.new("Beam")
	beam.Attachment0 = attachment0
	beam.Attachment1 = attachment1
	beam.Width0 = Lighthouse.beamStartWidth
	beam.Width1 = endWidth
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Color = ColorSequence.new(Lighthouse.beamColor)
	beam.Transparency = NumberSequence.new(Lighthouse.beamTransparency, 1)
	beam.Segments = 1
	beam.Enabled = false
	beam.Parent = startPart

	for index in POOL_DISTANCES do
		local pool = makeAnchoredPart(`Pool{index}`, folder)
		local light = Instance.new("PointLight")
		light.Color = Lighthouse.beamColor
		light.Range = Lighthouse.poolLightRange
		light.Brightness = Lighthouse.poolLightBrightness
		light.Shadows = false
		light.Parent = pool
		table.insert(pools, pool)
	end
end

local function buildGui()
	local gui = Instance.new("ScreenGui")
	gui.Name = "LightHud"
	gui.ResetOnSpawn = false

	local bar = Instance.new("Frame")
	bar.Name = "OilBar"
	bar.AnchorPoint = Vector2.new(0, 1)
	bar.Position = UDim2.new(0, 24, 1, -24)
	bar.Size = UDim2.fromOffset(240, 22)
	bar.BackgroundColor3 = Theme.colors.panel
	bar.BackgroundTransparency = 0.2
	bar.Parent = gui
	Instance.new("UICorner").Parent = bar

	oilFill = Instance.new("Frame")
	oilFill.Name = "Fill"
	oilFill.Size = UDim2.fromScale(1, 1)
	oilFill.BackgroundColor3 = Theme.colors.oil
	oilFill.Parent = bar
	Instance.new("UICorner").Parent = oilFill

	oilLabel = Instance.new("TextLabel")
	oilLabel.Name = "Label"
	oilLabel.Size = UDim2.fromScale(1, 1)
	oilLabel.BackgroundTransparency = 1
	oilLabel.FontFace = Theme.fonts.body
	oilLabel.TextSize = 14
	oilLabel.TextColor3 = Theme.colors.text
	oilLabel.TextStrokeTransparency = 0.5
	oilLabel.Parent = bar

	keeperHint = Instance.new("TextLabel")
	keeperHint.Name = "KeeperHint"
	keeperHint.AnchorPoint = Vector2.new(0.5, 1)
	keeperHint.Position = UDim2.new(0.5, 0, 1, -90)
	keeperHint.Size = UDim2.fromOffset(600, 26)
	keeperHint.BackgroundTransparency = 1
	keeperHint.FontFace = Theme.fonts.body
	keeperHint.TextSize = 18
	keeperHint.TextColor3 = Theme.colors.oil
	keeperHint.TextStrokeTransparency = 0.4
	keeperHint.Text = `Lichtwachter · richt met de muis · {Lighthouse.toggleLightKey.Name} licht aan/uit · {Lighthouse.releaseKey.Name} loslaten`
	keeperHint.Visible = false
	keeperHint.Parent = gui

	UiKit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")
end

local function isKeeper(): boolean
	return player:GetAttribute(PlayerAttr.IsLightKeeper) == true
end

local function getNumber(name: string): number
	local value = ReplicatedStorage:GetAttribute(name)
	return if typeof(value) == "number" then value else 0
end

local function updateBeam(dt: number)
	local targetYaw = getNumber(Attr.BeamYaw)
	local delta = (targetYaw - displayYaw + 180) % 360 - 180
	displayYaw += delta * math.min(1, dt * Lighthouse.beamTurnSmoothing)

	local radians = math.rad(displayYaw)
	local direction = Vector3.new(math.sin(radians), 0, math.cos(radians))
	local groundCenter = Vector3.new(lampPosition.X, GROUND_HEIGHT, lampPosition.Z)
	endPart.Position = groundCenter + direction * Lighthouse.beamRange
	for index, pool in pools do
		pool.Position = groundCenter + direction * (Lighthouse.beamRange * POOL_DISTANCES[index]) + Vector3.yAxis * POOL_HEIGHT
	end

	-- Tint the beam with the active lens.
	local lensType = ReplicatedStorage:GetAttribute(Attr.LensType)
	local lensKey = if typeof(lensType) == "string" then lensType else ""
	if lensKey ~= shownLens then
		shownLens = lensKey
		local lens = Lenses.list[lensKey]
		local color = if lens then lens.beamColor else Lighthouse.beamColor
		beam.Color = ColorSequence.new(color)
		for _, pool in pools do
			(pool:FindFirstChildOfClass("PointLight") :: PointLight).Color = color
		end
	end

	local on = ReplicatedStorage:GetAttribute(Attr.LightOn) == true
	beam.Enabled = on
	for _, pool in pools do
		(pool:FindFirstChildOfClass("PointLight") :: PointLight).Enabled = on
	end
end

local function updateGui()
	local maxOil = getNumber(Attr.MaxOil)
	local oil = getNumber(Attr.Oil)
	local ratio = if maxOil > 0 then math.clamp(oil / maxOil, 0, 1) else 0
	oilFill.Size = UDim2.fromScale(ratio, 1)
	oilFill.Visible = ratio > 0
	oilLabel.Text = `Olie  {math.floor(oil)} / {maxOil}`
	keeperHint.Visible = isKeeper()
end

-- The Light Keeper aims at the point on the ground under the crosshair.
local function sendAim()
	local camera = workspace.CurrentCamera
	local now = os.clock()
	if not camera or not isKeeper() or now - lastAimSent < Lighthouse.aimSendInterval then
		return
	end
	lastAimSent = now

	local origin = camera.CFrame.Position
	local direction = camera.CFrame.LookVector * Lighthouse.aimMaxDistance
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local character = player.Character
	params.FilterDescendantsInstances = if character then { character } else {}
	local result = workspace:Raycast(origin, direction, params)
	local target = if result then result.Position else origin + direction
	Remotes.get("AimLight"):FireServer(target)
end

local function watchEnemy(model: Instance)
	if not model:IsA("Model") then
		return
	end
	local function refresh()
		local highlight = model:FindFirstChild("InLightGlow")
		local inLight = model:GetAttribute(EnemyAttr.InLight) == true
		if inLight and not highlight then
			local glow = Instance.new("Highlight")
			glow.Name = "InLightGlow"
			glow.FillColor = Lighthouse.inLightHighlightColor
			glow.FillTransparency = Lighthouse.inLightHighlightTransparency
			glow.OutlineTransparency = 1
			glow.DepthMode = Enum.HighlightDepthMode.Occluded
			glow.Parent = model
		elseif not inLight and highlight then
			highlight:Destroy()
		end
	end
	model:GetAttributeChangedSignal(EnemyAttr.InLight):Connect(refresh)
	refresh()
end

function LightController:Init()
	local lighthouse = workspace:WaitForChild("Map"):WaitForChild("Lighthouse")
	lampPosition = (lighthouse:WaitForChild("Lamp") :: BasePart).Position
	buildBeam()
	buildGui()
end

function LightController:Start()
	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed or not isKeeper() then
			return
		end
		if input.KeyCode == Lighthouse.toggleLightKey then
			Remotes.get("ToggleLight"):FireServer()
		elseif input.KeyCode == Lighthouse.releaseKey then
			Remotes.get("ReleaseLight"):FireServer()
		end
	end)

	CollectionService:GetInstanceAddedSignal(ENEMY_TAG):Connect(watchEnemy)
	for _, model in CollectionService:GetTagged(ENEMY_TAG) do
		watchEnemy(model)
	end

	RunService.RenderStepped:Connect(function(dt: number)
		updateBeam(dt)
		updateGui()
		sendAim()
	end)
end

return LightController
