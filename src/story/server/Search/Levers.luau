--!strict
-- Search step "levers" (Config/StorySearch): pull the levers in the order the hint shows. Only when
-- all of them are down you hear whether it was right; a wrong order resets them all.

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
	local pulled: { BasePart } = {}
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
			table.insert(pulled, lever)
			tilt(lever, true)
			prompt.Enabled = false
			ctx.progress(#pulled, #order)
			if #pulled < #order then
				return
			end
			local right = true
			for index, expected in order do
				right = right and pulled[index] == expected
			end
			if right then
				ctx.done()
				return
			end
			task.wait(settings.checkTime) -- the last one goes down first
			if not ctx.alive() then
				return
			end
			table.clear(pulled)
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
