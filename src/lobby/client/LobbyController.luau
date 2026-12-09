--!strict
-- Lobby HUD: tells the player which pier group they are in and when the boat leaves.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Coasts = require(ReplicatedStorage.Shared.Config.Coasts)
local Places = require(ReplicatedStorage.Shared.Config.Places)
local Theme = require(ReplicatedStorage.Shared.Config.Theme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local GameState = require(ReplicatedStorage.Shared.GameState)

local PlayerAttr = GameState.PlayerAttributes
local PierAttr = GameState.PierAttributes

local player = Players.LocalPlayer

local LobbyController = {}

local label: TextLabel
local piers: Instance

local function getNumber(instance: Instance, name: string): number
	local value = instance:GetAttribute(name)
	return if typeof(value) == "number" then value else 0
end

local function refresh()
	local coastId = player:GetAttribute(PlayerAttr.LobbyCoast)
	local coast = if typeof(coastId) == "string" then Coasts.list[coastId] else nil
	local pier = if coast then piers:FindFirstChild(`Pier_{coastId}`) else nil
	if not (coast and pier) then
		label.Text = "Last Lighthouse – stap op een steiger om een kust te kiezen"
		label.TextColor3 = Theme.colors.text
		return
	end

	local status = pier:GetAttribute(PierAttr.Status)
	if typeof(status) == "string" and status ~= "" then
		label.Text = status
		label.TextColor3 = Theme.colors.danger
		return
	end
	local members = getNumber(pier, PierAttr.Members)
	local endsAt = getNumber(pier, PierAttr.EndsAt)
	local left = math.max(0, math.ceil(endsAt - workspace:GetServerTimeNow()))
	label.Text = `{coast.displayName}  ·  groep {members}/{Places.maxGroupSize}  ·  vertrek over {left}s`
	label.TextColor3 = Theme.colors.gold
end

function LobbyController:Init()
	local gui = Instance.new("ScreenGui")
	gui.Name = "LobbyHud"
	gui.ResetOnSpawn = false

	label = Instance.new("TextLabel")
	label.Name = "Status"
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.new(0.5, 0, 0, 16)
	label.Size = UDim2.fromOffset(640, 36)
	label.BackgroundColor3 = Theme.colors.panel
	label.BackgroundTransparency = 0.2
	label.FontFace = Theme.fonts.title
	label.TextSize = 20
	label.TextColor3 = Theme.colors.text
	label.Parent = gui
	local uiCorner = Instance.new("UICorner")
	uiCorner.CornerRadius = UDim.new(0, 8)
	uiCorner.Parent = label

	UiKit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")
	piers = workspace:WaitForChild("Lobby"):WaitForChild("Piers")
end

function LobbyController:Start()
	-- The countdown changes every frame, so a simple per-frame refresh is easiest here.
	RunService.Heartbeat:Connect(refresh)
end

return LobbyController
