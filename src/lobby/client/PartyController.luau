--!strict
-- Lobby: while you stand near a boat where someone else has the menu open, you are in their party
-- (server: PartyService). A bar at the top says who chooses; it disappears when you walk away or
-- the leader closes the menu.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local Controls = require(ReplicatedStorage.Shared.Controls)
local ControlsConfig = require(ReplicatedStorage.Shared.Config.Controls)
local GameState = require(ReplicatedStorage.Shared.GameState)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.post.colors

local player = Players.LocalPlayer

local PartyController = {}

function PartyController:Start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "PartyBar"
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 4
	gui.Enabled = false

	local bar = PostKit.plate(gui, "Bar", UDim2.new(0.5, 0, 0, 12), UDim2.fromOffset(620, 70))
	bar.AnchorPoint = Vector2.new(0.5, 0)
	Controls.follow(function()
		bar.Position = UDim2.new(0.5, 0, 0, if Controls.isTouch() then ControlsConfig.touch.lobbyNoteTop else 12)
	end)
	local title = PostKit.text(bar, "Title", "", 20, colors.note)
	title.TextXAlignment = Enum.TextXAlignment.Center
	title.TextTruncate = Enum.TextTruncate.AtEnd
	title.Position = UDim2.fromOffset(74, 11)
	title.Size = UDim2.new(1, -92, 0, 24)
	local hint = PostKit.text(bar, "Hint", "Blijf bij de boot om mee te varen, loop weg om eruit te gaan", 16, colors.cream)
	hint.TextXAlignment = Enum.TextXAlignment.Center
	hint.Position = UDim2.fromOffset(74, 37)
	hint.Size = UDim2.new(1, -92, 0, 20)
	local face = PostKit.portrait(bar, UDim2.fromOffset(18, 13), 44) -- of the leader

	UiKit.scaleHud(gui)
	gui.Parent = player:WaitForChild("PlayerGui")

	local function update()
		local leaderId = player:GetAttribute(PlayerAttr.PartyLeader)
		local leader = if typeof(leaderId) == "number" and leaderId ~= 0
			then Players:GetPlayerByUserId(leaderId)
			else nil
		gui.Enabled = leader ~= nil
		if leader then
			PostKit.setPortrait(face, leader)
			title.Text = `In de party van {leader.DisplayName}: die kiest waar jullie heen varen`
		end
	end
	player:GetAttributeChangedSignal(PlayerAttr.PartyLeader):Connect(update)
	update()
end

return PartyController
