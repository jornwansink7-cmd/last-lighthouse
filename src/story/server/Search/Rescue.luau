--!strict
-- Search step "rescue" (Config/StorySearch): footprints lead to every survivor (Config/Survivors), each
-- shut in behind a lock or debris; free them in any order. Freed survivors walk with the players
-- (story/server/SurvivorService) and enemies can hurt them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StorySearch = require(ReplicatedStorage.Shared.Config.StorySearch)
local Util = require(script.Parent.Util)

type Context = any -- StoryObjectives.Context (no require: StoryObjectives loads this module)

local SurvivorService = require(script.Parent.Parent.SurvivorService)

return function(step: StorySearch.Step, folder: Instance, ctx: Context)
	local settings = StorySearch.rescue
	local cells = Util.children(folder, "Cells")
	Util.shuffle(cells, ctx.random) -- who is where differs every match
	local prints = Instance.new("Folder")
	prints.Name = "Prints"
	prints.Parent = folder
	local total = 0
	local freed = 0
	local shots: { (part: BasePart) -> () } = {}

	for _, cell in cells do
		local spot = cell:FindFirstChild("Spot")
		local survivor = if spot and spot:IsA("BasePart") then SurvivorService.place(spot.CFrame) else nil
		if spot and spot:IsA("BasePart") and survivor then
			total += 1
			local trail = cell:FindFirstChild("Trail")
			if trail then
				Util.footprints(ctx.map, Util.trailPoints(trail), prints)
			end
			local function opened()
				local prompt = ctx.prompt(spot, "Bevrijden", survivor.name, settings.freeTime)
				prompt.Triggered:Connect(function()
					if not ctx.alive() or not prompt.Enabled then
						return
					end
					prompt.Enabled = false
					SurvivorService.free(survivor.id)
					freed += 1
					ctx.sound("Revived", spot.Position)
					ctx.say(`{survivor.name}: "{survivor.freeLine}"`)
					ctx.progress(freed, total)
					if freed >= total then
						ctx.done()
					end
				end)
			end
			local pieces = Util.parts(cell, "Debris")
			if cell:FindFirstChild("Lock") then
				Util.pickLock(ctx, step, cell, opened)
			elseif #pieces > 0 then
				table.insert(shots, Util.debris(ctx, pieces, step.hits or StorySearch.debris.hits, function(left: number)
					if left <= 0 then
						opened()
					end
				end))
			else
				opened()
			end
		end
	end
	ctx.progress(0, total)
	if total == 0 then
		ctx.done()
	end
	return {
		shot = function(part: BasePart)
			for _, shot in shots do
				shot(part)
			end
		end,
		stop = function()
			prints:Destroy()
		end,
	}
end
