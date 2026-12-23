--!strict
-- Search step "lock" (Config/StorySearch): pick a lock: click while the needle is in the green part. A miss makes noise.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StorySearch = require(ReplicatedStorage.Shared.Config.StorySearch)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Util = require(script.Parent.Util)

type Context = any -- StoryObjectives.Context (no require: StoryObjectives loads this module)
local Kinds = GameState.AnnouncementKinds
local _ = Kinds


return function(step: StorySearch.Step, folder: Instance, ctx: Context)
	local settings = StorySearch.lock
	local locks = Util.children(folder, "Locks")
	local total = #locks
	local opened = 0
	ctx.progress(0, total)
	for _, child in locks do
		local body = Util.body(child, "Lock")
		if body then
			local prompt = ctx.prompt(body, "Openbreken", "Slot", 0)
			prompt.Triggered:Connect(function(player: Player)
				if not ctx.alive() or not prompt.Enabled then
					return
				end
				prompt.Enabled = false
				local hits = step.hits or settings.hits
				ctx.minigame(player, {
					kind = "lock",
					hits = hits,
					sweepTime = settings.sweepTime,
					zone = settings.zone,
					shrink = settings.shrink,
				}, hits * settings.minTime, function(success: boolean, value: any)
					if not ctx.alive() then
						return
					end
					if success then
						ctx.sound("Lever", body.Position)
						Util.swing(child, StorySearch.containers.lidAngle, StorySearch.containers.swingTime)
						local door = child:FindFirstChild("Door")
						if door and door:IsA("BasePart") and not child:FindFirstChild("Hinge") then
							Util.fade(door, 0.6)
						end
						opened += 1
						ctx.progress(opened, total)
						if opened >= total then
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
	end
	if total == 0 then
		ctx.done()
	end
	return {}
end
