--!strict
-- Builds an enemy body. A model in ServerStorage.EnemyModels.<RoleId> (later: voxel MeshParts)
-- is used when it exists; otherwise a grey placeholder of a few Parts is built from the role's
-- size and colour. Placeholder parts have fixed names (Legs, Torso, Arms, Head, Eyes; the Flyer
-- has Body, LeftWing, RightWing, Head, Eyes; the Climber Legs, Body, Head, Eyes; extras: Shield,
-- Cross/CrossBar, Fuse; the Boss: see buildBossShape), so they can be swapped for MeshParts later.
-- A replacement model for the ShieldBearer needs a part named Config/Enemies.shieldPartName.
-- Every body faces -Z, has a HumanoidRootPart as PrimaryPart, and all parts are anchored and
-- non-colliding (enemies are moved by the server and only hit by raycasts).

local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bosses = require(ReplicatedStorage.Shared.Config.Bosses)
local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)
local GameState = require(ReplicatedStorage.Shared.GameState)

local MODELS_FOLDER = "EnemyModels"
local EYE_COLOR = Color3.fromRGB(255, 70, 60)

local EnemyModels = {}

local skin: Enemies.EnemySkin? = nil
local BODY_PARTS = { Legs = true, Torso = true, Arms = true, Head = true, Body = true, LeftWing = true, RightWing = true }

