--!strict
-- Search step "defend" (Config/StorySearch): stay in the zone while groups of enemies come.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StorySearch = require(ReplicatedStorage.Shared.Config.StorySearch)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Util = require(script.Parent.Util)

type Context = any -- StoryObjectives.Context (no require: StoryObjectives loads this module)
local Kinds = GameState.AnnouncementKinds
local _ = Kinds


return function(step: StorySearch.Step, folder: Instance, ctx: Context)
	local settings = StorySearch.defend
	local zone = folder:FindFirstChild("Zone")
	local duration = step.duration or settings.duration
	local interval = step.interval or settings.interval
	local held = 0
	local untilGroup = 0
	local shown = -1
	ctx.progress(0, duration)
	if not zone or not zone:IsA("BasePart") then
		ctx.done()
		return {}
	end
	return {
		tick = function(dt: number)
			local inside = false
			for _, entry in Util.roots() do
				if Util.inside(zone, entry.root.Position) then
					inside = true
					break
				end
			end
			if not inside then
				return
			end
			held += dt
			untilGroup -= dt
			if untilGroup <= 0 then
				untilGroup = interval
				ctx.spawnAt(step.enemies)
			end
			local whole = math.min(duration, math.floor(held))
			if whole ~= shown then
				shown = whole
				ctx.progress(whole, duration)
			end
			if held >= duration then
				ctx.done()
			end
		end,
	}
end
