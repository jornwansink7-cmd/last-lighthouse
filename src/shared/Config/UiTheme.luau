--!strict
-- Shared UI style: colours, letters and times of the "Wachtpost" look (built by shared/PostKit).
-- UiKit applies the borders and hover effects.

local SPECIAL_ELITE = "rbxasset://fonts/families/SpecialElite.json"
local BUILDER_SANS = "rbxasset://fonts/families/BuilderSans.json"

local UiTheme = {
	colors = {
		-- Signals: messages, damage numbers, the crosshair, coins and Schroot. The rest is in `post`.
		textMuted = Color3.fromRGB(184, 172, 152),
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
	},
	-- The "Wachtpost" look: brass gauges, enamel plates and paper notes (shared/PostKit).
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
			gold = Color3.fromRGB(246, 190, 74), -- the main button and the chosen thing in a menu that looks like a place
			goldText = Color3.fromRGB(255, 233, 176), -- letters on a dark wall
			night = Color3.fromRGB(28, 20, 32), -- dark panel in a gold rim
			nook = Color3.fromRGB(72, 50, 36), -- a place on a dark shelf, and the chosen one
			nookChosen = Color3.fromRGB(152, 80, 34),
			nookRim = Color3.fromRGB(138, 99, 56),
		},
		fonts = {
			typed = Font.new(SPECIAL_ELITE), -- titles and big numbers only
			body = Font.new(BUILDER_SANS, Enum.FontWeight.Bold), -- everything else
		},
		corner = 6,
		sceneSize = Vector2.new(1240, 700), -- menus that look like a place (shared/SceneKit)
		listGap = 11, -- pixels between the cards of a list
		gaugeTicks = 27,
		gaugeSweep = 270, -- degrees from empty to full
		gaugeTime = 0.35, -- seconds the hand takes to turn
		cartridges = 15, -- at most this many on the weapon plate; a bigger magazine shares them
		stampTime = 0.22,
		chartFade = 0.35, -- seconds the sea chart takes to fade into the next theme
		swayAngle = 4, -- degrees a photo sways when it is hung up
	},
	menuMargin = 20, -- pixels kept free around a menu before it shrinks on small screens
	hudSize = Vector2.new(1280, 680), -- on smaller screens the match HUD shrinks (minimum hudMinScale)
	hudMinScale = 0.5,
	-- On a phone a menu is as wide as the screen instead of fitting whole: at most `phoneGrow` times larger than that, and you slide it up and down.
	phoneBelow = 0.7, -- only menus that would shrink further than this
	phoneGrow = 1.5,
	phoneMargin = 22, -- pixels of the menu kept free left and right then
	touchHudMinScale = 0.57, -- instead of hudMinScale on a phone or tablet
	smallScreen = { below = 0.8, grow = 1.35, upTo = 20 }, -- shrunk further than `below`: texts up to size `upTo` grow, at most `grow` times and only where they fit
	lowHealth = 0.5, -- health bars turn red below this fraction
	openTime = 0.18, -- seconds a menu takes to pop open
	openScale = 0.92, -- size a menu starts at when it opens
	flashTime = 0.45, -- seconds the gold flash lasts after buying or equipping
	barTime = 0.25, -- seconds a health bar takes to slide to its new value
}

return UiTheme
