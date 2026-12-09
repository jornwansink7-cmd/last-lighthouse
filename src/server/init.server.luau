--!strict
-- Server entry point.
-- Loads every ModuleScript in this folder whose name ends in "Service",
-- calls Init() on all of them first, then Start() on all of them.
-- Init: set up state, no yielding, no talking to other services.
-- Start: run the service; other services are initialised by now.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes")) :: any

type Service = {
	Init: ((self: any) -> ())?,
	Start: ((self: any) -> ())?,
}

local services: { [string]: Service } = {}

for _, child in script:GetChildren() do
	if child:IsA("ModuleScript") and string.sub(child.Name, -7) == "Service" then
		services[child.Name] = require(child) :: any
	end
end

for name, service in services do
	local init = service.Init
	if init then
		local ok, err = pcall(function()
			init(service)
		end)
		if not ok then
			warn(`[Server] {name}.Init failed: {err}`)
		end
	end
end

for name, service in services do
	local start = service.Start
	if start then
		task.spawn(function()
			local ok, err = pcall(function()
				start(service)
			end)
			if not ok then
				warn(`[Server] {name}.Start failed: {err}`)
			end
		end)
	end
end

-- Phase 0 smoke test: proves client -> server remotes work.
Remotes.get("ClientReady").OnServerEvent:Connect(function(player: Player)
	print(`[Server] Client ready: {player.Name}`)
end)

print("[Server] Last Lighthouse server started")
