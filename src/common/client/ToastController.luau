--!strict
-- Small messages: bottom-right in the lobby; on the left in a match (kill rewards, drops).
-- A strip of paper that fades out, with a coloured edge per kind; amounts like "+15" stand out and get
-- a picture of what you earn.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Controls = require(ReplicatedStorage.Shared.Controls)
local ControlsConfig = require(ReplicatedStorage.Shared.Config.Controls)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Relief = require(ReplicatedStorage.Shared.Relief)
local UiImages = require(ReplicatedStorage.Shared.Config.UiImages)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)

local Kinds = GameState.AnnouncementKinds

local TOAST_TIME = 2.5
local TITLE_TIME = 6 -- a new title stays longer
local FADE_TIME = 0.4
local MAX_TOASTS = 5
local TOAST_HEIGHT = 36
local TEXT_LEFT, TEXT_LEFT_ICON = 18, 46 -- pixels: without and with a picture before the text

local ToastController = {}

local container: Frame
local inMatch = false
local toastCount = 0

local function hex(color: Color3): string
	return `#{color:ToHex()}`
end

-- The text with every "+number" in brass (names of players are escaped).
local function richText(text: string): string
	local escaped = string.gsub(string.gsub(string.gsub(text, "&", "&amp;"), "<", "&lt;"), ">", "&gt;")
	local title = `<font color="{hex(Theme.post.colors.brassDark)}">%0</font>`
	return (string.gsub(escaped, "%+[%d%.,]*%d[KMB]?", title))
end

-- "+15" and "+15 coins" are coins, "+15 Schroot" is Schroot, "+15 HP" is neither.
local function earned(text: string): UiImages.Sprite?
	local after = string.match(string.lower(text), "%+[%d%.,]+[kmb]?%s*(%a*)")
	return if after == "schroot" then UiImages.sprites.scrap
		elseif after == "coins" or (after == "" and string.match(text, "[%dKMB]$")) then UiImages.sprites.coin
		else nil
end

local function show(text: string, kind: string, seconds: number?)
	local accent = if kind == Kinds.Good
		then Theme.colors.coin
		elseif kind == Kinds.Bad then Theme.colors.danger
		else Theme.colors.info
	toastCount += 1
	local icon = earned(text)
	local toast, label = PostKit.strip(container, "Toast", TOAST_HEIGHT, 18, if icon then TEXT_LEFT_ICON else TEXT_LEFT)
	toast.LayoutOrder = toastCount
	label.RichText = true
	label.Text = richText(text)
	UiKit.frame(toast, "Edge", accent, UDim2.fromOffset(0, 0), UDim2.new(0, 5, 1, 0))
	if icon then
		local mark = Relief.icon(toast, "Icon", icon, UDim2.new(0, 25, 0.5, 1), UDim2.fromOffset(28, 30))
		mark.AnchorPoint = Vector2.new(0.5, 0.5)
	end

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
			PostKit.fadeOut(toast, FADE_TIME, function()
				toast:Destroy()
			end)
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
	Controls.follow(function()
		container.Position = if inMatch
			then UDim2.new(0, 24, 0.5, 0)
			elseif Controls.isTouch() then ControlsConfig.touch.lobbyToasts
			else UDim2.new(1, -24, 1, -140) -- lobby: above the coins and the Schroot
	end)
	container.Size = UDim2.fromOffset(420, 230)
	container.BackgroundTransparency = 1
	container.Parent = gui

	local layout = Instance.new("UIListLayout")
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.HorizontalAlignment = if inMatch then Enum.HorizontalAlignment.Left else Enum.HorizontalAlignment.Right
	layout.Padding = UDim.new(0, 12)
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
