--!strict
-- Small things built from blocks in the game itself: what you carry, find, pull or break in
-- Story. A part of the map with a StringValue "Blocks" in it gets the model of that name on every client
-- (story/client/BlockModelsController); the part itself stays for prompts, shots and collisions. With `mesh` the
-- voxel model of set StoryMapG or StoryMapH takes the place of the blocks (none: of the part itself) once it is
-- imported and loaded.

export type Block = {
	at: Vector3, -- from the middle of the part, in studs (relative: in shares of the part's size)
	size: Vector3,
	color: Color3?, -- nil: the colour of the part, times `shade`; it glows while the part is Neon
	shade: number?,
	glow: boolean?,
}
export type Mesh = {
	id: string, -- in Config/StoryMeshParts; a part of it named Tint* takes the colour of the part (`tints`)
	bottom: number, -- studs from the middle of the part down to the foot of the model
	fit: Vector3?, -- the size of the part it was drawn for: it grows along with other sizes
	shade: number?, -- times the colour of the part, for all its Tint parts
}
export type BlockModel = {
	mesh: Mesh?,
	relative: boolean?, -- the model grows with the part (planks and stones of all sizes)
	drift: number?, -- the blocks float up and down this many studs (a cloud)
	whole: boolean?, -- drift: all blocks together (a float) instead of each by itself
	keep: boolean?, -- the part stays visible (a note with its text): the blocks are only a frame
	blocks: { Block },
}

local rgb = Color3.fromRGB
local STEEL, DARK, BRASS, WOOD, WOOD_DARK = rgb(168, 176, 186), rgb(58, 62, 74), rgb(196, 152, 70), rgb(146, 98, 60), rgb(104, 68, 44)
local RED, WARM, GREEN = rgb(196, 58, 48), rgb(255, 205, 110), rgb(120, 255, 150)
local PAPER, PAPER_DARK, INK = rgb(238, 226, 192), rgb(206, 186, 142), rgb(70, 60, 70)
local CANVAS, CANVAS_DARK, EARTH = rgb(150, 112, 66), rgb(108, 78, 48), rgb(98, 74, 52)

local function block(x: number, y: number, z: number, sx: number, sy: number, sz: number, color: Color3, glow: boolean?): Block
	return { at = Vector3.new(x, y, z), size = Vector3.new(sx, sy, sz), color = color, glow = glow }
end

-- In the colour of the part.
local function tint(x: number, y: number, z: number, sx: number, sy: number, sz: number, shade: number): Block
	return { at = Vector3.new(x, y, z), size = Vector3.new(sx, sy, sz), shade = shade }
end

local BlockModels: { [string]: BlockModel } = {
	-- A mast on a foot with cross bars that get shorter, a small dish and a red light. (part 0.5 x 2.4 x 0.5)
	Antenne = { mesh = { id = "ItemAntenna", bottom = 1.2 }, blocks = {
		block(0, -1.1, 0, 1.6, 0.2, 1.6, DARK),
		block(0, -0.9, 0, 0.8, 0.2, 0.8, STEEL),
		block(0, 0.2, 0, 0.2, 2.2, 0.2, STEEL),
		block(0, -0.1, 0, 2, 0.2, 0.2, STEEL),
		block(0, 0.5, 0, 1.6, 0.2, 0.2, STEEL),
		block(0, 1, 0, 1.2, 0.2, 0.2, STEEL),
		block(-0.9, -0.1, 0, 0.2, 0.4, 0.4, BRASS),
		block(0.9, -0.1, 0, 0.2, 0.4, 0.4, BRASS),
		block(0, -0.45, -0.3, 1, 0.6, 0.2, DARK),
		block(0, -0.45, -0.45, 0.6, 0.4, 0.2, BRASS),
		block(0, -0.45, -0.65, 0.2, 0.2, 0.3, STEEL),
		block(0, 1.45, 0, 0.4, 0.3, 0.4, RED, true),
	} },
	-- A battery with two poles, a handle and a charge light. (part 1.6 x 1.2 x 1.2)
	Accu = { mesh = { id = "ItemBattery", bottom = 0.6, fit = Vector3.new(1.6, 1.2, 1.2) }, blocks = {
		block(0, -0.1, 0, 1.6, 1, 1.2, DARK),
		block(0, 0.45, 0, 1.4, 0.1, 1, STEEL),
		block(0, -0.2, 0, 1.7, 0.2, 1.3, rgb(205, 165, 55)),
		block(-0.5, 0.6, 0, 0.3, 0.3, 0.3, RED),
		block(0.5, 0.6, 0, 0.3, 0.3, 0.3, STEEL),
		block(0, 0.75, -0.3, 1, 0.15, 0.2, WOOD_DARK),
		block(-0.4, 0.6, -0.3, 0.2, 0.3, 0.2, WOOD_DARK),
		block(0.4, 0.6, -0.3, 0.2, 0.3, 0.2, WOOD_DARK),
		block(-0.4, 0.15, -0.62, 0.2, 0.2, 0.1, GREEN, true),
		block(-0.1, 0.15, -0.62, 0.2, 0.2, 0.1, GREEN, true),
		block(0.2, 0.15, -0.62, 0.2, 0.2, 0.1, DARK:Lerp(GREEN, 0.3)),
	} },
	-- A wooden box with a round cone and a brass edge. (part 1.4 x 1.4 x 1)
	Luidspreker = { mesh = { id = "ItemSpeaker", bottom = 0.75 }, blocks = {
		block(0, 0, 0.05, 1.4, 1.4, 0.9, WOOD),
		block(0, 0.65, 0.05, 1.5, 0.15, 1, WOOD_DARK),
		block(0, -0.65, 0.05, 1.5, 0.15, 1, WOOD_DARK),
		block(0, 0, -0.42, 1, 0.6, 0.1, BRASS),
		block(0, 0, -0.42, 0.6, 1, 0.1, BRASS),
		block(0, 0, -0.48, 0.8, 0.4, 0.1, DARK),
		block(0, 0, -0.48, 0.4, 0.8, 0.1, DARK),
		block(0, 0, -0.54, 0.3, 0.3, 0.1, STEEL),
		block(0.5, 0.45, -0.44, 0.15, 0.15, 0.1, WARM, true),
		block(0, 0.8, 0.05, 0.7, 0.15, 0.2, BRASS),
	} },
	-- A page of the logbook: torn edge, lines of ink, a red seal. (part 1.4 x 0.3 x 1)
	Page = { mesh = { id = "ItemPage", bottom = 0.05 }, blocks = {
		block(0, 0, 0, 1.4, 0.1, 1, PAPER),
		block(-0.75, 0, -0.2, 0.1, 0.1, 0.5, PAPER_DARK),
		block(0.75, 0, 0.15, 0.1, 0.1, 0.5, PAPER_DARK),
		block(0.1, 0.06, -0.3, 0.9, 0.06, 0.08, INK),
		block(0, 0.06, -0.1, 1.1, 0.06, 0.08, INK),
		block(-0.15, 0.06, 0.1, 0.8, 0.06, 0.08, INK),
		block(-0.3, 0.06, 0.3, 0.5, 0.06, 0.08, INK),
		block(0.45, 0.08, 0.28, 0.25, 0.1, 0.25, RED),
	} },
	-- A lost pack with a rolled blanket. (part about 1.8 x 1.2 x 1.3)
	Backpack = { mesh = { id = "ItemBackpack", bottom = 0.65 }, blocks = {
		block(0, -0.05, 0, 1.4, 1.2, 0.9, CANVAS),
		block(0, 0.5, -0.1, 1.5, 0.35, 1, CANVAS_DARK),
		block(0, -0.2, -0.55, 0.9, 0.6, 0.3, CANVAS_DARK),
		block(0, -0.05, -0.72, 0.2, 0.2, 0.1, BRASS),
		block(-0.8, -0.2, 0, 0.3, 0.6, 0.6, CANVAS_DARK),
		block(0.8, -0.2, 0, 0.3, 0.6, 0.6, CANVAS_DARK),
		block(0, 0.85, 0, 1.8, 0.4, 0.5, rgb(170, 62, 50)),
		block(-0.5, 0.86, 0, 0.15, 0.45, 0.55, WOOD_DARK),
		block(0.5, 0.86, 0, 0.15, 0.45, 0.55, WOOD_DARK),
	} },
	-- The key of the captain. (part 1.2 x 0.4 x 0.6)
	Key = { mesh = { id = "ItemKey", bottom = 0.1 }, blocks = {
		block(-0.55, 0, -0.2, 0.5, 0.15, 0.15, BRASS),
		block(-0.55, 0, 0.2, 0.5, 0.15, 0.15, BRASS),
		block(-0.8, 0, 0, 0.15, 0.15, 0.4, BRASS),
		block(-0.3, 0, 0, 0.15, 0.15, 0.4, BRASS),
		block(0.25, 0, 0, 1, 0.15, 0.15, BRASS),
		block(0.45, 0, 0.18, 0.12, 0.15, 0.25, BRASS),
		block(0.7, 0, 0.22, 0.12, 0.15, 0.35, BRASS),
	} },
	-- A lever with a grip. (part 0.5 x 3.4 x 0.5)
	Lever = { mesh = { id = "ItemLever", bottom = 1.7 }, blocks = {
		block(0, -0.4, 0, 0.35, 2.6, 0.35, STEEL),
		block(0, -1.5, 0, 0.7, 0.4, 0.7, DARK),
		block(0, 0.9, 0, 0.5, 0.2, 0.5, BRASS),
		block(0, 1.35, 0, 0.6, 0.7, 0.6, RED),
		block(0, 1.75, 0, 0.4, 0.15, 0.4, rgb(230, 92, 74)),
	} },
	-- A padlock. (part 0.8 x 1 x 0.6)
	Padlock = { mesh = { id = "ItemPadlock", bottom = 0.6, fit = Vector3.new(0.8, 1, 0.6) }, blocks = {
		block(0, -0.2, 0, 0.9, 0.8, 0.45, BRASS),
		block(0, -0.2, 0.2, 0.7, 0.6, 0.15, rgb(226, 186, 96)),
		block(-0.3, 0.4, 0, 0.15, 0.5, 0.15, STEEL),
		block(0.3, 0.4, 0, 0.15, 0.5, 0.15, STEEL),
		block(0, 0.65, 0, 0.75, 0.15, 0.15, STEEL),
		block(0, -0.15, 0.28, 0.15, 0.2, 0.08, INK),
		block(0, -0.3, 0.28, 0.08, 0.2, 0.08, INK),
	} },
	-- A footprint (the toe points along -Z); until the model is there you see the part itself. (part 0.9 x 0.24 x 1.5)
	PrintLeft = { mesh = { id = "PrintLeft", bottom = 0.11 }, blocks = {} },
	PrintRight = { mesh = { id = "PrintRight", bottom = 0.11 }, blocks = {} },
	-- The float of a fishing spot, on the waves. (part 1 x 1 x 1, half a stud above the water)
	Bobber = { drift = 0.12, whole = true, mesh = { id = "Bobber", bottom = 1.1 }, blocks = {
		block(0, -0.7, 0, 0.7, 0.4, 0.7, rgb(236, 234, 228)),
		block(0, -0.3, 0, 0.9, 0.5, 0.9, RED),
		block(0, 0.05, 0, 0.6, 0.3, 0.6, RED),
		block(0, 0.4, 0, 0.2, 0.5, 0.2, rgb(236, 234, 228)),
		block(0, 0.75, 0, 0.2, 0.2, 0.2, WARM, true),
	} },
	-- Earth beside a hole you dug, with a spade in it. (part 3 x 0.6 x 3)
	Mound = { mesh = { id = "BlockMound", bottom = 0.3, fit = Vector3.new(3, 0.6, 3) }, blocks = {
		block(0, -0.25, 0, 2, 0.2, 2, rgb(50, 38, 30)),
		block(-1.2, 0, 0, 0.8, 0.6, 2.4, EARTH),
		block(1.2, -0.05, 0.2, 0.8, 0.5, 2, rgb(116, 88, 60)),
		block(0, 0, 1.2, 1.8, 0.6, 0.8, EARTH),
		block(0.2, -0.05, -1.2, 1.6, 0.4, 0.7, rgb(116, 88, 60)),
		block(-1.2, 0.45, 0.4, 0.6, 0.4, 1, rgb(116, 88, 60)),
		block(1.2, 0.35, 0.8, 0.5, 0.4, 0.6, EARTH),
		block(1.2, 1.4, 0, 0.2, 2, 0.2, WOOD),
		block(1.2, 2.4, 0, 0.7, 0.2, 0.2, WOOD_DARK),
		block(1.2, 0.4, 0, 0.6, 0.6, 0.15, STEEL),
	} },
	-- A nailed plank with broken ends (any size, long side X).
	Plank = { relative = true, mesh = { id = "BlockPlank", bottom = 0.45, fit = Vector3.new(5.6, 0.9, 0.5) }, blocks = {
		tint(0, 0, 0, 0.9, 1, 0.7, 1),
		tint(-0.47, 0.18, 0, 0.1, 0.6, 0.6, 0.85),
		tint(0.48, -0.15, 0, 0.12, 0.6, 0.6, 1.12),
		tint(0.05, 0.28, 0, 0.7, 0.1, 0.85, 0.8),
		tint(-0.1, -0.2, 0, 0.55, 0.1, 0.85, 0.8),
		{ at = Vector3.new(-0.38, 0, 0), size = Vector3.new(0.04, 0.22, 1), color = STEEL },
		{ at = Vector3.new(0.38, 0, 0), size = Vector3.new(0.04, 0.22, 1), color = STEEL },
	} },
	-- The same, long side Z.
	PlankZ = { relative = true, mesh = { id = "BlockPlankZ", bottom = 1.5, fit = Vector3.new(0.8, 3, 13) }, blocks = {
		tint(0, 0, 0, 0.7, 1, 0.94, 1),
		tint(0, 0.18, -0.48, 0.6, 0.6, 0.08, 0.85),
		tint(0, -0.15, 0.49, 0.6, 0.6, 0.1, 1.12),
		tint(0, 0.28, 0.05, 0.9, 0.1, 0.7, 0.8),
		tint(0, -0.2, -0.1, 0.9, 0.1, 0.55, 0.8),
		{ at = Vector3.new(0, 0, -0.42), size = Vector3.new(1, 0.14, 0.03), color = STEEL },
		{ at = Vector3.new(0, 0, 0.42), size = Vector3.new(1, 0.14, 0.03), color = STEEL },
	} },
	-- A boulder of a cave-in (any size).
	Stone = { relative = true, mesh = { id = "BlockStone", bottom = 1.5, fit = Vector3.new(3, 3, 3) }, blocks = {
		tint(0, 0, 0, 0.84, 0.84, 0.84, 1),
		tint(-0.12, 0.1, 0, 0.72, 0.6, 1.02, 0.9),
		tint(0.1, -0.12, 0, 1.04, 0.6, 0.66, 1.1),
		tint(0.08, 0, 0.1, 0.6, 1.02, 0.6, 1.16),
		tint(-0.34, -0.3, 0.32, 0.36, 0.36, 0.36, 0.8),
		tint(0.32, 0.3, -0.32, 0.36, 0.34, 0.36, 0.86),
	} },
	-- A loose block of a cracked wall (any size, front and back on Z).
	WallStone = { relative = true, mesh = { id = "BlockWallStone", bottom = 1.2, fit = Vector3.new(3.9, 2.4, 1.6) }, blocks = {
		tint(0, 0, 0, 0.98, 0.98, 0.8, 0.72),
		tint(-0.26, 0.22, 0, 0.44, 0.48, 1.02, 1),
		tint(0.24, 0.26, 0, 0.46, 0.4, 1.1, 1.1),
		tint(-0.14, -0.26, 0, 0.66, 0.4, 1.08, 1.06),
		tint(0.36, -0.22, 0, 0.24, 0.46, 0.96, 0.92),
	} },
	-- A wooden door: boards with iron bands (any size, front on Z).
	Door = { relative = true, mesh = { id = "BlockDoor", bottom = 3.7, fit = Vector3.new(5, 7.4, 0.6), shade = 1.6 }, blocks = {
		tint(-0.375, 0, 0, 0.23, 1, 0.8, 1.5),
		tint(-0.125, 0, 0, 0.23, 0.98, 0.95, 1.8),
		tint(0.125, 0, 0, 0.23, 1, 0.8, 1.6),
		tint(0.375, 0, 0, 0.23, 0.98, 0.95, 1.9),
		tint(0, 0, 0, 0.98, 0.96, 0.5, 0.7),
		{ at = Vector3.new(0, 0.32, 0), size = Vector3.new(1, 0.07, 1.4), color = DARK },
		{ at = Vector3.new(0, -0.32, 0), size = Vector3.new(1, 0.07, 1.4), color = DARK },
	} },
	-- The door of the ghost ship: the same with a light behind it (any size, front on Z).
	ShipDoor = { relative = true, mesh = { id = "BlockShipDoor", bottom = 3.7, fit = Vector3.new(5, 7.4, 0.6) }, blocks = {
		tint(-0.375, 0, 0, 0.23, 1, 0.8, 1.5),
		tint(-0.125, 0, 0, 0.23, 0.98, 0.95, 1.8),
		tint(0.125, 0, 0, 0.23, 1, 0.8, 1.6),
		tint(0.375, 0, 0, 0.23, 0.98, 0.95, 1.9),
		tint(0, 0, 0, 0.98, 0.96, 0.5, 0.7),
		{ at = Vector3.new(0, 0.32, 0), size = Vector3.new(1, 0.07, 1.4), color = DARK },
		{ at = Vector3.new(0, -0.32, 0), size = Vector3.new(1, 0.07, 1.4), color = DARK },
		{ at = Vector3.new(0, 0.2, 0), size = Vector3.new(0.3, 0.05, 1.3), color = GREEN, glow = true },
	} },
	-- A wooden frame round a board with text (the text is on -Z).
	Frame = { relative = true, keep = true, mesh = { id = "BlockFrame", bottom = 2.3, fit = Vector3.new(7, 3.6, 0.4) }, blocks = {
		{ at = Vector3.new(0, 0.54, 0), size = Vector3.new(1.12, 0.1, 1.6), color = WOOD_DARK },
		{ at = Vector3.new(0, -0.54, 0), size = Vector3.new(1.12, 0.1, 1.6), color = WOOD_DARK },
		{ at = Vector3.new(-0.53, 0, 0), size = Vector3.new(0.06, 1, 1.5), color = WOOD },
		{ at = Vector3.new(0.53, 0, 0), size = Vector3.new(0.06, 1, 1.5), color = WOOD },
	} },
	-- A note nailed to the wall: only a nail and a torn corner.
	Note = { relative = true, keep = true, mesh = { id = "BlockNote", bottom = 1, fit = Vector3.new(2.4, 1.8, 0.2) }, blocks = {
		{ at = Vector3.new(0, 0.44, -0.5), size = Vector3.new(0.07, 0.09, 0.8), color = RED },
		{ at = Vector3.new(0.52, -0.3, 0), size = Vector3.new(0.05, 0.3, 0.9), color = PAPER_DARK },
		{ at = Vector3.new(-0.3, -0.54, 0), size = Vector3.new(0.35, 0.08, 0.9), color = PAPER_DARK },
	} },
	-- A cloud of spores: open blocks that float (any size, the part is as see-through as the cloud).
	Cloud = { relative = true, drift = 0.5, mesh = { id = "BlockCloud", bottom = 1.75, fit = Vector3.new(7, 3.5, 7) }, blocks = {
		tint(0, 0, 0, 0.5, 0.45, 0.5, 1),
		tint(-0.36, -0.12, 0.1, 0.2, 0.34, 0.4, 0.9),
		tint(0.36, 0.08, -0.08, 0.2, 0.3, 0.42, 1.08),
		tint(0.06, -0.08, 0.36, 0.42, 0.34, 0.2, 0.94),
		tint(-0.08, 0.02, -0.36, 0.36, 0.28, 0.2, 1.05),
		tint(0.05, 0.34, 0.04, 0.3, 0.2, 0.32, 1.15),
		tint(0.42, 0.42, 0.36, 0.1, 0.1, 0.1, 1.25),
		tint(-0.42, 0.36, -0.34, 0.12, 0.12, 0.12, 1.25),
	} },
	-- A sign that only your flashlight shows (front on Z, 2 x 2).
	Mark = { relative = true, mesh = { id = "BlockMark", bottom = 1, fit = Vector3.new(2, 2, 0.2) }, blocks = {
		tint(0, 0, 0, 0.14, 0.94, 1, 1),
		tint(-0.22, 0.28, 0, 0.3, 0.14, 1, 1),
		tint(-0.36, 0.12, 0, 0.14, 0.2, 1, 1),
		tint(0.22, -0.02, 0, 0.3, 0.14, 1, 1),
		tint(0.36, -0.18, 0, 0.14, 0.2, 1, 1),
		tint(-0.2, -0.4, 0, 0.26, 0.14, 1, 1),
	} },
	-- A switch on a wall or a box; the handle shows its colour (front on Z).
	Switch = { relative = true, mesh = { id = "ItemSwitch", bottom = 0.8, fit = Vector3.new(1, 1.4, 0.4) }, blocks = {
		{ at = Vector3.new(0, 0, -0.2), size = Vector3.new(1.2, 1.1, 0.6), color = DARK },
		{ at = Vector3.new(0, 0.5, 0), size = Vector3.new(1, 0.1, 0.9), color = BRASS },
		{ at = Vector3.new(0, -0.5, 0), size = Vector3.new(1, 0.1, 0.9), color = BRASS },
		tint(0, 0, 0.2, 0.5, 0.7, 0.6, 1),
		tint(0, 0.2, 0.7, 0.36, 0.3, 0.6, 1.1),
	} },
	-- A roll of paper with a red ribbon. (part 0.9 x 0.9 x 2.4)
	Scroll = { mesh = { id = "ItemScroll", bottom = 0.4 }, blocks = {
		block(0, 0, 0, 0.7, 0.5, 2.2, PAPER),
		block(0, 0, 0, 0.5, 0.7, 2.2, PAPER_DARK),
		block(0, 0, 0, 0.8, 0.8, 0.35, RED),
		block(0, 0, 1.15, 0.4, 0.4, 0.15, WOOD_DARK),
		block(0, 0, -1.15, 0.4, 0.4, 0.15, WOOD_DARK),
	} },
	-- A brass spyglass. (part 0.9 x 0.9 x 3)
	Spyglass = { mesh = { id = "ItemSpyglass", bottom = 0.5 }, blocks = {
		block(0, 0, -0.9, 0.9, 0.9, 1.2, WOOD),
		block(0, 0, 0.1, 0.7, 0.7, 1, BRASS),
		block(0, 0, 1, 0.5, 0.5, 0.9, rgb(226, 186, 96)),
		block(0, 0, -1.5, 1.05, 1.05, 0.2, BRASS),
		block(0, 0, -0.35, 0.95, 0.95, 0.15, BRASS),
		block(0, 0, 0.6, 0.75, 0.75, 0.15, DARK),
		block(0, 0, 1.5, 0.6, 0.6, 0.15, DARK),
		block(0, 0, -1.6, 0.7, 0.7, 0.05, rgb(150, 210, 230)),
	} },
	-- The stand with the wick in a lantern house. (part 1.4 x 2.6 x 1.4)
	Brazier = { mesh = { id = "ItemBrazier", bottom = 1.3 }, blocks = {
		block(0, -1.15, 0, 1.5, 0.3, 1.5, DARK),
		block(0, -0.3, 0, 0.6, 1.5, 0.6, WOOD),
		block(0, 0.55, 0, 1.2, 0.3, 1.2, BRASS),
		block(0, 0.85, 0.5, 1.2, 0.4, 0.2, BRASS),
		block(0, 0.85, -0.5, 1.2, 0.4, 0.2, BRASS),
		block(0.5, 0.85, 0, 0.2, 0.4, 0.8, BRASS),
		block(-0.5, 0.85, 0, 0.2, 0.4, 0.8, BRASS),
		block(0, 0.95, 0, 0.3, 0.5, 0.3, INK),
	} },
	-- The big lamp of a lantern house: panes in the colour of the part, dark ribs (any size).
	Lamp = { relative = true, mesh = { id = "BlockLamp", bottom = 1.9, fit = Vector3.new(3.4, 3.8, 3.4) }, blocks = {
		tint(0, 0, 0, 0.8, 0.8, 0.8, 1),
		{ at = Vector3.new(0, 0.45, 0), size = Vector3.new(1, 0.1, 1), color = DARK },
		{ at = Vector3.new(0, -0.45, 0), size = Vector3.new(1, 0.1, 1), color = DARK },
		{ at = Vector3.new(0.42, 0, 0.42), size = Vector3.new(0.12, 0.9, 0.12), color = DARK },
		{ at = Vector3.new(-0.42, 0, 0.42), size = Vector3.new(0.12, 0.9, 0.12), color = DARK },
		{ at = Vector3.new(0.42, 0, -0.42), size = Vector3.new(0.12, 0.9, 0.12), color = DARK },
		{ at = Vector3.new(-0.42, 0, -0.42), size = Vector3.new(0.12, 0.9, 0.12), color = DARK },
	} },
	-- An old radio (front on Z). (part 2.6 x 1.6 x 1.3)
	Radio = { mesh = { id = "ItemRadio", bottom = 0.85 }, blocks = {
		block(0, 0, 0, 2.6, 1.5, 1.2, rgb(126, 82, 50)),
		block(0, 0.75, 0, 2.8, 0.2, 1.4, WOOD_DARK),
		block(0, -0.75, 0, 2.8, 0.2, 1.4, WOOD_DARK),
		block(-0.6, 0, 0.62, 1, 1, 0.1, BRASS),
		block(-0.6, 0.25, 0.68, 0.8, 0.15, 0.1, INK),
		block(-0.6, -0.05, 0.68, 0.8, 0.15, 0.1, INK),
		block(-0.6, -0.35, 0.68, 0.8, 0.15, 0.1, INK),
		block(0.35, -0.4, 0.65, 0.3, 0.3, 0.2, BRASS),
		block(0.95, -0.4, 0.65, 0.3, 0.3, 0.2, BRASS),
		block(0, 1, 0, 1.4, 0.15, 0.2, BRASS),
	} },
	-- A bucket with water. (part 1.4 x 1.4 x 1.4)
	Bucket = { mesh = { id = "ItemBucket", bottom = 0.7 }, blocks = {
		block(0, -0.6, 0, 1, 0.2, 1, DARK),
		block(0.55, 0, 0, 0.2, 1.3, 1.2, STEEL),
		block(-0.55, 0, 0, 0.2, 1.3, 1.2, STEEL),
		block(0, 0, 0.55, 1, 1.3, 0.2, STEEL),
		block(0, 0, -0.55, 1, 1.3, 0.2, STEEL),
		block(0, 0.3, 0, 0.9, 0.1, 0.9, rgb(70, 160, 190)),
		block(0, 1.1, 0, 1.3, 0.12, 0.12, DARK),
		block(0.6, 0.85, 0, 0.12, 0.5, 0.12, DARK),
		block(-0.6, 0.85, 0, 0.12, 0.5, 0.12, DARK),
	} },
	-- Iron gates and the cage of the lift: a bar (long side Y) and a beam (long side X). Until the model is
	-- there you see the part.
	GateBar = { mesh = { id = "BlockGateBar", bottom = 7, fit = Vector3.new(0.8, 14, 0.8) }, blocks = {} },
	GateBeam = { mesh = { id = "BlockGateBeam", bottom = 0.5, fit = Vector3.new(15, 1, 1) }, blocks = {} },
	-- The floor of the mine lift. (part 12 x 1 x 12)
	LiftFloor = { mesh = { id = "BlockLiftFloor", bottom = 0.5, fit = Vector3.new(12, 1, 12) }, blocks = {} },
}

return BlockModels
