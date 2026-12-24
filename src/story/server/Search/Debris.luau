--!strict
-- Search step "debris" (Config/StorySearch): shoot or pull away the planks and stones that block a way.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StorySearch = require(ReplicatedStorage.Shared.Config.StorySearch)
local Util = require(script.Parent.Util)

type Context = any -- StoryObjectives.Context (no require: StoryObjectives loads this module)

return function(step: StorySearch.Step, folder: Instance, ctx: Context)
	local pieces = Util.parts(folder, "Debris")
	local total = #pieces
	ctx.progress(0, total)
	local shot = Util.debris(ctx, pieces, step.hits or StorySearch.debris.hits, function(left: number)
		ctx.progress(total - left, total)
		if left <= 0 then
			ctx.done()
		end
	end)
	if total == 0 then
		ctx.done()
	end
	return { shot = shot }
end
