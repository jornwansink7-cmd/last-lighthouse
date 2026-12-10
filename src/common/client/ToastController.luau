--!strict
-- Small messages: bottom-right in the lobby; on the left in a match (kill rewards, drops).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Kinds = GameState.AnnouncementKinds

local TOAST_TIME = 2.5
local FADE_TIME = 0.4
local MAX_TOASTS = 5

local ToastController = {}

local container: Frame
local inMatch = false

local function show(text: string, kind: string)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 0, 24)
	label.BackgroundTransparency = 1
	label.FontFace = Theme.fonts.title
	label.TextSize = 18
	label.TextXAlignment = if inMatch then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right
	label.TextStrokeTransparency = 0.4
	label.TextColor3 = if kind == Kinds.Good
		then Theme.colors.good
		elseif kind == Kinds.Bad then Theme.colors.danger
		else Theme.colors.text
	label.Text = text
	label.Parent = container

	local labels = {}
	for _, child in container:GetChildren() do
		if child:IsA("TextLabel") then
			table.insert(labels, child)
		end
	end
	if #labels > MAX_TOASTS then
		labels[1]:Destroy()
	end

	task.delay(TOAST_TIME, function()
		if label.Parent then
			local tween = TweenService:Create(label, TweenInfo.new(FADE_TIME), {
				TextTransparency = 1,
				TextStrokeTransparency = 1,
			})
			tween.Completed:Connect(function()
				label:Destroy()
			end)
			tween:Play()
		end
	end)
end

function ToastController:Start()
	while ReplicatedStorage:GetAttribute(GameState.Attributes.PlaceKind) == nil do
		ReplicatedStorage.AttributeChanged:Wait()
	end
	inMatch = ReplicatedStorage:GetAttribute(GameState.Attributes.PlaceKind) ~= GameState.PlaceKinds.Lobby

	local gui = Instance.new("ScreenGui")
	gui.Name = "ToastHud"
	gui.ResetOnSpawn = false

	container = Instance.new("Frame")
	container.Name = "Toasts"
	container.AnchorPoint = if inMatch then Vector2.new(0, 0.5) else Vector2.new(1, 1)
	container.Position = if inMatch then UDim2.new(0, 24, 0.5, 0) else UDim2.new(1, -24, 1, -84) -- lobby: above the coins
	container.Size = UDim2.fromOffset(360, 160)
	container.BackgroundTransparency = 1
	container.Parent = gui

	local layout = Instance.new("UIListLayout")
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = container

	UiKit.skin(gui)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	Remotes.get("Toast").OnClientEvent:Connect(show)
end

return ToastController
