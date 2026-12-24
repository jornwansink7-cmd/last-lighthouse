--!strict
-- Search step "lock" (Config/StorySearch): pick a lock: click while the needle is in the green part. A miss makes noise.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StorySearch = require(ReplicatedStorage.Shared.Config.StorySearch)
local Util = require(script.Parent.Util)

type Context = any -- StoryObjectives.Context (no require: StoryObjectives loads this module)

return function(step: StorySearch.Step, folder: Instance, ctx: Context)
	local locks = Util.children(folder, "Locks")
	local total = #locks
	local opened = 0
	ctx.progress(0, total)
	for _, child in locks do
		Util.pickLock(ctx, step, child, function()
			opened += 1
			ctx.progress(opened, total)
			if opened >= total then
				ctx.done()
			end
		end)
	end
	if total == 0 then
		ctx.done()
	end
	return {}
end
