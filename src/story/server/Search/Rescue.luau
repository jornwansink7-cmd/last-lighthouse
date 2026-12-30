--!strict
-- Search step "rescue" (Config/StorySearch): footprints lead to every survivor (Config/Survivors), each
-- shut in behind a lock or debris; free them in any order. Freed survivors walk with the players
-- (story/server/SurvivorService) and enemies can hurt them.
-- With `prisoners` (everyone saved them before) zombies wait in the cells: opening one lets them out, and
-- it counts once they are defeated.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StorySearch = require(ReplicatedStorage.Shared.Config.StorySearch)
local Util = require(script.Parent.Util)

type Cell = { enemies: { Model }, waiting: { string }, open: boolean, clear: boolean }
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

	local guarded: { Cell } = {}
	local prisoners = step.prisoners

	-- Zombies in a cell, side by side and looking at the way out. Returns what lets them loose.
	local function lockUp(cell: Instance, spot: BasePart): () -> ()
		local entry: Cell = { enemies = {}, waiting = {}, open = false, clear = false }
		for roleId, count in prisoners :: { [string]: number } do
			for _ = 1, count do
				table.insert(entry.waiting, roleId)
			end
		end
		table.insert(guarded, entry)
		local points = Util.trailPoints(cell:FindFirstChild("Trail") :: Instance)
		local way = (points[#points].Position - spot.Position) * Vector3.new(1, 0, 1)
		local facing = way.Unit
		local side = Vector3.new(-facing.Z, 0, facing.X)
		local size = #entry.waiting
		task.spawn(function()
			while ctx.alive() and #entry.waiting > 0 do
				local place = (#entry.enemies - (size - 1) / 2) * settings.prisonerGap
				local enemy = ctx.hold(entry.waiting[1], spot.Position + side * place, facing)
				if enemy then
					table.remove(entry.waiting, 1)
					table.insert(entry.enemies, enemy)
					if entry.open then
						ctx.release(enemy)
					end
				else
					task.wait(0.5) -- the enemy limit is full
				end
			end
		end)
		return function()
			entry.open = true
			for _, enemy in entry.enemies do
				ctx.release(enemy)
			end
		end
	end

	for _, cell in cells do
		local spot = cell:FindFirstChild("Spot")
		local loose = if prisoners and spot and spot:IsA("BasePart") then lockUp(cell, spot) else nil
		local survivor = if not loose and spot and spot:IsA("BasePart") then SurvivorService.place(spot.CFrame) else nil
		if spot and spot:IsA("BasePart") and (survivor or loose) then
			total += 1
			local trail = cell:FindFirstChild("Trail")
			if trail then
				Util.footprints(ctx.map, Util.trailPoints(trail), prints)
			end
			local function opened()
				if loose then
					loose()
				end
				if not survivor then
					return
				end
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
		tick = function()
			for _, entry in guarded do
				if entry.open and not entry.clear and #entry.waiting == 0 then
					local left = 0
					for _, enemy in entry.enemies do
						local humanoid = enemy:FindFirstChildOfClass("Humanoid")
						if enemy.Parent and humanoid and humanoid.Health > 0 then
							left += 1
						end
					end
					if left == 0 then
						entry.clear = true
						freed += 1
						ctx.progress(freed, total)
						if freed >= total then
							ctx.done()
							return
						end
					end
				end
			end
		end,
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
