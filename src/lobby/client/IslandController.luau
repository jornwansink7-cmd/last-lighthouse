--!strict
-- Your own island: every player sees their own restored buildings, even though the lobby server is
-- shared. The server keeps both the Broken and the Restored model of every upgrade in the workspace;
-- this controller hides one of them locally (client-side changes are not sent to other players).
-- Also shows the boards (name, price, status), lights up the next board and plays the restore effect.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Chests = require(ReplicatedStorage.Shared.Config.Chests)
local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local LobbyModelBuilder = require(script.Parent.LobbyModelBuilder)
local SmithyScene = require(script.Parent.SmithyScene)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)

local PlayerAttr = GameState.PlayerAttributes

local PROMPT_NAME = "RestorePrompt" -- created by UpgradeService on the server

local player = Players.LocalPlayer

type Spot = {
	index: number,
	upgrade: Upgrades.UpgradeConfig,
	folder: Instance,
	broken: Model,
	restored: Model,
	board: Model,
	sign: BasePart,
	glow: Highlight,
	signLight: PointLight,
	labels: { { title: TextLabel, price: TextLabel, status: TextLabel } },
}

local IslandController = {}

local spots: { Spot } = {}
local shownBought: number? = nil -- nil until the player's data has loaded

-- Hides or shows a model for this player only.
local function setShown(spot: Spot, model: Model, shown: boolean)
	model.Parent = if shown then spot.folder else nil
end

