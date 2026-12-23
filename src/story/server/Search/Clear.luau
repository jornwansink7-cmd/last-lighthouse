--!strict
-- Search step "clear" (Config/StorySearch): defeat the group of an encounter zone (Map.Zones).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StorySearch = require(ReplicatedStorage.Shared.Config.StorySearch)
local GameState = require(ReplicatedStorage.Shared.GameState)

type Context = any -- StoryObjectives.Context (no require: StoryObjectives loads this module)
local Kinds = GameState.AnnouncementKinds
local _ = Kinds


return function(step: StorySearch.Step, _folder: Instance, ctx: Context)
	local zone = step.zone or ""
	local last = -2
	return {
		tick = function()
			local left = ctx.zoneLeft(zone)
			if left ~= last then
				last = left
				ctx.progress(math.max(left, 0), 0)
			end
			if left == 0 then
				ctx.done()
			end
		end,
	}
end
