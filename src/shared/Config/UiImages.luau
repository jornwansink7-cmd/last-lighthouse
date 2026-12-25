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
	-- On the weapon plate, not stretched: a shot (10 x 24) and its empty place, the counter (72 x 64).
	cartridge = sprite(77544809679105, 2),
	cartridgeEmpty = sprite(134209803055346, 2),
	counter = sprite(73175020977552, 4),
	planks = sprite(103831274744390), -- the top of a workbench
	-- The lucky wheel: the part that stands still (400 x 408, middle at 200, 200), and what turns along.
	wheel = sprite(95537085861572),
	wheelHandle = sprite(94694252833655),
	stud = sprite(131644479128612),
	wheelPointer = sprite(78177529850389),
	-- The search games of Story (assets/ui/sprites.js says where the moving parts go).
	lockPlate = sprite(109317977831332), -- 444 x 118
	pick = sprite(96508767310103), -- 24 x 104
	safeDoor = sprite(114030533989660), -- 444 x 296
	seaView = sprite(115032898286110), -- 430 x 116
	seaFront = sprite(138427049782023), -- 460 x 60
	bobber = sprite(117533251470381), -- 28 x 56
	radio = sprite(108115280775924), -- 444 x 178
	knob = sprite(81911192916178), -- 56 x 56
	speechTail = sprite(112712108585694), -- 34 x 20, white
	compass = sprite(110500410714219),
	tower = sprite(72120343605667), -- the lighthouse of the loading screen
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
	-- Story stages (assets/ui/story_maps.js)
	Stage1 = map(95416063175621, 216, 64, 47),
	Stage2 = map(120802898678323, 255, 224, 138),
	Stage3 = map(99156164913076, 255, 224, 138),
	Stage4 = map(125954629861859, 255, 224, 138),
	Stage5 = map(113366994154121, 157, 255, 208),
	Stage6 = map(129005507948920, 255, 212, 90),
	Stage7 = map(93825955122076, 216, 64, 47),
	Stage8 = map(100853250762191, 168, 40, 28),
	Stage9 = map(134312125682247, 127, 246, 255),
	Stage10 = map(82321341328982, 255, 224, 138),
	Stage11 = map(106940817297052, 184, 255, 154),
	Stage12 = map(79033029618549, 255, 228, 90),
	Stage13 = map(98827083773892, 255, 243, 184),
	Stage14 = map(103951839793944, 255, 217, 138),
	Stage15 = map(121686423396570, 255, 212, 90),
	-- Areas of the Schrootexpeditie (assets/ui/expedition_maps.js)
	Outskirts = map(104900809307439, 255, 224, 138),
	Factory = map(130181182701970, 255, 224, 138),
	Military = map(88129441651263, 255, 224, 138),
} :: { [string]: Map }

return UiImages