local function makeLabel(parent: Instance, name: string, y: number, height: number, font: Font, size: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Position = UDim2.fromScale(0.05, y)
	label.Size = UDim2.fromScale(0.9, height)
	label.BackgroundTransparency = 1
	label.FontFace = font
	label.TextSize = size
	label.TextScaled = false
	label.TextWrapped = true
	label.TextColor3 = color
	label.Parent = parent
	return label
end

-- A sign has text on both big faces, so you can read it from either side.
local function buildSignGui(spot: Spot)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Name = `SignGui{face.Name}`
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 0
		gui.Adornee = spot.sign
		gui.Parent = spot.sign

		local panel = Instance.new("Frame")
		panel.Size = UDim2.fromScale(1, 1)
		panel.BackgroundColor3 = Theme.colors.panel
		panel.BorderSizePixel = 0
		panel.Parent = gui
		local border = Instance.new("UIStroke")
		border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		border.Color = Theme.colors.gold
		border.Thickness = 6
		border.Parent = panel

		local title = makeLabel(panel, "Title", 0.08, 0.36, Theme.fonts.title, 46, Theme.colors.text)
		title.Text = spot.upgrade.displayName
		local price = makeLabel(panel, "Price", 0.46, 0.2, Theme.fonts.title, 34, Theme.colors.coin)
		price.Text = `{spot.upgrade.price} coins`
		local status = makeLabel(panel, "Status", 0.68, 0.26, Theme.fonts.body, 26, Theme.colors.textMuted)
		table.insert(spot.labels, { title = title, price = price, status = status })
	end
end

local function setPromptEnabled(spot: Spot, enabled: boolean)
	local prompt = spot.sign:FindFirstChild(PROMPT_NAME)
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.Enabled = enabled -- local only; the server checks the order again anyway
	end
end

-- Updates one board for how many upgrades are bought.
local function refreshBoard(spot: Spot, bought: number)
	local isNext = spot.index == bought + 1
	local isDone = spot.index <= bought
	spot.glow.Enabled = isNext
	spot.signLight.Enabled = isNext
	setPromptEnabled(spot, isNext)
	for _, labels in spot.labels do
		labels.price.Visible = not isDone
		if isDone then
			labels.status.Text = "Hersteld"
			labels.status.TextColor3 = Theme.colors.good
		elseif isNext then
			labels.status.Text = spot.upgrade.effect
			labels.status.TextColor3 = Theme.colors.text
		else
			labels.status.Text = `Eerst: {Upgrades.list[bought + 1].displayName}`
			labels.status.TextColor3 = Theme.colors.textMuted
		end
	end
end

local function playRestoreEffect(spot: Spot)
	-- Centre of whatever is there now (the broken model, or the restored one for an empty broken model).
	local source = if #spot.broken:GetDescendants() > 0 then spot.broken else spot.restored
	local center, size = source:GetBoundingBox()

	local anchor = Instance.new("Part")
	anchor.Name = "RestoreEffect"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(size.X, 1, size.Z)
	anchor.CFrame = CFrame.new(center.Position.X, center.Position.Y - size.Y / 2 + 1, center.Position.Z)
	anchor.Parent = workspace

	local dust = Instance.new("ParticleEmitter")
	dust.Color = ColorSequence.new(Lobby.dustColor)
	dust.Size = NumberSequence.new(2, 5)
	dust.Transparency = NumberSequence.new(0.3, 1)
	dust.Lifetime = NumberRange.new(1, 1.8)
	dust.Speed = NumberRange.new(4, 10)
	dust.SpreadAngle = Vector2.new(180, 180)
	dust.Rate = 0
	dust.Parent = anchor
	dust:Emit(math.clamp(math.floor(size.Magnitude * 2), 30, 120))

	local sparks = Instance.new("ParticleEmitter")
	sparks.Color = ColorSequence.new(Lobby.sparkColor)
	sparks.LightEmission = 1
	sparks.Size = NumberSequence.new(0.35, 0)
	sparks.Lifetime = NumberRange.new(0.5, 1)
	sparks.Speed = NumberRange.new(15, 28)
	sparks.SpreadAngle = Vector2.new(60, 60)
	sparks.Acceleration = Vector3.new(0, -30, 0)
	sparks.EmissionDirection = Enum.NormalId.Top
	sparks.Rate = 0
	sparks.Parent = anchor
	sparks:Emit(50)

	SoundPlayer.play("Buy")
	SoundPlayer.play("IslandBuild", { position = anchor.Position })
	Debris:AddItem(anchor, Lobby.restoreEffectTime + 3)

	task.delay(Lobby.restoreEffectTime, function()
		setShown(spot, spot.broken, false)
		local transparency: { [BasePart]: number } = {} -- as it was
		for _, descendant in spot.restored:GetDescendants() do
			if descendant:IsA("BasePart") then
				transparency[descendant] = descendant.Transparency
				descendant.Transparency = 1
			end
		end
		setShown(spot, spot.restored, true)
		for part, original in transparency do
			TweenService:Create(part, TweenInfo.new(Lobby.restoreFadeTime), { Transparency = original }):Play()
		end
		SoundPlayer.play("IslandDone", { position = anchor.Position })
		sparks:Emit(40)
	end)
end

local function refresh()
	if player:GetAttribute(PlayerAttr.DataLoaded) ~= true then
		return
	end
	local value = player:GetAttribute(PlayerAttr.UpgradesBought)
	local bought = if typeof(value) == "number" then value else 0

	for _, spot in spots do
		local wasRestored = shownBought ~= nil and spot.index <= shownBought
		local isRestored = spot.index <= bought
		if isRestored and not wasRestored and shownBought ~= nil then
			playRestoreEffect(spot) -- just bought: swap with an effect
		elseif isRestored ~= wasRestored or shownBought == nil then
			setShown(spot, spot.broken, not isRestored)
			setShown(spot, spot.restored, isRestored)
		end
		refreshBoard(spot, bought)
	end
	shownBought = bought
end

local function findSpot(folder: Instance, index: number, upgrade: Upgrades.UpgradeConfig): Spot?
	local spotFolder = folder:WaitForChild(upgrade.id, 10)
	if not spotFolder then
		warn(`[IslandController] no models for upgrade "{upgrade.id}"`)
		return nil
	end
	local broken = spotFolder:WaitForChild("Broken") :: Model
	local restored = spotFolder:WaitForChild("Restored") :: Model
	local board = spotFolder:WaitForChild("Board") :: Model
	local sign = board:WaitForChild("Sign") :: BasePart

	local glow = Instance.new("Highlight")
	glow.FillTransparency = 1
	glow.OutlineColor = Lobby.nextBoardGlowColor
	glow.DepthMode = Enum.HighlightDepthMode.Occluded
	glow.Enabled = false
	glow.Parent = board

	local signLight = Instance.new("PointLight")
	signLight.Color = Lobby.nextBoardGlowColor
	signLight.Range = 12
	signLight.Brightness = 2
	signLight.Enabled = false
	signLight.Parent = sign

	LobbyModelBuilder.dress(upgrade.id, broken, restored)
	if upgrade.id == Chests.upgradeId then
		SmithyScene.start(restored)
	end

	local spot: Spot = {
		index = index,
		upgrade = upgrade,
		folder = spotFolder,
		broken = broken,
		restored = restored,
		board = board,
		sign = sign,
		glow = glow,
		signLight = signLight,
		labels = {},
	}
	buildSignGui(spot)
	-- The prompt is made by the server and may arrive a moment later.
	task.spawn(function()
		if sign:WaitForChild(PROMPT_NAME, 30) and shownBought ~= nil then
			refreshBoard(spot, shownBought)
		end
	end)
	return spot
end

function IslandController:Start()
	local folder = workspace:WaitForChild("Lobby"):WaitForChild("Upgrades")
	for index, upgrade in Upgrades.list do
		local spot = findSpot(folder, index, upgrade)
		if spot then
			table.insert(spots, spot)
			-- Until the data has loaded, everything looks broken.
			setShown(spot, spot.restored, false)
		end
	end
	player:GetAttributeChangedSignal(PlayerAttr.UpgradesBought):Connect(refresh)
	player:GetAttributeChangedSignal(PlayerAttr.DataLoaded):Connect(refresh)
	refresh()
end

return IslandController
