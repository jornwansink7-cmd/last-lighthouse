--!strict
-- Shared UI style: dark panels with gold borders, fantasy serif fonts, parchment for menus.
-- UiKit applies the borders and hover effects.

local GRENZE_GOTISCH = "rbxasset://fonts/families/GrenzeGotisch.json"
local FONDAMENTO = "rbxasset://fonts/families/Fondamento.json"
local SPECIAL_ELITE = "rbxasset://fonts/families/SpecialElite.json"
local BUILDER_SANS = "rbxasset://fonts/families/BuilderSans.json"

local UiTheme = {
	colors = {
		panel = Color3.fromRGB(24, 20, 28), -- dark HUD panel
		row = Color3.fromRGB(40, 33, 38), -- rows and cards inside a panel
		parchment = Color3.fromRGB(236, 216, 170), -- menu pages (location choice, shop)
		parchmentDark = Color3.fromRGB(214, 188, 134), -- lower edge of a parchment page
		parchmentText = Color3.fromRGB(58, 38, 22),
		wood = Color3.fromRGB(58, 38, 24), -- frame around menus
		woodDark = Color3.fromRGB(34, 22, 15), -- empty or locked places in the wood
		sea = Color3.fromRGB(58, 104, 118), -- water on the sea chart, background of the boss window
		gold = Color3.fromRGB(214, 170, 82), -- panel borders, diamonds
		goldDark = Color3.fromRGB(128, 94, 40), -- row borders, dividers
		goldHover = Color3.fromRGB(255, 218, 120), -- button border on hover
		text = Color3.fromRGB(244, 234, 214),
		textMuted = Color3.fromRGB(184, 172, 152),
		textStroke = Color3.fromRGB(14, 10, 12),
		healthFull = Color3.fromRGB(110, 200, 90),
		healthEmpty = Color3.fromRGB(200, 60, 55),
		danger = Color3.fromRGB(200, 60, 55),
		dangerText = Color3.fromRGB(255, 120, 110), -- small red text on a dark panel
		good = Color3.fromRGB(110, 200, 90),
		info = Color3.fromRGB(110, 200, 220),
		crosshair = Color3.fromRGB(255, 255, 255),
		hit = Color3.fromRGB(255, 200, 90),
		weakPoint = Color3.fromRGB(80, 240, 230), -- damage numbers on a boss weak point
		critical = Color3.fromRGB(255, 150, 40), -- damage numbers of a critical hit (Laser attachment)
		kill = Color3.fromRGB(230, 70, 60),
		coin = Color3.fromRGB(255, 200, 70),
		scrap = Color3.fromRGB(150, 158, 170), -- Schroot (Schrootexpeditie)
		wave = Color3.fromRGB(245, 140, 30), -- the wave diamond
		waveLight = Color3.fromRGB(255, 196, 74), -- light side of the lantern, glow, light beam
		boss = Color3.fromRGB(220, 60, 50),
		button = Color3.fromRGB(214, 170, 82),
		buttonText = Color3.fromRGB(30, 20, 12),
		buttonDisabled = Color3.fromRGB(60, 50, 50),
	},
	fonts = {
		title = Font.new(GRENZE_GOTISCH, Enum.FontWeight.Bold), -- headings, numbers, buttons
		body = Font.new(FONDAMENTO, Enum.FontWeight.Regular), -- normal text
	},
	strokes = {
		panel = 2, -- gold border around panels and menus
		row = 1, -- thin border around rows and cards
		button = 2,
	},
	-- The "Wachtpost" look: brass gauges, enamel plates and paper notes (shared/PostKit). The colours and
	-- fonts above are the old look, still used by the menus that are not converted yet.
	post = {
		colors = {
			enamel = Color3.fromRGB(30, 42, 66), -- plates
			enamelLight = Color3.fromRGB(56, 72, 104), -- empty bars, spent cartridges
			cream = Color3.fromRGB(240, 231, 208), -- text and rim on enamel
			creamMuted = Color3.fromRGB(186, 184, 178),
			paper = Color3.fromRGB(240, 231, 208),
			card = Color3.fromRGB(251, 246, 230), -- a card lying on the paper
			sea = Color3.fromRGB(186, 212, 208), -- the sea chart
			sand = Color3.fromRGB(222, 202, 150),
			grass = Color3.fromRGB(150, 178, 120),
			paperDark = Color3.fromRGB(202, 192, 164), -- empty ticks on a gauge, lines on paper
			note = Color3.fromRGB(255, 226, 130), -- yellow warning note, chosen row
			ink = Color3.fromRGB(30, 42, 66),
			inkMuted = Color3.fromRGB(104, 104, 104),
			brass = Color3.fromRGB(222, 176, 98),
			brassDark = Color3.fromRGB(124, 84, 34),
			red = Color3.fromRGB(192, 57, 46),
			green = Color3.fromRGB(62, 146, 84),
			blue = Color3.fromRGB(78, 128, 196),
			wood = Color3.fromRGB(110, 72, 42), -- clipboard
			plank = Color3.fromRGB(142, 98, 58), -- work surface of the smithy and the workbench
			metal = Color3.fromRGB(176, 182, 194), -- its clip
			shadow = Color3.fromRGB(8, 10, 18),
		},
		fonts = {
			typed = Font.new(SPECIAL_ELITE), -- titles and big numbers only
			body = Font.new(BUILDER_SANS, Enum.FontWeight.Bold), -- everything else
		},
		corner = 6,
		gaugeTicks = 27,
		gaugeSweep = 270, -- degrees from empty to full
		gaugeTime = 0.35, -- seconds the hand takes to turn
		cartridges = 15, -- at most this many on the weapon plate; a bigger magazine shares them
		plankHeight = 86, -- pixels, planks of a work surface
		stampTime = 0.22,
		swayAngle = 4, -- degrees a photo sways when it is hung up
	},
	menuMargin = 40, -- pixels kept free around a menu before it shrinks on small screens
	hudSize = Vector2.new(1280, 680), -- on smaller screens the match HUD shrinks (minimum hudMinScale)
	hudMinScale = 0.5,
	lowHealth = 0.5, -- health bars turn red below this fraction
	openTime = 0.18, -- seconds a menu takes to pop open
	openScale = 0.92, -- size a menu starts at when it opens
	flashTime = 0.45, -- seconds the gold flash lasts after buying or equipping
	barTime = 0.25, -- seconds a health bar takes to slide to its new value
}

return UiTheme
