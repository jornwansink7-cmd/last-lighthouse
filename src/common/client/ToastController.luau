--!strict
-- Small messages: bottom-right in the lobby; on the left in a match (kill rewards, drops).
-- An enamel strip that fades out, with a coloured edge per kind; amounts like "+15" are gold.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)

local Kinds = GameState.AnnouncementKinds

local TOAST_TIME = 2.5
local TITLE_TIME = 6 -- a new title stays longer
local FADE_TIME = 0.4
local MAX_TOASTS = 5
local TOAST_HEIGHT = 32

local ToastController = {}

local container: Frame
local inMatch = false
local toastCount = 0

local function hex(color: Color3): string
	return `#{color:ToHex()}`
end

-- The text with every "+number" in gold (names of players are escaped).
local function richText(text: string): string
	local escaped = string.gsub(string.gsub(string.gsub(text, "&", "&amp;"), "<", "&lt;"), ">", "&gt;")
	local title = `<font color="{hex(Theme.colors.coin)}">%0</font>`
	return (string.gsub(escaped, "%+%d+", title))
end

local function show(text: string, kind: string, seconds: number?)
	local accent = if kind == Kinds.Good
		then Theme.colors.coin
		elseif kind == Kinds.Bad then Theme.colors.danger
		else Theme.colors.info
	toastCount += 1
	local toast = UiKit.frame(container, "Toast", Theme.post.colors.enamel, UDim2.new(), UDim2.fromOffset(0, TOAST_HEIGHT))
	toast.AutomaticSize = Enum.AutomaticSize.X
	toast.BackgroundTransparency = 0.05
	toast.LayoutOrder = toastCount
	-- Fades out on the side away from the screen edge.
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.6, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	fade.Rotation = if inMatch then 0 else 180
	fade.Parent = toast

	local label = PostKit.text(toast, "Text", richText(text), 19, Theme.post.colors.cream)
	label.RichText = true
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Size = UDim2.fromScale(0, 1)
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, if inMatch then 16 else 44)
	padding.PaddingRight = UDim.new(0, if inMatch then 44 else 16)
	padding.Parent = label
	local edge = UiKit.frame(toast, "Edge", accent, UDim2.fromScale(if inMatch then 0 else 1, 0), UDim2.new(0, 4, 1, 0))
	edge.AnchorPoint = Vector2.new(if inMatch then 0 else 1, 0)

	local toasts = {}
	for _, child in container:GetChildren() do
		if child:IsA("Frame") then
			table.insert(toasts, child)
		end
	end
	if #toasts > MAX_TOASTS then
		table.sort(toasts, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		toasts[1]:Destroy()
	end

	task.delay(seconds or TOAST_TIME, function()
		if toast.Parent then
			local info = TweenInfo.new(FADE_TIME)
			TweenService:Create(label, info, { TextTransparency = 1 }):Play()
			TweenService:Create(edge, info, { BackgroundTransparency = 1 }):Play()
			local tween = TweenService:Create(toast, info, { BackgroundTransparency = 1 })
			tween.Completed:Connect(function()
				toast:Destroy()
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
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Name = "ToastHud"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6 -- above the menus: "niet genoeg coins" must be readable in the shop

	container = Instance.new("Frame")
	container.Name = "Toasts"
	container.AnchorPoint = if inMatch then Vector2.new(0, 0.5) else Vector2.new(1, 1)
	container.Position = if inMatch then UDim2.new(0, 24, 0.5, 0) else UDim2.new(1, -24, 1, -140) -- lobby: above the coins and the Schroot
	container.Size = UDim2.fromOffset(420, 220)
	container.BackgroundTransparency = 1
	container.Parent = gui

	local layout = Instance.new("UIListLayout")
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.HorizontalAlignment = if inMatch then Enum.HorizontalAlignment.Left else Enum.HorizontalAlignment.Right
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = container

	UiKit.scaleHud(gui)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	Remotes.get("Toast").OnClientEvent:Connect(function(text: string, kind: string)
		show(text, kind)
	end)
	Remotes.get("TitleEarned").OnClientEvent:Connect(function(text: string)
		SoundPlayer.play("TitleEarned")
		show(text, Kinds.Good, TITLE_TIME)
	end)
end

return ToastController
