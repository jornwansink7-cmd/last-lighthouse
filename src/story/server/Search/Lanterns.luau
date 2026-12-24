--!strict
-- Search step "lanterns" (Config/StorySearch): lantern houses in any order: pick the lock, light the
-- lantern. Every lantern that burns makes the mist thinner for the rest of the match.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StorySearch = require(ReplicatedStorage.Shared.Config.StorySearch)
local Util = require(script.Parent.Util)

type Context = any -- StoryObjectives.Context (no require: StoryObjectives loads this module)

local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

return function(step: StorySearch.Step, folder: Instance, ctx: Context)
	local settings = StorySearch.lanterns
	local houses = Util.children(folder, "Houses")
	local total = #houses
	local lit = 0
	ctx.progress(0, total)

	local function lightUp(house: Instance)
		local glow = house:FindFirstChild("Glow")
		if glow and glow:IsA("BasePart") then
			glow.Color = settings.color
			glow.Material = Enum.Material.Neon
			glow.Transparency = 0
			local light = Instance.new("PointLight")
			light.Range = settings.range
			light.Brightness = settings.brightness
			light.Color = settings.color
			light.Parent = glow
		end
		-- A new match gets the theme's own mist back (LightingService).
		local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
		if atmosphere then
			TweenService:Create(atmosphere, TweenInfo.new(settings.mistTime), { Density = atmosphere.Density * settings.mistFactor }):Play()
		end
		lit += 1
		ctx.say(ctx.itemText(lit) or "De lantaarn brandt. De mist trekt een beetje op.")
		ctx.progress(lit, total)
		if lit >= total then
			ctx.done()
		end
	end

	for _, house in houses do
		Util.pickLock(ctx, step, house, function()
			local lamp = house:FindFirstChild("Lamp")
			if not lamp or not lamp:IsA("BasePart") then
				lightUp(house)
				return
			end
			local prompt = ctx.prompt(lamp, "Aansteken", "Lantaarn", settings.lightTime)
			prompt.Triggered:Connect(function()
				if ctx.alive() and prompt.Enabled then
					prompt.Enabled = false
					ctx.sound("Lever", lamp.Position)
					lightUp(house)
				end
			end)
		end)
	end
	if total == 0 then
		ctx.done()
	end
	return {}
end
