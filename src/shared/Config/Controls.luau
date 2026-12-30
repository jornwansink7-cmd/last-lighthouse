--!strict
-- Playing with a controller (PlayStation, Xbox or one on a PC) or on a touch screen (`touch`). The keys of the keyboard stay in the
-- config of what they belong to; here is the button of the controller for the same thing.
-- Walking, looking and jumping come from Roblox itself, prompts are ButtonX (square).

local K = Enum.KeyCode

-- `at`: middle of the button from the middle of the jump button, `size`: across; both in jump buttons.
-- `icon`: which picture of UiImages.sprites.touchIcons.
export type TouchButton = { at: Vector2, size: number, icon: number, label: string? }

local Controls = {}

Controls.pad = {
	fire = K.ButtonR2,
	aim = K.ButtonL2,
	reload = K.ButtonX, -- not while a prompt shows: that uses the same button
	switch = K.ButtonY,
	use = K.ButtonX, -- prompts (only for texts)
	drop = K.ButtonB, -- Story: put down what you carry
	releaseLight = K.ButtonB, -- Defense: stop being the Light Keeper
	toggleLight = K.DPadUp,
	stopEndless = K.DPadDown,
	repair = K.DPadRight,
	shop = K.DPadRight,
	titles = K.DPadUp,
	skipGuide = K.DPadDown,
	sound = K.DPadLeft,
	back = K.ButtonB, -- closes a menu
	accept = K.ButtonA,
	left = K.DPadLeft, -- tuning the radio
	right = K.DPadRight,
}

-- Turning is this much slower while aiming with a controller (share of normal), so you can hit something.
Controls.aimTurn = 0.45
Controls.scopeTurn = 0.2

-- Close to an enemy turning is slower (touch screen and controller, not the mouse).
Controls.assist = {
	turn = 0.55, -- share of normal
	margin = 1.5, -- degrees around the enemy in which it helps
	range = 140, -- studs
	interval = 0.08, -- seconds between two looks
}

Controls.touch = {
	buttons = {
		Fire = { at = Vector2.new(-1.45, -0.6), size = 1.25, icon = 0 },
		Aim = { at = Vector2.new(-0.1, -1.3), size = 0.88, icon = 1 },
		Reload = { at = Vector2.new(-1.25, -1.75), size = 0.74, icon = 2 },
		Switch = { at = Vector2.new(-2.42, 0.05), size = 0.74, icon = 3 },
		Auto = { at = Vector2.new(-2.35, -1.4), size = 0.74, icon = 4 },
		Light = { at = Vector2.new(-1.45, -0.6), size = 1.25, icon = 5, label = "Licht aan of uit" },
		LetGo = { at = Vector2.new(-0.1, -1.4), size = 0.88, icon = 6, label = "Loslaten" },
		Drop = { at = Vector2.new(-1.45, -0.6), size = 1.25, icon = 6, label = "Neerleggen" },
	} :: { [string]: TouchButton },
	labelSize = 13,
	transparency = 0.3, -- of the buttons
	unit = 70, -- pixels: size of the jump button when it is not there
	maxUnit = 100, -- on a tablet it is 120
	jumpSpot = Vector2.new(60, 55), -- its middle from the corner, when it is not there
	look = Vector2.new(0.01745, 0.01152), -- radians per pixel, the same as next to the buttons (Roblox itself)
	autoInterval = 0.05, -- seconds between two looks whether there is an enemy under the crosshair
	autoHold = 0.15, -- seconds it keeps firing after that
	autoRange = 0.9, -- share of the range of the weapon
	-- The HUD of a match leaves the corners to the thumbs: these stand in the middle at the bottom.
	gauge = UDim2.new(0.5, -284, 1, -134),
	card = UDim2.new(0.5, 194, 1, -10),
	keeperHint = UDim2.new(0.5, 0, 1, -142), -- above the weapon plate, like the line about what you carry
	carry = UDim2.new(0.5, 0, 1, -184),
	coinsTop = 26,
	soundButton = UDim2.new(0, 24, 0, 74),
	soundSize = UDim2.fromOffset(124, 58),
	-- On the island the buttons stand in a row at the top left, large enough for a finger.
	lobbyButton = UDim2.fromOffset(150, 60),
	lobbyNoteTop = 78, -- under them: the note of the guide and the bar of a party
	lobbyToasts = UDim2.new(1, -24, 1, -190), -- above the jump button
	lobbyLeft = 24,
	lobbyTop = 8,
	lobbyStep = 162, -- from one button to the next
}

Controls.cursorCheck = 0.4 -- seconds: when the cursor of Roblox is not there by then, the buttons are selected one by one
Controls.closeGrace = 0.25 -- seconds after closing a menu in which its button does nothing else
Controls.tvScale = 1.25 -- menus and HUD on a TV at most this much larger: you sit further away

-- What Roblox calls a button -> what the player reads.
Controls.names = {
	ButtonCross = "kruisje", ButtonCircle = "rondje", ButtonSquare = "vierkant", ButtonTriangle = "driehoek",
	ButtonA = "A", ButtonB = "B", ButtonX = "X", ButtonY = "Y",
	ButtonR1 = "R1", ButtonL1 = "L1", ButtonR2 = "R2", ButtonL2 = "L2",
	ButtonRB = "RB", ButtonLB = "LB", ButtonRT = "RT", ButtonLT = "LT",
	DPadUp = "pijltje omhoog", DPadDown = "pijltje omlaag", DPadLeft = "pijltje links", DPadRight = "pijltje rechts",
} :: { [string]: string }

-- Texts about keys, what they become with a controller ({name} = that button of `pad`) and on a touch screen.
Controls.phrases = {
	{ "Klik om te schieten, R om te herladen, rechtermuisknop om te richten", "{fire} om te schieten, {reload} om te herladen, {aim} om te richten", "Houd de grote knop vast om te schieten; daarnaast staan richten en herladen" },
	{ "houd E ingedrukt", "houd {use} ingedrukt", "houd de knop ingedrukt" },
	{ "openen met E", "openen met {use}", "openen met de knop die verschijnt" },
	{ "trek het weg met E", "trek het weg met {use}", "trek het weg met de knop die verschijnt" },
	{ "Pak het op met E", "Pak het op met {use}", "Pak het op met de knop die verschijnt" },
	{ "Met G leg je", "Met {drop} leg je", "Met de knop rechts leg je" },
	{ "Klik als de", "Druk op {fire} als de", "Tik als de" },
	{ "klik dan meteen", "druk dan meteen op {fire}", "tik dan meteen" },
	{ "Draai met A en D", "Draai met {left} en {right}", "Draai met de knoppen" },
	{ "klik om over te slaan", "{accept} om over te slaan", "tik om over te slaan" },
	{ "Klik om verder te gaan", "Druk op {accept} om verder te gaan", "Tik om verder te gaan" },
} :: { { string } }

return Controls
