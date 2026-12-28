--!strict
-- How attacks and blasts look: everything is made of blocks (match/server/BlockFx puts them in the
-- world, match/client/BlockFxController draws them). Looks only. Studs and seconds.

local rgb = Color3.fromRGB

return {
	tag = "BlockFx",
	dim = 0.35, -- towards black for blocks that glow: brighter ones blur into round spots of light
	disc = { -- a warning on the ground, or a puddle
		rows = 6, -- the width of one row is the radius divided by this ...
		minRow = 1, -- ... between these two
		maxRow = 3,
		height = 0.2,
		edgeStep = 3, -- one block per this many studs along the edge
		maxEdge = 40,
		edgeSize = 0.7,
		pulse = 1.6, -- times per second the edge goes up and down
		poolBlocks = 9, -- blocks that bob in a puddle
	},
	ring = { -- a shockwave
		step = 3.4, -- one block per this many studs along the widest ring
		minBlocks = 14,
		maxBlocks = 52,
		depth = 1.3,
		trail = 2.6, -- studs the second, lower row runs behind
		transparency = 0.1,
	},
	rocket = {
		height = 45, -- studs it falls
		size = Vector3.new(1.2, 3, 1.2), -- when the attack has none of its own
		flame = rgb(216, 130, 40),
		spin = 200, -- degrees per second of a lump that tumbles
	},
	-- Models of set DefenseK that bosses let fall: their size at an impact radius of `fallingRadius`. Until
	-- the set is imported a lump of blocks of this size falls, made of light when `glowing`.
	fallingRadius = 6,
	falling = {
		FallRocket = { size = Vector3.new(2, 6, 2) },
		FallCannonball = { size = Vector3.new(3.2, 3.2, 3.2) },
		FallRubble = { size = Vector3.new(3.2, 3, 2.4) },
		FallBarrel = { size = Vector3.new(3, 4, 3) },
		FallGrenade = { size = Vector3.new(2.4, 3.4, 2.4) },
		FallLava = { size = Vector3.new(3.4, 3.4, 3.4), glowing = true },
		FallMoonRock = { size = Vector3.new(3.4, 3.4, 3.4) },
		FallIcicle = { size = Vector3.new(2.2, 7, 2.2) },
		FallSnowball = { size = Vector3.new(3.6, 3.6, 3.6) },
		FallCoral = { size = Vector3.new(3.6, 3.8, 3.6) },
		FallSandBlock = { size = Vector3.new(3.2, 3.2, 3.2) },
		FallTombstone = { size = Vector3.new(3.2, 4.8, 1.4) },
		FallTemple = { size = Vector3.new(2.8, 3.2, 2.8) },
		FallBolt = { size = Vector3.new(1.2, 8.8, 1.2), glowing = true },
		FallVoid = { size = Vector3.new(2.4, 6.4, 2.4), glowing = true },
		FallSpark = { size = Vector3.new(2, 5.2, 2), glowing = true },
		FallMirror = { size = Vector3.new(2.2, 5.6, 0.8) },
		FallBubble = { size = Vector3.new(3.4, 3.2, 3.4), glowing = true },
		FallSeed = { size = Vector3.new(2.8, 4, 2.8) },
		FallHail = { size = Vector3.new(3.6, 3.4, 3.6) },
		FallBattery = { size = Vector3.new(2.6, 4.4, 2.6) },
		FallCoffin = { size = Vector3.new(2.8, 5.4, 2.2) },
		FallTrunk = { size = Vector3.new(2.6, 6.6, 2.6) },
	} :: { [string]: { size: Vector3, glowing: boolean? } },
	shot = { spin = 500, tail = 3 }, -- what a Spuger spits
	smoke = { blocks = 28, time = 0.9, size = 5, spread = 13 },
	blast = {
		blocksPerStud = 3,
		minBlocks = 14,
		maxBlocks = 30,
		time = 0.75,
		size = 0.22, -- times the radius: the biggest block
		colors = { rgb(225, 186, 96), rgb(214, 128, 34), rgb(196, 66, 24), rgb(80, 74, 72) },
		light = 5,
	},
	maxBlocks = 900, -- of all effects together; blasts are left out above this
}
