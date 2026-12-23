--!strict
-- Search step "fish" (Config/StorySearch): reel something up from the water: click when the float goes under.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StorySearch = require(ReplicatedStorage.Shared.Config.StorySearch)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Util = require(script.Parent.Util)

type Context = any -- StoryObjectives.Context (no require: StoryObjectives loads this module)
local Kinds = GameState.AnnouncementKinds
local _ = Kinds


return function(step: StorySearch.Step, folder: Instance, ctx: Context)
	local settings = StorySearch.fish
	local spots = Util.parts(folder, "Spots")
	local find = math.min(step.find or 1, math.max(#spots, 1))
	local found = 0
	ctx.progress(0, find)
	for _, spot in spots do
		local prompt = ctx.prompt(spot, "Hengelen", "Water", 0)
		prompt.Triggered:Connect(function(player: Player)
			if not ctx.alive() or not prompt.Enabled then
				return
			end
			prompt.Enabled = false
			local hits = step.hits or settings.hits
			ctx.minigame(player, {
				kind = "fish",
				hits = hits,
				waitMin = settings.waitMin,
				waitMax = settings.waitMax,
				window = settings.window,
			}, hits * settings.minTime, function(success: boolean, value: any)
				if not ctx.alive() then
					return
				end
				ctx.sound("Splash", spot.Position)
				if success then
					found += 1
					ctx.say(ctx.itemText(found) or "Je haalt iets boven water!")
					ctx.progress(found, find)
					if found >= find then
						ctx.done()
					end
					return
				end
				prompt.Enabled = true
				if value ~= "cancel" then
					ctx.say(settings.failText)
					ctx.spawnAt(step.failEnemies)
				end
			end)
		end)
	end
	if #spots == 0 then
		ctx.done()
	end
	return {}
end
