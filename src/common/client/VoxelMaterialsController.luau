--!strict
-- Gives every ground and wall material its voxel texture (Config/VoxelMaterials), on this client. The
-- MaterialVariants are in the place (src/world/VoxelMaterials.model.json, made by
-- tools/generate_voxel_textures.py), because a script of the game may not make them.

local MaterialService = game:GetService("MaterialService")

local VoxelMaterialsController = {}

function VoxelMaterialsController:Init()
	local folder = MaterialService:WaitForChild("Voxel", 10)
	if not folder then
		warn("[VoxelMaterials] MaterialService.Voxel is missing: the ground keeps the textures of Roblox")
		return
	end
	for _, variant in folder:GetChildren() do
		if variant:IsA("MaterialVariant") then
			MaterialService:SetBaseMaterialOverride(variant.BaseMaterial, variant.Name)
		end
	end
end

return VoxelMaterialsController
