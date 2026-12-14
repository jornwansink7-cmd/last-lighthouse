--!strict
-- Loads voxel meshes (Config/EnemyMeshParts, Config/LobbyMeshParts) as MeshParts, all at the same time:
-- one by one would take many seconds.

local AssetService = game:GetService("AssetService")

local MeshLoader = {}

-- One MeshPart per name. Yields; errors when one of them cannot load.
function MeshLoader.load(meshes: { [string]: string }, fidelityOf: (name: string) -> Enum.CollisionFidelity): { [string]: MeshPart }
	local loaded: { [string]: MeshPart } = {}
	local waiting, failure = 0, nil :: string?
	local thread = coroutine.running()
	for name, mesh in meshes do
		waiting += 1
		task.defer(function()
			local ok, result = pcall(function()
				return AssetService:CreateMeshPartAsync(Content.fromUri(mesh), { CollisionFidelity = fidelityOf(name) })
			end)
			if ok then
				loaded[name] = result
			else
				failure = `{name}: {result}`
			end
			waiting -= 1
			if waiting == 0 then
				task.spawn(thread)
			end
		end)
	end
	if waiting > 0 then
		coroutine.yield()
	end
	assert(not failure, failure)
	return loaded
end

return MeshLoader
