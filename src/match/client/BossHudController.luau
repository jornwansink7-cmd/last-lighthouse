--!strict
-- The boss HUD, in every match place: the health bar at the top while a boss lives (attributes
-- BossName/BossHealth/BossMaxHealth written by the Boss role) and the yellow note announcing
-- its next attack (remote BossAlert). Hidden once the match is won or lost.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Bosses = require(ReplicatedStorage.Shared.Config.Bosses)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local Attr = GameState.Attributes
local States = GameState.MatchStates
local colors = Theme.post.colors

local BAR_TOP = 142 -- pixels from the top: under the defense wave gauge and the story objective
local BAR_WIDTH = 620
local PANEL_HEIGHT = 74
local GAUGE_SIZE = 98 -- hangs over the left end of the plate
local TEXT_LEFT = 60
local ALERT_TOP = 244
local ALERT_WIDTH = 760

local BossHudController = {}

local panel: Frame
local nameLabel: TextLabel
local healthLabel: TextLabel
local fill: Frame
local gauge: PostKit.Gauge
local alert: PostKit.Note
local alertScale: UIScale
local alertToken = 0

local function attr(name: string, default: any): any
	local value = ReplicatedStorage:GetAttribute(name)
	return if value == nil then default else value
end

local function build(gui: ScreenGui)
	panel = PostKit.plate(gui, "BossBar", UDim2.new(0.5, GAUGE_SIZE / 4, 0, BAR_TOP), UDim2.fromOffset(BAR_WIDTH, PANEL_HEIGHT), nil, true)
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Visible = false
	nameLabel = PostKit.text(panel, "Name", "", 23, colors.cream, true)
	nameLabel.Position = UDim2.fromOffset(TEXT_LEFT, 9)
	nameLabel.Size = UDim2.new(0.65, -TEXT_LEFT, 0, 28)
	healthLabel = PostKit.text(panel, "Health", "", 18, colors.creamMuted)
	healthLabel.TextXAlignment = Enum.TextXAlignment.Right
	healthLabel.AnchorPoint = Vector2.new(1, 0)
	healthLabel.Position = UDim2.new(1, -28, 0, 11)
	healthLabel.Size = UDim2.new(0.35, 0, 0, 26)
	fill = PostKit.bar(panel, UDim2.new(0, TEXT_LEFT, 1, -34), UDim2.new(1, -TEXT_LEFT - 28, 0, 17), colors.red)
	gauge = PostKit.gauge(panel, "Gauge", UDim2.new(0, -GAUGE_SIZE / 2, 0.5, -GAUGE_SIZE / 2), GAUGE_SIZE, "BAAS")
	gauge.root.ZIndex = 3

	alert = PostKit.note(gui, "BossAlert", UDim2.new(0.5, 0, 0, ALERT_TOP), ALERT_WIDTH, 26, colors.note)
	alert.root.ZIndex = 4
	alertScale = Instance.new("UIScale")
	alertScale.Parent = alert.root
end

local function showAlert(text: string)
	alertToken += 1
	local token = alertToken
	PostKit.showNote(alert, text)
	alertScale.Scale = 1.25
	local info = TweenInfo.new(Theme.openTime, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	TweenService:Create(alertScale, info, { Scale = 1 }):Play()
	task.delay(Bosses.announceTime, function()
		if alertToken == token then
			PostKit.hideNote(alert)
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
		nameLabel.Text = if attr(Attr.BossRaging, false)
			then `{bossName} (woedend)`
			elseif attr(Attr.BossGuarded, false) then `{bossName} (beschermd)`
			else bossName
		healthLabel.Text = `{UiKit.formatNumber(math.max(0, math.ceil(health)))} / {UiKit.formatNumber(math.ceil(maxHealth))}`
		local fraction = math.clamp(health / maxHealth, 0, 1)
		UiKit.setBar(fill, fraction)
		gauge.value.Text = `{math.ceil(fraction * 100)}%`
		gauge.set(fraction, colors.red)
	end
end

function BossHudController:Start()
	local gui = Instance.new("ScreenGui")
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Name = "BossHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 2
	build(gui)
	UiKit.scaleHud(gui)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	ReplicatedStorage.AttributeChanged:Connect(refresh)
	Remotes.get("BossAlert").OnClientEvent:Connect(showAlert)
	refresh()
end

return BossHudController
