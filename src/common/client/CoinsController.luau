--!strict
-- Shows the player's coins on a paper note at the bottom-right: in a match above the weapon plate. Above them,
-- in the lobby and the Schrootexpeditie, their Schroot (scrap).
-- Coins and scrap only change on the server (see DataService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Controls = require(ReplicatedStorage.Shared.Controls)
local ControlsConfig = require(ReplicatedStorage.Shared.Config.Controls)
local GameState = require(ReplicatedStorage.Shared.GameState)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local PlayerAttr = GameState.PlayerAttributes

local MARGIN = 24
local MATCH_BOTTOM = 162 -- above the weapon plate, also when that shows two weapons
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
	if not label or player:GetAttribute(PlayerAttr.HoldMoney) then
		return
	end
	local scrap = player:GetAttribute(PlayerAttr.Scrap)
	label.Text = if typeof(scrap) == "number" then UiKit.formatNumber(scrap) else "…"
end

local function refresh()
	if player:GetAttribute(PlayerAttr.HoldMoney) then
		return -- the lucky wheel is still turning
	end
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

-- A note with an amount, `bottom` pixels above the bottom of the screen.
local function newNote(gui: ScreenGui, kind: string, bottom: number, inMatch: boolean): TextLabel
	local amount = PostKit.money(gui, kind, UDim2.new(1, -MARGIN, 1, -bottom), UDim2.fromOffset(NOTE_SIZE.X, NOTE_SIZE.Y), kind)
	local note = amount.Parent :: Frame
	note.AnchorPoint = Vector2.new(1, 1)
	-- On a touch screen the thumb needs that corner: there they stand at the top.
	Controls.follow(function()
		local top = ControlsConfig.touch.coinsTop + bottom - (if inMatch then MATCH_BOTTOM else MARGIN) + NOTE_SIZE.Y
		note.Position = if Controls.isTouch() then UDim2.new(1, -MARGIN, 0, top) else UDim2.new(1, -MARGIN, 1, -bottom)
	end)
	return amount
end

local function build(inMatch: boolean, showScrap: boolean)
	local gui = Instance.new("ScreenGui")
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Name = "CoinsHud"
	gui.ResetOnSpawn = false
	local bottom = if inMatch then MATCH_BOTTOM else MARGIN
	amountLabel = newNote(gui, "Coins", bottom, inMatch)
	if showScrap then
		scrapLabel = newNote(gui, "Scrap", bottom + NOTE_SIZE.Y + GAP, inMatch)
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
	player:GetAttributeChangedSignal(PlayerAttr.HoldMoney):Connect(function()
		refresh()
		refreshScrap()
	end)
	player:GetAttributeChangedSignal(PlayerAttr.DataLoaded):Connect(refresh)
	refresh()
end

return CoinsController
