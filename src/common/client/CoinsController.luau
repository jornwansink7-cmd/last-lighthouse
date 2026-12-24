--!strict
-- Shows the player's coins on a paper note at the bottom-right: in a match above the weapon plate. Above them,
-- in the lobby and the Schrootexpeditie, their Schroot (scrap).
-- Coins and scrap only change on the server (see DataService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GameState = require(ReplicatedStorage.Shared.GameState)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local PlayerAttr = GameState.PlayerAttributes

local MARGIN = 24
local MATCH_BOTTOM = 152 -- above the weapon plate, also when that shows two weapons
local NOTE_SIZE = Vector2.new(176, 42)
local GAP = 8

local colors = Theme.post.colors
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
		amountLabel.TextColor3 = if coins > shownCoins then colors.green else colors.red
		TweenService:Create(amountLabel, TweenInfo.new(0.6), { TextColor3 = colors.ink }):Play()
	end
	shownCoins = coins
end

-- A note with a small icon and an amount, `bottom` pixels above the bottom of the screen.
local function newNote(gui: ScreenGui, name: string, bottom: number, icon: Color3, rim: Color3, circle: boolean): TextLabel
	local note = PostKit.paper(gui, name, UDim2.new(1, -MARGIN, 1, -bottom), UDim2.fromOffset(NOTE_SIZE.X, NOTE_SIZE.Y))
	note.AnchorPoint = Vector2.new(1, 1)
	local size = if circle then 22 else 17
	local mark = UiKit.frame(note, "Icon", icon, UDim2.new(0, 24, 0.5, 0), UDim2.fromOffset(size, size))
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.Rotation = if circle then 0 else 45
	if circle then
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(1, 0)
		round.Parent = mark
	end
	UiKit.border(mark, rim, 2)
	local amount = PostKit.text(note, "Amount", "…", 25, colors.ink, true)
	amount.TextXAlignment = Enum.TextXAlignment.Right
	amount.Position = UDim2.fromOffset(44, 2)
	amount.Size = UDim2.new(1, -58, 1, 0)
	return amount
end

local function build(inMatch: boolean, showScrap: boolean)
	local gui = Instance.new("ScreenGui")
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Name = "CoinsHud"
	gui.ResetOnSpawn = false
	local bottom = if inMatch then MATCH_BOTTOM else MARGIN
	amountLabel = newNote(gui, "Coins", bottom, Theme.colors.coin, colors.brassDark, true)
	if showScrap then
		scrapLabel = newNote(gui, "Scrap", bottom + NOTE_SIZE.Y + GAP, Theme.colors.scrap, colors.enamelLight, false)
	end
	UiKit.scaleHud(gui)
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
