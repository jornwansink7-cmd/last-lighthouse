--!strict
-- Search step "marks" (Config/StorySearch): marks seen only in the flashlight beam point to a hidden thing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StorySearch = require(ReplicatedStorage.Shared.Config.StorySearch)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Util = require(script.Parent.Util)

type Context = any -- StoryObjectives.Context (no require: StoryObjectives loads this module)
local Kinds = GameState.AnnouncementKinds
local _ = Kinds


return function(step: StorySearch.Step, folder: Instance, ctx: Context)
	local settings = StorySearch.marks
	local marks = Util.onePerName(Util.parts(folder, "Marks"), ctx.random)
	local byName: { [string]: BasePart } = {}
	for _, mark in marks do
		mark.Transparency = 1 -- the client shows it in its own flashlight beam
		mark.CanCollide = false
		mark.CanQuery = false
		byName[mark.Name] = mark
	end
	local seen: { [string]: boolean } = {}
	local count = 0
	ctx.progress(0, #marks)
	local reveal = folder:FindFirstChild("Reveal")

	local function showReveal()
		ctx.say(settings.revealText)
		if not reveal or not reveal:IsA("BasePart") then
			ctx.done()
			return
		end
		reveal.Transparency = 0
		reveal.CanCollide = true
		local prompt = ctx.prompt(reveal, "Pakken", "Verstopt", settings.takeTime)
		prompt.Triggered:Connect(function()
			if ctx.alive() then
				ctx.say(ctx.itemText(1) or "Je vindt het!")
				ctx.done()
			end
		end)
	end

	if reveal and reveal:IsA("BasePart") then
		reveal.Transparency = 1
		reveal.CanCollide = false
	end
	if #marks == 0 then
		showReveal()
	end
	return {
		answer = function(player: Player, what: string, stepId: any, markName: any)
			if what ~= "mark" or stepId ~= step.id or typeof(markName) ~= "string" or seen[markName] then
				return
			end
			local mark = byName[markName]
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not mark or not root or not root:IsA("BasePart") or (root.Position - mark.Position).Magnitude > settings.range + 15 then
				return
			end
			seen[markName] = true
			count += 1
			ctx.progress(count, #marks)
			ctx.toast(player, (string.gsub(string.gsub(settings.seenText, "{n}", tostring(count)), "{total}", tostring(#marks))), Kinds.Good)
			if count >= #marks then
				showReveal()
			end
		end,
	}
end