local function makePart(model: Model, name: string, size: Vector3, position: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = CFrame.new(position)
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = model
	return part
end

-- A standing body: legs, torso, arms, head and glowing eyes; feet at the origin.
local function buildWalkerShape(model: Model, size: Vector3, color: Color3)
	local w, h, d = size.X, size.Y, size.Z
	local legsH, torsoH = h * 0.4, h * 0.35
	local headSize = math.min(w * 0.6, h * 0.22)
	local torsoW = w * 0.65
	makePart(model, "Legs", Vector3.new(torsoW * 0.85, legsH, d * 0.8), Vector3.new(0, legsH / 2, 0), color)
	makePart(model, "Torso", Vector3.new(torsoW, torsoH, d), Vector3.new(0, legsH + torsoH / 2, 0), color)
	makePart(model, "Arms", Vector3.new(w, torsoH * 0.3, d * 0.7), Vector3.new(0, legsH + torsoH * 0.8, -d * 0.1), color)
	local headY = legsH + torsoH + headSize / 2
	makePart(model, "Head", Vector3.new(headSize, headSize, headSize), Vector3.new(0, headY, 0), color)
	local eyes = makePart(model, "Eyes", Vector3.new(headSize * 0.7, headSize * 0.15, 0.1), Vector3.new(0, headY + headSize * 0.1, -headSize / 2 - 0.05), EYE_COLOR)
	eyes.Material = Enum.Material.Neon
end

-- A flying body: a body with two wings, a head at the front and glowing eyes; bottom at the origin.
local function buildFlyerShape(model: Model, size: Vector3, color: Color3)
	local w, h, d = size.X, size.Y, size.Z
	makePart(model, "Body", Vector3.new(w * 0.35, h * 0.6, d), Vector3.new(0, h * 0.4, 0), color)
	makePart(model, "LeftWing", Vector3.new(w * 0.33, h * 0.12, d * 0.7), Vector3.new(-w * 0.335, h * 0.55, 0), color)
	makePart(model, "RightWing", Vector3.new(w * 0.33, h * 0.12, d * 0.7), Vector3.new(w * 0.335, h * 0.55, 0), color)
	local headSize = h * 0.45
	makePart(model, "Head", Vector3.new(headSize, headSize, headSize), Vector3.new(0, h * 0.55, -d / 2 - headSize / 2), color)
	local eyes = makePart(model, "Eyes", Vector3.new(headSize * 0.7, headSize * 0.18, 0.1), Vector3.new(0, h * 0.6, -d / 2 - headSize - 0.05), EYE_COLOR)
	eyes.Material = Enum.Material.Neon
end

-- A low crawling body (Climber): a flat body on wide legs, head in front; bottom at the origin.
local function buildCrawlerShape(model: Model, size: Vector3, color: Color3)
	local w, h, d = size.X, size.Y, size.Z
	makePart(model, "Legs", Vector3.new(w, h * 0.35, d * 0.7), Vector3.new(0, h * 0.175, 0), color)
	makePart(model, "Body", Vector3.new(w * 0.7, h * 0.45, d * 0.8), Vector3.new(0, h * 0.575, 0), color)
	local headSize = h * 0.5
	makePart(model, "Head", Vector3.new(headSize, headSize, headSize), Vector3.new(0, h * 0.55, -d * 0.4 - headSize / 2), color)
	local eyes = makePart(model, "Eyes", Vector3.new(headSize * 0.7, headSize * 0.18, 0.1), Vector3.new(0, h * 0.6, -d * 0.4 - headSize - 0.05), EYE_COLOR)
	eyes.Material = Enum.Material.Neon
end

-- The boss: a big mecha. Weak points (neon, Config/Bosses.WEAK_POINT_ATTRIBUTE): Core in the chest
-- and LeftVent/RightVent on the shoulders. Eyes is where the laser comes from.
local function buildBossShape(model: Model, size: Vector3, roleColor: Color3)
	local w, h, d = size.X, size.Y, size.Z
	local bossId = ReplicatedStorage:GetAttribute(GameState.Attributes.BossId)
	local boss = (if typeof(bossId) == "string" then Bosses.list[bossId] else nil) or Bosses.list[Bosses.default]
	local color = boss.bodyColor or roleColor
	local legH, pelvisH, torsoH, headH = h * 0.38, h * 0.08, h * 0.32, h * 0.1
	local torsoY = legH + pelvisH + torsoH / 2
	local torsoTop = legH + pelvisH + torsoH
	local function neon(part: Part, partColor: Color3, weak: boolean)
		part.Material = Enum.Material.Neon
		part.Color = partColor
		if weak then
			part:SetAttribute(Bosses.WEAK_POINT_ATTRIBUTE, true)
		end
	end
	for _, side in { -1, 1 } do
		local prefix = if side < 0 then "Left" else "Right"
		makePart(model, `{prefix}Leg`, Vector3.new(w * 0.25, legH, d * 0.55), Vector3.new(side * w * 0.22, legH / 2, 0), color)
		neon(makePart(model, `{prefix}Knee`, Vector3.new(w * 0.27, h * 0.02, 0.3), Vector3.new(side * w * 0.22, legH * 0.55, -d * 0.275 - 0.15), boss.accentColor), boss.accentColor, false)
		makePart(model, `{prefix}Shoulder`, Vector3.new(w * 0.22, h * 0.1, d * 0.8), Vector3.new(side * w * 0.4, torsoTop - h * 0.04, 0), color)
		neon(makePart(model, `{prefix}Vent`, Vector3.new(w * 0.14, h * 0.05, 0.5), Vector3.new(side * w * 0.4, torsoTop - h * 0.04, -d * 0.4 - 0.25), boss.weakPointColor), boss.weakPointColor, true)
		makePart(model, `{prefix}Arm`, Vector3.new(w * 0.15, h * 0.36, d * 0.45), Vector3.new(side * w * 0.43, torsoTop - h * 0.09 - h * 0.18, 0), color)
	end
	makePart(model, "Pelvis", Vector3.new(w * 0.62, pelvisH, d * 0.6), Vector3.new(0, legH + pelvisH / 2, 0), color)
	makePart(model, "Torso", Vector3.new(w * 0.66, torsoH, d), Vector3.new(0, torsoY, 0), color)
	neon(makePart(model, "Core", Vector3.new(w * 0.22, w * 0.22, 0.6), Vector3.new(0, torsoY + torsoH * 0.1, -d / 2 - 0.3), boss.weakPointColor), boss.weakPointColor, true)
	neon(makePart(model, "ChestStrip", Vector3.new(w * 0.66, h * 0.015, 0.2), Vector3.new(0, torsoY - torsoH * 0.35, -d / 2 - 0.1), boss.accentColor), boss.accentColor, false)
	makePart(model, "Head", Vector3.new(w * 0.3, headH, d * 0.6), Vector3.new(0, torsoTop + headH / 2, 0), color)
	neon(makePart(model, "Eyes", Vector3.new(w * 0.24, headH * 0.2, 0.2), Vector3.new(0, torsoTop + headH * 0.55, -d * 0.3 - 0.1), EYE_COLOR), EYE_COLOR, false)
end

-- Role extras on top of the body shape (fixed names, so they can be replaced by MeshParts too).
local function addExtras(model: Model, roleId: string, size: Vector3)
	local w, h, d = size.X, size.Y, size.Z
	if roleId == "ShieldBearer" then
		-- Covers the whole front; bullets that hit it are blocked (CombatService).
		local shield = makePart(model, Enemies.shieldPartName, Vector3.new(w * 1.05, h * 0.95, 0.4), Vector3.new(0, h * 0.5, -d / 2 - 0.6), Enemies.shieldColor)
		shield.Material = Enum.Material.Metal
	elseif roleId == "Healer" then
		local crossColor = Enemies.healerPulseColor
		local cross = makePart(model, "Cross", Vector3.new(w * 0.15, h * 0.18, 0.1), Vector3.new(0, h * 0.58, -d / 2 - 0.05), crossColor)
		cross.Material = Enum.Material.Neon
		local bar = makePart(model, "CrossBar", Vector3.new(w * 0.4, h * 0.06, 0.1), Vector3.new(0, h * 0.6, -d / 2 - 0.05), crossColor)
		bar.Material = Enum.Material.Neon
	elseif roleId == "Exploder" then
		local fuse = makePart(model, "Fuse", Vector3.new(0.3, h * 0.15, 0.3), Vector3.new(0, h + h * 0.075, 0), Enemies.exploderFuseColor)
		fuse.Material = Enum.Material.Neon
	end
end

local function prepare(model: Model)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide = false
			part.CanTouch = false
			part.Massless = true
		end
	end
end

-- A small themed piece on the head (grey placeholder in the location's colours; fixed name
-- "SkinPiece" so a MeshPart can replace it later).
local function addSkinPiece(model: Model, head: BasePart, piece: string, color: Color3)
	local s = head.Size
	local top = head.Position + Vector3.new(0, s.Y / 2, 0)
	local function piecePart(name: string, size: Vector3, position: Vector3, neon: boolean)
		local part = makePart(model, name, size, position, color)
		if neon then
			part.Material = Enum.Material.Neon
		end
		return part
	end
	if piece == "LavaCrust" then
		-- a dark crust on the head with a glowing crack
		local crust = piecePart("SkinPiece", Vector3.new(s.X * 1.1, s.Y * 0.25, s.Z * 1.1), top + Vector3.new(0, s.Y * 0.1, 0), false)
		crust.Color = Color3.fromRGB(45, 30, 28)
		crust.Material = Enum.Material.Basalt
		piecePart("SkinPieceGlow", Vector3.new(s.X * 0.8, s.Y * 0.08, s.Z * 1.15), top + Vector3.new(0, s.Y * 0.05, 0), true)
	elseif piece == "Antenna" then
		piecePart("SkinPiece", Vector3.new(0.15, s.Y * 0.9, 0.15), top + Vector3.new(0, s.Y * 0.45, 0), false).Color =
			Color3.fromRGB(150, 155, 165)
		piecePart("SkinPieceGlow", Vector3.new(0.4, 0.4, 0.4), top + Vector3.new(0, s.Y * 0.95, 0), true)
	elseif piece == "Icicles" then
		for i, x in { -0.3, 0, 0.3 } do
			local length = s.Y * (if i == 2 then 0.6 else 0.4)
			local spike = piecePart(if i == 2 then "SkinPiece" else `SkinPiece{i}`, Vector3.new(0.25, length, 0.25), top + Vector3.new(x * s.X, length / 2, 0), false)
			spike.Material = Enum.Material.Ice
			spike.Transparency = 0.2
		end
	elseif piece == "Seaweed" then
		for i, x in { -0.35, 0.05, 0.35 } do
			local length = s.Y * (if i == 2 then 0.9 else 0.65)
			-- hangs down over the face side of the head
			piecePart(if i == 2 then "SkinPiece" else `SkinPiece{i}`, Vector3.new(0.3, length, 0.2), top + Vector3.new(x * s.X, 0.1 - length / 2, s.Z * (if i == 2 then 0.55 else -0.55)), false)
		end
	elseif piece == "HeadWrap" then
		piecePart("SkinPiece", Vector3.new(s.X * 1.15, s.Y * 0.3, s.Z * 1.15), top, false)
		piecePart("SkinPieceTail", Vector3.new(s.X * 0.35, s.Y * 1.1, 0.2), top + Vector3.new(s.X * 0.2, -s.Y * 0.45, s.Z * 0.6), false)
	elseif piece == "GhostFlame" then
		piecePart("SkinPiece", Vector3.new(s.X * 0.4, s.Y * 0.4, s.Z * 0.4), top + Vector3.new(0, s.Y * 0.3, 0), true)
		piecePart("SkinPieceTip", Vector3.new(s.X * 0.2, s.Y * 0.35, s.Z * 0.2), top + Vector3.new(0, s.Y * 0.65, 0), true)
	elseif piece == "Leaves" then
		piecePart("SkinPiece", Vector3.new(s.X * 1.3, s.Y * 0.2, s.Z * 0.6), top + Vector3.new(0, s.Y * 0.1, 0), false)
		piecePart("SkinPieceCross", Vector3.new(s.X * 0.6, s.Y * 0.2, s.Z * 1.3), top + Vector3.new(0, s.Y * 0.2, 0), false)
	elseif piece == "Lightning" then
		piecePart("SkinPiece", Vector3.new(s.X * 0.2, s.Y * 0.5, 0.2), top + Vector3.new(s.X * 0.1, s.Y * 0.25, 0), true)
		piecePart("SkinPieceTip", Vector3.new(s.X * 0.2, s.Y * 0.5, 0.2), top + Vector3.new(-s.X * 0.1, s.Y * 0.65, 0), true)
	elseif piece == "Horns" then
		piecePart("SkinPiece", Vector3.new(s.X * 0.18, s.Y * 0.6, s.Z * 0.18), top + Vector3.new(-s.X * 0.4, s.Y * 0.3, 0), true)
		piecePart("SkinPieceRight", Vector3.new(s.X * 0.18, s.Y * 0.6, s.Z * 0.18), top + Vector3.new(s.X * 0.4, s.Y * 0.3, 0), true)
	end
end

-- Paints a placeholder in the location's skin (Config/DefenseLocations). Models from
-- ServerStorage.EnemyModels and the boss keep their own look.
local function applySkin(model: Model, roleId: string)
	local current = skin
	if not current or roleId == "Boss" then
		return
	end
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			if BODY_PARTS[part.Name] then
				part.Color = part.Color:Lerp(current.body, current.bodyMix)
			elseif part.Name == "Eyes" then
				part.Color = current.eyes
			end
		end
	end
	local head = model:FindFirstChild("Head")
	if current.piece and head and head:IsA("BasePart") then
		addSkinPiece(model, head, current.piece, current.pieceColor)
	end
end

-- The look of this place's enemies (nil = plain grey placeholders).
function EnemyModels.setSkin(newSkin: Enemies.EnemySkin?)
	skin = newSkin
end

-- Builds the body for a role. Returns the model and the pivot's offset from the feet (bottom
-- centre), so the caller can place it with model:PivotTo(feetCFrame * offset).
function EnemyModels.build(roleId: string): (Model, CFrame)
	local config = Enemies.roles[roleId]
	assert(config, `Unknown enemy role "{roleId}": add it to Config/Enemies.luau`)

	local folder = ServerStorage:FindFirstChild(MODELS_FOLDER)
	local template = folder and folder:FindFirstChild(roleId)
	local model: Model
	if template and template:IsA("Model") then
		model = template:Clone()
	else
		model = Instance.new("Model")
		if roleId == "Flyer" then
			buildFlyerShape(model, config.size, config.color)
		elseif roleId == "Climber" then
			buildCrawlerShape(model, config.size, config.color)
		elseif roleId == "Boss" then
			buildBossShape(model, config.size, config.color)
		else
			buildWalkerShape(model, config.size, config.color)
		end
		addExtras(model, roleId, config.size)
		applySkin(model, roleId)
		local root = makePart(model, "HumanoidRootPart", Vector3.new(config.size.X * 0.5, config.size.Y * 0.5, config.size.Z), Vector3.new(0, config.size.Y / 2, 0), config.color)
		root.Transparency = 1
		model.PrimaryPart = root
	end
	model.Name = roleId
	prepare(model)

	local root = model:FindFirstChild("HumanoidRootPart")
	assert(root and root:IsA("BasePart"), `Enemy model "{roleId}" needs a HumanoidRootPart`)
	model.PrimaryPart = root

	local boxCFrame, boxSize = model:GetBoundingBox()
	local feet = CFrame.new(boxCFrame.Position - Vector3.new(0, boxSize.Y / 2, 0))
	return model, feet:ToObjectSpace(model:GetPivot())
end

return EnemyModels
