--!strict
-- Lobby walk speed: Lobby.baseWalkSpeed, plus Upgrades.effects.lobbyWalkSpeedBonus once upgrade
-- Lobby.pathsUpgradeId is restored. Set when the character spawns and again when the data changes
-- (right after buying the upgrade).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local DataService = require(script.Parent.Common.DataService)

local WalkSpeedService = {}

local function apply(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or not DataService.isLoaded(player) then
		return
	end
	local bonus = if DataService.hasUpgrade(player, Lobby.pathsUpgradeId) then Upgrades.effects.lobbyWalkSpeedBonus else 0
	humanoid.WalkSpeed = Lobby.baseWalkSpeed * (1 + bonus)
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character: Model)
		character:WaitForChild("Humanoid", 10)
		apply(player)
	end)
	if player.Character then
		apply(player)
	end
end

function WalkSpeedService:Start()
	DataService.Changed.Event:Connect(apply)
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

return WalkSpeedService
