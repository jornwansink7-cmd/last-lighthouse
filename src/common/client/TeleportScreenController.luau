--!strict
-- Shows the dark screen with the destination while the server teleports this player (remote
-- TeleportScreen, see common/server/TeleportUtil). It goes away again when the teleport failed.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local LoadingScreen = require(ReplicatedStorage.Shared.LoadingScreen)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local TeleportScreenController = {}

local screen: ScreenGui? = nil

local function onScreen(destination: string)
	if screen then
		LoadingScreen.remove(screen)
		screen = nil
	end
	if destination == "" then
		return
	end
	local newScreen = LoadingScreen.build(destination)
	newScreen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	screen = newScreen
	-- Roblox shows this copy during the jump itself, instead of its own screen.
	TeleportService:SetTeleportGui(LoadingScreen.build(destination))
end

function TeleportScreenController:Start()
	Remotes.get("TeleportScreen").OnClientEvent:Connect(onScreen)
end

return TeleportScreenController
