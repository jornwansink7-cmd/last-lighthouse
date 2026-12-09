--!strict
-- Boss health bar at the top of the screen, shown while a boss fight runs.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Theme = require(ReplicatedStorage.Shared.Config.Theme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local Attr = GameState.Attributes

local BossController = {}

local holder: Frame
local fill: Frame
local nameLabel: TextLabel

local function getNumber(name: string): number
	local value = ReplicatedStorage:GetAttribute(name)
	return if typeof(value) == "number" then value else 0
end

local function refresh()
	local maxHealth = getNumber(Attr.BossMaxHealth)
	holder.Visible = maxHealth > 0
	if maxHealth <= 0 then
		return
	end
	local health = math.max(getNumber(Attr.BossHealth), 0)
	fill.Size = UDim2.fromScale(math.clamp(health / maxHealth, 0, 1), 1)
	local bossName = ReplicatedStorage:GetAttribute(Attr.BossName)
	local displayName = if typeof(bossName) == "string" then bossName else "Baas"
	nameLabel.Text = `{displayName}  ·  {math.ceil(health)} / {math.ceil(maxHealth)}`
end

function BossController:Init()
	local gui = Instance.new("ScreenGui")
	gui.Name = "BossHud"
	gui.ResetOnSpawn = false

	holder = Instance.new("Frame")
	holder.Name = "BossBar"
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.Position = UDim2.new(0.5, 0, 0, 80)
	holder.Size = UDim2.fromOffset(520, 22)
	holder.BackgroundColor3 = Theme.colors.panel
	holder.Visible = false
	holder.Parent = gui
	local holderCorner = Instance.new("UICorner")
	holderCorner.CornerRadius = UDim.new(0, 6)
	holderCorner.Parent = holder

	fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = Theme.colors.boss
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(1, 1)
	fill.Parent = holder
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 6)
	fillCorner.Parent = fill

	nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "BossName"
	nameLabel.AnchorPoint = Vector2.new(0.5, 1)
	nameLabel.Position = UDim2.new(0.5, 0, 0, -2)
	nameLabel.Size = UDim2.new(1, 0, 0, 22)
	nameLabel.BackgroundTransparency = 1
	nameLabel.FontFace = Theme.fonts.title
	nameLabel.TextSize = 18
	nameLabel.TextColor3 = Theme.colors.boss
	nameLabel.TextStrokeTransparency = 0.4
	nameLabel.Parent = holder

	UiKit.skin(gui)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

function BossController:Start()
	for _, name in { Attr.BossMaxHealth, Attr.BossHealth, Attr.BossName } do
		ReplicatedStorage:GetAttributeChangedSignal(name):Connect(refresh)
	end
	refresh()
end

return BossController
