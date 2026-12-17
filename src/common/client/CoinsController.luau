--!strict
-- Shows the player's coins at the bottom-right: in a match left of the weapon card. Above them,
-- in the lobby and the Schrootexpeditie, their Schroot (scrap).
-- Coins and scrap only change on the server (see DataService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GameState = require(ReplicatedStorage.Shared.GameState)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local PlayerAttr = GameState.PlayerAttributes

local player = Players.LocalPlayer

local CoinsController = {}

local amountLabel: TextLabel
local shownCoins: number? = nil
local scrapLabel: TextLabel? = nil

local function refreshScrap()
	local label = scrapLabel
	if not label then
		return
	end
	local scrap = player:GetAttribute(PlayerAttr.Scrap)
	label.Text = if typeof(scrap) == "number" then UiKit.formatNumber(scrap) else "…"
end

local function refresh()
	local coins = player:GetAttribute(PlayerAttr.Coins)
	if player:GetAttribute(PlayerAttr.DataLoaded) ~= true or typeof(coins) ~= "number" then
		amountLabel.Text = "…"
		return
	end
	amountLabel.Text = UiKit.formatNumber(coins)
	if shownCoins and coins ~= shownCoins then
		if coins > shownCoins then
			SoundPlayer.play("Coins")
		end
		-- Short pop so you notice the change.
		amountLabel.TextColor3 = if coins > shownCoins then Theme.colors.coin else Theme.colors.danger
		TweenService:Create(amountLabel, TweenInfo.new(0.6), { TextColor3 = Theme.colors.text }):Play()
	end
	shownCoins = coins
end

-- A second, smaller panel above the coins with a grey cog for Schroot.
local function buildScrap(gui: ScreenGui, panel: Frame)
	local scrapPanel = Instance.new("Frame")
	scrapPanel.Name = "Scrap"
	scrapPanel.AnchorPoint = Vector2.new(1, 1)
	scrapPanel.Position = panel.Position - UDim2.fromOffset(0, 60)
	scrapPanel.Size = UDim2.fromOffset(190, 44)
	scrapPanel.BackgroundColor3 = Theme.colors.panel
	scrapPanel.BackgroundTransparency = 0.15
	scrapPanel.Parent = gui
	local icon = Instance.new("Frame")
	icon.Name = "ScrapIcon"
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.new(0, 14, 0.5, 0)
	icon.Size = UDim2.fromOffset(24, 24)
	icon.Rotation = 45
	icon.BackgroundColor3 = Theme.colors.scrap
	icon.Parent = scrapPanel
	local rim = Instance.new("UIStroke")
	rim.Color = Theme.colors.woodDark
	rim.Thickness = 3
	rim.Parent = icon
	local label = Instance.new("TextLabel")
	label.Name = "Amount"
	label.AnchorPoint = Vector2.new(1, 0.5)
	label.Position = UDim2.new(1, -14, 0.5, 0)
	label.Size = UDim2.new(1, -64, 1, 0)
	label.BackgroundTransparency = 1
	label.FontFace = Theme.fonts.title
	label.TextSize = 26
	label.TextXAlignment = Enum.TextXAlignment.Right
	label.TextColor3 = Theme.colors.text
	label.TextStrokeTransparency = 0.5
	label.Text = "…"
	label.Parent = scrapPanel
	scrapLabel = label
end

local function build(inMatch: boolean, showScrap: boolean)
	local gui = Instance.new("ScreenGui")
	gui.Name = "CoinsHud"
	gui.ResetOnSpawn = false

	local panel = Instance.new("Frame")
	panel.Name = "Coins"
	panel.AnchorPoint = Vector2.new(1, 1)
	panel.Position = if inMatch then UDim2.new(1, -340, 1, -24) else UDim2.new(1, -24, 1, -24)
	panel.Size = UDim2.fromOffset(190, 52)
	panel.BackgroundColor3 = Theme.colors.panel
	panel.BackgroundTransparency = 0.15
	panel.Parent = gui
	if showScrap then
		buildScrap(gui, panel)
	end
	UiKit.scaleHud(gui)

	local coin = Instance.new("Frame")
	coin.Name = "CoinIcon"
	coin.AnchorPoint = Vector2.new(0, 0.5)
	coin.Position = UDim2.new(0, 12, 0.5, 0)
	coin.Size = UDim2.fromOffset(30, 30)
	coin.BackgroundColor3 = Theme.colors.coin
	coin.Parent = panel
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = coin
	local rim = Instance.new("UIStroke")
	rim.Color = Theme.colors.goldDark
	rim.Thickness = 3
	rim.Parent = coin

	amountLabel = Instance.new("TextLabel")
	amountLabel.Name = "Amount"
	amountLabel.AnchorPoint = Vector2.new(1, 0.5)
	amountLabel.Position = UDim2.new(1, -14, 0.5, 0)
	amountLabel.Size = UDim2.new(1, -64, 1, 0)
	amountLabel.BackgroundTransparency = 1
	amountLabel.FontFace = Theme.fonts.title
	amountLabel.TextSize = 30
	amountLabel.TextXAlignment = Enum.TextXAlignment.Right
	amountLabel.TextColor3 = Theme.colors.text
	amountLabel.TextStrokeTransparency = 0.5
	amountLabel.Text = "…"
	amountLabel.Parent = panel

	UiKit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")
end

function CoinsController:Start()
	while ReplicatedStorage:GetAttribute(GameState.Attributes.PlaceKind) == nil do
		ReplicatedStorage.AttributeChanged:Wait()
	end
	local place = ReplicatedStorage:GetAttribute(GameState.Attributes.PlaceKind)
	local kinds = GameState.PlaceKinds
	build(place ~= kinds.Lobby, place == kinds.Lobby or place == kinds.Expedition)
	player:GetAttributeChangedSignal(PlayerAttr.Coins):Connect(refresh)
	player:GetAttributeChangedSignal(PlayerAttr.Scrap):Connect(refreshScrap)
	refreshScrap()
	player:GetAttributeChangedSignal(PlayerAttr.DataLoaded):Connect(refresh)
	refresh()
end

return CoinsController
