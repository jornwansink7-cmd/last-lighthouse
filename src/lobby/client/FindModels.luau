--!strict
-- The voxel models of the finds corner (Config/Finds): finds, islands, flags. Every model loads once
-- (LobbyModelBuilder) and is copied. Calls yield; nil when a model cannot load.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Finds = require(ReplicatedStorage.Shared.Config.Finds)
local LobbyMeshParts = require(ReplicatedStorage.Shared.Config.LobbyMeshParts)
local LobbyModelBuilder = require(script.Parent.LobbyModelBuilder)

local FindModels = {}

function FindModels.place(id: string, origin: CFrame, scale: number?): Model?
	if not LobbyMeshParts[id] then
		return nil
	end
	local ok, result = (pcall :: any)(LobbyModelBuilder.place, id, origin, Finds.texture, scale)
	if not ok then
		warn(`[FindModels] {id} did not load: {result}`)
		return nil
	end
	return result
end

-- The find of a stage; as a flat dark shape when the player does not have it yet.
function FindModels.find(stage: number, origin: CFrame, scale: number?, found: boolean): Model?
	local model = FindModels.place(`Find{stage}`, origin, scale)
	if model and not found then
		for _, part in model:GetChildren() do
			if part:IsA("MeshPart") then
				part.TextureID = ""
				part.Material = Enum.Material.SmoothPlastic
				part.Color = Finds.silhouette
				part.CastShadow = false
			end
		end
	end
	return model
end

return FindModels
