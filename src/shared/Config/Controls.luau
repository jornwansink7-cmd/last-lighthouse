--!strict
-- Playing with a controller (PlayStation, Xbox or one on a PC). The keys of the keyboard stay in the
-- config of what they belong to; here is the button of the controller for the same thing.
-- Walking, looking and jumping come from Roblox itself, prompts are ButtonX (square).

local K = Enum.KeyCode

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

-- Texts about keys, and what they become with a controller ({name} = that button of `pad`).
Controls.phrases = {
	{ "Klik om te schieten, R om te herladen, rechtermuisknop om te richten", "{fire} om te schieten, {reload} om te herladen, {aim} om te richten" },
	{ "houd E ingedrukt", "houd {use} ingedrukt" },
	{ "openen met E", "openen met {use}" },
	{ "trek het weg met E", "trek het weg met {use}" },
	{ "Pak het op met E", "Pak het op met {use}" },
	{ "Met G leg je", "Met {drop} leg je" },
	{ "Klik als de", "Druk op {fire} als de" },
	{ "klik dan meteen", "druk dan meteen op {fire}" },
	{ "Draai met A en D", "Draai met {left} en {right}" },
	{ "klik om over te slaan", "{accept} om over te slaan" },
	{ "Klik om verder te gaan", "Druk op {accept} om verder te gaan" },
} :: { { string } }

return Controls
