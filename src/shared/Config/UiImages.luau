--!strict
-- The pictures of the 3D look, drawn by assets/ui/build.py and uploaded to Roblox (new picture: run it
-- again, upload the PNG from assets/ui/out and put the id here). They are twice as big as in the menu.
-- `slice`: the part in the middle that stretches (pixels of the picture). `margin`: how far the picture
-- sticks out around the object it lies on (pixels of the menu), for shadow and thickness.
-- shared/Relief puts them on.

export type Sprite = { image: string, slice: Rect?, margin: number }
export type Map = { image: string, route: Color3 }
export type Picture = { image: string, offset: Vector2, size: Vector2 }
export type Places = { image: string, cell: number, columns: number, size: number, chosenSize: number, middle: Vector2 }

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
	touchRim = sprite(111871548881239), -- around a round button of 120 x 120
	touchIcons = sprite(85744658009362), -- 7 x 64: fire, aim, reload, switch, automatic, light, let go
	compass = sprite(110500410714219),
	tower = sprite(72120343605667), -- the lighthouse of the loading screen
	-- The menus that look like a place (shared/SceneKit)
	goldRim = sprite(94521757053558, 16, Rect.new(64, 64, 192, 192)),
	awning = sprite(78990125464745), -- 192 x 124, repeated
	shelf = sprite(138435332500817, 0, Rect.new(40, 0, 152, 80)), -- 40 high, the board itself 23 from y 4
	burst = sprite(137239274138859), -- behind the chosen product
	robux = sprite(77370896996903),
	dots = sprite(83817013712315), -- 20 x 6, repeated
	night = sprite(71644853288028), -- 150 x 100, and its beam (white) in the same frame
	nightBeam = sprite(135989525637723),
}

-- The sea charts with the colour of the route: one sea for all locations of Defense and one for all stages
-- of Story (assets/ui/voyage.js; UiImages.places lie on them).
UiImages.maps = {
	Defense = map(117848180220580, 255, 224, 138),
	Story = map(129825714937498, 255, 224, 138),
	-- Areas of the Schrootexpeditie (assets/ui/expedition_maps.js)
	Outskirts = map(104900809307439, 255, 224, 138),
	Factory = map(130181182701970, 255, 224, 138),
	Military = map(88129441651263, 255, 224, 138),
} :: { [string]: Map }

-- The places on those charts, each with a picture of its own, on one sheet: `cell` pixels of the picture
-- each, `columns` next to each other. `size` and `chosenSize` in menu pixels; `middle` = where the place
-- itself is in its cell.
local function places(id: number): Places
	return { image = `rbxassetid://{id}`, cell = 240, columns = 4, size = 125, chosenSize = 154, middle = Vector2.new(0.5, 0.523) }
end

UiImages.places = {
	Defense = places(135807600688418),
	Story = places(110574455546769),
}

-- Backgrounds of whole menus, UiTheme.post.sceneSize large (assets/ui/scenes.html)
UiImages.scenes = {
	Stall = "rbxassetid://93853012051735",
	Forge = "rbxassetid://120217353960669",
	Workshop = "rbxassetid://92016381135065",
	Hut = "rbxassetid://98931925828729",
	Market = "rbxassetid://107709223026002",
	Tower = "rbxassetid://131691306193580",
}

