--!strict
-- "Terug naar lobby" button (and L key), shown on day 1 and after the coast was won or lost.
-- Players who don't press it simply play the coast again.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Theme = require(ReplicatedStorage.Shared.Config.Theme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Attr = GameState.Attributes
local Phases = GameState.Phases

local ACTION_NAME = "ReturnToLobby"
local RETURN_KEY = Enum.KeyCode.L

local LobbyReturnController = {}

local button: TextButton
local shown = false

local function request()
	Remotes.get("ReturnToLobby"):FireServer()
end

local function shouldShow(): boolean
	if ReplicatedStorage:GetAttribute(Attr.RunOver) == true then
		return true
	end
	return ReplicatedStorage:GetAttribute(Attr.Phase) == Phases.Day and ReplicatedStorage:GetAttribute(Attr.Night) == 1
end

local function refresh()
	local visible = shouldShow()
	button.Visible = visible
	if visible == shown then
		return
	end
	shown = visible
	if visible then
		ContextActionService:BindAction(ACTION_NAME, function(_name: string, state: Enum.UserInputState)
			if state == Enum.UserInputState.Begin then
				request()
			end
			return Enum.ContextActionResult.Sink
		end, false, RETURN_KEY)
	else
		ContextActionService:UnbindAction(ACTION_NAME)
	end
end

function LobbyReturnController:Init()
	local gui = Instance.new("ScreenGui")
	gui.Name = "LobbyReturnHud"
	gui.ResetOnSpawn = false

	button = Instance.new("TextButton")
	button.Name = "ReturnToLobby"
	button.AnchorPoint = Vector2.new(0, 1)
	button.Position = UDim2.new(0, 16, 1, -16)
	button.Size = UDim2.fromOffset(240, 40)
	button.BackgroundColor3 = Theme.colors.row
	button.FontFace = Theme.fonts.title
	button.TextSize = 16
	button.TextColor3 = Theme.colors.text
	button.Text = `{RETURN_KEY.Name}: terug naar lobby`
	button.Visible = false
	button.Parent = gui
	local uiCorner = Instance.new("UICorner")
	uiCorner.CornerRadius = UDim.new(0, 8)
	uiCorner.Parent = button
	button.Activated:Connect(request)

	UiKit.skin(gui)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

function LobbyReturnController:Start()
	for _, name in { Attr.RunOver, Attr.Phase, Attr.Night } do
		ReplicatedStorage:GetAttributeChangedSignal(name):Connect(refresh)
	end
	refresh()
end

return LobbyReturnController
