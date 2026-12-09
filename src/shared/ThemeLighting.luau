--!strict
-- Applies a mood from Config/Themes to Lighting (server side, so every player sees it), and colours
-- every lantern in the workspace (parts named "LanternGlow" with a PointLight inside).

local Lighting = game:GetService("Lighting")

local Themes = require(script.Parent.Config.Themes)

local ThemeLighting = {}

-- Uses the effect of this class that is already in Lighting (a new Baseplate has an Atmosphere
-- and a Bloom), removes extra copies, or creates one.
local function getOrCreate<T>(className: string): T
	local found: Instance? = nil
	for _, child in Lighting:GetChildren() do
		if child.ClassName == className then
			if found then
				child:Destroy() -- two of the same effect would stack
			else
				found = child
			end
		end
	end
	if found then
		return found :: any
	end
	local instance = Instance.new(className :: any)
	instance.Parent = Lighting
	return instance :: any
end

local function colourLanterns(colors: { Color3 })
	local index = 0
	for _, descendant in workspace:GetDescendants() do
		if descendant:IsA("BasePart") and descendant.Name == "LanternGlow" then
			index += 1
			local color = colors[(index - 1) % #colors + 1]
			descendant.Color = color
			local light = descendant:FindFirstChildOfClass("PointLight")
			if light then
				light.Color = color
			end
		end
	end
end

function ThemeLighting.apply(themeId: string)
	local theme = Themes[themeId]
	assert(theme, `Unknown theme "{themeId}": add it to Config/Themes.luau`)

	Lighting.ClockTime = theme.clockTime
	Lighting.Brightness = theme.brightness
	Lighting.Ambient = theme.ambient
	Lighting.OutdoorAmbient = theme.outdoorAmbient
	Lighting.GlobalShadows = true

	local atmosphere = getOrCreate("Atmosphere") :: Atmosphere
	atmosphere.Density = theme.atmosphere.density
	atmosphere.Offset = theme.atmosphere.offset
	atmosphere.Color = theme.atmosphere.color
	atmosphere.Decay = theme.atmosphere.decay
	atmosphere.Glare = theme.atmosphere.glare
	atmosphere.Haze = theme.atmosphere.haze

	local correction = getOrCreate("ColorCorrectionEffect") :: ColorCorrectionEffect
	correction.Brightness = theme.colorCorrection.brightness
	correction.Contrast = theme.colorCorrection.contrast
	correction.Saturation = theme.colorCorrection.saturation
	correction.TintColor = theme.colorCorrection.tintColor

	local bloom = getOrCreate("BloomEffect") :: BloomEffect
	bloom.Intensity = theme.bloom.intensity
	bloom.Size = theme.bloom.size
	bloom.Threshold = theme.bloom.threshold

	-- Sun rays make no sense at night.
	for _, child in Lighting:GetChildren() do
		if child:IsA("SunRaysEffect") then
			child.Enabled = false
		end
	end

	colourLanterns(theme.lanternColors)
end

return ThemeLighting
