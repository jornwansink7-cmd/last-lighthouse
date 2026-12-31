--!strict
-- Voxel models (Config/ExpeditionMeshParts, made by assets/blender/expedition_map_shapes_*.py) for the
-- Schrootexpeditie maps of tools/generate_expedition_maps.py. A map says which model goes where:
--   Map.Props.<model id>   a marker part at the model's feet (its look direction is the model's front);
--                          the blocks inside are the placeholder and stay for collisions
--   a part with a StringValue "Model" (Map.Loot, Map.Extraction): the model stands on the part's bottom;
--                          Vector3Value "Fit" = the part size it was drawn for (it is stretched to this one),
--                          NumberValue "Sink" = studs its feet are below that bottom
-- expedition/client/ExpeditionMapModelsController lays them there. A model that is not imported yet
-- keeps its blocks.

local ExpeditionMapModels = {
	-- texture of the Studio import of each set (empty until imported)
	textures = {
		ExpMapA = "rbxassetid://115810920173153", -- assets/models/expedition/ExpMapA.fbx: suburb, plus the scrap, plants and street things of every map
		ExpMapB = "rbxassetid://101416480841561", -- assets/models/expedition/ExpMapB.fbx: factory
		ExpMapC = "rbxassetid://123848639189666", -- assets/models/expedition/ExpMapC.fbx: army base
		ExpMapD = "rbxassetid://139023907976706", -- assets/models/expedition/ExpMapD.fbx: jetty, hanging lamps and scum of every map
		ExpMapE = "rbxassetid://115810920173153", -- assets/models/expedition/ExpMapE.fbx: the signal rocket (texture of ExpMapA, its colours are the same)
	} :: { [string]: string },
	-- which set a model belongs to (not listed = ExpMapA)
	sets = {} :: { [string]: string },
	searched = "Empty", -- "<model id>Empty" is how something looks once it was searched (attribute "Searched")
	-- Street lamps with a BoolValue "Flicker": now and then the light stutters.
	flicker = {
		on = { 2, 9 }, -- seconds it burns, picked between these
		off = { 0.04, 0.35 }, -- seconds it is out
		blinks = { 2, 6 }, -- times it goes out before it burns again
		dark = Color3.fromRGB(70, 62, 50), -- colour of the lamp while it is out
	},
}

local SET_B = { -- assets/blender/expedition_map_shapes_b.py, the names of ROLES there
	"MachineHall", "AssemblyHall", "Warehouse", "BoilerHouse", "Office", "Workshop",
	"GateHouse", "ContainerOpen", "ContainerOpenB", "ContainerRed", "ContainerBlue", "ContainerGrey",
	"Chimney", "HarbourCrane", "Silos", "GasTank", "PipeRack", "Conveyor",
	"CoalHeap", "FreightWagon", "TankWagon", "ShuntLoco", "Rails", "RailBuffer",
	"ForkliftWreck", "ForkliftWreckEmpty", "TruckWreck", "TruckWreckEmpty", "ToxicBarrels", "ToxicPipe",
	"FenceChain", "FactoryGate", "FloodLight", "FloodLightBroken", "CableSpool", "PalletStack",
	"BridgeRail",
}
local SET_C = { -- assets/blender/expedition_map_shapes_c.py
	"Lab", "Hangar", "Barracks", "BarracksB", "Headquarters", "Garage",
	"Tent", "ControlTower", "PlaneFront", "PlaneTail", "PlaneWing", "HeliWreck",
	"RadarDish", "WatchTower", "WatchTowerBroken", "TankWreck", "TankWreckEmpty", "JeepWreck",
	"JeepWreckEmpty", "ArmyTruck", "ArmyTruckEmpty", "Sandbags", "Hedgehog", "RazorWire",
	"MissileLauncher", "Generator", "AmmoStack", "FlagPole", "CamoNet", "MineSign",
	"ArmyGate", "LabVent",
}
local SET_D = { "ExpJetty", "ExpJettyPile", "HangLamp", "ScumDark", "ScumFoam" } -- assets/blender/expedition_map_shapes_d.py
-- assets/blender/expedition_map_shapes_e.py
local SET_E = { "SignalRocket", "SignalFlame", "SignalStar", "SignalParachute", "SignalSparkRed", "SignalSparkGold", "SignalPuff" }
for _, id in SET_E do
	ExpeditionMapModels.sets[id] = "ExpMapE"
end
for _, id in SET_D do
	ExpeditionMapModels.sets[id] = "ExpMapD"
end
for _, id in SET_B do
	ExpeditionMapModels.sets[id] = "ExpMapB"
end
for _, id in SET_C do
	ExpeditionMapModels.sets[id] = "ExpMapC"
end

-- The texture for a model ("" when its set is not imported).
function ExpeditionMapModels.textureOf(modelId: string): string
	return ExpeditionMapModels.textures[ExpeditionMapModels.sets[modelId] or "ExpMapA"] or ""
end

return ExpeditionMapModels
