--!strict
-- Voxel models (Config/StoryMeshParts, made by assets/blender/story_map_shapes_*.py) that dress the
-- new Story maps of tools/generate_story_maps.py. A map has a folder Map.Props with one marker part
-- per model: the marker is named after the model and stands at its feet (its look direction is the
-- model's front, -Z); the blocks inside the marker are the placeholder. story/client/
-- StoryMapModelsController lays the model there and hides the blocks once it has loaded; they stay
-- for collisions. The shared models (StoryMapD) work the other way round: a CFrameValue named after
-- the model lies inside a block model (a chest, a lantern, the boat); a Vector3Value "Scale" in it stretches
-- the model. A model that is not in StoryMeshParts yet (not imported) keeps its blocks.

local StoryMapModels = {
	-- texture of the Studio import of each set (empty until imported)
	textures = {
		StoryMapA = "rbxassetid://109436023106595", -- assets/models/story/StoryMapA.fbx: Story stages 2-5
		StoryMapB = "rbxassetid://122802537561351", -- assets/models/story/StoryMapB.fbx: Story stages 6-10
		StoryMapC = "rbxassetid://100271348403007", -- assets/models/story/StoryMapC.fbx: Story stages 11-15
		StoryMapD = "rbxassetid://107231245339651", -- assets/models/story/StoryMapD.fbx: shared by every stage
		StoryMapE = "rbxassetid://136415258507530", -- assets/models/story/StoryMapE.fbx: buildings of stages 1 and 8
		StoryMapF = "rbxassetid://133940824203882", -- assets/models/story/StoryMapF.fbx: the town of stage 10
		StoryMapG = "rbxassetid://139042059341069", -- assets/models/story/StoryMapG.fbx: small things (Config/BlockModels)
		StoryMapH = "rbxassetid://100226853805395", -- assets/models/story/StoryMapH.fbx: planks, walks, ropes, stones, tables, lamps and the rest of BlockModels
		StoryMapI = "rbxassetid://98751296441723", -- assets/models/story/StoryMapI.fbx: the survivors, footprints, float
		StoryMapJ = "rbxassetid://133940824203882", -- assets/models/story/StoryMapJ.fbx: same colours as StoryMapF, so its texture fits
		StoryMapK = "rbxassetid://103594234963263", -- assets/models/story/StoryMapK.fbx: the sewer of stage 10 (own colours for the slime)
	} :: { [string]: string },
	-- which set each model belongs to
	sets = {} :: { [string]: string },
}

local SET_A = { -- assets/blender/story_map_shapes_a.py, the names of ROLES there
	"RadioHut", "RadioMast", "SeagullNest", "BeachWreck", -- stage 2
	"Mangrove", "Reeds", "StiltHouse", -- stage 3
	"Wreck", "WreckBow", "SeaAnchor", -- stage 4
	"GhostShip", "Gravestone", "DeadTree", "Chapel", -- stage 5
}
for _, id in SET_A do
	StoryMapModels.sets[id] = "StoryMapA"
end

local SET_B = { -- assets/blender/story_map_shapes_b.py
	"MineEntrance", "MineSupport", "MineCart", "CaveCrystal", -- stage 6
	"IceShip", "PolarTent", "SnowFlag", "IceSpikes", -- stage 7
	"FortTower", "PirateCannon", "PirateTree", "SkullStone", -- stage 8
	"AntennaMast", "RadioShack", "GlowCoral", "LagoonHut", -- stage 9
	"TownHouseA", "TownHouseB", "TownWreck", "SewerPipe", -- stage 10
}
for _, id in SET_B do
	StoryMapModels.sets[id] = "StoryMapB"
end

local SET_C = { -- assets/blender/story_map_shapes_c.py
	"MushroomTall", "MushroomMid", "MushroomGlow", "RottenLog", "MushroomHut", "SignalMast", -- stage 11
	"StormGenerator", "LightningRod", "StormStone", "WeatherStation", "WeatherVane", -- stage 12
	"MeasurePost", "Observatory", "BasaltColumns", "LavaVent", "BurntTree", -- stage 13
	"LanternHouse", "MistStone", "Outlook", "MistWillow", "MistReeds", "OldRowboat", -- stage 14
	"Warehouse", "HarborCrane", "CrateStack", "Bollard", "FortWall", "HavenTower", "FortCell", "FortWell", "FortCannon", -- stage 15
}
for _, id in SET_C do
	StoryMapModels.sets[id] = "StoryMapC"
end

local SET_D = { -- assets/blender/story_map_shapes_d.py: shared by every stage
	"Cupboard", "CupboardBlue", "Chest", "Drawer", "Crate", "Barrel", "StoryLantern", "PierPiles", "PierDeck", "PalmTall", "PalmBent", "StoryBoat",
}
for _, id in SET_D do
	StoryMapModels.sets[id] = "StoryMapD"
end

local SET_E = { -- assets/blender/story_map_shapes_e.py: buildings you walk into (floor plans in story_buildings_plan.py)
	"FisherHouse", "FisherHouseBlue", "FisherHouseRuin", "NetShed", "HarbourMaster", "VillageWell", "DryingRack", "BeachRowboat", "HavenFlag", -- stage 1
	"PirateHut", "PirateHutRum", "PirateFlag", "PirateFire", "GoldPile", "PirateFort", "FortGate", -- stage 8
}
for _, id in SET_E do
	StoryMapModels.sets[id] = "StoryMapE"
end

local SET_F = { -- assets/blender/story_map_shapes_f.py: stage 10
	"TownShop", "TownPharmacy", "TownPost", "TownBakery", "TownHomeA", "TownHomeB", "TownHomeRuin", "TownHomeD",
	"Fountain", "SewerGate", "SewerGrate", "TownBench", "TownPlanter", "StreetWeeds", "PumpStation",
}
for _, id in SET_F do
	StoryMapModels.sets[id] = "StoryMapF"
end

local SET_G = { -- assets/blender/story_map_shapes_g.py: laid over parts by BlockModelsController
	"ItemAntenna", "ItemBattery", "ItemSpeaker", "ItemKey", "ItemBackpack", "ItemSpyglass", "ItemLever", "ItemSwitch", "ItemPadlock", "ItemBrazier",
	"ItemRadio", "ItemScroll", "ItemPage", "ItemBucket",
}
for _, id in SET_G do
	StoryMapModels.sets[id] = "StoryMapG"
end

local SET_H = { -- assets/blender/story_map_shapes_h.py: Block* laid over parts by BlockModelsController, the rest by CFrameValues
	"BlockMound", "BlockPlank", "BlockPlankZ", "BlockStone", "BlockWallStone", "BlockDoor", "BlockShipDoor", "BlockFrame",
	"BlockNote", "BlockCloud", "BlockMark", "BlockLamp", "BlockGateBar", "BlockGateBeam", "BlockLiftFloor", "WalkPlain",
	"WalkPiles", "WalkDeck", "HangPlank", "BridgePile", "RopePost", "RopeSpan", "RopeSag", "MapTable",
	"PlainTable", "WoodBench", "Campfire", "BedrollRed", "BedrollGreen", "StandingStone", "LeverStand", "MineTrack",
	"CallPost", "CookPot", "FishingRod", "Tripod", "CeilingLamp", "JettyLamp", "BoulderA", "BoulderB",
	"GateArch",
}
for _, id in SET_H do
	StoryMapModels.sets[id] = "StoryMapH"
end

local SET_I = { -- assets/blender/story_map_shapes_i.py: Config/Survivors and BlockModels
	"SurvivorMara", "SurvivorBram", "SurvivorIlse", "SurvivorTobias", "SurvivorNoor", "PrintLeft", "PrintRight", "Bobber",
}
for _, id in SET_I do
	StoryMapModels.sets[id] = "StoryMapI"
end

local SET_J = { -- assets/blender/story_map_shapes_j.py: more of the town of stage 10
	"FrontSteps", "FrontHotel", "FrontFish", "FrontHoist", "FrontRuin", "FrontBurnt", "StallRed", "StallBlue", "StallBroken",
	"HandCart", "TownTram", "TramRails", "FallenStatue", "WashLine", "LampLine", "TownRubble", "TownBarrier", "TownVan", "BurntCar",
	"TownTree", "TownTreeDry", "TownBush", "TownPuddle", "SignMug", "SignAnchor", "QuayCrane", "SunkBoat", "FishCrates",
}
for _, id in SET_J do
	StoryMapModels.sets[id] = "StoryMapJ"
end

local SET_K = { -- assets/blender/story_map_shapes_k.py: the sewer of stage 10
	"ArcadeBay", "ArcadeBayLeft", "ArcadeBayRight", "SewerStair", "SewerStairLeft", "SlimeOutlet", "SlimeGutter", "BarTunnel", "BarTunnelLow",
	"SewerPump", "RiserValve", "RiserPipe", "WheelFrame", "HallGate", "TunnelRib", "SlopePipe", "WallLamp", "SignDanger", "SignSlime", "SewerJunk",
	-- moved by story/client/SewerFlowController, SewerSlimeTile by BossSpecialFx
	"WaterWheel", "SlimeWaves", "SlimeBubble", "SlimeBlob", "SlimeDrop", "SlimeBarrel", "SewerRatling", "SewerSlimeTile",
}
for _, id in SET_K do
	StoryMapModels.sets[id] = "StoryMapK"
end

-- The texture for a model ("" when its set is not imported).
function StoryMapModels.textureOf(modelId: string): string
	local set = StoryMapModels.sets[modelId]
	return if set then StoryMapModels.textures[set] or "" else ""
end

return StoryMapModels
