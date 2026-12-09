--!strict
-- Client entry point.
-- Loads every ModuleScript in this folder whose name ends in "Controller",
-- calls Init() on all of them first, then Start() on all of them.
-- Controllers only send requests to the server and show results; they never decide game outcomes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes")) :: any

type Controller = {
	Init: ((self: any) -> ())?,
	Start: ((self: any) -> ())?,
}

local controllers: { [string]: Controller } = {}

for _, child in script:GetChildren() do
	if child:IsA("ModuleScript") and string.sub(child.Name, -10) == "Controller" then
		controllers[child.Name] = require(child) :: any
	end
end

for name, controller in controllers do
	local init = controller.Init
	if init then
		local ok, err = pcall(function()
			init(controller)
		end)
		if not ok then
			warn(`[Client] {name}.Init failed: {err}`)
		end
	end
end

for name, controller in controllers do
	local start = controller.Start
	if start then
		task.spawn(function()
			local ok, err = pcall(function()
				start(controller)
			end)
			if not ok then
				warn(`[Client] {name}.Start failed: {err}`)
			end
		end)
	end
end

print("[Client] Last Lighthouse client started")
Remotes.get("ClientReady"):FireServer()
