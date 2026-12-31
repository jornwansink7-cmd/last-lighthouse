--!strict
-- The voxel chests (Config/Chests `model`, parts in LobbyMeshParts) for the forging animation, the
-- chest menu and the end screen of Story. A chest loads once and is kept; without it the callers show their simple shapes.
-- Parts whose name starts with "Lid" turn around the hinge, the others are the body.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Chests = require(ReplicatedStorage.Shared.Config.Chests)
local LobbyMeshParts = require(ReplicatedStorage.Shared.Config.LobbyMeshParts)
local MapModelBuilder = require(ReplicatedStorage.Shared.MapModelBuilder)
local ModelWindow = require(ReplicatedStorage.Shared.ModelWindow)

export type Piece = { part: BasePart, offset: Vector3 } -- offset of its middle from the floor of the chest (body) or from the hinge (lid)
export type Chest = { body: { Piece }, lid: { Piece }, hinge: Vector3 }

local ChestModels = {}

local loaded: { [number]: Model } = {}
local loading: { [number]: boolean } = {}
local failed: { [number]: boolean } = {}

-- Loads the chest of a stage when needed; yields, at most `timeout` seconds. True when it is there.
function ChestModels.load(stage: number, timeout: number): boolean
	if not loaded[stage] and not loading[stage] and not failed[stage] then
		loading[stage] = true
		task.spawn(function()
			local ok, result = pcall(MapModelBuilder.place, LobbyMeshParts :: any, Chests.list[stage].model, CFrame.identity, Chests.texture)
			if ok then
				local model: Model = result
				for _, part in model:GetChildren() do
					(part :: BasePart).CastShadow = false
				end
				ContentProvider:PreloadAsync({ model }) -- otherwise it shows up in pieces
				loaded[stage] = model
			else
				failed[stage] = true
				warn(`[ChestModels] chest {stage} keeps its simple shape: {result}`)
			end
			loading[stage] = nil
		end)
	end
	local start = os.clock()
	while loading[stage] and os.clock() - start < timeout do
		task.wait()
	end
	return if loaded[stage] then true else false
end

-- A copy of a loaded chest in `parent`, body and lid apart; nil when it has not loaded.
function ChestModels.pieces(stage: number, parent: Instance): Chest?
	local model = loaded[stage]
	if not model then
		return nil
	end
	local config = LobbyMeshParts[Chests.list[stage].model]
	local chest: Chest = { body = {}, lid = {}, hinge = config.Lid.joint }
	for _, original in model:GetChildren() do
		local part = original:Clone() :: MeshPart
		local isLid = string.sub(part.Name, 1, 3) == "Lid"
		local center = config[part.Name].center
		table.insert(if isLid then chest.lid else chest.body, { part = part, offset = if isLid then center - chest.hinge else center })
		part.Parent = parent
	end
	return chest
end

-- Puts a loaded chest in a window (ModelWindow). Returns the function that turns the view (radians),
-- or nil when the chest has not loaded.
function ChestModels.show(viewport: ViewportFrame, stage: number): ((angle: number) -> ())?
	local model = loaded[stage]
	return if model then ModelWindow.show(viewport, model:Clone(), -0.5, 0.35) else nil
end

return ChestModels
