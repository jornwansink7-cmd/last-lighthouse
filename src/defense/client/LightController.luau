--!strict
-- Draws the light beam and the in-light glow on enemies, and lets the Light Keeper aim the beam
-- with the crosshair. All of this is visual or a request: the server decides where the beam
-- points, how far it reaches and who is in the light.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Controls = require(ReplicatedStorage.Shared.Controls)
local ControlsConfig = require(ReplicatedStorage.Shared.Config.Controls)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Lighthouse = require(ReplicatedStorage.Shared.Config.Lighthouse)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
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
local lastAimSent = 0

local keeperHint: Frame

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

	beam = Instance.new("Beam")
	beam.Attachment0 = attachment0
	beam.Attachment1 = attachment1
	beam.Width0 = Lighthouse.beamStartWidth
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
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local hint = PostKit.namePlate(gui, "KeeperHint", UDim2.new(0.5, 0, 1, -90), 40, 18)
	hint.TextColor3 = Theme.post.colors.note
	keeperHint = hint.Parent :: Frame
	Controls.follow(function()
		keeperHint.Position = if Controls.isTouch() then ControlsConfig.touch.keeperHint else UDim2.new(0.5, 0, 1, -90)
		local aim = if Controls.isPad() then "de rechterstick" else "de muis"
		local toggle, release = Controls.label("toggleLight", Lighthouse.toggleLightKey), Controls.label("releaseLight", Lighthouse.releaseKey)
		if Controls.isTouch() then
			hint.Text = "Lichtwachter · richt door te slepen"
			return
		end
		hint.Text = `Lichtwachter · richt met {aim} · {toggle} licht aan/uit · {release} loslaten`
	end)
	keeperHint.AnchorPoint = Vector2.new(0.5, 1)
	keeperHint.Visible = false

	UiKit.scaleHud(gui)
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

	local range = getNumber(Attr.BeamRange)
	if range <= 0 then
		range = Lighthouse.beamRange
	end
	local angle = getNumber(Attr.BeamAngle)
	if angle <= 0 then
		angle = Lighthouse.beamAngle
	end
	beam.Width1 = 2 * range * math.tan(math.rad(angle / 2))

	local radians = math.rad(displayYaw)
	local direction = Vector3.new(math.sin(radians), 0, math.cos(radians))
	local groundCenter = Vector3.new(lampPosition.X, GROUND_HEIGHT, lampPosition.Z)
	endPart.Position = groundCenter + direction * range
	for index, pool in pools do
		pool.Position = groundCenter + direction * (range * POOL_DISTANCES[index]) + Vector3.yAxis * POOL_HEIGHT
	end

	local on = ReplicatedStorage:GetAttribute(Attr.LightOn) == true
	beam.Enabled = on
	for _, pool in pools do
		(pool:FindFirstChildOfClass("PointLight") :: PointLight).Enabled = on
	end
end

-- Somebody in the group may have a colour of their own (Config/Shop.beam).
local function updateColor()
	local value = ReplicatedStorage:GetAttribute(Attr.BeamColor)
	local color = if typeof(value) == "Color3" then value else Lighthouse.beamColor
	beam.Color = ColorSequence.new(color)
	for _, pool in pools do
		(pool:FindFirstChildOfClass("PointLight") :: PointLight).Color = color
	end
end

local function updateGui()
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
	ReplicatedStorage:GetAttributeChangedSignal(Attr.BeamColor):Connect(updateColor)
	updateColor()
	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed or not isKeeper() then
			return
		end
		if Controls.is(input, "toggleLight", Lighthouse.toggleLightKey) then
			Remotes.get("ToggleLight"):FireServer()
		elseif Controls.is(input, "releaseLight", Lighthouse.releaseKey) and not MenuStack.isBusy() then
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
