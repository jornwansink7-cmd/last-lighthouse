--!strict
-- Search step "dive" (Config/StorySearch): pick things up under water before your air runs out.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StorySearch = require(ReplicatedStorage.Shared.Config.StorySearch)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Util = require(script.Parent.Util)

type Context = any -- StoryObjectives.Context (no require: StoryObjectives loads this module)
local Kinds = GameState.AnnouncementKinds
local _ = Kinds


local PlayerAttr = GameState.PlayerAttributes

return function(step: StorySearch.Step, folder: Instance, ctx: Context)
	local settings = StorySearch.dive
	local deep = Util.parts(folder, "Deep")
	local items = Util.onePerName(Util.parts(folder, "Items"), ctx.random)
	local taken = 0
	local breath: { [Player]: number } = {}
	local lastBody: { [Player]: Humanoid } = {}
	ctx.progress(0, #items)
	for _, item in items do
		local prompt = ctx.prompt(item, "Pakken", item.Name, settings.takeTime, settings.takeDistance)
		local above = Instance.new("Attachment") -- straight above the thing, whichever way it lies
		above.Name = "PromptSpot"
		above.Parent = item
		above.WorldPosition = item.Position + Vector3.new(0, settings.promptHeight, 0)
		prompt.Parent = above
		prompt.Triggered:Connect(function()
			if not ctx.alive() or item.Parent == nil then
				return
			end
			ctx.sound("Splash", item.Position)
			item:Destroy()
			taken += 1
			ctx.say(ctx.itemText(taken) or "Je pakt het op!")
			ctx.progress(taken, #items)
			if taken >= #items then
				ctx.done()
			end
		end)
	end
	if #items == 0 then
		ctx.done()
	end
	return {
		tick = function(dt: number)
			for _, entry in Util.roots() do
				local head = entry.root.Position + Vector3.new(0, 1.5, 0)
				local under = false
				for _, box in deep do
					if Util.inside(box, head) then
						under = true
						break
					end
				end
				if lastBody[entry.player] ~= entry.humanoid then -- somebody who stood up again gets new air
					lastBody[entry.player] = entry.humanoid
					breath[entry.player] = nil
				end
				local air = breath[entry.player] or 1
				if under then
					air = math.max(0, air - dt / settings.breathTime)
					if air <= 0 then
						entry.humanoid:TakeDamage(settings.damage * dt)
					end
				else
					air = math.min(1, air + dt * settings.refill / settings.breathTime)
				end
				breath[entry.player] = air
				entry.player:SetAttribute(PlayerAttr.Breath, math.floor(air * 100 + 0.5) / 100)
			end
		end,
		stop = function()
			for player in breath do
				player:SetAttribute(PlayerAttr.Breath, nil)
			end
		end,
	}
end
