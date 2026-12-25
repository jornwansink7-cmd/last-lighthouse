--!strict
-- Runs first in every place (ReplicatedFirst): keeps the dark loading screen up until the player's
-- data and character are there, so you never see an empty world. When you arrive from another
-- place it shows the same destination as the screen you left with.

local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
Config:WaitForChild("UiTheme")
Config:WaitForChild("UiImages")
local Places = require(Config:WaitForChild("Places")) :: any
local LoadingScreen = require(Shared:WaitForChild("LoadingScreen")) :: any
local GameState = require(Shared:WaitForChild("GameState")) :: any

local player = Players.LocalPlayer

local data = TeleportService:GetLocalPlayerTeleportData() :: any
local destination = if typeof(data) == "table" and typeof(data.destination) == "string" then data.destination else ""

local screen = LoadingScreen.build(destination)
screen.Parent = player:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()

local started = os.clock()
while os.clock() - started < Places.arrivalTimeout do
	if game:IsLoaded() and player.Character and player:GetAttribute(GameState.PlayerAttributes.DataLoaded) == true then
		break
	end
	task.wait(0.1)
end
LoadingScreen.remove(screen)
