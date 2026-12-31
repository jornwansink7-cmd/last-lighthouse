--!strict
-- Story objectives: the steps of a stage (StoryStages `steps`) and the ten ways of searching.
-- Each step works on the folder Map.Search.<step id> of the stage's map (story/server/StoryObjectives
-- and story/server/Search/<Kind>). Steps run one after another; when the last one is done the stage's
-- clue is found and the boat can leave.
--
-- Kinds and what their folder holds (made by tools/generate_story_maps.py):
--   containers  Containers/<model>: Body (+ Lid or Door). `find` of them hold something, the rest are empty.
--   dig         Areas/<box>: the server hides `find` spots in them; your detector beeps faster near one.
--   debris      Debris/<part>: shoot it `hits` times or hold "Wegtrekken"; done when all are gone.
--   lock        Locks/<model>: Lock (+ Door). A timing game; a miss makes noise (`failEnemies`).
--   marks       Marks/<part> (seen only in your flashlight beam) and Reveal (shows when all are seen).
--   trail       Trails/<TrailN>/P1..Pn and End: one trail is picked; footprints lead to its End.
--   levers      Levers/<part with attribute Symbol> and Hint (shows the order, new every match).
--   code        Safe and CodeSpots/<part>: a random code is written on one spot; type it at the safe.
--   switches    Switches/<part>: hold each one for `hold` seconds.
--   fish        Spots/<part>: a reel-in game at the water.
--   dive        Deep/<box> (under water: breath runs out) and Items/<part> to pick up.
--   radio       Radio: turn the dial until the noise becomes a voice.
--   carry       Items/<part> and Goal (box): bring every item to the goal; carrying = no shooting.
--               (carry, dive and marks: parts with the same name are spots for one thing, one is picked per match)
--   signal      Places/<part>: the Transmitter (a marker part) moves to one of them; your receiver beeps
--               faster near it. A carry step with `goalAt` = this step's id has its goal there.
--   lanterns    Houses/<model>: Lock, Door, Hinge, Lamp and Glow: pick the lock and light the lantern, in
--               any order; every lantern thins the mist.
--   rescue      Cells/<model>: Spot (a survivor), Trail (footprints to it) and Lock + Door + Hinge or
--               Debris/<part>: free every survivor, in any order.
--   defend      Zone (box) and Spawns: stay in the zone for `duration` seconds while enemies come.
--   clear       defeat the group of encounter zone `zone` (Map.Zones).
-- Map.Gates.<step id>: parts that block a way until that step is done (then they fade).
-- Every step folder may have Spawns/<part>: the step's `enemies` come from there when it starts.

local StorySearch = {}

export type Step = {
	id: string, -- folder Map.Search.<id>
	kind: string, -- see above
	text: string, -- objective at the top; {n} and {total} become the progress
	startText: string?, -- story line when the step starts
	doneText: string?, -- story line when the step is done
	find: number?, -- containers/dig/fish: how many things to find (default 1)
	itemTexts: { string }?, -- what each found thing says (in order)
	emptyTexts: { string }?, -- containers: what an empty one says (random)
	hits: number?, -- debris: shots per piece; lock: good clicks needed; fish: bites to reel in
	hold: number?, -- switches: seconds to hold each one
	duration: number?, -- defend: seconds to stay in the zone
	interval: number?, -- defend: seconds between two groups
	enemies: { [string]: number }?, -- role id -> count, sent when the step starts (defend: per group)
	failEnemies: { [string]: number }?, -- lock/code/fish failure: the noise brings these
	coins: number?, -- coins for everyone when the step is done
	hint: string?, -- shown when the players are stuck (nil = StorySearch.kindHints)
	goalAt: string?, -- carry: the goal stands where this signal step found its transmitter
	zone: string?, -- clear: encounter zone in Map.Zones whose group must be defeated
	prisoners: { [string]: number }?, -- rescue: these enemies wait in every cell instead of a survivor
	replay: StepReplay?, -- what is different when everyone has saved the survivors before
}

export type StepReplay = {
	text: string?,
	startText: string?,
	doneText: string?,
	prisoners: { [string]: number }?,
}

StorySearch.kinds = {
	containers = "containers",
	dig = "dig",
	debris = "debris",
	lock = "lock",
	marks = "marks",
	trail = "trail",
	levers = "levers",
	code = "code",
	switches = "switches",
	fish = "fish",
	dive = "dive",
	radio = "radio",
	carry = "carry",
	defend = "defend",
	signal = "signal",
	lanterns = "lanterns",
	rescue = "rescue",
	clear = "clear",
}

