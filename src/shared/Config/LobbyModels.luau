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
	texture: string?, -- default: islandTexture
	blocks: { string }?, -- blocks in Lobby.Island it replaces: these stay for collisions and prompts
}

local StoryMapModels = require(script.Parent.StoryMapModels)

local v = Vector3.new

local ISLAND_TEXTURE = "rbxassetid://80049236405908" -- the palette (assets/models/lobby/IslandA_texture.png) as imported with IslandA.fbx
local ISLAND_B_TEXTURE = "rbxassetid://73824405304057" -- same for IslandB.fbx; starts with the colours of IslandA, so it also fits those models; IslandC.fbx, IslandD.fbx and IslandE.fbx use the same colours
-- IslandH.fbx (wizard tower) adds purples after the colours of IslandC: its own texture (from the import of 24-12-2026).
-- The stairs of that spot (IslandA) stay on ISLAND_B_TEXTURE. IslandK.fbx (potion hut) uses the same colours as IslandH.
local ISLAND_H_TEXTURE = "rbxassetid://73123920074503"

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
				{ model = "BoatJetty", offset = v(14.7, -4.4, -20.8) }, -- east of the sailboat: Schrootexpeditie
				{ model = "Sailboat", offset = v(2.5, -4.4, -28.8) },
			},
		},
		Garden = {
			position = v(-26.4, 0, 37.7),
			turn = 325,
			texture = ISLAND_B_TEXTURE,
			-- the Kraaienmarkt (assets/blender/island_shapes_g.py); the upgrade keeps the id Garden
			broken = { { model = "MarketStallRuin" } },
			restored = { { model = "MarketStall" } },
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
			position = v(15, -0.08, -56), -- beside the lane to the harbour (on the right, seen from the lighthouse)
			texture = ISLAND_B_TEXTURE,
			broken = { { model = "CampfireRuin" } },
			restored = { { model = "Campfire" } },
		},
		CliffCannon = { -- the wizard tower (id of the old cliff cannon); the wizard: LobbyModels.wizard
			position = v(75, 7.92, -71), -- on the cliff
			texture = ISLAND_H_TEXTURE,
			broken = {
				{ model = "WizardTowerRuin" },
				{ model = "StairsRuin", offset = v(0, -7.92, 26.2), turn = 180, texture = ISLAND_B_TEXTURE },
				{ model = "StairsRuin", offset = v(0, -3.92, 19.2), turn = 180, texture = ISLAND_B_TEXTURE },
			},
			restored = {
				{ model = "WizardTower" },
				{ model = "Stairs", offset = v(0, -7.92, 26.2), turn = 180, texture = ISLAND_B_TEXTURE },
				{ model = "Stairs", offset = v(0, -3.92, 19.2), turn = 180, texture = ISLAND_B_TEXTURE },
			},
		},
		-- Beside the lane to the cliff; the frog: LobbyModels.brewer
		PotionHut = {
			position = v(42, 0, -47),
			turn = 176,
			texture = ISLAND_H_TEXTURE,
			broken = { { model = "PotionHutRuin" } },
			restored = { { model = "PotionHut" } },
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
	islandTexture = ISLAND_B_TEXTURE, -- starts with the colours of IslandA, so it fits those models too
	ground = {
		parts = { "Grass" }, -- every part with this name in Lobby.Island (the ground: tools/island_ground.py)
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
			ShoreRocks = v(3.5, 2.4, 6),
			ShoreRocksB = v(6.5, 2.4, 4),
		} :: { [string]: Vector3 },
		items = {
			-- Along the coast (the ground: tools/island_ground.py; models: assets/blender/island_shapes_f.py)
			{ before = "DuneGrass", x = 5.5, z = 104.6, turn = 111, scale = 1.8 },
			{ before = "DuneGrass", x = 24.9, z = 99.8, turn = 158, scale = 1.8 },
			{ before = "DuneGrass", x = 45.6, z = 97.8, turn = 205, scale = 1.8 },
			{ before = "DuneGrass", x = 70.7, z = 97.3, turn = 252, scale = 1.8 },
			{ before = "DuneGrass", x = 88.9, z = 82.9, turn = 299, scale = 1.8 },
			{ before = "DuneGrass", x = 95.6, z = 59.7, turn = 346, scale = 1.8 },
			{ before = "DuneGrass", x = 91.3, z = 35, turn = 33, scale = 1.8 },
			{ before = "DuneGrass", x = 91.9, z = 16.2, turn = 80, scale = 1.8 },
			{ before = "DuneGrass", x = 98.7, z = -1.7, turn = 127, scale = 1.8 },
			{ before = "DuneGrass", x = 98.4, z = -20.9, turn = 174, scale = 1.8 },
			{ before = "DuneGrass", x = 68.3, z = -101.2, turn = 2, scale = 1.8 },
			{ before = "DuneGrass", x = 42.4, z = -99.8, turn = 49, scale = 1.8 },
			{ before = "DuneGrass", x = -58.3, z = -93.3, turn = 284, scale = 1.8 },
			{ before = "DuneGrass", x = -80, z = -85.8, turn = 331, scale = 1.8 },
			{ before = "DuneGrass", x = -93.6, z = -68, turn = 18, scale = 1.8 },
			{ before = "DuneGrass", x = -101.2, z = -47.2, turn = 65, scale = 1.8 },
			{ before = "DuneGrass", x = -106.1, z = -26.4, turn = 112, scale = 1.8 },
			{ before = "DuneGrass", x = -99.6, z = -5.2, turn = 159, scale = 1.8 },
			{ before = "DuneGrass", x = -97.8, z = 13.8, turn = 206, scale = 1.8 },
			{ before = "DuneGrass", x = -97, z = 33.4, turn = 253, scale = 1.8 },
			{ before = "DuneGrass", x = -95.7, z = 55.3, turn = 300, scale = 1.8 },
			{ before = "DuneGrass", x = -89.7, z = 78, turn = 347, scale = 1.8 },
			{ before = "DuneGrass", x = -68.3, z = 87.4, turn = 34, scale = 1.8 },
			{ before = "DuneGrass", x = -47.4, z = 93, turn = 81, scale = 1.8 },
			{ before = "DuneGrass", x = -28.1, z = 98, turn = 128, scale = 1.8 },
			{ before = "DuneGrass", x = -8.9, z = 101.8, turn = 175, scale = 1.8 },
			{ before = "Shells", x = 9.7, z = 110.4, turn = 185 },
			{ before = "Shells", x = 53.9, z = 101.3, turn = 316 },
			{ before = "Shells", x = 95.4, z = 77.3, turn = 87 },
			{ before = "Shells", x = 93.6, z = 26.8, turn = 218 },
			{ before = "Shells", x = 101.1, z = -58.3, turn = 120 },
			{ before = "Shells", x = 76.1, z = -101, turn = 251 },
			{ before = "Shells", x = -103.5, z = 20.1, turn = 317 },
			{ before = "Shells", x = -97.5, z = 65.8, turn = 88 },
			{ before = "Shells", x = -60.2, z = 92.7, turn = 219 },
			{ before = "Shells", x = -18.3, z = 103.6, turn = 350 },
			{ before = "ShoreRocksB", x = 25.2, z = 118.6, turn = 84, scale = 2.08 },
			{ before = "ShoreRocks", x = 87.5, z = 100.7, turn = 77, scale = 2.48 },
			{ before = "ShoreRocksB", x = 100.6, z = 36.6, turn = 70, scale = 2.88 },
			{ before = "ShoreRocks", x = 114.4, z = -18.1, turn = 63, scale = 2.08 },
			{ before = "ShoreRocksB", x = 102.4, z = -80, turn = 56, scale = 2.48 },
			{ before = "ShoreRocks", x = 46.9, z = -110.5, turn = 49, scale = 2.88 },
			{ before = "ShoreRocks", x = -70.8, z = -101.1, turn = 35, scale = 2.48 },
			{ before = "ShoreRocksB", x = -112.2, z = -54.7, turn = 28, scale = 2.88 },
			{ before = "ShoreRocks", x = -112.9, z = 5.9, turn = 21, scale = 2.08 },
			{ before = "ShoreRocksB", x = -104, z = 65, turn = 14, scale = 2.48 },
			{ before = "ShoreRocks", x = -56.8, z = 102.5, turn = 7, scale = 2.88 },
			{ before = "TidePool", x = 82.2, z = 97.9, turn = 40, scale = 1.4 },
			{ before = "TidePool", x = -100.6, z = 58.1, turn = 300, scale = 1.4 },
			{ before = "Seaweed", x = 38.9, z = 106.9, turn = 20, scale = 1.4 },
			{ before = "Seaweed", x = 105.7, z = 14.9, turn = 154, scale = 1.4 },
			{ before = "Seaweed", x = 107.7, z = -45.7, turn = 221, scale = 1.4 },
			{ before = "Seaweed", x = -101.5, z = -65.9, turn = 129, scale = 1.4 },
			{ before = "Seaweed", x = -109.5, z = -3.8, turn = 196, scale = 1.4 },
			-- Rubbish of the abandoned island: gone with the harbour (beach), the radio tower (hill), the wizard tower (cliff)
			{ before = "RustyBarrels", x = 14, z = -100, stage = 1, turn = 40, scale = 1.6 },
			{ before = "NetPile", x = -16, z = -104, stage = 1, turn = 15, scale = 1.6 },
			{ before = "NetPile", x = 47, z = -99, stage = 1, turn = 290, scale = 1.4 },
			{ before = "RubbleHeap", x = 42, z = 62, stage = 9, turn = 70, scale = 1.5 },
			{ before = "RubbleHeap", x = 70, z = 72, stage = 9, turn = 200, scale = 1.3 },
			{ before = "RustyBarrels", x = 68, z = 48, stage = 9, turn = 120, scale = 1.6 },
			{ before = "RubbleHeap", x = 84, z = -62, stage = 6, turn = 330, scale = 1.5 },
			{ before = "RubbleHeap", x = 64, z = -64, stage = 6, turn = 100, scale = 1.3 },
			{ before = "RustyBarrels", x = 90, z = -78, stage = 6, turn = 250, scale = 1.6 },
			-- Around the square, between the buildings and the lanes (radius 41.5)
			{ before = "BushDead", after = "Bush", x = 15.5, z = 38.5, stage = 4, turn = 30 },
			{ after = "FlowersWarm", x = 37.5, z = -15.5, stage = 4 },
			{ before = "BushDead", after = "Bush", x = 38.5, z = -15.5, stage = 4, turn = 120 },
			{ after = "FlowersCool", x = 15.5, z = -38.5, stage = 4 },
			{ before = "BushDead", after = "Bush", x = -30.8, z = -27.8, stage = 2, turn = 220 },
			{ after = "FlowersWarm", x = -41.3, z = -3.6, stage = 10 },
			{ before = "BushDead", after = "Bush", x = -34, z = 23.8, stage = 10, turn = 300 },
			{ after = "FlowersCool", x = -10.7, z = 40.1, stage = 13 },
			-- Trees
			{ before = "TreeDead", after = "Tree", x = 17, z = -84, stage = 1 },
			{ before = "TreeDead", after = "Tree", x = 18, z = -36, stage = 2, turn = 200 },
			{ before = "TreeDead", after = "Tree", x = -58, z = -42, stage = 3, turn = 70, scale = 1.1 },
			{ before = "PineDead", after = "Pine", x = -78, z = -40, stage = 3 },
			{ before = "TreeDead", after = "Tree", x = -82, z = -16, stage = 3, turn = 130 },
			{ before = "PineDead", after = "Pine", x = 66, z = -28, stage = 4, turn = 90 },
			{ before = "TreeDead", after = "Tree", x = 27, z = -54, stage = 8, turn = 300, scale = 1.15 },
			{ before = "PineDead", after = "Pine", x = 78, z = -12, stage = 11, scale = 1.2 },
			{ before = "PineDead", after = "Pine", x = 55, z = -50, stage = 8 },
			{ before = "TreeDead", after = "Tree", x = 70, z = 8, stage = 11, turn = 40 },
			{ before = "TreeDead", after = "Tree", x = -16, z = -84, stage = 4, turn = 160 },
			{ before = "PineDead", after = "Pine", x = -82, z = -64, stage = 4, scale = 1.2 },
			{ before = "TreeDead", after = "Tree", x = -62, z = -78, stage = 4, turn = 220 },
			{ before = "TreeDead", after = "Tree", x = -48, z = 52, stage = 7, turn = 20 },
			{ before = "TreeDead", after = "Tree", x = -62, z = 4, stage = 5, turn = 100, scale = 1.1 },
			{ before = "TreeDead", after = "Tree", x = -76, z = 16, stage = 5, turn = 250 },
			{ before = "PineDead", after = "Pine", x = -80, z = 44, stage = 5 },
			{ before = "PineDead", after = "Pine", x = 34, z = 54, stage = 9, scale = 1.1 },
			{ before = "PineDead", after = "Pine", x = 75, z = 75, stage = 9 },
			{ before = "PineDead", after = "Pine", x = 46, z = 76, stage = 9, scale = 0.9 },
			{ before = "PineDead", after = "Pine", x = 84, z = 30, stage = 9, scale = 1.15 },
			{ before = "TreeDead", after = "Tree", x = 22, z = 48, stage = 10, turn = 310 },
			{ before = "TreeDead", after = "Tree", x = 20, z = 74, stage = 12, turn = 30 },
			{ before = "PineDead", after = "Pine", x = -72, z = 84, stage = 13, scale = 1.2 },
			{ before = "PineDead", after = "Pine", x = -84, z = 68, stage = 13 },
			{ before = "TreeDead", after = "Tree", x = -22, z = 80, stage = 13, turn = 280, scale = 1.1 },
			{ before = "PineDead", after = "Pine", x = 44, z = -80, stage = 6, scale = 1.1 },
			{ before = "PineDead", after = "Pine", x = 52, z = -68, stage = 6, scale = 0.9 },
			{ before = "TreeDead", after = "Tree", x = -14, z = 70, stage = 14, turn = 80, scale = 1.2 },
			-- Bushes near the buildings
			{ before = "BushDead", after = "Bush", x = 9, z = -74, stage = 1 },
			{ before = "BushDead", after = "Bush", x = -32, z = -50, stage = 2, turn = 90 },
			{ before = "BushDead", after = "Bush", x = -52, z = -64, stage = 2 },
			{ before = "BushDead", after = "Bush", x = -72, z = -26, stage = 3, turn = 90 },
			{ before = "BushDead", after = "Bush", x = -51, z = -27, stage = 3, turn = 180 },
			{ before = "BushDead", after = "Bush", x = 20, z = -44, stage = 8 },
			{ before = "BushDead", after = "Bush", x = 68, z = 35, stage = 4, turn = 180 },
			{ before = "BushDead", after = "Bush", x = 52, z = 36, stage = 4 },
			{ before = "BushDead", after = "Bush", x = 61, z = 14, stage = 11, turn = 90 },
			{ before = "BushDead", after = "Bush", x = -46, z = -86, stage = 4 },
			{ before = "BushDead", after = "Bush", x = 60, z = -14, stage = 7, turn = 90 },
			{ before = "BushDead", after = "Bush", x = -60, z = 24, stage = 7, turn = 90 },
			{ before = "BushDead", after = "Bush", x = -66, z = 32, stage = 5, turn = 90 },
			{ before = "BushDead", after = "Bush", x = -56, z = -6, stage = 10 },
			{ before = "BushDead", after = "Bush", x = 26, z = -65, stage = 8 },
			{ before = "BushDead", after = "Bush", x = -13, z = -48, stage = 12, turn = 180 },
			{ before = "BushDead", after = "Bush", x = -34, z = 66, stage = 13, turn = 90 },
			{ before = "BushDead", after = "Bush", x = 60, z = -50, stage = 6 },
			{ before = "BushDead", after = "Bush", x = 34, z = 40, stage = 14 },
			-- Rocks stay
			{ before = "RockTall", x = 30, z = -80, y = 0, blocks = { "MossRockA" } },
			{ before = "RockTall", x = -80, z = 0, y = 0, turn = 90, scale = 1.1, blocks = { "MossRockB" } },
			{ before = "RockFlat", x = 55, z = -59, turn = 30 },
			{ before = "RockFlat", x = -86, z = 30, turn = 80 },
			{ before = "RockFlat", x = 26, z = 62, turn = 140 },
			{ before = "RockTall", x = 55, z = -119, y = -3.4, turn = 60, scale = 1.5 },
			{ before = "RockFlat", x = 47, z = -122, y = -4, turn = 10, scale = 1.4 },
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
			{ before = "Wreckage", x = 44, z = -18, stage = 8, turn = 200 },
			{ before = "Driftwood", x = 104, z = -10, stage = 11, turn = 80 },
			{ before = "Wreckage", x = -54, z = -98, stage = 4, turn = 250 },
			{ before = "Driftwood", x = -70, z = -96, stage = 4, turn = 160 },
			{ before = "Driftwood", x = -103, z = -40, stage = 5, turn = 100 },
			{ before = "Wreckage", x = 30, z = 72, stage = 10, turn = 60 },
			{ before = "Driftwood", x = 53, z = -103, stage = 12, turn = 340 },
			{ before = "Driftwood", x = 10, z = 103, stage = 13, turn = 10 },
			{ before = "FenceOld", after = "FenceNew", x = -20, z = -70, y = 0, stage = 4, blocks = { "FallenFenceA" } },
			-- Your own boat: the same fishing boat that lies at the jetty of every Story stage
			{ before = "StoryBoat", x = -8.8, z = -122, y = -4, texture = StoryMapModels.textures.StoryMapD, blocks = { "OldRowboat", "RowboatSeat" } },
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
			{ x = 15, z = -56, radius = 9.5 }, -- campfire
			{ x = -5.6, z = -54, radius = 5 }, -- lucky wheel
			{ x = 45.5, z = 0, radius = 12.5 }, -- keeper's house
			{ x = 39.1, z = 16.6, radius = 8.5 }, -- finds corner
			{ x = 60, z = 60, radius = 14 }, -- radio tower
			{ x = 36, z = 28, radius = 5 }, -- lane to the hill
			{ x = 44, z = 29, radius = 5 },
			{ x = 52, z = 29.5, radius = 5 },
			{ x = 35, z = -29, radius = 5 }, -- lane to the cliff
			{ x = 43, z = -31, radius = 5 },
			{ x = 51, z = -33, radius = 5 },
			{ x = 59, z = -35, radius = 5 },
			{ x = 42, z = -46, radius = 10.5 }, -- potion hut
		} :: { { x: number, z: number, radius: number } },
	},
	lanterns = {
		-- Lantern1..16: upgrades needed before it stands straight and burns
		stages = { 1, 1, 7, 7, 1, 1, 3, 4, 11, 5, 13, 9, 6, 7, 10, 3 },
		burning = { 1, 4, 5, 6, 7 }, -- these already burn on the abandoned island
		lean = 11, -- degrees the old ones lean at most
		brightness = 1.2,
		dim = 0.3, -- 0..1: part of the glass colour that is taken away (it would turn white)
		offColor = Color3.fromRGB(52, 56, 66),
	},

	-- The ghost fisherman by the lighthouse door (lobby/client/GhostFisher): talk to him to restore the
	-- island (UpgradeMenuController, the server checks the distance in UpgradeService)
	fisher = {
		model = "GhostFisher",
		position = v(-6, 0, -14), -- the middle of his crate, on the ground (tools/generate_lobby.py reads this line)
		turn = 0, -- degrees: 0 = he looks south, to the campfire and the harbour
		transparency = 0.22,
		distance = 90, -- studs from the camera: further away he stands still
		hover = 0.06, -- studs up and down
		hoverSpeed = 1.2, -- radians per second
		lookRange = 20, -- studs: closer than this he looks at you
		lookAngle = 50, -- degrees he turns his head at most
		light = { color = Color3.fromRGB(125, 220, 255), range = 9, brightness = 0.25 },
		promptDistance = 10, -- studs
		menuDistance = 18, -- studs: walk further away and his menu closes; the server allows 4 more
		greetDistance = 16, -- studs: closer than this he says something
		talkTime = 5, -- seconds a line stays
		lines = { -- what he says when you come near; {next} = the next upgrade
			"Ahoy, wachter. Dit eiland was ooit prachtig...",
			"Kom maar praten, dan zeg ik wat er hersteld moet worden.",
			"Als je genoeg coins hebt: {next}. Dat zou mooi zijn.",
			"Ik vis hier al honderd jaar. Er bijt nooit wat.",
		},
		doneLines = { -- after the last upgrade
			"Het eiland is weer heel. Dank je, wachter.",
			"Kijk die toren eens stralen. Nu kan ik rusten.",
		},
	},

	-- The crow trader on the perch of the Kraaienmarkt (lobby/client/CrowTrader): rolls attachments
	-- again for Schroot (CrowMarketController; the server checks it in RerollService)
	crow = {
		model = "CrowTrader",
		offset = v(-0.15, 5.7, -2.85), -- from the Garden spot: on the perch (k 19 of the stall at 0.3)
		distance = 90, -- studs from the camera: further away he stands still
		lookRange = 22, -- studs: closer than this he looks at you
		lookAngle = 70, -- degrees he turns his head at most
		promptDistance = 10, -- studs
		menuDistance = 16, -- studs: walk further away and the menu closes (the server allows Reroll.distance)
		greetDistance = 14, -- studs: closer than this he says something
		talkTime = 4, -- seconds a line stays
		speechForward = 4, -- studs his note hangs towards you: in front of the awning and its lamps
		hopEvery = 6, -- seconds between his little hops and head tilts (on average)
		flapTime = 0.9, -- seconds his wings flap during a reroll
		lines = {
			"Kraa! Glimmende spullen, eerlijke prijzen... nou ja, bijna eerlijk.",
			"Schroot? Geef maar hier. Ik maak er iets moois van. Of niet.",
			"Soms beter, soms slechter, wachter. Zo gaat dat op de markt.",
			"Mijn nest ligt vol schatten. Wil je ook iets laten veranderen?",
		},
		menuLines = { -- in his menu, with an attachment chosen
			"Kraa! Mooi spul. Zal ik er eens flink aan schudden?",
			"Hm, glimt best aardig. Maar het kan vast beter.",
			"Schroot erbij en we zien wel. Kraa!",
		},
		winLines = { "Kraa! Wat een vangst!", "Die glimt! Goed gedaan." },
		loseLines = { "Kraa... pech. Nog eens?", "Hm, niet je dag. Mijn Schroot wel." },
	},

	-- The wizard in front of his tower on the cliff (lobby/client/Wizard): enchants attachments
	-- (lobby/server/WizardService, Config/Enchantments). He looks at you, leans on his staff, his orb
	-- floats; after an enchantment he raises his staff.
	wizard = {
		model = "Wizard",
		offset = v(0, 0.8, 5), -- from the CliffCannon spot: on the rune circle in front of the door (voxel j 12.5 at 0.4)
		distance = 90, -- studs from the camera: further away he stands still
		lookRange = 22, -- studs: closer than this he looks at you
		lookAngle = 60, -- degrees he turns his head at most
		promptDistance = 10, -- studs
		menuDistance = 16, -- studs: walk further away and the menu closes (the server allows Enchantments.distance)
		greetDistance = 14, -- studs: closer than this he says something
		talkTime = 4, -- seconds a line stays
		castTime = 1.4, -- seconds his staff stays up after an enchantment
		lines = {
			"Ah, de wachter. Zoek je een beetje magie voor je wapen?",
			"Vuur, ijs, bliksem... wat het wordt, weet zelfs ik niet.",
			"Breng Schroot, dan breng ik de sterren naar je attachments.",
			"Een volle plek moet eerst leeg. Zo werkt magie nu eenmaal.",
		},
		menuLines = { -- in his menu, with an attachment chosen
			"Spreek de sterren niet tegen. Zij kiezen de betovering.",
			"Leg hem in de cirkel en houd je hoed vast.",
			"Ik voel iets... of het was mijn soep.",
		},
		castLines = { "Abracadabra... daar gaat ie!", "De sterren hebben gesproken.", "Voel je die tinteling?" },
		strongLines = { "Ho! Dat is krachtige magie!", "Zelden zo'n sterke betovering gezien." },
		removeLines = { "Weg is weg. De plek is weer vrij.", "Poef! Leeg." },
	},

	-- The frog behind the cauldron of the potion hut (lobby/client/FrogBrewer): sells potions
	-- (PotionMenuController; the server checks it in PotionShopService)
	brewer = {
		model = "FrogBrewer",
		offset = v(0, 1.6, -3.5), -- from the PotionHut spot: on the crate behind the cauldron
		scale = 1.5, -- times the size of the model: else he disappears behind the cauldron
		distance = 90, -- studs from the camera: further away he stands still
		lookRange = 22, -- studs: closer than this he looks at you
		lookAngle = 60, -- degrees he turns his head at most
		promptDistance = 10, -- studs
		menuDistance = 16, -- studs: walk further away and the menu closes (the server allows Potions.distance)
		greetDistance = 14, -- studs: closer than this he says something
		talkTime = 4, -- seconds a line stays
		speechForward = 3, -- studs his note hangs towards you
		hopEvery = 7, -- seconds between his little hops (on average)
		stirSpeed = 1.7, -- radians per second his spoon goes round
		brewTime = 1.2, -- seconds he stirs fast after a sale, with a burst of bubbles
		bubblesPerSecond = 5,
		bubbleColor = Color3.fromRGB(196, 140, 255), -- the brew, while nothing is sold
		lines = {
			"Kwaak! Dorst, wachter? Ik heb iets sterkers dan regenwater.",
			"Een slok geluk, een slok kracht... maar nooit twee tegelijk!",
			"Hoe groter de fles, hoe langer het werkt.",
			"Het recept? Geheim. Er zit geen kikker in, dat beloof ik.",
		},
		soldLines = { "Kwaak! Proost, wachter!", "Goed schudden voor gebruik.", "Dat gaat borrelen!" },
	},

	-- The notice board with assignments on the square, beside the lane to the harbour; readable from both
	-- sides (lobby/client/QuestBoardController). Old and broken until the upgrade Quests.upgradeId.
	questBoard = {
		model = "QuestBoard",
		old = "QuestBoardOld",
		position = v(7, 0, -32.5), -- its feet (tools/generate_lobby.py reads this line and the next)
		turn = 168, -- degrees: its front looks at the lighthouse
		light = { color = Color3.fromRGB(255, 190, 105), range = 10, brightness = 0.3, at = v(0, 4.6, -1.2) },
		markHeight = 8.6, -- studs: the "!" above it when a reward is waiting
	},

	-- The Robux shop: a boat along the beach beside the harbour, its counter towards the island, and next
	-- to it the board with the names of supporters (lobby/client/ShopBoatController). There from the start.
	shopBoat = {
		model = "ShopBoat",
		keeper = "ShopOtter",
		position = v(27, -5, -120), -- its keel (tools/generate_lobby.py reads this line and the next)
		turn = 180, -- degrees
		keeperOffset = v(1.6, 4, 0.2), -- from its keel: on the box behind the counter
		keeperScale = 1.5,
		promptAt = v(1.6, 7, -3.6),
		promptDistance = 11, -- studs
		distance = 90, -- studs from the camera: further away the otter stands still
		lookAngle = 60, -- degrees he turns his head at most
		greetDistance = 17, -- studs: closer than this he says something
		talkTime = 4.5, -- seconds a line stays
		speechHeight = 2.6, -- studs above the counter
		speechForward = 6, -- studs his note hangs towards you: in front of the awning
		light = { color = Color3.fromRGB(255, 200, 130), range = 13, brightness = 0.3, at = v(1.6, 10, -4.5) },
		lines = {
			"Ahoi, wachter! Kijken kost niets.",
			"Bij mij geen geluk of pech: je krijgt precies wat je ziet.",
			"Coins? Die verkoop ik niet. Die verdien je zelf, stoere wachter!",
			"Een krab, een meeuw, een kraken... ze willen allemaal met je mee.",
			"Vraag het eerst even thuis, hè? Robux zijn echt geld.",
		},
		soldLine = "Dankjewel, wachter! Veel plezier ermee!",
	},
	supportBoard = {
		model = "SupportBoard",
		position = v(39, -1.7, -106), -- its feet (tools/generate_lobby.py reads this line and the next)
		turn = 127, -- degrees: its front looks at the lane to the harbour
		light = { color = Color3.fromRGB(255, 200, 130), range = 9, brightness = 0.25, at = v(0, 6, -2.5) },
	},

	-- The finds corner (vondstenhoek) on the east side of the square: a shelter with a cabinet for the 15
	-- finds of the Story and a chart of its islands (lobby/client/FindsCornerController, Config/Finds).
	-- Worn until the upgrade Finds.restoredBy; works from the start.
	findsCorner = {
		model = "FindsCorner",
		old = "FindsCornerOld",
		position = v(39.1, 0, 16.6), -- its floor (tools/generate_lobby.py reads this line and the next)
		turn = 67, -- degrees: its front looks at the lighthouse
		light = { color = Color3.fromRGB(255, 205, 140), range = 11, brightness = 0.22, oldBrightness = 0.15, at = v(0, 6.2, -2.4) },
		markHeight = 11.6, -- studs: the "!" above it when there is a new find
	},

	-- The lucky wheel right against the lane to the square (between two lanterns), across from the campfire (lobby/client/WheelController):
	-- everyone walks past it. Worn until the upgrade Wheel.restoredBy; works from the start.
	luckyWheel = {
		model = "LuckyWheel",
		old = "LuckyWheelOld",
		position = v(-5.6, 0, -54), -- its feet (tools/generate_lobby.py reads this line and the next)
		turn = 280, -- degrees: its front looks at the lane and the place where you start
		axle = v(0, 5, -0.8), -- the middle of the wheel, from its feet (as in assets/blender/island_shapes_j.py)
		light = { color = Color3.fromRGB(255, 190, 105), range = 12, brightness = 0.1, at = v(0, 6, -3) },
		markHeight = 11.4, -- studs: the "!" above it when a spin is waiting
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
