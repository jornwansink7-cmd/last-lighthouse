--!strict
-- Defense place: client entry point. Starts every *Controller module in this script
-- (sub-folder Match included). Controllers only send requests and show results.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bootstrap = require(Shared:WaitForChild("Bootstrap")) :: any
local Remotes = require(Shared:WaitForChild("Remotes")) :: any

Bootstrap.run(script, "Controller", "Defense client")

print("[Defense client] started")
Remotes.get("ClientReady"):FireServer()
