--!strict
-- Schrootexpeditie place: server entry point. Starts every *Service module in this script
-- (sub-folders Common/Match included). See shared/Bootstrap.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bootstrap = require(Shared:WaitForChild("Bootstrap")) :: any
local Remotes = require(Shared:WaitForChild("Remotes")) :: any -- on the server this creates every RemoteEvent

ReplicatedStorage:SetAttribute("PlaceKind", "Expedition") -- see GameState.PlaceKinds

Bootstrap.run(script, "Service", "Expedition server")

Remotes.get("ClientReady").OnServerEvent:Connect(function(player: Player)
	print(`[Expedition server] client ready: {player.Name}`)
end)

print("[Expedition server] started")
