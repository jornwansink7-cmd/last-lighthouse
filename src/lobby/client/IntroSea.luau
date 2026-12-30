--!strict
-- The stormy sea of the opening film: a square of voxel blocks that rise and fall, with foam on the
-- crests (values in Config/Intro.sea). Used by IntroStorm.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Finds = require(ReplicatedStorage.Shared.Config.Finds)
local Graphics = require(ReplicatedStorage.Shared.Graphics)
local Intro = require(ReplicatedStorage.Shared.Config.Intro)
local LobbyModelBuilder = require(script.Parent.LobbyModelBuilder)

local config = Intro.sea

export type Sea = {
	update: (t: number, lower: ((x: number, z: number) -> number?)?) -> (),
}

local IntroSea = {}

local waves: { { height: number, x: number, z: number, speed: number } } = {}
for _, wave in config.waves do
	local angle, count = math.rad(wave.angle), 2 * math.pi / wave.length
	table.insert(waves, { height = wave.height, x = math.sin(angle) * count, z = math.cos(angle) * count, speed = wave.speed })
end

-- Height of the water at (x, z) of the scene.
function IntroSea.height(x: number, z: number, t: number): number
	local height = 0
	for _, wave in waves do
		height += wave.height * math.sin(x * wave.x + z * wave.z + t * wave.speed)
	end
	return height
end

-- Yields while the blocks load. `lower(x, z)` in update = the water stays under this height there (the boat).
function IntroSea.build(origin: Vector3, parent: Instance): Sea
	local block = LobbyModelBuilder.build("StormWave", CFrame.identity, Finds.texture).Water
	local crest = LobbyModelBuilder.build("StormFoam", CFrame.identity, Finds.texture).Foam
	local count = if Graphics.isLight() then config.tiles.light else config.tiles.full
	local parts: { BasePart } = {}
	local frames: { CFrame } = {}
	local spots: { Vector3 } = {}
	local turns: { CFrame } = {}
	local blockMiddle, crestMiddle = block.Size.Y / 2, crest.Size.Y / 2
	local half = (count - 1) / 2
	for i = 0, count - 1 do
		for j = 0, count - 1 do
			local copy = block:Clone()
			copy.CastShadow = false
			copy.Parent = parent
			table.insert(parts, copy)
			table.insert(spots, Vector3.new((i - half) * config.tile, 0, (j - half) * config.tile))
			table.insert(turns, CFrame.Angles(0, math.pi / 2 * ((i * 3 + j * 5 + i * j) % 4), 0))
		end
	end
	local tiles = #parts
	for index = 1, config.foams do
		local copy = crest:Clone()
		copy.CastShadow = false
		copy.Parent = parent
		parts[tiles + index] = copy
	end
	-- What lies behind the blocks, in the mist
	local far = Instance.new("Part")
	far.Name = "FarSea"
	far.Anchored = true
	far.CanCollide = false
	far.CanQuery = false
	far.CanTouch = false
	far.CastShadow = false
	far.Material = Enum.Material.SmoothPlastic
	far.Color = config.farColor
	far.Size = Vector3.new(2000, 1, 2000)
	far.Position = origin + Vector3.new(0, -4, 0)
	far.Parent = parent
	block:Destroy()
	crest:Destroy()

	local hidden = CFrame.new(origin + Vector3.new(0, -60, 0))
	local function update(t: number, lower: ((x: number, z: number) -> number?)?)
		local foam = 0
		for index = 1, tiles do
			local spot = spots[index]
			local height = IntroSea.height(spot.X, spot.Z, t)
			local limit = lower and lower(spot.X, spot.Z)
			if limit then
				height = math.min(height, limit)
			end
			height = math.floor(height / config.step + 0.5) * config.step
			frames[index] = CFrame.new(origin + Vector3.new(spot.X, height - config.surface + blockMiddle, spot.Z)) * turns[index]
			if height > config.foamFrom and not limit and foam < config.foams then
				foam += 1
				local up = math.min(height - config.foamFrom, crest.Size.Y) - crestMiddle
				frames[tiles + foam] = CFrame.new(origin + Vector3.new(spot.X, height + up, spot.Z)) * turns[index]
			end
		end
		for index = foam + 1, config.foams do
			frames[tiles + index] = hidden
		end
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	update(0)
	return { update = update }
end

return IntroSea
