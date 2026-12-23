--!strict
-- Search step "radio" (Config/StorySearch): turn the dial until the noise becomes a voice.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StorySearch = require(ReplicatedStorage.Shared.Config.StorySearch)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Util = require(script.Parent.Util)

type Context = any -- StoryObjectives.Context (no require: StoryObjectives loads this module)
local Kinds = GameState.AnnouncementKinds
local _ = Kinds


return function(step: StorySearch.Step, folder: Instance, ctx: Context)
	local settings = StorySearch.radio
	local radio = folder:FindFirstChild("Radio")
	local body = radio and Util.body(radio)
	if not body then
		ctx.done()
		return {}
	end
	local target = ctx.random:NextInteger(10, 90)
	local prompt = ctx.prompt(body, "Afstemmen", "Radio", settings.useTime)
	prompt.Triggered:Connect(function(player: Player)
		if not ctx.alive() or not prompt.Enabled then
			return
		end
		prompt.Enabled = false
		ctx.minigame(player, {
			kind = "radio",
			target = target,
			tolerance = settings.tolerance,
			holdTime = settings.holdTime,
			speed = settings.speed,
		}, settings.holdTime, function(success: boolean)
			if not ctx.alive() then
				return
			end
			if success then
				ctx.done()
			else
				prompt.Enabled = true
			end
		end)
	end)
	return {}
end
