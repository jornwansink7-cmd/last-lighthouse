--!strict
-- The voxel 3D models of the lobby: which models stand on the spot of an upgrade, abandoned and
-- restored. Shapes: assets/blender/smithy_shapes.py and
-- island_shapes_a.py, _b.py, _c.py and _d.py; parts: LobbyMeshParts (generated).
-- The blocks in Lobby.model.json stay there invisibly: you walk against those, they carry the lights
-- and prompts, and they show when a model cannot load.

export type Placement = {
	model: string, -- in LobbyMeshParts
	offset: Vector3?, -- from the spot's position
	turn: number?, -- degrees
}

-- A weapon on a rack (shared/WeaponModels)
export type RackWeapon = {
	weapon: string, -- id in Config/Weapons
	at: Vector3, -- from the spot's position: the middle of the weapon, on what it rests on
	turn: number, -- degrees; 0 = the barrel points to -Z
}

export type Spot = {
	position: Vector3, -- middle of the plot, on the ground; the front faces -Z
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
local ISLAND_B_TEXTURE = "rbxassetid://73824405304057" -- same for IslandB.fbx; starts with the colours of IslandA, so it also fits those models; IslandC.fbx and IslandD.fbx use the same colours

-- A straight path of `count` strips of 8 studs, the first one at (x, z). `along`: "x" or "z".
local function path(list: { Placement }, model: string, x: number, z: number, along: string, count: number)
	for n = 0, count - 1 do
		local y = -0.15 + (#list % 3) * 0.012 -- strips that cross are never exactly level (no flicker)
		table.insert(list, {
			model = model,
			offset = if along == "x" then v(x + n * 8, y, z) else v(x, y, z + n * 8),
			turn = if along == "x" then 90 else 0,
		})
	end
end

-- Both states of the paths have the same layout.
local function paths(strip: string, stairs: string, fence: string, extra: { Placement }): { Placement }
	local list: { Placement } = {}
	path(list, strip, 0, -59, "z", 6) -- from the spawn to the lighthouse
	path(list, strip, -7, -37, "x", 1)
	for n = 1, 6 do -- to the workbench
		path(list, strip, -7 - n * 8, -37, "x", 1)
	end
	path(list, strip, 6.8, -20, "x", 4) -- to the keeper's house
	path(list, strip, 34, -18.8, "z", 6)
	path(list, strip, 35.2, 26.5, "x", 4) -- to the hill
	path(list, strip, 60, 29.3, "z", 1)
	table.insert(list, { model = stairs, offset = v(60, 0, 36.8) })
	table.insert(list, { model = stairs, offset = v(60, 4, 44.8) })
	for _, spot in { v(41, 0, -10), v(49, 0, -10), v(-20, 0, -30) } do
		table.insert(list, { model = fence, offset = spot })
	end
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
			position = v(-40, 0, -52),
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
			position = v(-62, 0, -25),
			texture = ISLAND_TEXTURE,
			broken = { { model = "WorkbenchRuin" } },
			restored = { { model = "Workbench" } },
		},
		PathsAndStairs = {
			position = v(0, 0, 0),
			texture = ISLAND_TEXTURE,
			broken = paths("PathOld", "StairsRuin", "FenceOld", {
				{ model = "Thicket", offset = v(60, 0, 31) },
				{ model = "Thicket", offset = v(34, 0, 1), turn = 90 },
				{ model = "Thicket", offset = v(-28, 0, -37) },
			}),
			restored = paths("PathNew", "Stairs", "FenceNew", {}),
		},
		KeeperHouse = {
			position = v(50, 0, 10),
			texture = ISLAND_B_TEXTURE,
			broken = {
				{ model = "KeeperHouseRuin" },
				{ model = "PathOld", offset = v(-9, -0.16, -11.5), turn = 90 },
				{ model = "PathOld", offset = v(-1, -0.15, -11.5), turn = 90 },
			},
			restored = {
				{ model = "KeeperHouse" },
				{ model = "PathNew", offset = v(-9, -0.16, -11.5), turn = 90 },
				{ model = "PathNew", offset = v(-1, -0.15, -11.5), turn = 90 },
			},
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
			position = v(-55.4, 0, 26),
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
			position = v(17.2, 0, 14.5),
			texture = ISLAND_B_TEXTURE,
			broken = {
				{ model = "ArsenalRuin" },
				{ model = "PathOld", offset = v(10.3, -0.16, -11.3), turn = 90 },
				{ model = "PathOld", offset = v(2.3, -0.15, -11.3), turn = 90 },
			},
			restored = {
				{ model = "Arsenal" },
				{ model = "PathNew", offset = v(10.3, -0.16, -11.3), turn = 90 },
				{ model = "PathNew", offset = v(2.3, -0.15, -11.3), turn = 90 },
			},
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
			position = v(0, -0.08, -40), -- just above the path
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
			position = v(-51, 0, 64), -- the statues on its plinths: Lobby.trophyPlinths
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
			-- Trees
			{ before = "TreeDead", after = "Tree", x = 17, z = -84, stage = 1 },
			{ before = "TreeDead", after = "Tree", x = 18, z = -36, stage = 2, turn = 200 },
			{ before = "TreeDead", after = "Tree", x = -20, z = -20, stage = 3, turn = 70, scale = 1.1 },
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
			{ before = "TreeDead", after = "Tree", x = -18, z = 32, stage = 7, turn = 20 },
			{ before = "TreeDead", after = "Tree", x = -30, z = 2, stage = 8, turn = 100, scale = 1.1 },
			{ before = "TreeDead", after = "Tree", x = -76, z = 16, stage = 8, turn = 250 },
			{ before = "PineDead", after = "Pine", x = -80, z = 44, stage = 8 },
			{ before = "PineDead", after = "Pine", x = 34, z = 54, stage = 9, scale = 1.1 },
			{ before = "PineDead", after = "Pine", x = 75, z = 75, stage = 9 },
			{ before = "PineDead", after = "Pine", x = 46, z = 76, stage = 9, scale = 0.9 },
			{ before = "PineDead", after = "Pine", x = 84, z = 30, stage = 9, scale = 1.15 },
			{ before = "TreeDead", after = "Tree", x = 16, z = 36, stage = 10, turn = 310 },
			{ before = "TreeDead", after = "Tree", x = 20, z = 74, stage = 11, turn = 30 },
			{ before = "PineDead", after = "Pine", x = -72, z = 84, stage = 12, scale = 1.2 },
			{ before = "PineDead", after = "Pine", x = -84, z = 68, stage = 12 },
			{ before = "TreeDead", after = "Tree", x = -22, z = 80, stage = 12, turn = 280, scale = 1.1 },
			{ before = "PineDead", after = "Pine", x = 44, z = -80, stage = 13, scale = 1.1 },
			{ before = "PineDead", after = "Pine", x = 52, z = -68, stage = 13, scale = 0.9 },
			{ before = "TreeDead", after = "Tree", x = -4, z = 56, stage = 14, turn = 80, scale = 1.2 },
			-- Bushes near the buildings
			{ before = "BushDead", after = "Bush", x = 9, z = -74, stage = 1 },
			{ before = "BushDead", after = "Bush", x = -26, z = -46, stage = 2, turn = 90 },
			{ before = "BushDead", after = "Bush", x = -52, z = -64, stage = 2 },
			{ before = "BushDead", after = "Bush", x = -72, z = -26, stage = 3, turn = 90 },
			{ before = "BushDead", after = "Bush", x = -51, z = -27, stage = 3, turn = 180 },
			{ before = "BushDead", after = "Bush", x = 28, z = -27, stage = 4 },
			{ before = "BushDead", after = "Bush", x = 68, z = 35, stage = 4, turn = 180 },
			{ before = "BushDead", after = "Bush", x = 52, z = 36, stage = 4 },
			{ before = "BushDead", after = "Bush", x = 61, z = 14, stage = 5, turn = 90 },
			{ before = "BushDead", after = "Bush", x = -46, z = -86, stage = 6 },
			{ before = "BushDead", after = "Bush", x = 15, z = -10, stage = 7, turn = 90 },
			{ before = "BushDead", after = "Bush", x = -15, z = 10, stage = 7, turn = 90 },
			{ before = "BushDead", after = "Bush", x = -66, z = 32, stage = 8, turn = 90 },
			{ before = "BushDead", after = "Bush", x = 10, z = 22, stage = 10 },
			{ before = "BushDead", after = "Bush", x = 13, z = -30, stage = 11 },
			{ before = "BushDead", after = "Bush", x = -13, z = -48, stage = 11, turn = 180 },
			{ before = "BushDead", after = "Bush", x = -34, z = 66, stage = 12, turn = 90 },
			{ before = "BushDead", after = "Bush", x = 60, z = -50, stage = 13 },
			{ before = "BushDead", after = "Bush", x = 6, z = 19, stage = 14 },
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
			{ before = "Wreckage", x = -32, z = -24, stage = 3, turn = 120 },
			{ before = "Wreckage", x = 44, z = -18, stage = 4, turn = 200 },
			{ before = "Driftwood", x = 104, z = -10, stage = 5, turn = 80 },
			{ before = "Wreckage", x = -54, z = -98, stage = 6, turn = 250 },
			{ before = "Driftwood", x = -74, z = -103, stage = 6, turn = 160 },
			{ before = "Driftwood", x = -103, z = -40, stage = 8, turn = 100 },
			{ before = "Wreckage", x = 12, z = 46, stage = 10, turn = 60 },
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
			Rect.new(-5, -90, 5, -14), -- main path
			Rect.new(-64, -42, 0, -32), -- west path
			Rect.new(0, -25, 39, -15), -- east path
			Rect.new(29, -25, 39, 32),
			Rect.new(29, 21, 68, 50),
			Rect.new(-52, -64, -24, -42), -- smithy
			Rect.new(-73, -37, -48, -15), -- workbench
			Rect.new(-16, -18, 16, 14), -- lighthouse
			Rect.new(-13, -51, 14, -30), -- campfire
			Rect.new(39, -4, 68, 20), -- keeper's house
			Rect.new(8, 0, 32, 24), -- arsenal
			Rect.new(-67, 13, -40, 46), -- garden
			Rect.new(-66, 44, -32, 78), -- trophy hall
			Rect.new(45, 45, 72, 74), -- radio tower
			Rect.new(58, -90, 90, -38), -- cliff
			Rect.new(-46, -22, -42, -18), -- survivors
			Rect.new(-38, 27, -34, 31),
		},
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

return LobbyModels
