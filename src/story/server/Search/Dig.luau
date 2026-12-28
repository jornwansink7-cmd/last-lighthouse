--!strict
-- Search step "dig" (Config/StorySearch): a metal detector beeps faster near hidden spots; dig there.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StorySearch = require(ReplicatedStorage.Shared.Config.StorySearch)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Util = require(script.Parent.Util)

type Context = any -- StoryObjectives.Context (no require: StoryObjectives loads this module)
local Kinds = GameState.AnnouncementKinds
local _ = Kinds


return function(step: StorySearch.Step, folder: Instance, ctx: Context)
	local settings = StorySearch.dig
	local areas = Util.parts(folder, "Areas")
	local spots = Instance.new("Folder")
	spots.Name = "Spots" -- the client's detector listens to the parts in here
	spots.Parent = folder
	local find = step.find or 1
	local found = 0
	ctx.progress(0, find)
	for _ = 1, find do
		local area = areas[ctx.random:NextInteger(1, math.max(#areas, 1))]
		if not area then
			break
		end
		local top = Util.pointIn(area, ctx.random)
		local hit = Util.ground(ctx.map, top + Vector3.new(0, 20, 0), 80)
		local position = if hit then hit.Position else top - Vector3.new(0, area.Size.Y, 0)
		local spot = Util.ghostPart("Spot", Vector3.new(2, 1, 2), CFrame.new(position + Vector3.new(0, 0.5, 0)), settings.moundColor, spots, false)
		local prompt = ctx.prompt(spot, "Graven", "Hier piept het", settings.digTime, settings.promptDistance)
		prompt.Triggered:Connect(function()
			if not ctx.alive() or spot.Parent == nil then
				return
			end
			spot:Destroy()
			ctx.sound("Dig", position)
			local mound = Util.ghostPart("Mound", Vector3.new(3, 0.6, 3), CFrame.new(position + Vector3.new(0, 0.3, 0)), settings.moundColor, folder, true)
			mound.Material = Enum.Material.Ground
			local blocks = Instance.new("StringValue") -- story/client/BlockModelsController
			blocks.Name = "Blocks"
			blocks.Value = "Mound"
			blocks.Parent = mound
			found += 1
			ctx.say(ctx.itemText(found) or "Je graaft iets op!")
			ctx.progress(found, find)
			if found >= find then
				ctx.done()
			end
		end)
	end
	return {
		stop = function()
			spots:Destroy()
		end,
	}
end