-- Stuck: after this long without progress (or a defeated enemy) a hint shows, and again after that.
StorySearch.hintDelay = 120 -- seconds
StorySearch.hintPrefix = "Tip: "
StorySearch.boatHint = "De boot ligt waar je begon. Loop de weg terug."
StorySearch.kindHints = {
	containers = "Kijk in de gebouwen. Kasten, kisten en tonnen openen met E.",
	dig = "Loop rond: hoe sneller je detector piept, hoe dichterbij. Graven kan pas als je er bovenop staat.",
	debris = "Schiet op het puin, of ga ernaast staan en trek het weg met E.",
	lock = "Klik als de naald in het groene stuk staat. Mis je, dan maakt het slot lawaai.",
	marks = "Schijn langzaam langs de stenen bij het pad. De tekens lichten alleen op in je zaklamp.",
	trail = "Kijk naar de grond en loop de voetsporen achterna.",
	levers = "Zoek het bord met de volgorde. Klopt de volgorde niet, dan springen ze na de laatste hendel allemaal terug.",
	code = "De code staat ergens in de buurt opgeschreven.",
	switches = "Blijf bij de schakelaar staan en houd E ingedrukt tot het lampje groen is.",
	fish = "Wacht tot je beet hebt en klik dan meteen.",
	dive = "De spullen glimmen onder water. Let op je adem en kom op tijd boven.",
	radio = "Draai met A en D tot je een stem hoort, en houd de naald daar.",
	carry = "Pak het op met E en breng het naar de plek van je opdracht. Met G leg je het neer.",
	signal = "Loop rond en luister: hoe sneller de ontvanger piept, hoe dichterbij de zender.",
	lanterns = "Op drie eilandjes staat een lantaarnhuis. Breek het slot open en steek de lantaarn aan.",
	rescue = "Elk spoor loopt naar een cel. Breek het slot open of haal het puin weg.",
	defend = "Blijf dicht bij de plek van je opdracht. Als je weggaat, stopt de tijd.",
	clear = "Er zijn nog vijanden. Ga naar de plek van je opdracht en kijk goed rond.",
} :: { [string]: string }

-- What the story menu calls each way of searching ("" = not a way of searching).
StorySearch.kindNames = {
	containers = "kasten en kisten",
	dig = "graven met een detector",
	debris = "puin ruimen",
	lock = "sloten openbreken",
	marks = "tekens in je zaklamp",
	trail = "voetsporen",
	levers = "hendels",
	code = "een code",
	switches = "schakelaars",
	fish = "hengelen",
	dive = "duiken",
	radio = "een radio afstemmen",
	carry = "spullen dragen",
	signal = "een ontvanger volgen",
	lanterns = "lantaarns aansteken",
	rescue = "mensen bevrijden",
	defend = "standhouden",
	clear = "",
} :: { [string]: string }

StorySearch.promptDistance = 8 -- studs, most search prompts
StorySearch.spawnInterval = 0.4 -- seconds between two enemies of a step's group
StorySearch.spawnJitter = 4 -- studs around a spawn point
StorySearch.minigameSlack = 0.6 -- a minigame answer may come this much faster than possible (lag)
StorySearch.doneDelay = 1.2 -- seconds between a step being done and the next one starting

-- A: cupboards, chests and drawers.
StorySearch.containers = {
	openTime = 1, -- seconds to hold "Openen"
	lidAngle = 105, -- degrees a lid or door swings open
	swingTime = 0.5,
	emptyText = "Leeg.",
	-- Prompt label per name start of a container model (Cupboard2 -> "Kast").
	labels = { Cupboard = "Kast", Chest = "Kist", Drawer = "Ladekast", Crate = "Krat", Barrel = "Ton", Locker = "Kluisje" } :: { [string]: string },
	defaultLabel = "Kast",
}

-- B: the metal detector and digging.
StorySearch.dig = {
	digTime = 2.5, -- seconds to hold "Graven"
	promptDistance = 5, -- you only see the prompt right on top of the spot
	range = 45, -- studs: further away the detector is quiet
	slowBeep = 1.4, -- seconds between beeps at the edge of the range
	fastBeep = 0.12, -- seconds between beeps on top of a spot
	moundColor = Color3.fromRGB(110, 85, 60),
}

-- B without digging: a receiver that beeps faster near a transmitter.
StorySearch.signal = {
	range = 170, -- studs: further away the receiver is quiet
	slowBeep = 1.6, -- seconds between beeps at the edge of the range
	fastBeep = 0.12,
	searchTime = 1.5,
	color = Color3.fromRGB(255, 70, 60),
}

-- Lantern houses in the mist (stage 14).
StorySearch.lanterns = {
	lightTime = 1.5, -- seconds to hold "Aansteken"
	mistFactor = 0.72, -- each burning lantern leaves this share of the mist
	mistTime = 3, -- seconds the mist takes to thin
	range = 55, -- studs of light round the lantern
	brightness = 2,
	color = Color3.fromRGB(255, 215, 140),
}

