--!strict
-- Search step "debris" (Config/StorySearch): shoot or pull away the planks and stones that block a way.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StorySearch = require(ReplicatedStorage.Shared.Config.StorySearch)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Util = require(script.Parent.Util)

type Context = any -- StoryObjectives.Context (no require: StoryObjectives loads this module)
local Kinds = GameState.AnnouncementKinds
local _ = Kinds


return function(step: StorySearch.Step, folder: Instance, ctx: Context)
	local settings = StorySearch.debris
	local pieces = Util.parts(folder, "Debris")
	local hitsLeft: { [BasePart]: number } = {}
	local total = #pieces
	local cleared = 0
	ctx.progress(0, total)

	local function clear(piece: BasePart)
		if hitsLeft[piece] == nil then
			return
		end
		hitsLeft[piece] = nil
		ctx.sound("DebrisBreak", piece.Position)
		Util.fade(piece, settings.fallTime)
		cleared += 1
		ctx.progress(cleared, total)
		if cleared >= total then
			ctx.done()
		end
	end

	for _, piece in pieces do
		hitsLeft[piece] = step.hits or settings.hits
		piece:SetAttribute("ShootTarget", true) -- CombatService.SHOOT_TARGET_ATTRIBUTE: shots on it are reported
		local prompt = ctx.prompt(piece, "Wegtrekken", "Puin", settings.pullTime)
		prompt.Triggered:Connect(function()
			if ctx.alive() then
				clear(piece)
			end
		end)
	end
	if total == 0 then
		ctx.done()
	end
	return {
		shot = function(part: BasePart)
			local left = hitsLeft[part]
			if left == nil then
				return
			end
			left -= 1
			hitsLeft[part] = left
			if left <= 0 then
				clear(part)
			else
				ctx.sound("DebrisBreak", part.Position)
			end
		end,
	}
end
