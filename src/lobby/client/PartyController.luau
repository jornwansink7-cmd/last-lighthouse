--!strict
-- Lobby: while you stand near a boat where someone else has the menu open, you are in their party
-- (server: PartyService). A bar at the top says who chooses; it disappears when you walk away or
-- the leader closes the menu.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local GameState = require(ReplicatedStorage.Shared.GameState)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.colors

local player = Players.LocalPlayer

local PartyController = {}

function PartyController:Start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "PartyBar"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 4
	gui.Enabled = false

	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position = UDim2.new(0.5, 0, 0, 12)
	bar.Size = UDim2.fromOffset(520, 64)
	bar.BackgroundColor3 = colors.panel
	bar.BackgroundTransparency = 0.12
	bar.Parent = gui

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.FontFace = Theme.fonts.title
	title.TextSize = 24
	title.TextColor3 = colors.gold
	title.Position = UDim2.fromOffset(0, 6)
	title.Size = UDim2.new(1, 0, 0, 30)
	title.Parent = bar
	local hint = Instance.new("TextLabel")
	hint.Name = "Hint"
	hint.BackgroundTransparency = 1
	hint.FontFace = Theme.fonts.body
	hint.TextSize = 17
	hint.TextColor3 = colors.text
	hint.Text = "Blijf bij de boot om mee te varen, loop weg om eruit te gaan"
	hint.Position = UDim2.fromOffset(0, 36)
	hint.Size = UDim2.new(1, 0, 0, 22)
	hint.Parent = bar

	UiKit.addRivets(bar)
	UiKit.scaleHud(gui)
	UiKit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")

	local function update()
		local leaderId = player:GetAttribute(PlayerAttr.PartyLeader)
		local leader = if typeof(leaderId) == "number" and leaderId ~= 0
			then Players:GetPlayerByUserId(leaderId)
			else nil
		gui.Enabled = leader ~= nil
		if leader then
			title.Text = `In de party van {leader.DisplayName}: die kiest waar jullie heen varen`
		end
	end
	player:GetAttributeChangedSignal(PlayerAttr.PartyLeader):Connect(update)
	update()
end

return PartyController