-- Freeing the survivors (stage 15).
StorySearch.rescue = {
	freeTime = 1.5, -- seconds to hold "Bevrijden"
	prisonerGap = 3, -- studs between two enemies in a cell
}

-- C: debris that blocks a way.
StorySearch.debris = {
	hits = 4, -- shots per piece when the step does not say
	pullTime = 2.5, -- seconds to hold "Wegtrekken" instead
	fallTime = 0.8, -- seconds a broken piece takes to fade
}

-- D: picking a lock: a needle sweeps over a bar; click while it is in the green part.
StorySearch.lock = {
	hits = 3, -- good clicks needed
	sweepTime = 1.1, -- seconds for the needle to go across once
	zone = 0.16, -- width of the green part (share of the bar)
	shrink = 0.025, -- the green part gets this much smaller after each good click
	edge = 0.02, -- share of the bar beside the green that still counts (the pick is that thick)
	grace = 0.09, -- seconds after leaving the green that a press still counts
	minTime = 0.3, -- seconds per good click at least (checked on the server)
	failText = "Krak! Het slot maakt lawaai...",
}

-- E: marks seen only in the flashlight beam.
StorySearch.marks = {
	range = 45, -- studs
	angle = 22, -- degrees from the middle of the beam
	color = Color3.fromRGB(150, 255, 210),
	eyeDistance = 15, -- the camera must be this close to the player
	resend = 2, -- seconds before the client reports the same mark again
	seenText = "Een teken! ({n}/{total})",
	revealText = "Alle tekens wijzen naar dezelfde plek...",
	takeTime = 1.5,
}

-- F: footprints.
StorySearch.trail = {
	spacing = 3, -- studs between two prints
	side = 0.7, -- studs left and right of the line
	size = Vector3.new(0.9, 0.24, 1.5), -- thicker than the loose boards of a boardwalk
	color = Color3.fromRGB(70, 55, 45),
	searchTime = 2,
}

-- G: puzzles.
StorySearch.levers = {
	pullTime = 0.6,
	angle = 50, -- degrees a pulled lever tilts
	checkTime = 0.6, -- seconds after the last lever before a wrong order springs back
	wrongText = "Verkeerde volgorde! Alle hendels springen terug.",
	hintTitle = "Volgorde:",
}
StorySearch.code = {
	digits = 4,
	minTime = 2, -- seconds the keypad must have been open
	wrongText = "Verkeerde code! Het alarm gaat af...",
	noteTitle = "Code:",
}
StorySearch.switches = {
	hold = 5, -- seconds to hold a switch when the step does not say
	onColor = Color3.fromRGB(110, 255, 120),
	offColor = Color3.fromRGB(255, 80, 60),
}

-- H: fishing and diving.
StorySearch.fish = {
	hits = 3, -- bites to reel in
	waitMin = 1.5, -- seconds until a bite
	waitMax = 4,
	window = 0.9, -- seconds to click after a bite
	minTime = 1.4, -- seconds per bite at least (checked on the server)
	failText = "De lijn breekt en er spat iets op...",
}
StorySearch.dive = {
	breathTime = 20, -- seconds of air under water
	refill = 3, -- times faster the air comes back above water
	damage = 8, -- per second without air
	takeTime = 1,
	takeDistance = 8,
	promptHeight = 1.8, -- studs above the thing: the prompt hangs over it
}

-- I: tuning a radio.
StorySearch.radio = {
	tolerance = 4, -- the voice comes through within this many steps of the right frequency (0-100)
	holdTime = 2.5, -- seconds to keep it there
	speed = 30, -- steps per second while you hold A/D or an arrow
	useTime = 0.5,
}

-- J: carrying.
StorySearch.carry = {
	pickTime = 1,
	aggro = 0.5, -- enemies see a carrier as this much closer (they go for them)
	holdOffset = CFrame.new(0, -0.9, -2.4), -- from the root part: the item in front of you, low enough to look over it
	speed = 0.85, -- walk speed while carrying (share of normal)
	dropKey = Enum.KeyCode.G,
	dropText = "Je laat het vallen",
	missingText = "Je mist nog: %s.", -- after bringing one: what is still out there
	glow = { color = Color3.fromRGB(255, 214, 140), range = 14, brightness = 1.2 }, -- light on every item, so it can be found in the dark
}

-- Defend: stay in the zone.
StorySearch.defend = {
	duration = 40,
	interval = 12,
}

-- Studio test map with every way of searching (Studio.storySearchTest).
StorySearch.testMap = "SearchTest"

return StorySearch
