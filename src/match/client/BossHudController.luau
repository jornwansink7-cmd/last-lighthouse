--!strict
-- The boss HUD, in every match place: the health bar at the top while a boss lives (attributes
-- BossName/BossHealth/BossMaxHealth written by the Boss role) and the big text announcing its
-- next attack (remote BossAlert). Hidden once the match is won or lost.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bosses = require(ReplicatedStorage.Shared.Config.Bosses)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local Attr = GameState.Attributes
local States = GameState.MatchStates
local colors = Theme.colors

local BAR_TOP = 158 -- pixels from the top: under the defense wave lantern and the story objective
local BAR_WIDTH = 640
local PANEL_HEIGHT = 70
local BAR_HEIGHT = 18
local MARKS = { 0.25, 0.5, 0.75 } -- dividers on the bar
local ALERT_TOP = 246

local BossHudController = {}

local panel: Frame
local nameLabel: TextLabel
local healthLabel: TextLabel
local fill: Frame
local alertBand: Frame
local alertLabel: TextLabel
local alertToken = 0

local function attr(name: string, default: any): any
	local value = ReplicatedStorage:GetAttribute(name)
	return if value == nil then default else value
end

local function build(gui: ScreenGui)
	panel = UiKit.frame(gui, "BossBar", colors.panel, UDim2.new(0.5, 0, 0, BAR_TOP), UDim2.fromOffset(BAR_WIDTH, PANEL_HEIGHT))
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.BackgroundTransparency = 0.1
	panel.Visible = false
	UiKit.border(panel, colors.boss, 2)
	nameLabel = UiKit.label(panel, "Name", "", Theme.fonts.title, 30, colors.text)
	nameLabel.Position = UDim2.fromOffset(16, 4)
	nameLabel.Size = UDim2.new(0.65, -16, 0, 34)
	healthLabel = UiKit.label(panel, "Health", "", Theme.fonts.title, 22, colors.textMuted)
	healthLabel.TextXAlignment = Enum.TextXAlignment.Right
	healthLabel.AnchorPoint = Vector2.new(1, 0)
	healthLabel.Position = UDim2.new(1, -16, 0, 8)
	healthLabel.Size = UDim2.new(0.35, 0, 0, 28)
	local bar = UiKit.frame(panel, "Bar", colors.row, UDim2.new(0, 16, 1, -10), UDim2.new(1, -32, 0, BAR_HEIGHT))
	bar.AnchorPoint = Vector2.new(0, 1)
	fill = UiKit.frame(bar, "Fill", colors.boss, UDim2.new(), UDim2.fromScale(1, 1))
	for _, mark in MARKS do
		UiKit.frame(bar, "Mark", colors.textStroke, UDim2.fromScale(mark, 0), UDim2.new(0, 2, 1, 0)).ZIndex = 2
	end

	-- The warning stands on a red band that fades out to both sides.
	alertBand = UiKit.frame(gui, "BossAlert", colors.danger, UDim2.new(0.5, 0, 0, ALERT_TOP), UDim2.fromOffset(0, 54))
	alertBand.AnchorPoint = Vector2.new(0.5, 0)
	alertBand.AutomaticSize = Enum.AutomaticSize.X
	alertBand.Visible = false
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.18, 0.15),
		NumberSequenceKeypoint.new(0.82, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	fade.Parent = alertBand
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 70)
	padding.PaddingRight = UDim.new(0, 70)
	padding.Parent = alertBand
	alertLabel = UiKit.label(alertBand, "Text", "", Theme.fonts.body, 30, colors.text)
	alertLabel.AutomaticSize = Enum.AutomaticSize.X
	alertLabel.Size = UDim2.fromScale(0, 1)
end

local function showAlert(text: string)
	alertToken += 1
	local token = alertToken
	alertLabel.Text = text
	alertBand.Visible = true
	task.delay(Bosses.announceTime, function()
		if alertToken == token then
			alertBand.Visible = false
		end
	end)
end

local function refresh()
	local state = attr(Attr.MatchState, States.Waiting)
	local bossName = attr(Attr.BossName, "")
	panel.Visible = bossName ~= "" and state ~= States.Won and state ~= States.Lost
	if panel.Visible then
		local health = attr(Attr.BossHealth, 0)
		local maxHealth = math.max(attr(Attr.BossMaxHealth, 1), 1)
		nameLabel.Text = bossName
		healthLabel.Text = `{UiKit.formatNumber(math.ceil(health))} / {UiKit.formatNumber(math.ceil(maxHealth))}`
		UiKit.setBar(fill, health / maxHealth)
	end
end

function BossHudController:Start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "BossHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 2
	build(gui)
	UiKit.scaleHud(gui)
	UiKit.skin(gui)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	ReplicatedStorage.AttributeChanged:Connect(refresh)
	Remotes.get("BossAlert").OnClientEvent:Connect(showAlert)
	refresh()
end

return BossHudController
