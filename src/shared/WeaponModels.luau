--!strict
-- The voxel models of the weapons and the keeper's hands (Config/WeaponMeshParts), for the first-person
-- view, the hand of other players, the smithy and the menus. A model loads once and is kept; until it
-- is there (or when it cannot load) `build` gives the simple blocks of Config/Viewmodel.
-- Parts named <Part>Glow get the colour of the tier; from tier B they glow, from S they give sparks.
-- The seven attachments (models Attachment<Slot>) load with every weapon and sit on it at the points of
-- Config/AttachmentMounts; their Glow parts get the rarity colour and glow from the attachment's tier B.

local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")

local AttachmentMounts = require(script.Parent.Config.AttachmentMounts)
local AttachmentUtil = require(script.Parent.AttachmentUtil)
local Attachments = require(script.Parent.Config.Attachments)
local Enchantments = require(script.Parent.Config.Enchantments)
local MeshLoader = require(script.Parent.MeshLoader)
local Skins = require(script.Parent.Config.Skins)
local Viewmodel = require(script.Parent.Config.Viewmodel)
local WeaponMeshParts = require(script.Parent.Config.WeaponMeshParts)
local WeaponTiers = require(script.Parent.Config.WeaponTiers)
local VoxelMaterials = require(script.Parent.Config.VoxelMaterials)

export type Piece = {
	part: BasePart, -- not parented yet
	offset: Vector3, -- of its middle from the grip point
	spin: boolean, -- turns with the barrels (Minigun)
}

type WornAttachment = AttachmentUtil.Attachment

local preloaded: { [string]: boolean } = {}

local WeaponModels = {}
WeaponModels.HANDS = "Hands"
WeaponModels.SPARKS = "TierSparks" -- name of the ParticleEmitter
WeaponModels.ENCHANT_GLOW = "EnchantGlow" -- name of the ParticleEmitter of an enchanted weapon

local function attachmentModel(slotId: string): string
	return "Attachment" .. slotId
end

local loaded: { [string]: { [string]: MeshPart } } = {}
local loading: { [string]: boolean } = {}
local failed: { [string]: boolean } = {}

