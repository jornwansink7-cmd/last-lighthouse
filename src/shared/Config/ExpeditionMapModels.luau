--!strict
-- Voxel models (Config/ExpeditionMeshParts, made by assets/blender/expedition_map_shapes_*.py) for the
-- Schrootexpeditie maps of tools/generate_expedition_maps.py. A map says which model goes where:
--   Map.Props.<model id>   a marker part at the model's feet (its look direction is the model's front);
--                          the blocks inside are the placeholder and stay for collisions
--   a part with a StringValue "Model" (Map.Loot, Map.Extraction): the model stands on the part's bottom
-- expedition/client/ExpeditionMapModelsController lays them there. A model that is not imported yet
-- keeps its blocks.

local ExpeditionMapModels = {
	texture = "", -- assets/models/expedition/ExpMapA.fbx (empty until imported)
	searched = "Empty", -- "<model id>Empty" is how something looks once it was searched (attribute "Searched")
	-- Street lamps with a BoolValue "Flicker": now and then the light stutters.
	flicker = {
		on = { 2, 9 }, -- seconds it burns, picked between these
		off = { 0.04, 0.35 }, -- seconds it is out
		blinks = { 2, 6 }, -- times it goes out before it burns again
		dark = Color3.fromRGB(70, 62, 50), -- colour of the lamp while it is out
	},
}

return ExpeditionMapModels