-- The menu of the ghost fisherman: the island from above (assets/ui/island_map.py), `stands[n + 1]` with the
-- first n upgrades restored. `places`, by upgrade id: its picture, and where its lock and (once restored) its
-- name lie on the map, in pixels of the menu. Another look of the island: run island_map.py again.
UiImages.island = {
	stands = {
		"rbxassetid://94133166099685",
		"rbxassetid://79917067792608",
		"rbxassetid://133472011554190",
		"rbxassetid://133903446158939",
		"rbxassetid://136705262761028",
		"rbxassetid://109078206526074",
		"rbxassetid://100721641554147",
		"rbxassetid://115770715534042",
		"rbxassetid://138151093951744",
		"rbxassetid://126704133316953",
		"rbxassetid://137310597823975",
		"rbxassetid://121810999575452",
		"rbxassetid://119139113230697",
		"rbxassetid://129005525330817",
		"rbxassetid://93814931330762",
	} :: { string },
	places = {
		Harbor = { picture = "Harbor", lock = Vector2.new(449, 630), name = Vector2.new(449, 634) },
		Smithy = { picture = "Smithy", lock = Vector2.new(576, 389), name = Vector2.new(620, 413) },
		Workbench = { picture = "Workbench", lock = Vector2.new(518, 438), name = Vector2.new(538, 466) },
		Boathouse = { picture = "Boathouse", lock = Vector2.new(554, 577), name = Vector2.new(566, 605) },
		Garden = { picture = "MarketStall", lock = Vector2.new(533, 253), name = Vector2.new(595, 223) },
		CliffCannon = { picture = "WizardTower", tall = true, lock = Vector2.new(212, 491), name = Vector2.new(212, 521) },
		LighthouseLamp = { picture = "LampNew", lock = Vector2.new(449, 257), name = Vector2.new(449, 269) },
		PotionHut = { picture = "PotionHut", lock = Vector2.new(316, 448), name = Vector2.new(316, 486) },
		RadioTower = { picture = "RadioMast", tall = true, lock = Vector2.new(259, 181), name = Vector2.new(259, 231) },
		Arsenal = { picture = "Arsenal", lock = Vector2.new(603, 318), name = Vector2.new(631, 342) },
		KeeperHouse = { picture = "KeeperHouse", lock = Vector2.new(300, 335), name = Vector2.new(280, 383) },
		Campfire = { picture = "Campfire", lock = Vector2.new(406, 477), name = Vector2.new(424, 525) },
		TrophyHall = { picture = "TrophyHall", lock = Vector2.new(449, 166), name = Vector2.new(449, 173) },
		Lighthouse = { picture = "Lighthouse", tall = true, lock = Vector2.new(449, 389), name = Vector2.new(449, 397) },
	} :: { [string]: { picture: string, tall: boolean?, lock: Vector2, name: Vector2 } },
}

-- Pictures of the game's own models on sheets (assets/ui/scenes.py): name -> where it is.
UiImages.pictures = {} :: { [string]: Picture }

local function sheet(id: number, cell: number, columns: number, names: string)
	for index, name in string.split(names, " ") do
		UiImages.pictures[name] = {
			image = `rbxassetid://{id}`,
			offset = Vector2.new((index - 1) % columns * cell, (index - 1) // columns * cell),
			size = Vector2.new(cell, cell),
		}
	end
end

sheet(102162889439968, 170, 6, "PetCrab PetSeagull PetKraken PetOwl PetDragon ShopOtter SkinNavy SkinForest SkinIce SkinGhost SkinLava SkinGold Vip SkinSailor SkinSkipper SkinHelmsman SkinCaptain SkinKeeper SkinLegend CoinsHandful CoinsBag CoinsChest ScrapTray ScrapCrate ScrapLoad PotionStrength PotionHealth PotionCoins PotionScrap PotionLuck MoreSpace StandUp RepairLighthouse Thanks50 Thanks200 Thanks500")
sheet(105734267039064, 340, 3, "PackBeach PackFisher PackSailor PackSkipper PackHelmsman PackCaptain PackKeeper PackLegend BeamLamp")
sheet(101710481273271, 204, 5, "ChestDriftwood ChestNest ChestRoots ChestShip ChestCoffin ChestMinecart ChestIce ChestPirate ChestJellyfish ChestSafe ChestMushroom ChestCopper ChestLava ChestSilver ChestLighthouse")
sheet(125656380842249, 512, 2, "GhostSmith Anvil")
sheet(120145528160481, 512, 2, "GhostFisher FrogBrewer CrowTrader Wizard")
sheet(134793439782773, 256, 4, "Harbor Smithy Workbench Boathouse MarketStall WizardTower LampNew PotionHut RadioMast Arsenal KeeperHouse Campfire TrophyHall Lighthouse")
-- The seven kinds of attachment ("Kind" + slot), the six enchantments ("Charm" + kind) and a red gem
sheet(106160423214477, 256, 4, "KindSight KindBarrel KindMagazine KindForegrip KindRearGrip KindStock KindLaser CharmFire CharmIce CharmLightning CharmPoison CharmLight CharmBloodlust Gem")

return UiImages
