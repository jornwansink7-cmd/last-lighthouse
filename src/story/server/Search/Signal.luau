--!strict
-- Search step "signal" (Config/StorySearch): a receiver beeps faster near the transmitter, which stands
-- at one of the Places. The step's Transmitter (a marker with blocks, dressed like Map.Props) moves
-- there; an invisible part Found marks the place for a later step (carry with `goalAt`).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StorySearch = require(ReplicatedStorage.Shared.Config.StorySearch)
local Util = require(script.Parent.Util)

type Context = any -- StoryObjectives.Context (no require: StoryObjectives loads this module)

return function(_step: StorySearch.Step, folder: Instance, ctx: Context)
	local settings = StorySearch.signal
	local places = Util.parts(folder, "Places")
	local place = places[ctx.random:NextInteger(1, math.max(#places, 1))]
	local transmitter = folder:FindFirstChildWhichIsA("BasePart")
	if not place then
		ctx.done()
		return {}
	end
	if transmitter then
		transmitter:PivotTo(place.CFrame)
		transmitter.Parent = ctx.map:FindFirstChild("Props") or folder
	end
	local at = place.Position
	Util.ghostPart("Found", Vector3.one, CFrame.new(at), settings.color, folder, false)
	local spots = Instance.new("Folder")
	spots.Name = "Spots" -- the client's receiver listens to the part in here
	spots.Parent = folder
	local spot = Util.ghostPart("Spot", Vector3.new(2, 2, 2), CFrame.new(at + Vector3.new(0, 3, 0)), settings.color, spots, false)
	local prompt = ctx.prompt(spot, "Onderzoeken", "Zender", settings.searchTime)
	prompt.Triggered:Connect(function()
		if ctx.alive() then
			ctx.sound("Lever", at)
			ctx.say(ctx.itemText(1) or "De zender!")
			ctx.done()
		end
	end)
	return {
		stop = function()
			spots:Destroy()
		end,
	}
end
