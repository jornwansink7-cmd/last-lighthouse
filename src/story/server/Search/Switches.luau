--!strict
-- Search step "switches" (Config/StorySearch): hold every switch until it turns green.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StorySearch = require(ReplicatedStorage.Shared.Config.StorySearch)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Util = require(script.Parent.Util)

type Context = any -- StoryObjectives.Context (no require: StoryObjectives loads this module)
local Kinds = GameState.AnnouncementKinds
local _ = Kinds


return function(step: StorySearch.Step, folder: Instance, ctx: Context)
	local settings = StorySearch.switches
	local switches = Util.parts(folder, "Switches")
	local on = 0
	ctx.progress(0, #switches)
	for _, switch in switches do
		switch.Color = settings.offColor
		switch.Material = Enum.Material.Neon
		local prompt = ctx.prompt(switch, "Vasthouden", "Schakelaar", step.hold or settings.hold)
		prompt.Triggered:Connect(function()
			if not ctx.alive() or not prompt.Enabled then
				return
			end
			prompt.Enabled = false
			switch.Color = settings.onColor
			ctx.sound("Switch", switch.Position)
			on += 1
			ctx.progress(on, #switches)
			if on >= #switches then
				ctx.done()
			end
		end)
	end
	if #switches == 0 then
		ctx.done()
	end
	return {}
end
