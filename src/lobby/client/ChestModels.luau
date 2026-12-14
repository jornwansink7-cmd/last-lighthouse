--!strict
-- The voxel chests (Config/Chests `model`, parts in LobbyMeshParts) for the forging animation and the
-- chest menu. A chest loads once and is kept; without it the callers show their simple shapes.
-- Parts whose name starts with "Lid" turn around the hinge, the others are the body.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Chests = require(ReplicatedStorage.Shared.Config.Chests)
local LobbyMeshParts = require(ReplicatedStorage.Shared.Config.LobbyMeshParts)
local LobbyModelBuilder = require(script.Parent.LobbyModelBuilder)

local FOV = 30
local MARGIN = 1.08 -- space around the chest in a window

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
			local model = Instance.new("Model")
			local ok, result = (pcall :: any)(LobbyModelBuilder.build, Chests.list[stage].model, CFrame.identity, Chests.texture)
			if ok then
				for _, part in result do
					part.CastShadow = false
					part.Parent = model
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

-- Puts a loaded chest in a window, seen from the front and a little from above. Returns the function
-- that turns the view (radians), or nil when the chest has not loaded.
function ChestModels.show(viewport: ViewportFrame, stage: number): ((angle: number) -> ())?
	local model = loaded[stage]
	if not model then
		return nil
	end
	viewport:ClearAllChildren()
	local copy = model:Clone()
	copy.Parent = viewport
	local camera = Instance.new("Camera")
	camera.FieldOfView = FOV
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	local box, size = copy:GetBoundingBox()
	local frame = viewport.AbsoluteSize
	local aspect = if frame.Y > 0 then frame.X / frame.Y else 1
	local needed = math.max(size.Y * 1.15, math.max(size.X, size.Z) * 1.1 / aspect)
	local distance = needed / 2 / math.tan(math.rad(FOV / 2)) * MARGIN + size.Z / 2
	local function turn(angle: number)
		local direction = Vector3.new(math.sin(angle), 0.35, -math.cos(angle)).Unit
		camera.CFrame = CFrame.lookAt(box.Position + direction * distance, box.Position)
	end
	turn(-0.5)
	return turn
end

-- The lighting of a window with a chest.
function ChestModels.newWindow(parent: Instance, name: string): ViewportFrame
	local viewport = Instance.new("ViewportFrame")
	viewport.Name = name
	viewport.BackgroundTransparency = 1
	viewport.Ambient = Color3.fromRGB(150, 150, 165)
	viewport.LightColor = Color3.fromRGB(255, 236, 200)
	viewport.LightDirection = Vector3.new(-0.6, -0.8, 1)
	viewport.Parent = parent
	return viewport
end

return ChestModels
