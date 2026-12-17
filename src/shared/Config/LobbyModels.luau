--!strict
-- The voxel 3D models of the lobby: which models stand on the spot of an upgrade, abandoned and
-- restored. Shapes: assets/blender/smithy_shapes.py and
-- island_shapes_a.py, _b.py, _c.py, _d.py and _e.py (the square); parts: LobbyMeshParts (generated).
-- The blocks in Lobby.model.json stay there invisibly: you walk against those, they carry the lights
-- and prompts, and they show when a model cannot load.

export type Placement = {
	model: string, -- in LobbyMeshParts
	offset: Vector3?, -- from the spot's position
	turn: number?, -- degrees
	texture: string?, -- default: the spot's texture
}

-- Something on the square, owned by the upgrade of `spot` (see LobbyModels.square)
export type SquareItem = {
	spot: string, -- id of the upgrade: abandoned before it, restored after it
	kind: string, -- Plaza (a slice of 30 degrees), Ring (around the lighthouse), Planter (with a tree), Bench, Lamp
	at: number, -- compass angle from the lighthouse: 0 = north (+Z), 90 = east (+X); a slice points that way
	r: number?, -- studs from the lighthouse; benches and planters face the lighthouse
}

-- A weapon on a rack (shared/WeaponModels)
export type RackWeapon = {
	weapon: string, -- id in Config/Weapons
	at: Vector3, -- from the spot's position: the middle of the weapon, on what it rests on
	turn: number, -- degrees; 0 = the barrel points to -Z
}

export type Spot = {
	position: Vector3, -- middle of the plot, on the ground; the front faces -Z before turning
	turn: number?, -- degrees around Y (like CFrame.Angles); 90 = the front faces -X. tools/generate_lobby.py reads it too
	broken: { Placement },
	restored: { Placement },
	texture: string?, -- default: LobbyModels.texture (the smithy)
	weapons: { RackWeapon }?, -- in the restored building
}

export type NatureItem = {
	x: number,
	z: number,
	y: number?, -- default: a little in the ground
	before: string?, -- model while the island is abandoned
	after: string?, -- model from `stage` upgrades on
	stage: number?, -- default: always `before`
	turn: number?, -- degrees
	scale: number?,
	blocks: { string }?, -- blocks in Lobby.Island it replaces: these stay for collisions and prompts
}

local v = Vector3.new

local ISLAND_TEXTURE = "rbxassetid://80049236405908" -- the palette (assets/models/lobby/IslandA_texture.png) as imported with IslandA.fbx
local ISLAND_B_TEXTURE = "rbxassetid://73824405304057" -- same for IslandB.fbx; starts with the colours of IslandA, so it also fits those models; IslandC.fbx, IslandD.fbx and IslandE.fbx use the same colours

