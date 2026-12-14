--!strict
-- Your own island: every player sees their own restored buildings, even though the lobby server is
-- shared. The server keeps both the Broken and the Restored model of every upgrade in the workspace;
-- this controller hides one of them locally (client-side changes are not sent to other players).
-- Also shows the boards (name, price, status), lights up the next board and plays the restore effect.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Chests = require(ReplicatedStorage.Shared.Config.Chests)
local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local IslandNature = require(script.Parent.IslandNature)
local LobbyModelBuilder = require(script.Parent.LobbyModelBuilder)
local FireEffect = require(script.Parent.FireEffect)
local RestoreAnimation = require(script.Parent.RestoreAnimation)
local SmithyScene = require(script.Parent.SmithyScene)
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

local CAMPFIRE_ID = "Campfire" -- upgrade id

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
	RestoreAnimation.play(spot.broken, spot.restored, function()
		setShown(spot, spot.broken, false)
	end, function()
		setShown(spot, spot.restored, true)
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
			task.spawn(playRestoreEffect, spot) -- just bought: swap with an effect
		elseif isRestored ~= wasRestored or shownBought == nil then
			setShown(spot, spot.broken, not isRestored)
			setShown(spot, spot.restored, isRestored)
		end
		refreshBoard(spot, bought)
	end
	if bought ~= shownBought then
		IslandNature.setBought(bought, shownBought ~= nil)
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
	elseif upgrade.id == CAMPFIRE_ID then
		task.spawn(FireEffect.start, restored)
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
	task.spawn(IslandNature.start)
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
