--!strict
-- Schrootexpeditie place: client entry point. Starts every *Controller module in this script
-- (sub-folder Match included). Controllers only send requests and show results.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bootstrap = require(Shared:WaitForChild("Bootstrap")) :: any
local Remotes = require(Shared:WaitForChild("Remotes")) :: any

Bootstrap.run(script, "Controller", "Expedition client")

print("[Expedition client] started")
Remotes.get("ClientReady"):FireServer()
