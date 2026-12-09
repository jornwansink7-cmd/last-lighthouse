--!strict
-- Shows the player's coins: bottom-right in the lobby, top-right in a match (the weapon HUD
-- sits bottom-right there). Coins only change on the server (see DataService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local PlayerAttr = GameState.PlayerAttributes

local player = Players.LocalPlayer

local CoinsController = {}

local amountLabel: TextLabel
local shownCoins: number? = nil

-- 12345 -> "12.345"
local function formatNumber(value: number): string
	local text = tostring(math.floor(value))
	local formatted = string.reverse((string.gsub(string.reverse(text), "(%d%d%d)", "%1.")))
	if string.sub(formatted, 1, 1) == "." then
		formatted = string.sub(formatted, 2)
	end
	return formatted
end

local function refresh()
	local coins = player:GetAttribute(PlayerAttr.Coins)
	if player:GetAttribute(PlayerAttr.DataLoaded) ~= true or typeof(coins) ~= "number" then
		amountLabel.Text = "…"
		return
	end
	amountLabel.Text = formatNumber(coins)
	if shownCoins and coins ~= shownCoins then
		-- Short pop so you notice the change.
		amountLabel.TextColor3 = if coins > shownCoins then Theme.colors.coin else Theme.colors.danger
		TweenService:Create(amountLabel, TweenInfo.new(0.6), { TextColor3 = Theme.colors.text }):Play()
	end
	shownCoins = coins
end

local function build(inMatch: boolean)
	local gui = Instance.new("ScreenGui")
	gui.Name = "CoinsHud"
	gui.ResetOnSpawn = false

	local panel = Instance.new("Frame")
	panel.Name = "Coins"
	panel.AnchorPoint = if inMatch then Vector2.new(1, 0) else Vector2.new(1, 1)
	panel.Position = if inMatch then UDim2.new(1, -24, 0, 24) else UDim2.new(1, -24, 1, -24)
	panel.Size = UDim2.fromOffset(190, 52)
	panel.BackgroundColor3 = Theme.colors.panel
	panel.BackgroundTransparency = 0.15
	panel.Parent = gui
	Instance.new("UICorner").Parent = panel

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
	build(ReplicatedStorage:GetAttribute(GameState.Attributes.PlaceKind) ~= GameState.PlaceKinds.Lobby)
	player:GetAttributeChangedSignal(PlayerAttr.Coins):Connect(refresh)
	player:GetAttributeChangedSignal(PlayerAttr.DataLoaded):Connect(refresh)
	refresh()
end

return CoinsController
