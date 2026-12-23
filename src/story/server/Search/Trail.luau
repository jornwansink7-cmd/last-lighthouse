--!strict
-- Search step "trail" (Config/StorySearch): footprints lead from the start of one random trail to its end.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StorySearch = require(ReplicatedStorage.Shared.Config.StorySearch)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Util = require(script.Parent.Util)

type Context = any -- StoryObjectives.Context (no require: StoryObjectives loads this module)
local Kinds = GameState.AnnouncementKinds
local _ = Kinds


local function pointNumber(part: Instance): number
	return tonumber(string.match(part.Name, "%d+")) or 0
end

return function(step: StorySearch.Step, folder: Instance, ctx: Context)
	local settings = StorySearch.trail
	local trails = Util.children(folder, "Trails")
	local trail = trails[ctx.random:NextInteger(1, math.max(#trails, 1))]
	if not trail then
		ctx.done()
		return {}
	end
	local points: { BasePart } = {}
	for _, child in trail:GetChildren() do
		if child:IsA("BasePart") and string.match(child.Name, "^P%d+$") then
			table.insert(points, child)
		end
	end
	table.sort(points, function(a, b)
		return pointNumber(a) < pointNumber(b)
	end)
	local finish = trail:FindFirstChild("End")
	if finish and finish:IsA("BasePart") then
		table.insert(points, finish)
	end
	local prints = Instance.new("Folder")
	prints.Name = "Prints"
	prints.Parent = folder
	local left = true
	for i = 1, #points - 1 do
		local a, b = points[i].Position, points[i + 1].Position
		local flat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
		local length = flat.Magnitude
		if length > 0.1 then
			local direction = flat.Unit
			local side = Vector3.new(-direction.Z, 0, direction.X)
			local distance = 0
			while distance < length do
				local at = a + direction * distance + side * (if left then -settings.side else settings.side)
				local hit = Util.ground(ctx.map, Vector3.new(at.X, math.max(a.Y, b.Y) + 12, at.Z), 40)
				if hit then
					local position = hit.Position + Vector3.new(0, settings.size.Y / 2, 0)
					Util.ghostPart("Print", settings.size, CFrame.lookAt(position, position + direction), settings.color, prints, true)
				end
				left = not left
				distance += settings.spacing
			end
		end
	end
	if finish and finish:IsA("BasePart") then
		local prompt = ctx.prompt(finish, "Doorzoeken", "Sporen", settings.searchTime)
		prompt.Triggered:Connect(function()
			if ctx.alive() then
				ctx.say(ctx.itemText(1) or "De sporen houden hier op. Je vindt iets!")
				ctx.done()
			end
		end)
	else
		ctx.done()
	end
	return {
		stop = function()
			task.delay(20, function()
				prints:Destroy()
			end)
		end,
	}
end
