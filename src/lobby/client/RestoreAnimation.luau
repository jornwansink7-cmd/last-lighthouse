--!strict
-- Buying an upgrade: the ruin sinks away in a cloud of dust, then the new building goes up piece by
-- piece with hammer blows. Times in Config/Lobby.restore. Only what you see moves; collisions, lights
-- and prompts are there as soon as the ruin is gone.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local VoxelMaterials = require(ReplicatedStorage.Shared.Config.VoxelMaterials)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)

type Piece = { parts: { BasePart }, bottom: number }

local RestoreAnimation = {}

-- The visible parts of a model, grouped: a part with its own glow, or a whole placed model when a spot
-- has many of them (the strips of a path).
local function piecesOf(model: Model): { Piece }
	local holders = 0
	for _, child in model:GetChildren() do
		holders += if child:IsA("Model") then 1 else 0
	end
	local pieces: { Piece } = {}
	local groups: { [Instance]: { [string]: Piece } } = {}
	for _, part in model:GetDescendants() do
		if not part:IsA("BasePart") or part.LocalTransparencyModifier >= 1 or part.Transparency >= 1 then
			continue
		end
		local holder = part.Parent :: Instance
		if holder.Name == LobbyModels.smith.model then
			continue -- moves by himself
		end
		local group = groups[holder] or {}
		groups[holder] = group
		local key = if holder == model
			then `{#pieces}` -- blocks: one by one
			elseif holders > Lobby.restore.maxModels then ""
			else (string.gsub(part.Name, "Glow%d*$", ""))
		local piece = group[key]
		if not piece then
			piece = { parts = {}, bottom = math.huge }
			group[key] = piece
			table.insert(pieces, piece)
		end
		table.insert(piece.parts, part)
		piece.bottom = math.min(piece.bottom, part.Position.Y - part.Size.Y / 2)
	end
	return pieces
end

local function makeAnchor(model: Model): (BasePart, ParticleEmitter, ParticleEmitter)
	local center, size = model:GetBoundingBox()
	local anchor = Instance.new("Part")
	anchor.Name = "RestoreEffect"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(size.X, 1, size.Z)
	anchor.CFrame = CFrame.new(center.Position - Vector3.new(0, size.Y / 2 - 1, 0))
	anchor.Parent = workspace

	local dust = Instance.new("ParticleEmitter")
	dust.Texture = VoxelMaterials.particle
	dust.Color = ColorSequence.new(Lobby.dustColor)
	dust.Size = NumberSequence.new(1.2, 3)
	dust.Transparency = NumberSequence.new(0.3, 1)
	dust.Lifetime = NumberRange.new(1, 1.8)
	dust.Speed = NumberRange.new(3, 8)
	dust.SpreadAngle = Vector2.new(180, 180)
	dust.Rate = 0
	dust.Parent = anchor

	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = VoxelMaterials.particle
	sparks.Color = ColorSequence.new(Lobby.sparkColor)
	sparks.LightEmission = 1
	sparks.Size = NumberSequence.new(0.35, 0)
	sparks.Lifetime = NumberRange.new(0.5, 1)
	sparks.Speed = NumberRange.new(15, 28)
	sparks.SpreadAngle = Vector2.new(60, 60)
	sparks.Acceleration = Vector3.new(0, -30, 0)
	sparks.EmissionDirection = Enum.NormalId.Top
	sparks.Rate = 0
	sparks.Parent = anchor
	return anchor, dust, sparks
end

local function sink(broken: Model, hideBroken: () -> ())
	local config = Lobby.restore
	local placed: { [BasePart]: CFrame } = {}
	local info = TweenInfo.new(config.sinkTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	for _, piece in piecesOf(broken) do
		for _, part in piece.parts do
			placed[part] = part.CFrame
			TweenService:Create(part, info, { CFrame = part.CFrame - Vector3.new(0, config.sinkDepth, 0) }):Play()
		end
	end
	task.wait(config.sinkTime)
	hideBroken()
	for part, cframe in placed do
		part.CFrame = cframe
	end
end

local function rise(restored: Model, showRestored: () -> (), dust: ParticleEmitter, position: Vector3)
	local config = Lobby.restore
	local pieces = piecesOf(restored)
	local info = TweenInfo.new(config.pieceTime, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	for _, piece in pieces do
		for _, part in piece.parts do
			part.LocalTransparencyModifier = 1
		end
	end
	local lowest = math.huge
	for _, piece in pieces do
		lowest = math.min(lowest, piece.bottom)
	end
	if #pieces <= config.sortPieces then -- a building: from the ground up (a path goes along its own length)
		table.sort(pieces, function(a, b)
			return a.bottom < b.bottom
		end)
	end
	showRestored()
	local step = config.buildTime / math.max(#pieces, 1)
	local started = os.clock()
	local nextBlow = 0
	for index, piece in pieces do
		-- What stands on the ground comes up out of it, what hangs above comes down.
		local from = if piece.bottom > lowest + config.highPiece then config.dropHeight else -config.riseDepth
		for _, part in piece.parts do
			local cframe, solid = part.CFrame, part.CanCollide
			part.CanCollide = false -- it must not push you around
			part.CFrame = cframe + Vector3.new(0, from, 0)
			part.LocalTransparencyModifier = 0
			local tween = TweenService:Create(part, info, { CFrame = cframe })
			tween.Completed:Once(function()
				part.CanCollide = solid
			end)
			tween:Play()
		end
		dust:Emit(config.dustPerPiece)
		local time = os.clock() - started
		if time >= nextBlow then
			nextBlow = time + config.blowGap
			SoundPlayer.play("SmithBlow", { position = position })
		end
		local ahead = index * step - time -- keeps the total time right with many pieces
		if ahead > 0 then
			task.wait(ahead)
		end
	end
	task.wait(config.pieceTime)
end

-- Yields until the building stands.
function RestoreAnimation.play(broken: Model, restored: Model, hideBroken: () -> (), showRestored: () -> ())
	-- Where it happens: what is there now (or what comes, for a spot that was empty).
	local anchor, dust, sparks = makeAnchor(if #broken:GetDescendants() > 0 then broken else restored)
	local area = math.sqrt(anchor.Size.X * anchor.Size.Z)
	dust:Emit(math.clamp(math.floor(area * 4), 30, 140))
	SoundPlayer.play("Buy")
	SoundPlayer.play("IslandBuild", { position = anchor.Position })
	sink(broken, hideBroken)
	rise(restored, showRestored, dust, anchor.Position)
	SoundPlayer.play("IslandDone", { position = anchor.Position })
	sparks:Emit(60)
	Debris:AddItem(anchor, 3)
end

return RestoreAnimation
