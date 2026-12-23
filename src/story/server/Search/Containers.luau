--!strict
-- Search step "containers" (Config/StorySearch): open cupboards, chests and drawers; some of them hold what you look for.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StorySearch = require(ReplicatedStorage.Shared.Config.StorySearch)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Util = require(script.Parent.Util)

type Context = any -- StoryObjectives.Context (no require: StoryObjectives loads this module)
local Kinds = GameState.AnnouncementKinds
local _ = Kinds


return function(step: StorySearch.Step, folder: Instance, ctx: Context)
	local settings = StorySearch.containers
	local list: { { model: Instance, body: BasePart } } = {}
	for _, child in Util.children(folder, "Containers") do
		local body = Util.body(child)
		if body then
			table.insert(list, { model = child, body = body })
		end
	end
	Util.shuffle(list, ctx.random)
	local find = math.min(step.find or 1, #list)
	local found = 0
	ctx.progress(0, find)
	for index, entry in list do
		local label = settings.defaultLabel
		for prefix, name in settings.labels do
			if string.sub(entry.model.Name, 1, #prefix) == prefix then
				label = name
			end
		end
		local holds = index <= find
		local prompt = ctx.prompt(entry.body, "Openen", label, settings.openTime)
		prompt.Triggered:Connect(function(player: Player)
			if not ctx.alive() or not prompt.Enabled then
				return
			end
			prompt.Enabled = false
			Util.swing(entry.model, settings.lidAngle, settings.swingTime)
			ctx.sound("ContainerOpen", entry.body.Position)
			if holds then
				found += 1
				ctx.say(ctx.itemText(found) or "Je vindt iets!")
				ctx.progress(found, find)
				if found >= find then
					ctx.done()
				end
			else
				local texts = step.emptyTexts
				ctx.toast(player, if texts and #texts > 0 then texts[ctx.random:NextInteger(1, #texts)] else settings.emptyText, Kinds.Info)
			end
		end)
	end
	if find == 0 then
		ctx.done()
	end
	return {}
end
