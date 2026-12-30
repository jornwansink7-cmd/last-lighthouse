--!strict
-- Lighting mood per place: the lobby, every Defense location and the story islands.
-- Everything happens at night: dark blue/purple sky, mist, glowing water and lanterns, with Bloom.
-- Lighting.Technology = Future is set in the Rojo project files (scripts cannot change it).

export type ThemeConfig = {
	clockTime: number, -- 0-24
	brightness: number,
	ambient: Color3,
	outdoorAmbient: Color3,
	atmosphere: {
		density: number,
		offset: number,
		color: Color3,
		decay: Color3,
		glare: number,
		haze: number,
	},
	colorCorrection: {
		brightness: number,
		contrast: number,
		saturation: number,
		tintColor: Color3,
	},
	bloom: {
		intensity: number,
		size: number,
		threshold: number,
	},
	waterColor: Color3, -- glowing sea
	lanternColors: { Color3 }, -- PointLight colours for lanterns, picked in turn
}

local rgb = Color3.fromRGB

local WARM = rgb(255, 205, 110)
local TURQUOISE = rgb(70, 235, 225)

-- Builds a theme from a few mood colours; everything else uses night defaults.
local function night(options: {
	sky: Color3,
	mist: Color3,
	tint: Color3,
	water: Color3,
	lanterns: { Color3 }?,
	density: number?,
	saturation: number?,
	contrast: number?, -- lower = more detail in the dark
	clockTime: number?,
	ambient: Color3?, -- darker = you need the flashlight more
	brightness: number?,
	exposure: number?, -- ColorCorrection brightness
	bloom: number?, -- Bloom intensity (lower = neon glows less)
}): ThemeConfig
	return {
		clockTime = options.clockTime or 0.5,
		brightness = options.brightness or 1.5,
		ambient = options.ambient or rgb(25, 25, 45),
		outdoorAmbient = options.sky,
		atmosphere = {
			density = options.density or 0.38,
			offset = 0.15,
			color = options.mist,
			decay = options.sky,
			glare = 0,
			haze = 1.5,
		},
		colorCorrection = {
			brightness = options.exposure or 0.02,
			contrast = options.contrast or 0.12,
			saturation = options.saturation or 0.2,
			tintColor = options.tint,
		},
		bloom = {
			intensity = options.bloom or 1,
			size = 28,
			threshold = 0.9,
		},
		waterColor = options.water,
		lanternColors = options.lanterns or { WARM, TURQUOISE },
	}
end

-- Defense locations: a bit lighter than the rest, so you see the enemies coming over the field.
-- Ghost and Abyss give their own dark ambient (flashlight maps).
local FIELD_AMBIENT = rgb(62, 62, 88)
local FIELD_BRIGHTNESS = 2.1
local FIELD_EXPOSURE = 0.06

local function field(options: { [string]: any }): ThemeConfig
	local o = table.clone(options)
	o.ambient = o.ambient or FIELD_AMBIENT
	o.brightness = o.brightness or FIELD_BRIGHTNESS
	o.exposure = o.exposure or FIELD_EXPOSURE
	return night(o :: any)
end

