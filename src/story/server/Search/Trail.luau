--!strict
-- Search step "trail" (Config/StorySearch): footprints lead from the start of one random trail to its end.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StorySearch = require(ReplicatedStorage.Shared.Config.StorySearch)
local Util = require(script.Parent.Util)

type Context = any -- StoryObjectives.Context (no require: StoryObjectives loads this module)

return function(_step: StorySearch.Step, folder: Instance, ctx: Context)
	local trails = Util.children(folder, "Trails")
	local trail = trails[ctx.random:NextInteger(1, math.max(#trails, 1))]
	if not trail then
		ctx.done()
		return {}
	end
	local prints = Instance.new("Folder")
	prints.Name = "Prints"
	prints.Parent = folder
	Util.footprints(ctx.map, Util.trailPoints(trail), prints)
	local finish = trail:FindFirstChild("End")
	if finish and finish:IsA("BasePart") then
		local prompt = ctx.prompt(finish, "Doorzoeken", "Sporen", StorySearch.trail.searchTime)
		prompt.Triggered:Connect(function()
			if ctx.alive() then
				ctx.say(ctx.itemText(1) or "De sporen houden hier op. Je vindt iets!")
				ctx.done()
			end
		end)
	else
		ctx.done()
	end
	return {
		stop = function()
			task.delay(20, function()
				prints:Destroy()
			end)
		end,
	}
end
