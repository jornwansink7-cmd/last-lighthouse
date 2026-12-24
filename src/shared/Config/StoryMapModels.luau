--!strict
-- Voxel models (Config/StoryMeshParts, made by assets/blender/story_map_shapes_*.py) that dress the
-- new Story maps of tools/generate_story_maps.py. A map has a folder Map.Props with one marker part
-- per model: the marker is named after the model and stands at its feet (its look direction is the
-- model's front, -Z); the blocks inside the marker are the placeholder. story/client/
-- StoryMapModelsController lays the model there and hides the blocks once it has loaded; they stay
-- for collisions. A model that is not in StoryMeshParts yet (not imported) keeps its blocks.

local StoryMapModels = {
	-- texture of the Studio import of each set (empty until imported)
	textures = {
		StoryMapA = "rbxassetid://109436023106595", -- assets/models/story/StoryMapA.fbx: Story stages 2-5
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

-- The texture for a model ("" when its set is not imported).
function StoryMapModels.textureOf(modelId: string): string
	local set = StoryMapModels.sets[modelId]
	return if set then StoryMapModels.textures[set] or "" else ""
end

return StoryMapModels
