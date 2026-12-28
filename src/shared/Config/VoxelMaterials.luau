--!strict
-- The voxel look of the ground, walls and sea in every place. Every material below gets a texture of
-- small blocks instead of the realistic one of Roblox (common/client/VoxelMaterialsController). The
-- textures are grey, so the colour of a part stays what it is; they are drawn by
-- tools/generate_voxel_textures.py (assets/textures). One picture is 8 x 8 voxels.

export type Pattern = { texture: string, studs: number } -- studs per picture: 8 = voxels of one stud

local VoxelMaterials = {
	patterns = {
		Soil = { texture = "rbxassetid://133106614028956", studs = 8 },
		Rock = { texture = "rbxassetid://103506129045707", studs = 8 },
		Brick = { texture = "rbxassetid://82302929413558", studs = 8 },
		Cobble = { texture = "rbxassetid://71747965380364", studs = 8 },
		Planks = { texture = "rbxassetid://123239350303015", studs = 8 },
		Plates = { texture = "rbxassetid://114741583700087", studs = 8 },
		Tiles = { texture = "rbxassetid://71195744962239", studs = 8 },
		Lava = { texture = "rbxassetid://129413674864560", studs = 8 },
		Weave = { texture = "rbxassetid://133106614028956", studs = 4 },
	} :: { [string]: Pattern },

	particle = "rbxassetid://110980657003337", -- one block (assets/textures/cube.png): the picture of every spark, flame and puff of smoke

	-- Material -> pattern. SmoothPlastic, Plastic, Neon and Glass stay as they are.
	materials = {
		Grass = "Soil", LeafyGrass = "Soil", Sand = "Soil", Ground = "Soil", Mud = "Soil", Snow = "Soil", Asphalt = "Soil", Salt = "Soil",
		Rock = "Rock", Slate = "Rock", Basalt = "Rock", Granite = "Rock", Limestone = "Rock", Sandstone = "Rock", Ice = "Rock", Glacier = "Rock",
		Brick = "Brick", Cobblestone = "Cobble", Pebble = "Cobble",
		Wood = "Planks", WoodPlanks = "Planks",
		Metal = "Plates", DiamondPlate = "Plates", CorrodedMetal = "Plates", Foil = "Plates",
		Concrete = "Tiles", Pavement = "Tiles", Marble = "Tiles",
		CrackedLava = "Lava", Fabric = "Weave",
	} :: { [string]: string },

	-- The sea and other water: parts with one of these names and one of these materials get moving voxels on top, and around the camera
	-- blocks go up and down like waves.
	sea = {
		names = { "Sea", "WaterTop", "Swamp", "Electric", "Shallows", "Slime" },
		materials = { Enum.Material.Glass, Enum.Material.SmoothPlastic }, -- (in some Defense maps the "Sea" is sand or ice)
		texture = "rbxassetid://130173558782896",
		layers = { -- two pictures that slide over each other (studs per second); mix: from the colour of the
			-- water towards white, or below 0 towards black
			{ studs = 48, mix = 0.45, transparency = 0.45, speed = Vector2.new(1.1, 0.5) },
			{ studs = 32, mix = -0.35, transparency = 0.35, speed = Vector2.new(-0.6, 0.9) },
		},
		waves = {
			cell = 15, -- one block per this many studs
			around = 6, -- cells from the camera, to each side
			height = 0.55, -- studs up and down
			time = 3.4, -- seconds for one wave
			reach = 60, -- studs between two crests
			rise = 0.1, -- studs above the sea in the middle of a wave
			transparency = 0.35,
			lighter = 0.35, -- towards white, from the colour of the sea
		},
	},
}

return VoxelMaterials
