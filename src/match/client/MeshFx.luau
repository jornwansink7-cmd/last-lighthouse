--!strict
-- Voxel models for effects (set DefenseM): a pool of pieces that are moved, stretched and coloured many
-- times a second. take() gives nil as long as a model is not imported or still loading; whoever asks
-- then draws plain blocks. Which attack uses which model: Config/BlockFx.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.BlockFx)
local DefenseMapModels = require(ReplicatedStorage.Shared.Config.DefenseMapModels)
local DefenseMeshParts = require(ReplicatedStorage.Shared.Config.DefenseMeshParts)
local GameState = require(ReplicatedStorage.Shared.GameState)
local MapModelBuilder = require(ReplicatedStorage.Shared.MapModelBuilder)
local StoryMapModels = require(ReplicatedStorage.Shared.Config.StoryMapModels)
local StoryMeshParts = require(ReplicatedStorage.Shared.Config.StoryMeshParts)

local HIDDEN = CFrame.new(0, -500, 0)
local ONE = Vector3.one
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new()

local MeshFx = {}

type PiecePart = { part: MeshPart, size: Vector3, at: Vector3, bubble: boolean }
export type Piece = { id: string, parts: { PiecePart }, middle: Vector3 }

local home = Instance.new("Folder")
home.Name = "MeshFx"
home.Parent = workspace
local free: { [string]: { Piece } } = {}

-- Where a model comes from: a few belong to a Story map. nil when it is not imported.
local function source(id: string): (MapModelBuilder.Library?, string)
	local story = StoryMapModels.sets[id] ~= nil
	local library: MapModelBuilder.Library = if story then StoryMeshParts else DefenseMeshParts
	local texture = if story then StoryMapModels.textureOf(id) else DefenseMapModels.TEXTURE_M
	if texture == "" or not MapModelBuilder.has(library, id) then
		return nil, ""
	end
	return library, texture
end

-- The model of an attack: its own, or what fits the location. `kind`: "wave", "spray", "beam" or "pool".
function MeshFx.look(kind: string, own: string?): string?
	local location = Config.locations[tostring(ReplicatedStorage:GetAttribute(GameState.Attributes.LocationId))]
	return own or (if location then location[kind] else nil) or Config.looks[kind]
end

function MeshFx.preload(id: string?)
	if not id then
		return
	end
	local library, texture = source(id)
	if not library or MapModelBuilder.ready(id) then
		return
	end
	task.spawn(function()
		local ok, result = pcall(MapModelBuilder.place, library, id, CFrame.identity, texture)
		if ok then
			result:Destroy()
		else
			warn(`[MeshFx] {id}: {result}`)
		end
	end)
end

local function build(id: string): Piece
	local library, texture = source(id)
	assert(library, id)
	local model = MapModelBuilder.place(library, id, CFrame.identity, texture)
	local parts: { PiecePart } = {}
	local low, high = math.huge, -math.huge
	for _, part in model:GetChildren() do
		if part:IsA("MeshPart") then
			low = math.min(low, part.Position.Y - part.Size.Y / 2)
			high = math.max(high, part.Position.Y + part.Size.Y / 2)
			table.insert(parts, { part = part, size = part.Size, at = part.Position, bubble = part.Name:sub(1, 6) == "Bubble" })
			part.CastShadow = false
			if part.Material == Enum.Material.Neon then
				part.Color = BLACK:Lerp(part.Color, Config.glow[id] or 1)
			end
			if part.Name:sub(1, 4) == "Tint" then
				part.TextureID = ""
				part.Material = if part.Name == "TintDark" then Enum.Material.SmoothPlastic else Enum.Material.Neon
			end
			part.CFrame = HIDDEN
			part.Parent = home
		end
	end
	model:Destroy()
	return { id = id, parts = parts, middle = Vector3.new(0, (low + high) / 2, 0) }
end

-- True when take() gives this model at once.
function MeshFx.ready(id: string): boolean
	return source(id) ~= nil and MapModelBuilder.ready(id)
end

-- `tint` colours the parts called Tint*.
function MeshFx.take(id: string?, tint: Color3?): Piece?
	if not id or not source(id) then
		return nil
	elseif not MapModelBuilder.ready(id) then
		MeshFx.preload(id)
		return nil
	end
	local pool = free[id]
	local piece: Piece = (if pool then table.remove(pool) else nil) or build(id)
	if tint then
		for _, item in piece.parts do
			local name = item.part.Name
			if name == "Tint" then
				item.part.Color = tint
			elseif name == "TintLight" then
				item.part.Color = tint:Lerp(WHITE, 0.6)
			elseif name == "TintDark" then
				item.part.Color = tint:Lerp(BLACK, 0.3)
			end
		end
	end
	return piece
end

-- Several of the same; nil when the model is not there.
function MeshFx.takeMany(id: string?, count: number, tint: Color3?): { Piece }?
	local pieces: { Piece } = {}
	for _ = 1, count do
		local piece = MeshFx.take(id, tint)
		if not piece then
			MeshFx.releaseAll(pieces)
			return nil
		end
		table.insert(pieces, piece)
	end
	return pieces
end

-- Puts the feet of the model at `frame`, or with `centred` its middle. `lift` moves the parts called Bubble*.
function MeshFx.place(piece: Piece, frame: CFrame, scale: Vector3?, transparency: number?, centred: boolean?, lift: number?)
	local by = scale or ONE
	local middle = if centred then piece.middle else Vector3.zero
	for _, item in piece.parts do
		local at = (item.at - middle) * by
		if lift and item.bubble then
			at += Vector3.new(0, lift, 0)
		end
		item.part.Size = item.size * by
		item.part.CFrame = frame * CFrame.new(at)
		item.part.Transparency = transparency or 0
	end
end

function MeshFx.hide(piece: Piece)
	for _, item in piece.parts do
		item.part.CFrame = HIDDEN
	end
end

function MeshFx.release(piece: Piece)
	MeshFx.hide(piece)
	local pool = free[piece.id]
	if not pool then
		pool = {}
		free[piece.id] = pool
	end
	table.insert(pool, piece)
end

function MeshFx.releaseAll(pieces: { Piece })
	for _, piece in pieces do
		MeshFx.release(piece)
	end
	table.clear(pieces)
end

return MeshFx
