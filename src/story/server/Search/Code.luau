--!strict
-- Search step "code" (Config/StorySearch): a random code is written somewhere on the map; type it in at the safe.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StorySearch = require(ReplicatedStorage.Shared.Config.StorySearch)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Util = require(script.Parent.Util)

type Context = any -- StoryObjectives.Context (no require: StoryObjectives loads this module)
local Kinds = GameState.AnnouncementKinds
local _ = Kinds


return function(step: StorySearch.Step, folder: Instance, ctx: Context)
	local settings = StorySearch.code
	local digits: { string } = {}
	for _ = 1, settings.digits do
		table.insert(digits, tostring(ctx.random:NextInteger(0, 9)))
	end
	local code = table.concat(digits)
	local spots = Util.parts(folder, "CodeSpots")
	local spot = spots[ctx.random:NextInteger(1, math.max(#spots, 1))]
	if spot then
		Util.note(spot, settings.noteTitle, code)
	end
	local safe = folder:FindFirstChild("Safe")
	local body = safe and Util.body(safe)
	if not safe or not body then
		ctx.done()
		return {}
	end
	local prompt = ctx.prompt(body, "Code invoeren", "Kluis", 0)
	prompt.Triggered:Connect(function(player: Player)
		if not ctx.alive() or not prompt.Enabled then
			return
		end
		prompt.Enabled = false
		ctx.minigame(player, { kind = "code", digits = settings.digits }, settings.minTime, function(success: boolean, value: any)
			if not ctx.alive() then
				return
			end
			if success and value == code then
				ctx.sound("Lever", body.Position)
				Util.swing(safe, StorySearch.containers.lidAngle, StorySearch.containers.swingTime)
				ctx.say(ctx.itemText(1) or "De kluis gaat open!")
				ctx.done()
				return
			end
			prompt.Enabled = true
			if value ~= "cancel" then
				ctx.say(settings.wrongText)
				ctx.spawnAt(step.failEnemies)
			end
		end)
	end)
	return {}
end
