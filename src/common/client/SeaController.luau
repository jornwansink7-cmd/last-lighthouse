--!strict
-- The voxel sea (Config/VoxelMaterials.sea), on this client: two layers of voxels slide over every part
-- called "Sea", and around the camera flat blocks go up and down. The blocks keep their place in the
-- world; only the ones that come near are used.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Graphics = require(ReplicatedStorage.Shared.Graphics)
local VoxelMaterials = require(ReplicatedStorage.Shared.Config.VoxelMaterials)

local config = VoxelMaterials.sea
local waves = config.waves
local HIDDEN = CFrame.new(0, -500, 0)

local SeaController = {}

local seas: { Part } = {}
local layers: { { texture: Texture, speed: Vector2, studs: number } } = {}

local function noise(x: number, z: number): number
	return (math.sin(x * 127.1 + z * 311.7) * 43758.5453) % 1
end

local function add(instance: Instance)
	if not table.find(config.names, instance.Name) or not instance:IsA("Part") or not table.find(config.materials, instance.Material) then
		return
	end
	table.insert(seas, instance)
	for _, layer in config.layers do
		local texture = Instance.new("Texture")
		texture.Name = "Waves"
		texture.Face = Enum.NormalId.Top
		texture.Texture = config.texture
		texture.StudsPerTileU, texture.StudsPerTileV = layer.studs, layer.studs
		texture.Color3 = instance.Color:Lerp(if layer.mix > 0 then Color3.new(1, 1, 1) else Color3.new(), math.abs(layer.mix))
		texture.Transparency = layer.transparency
		texture.Parent = instance
		table.insert(layers, { texture = texture, speed = layer.speed, studs = layer.studs })
	end
	instance.Destroying:Once(function()
		local index = table.find(seas, instance)
		if index then
			table.remove(seas, index)
		end
		for n = #layers, 1, -1 do
			if layers[n].texture.Parent == instance then
				table.remove(layers, n)
			end
		end
	end)
end

-- The highest water at a place (a swamp lies above the sea).
local function seaAt(x: number, z: number): Part?
	local best: Part? = nil
	for _, sea in seas do
		local offset = sea.Position
		if math.abs(x - offset.X) < sea.Size.X / 2 and math.abs(z - offset.Z) < sea.Size.Z / 2 and (not best or offset.Y > best.Position.Y) then
			best = sea
		end
	end
	return best
end

function SeaController:Start()
	workspace.DescendantAdded:Connect(add)
	for _, instance in workspace:GetDescendants() do
		add(instance)
	end

	local folder = Instance.new("Folder")
	folder.Name = "SeaWaves"
	local blocks: { BasePart } = {}
	local frames: { CFrame } = {}
	for _ = 1, (waves.around * 2 + 1) ^ 2 do
		local block = Instance.new("Part")
		block.Name = "Wave"
		block.Anchored = true
		block.CanCollide = false
		block.CanQuery = false
		block.CanTouch = false
		block.CastShadow = false
		block.Material = Enum.Material.SmoothPlastic
		block.Transparency = waves.transparency
		block.CFrame = HIDDEN
		block.Parent = folder
		table.insert(blocks, block)
		table.insert(frames, HIDDEN)
	end

	Graphics.follow(function() -- without the blocks the pictures still slide
		folder.Parent = if Graphics.isLight() then nil else workspace
	end)

	local cellX, cellZ, seaCount = math.huge, math.huge, 0
	-- What every block is doing now: its middle on the sea, or nil where there is no sea.
	local places: { Vector3? } = {}
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for _, layer in layers do
			layer.texture.OffsetStudsU = now * layer.speed.X % layer.studs
			layer.texture.OffsetStudsV = now * layer.speed.Y % layer.studs
		end
		if Graphics.isLight() then
			return
		end
		local eye = workspace.CurrentCamera.CFrame.Position
		local x, z = math.floor(eye.X / waves.cell), math.floor(eye.Z / waves.cell)
		if x ~= cellX or z ~= cellZ or #seas ~= seaCount then
			cellX, cellZ, seaCount = x, z, #seas
			local n = 0
			for i = -waves.around, waves.around do
				for j = -waves.around, waves.around do
					n += 1
					local a, b = x + i, z + j
					local px, pz = (a + noise(a, b)) * waves.cell, (b + noise(b, a + 7)) * waves.cell
					local sea = seaAt(px, pz)
					places[n] = if sea then Vector3.new(px, sea.Position.Y + sea.Size.Y / 2, pz) else nil
					if sea then
						blocks[n].Size = Vector3.new(2 + math.floor(noise(a + 3, b) * 4), 0.5, 1 + math.floor(noise(a, b + 5) * 2))
						blocks[n].Color = sea.Color:Lerp(Color3.new(1, 1, 1), waves.lighter * (0.4 + 0.6 * noise(a + 9, b)))
					end
				end
			end
		end
		for n in blocks do
			local place = places[n]
			frames[n] = if place
				then CFrame.new(place + Vector3.yAxis * (waves.rise - 0.25 + waves.height * math.sin((now / waves.time + (place.X + place.Z * 0.6) / waves.reach) * math.pi * 2)))
				else HIDDEN
		end
		if seaCount > 0 then
			workspace:BulkMoveTo(blocks, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return SeaController