-- A lane of `count` strips of 8 studs from (x0, z0) to (x1, z1), on the ground.
local function lane(list: { Placement }, model: string, x0: number, z0: number, x1: number, z1: number, count: number)
	local turn = math.deg(math.atan2(x1 - x0, z1 - z0))
	for n = 0, count - 1 do
		local t = (n + 0.5) / count
		local y = -0.15 + (#list % 3) * 0.012 -- strips that cross are never exactly level (no flicker)
		table.insert(list, { model = model, offset = v(x0 + (x1 - x0) * t, y, z0 + (z1 - z0) * t), turn = turn })
	end
end

-- Both states of the paths have the same layout: three lanes from the square (radius 38 around the
-- lighthouse): to the spawn and the harbour, to the hill and to the cliff. Same lines in tools/generate_lobby.py.
local function paths(strip: string, stairs: string, extra: { Placement }): { Placement }
	local list: { Placement } = {}
	lane(list, strip, 0, -63, 0, -39, 3)
	lane(list, strip, 27, 27, 60, 30, 4)
	lane(list, strip, 27, -27, 75, -39, 6)
	table.insert(list, { model = stairs, offset = v(60, 0, 36.8) })
	table.insert(list, { model = stairs, offset = v(60, 4, 44.8) })
	for _, placement in extra do
		table.insert(list, placement)
	end
	return list
end

local LobbyModels = {
	texture = "rbxassetid://89857923274804", -- the palette (assets/models/lobby/Smithy_texture.png) as imported with Smithy.fbx

	-- Upgrade id -> what stands there
	spots = {
		Smithy = {
			position = v(-40.2, 0, -18.8), -- on the ring around the square: the front faces its middle
			turn = 245,
			broken = { { model = "SmithyRuin" } },
			restored = { { model = "Smithy" }, { model = "Anvil", offset = v(0, 0.4, -3.2) } },
		},
		Harbor = {
			position = v(0, -5, -127), -- the feet of the piles, under water
			texture = ISLAND_TEXTURE,
			broken = { { model = "HarborRuin" } },
			restored = { { model = "Harbor" }, { model = "Motorboat", offset = v(11, 0.8, -3) } },
		},
		Workbench = {
			position = v(-21.8, 0, -37.8),
			turn = 210,
			texture = ISLAND_TEXTURE,
			broken = { { model = "WorkbenchRuin" } },
			restored = { { model = "Workbench" } },
		},
		PathsAndStairs = {
			position = v(0, 0, 0),
			texture = ISLAND_TEXTURE,
			broken = paths("PathOld", "StairsRuin", {
				{ model = "Thicket", offset = v(56, 0, 30), turn = 85 },
				{ model = "Thicket", offset = v(51, 0, -33), turn = 104 },
			}),
			restored = paths("PathNew", "Stairs", {}),
		},
		KeeperHouse = {
			position = v(47.2, 0, 0),
			turn = 90,
			texture = ISLAND_B_TEXTURE,
			broken = { { model = "KeeperHouseRuin" } },
			restored = { { model = "KeeperHouse" } },
		},
		Boathouse = {
			position = v(-33, -1, -99.2), -- on the beach
			texture = ISLAND_B_TEXTURE,
			broken = { { model = "BoathouseRuin" }, { model = "SunkenWreck", offset = v(2, -4.4, -27.8) } },
			restored = {
				{ model = "Boathouse" },
				{ model = "BoatJetty", offset = v(0, -4.4, -20.8) },
				{ model = "Sailboat", offset = v(2.5, -4.4, -28.8) },
			},
		},
		Garden = {
			position = v(-26.4, 0, 37.7),
			turn = 325,
			texture = ISLAND_B_TEXTURE,
			broken = { { model = "GardenRuin" }, { model = "GreenhouseRuin", offset = v(0, 0, 13) } },
			restored = { { model = "Garden" }, { model = "Greenhouse", offset = v(0, 0, 13) } },
		},
		RadioTower = {
			position = v(60, 8, 60), -- on the hill
			texture = ISLAND_B_TEXTURE,
			broken = { { model = "RadioHutRuin", offset = v(-5.8, 0, -3) }, { model = "RadioMastRuin", offset = v(2.6, 0, 3.4) } },
			restored = { { model = "RadioHut", offset = v(-5.8, 0, -3) }, { model = "RadioMast", offset = v(2.6, 0, 3.4) } },
		},
		Arsenal = {
			position = v(-43.7, 0, 11.7),
			turn = 285,
			texture = ISLAND_B_TEXTURE,
			broken = { { model = "ArsenalRuin" } },
			restored = { { model = "Arsenal" } },
			-- On three walls: a shelf for the short ones, hooks for the long ones
			weapons = {
				{ weapon = "Revolver", at = v(2.4, 2.4, 3.9), turn = 90 },
				{ weapon = "Pistol", at = v(-2.4, 2.4, 3.9), turn = 90 },
				{ weapon = "PumpShotgun", at = v(2.4, 4.4, 4), turn = 90 },
				{ weapon = "ServiceRifle", at = v(-2.4, 4.4, 4), turn = 90 },
				{ weapon = "SniperRifle", at = v(2.4, 6.4, 4), turn = 90 },
				{ weapon = "LightMachineGun", at = v(-2.4, 6.4, 4), turn = 90 },
				{ weapon = "CompactSMG", at = v(4.7, 2.4, 0.4), turn = 0 },
				{ weapon = "HeavySMG", at = v(4.8, 4.4, 0.4), turn = 0 },
				{ weapon = "BattleRifle", at = v(4.8, 6.4, 0.4), turn = 0 },
				{ weapon = "Minigun", at = v(-4.7, 2.4, 0.4), turn = 0 },
				{ weapon = "GrenadeLauncher", at = v(-4.8, 4.4, 0.4), turn = 0 },
				{ weapon = "StormRifle", at = v(-4.8, 6.4, 0.4), turn = 0 },
			},
		},
		Campfire = {
			position = v(0, -0.08, -26), -- on the square, by the lane to the harbour
			texture = ISLAND_B_TEXTURE,
			broken = { { model = "CampfireRuin" } },
			restored = { { model = "Campfire" } },
		},
		CliffCannon = {
			position = v(75, 7.92, -71), -- on the cliff
			texture = ISLAND_B_TEXTURE,
			broken = {
				{ model = "CliffCannonRuin" },
				{ model = "StairsRuin", offset = v(0, -7.92, 26.2), turn = 180 },
				{ model = "StairsRuin", offset = v(0, -3.92, 19.2), turn = 180 },
			},
			restored = {
				{ model = "CliffCannon" },
				{ model = "Stairs", offset = v(0, -7.92, 26.2), turn = 180 },
				{ model = "Stairs", offset = v(0, -3.92, 19.2), turn = 180 },
			},
		},
		LighthouseLamp = {
			position = v(0, 39.65, 0), -- on the rim of the broken tower; later hidden inside the restored one
			texture = ISLAND_B_TEXTURE,
			broken = { { model = "LampOld" } },
			restored = { { model = "LampNew" } },
		},
		TrophyHall = {
			position = v(0, 0, 51), -- the statues on its plinths: Lobby.trophyPlinths
			texture = ISLAND_B_TEXTURE,
			broken = { { model = "TrophyHallRuin" } },
			restored = { { model = "TrophyHall" } },
		},
		Lighthouse = {
			position = v(0, 0, 0),
			texture = ISLAND_B_TEXTURE,
			broken = { { model = "LighthouseRuin" } },
			restored = { { model = "Lighthouse" } },
		},
	} :: { [string]: Spot },

	-- Parts with this name are see-through (0..1)
	transparency = { Glass = 0.6 } :: { [string]: number },

	-- The island itself (lobby/client/IslandNature): withered at first, more alive with every upgrade
	islandTexture = ISLAND_TEXTURE,
	ground = {
		parts = { "Grass", "HillLow", "HillHigh" }, -- in Lobby.Island
		withered = Color3.fromRGB(104, 98, 66),
		lush = Color3.fromRGB(74, 122, 58),
		fadeTime = 3, -- seconds
	},
	nature = {
		sink = 0.25, -- studs everything stands in the ground
		growTime = 0.9, -- seconds
		growSpread = 2.5, -- seconds: they do not all start at once
		-- Invisible blocks to walk against (studs, on the ground)
		solid = {
			Tree = v(2.2, 10, 2.2),
			Pine = v(1.6, 10, 1.6),
			RockFlat = v(5, 1.8, 3.8),
			RockTall = v(5, 4, 4),
		} :: { [string]: Vector3 },
		items = {
			-- Around the square, between the buildings and the lanes (radius 41.5)
			{ before = "BushDead", after = "Bush", x = 15.5, z = 38.5, stage = 4, turn = 30 },
			{ after = "FlowersWarm", x = 38.5, z = 15.5, stage = 4 },
			{ before = "BushDead", after = "Bush", x = 38.5, z = -15.5, stage = 4, turn = 120 },
			{ after = "FlowersCool", x = 15.5, z = -38.5, stage = 4 },
			{ before = "BushDead", after = "Bush", x = -30.8, z = -27.8, stage = 2, turn = 220 },
			{ after = "FlowersWarm", x = -41.3, z = -3.6, stage = 10 },
			{ before = "BushDead", after = "Bush", x = -34, z = 23.8, stage = 10, turn = 300 },
			{ after = "FlowersCool", x = -10.7, z = 40.1, stage = 12 },
			-- Trees
			{ before = "TreeDead", after = "Tree", x = 17, z = -84, stage = 1 },
			{ before = "TreeDead", after = "Tree", x = 18, z = -36, stage = 2, turn = 200 },
			{ before = "TreeDead", after = "Tree", x = -58, z = -42, stage = 3, turn = 70, scale = 1.1 },
			{ before = "PineDead", after = "Pine", x = -78, z = -40, stage = 3 },
			{ before = "TreeDead", after = "Tree", x = -82, z = -16, stage = 3, turn = 130 },
			{ before = "PineDead", after = "Pine", x = 66, z = -28, stage = 4, turn = 90 },
			{ before = "TreeDead", after = "Tree", x = 27, z = -54, stage = 4, turn = 300, scale = 1.15 },
			{ before = "PineDead", after = "Pine", x = 78, z = -12, stage = 5, scale = 1.2 },
			{ before = "PineDead", after = "Pine", x = 46, z = -42, stage = 5 },
			{ before = "TreeDead", after = "Tree", x = 70, z = 8, stage = 5, turn = 40 },
			{ before = "TreeDead", after = "Tree", x = -16, z = -84, stage = 6, turn = 160 },
			{ before = "PineDead", after = "Pine", x = -82, z = -64, stage = 6, scale = 1.2 },
			{ before = "TreeDead", after = "Tree", x = -62, z = -78, stage = 6, turn = 220 },
			{ before = "TreeDead", after = "Tree", x = -48, z = 52, stage = 7, turn = 20 },
			{ before = "TreeDead", after = "Tree", x = -62, z = 4, stage = 8, turn = 100, scale = 1.1 },
			{ before = "TreeDead", after = "Tree", x = -76, z = 16, stage = 8, turn = 250 },
			{ before = "PineDead", after = "Pine", x = -80, z = 44, stage = 8 },
			{ before = "PineDead", after = "Pine", x = 34, z = 54, stage = 9, scale = 1.1 },
			{ before = "PineDead", after = "Pine", x = 75, z = 75, stage = 9 },
			{ before = "PineDead", after = "Pine", x = 46, z = 76, stage = 9, scale = 0.9 },
			{ before = "PineDead", after = "Pine", x = 84, z = 30, stage = 9, scale = 1.15 },
			{ before = "TreeDead", after = "Tree", x = 22, z = 48, stage = 10, turn = 310 },
			{ before = "TreeDead", after = "Tree", x = 20, z = 74, stage = 11, turn = 30 },
			{ before = "PineDead", after = "Pine", x = -72, z = 84, stage = 12, scale = 1.2 },
			{ before = "PineDead", after = "Pine", x = -84, z = 68, stage = 12 },
			{ before = "TreeDead", after = "Tree", x = -22, z = 80, stage = 12, turn = 280, scale = 1.1 },
			{ before = "PineDead", after = "Pine", x = 44, z = -80, stage = 13, scale = 1.1 },
			{ before = "PineDead", after = "Pine", x = 52, z = -68, stage = 13, scale = 0.9 },
			{ before = "TreeDead", after = "Tree", x = -14, z = 70, stage = 14, turn = 80, scale = 1.2 },
			-- Bushes near the buildings
			{ before = "BushDead", after = "Bush", x = 9, z = -74, stage = 1 },
			{ before = "BushDead", after = "Bush", x = -32, z = -50, stage = 2, turn = 90 },
			{ before = "BushDead", after = "Bush", x = -52, z = -64, stage = 2 },
			{ before = "BushDead", after = "Bush", x = -72, z = -26, stage = 3, turn = 90 },
			{ before = "BushDead", after = "Bush", x = -51, z = -27, stage = 3, turn = 180 },
			{ before = "BushDead", after = "Bush", x = 20, z = -44, stage = 4 },
			{ before = "BushDead", after = "Bush", x = 68, z = 35, stage = 4, turn = 180 },
			{ before = "BushDead", after = "Bush", x = 52, z = 36, stage = 4 },
			{ before = "BushDead", after = "Bush", x = 61, z = 14, stage = 5, turn = 90 },
			{ before = "BushDead", after = "Bush", x = -46, z = -86, stage = 6 },
			{ before = "BushDead", after = "Bush", x = 60, z = -14, stage = 7, turn = 90 },
			{ before = "BushDead", after = "Bush", x = -60, z = 24, stage = 7, turn = 90 },
			{ before = "BushDead", after = "Bush", x = -66, z = 32, stage = 8, turn = 90 },
			{ before = "BushDead", after = "Bush", x = -56, z = -6, stage = 10 },
			{ before = "BushDead", after = "Bush", x = 12, z = -48, stage = 11 },
			{ before = "BushDead", after = "Bush", x = -13, z = -48, stage = 11, turn = 180 },
			{ before = "BushDead", after = "Bush", x = -34, z = 66, stage = 12, turn = 90 },
			{ before = "BushDead", after = "Bush", x = 60, z = -50, stage = 13 },
			{ before = "BushDead", after = "Bush", x = 34, z = 40, stage = 14 },
			-- Rocks stay
			{ before = "RockTall", x = 30, z = -80, y = 0, blocks = { "MossRockA" } },
			{ before = "RockTall", x = -80, z = 0, y = 0, turn = 90, scale = 1.1, blocks = { "MossRockB" } },
			{ before = "RockFlat", x = 55, z = -59, turn = 30 },
			{ before = "RockFlat", x = -86, z = 30, turn = 80 },
			{ before = "RockFlat", x = 26, z = 62, turn = 140 },
			{ before = "RockTall", x = 38, z = -116, y = -3.4, turn = 60, scale = 1.5 },
			{ before = "RockFlat", x = 30, z = -121, y = -4, turn = 10, scale = 1.4 },
			{ before = "RockTall", x = -62, z = -117, y = -3.6, turn = 140, scale = 1.6 },
			{ before = "RockTall", x = 116, z = -30, y = -3.5, turn = 70, scale = 1.8 },
			{ before = "RockTall", x = 112, z = 40, y = -3.5, turn = 250, scale = 1.4 },
			{ before = "RockTall", x = -116, z = 14, y = -3.5, turn = 190, scale = 1.7 },
			{ before = "RockFlat", x = -112, z = 60, y = -3.4, turn = 20, scale = 1.6 },
			{ before = "RockTall", x = -20, z = 116, y = -3.5, turn = 310, scale = 1.8 },
			{ before = "RockTall", x = 60, z = 114, y = -3.5, turn = 100, scale = 1.5 },
			-- Rubbish that washed up: cleared away
			{ before = "Wreckage", x = 26, z = -98, stage = 1, turn = 30 },
			{ before = "Driftwood", x = 21, z = -107, stage = 1, turn = 20 },
			{ before = "Wreckage", x = -50, z = -30, stage = 3, turn = 120 },
			{ before = "Wreckage", x = 44, z = -18, stage = 4, turn = 200 },
			{ before = "Driftwood", x = 104, z = -10, stage = 5, turn = 80 },
			{ before = "Wreckage", x = -54, z = -98, stage = 6, turn = 250 },
			{ before = "Driftwood", x = -74, z = -103, stage = 6, turn = 160 },
			{ before = "Driftwood", x = -103, z = -40, stage = 8, turn = 100 },
			{ before = "Wreckage", x = 30, z = 72, stage = 10, turn = 60 },
			{ before = "Driftwood", x = 40, z = -104, stage = 11, turn = 340 },
			{ before = "Driftwood", x = 10, z = 103, stage = 12, turn = 10 },
			{ before = "FenceOld", after = "FenceNew", x = -20, z = -70, y = 0, stage = 4, blocks = { "FallenFenceA" } },
			-- Your own boat
			{ before = "Rowboat", x = -10, z = -120, y = -3.6, blocks = { "OldRowboat", "RowboatSeat" } },
		} :: { NatureItem },
	},
	-- Grass and flowers everywhere else; every upgrade brings some of them to life
	scatter = {
		seed = 7,
		reach = 87, -- studs from the middle, x and z
		kinds = {
			{ before = "GrassDry", after = { "GrassGreen" }, count = 70 },
			{ after = { "FlowersWarm", "FlowersCool" }, count = 56 },
		} :: { { before: string?, after: { string }, count: number } },
		-- Nothing grows here (x, z): paths, plots, boards, survivors
		keepClear = {
			Rect.new(-5, -90, 5, -36), -- lane to the harbour
			Rect.new(58, -90, 90, -38), -- cliff
			Rect.new(54, 30, 66, 50), -- stairs to the hill
		},
		-- Round areas (x, z, radius): the square, the buildings around it, the lanes, the survivors
		keepClearRound = {
			{ x = 0, z = 0, radius = 39 }, -- the square
			{ x = 0, z = 51, radius = 15 }, -- trophy hall
			{ x = -29.3, z = 41.8, radius = 15 }, -- garden and greenhouse
			{ x = -43.7, z = 11.7, radius = 11.5 }, -- arsenal
			{ x = -40.2, z = -18.8, radius = 11.5 }, -- smithy
			{ x = -21.8, z = -37.8, radius = 10 }, -- workbench
			{ x = 45.5, z = 0, radius = 12.5 }, -- keeper's house
			{ x = 60, z = 60, radius = 14 }, -- radio tower
			{ x = 36, z = 28, radius = 5 }, -- lane to the hill
			{ x = 44, z = 29, radius = 5 },
			{ x = 52, z = 29.5, radius = 5 },
			{ x = 35, z = -29, radius = 5 }, -- lane to the cliff
			{ x = 43, z = -31, radius = 5 },
			{ x = 51, z = -33, radius = 5 },
			{ x = 59, z = -35, radius = 5 },
		} :: { { x: number, z: number, radius: number } },
	},
	lanterns = {
		-- Lantern1..16: upgrades needed before it stands straight and burns
		stages = { 1, 1, 7, 7, 1, 1, 3, 4, 5, 8, 12, 9, 13, 7, 10, 3 },
		burning = { 1, 4, 5, 6, 7 }, -- these already burn on the abandoned island
		lean = 11, -- degrees the old ones lean at most
		brightness = 1.2,
		dim = 0.3, -- 0..1: part of the glass colour that is taken away (it would turn white)
		offColor = Color3.fromRGB(52, 56, 66),
	},

	-- The ghost smith (lobby/client/GhostSmith), from the middle of the smithy
	smith = {
		model = "GhostSmith",
		offset = v(0, 0.3, -0.8), -- behind the anvil: his hammer comes down on it
		transparency = 0.22,
		distance = 90, -- studs from the camera: further away he stands still
		hover = 0.1, -- studs up and down
		hoverSpeed = 1.5, -- radians per second
		raiseAngle = 105, -- degrees his hammer goes up
		leanAngle = 10, -- degrees he leans back while it is up
		lookRange = 18, -- studs: closer than this he looks at you
		lookAngle = 40, -- degrees he turns his head at most
		light = { color = Color3.fromRGB(125, 220, 255), range = 8, brightness = 0.2 },
		-- Now and then he works a little on his own
		idleGap = 5, -- seconds between two series
		idleBlows = 3,
		idleBlowTime = 0.7, -- seconds per blow
	},

	-- The fire in the smithy and on the campfire plaza (around Restored.FireSpot and Restored.SmokeSpot)
	fire = {
		distance = 90, -- studs from the camera: further away it does not flicker
		flicker = 0.25, -- part of the light's brightness that comes and goes
		sparksPerSecond = 5,
		smokePerSecond = 3,
	},
}

-- The square around the lighthouse (radius 38): every piece is abandoned until the upgrade of its spot,
-- then restored with it. tools/generate_lobby.py reads these lines too (blocks and lamp lights), so keep
-- one item per line in this form.
LobbyModels.square = {
	-- Model names: abandoned, restored; `y` lifts the model (slices next to each other differ a little: no flicker)
	kinds = {
		Plaza = { old = { "PlazaOld", "PlazaOldB" }, new = "PlazaNew", y = -0.4 },
		Ring = { old = { "RingOld" }, new = "RingNew", y = -0.35 },
		Planter = { old = { "PlanterOld" }, new = "PlanterNew", tree = { "TreeDead", "Tree" }, treeY = 1.1 },
		Bench = { old = { "BenchOld" }, new = "BenchNew" },
		Lamp = { old = { "LanternOld" }, new = "LanternNew" },
	} :: { [string]: { old: { string }, new: string, y: number?, tree: { string }?, treeY: number? } },
	items = {
		{ spot = "Lighthouse", kind = "Ring", at = 0 },
		{ spot = "Lighthouse", kind = "Lamp", at = 45, r = 15.5 },
		{ spot = "Lighthouse", kind = "Lamp", at = 135, r = 15.5 },
		{ spot = "Lighthouse", kind = "Lamp", at = 225, r = 15.5 },
		{ spot = "Lighthouse", kind = "Lamp", at = 315, r = 15.5 },
		{ spot = "TrophyHall", kind = "Plaza", at = 0 },
		{ spot = "TrophyHall", kind = "Planter", at = 350, r = 31 },
		{ spot = "TrophyHall", kind = "Planter", at = 10, r = 31 },
		{ spot = "PathsAndStairs", kind = "Plaza", at = 30 },
		{ spot = "PathsAndStairs", kind = "Plaza", at = 60 },
		{ spot = "PathsAndStairs", kind = "Plaza", at = 120 },
		{ spot = "PathsAndStairs", kind = "Plaza", at = 150 },
		{ spot = "PathsAndStairs", kind = "Bench", at = 28, r = 30 },
		{ spot = "PathsAndStairs", kind = "Bench", at = 62, r = 30 },
		{ spot = "PathsAndStairs", kind = "Bench", at = 118, r = 30 },
		{ spot = "PathsAndStairs", kind = "Bench", at = 152, r = 30 },
		{ spot = "KeeperHouse", kind = "Plaza", at = 90 },
		{ spot = "KeeperHouse", kind = "Planter", at = 79, r = 31 },
		{ spot = "KeeperHouse", kind = "Planter", at = 101, r = 31 },
		{ spot = "Campfire", kind = "Plaza", at = 180 },
		{ spot = "Workbench", kind = "Plaza", at = 210 },
		{ spot = "Workbench", kind = "Lamp", at = 197, r = 33 },
		{ spot = "Workbench", kind = "Planter", at = 225, r = 31 },
		{ spot = "Smithy", kind = "Plaza", at = 240 },
		{ spot = "Smithy", kind = "Lamp", at = 258, r = 33 },
		{ spot = "Arsenal", kind = "Plaza", at = 270 },
		{ spot = "Arsenal", kind = "Plaza", at = 300 },
		{ spot = "Arsenal", kind = "Planter", at = 270, r = 31 },
		{ spot = "Arsenal", kind = "Bench", at = 300, r = 30 },
		{ spot = "Garden", kind = "Plaza", at = 330 },
		{ spot = "Garden", kind = "Lamp", at = 313, r = 33 },
		{ spot = "Garden", kind = "Planter", at = 337, r = 30 },
	} :: { SquareItem },
}

-- Where a spot stands and which way it faces: placements, racks and plinths are measured from here.
function LobbyModels.frame(spot: Spot): CFrame
	return CFrame.new(spot.position) * CFrame.Angles(0, math.rad(spot.turn or 0), 0)
end

-- The square's pieces become placements of their spot, measured from the spot (it may be turned).
do
	local square = LobbyModels.square
	for n, item in square.items do
		local spot = LobbyModels.spots[item.spot]
		local kind = square.kinds[item.kind]
		assert(spot and kind, item.spot .. " " .. item.kind)
		local frame = LobbyModels.frame(spot)
		local angle = math.rad(item.at)
		local r = item.r or 0
		local y = (kind.y or 0) + (n % 2) * 0.015
		local offset = frame:PointToObjectSpace(v(math.sin(angle) * r, y, math.cos(angle) * r))
		local turn = item.at - (spot.turn or 0) -- a slice points outwards, the rest faces the lighthouse
		local old = kind.old[n % #kind.old + 1]
		table.insert(spot.broken, { model = old, offset = offset, turn = turn, texture = ISLAND_B_TEXTURE })
		table.insert(spot.restored, { model = kind.new, offset = offset, turn = turn, texture = ISLAND_B_TEXTURE })
		if kind.tree then
			local up = v(0, kind.treeY or 0, 0)
			table.insert(spot.broken, { model = kind.tree[1], offset = offset + up, turn = turn + n * 47, texture = ISLAND_B_TEXTURE })
			table.insert(spot.restored, { model = kind.tree[2], offset = offset + up, turn = turn + n * 47, texture = ISLAND_B_TEXTURE })
		end
	end
end

return LobbyModels
