--!strict
-- Shows the door's health bar at the top of the screen.
-- Read-only: the health comes from attributes the server sets on the Door model.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Shared.Config.Theme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local DoorController = {}

local fill: Frame
local label: TextLabel

local function buildGui()
	local gui = Instance.new("ScreenGui")
	gui.Name = "DoorHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false

	local bar = Instance.new("Frame")
	bar.Name = "DoorBar"
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position = UDim2.new(0.5, 0, 0, 44) -- below the wave status line
	bar.Size = UDim2.fromOffset(320, 26)
	bar.BackgroundColor3 = Theme.colors.panel
	bar.BackgroundTransparency = 0.2
	bar.Parent = gui
	Instance.new("UICorner").Parent = bar

	fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Theme.colors.healthFull
	fill.Parent = bar
	Instance.new("UICorner").Parent = fill

	label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.FontFace = Theme.fonts.body
	label.TextSize = 16
	label.TextColor3 = Theme.colors.text
	label.TextStrokeTransparency = 0.5
	label.Text = "Deur"
	label.Parent = bar

	local player = Players.LocalPlayer
	UiKit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")
end

local function refresh(door: Instance)
	local health = door:GetAttribute("Health")
	local maxHealth = door:GetAttribute("MaxHealth")
	if typeof(health) ~= "number" or typeof(maxHealth) ~= "number" or maxHealth <= 0 then
		return
	end

	local ratio = math.clamp(health / maxHealth, 0, 1)
	fill.Size = UDim2.fromScale(ratio, 1)
	fill.Visible = ratio > 0
	fill.BackgroundColor3 = Theme.colors.healthEmpty:Lerp(Theme.colors.healthFull, ratio)
	label.Text = `Deur  {math.ceil(health)} / {maxHealth}`
end

function DoorController:Init()
	buildGui()
end

function DoorController:Start()
	local door = workspace:WaitForChild("Map"):WaitForChild("Lighthouse"):WaitForChild("Door")
	door:GetAttributeChangedSignal("Health"):Connect(function()
		refresh(door)
	end)
	door:GetAttributeChangedSignal("MaxHealth"):Connect(function()
		refresh(door)
	end)
	refresh(door)
end

return DoorController