local Themes: { [string]: ThemeConfig } = {
	-- Your own island
	Lobby = night({ sky = rgb(40, 40, 90), mist = rgb(70, 80, 140), tint = rgb(220, 230, 255), water = TURQUOISE }),

	-- Defense locations
	Neon = field({ sky = rgb(60, 25, 90), mist = rgb(140, 60, 170), tint = rgb(255, 215, 255), water = rgb(240, 70, 220), lanterns = { rgb(150, 50, 130), rgb(50, 130, 150) }, saturation = 0.2, bloom = 0.3 }),
	Volcano = field({ sky = rgb(70, 25, 20), mist = rgb(150, 60, 30), tint = rgb(255, 210, 180), water = rgb(255, 110, 30), lanterns = { rgb(255, 140, 50), WARM } }),
	Moon = field({ sky = rgb(35, 40, 55), mist = rgb(110, 120, 140), tint = rgb(215, 225, 245), water = rgb(150, 180, 220), lanterns = { rgb(200, 220, 255), TURQUOISE }, saturation = -0.1 }),
	Polar = field({ sky = rgb(30, 50, 90), mist = rgb(170, 200, 235), tint = rgb(210, 235, 255), water = rgb(140, 220, 255), lanterns = { rgb(170, 230, 255), WARM }, density = 0.45 }),
	Underwater = field({ sky = rgb(10, 45, 70), mist = rgb(20, 110, 130), tint = rgb(190, 245, 245), water = TURQUOISE, density = 0.55 }),
	Desert = field({ sky = rgb(60, 40, 70), mist = rgb(170, 120, 90), tint = rgb(255, 235, 210), water = rgb(90, 200, 190), lanterns = { WARM, rgb(255, 160, 70) } }),
	Ghost = field({ sky = rgb(12, 17, 22), mist = rgb(90, 140, 130), tint = rgb(210, 255, 235), water = rgb(120, 255, 190), lanterns = { rgb(140, 255, 180), WARM }, density = 0.5, ambient = rgb(10, 12, 18), brightness = 0.7 }),
	Jungle = field({ sky = rgb(20, 45, 35), mist = rgb(60, 120, 80), tint = rgb(225, 255, 220), water = rgb(80, 230, 160), lanterns = { WARM, rgb(150, 255, 120) } }),
	Cloud = field({ sky = rgb(45, 45, 90), mist = rgb(190, 190, 230), tint = rgb(235, 235, 255), water = rgb(170, 200, 255), lanterns = { rgb(255, 240, 140), TURQUOISE }, density = 0.3 }),
	Abyss = field({ sky = rgb(10, 5, 20), mist = rgb(50, 20, 70), tint = rgb(235, 220, 255), water = rgb(140, 60, 255), lanterns = { rgb(170, 80, 255), rgb(255, 60, 90) }, density = 0.45, saturation = 0.05, contrast = 0, ambient = rgb(44, 32, 66), brightness = 1.3, exposure = 0.08 }),

	-- Extra moods for story islands
	-- Schrootexpeditie
	Outskirts = night({ sky = rgb(30, 32, 48), mist = rgb(85, 85, 100), tint = rgb(235, 225, 210), water = rgb(70, 120, 150), lanterns = { WARM, rgb(255, 150, 70) }, density = 0.45, saturation = -0.1, ambient = rgb(48, 46, 54), brightness = 1.8, exposure = 0.03 }),
	Factory = night({ sky = rgb(28, 30, 26), mist = rgb(95, 100, 70), tint = rgb(240, 235, 205), water = rgb(80, 120, 100), lanterns = { rgb(255, 170, 80), rgb(255, 170, 80), rgb(255, 170, 80), rgb(255, 170, 80), rgb(150, 230, 70) }, density = 0.5, saturation = -0.1, ambient = rgb(46, 48, 54), brightness = 1.9, exposure = 0.03 }),
	Military = night({ sky = rgb(22, 28, 34), mist = rgb(80, 95, 90), tint = rgb(220, 235, 240), water = rgb(70, 110, 130), lanterns = { rgb(200, 230, 255), rgb(200, 230, 255), rgb(200, 230, 255), rgb(200, 230, 255), rgb(255, 70, 60) }, density = 0.5, saturation = -0.12, ambient = rgb(46, 50, 56), brightness = 1.9, exposure = 0.03 }),
	StoryCoast = night({ sky = rgb(35, 40, 85), mist = rgb(70, 90, 140), tint = rgb(220, 235, 255), water = TURQUOISE }),
	StorySwamp = night({ sky = rgb(25, 40, 30), mist = rgb(80, 110, 70), tint = rgb(230, 255, 210), water = rgb(120, 220, 90), density = 0.55 }),
	StoryMine = night({ sky = rgb(20, 18, 25), mist = rgb(60, 50, 45), tint = rgb(255, 235, 210), water = rgb(70, 160, 170), lanterns = { WARM }, density = 0.5 }),
	StoryTown = night({ sky = rgb(80, 94, 136), mist = rgb(84, 98, 130), tint = rgb(240, 244, 255), water = rgb(60, 130, 160), lanterns = { rgb(255, 200, 130) }, ambient = rgb(62, 72, 104), brightness = 2.6, density = 0.32, bloom = 0.5, saturation = 0.05, contrast = 0.06, exposure = 0.03 }),
	StoryMist = night({ sky = rgb(55, 60, 75), mist = rgb(170, 175, 190), tint = rgb(230, 235, 245), water = rgb(130, 200, 210), density = 0.75, saturation = -0.15 }),
}

return Themes