local function passive(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
end

local function loadModel(id: string): { [string]: MeshPart }
	local config = WeaponMeshParts[id]
	assert(config, "not in Config/WeaponMeshParts")
	local meshes: { [string]: string } = {}
	for name, part in config do
		meshes[name] = part.mesh
	end
	local parts = MeshLoader.load(meshes, function()
		return Enum.CollisionFidelity.Box
	end)
	local list: { Instance } = {}
	for name, part in parts do
		part.Name = name
		part.Size = config[name].size
		part.Material = Enum.Material.SmoothPlastic
		if not config[name].glow then
			part.TextureID = Viewmodel.texture
		end
		passive(part)
		table.insert(list, part)
	end
	if RunService:IsClient() then
		ContentProvider:PreloadAsync(list) -- otherwise it shows up in pieces
	end
	return parts
end

-- Loads the palette of a skin (client; yields the first time). Until it is there the weapon is black.
function WeaponModels.loadSkin(skinId: string)
	local skin = Skins.byId[skinId]
	if skin and not preloaded[skinId] and RunService:IsClient() then
		preloaded[skinId] = true
		local holder = Instance.new("Decal")
		holder.Texture = skin.texture
		ContentProvider:PreloadAsync({ holder })
	end
end

-- The palette of a skin; nil without one. The first time it also starts to load.
local function skinTexture(skinId: string?): string?
	local skin = Skins.byId[skinId or ""]
	if skin then
		task.spawn(WeaponModels.loadSkin, skin.id)
	end
	return if skin then skin.texture else nil
end

function WeaponModels.isLoaded(id: string): boolean
	return if loaded[id] then true else false
end

local function startLoading(id: string)
	if not loaded[id] and not loading[id] and not failed[id] and WeaponMeshParts[id] then
		loading[id] = true
		task.spawn(function()
			local ok, result = (pcall :: any)(loadModel, id)
			if ok then
				loaded[id] = result
			else
				failed[id] = true
				warn(`[WeaponModels] {id} keeps its simple blocks: {result}`)
			end
			loading[id] = nil
		end)
	end
end

-- Loads a weapon (or HANDS) when needed, a weapon with all seven attachments; yields, at most
-- `timeout` seconds. True when the weapon is there.
function WeaponModels.load(id: string, timeout: number): boolean
	startLoading(id)
	local waitFor = { id }
	if id ~= WeaponModels.HANDS then
		for _, slotId in Attachments.slotOrder do
			startLoading(attachmentModel(slotId))
			table.insert(waitFor, attachmentModel(slotId))
		end
	end
	local start = os.clock()
	local function busy(): boolean
		for _, name in waitFor do
			if loading[name] then
				return true
			end
		end
		return false
	end
	while busy() and os.clock() - start < timeout do
		task.wait()
	end
	return WeaponModels.isLoaded(id)
end

-- How far a weapon's muzzle moves forward with these attachments (the barrel attachment sticks out).
function WeaponModels.muzzleShift(attachments: { [string]: WornAttachment }?): Vector3
	local barrel = WeaponMeshParts[attachmentModel("Barrel")]
	if not attachments or not attachments.Barrel or not barrel or not barrel.Body then
		return Vector3.zero
	end
	local body = barrel.Body
	return Vector3.new(0, 0, (body.center.Z - body.joint.Z) - body.size.Z / 2)
end

-- The loaded attachments of a weapon as pieces (offset from the weapon's grip point).
local function attachmentPieces(weaponId: string, attachments: { [string]: WornAttachment }, pieces: { Piece }, texture: string?)
	local mounts = AttachmentMounts[weaponId]
	if not mounts then
		return
	end
	for slotId, attachment in attachments do
		local id = attachmentModel(slotId)
		local parts, mount = loaded[id], mounts[slotId]
		local rarity = Attachments.rarities[attachment.rarity]
		if parts and mount and rarity then
			local config = WeaponMeshParts[id]
			local tier = WeaponTiers.list[AttachmentUtil.tierOf(attachment)]
			for name, original in parts do
				local part = original:Clone()
				part.Name = `{slotId}{name}`
				if config[name].glow then
					part.Color = rarity.color
					if tier.glow then
						part.Material = Enum.Material.Neon
					end
				elseif texture then
					part.TextureID = texture
				end
				local scale = Viewmodel.mountScale[weaponId] and Viewmodel.mountScale[weaponId][slotId]
				if scale then
					part.Size *= scale
				end
				table.insert(pieces, { part = part :: BasePart, offset = mount + config[name].center - config[name].joint, spin = false })
			end
		end
	end
end

local function addSparks(part: BasePart, tier: WeaponTiers.TierConfig)
	local look = Viewmodel.sparks
	local sparks = Instance.new("ParticleEmitter")
	sparks.Name = WeaponModels.SPARKS
	sparks.Texture = VoxelMaterials.particle
	sparks.Color = ColorSequence.new(tier.color:Lerp(Color3.new(1, 1, 1), 0.5), tier.color)
	sparks.LightEmission = 1
	sparks.LightInfluence = 0
	sparks.Size = NumberSequence.new(look.size, 0)
	sparks.Lifetime = look.lifetime
	sparks.Speed = look.speed
	sparks.Shape = Enum.ParticleEmitterShape.Box
	sparks.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface -- inside the weapon nobody would see them
	sparks.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	sparks.SpreadAngle = Vector2.new(30, 30)
	sparks.Rate = tier.sparks
	sparks.LockedToPart = true
	sparks.Parent = part
end

-- The colours of the enchantments on these attachments, strongest kind first (empty: none).
local function enchantColors(attachments: { [string]: WornAttachment }): ({ Color3 }, { [string]: number })
	local levels: { [string]: number } = {}
	for _, attachment in attachments do
		for _, enchant in AttachmentUtil.enchantsOf(attachment) do
			levels[enchant.kind] = math.min(Enchantments.maxLevel, (levels[enchant.kind] or 0) + enchant.level)
		end
	end
	local kinds = {}
	for _, kind in Enchantments.kindOrder do
		if levels[kind] then
			table.insert(kinds, kind)
		end
	end
	table.sort(kinds, function(a, b)
		return levels[a] > levels[b]
	end)
	local colors = {}
	for _, kind in kinds do
		table.insert(colors, Enchantments.kinds[kind].color)
	end
	return colors, levels
end

-- An enchanted weapon: little motes in the colours of its enchantments drift off its body
-- (Enchantments.weaponGlow); more of them when the enchantments are stronger.
local function addEnchantGlow(part: BasePart, attachments: { [string]: WornAttachment })
	local colors, levels = enchantColors(attachments)
	if #colors == 0 then
		return
	end
	local total = 0
	for _, level in levels do
		total += level
	end
	local look = Enchantments.weaponGlow
	local keys = {}
	for index, color in colors do
		table.insert(keys, ColorSequenceKeypoint.new(if #colors == 1 then 0 else (index - 1) / (#colors - 1), color))
	end
	if #keys == 1 then
		table.insert(keys, ColorSequenceKeypoint.new(1, colors[1]))
	end
	local motes = Instance.new("ParticleEmitter")
	motes.Name = WeaponModels.ENCHANT_GLOW
	motes.Texture = VoxelMaterials.particle
	motes.Color = ColorSequence.new(keys)
	motes.LightEmission = 1
	motes.LightInfluence = 0
	motes.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, look.size), NumberSequenceKeypoint.new(1, 0) })
	motes.Transparency = NumberSequence.new(0.2, 1)
	motes.Lifetime = look.lifetime
	motes.Speed = look.speed
	motes.Acceleration = Vector3.new(0, look.rise, 0)
	motes.Shape = Enum.ParticleEmitterShape.Box
	motes.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	motes.SpreadAngle = Vector2.new(180, 180)
	motes.Rate = look.rate * math.min(total, look.maxLevels)
	motes.LockedToPart = false
	motes.Parent = part
end

-- One attachment alone (for the list of all attachments), in the colour of a rarity; nil until loaded.
-- Offsets are from the attachment's own origin.
function WeaponModels.buildAttachment(slotId: string, rarityId: string, tierId: string): { Piece }?
	local id = attachmentModel(slotId)
	local parts = loaded[id]
	if not parts then
		return nil
	end
	local config = WeaponMeshParts[id]
	local rarity = Attachments.rarities[rarityId]
	local tier = WeaponTiers.list[tierId] or WeaponTiers.list[WeaponTiers.order[1]]
	local pieces: { Piece } = {}
	for name, original in parts do
		local part = original:Clone()
		if config[name].glow and rarity then
			part.Color = rarity.color
			if tier.glow then
				part.Material = Enum.Material.Neon
			end
		end
		table.insert(pieces, { part = part :: BasePart, offset = config[name].center - config[name].joint, spin = false })
	end
	return pieces
end

-- The parts of a weapon in the look of a tier (nil: no tier known yet), with its attachments by slot
-- and a skin (Config/Skins) (both only on the voxel model, not on the simple blocks).
function WeaponModels.build(weaponId: string, tierId: string?, attachments: { [string]: WornAttachment }?, skinId: string?): { Piece }
	local texture = skinTexture(skinId)
	local tier = WeaponTiers.list[tierId or ""]
	local pieces: { Piece } = {}
	local parts = loaded[weaponId]
	if parts then
		local config = WeaponMeshParts[weaponId]
		for name, original in parts do
			local part = original:Clone()
			if config[name].glow then
				part.Color = if tier then tier.color else WeaponTiers.list[WeaponTiers.order[1]].color
				if tier and tier.glow then
					part.Material = Enum.Material.Neon
				end
				if tier and tier.sparks > 0 and name == "BodyGlow" then
					addSparks(part, tier)
				end
			elseif texture then
				part.TextureID = texture
			end
			table.insert(pieces, { part = part :: BasePart, offset = config[name].center - config[name].joint + (if name == "Barrels" or name == "BarrelsGlow" then Viewmodel.shapes[weaponId].spinAxis or Vector3.zero else Vector3.zero), spin = string.sub(name, 1, 7) == "Barrels" })
		end
		if attachments then
			attachmentPieces(weaponId, attachments, pieces, texture)
			local body: BasePart? = nil
			for _, piece in pieces do
				if piece.part.Name == "Body" then
					body = piece.part
				end
			end
			if body then
				addEnchantGlow(body, attachments)
			end
		end
		return pieces
	end
	local shape = Viewmodel.shapes[weaponId] or Viewmodel.shapes.Pistol
	for _, block in shape.blocks do
		local part = Instance.new("Part")
		part.Name = block.name
		part.Size = block.size
		part.Color = block.color
		part.Material = block.material
		if block.name == "TierMark" and tier then
			part.Color = tier.color
			part.Material = Enum.Material.Neon
		end
		passive(part)
		table.insert(pieces, { part = part :: BasePart, offset = block.offset, spin = block.spin == true })
	end
	return pieces
end

-- The hands and sleeves by name; `offset` from the palm (hands) or the wrist (sleeves). Nil until they have loaded.
function WeaponModels.hands(): { [string]: Piece }?
	local parts = loaded[WeaponModels.HANDS]
	if not parts then
		return nil
	end
	local config = WeaponMeshParts[WeaponModels.HANDS]
	local pieces: { [string]: Piece } = {}
	for name, original in parts do
		pieces[name] = { part = original:Clone() :: BasePart, offset = config[name].center - config[name].joint, spin = false }
	end
	return pieces
end

return WeaponModels
