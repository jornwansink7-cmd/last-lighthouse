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

local BAR_TOP = 186 -- pixels from the top: under the defense wave diamond and the story objective
local BAR_WIDTH = 560
local BAR_HEIGHT = 16

local BossHudController = {}

local panel: Frame
local nameLabel: TextLabel
local fill: Frame
local alertLabel: TextLabel
local alertToken = 0

local function attr(name: string, default: any): any
	local value = ReplicatedStorage:GetAttribute(name)
	return if value == nil then default else value
end

local function newLabel(parent: Instance, name: string, size: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.FontFace = Theme.fonts.title
	label.TextSize = size
	label.TextColor3 = color
	label.TextStrokeColor3 = colors.textStroke
	label.TextStrokeTransparency = 0.4
	label.Text = ""
	label.Parent = parent
	return label
end

local function build(gui: ScreenGui)
	panel = Instance.new("Frame")
	panel.Name = "BossBar"
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Position = UDim2.new(0.5, 0, 0, BAR_TOP)
	panel.Size = UDim2.fromOffset(BAR_WIDTH, BAR_HEIGHT + 34)
	panel.BackgroundColor3 = colors.panel
	panel.BackgroundTransparency = 0.15
	panel.Visible = false
	panel.Parent = gui
	nameLabel = newLabel(panel, "Name", 24, colors.text)
	nameLabel.Position = UDim2.fromOffset(0, 2)
	nameLabel.Size = UDim2.new(1, 0, 0, 26)
	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -6)
	bar.Size = UDim2.new(1, -16, 0, BAR_HEIGHT)
	bar.BackgroundColor3 = colors.row
	bar.BorderSizePixel = 0
	bar.Parent = panel
	fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = colors.boss
	fill.BorderSizePixel = 0
	fill.Parent = bar

	alertLabel = newLabel(gui, "BossAlert", 34, colors.boss)
	alertLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	alertLabel.Position = UDim2.fromScale(0.5, 0.36)
	alertLabel.Size = UDim2.new(0.8, 0, 0, 44)
	alertLabel.TextStrokeTransparency = 0.2
	alertLabel.TextWrapped = true
	alertLabel.Visible = false
end

local function showAlert(text: string)
	alertToken += 1
	local token = alertToken
	alertLabel.Text = text
	alertLabel.Visible = true
	task.delay(Bosses.announceTime, function()
		if alertToken == token then
			alertLabel.Visible = false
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
		nameLabel.Text = `{bossName}  ·  {math.ceil(health)} / {math.ceil(maxHealth)}`
		fill.Size = UDim2.fromScale(math.clamp(health / maxHealth, 0, 1), 1)
	end
end

function BossHudController:Start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "BossHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 2
	build(gui)
	UiKit.skin(gui)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	ReplicatedStorage.AttributeChanged:Connect(refresh)
	Remotes.get("BossAlert").OnClientEvent:Connect(showAlert)
	refresh()
end

return BossHudController
