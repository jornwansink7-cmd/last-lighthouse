--!strict
-- Search step "levers" (Config/StorySearch): pull the levers in the order the hint shows; a wrong one resets them all.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StorySearch = require(ReplicatedStorage.Shared.Config.StorySearch)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Util = require(script.Parent.Util)

type Context = any -- StoryObjectives.Context (no require: StoryObjectives loads this module)
local Kinds = GameState.AnnouncementKinds
local _ = Kinds


return function(step: StorySearch.Step, folder: Instance, ctx: Context)
	local settings = StorySearch.levers
	local levers = Util.parts(folder, "Levers")
	local order = table.clone(levers)
	Util.shuffle(order, ctx.random)
	local names: { string } = {}
	for _, lever in order do
		table.insert(names, lever.Name)
	end
	local hint = folder:FindFirstChild("Hint")
	if hint and hint:IsA("BasePart") then
		Util.note(hint, settings.hintTitle, table.concat(names, " - "))
	end
	local start: { [BasePart]: CFrame } = {}
	for _, lever in levers do
		start[lever] = lever.CFrame
	end
	local position = 0
	ctx.progress(0, #order)

	local function tilt(lever: BasePart, on: boolean)
		local target = if on then start[lever] * CFrame.Angles(-math.rad(settings.angle), 0, 0) else start[lever]
		game:GetService("TweenService"):Create(lever, TweenInfo.new(0.25), { CFrame = target }):Play()
	end

	for _, lever in levers do
		local prompt = ctx.prompt(lever, "Trekken", lever.Name, settings.pullTime)
		prompt.Triggered:Connect(function()
			if not ctx.alive() then
				return
			end
			ctx.sound("Lever", lever.Position)
			if order[position + 1] == lever then
				position += 1
				tilt(lever, true)
				prompt.Enabled = false
				ctx.progress(position, #order)
				if position >= #order then
					ctx.done()
				end
				return
			end
			position = 0
			ctx.progress(0, #order)
			ctx.say(settings.wrongText)
			for _, other in levers do
				tilt(other, false)
				local otherPrompt = other:FindFirstChild("SearchPrompt")
				if otherPrompt and otherPrompt:IsA("ProximityPrompt") then
					otherPrompt.Enabled = true
				end
			end
			ctx.spawnAt(step.failEnemies)
		end)
	end
	if #levers == 0 then
		ctx.done()
	end
	return {}
end
