--!strict
-- How much the game draws. "Full" is everything; "Light" leaves out what a weak phone or computer
-- cannot keep up with. "Auto" starts full and switches to light by itself when the game stutters.

local Graphics = {
	modes = { "Auto", "Full", "Light" }, -- order of the buttons in the menu
	defaultMode = "Auto",
	names = { Auto = "Automatisch", Full = "Mooi", Light = "Licht" } :: { [string]: string },
	notes = {
		Auto = "Automatisch: het spel kiest zelf. Nu: %s.",
		Full = "Mooi: alles aan. Voor een snel apparaat.",
		Light = "Licht: geen schaduw, minder vonken en golven. Loopt soepeler.",
	} :: { [string]: string },

	-- Auto: light after `slowWindows` measurements in a row below `slowFps`
	settle = 12, -- seconds after loading before it measures
	window = 5, -- seconds per measurement
	slowWindows = 3,
	slowFps = 40, -- frames per second

	-- What light means
	particles = 0.4, -- part of the particles per second
	blasts = 0.5, -- part of the pieces of an explosion
	farEnemies = 45, -- studs: enemies further away move their limbs only once per `farFrames` frames
	farFrames = 3,
	-- Small models of the map (trees, fences, crates) disappear in the distance
	farFolders = { VoxelModels = true, IslandNature = true } :: { [string]: boolean }, -- names of the folders they are in
	farSize = 16, -- studs: only what is smaller than this
	farDistance = 90, -- studs from the camera
	farChecks = 10, -- one round over all of them takes this many steps ...
	farStep = 0.1, -- ... of this many seconds
	hide = { Crag = true } :: { [string]: boolean }, -- names of parts that are only decoration
}

return Graphics
