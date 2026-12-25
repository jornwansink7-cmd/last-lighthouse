--!strict
-- The pictures of the 3D look, drawn by assets/ui/build.py and uploaded to Roblox (new picture: run it
-- again, upload the PNG from assets/ui/out and put the id here). They are twice as big as in the menu.
-- `slice`: the part in the middle that stretches (pixels of the picture). `margin`: how far the picture
-- sticks out around the object it lies on (pixels of the menu), for shadow and thickness.
-- shared/Relief puts them on.

export type Sprite = { image: string, slice: Rect?, margin: number }
export type Map = { image: string, route: Color3 }

local function sprite(id: number, margin: number?, slice: Rect?): Sprite
	return { image = `rbxassetid://{id}`, margin = margin or 0, slice = slice }
end

local function map(id: number, red: number, green: number, blue: number): Map
	return { image = `rbxassetid://{id}`, route = Color3.fromRGB(red, green, blue) }
end

local UiImages = {}

UiImages.scale = 0.5 -- menu pixels per pixel of a picture

UiImages.sprites = {
	-- Shading over a coloured object: light from above, a soft shadow, the thickness under it (tinted).
	raised = sprite(116515461143242, 16, Rect.new(56, 56, 200, 200)),
	lip = sprite(90609786472406, 16, Rect.new(56, 56, 200, 200)),
	sunken = sprite(129858191975065, 16, Rect.new(56, 56, 200, 200)),
	rim = sprite(123466039420758, 16, Rect.new(56, 56, 200, 200)),
	-- Brass rim of an enamel plate, with and without screws.
	plate = sprite(88191632008800, 16, Rect.new(80, 80, 176, 176)),
	plateSmall = sprite(139250217320775, 16, Rect.new(56, 56, 200, 200)),
	paper = sprite(104144196524699, 16, Rect.new(88, 88, 168, 168)),
	board = sprite(107928280105166, 8, Rect.new(124, 124, 708, 708)),
	frame = sprite(137117840887766, 10, Rect.new(64, 64, 192, 192)), -- around a sea chart
	tube = sprite(106502671456612, 4, Rect.new(44, 28, 148, 36)), -- glass over a bar
	gaugeRing = sprite(84686964807476),
	gaugeFace = sprite(121703765418722),
	gaugeGlass = sprite(111051191936196),
	stone = sprite(123975743461353), -- a round place on a route
	stoneLip = sprite(80569708680241),
	clip = sprite(77925889274072),
	pin = sprite(71729176403325),
	coin = sprite(74909187871915),
	scrap = sprite(71757811018857),
	gem = sprite(133716216949563), -- grey, for a rarity colour
	lock = sprite(97584233822269),
	compass = sprite(110500410714219),
}

-- The sea chart in the theme of a Defense location (assets/ui/maps.js), with the colour of the route.
UiImages.maps = {
	NeonLighthouse = map(119161658054871, 41, 243, 255),
	VolcanoLighthouse = map(94096915757035, 255, 224, 138),
	MoonBase = map(70743243840117, 255, 224, 138),
	PolarLighthouse = map(76229064195281, 216, 64, 47),
	UnderwaterDome = map(119127983864755, 255, 224, 138),
	DesertLighthouse = map(96883030198753, 168, 40, 28),
	GhostLighthouse = map(80883471006870, 184, 255, 216),
	JungleTemple = map(104270894300407, 255, 224, 138),
	CloudIsland = map(98940379882480, 216, 64, 47),
	TheAbyss = map(111333842108384, 255, 122, 224),
} :: { [string]: Map }

return UiImages
