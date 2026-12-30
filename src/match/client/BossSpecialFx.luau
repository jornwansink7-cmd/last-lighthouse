--!strict
-- How the own attacks of the big bosses look (Config/BossSpecials): more kinds of effects for
-- BlockFxController, which owns the blocks and models and calls `register`. They use the voxel models of set
-- DefenseO; as long as one is not imported or still loading, plain blocks take its place. Every kind gets its values from the
-- folder of match/server/BossSpecials; `get` reads them live, so a folder can move its effect.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LaserPath = require(ReplicatedStorage.Shared.LaserPath)
local MeshFx = require(script.Parent.MeshFx)

export type Data = { center: Vector3, radius: number, color: Color3, time: number, get: (name: string) -> any }
export type Update = (time: number) -> boolean
export type Draw = (data: Data, blocks: { Part }, pieces: { MeshFx.Piece }) -> Update
export type TakePiece = (list: { MeshFx.Piece }, id: string, tint: Color3?) -> MeshFx.Piece?
export type Take = (list: { Part }, size: Vector3, color: Color3, transparency: number, glowing: boolean) -> Part

local HIDDEN = CFrame.new(0, -500, 0)
local UP = Vector3.yAxis
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new()
local MAGNET_HEIGHT = 24 -- studs over the middle of the boss
local SLIME_TILE = 12 -- studs, of the model SlimeTile
local SLIME_TILES = 3 -- tiles to every side of the boss
local RAFT_HEIGHT = 3.2 -- of the model SlimeRaft
local TAIL_STEP = 5 -- studs per piece of the tail
local SEGMENT_HEIGHT = 2.8 -- of the model TentacleSegment
local TAU = math.pi * 2
local MAX_AGE = 30 -- seconds: an effect whose end never arrived
local GLOW_DIM = 0.3 -- towards black: brighter glowing blocks blur into spots

local BossSpecialFx = {}

local function noise(n: number): number
	return (math.sin(n * 127.1) * 43758.5453) % 1
end

local function groundUnder(point: Vector3, params: RaycastParams): number
	local result = workspace:Raycast(point + UP * 5, UP * -60, params)
	return if result then result.Position.Y else point.Y
end

function BossSpecialFx.register(draw: { [string]: any }, take: Take, takePiece: TakePiece)
	local kinds: { [string]: Draw } = {}

	-- One of each of these models, or nil when one of them is not there.
	local function all(pieces: { MeshFx.Piece }, ids: { string }): { MeshFx.Piece }?
		for _, id in ids do
			if not MeshFx.ready(id) then
				MeshFx.preload(id)
				return nil
			end
		end
		local found = {}
		for index, id in ids do
			found[index] = takePiece(pieces, id) :: MeshFx.Piece
		end
		return found
	end

	-- Blocks that fly in towards the boss, faster when the pull starts.
	function kinds.Magnet(data, blocks, pieces)
		local middle: Vector3 = data.get("Middle") or data.center
		local windup = data.get("Windup") or 1
		local scrap = all(pieces, { "MagnetHorseshoe", "MagnetGear", "MagnetBolt", "MagnetPlate" })
		if scrap then
			local magnet = scrap[1]
			local flying = { scrap[2], scrap[3], scrap[4] }
			for n = 4, 34 do
				local more = takePiece(pieces, ({ "MagnetGear", "MagnetBolt", "MagnetPlate" })[n % 3 + 1])
				if more then
					table.insert(flying, more)
				end
			end
			return function(time)
				local speed = if time < windup then 0.35 else 0.9
				local shake = if time < windup then 0 else math.sin(time * 45) * 0.25
				local camera = workspace.CurrentCamera.CFrame.Position
				local at = middle + UP * MAGNET_HEIGHT * math.min(1, time * 2) + Vector3.new(shake, 0, 0)
				MeshFx.place(magnet, CFrame.lookAt(at, Vector3.new(camera.X, at.Y, camera.Z)), Vector3.one * 1.6, 0, true)
				for n, piece in flying do
					local progress = (noise(n + 3) + time * speed) % 1
					local away = 3 + (1 - progress) ^ 1.5 * 46
					local angle = noise(n + 9) * TAU + progress * 1.6
					local height = (noise(n + 5) - 0.4) * 24 * (1 - progress)
					MeshFx.place(piece, CFrame.new(middle + Vector3.new(math.cos(angle) * away, height, math.sin(angle) * away)) * CFrame.Angles(time * 4 + n, n, 0), nil, 0, true)
				end
				return time < MAX_AGE
			end
		end
		local cubes = {}
		for n = 1, 46 do
			local color = if n % 3 == 0 then Color3.fromRGB(70, 200, 225) else data.color
			cubes[n] = take(blocks, Vector3.one * (0.5 + noise(n)), color:Lerp(BLACK, GLOW_DIM), 0, true)
		end
		return function(time)
			local speed = if time < windup then 0.35 else 0.9
			for n, block in cubes do
				local progress = (noise(n + 3) + time * speed) % 1
				local away = 4 + (1 - progress) ^ 1.5 * 46
				local angle = noise(n + 9) * TAU + progress * 1.6
				local height = (noise(n + 5) - 0.4) * 24 * (1 - progress)
				block.CFrame = CFrame.new(middle + Vector3.new(math.cos(angle) * away, height, math.sin(angle) * away)) * CFrame.Angles(time * 4 + n, n, 0)
			end
			return time < MAX_AGE
		end
	end

	-- A burning piece of ground.
	function kinds.FirePatch(data, blocks, pieces)
		local fires = all(pieces, { "GroundFire", "GroundFireB" })
		if fires then
			local turn = CFrame.new(data.center) * (data.get("Turn") or CFrame.identity)
			local wide = data.radius / 6
			return function(time)
				local grow = math.min(1, time * 5)
				local second = math.floor(time * 7 + data.center.X) % 2 == 1
				for n, fire in fires do
					if (n == 2) == second then
						MeshFx.place(fire, turn, Vector3.new(wide, grow * (0.95 + 0.25 * math.sin(time * 9 + data.center.Z)), wide))
					else
						MeshFx.hide(fire)
					end
				end
				return time < MAX_AGE
			end
		end
		local flames = {}
		for n = 1, 6 do
			local color = if n % 3 == 0 then Color3.fromRGB(255, 205, 80) elseif n % 3 == 1 then data.color else Color3.fromRGB(205, 60, 25)
			local at = Vector3.new((noise(n + data.center.X) - 0.5) * 2 * data.radius, 0, (noise(n * 2 + data.center.Z) - 0.5) * 2 * data.radius * 0.7)
			table.insert(flames, { block = take(blocks, Vector3.one, color:Lerp(BLACK, GLOW_DIM), 0.05, true), at = at, wide = 1.4 + noise(n + 2) * 1.4 })
		end
		return function(time)
			local grow = math.min(1, time * 5)
			for n, flame in flames do
				local tall = (2 + 1.8 * math.abs(math.sin(time * (5 + n) + n * 2))) * grow
				flame.block.Size = Vector3.new(flame.wide, math.max(tall, 0.1), flame.wide)
				flame.block.CFrame = CFrame.new(data.center + flame.at + UP * tall / 2) * CFrame.Angles(0, n + math.floor(time * 6) * 0.3, 0)
			end
			return time < MAX_AGE
		end
	end

	-- Blocks that rise in a circle: "stand here".
	function kinds.Beacon(data, blocks, pieces)
		local safe = all(pieces, { "SafeRing", "SafeArrow" })
		if safe then
			local wide = data.radius / 5
			return function(time)
				MeshFx.place(safe[1], CFrame.new(data.center) * CFrame.Angles(0, time * 0.5, 0), Vector3.new(wide, math.min(1, time * 4), wide))
				MeshFx.place(safe[2], CFrame.new(data.center + UP * (8 + math.sin(time * 5) * 0.9)) * CFrame.Angles(0, time * 2, 0), Vector3.one * 1.3, 0, true)
				return time < MAX_AGE
			end
		end
		local cubes = {}
		for n = 1, 14 do
			cubes[n] = take(blocks, Vector3.one * 0.7, data.color:Lerp(if n % 2 == 0 then WHITE else BLACK, 0.2), 0, true)
		end
		return function(time)
			for n, block in cubes do
				local rise = (time * 0.6 + n / #cubes) % 1
				local angle = n / #cubes * TAU * 2 + time
				block.Transparency = rise ^ 2
				block.CFrame = CFrame.new(data.center + Vector3.new(math.cos(angle) * data.radius, rise * 9, math.sin(angle) * data.radius)) * CFrame.Angles(0, angle, 0)
			end
			return time < MAX_AGE
		end
	end

	-- Snow that blows out of the boss.
	function kinds.Snow(data, blocks, pieces)
		if MeshFx.ready("SnowFlake") then
			local storm = {}
			for n = 1, 60 do
				storm[n] = takePiece(pieces, "SnowFlake") :: MeshFx.Piece
			end
			return function(time)
				for n, flake in storm do
					local progress = (noise(n + 4) + time * 0.55) % 1
					local angle = noise(n + 8) * TAU + progress * 2.5
					local away = 3 + progress * data.radius
					local at = data.center + Vector3.new(math.cos(angle) * away, (noise(n + 6) - 0.6) * 18 * (0.4 + progress), math.sin(angle) * away)
					MeshFx.place(flake, CFrame.new(at) * CFrame.Angles(time * 2 + n, n * 2, time * 3), Vector3.one * (0.6 + noise(n) * 0.8), 0, true)
				end
				return time < MAX_AGE
			end
		end
		local flakes = {}
		for n = 1, 60 do
			flakes[n] = take(blocks, Vector3.one * (0.35 + noise(n) * 0.5), data.color:Lerp(WHITE, noise(n + 1) * 0.7), 0.1, false)
		end
		return function(time)
			for n, block in flakes do
				local progress = (noise(n + 4) + time * 0.55) % 1
				local angle = noise(n + 8) * TAU + progress * 2.5
				local away = 3 + progress * data.radius
				block.CFrame = CFrame.new(data.center + Vector3.new(math.cos(angle) * away, (noise(n + 6) - 0.6) * 18 * (0.4 + progress), math.sin(angle) * away)) * CFrame.Angles(time * 3 + n, n, 0)
			end
			return time < MAX_AGE
		end
	end

	-- Ice round a player who stood still.
	function kinds.IceBlock(data, blocks, pieces)
		local prison = takePiece(pieces, "IcePrison")
		if prison then
			return function(time)
				if time >= data.time then
					return false
				end
				local shake = if time > data.time - 0.4 then math.sin(time * 70) * 0.12 else 0
				MeshFx.place(prison, CFrame.new(data.center + Vector3.new(shake, -3, 0)), Vector3.new(1, math.min(1, time * 6), 1), 0.25)
				return true
			end
		end
		local cubes = {}
		for n = 0, 7 do
			local angle = n / 8 * TAU
			local tall = 4.5 + noise(n) * 3
			local block = take(blocks, Vector3.new(1.7, tall, 1.2), data.color:Lerp(WHITE, noise(n + 3) * 0.5), 0.35, false)
			cubes[n + 1] = { block = block, at = CFrame.Angles(0, angle, 0) * CFrame.new(0, tall / 2 - 3, 2.5) * CFrame.Angles(math.rad(-8), 0, 0) }
		end
		return function(time)
			if time >= data.time then
				return false
			end
			local shake = if time > data.time - 0.4 then math.sin(time * 70) * 0.12 else 0
			local grow = math.min(1, time * 6)
			for _, piece in cubes do
				piece.block.CFrame = CFrame.new(data.center + Vector3.new(shake, -6 * (1 - grow), 0)) * piece.at
			end
			return true
		end
	end

	-- An arm out of the ground that bends towards what it holds; it whips when it is hit.
	function kinds.Tentacle(data, blocks, pieces)
		local toward: Vector3 = data.get("Toward") or data.center + UP * 10
		local count = 11
		local arm = all(pieces, { "TentacleHole", "TentacleTip" })
		local segments: { MeshFx.Piece } = {}
		if arm then
			for n = 1, count - 1 do
				local segment = takePiece(pieces, "TentacleSegment")
				if segment then
					segments[n] = segment
				end
			end
		end
		local modelled = arm ~= nil and #segments == count - 1
		local bodies, suckers = {}, {}
		for n = 1, count do
			local size = 4.2 - n * 0.27
			bodies[n] = take(blocks, Vector3.new(size, 2.4, size), data.color:Lerp(BLACK, if n % 2 == 0 then 0.1 else 0.28), if modelled then 1 else 0, false)
			suckers[n] = take(blocks, Vector3.new(size * 0.45, 0.9, 0.5), Color3.fromRGB(235, 170, 190), if modelled then 1 else 0, false)
		end
		local hitsBefore, hitAt = data.get("HitsLeft"), -1
		local over = toward - data.center
		local flat = Vector3.new(over.X, 0, over.Z)
		local facing = if flat.Magnitude > 0.5 then flat.Unit else Vector3.zAxis
		return function(time)
			local hits = data.get("HitsLeft")
			if hits ~= hitsBefore then
				hitsBefore, hitAt = hits, time
			end
			if data.get("Time") and time > data.time then
				return false
			end
			local grow = math.min(1, time * 4)
			local jolt = if time - hitAt < 0.25 then math.sin(time * 60) * 0.7 else 0
			local before = data.center - UP * 2
			if modelled and arm then
				MeshFx.place(arm[1], CFrame.new(data.center), Vector3.new(1, grow, 1))
			end
			for n, block in bodies do
				local t = n / count
				-- Up first, then over to the player.
				local at = data.center + facing * (flat.Magnitude * t ^ 3) + UP * (math.sin(t * math.pi * 0.62) * 15 * grow - 1)
				at += facing:Cross(UP) * (math.sin(time * 2.4 + n * 0.5) * 0.9 * t + jolt * t)
				local axis = at - before
				local frame = CFrame.lookAt(at, at + facing, if axis.Magnitude > 0.1 then axis.Unit else UP)
				block.CFrame = frame
				suckers[n].CFrame = frame * CFrame.new(0, 0, -block.Size.Z / 2)
				if modelled and arm then
					local long = axis.Magnitude
					if n == count then
						MeshFx.place(arm[2], frame * CFrame.new(0, -1, 0), Vector3.one * 0.75)
					else -- as long as the step to the one before, with some overlap
						MeshFx.place(segments[n], frame * CFrame.new(0, -long / 2, 0), Vector3.new(block.Size.X / 4, long * 1.25 / SEGMENT_HEIGHT, block.Size.X / 4), 0, true)
					end
				end
				before = at
			end
			return time < MAX_AGE
		end
	end

	-- A mask that lights up: rays grow until it flashes.
	function kinds.Gaze(data, blocks, pieces)
		local windup = data.get("Windup") or 2
		local mask = all(pieces, { "GazeEye", "GazeRay" })
		if mask then
			local beams = { mask[2] }
			for n = 2, 14 do
				beams[n] = takePiece(pieces, "GazeRay") :: MeshFx.Piece
			end
			return function(time)
				local charge = math.min(1, time / windup)
				local flash = if time >= windup then 1 else 0
				local frame = CFrame.lookAt(data.center, workspace.CurrentCamera.CFrame.Position)
				local size = 0.3 + charge ^ 2 * 1 + flash * (0.6 + math.sin(time * 30) * 0.12)
				MeshFx.place(mask[1], frame * CFrame.new(0, 0, -6), Vector3.one * size, 0, true)
				for n, beam in beams do
					local long = (0.4 + 1.6 * charge ^ 2 + flash * 4) * (0.7 + 0.3 * math.sin(time * 5 + n * 2))
					MeshFx.place(beam, frame * CFrame.Angles(0, 0, n / #beams * TAU + time * 0.5) * CFrame.new(0, size * 5.5, -5), Vector3.new(1 + flash, long, 1))
				end
				return time < MAX_AGE
			end
		end
		local core = take(blocks, Vector3.one, data.color:Lerp(WHITE, 0.3), 0, true)
		local rays = {}
		for n = 1, 14 do
			rays[n] = take(blocks, Vector3.one, data.color:Lerp(BLACK, if n % 2 == 0 then 0.1 else GLOW_DIM), 0.25, true)
		end
		return function(time)
			local charge = math.min(1, time / windup)
			local flash = if time >= windup then 1 else 0
			local camera = workspace.CurrentCamera
			local frame = CFrame.lookAt(data.center, camera.CFrame.Position)
			local size = 0.8 + charge ^ 2 * 2.5 + flash * (2 + math.sin(time * 30) * 0.4)
			core.Size = Vector3.new(size * 1.6, size, size)
			core.CFrame = frame * CFrame.new(0, 0, -2) * CFrame.Angles(0, 0, time)
			for n, ray in rays do
				local long = (2 + 7 * charge ^ 2 + flash * 16) * (0.7 + 0.3 * math.sin(time * 5 + n * 2))
				ray.Size = Vector3.new(0.7 + flash * 0.5, long, 0.5)
				ray.CFrame = frame * CFrame.Angles(0, 0, n / #rays * TAU + time * 0.5) * CFrame.new(0, size * 0.6 + long / 2, -1)
			end
			return time < MAX_AGE
		end
	end

	-- A round light on the ground that wanders off (attribute Center).
	function kinds.SoulLight(data, blocks, pieces)
		local souls = all(pieces, { "SoulRing", "SoulWisp" })
		if souls then
			local params = LaserPath.params()
			local ghosts = { souls[2] }
			for n = 2, 9 do
				ghosts[n] = takePiece(pieces, "SoulWisp") :: MeshFx.Piece
			end
			local at, before = data.center, 0
			local wide = data.radius / 9
			local glow = take(blocks, Vector3.new(0.15, data.radius * 2, data.radius * 2), data.color:Lerp(BLACK, 0.2), 0.75, true)
			glow.Shape = Enum.PartType.Cylinder
			return function(time)
				at = at:Lerp(data.get("Center") or at, math.min(1, (time - before) * 14))
				before = time
				local ground = Vector3.new(at.X, groundUnder(at, params), at.Z)
				glow.CFrame = CFrame.new(ground + UP * 0.12) * CFrame.Angles(0, 0, math.pi / 2)
				MeshFx.place(souls[1], CFrame.new(ground) * CFrame.Angles(0, time * 0.3, 0), Vector3.new(wide, 1, wide))
				for n, ghost in ghosts do
					local angle = n / #ghosts * TAU - time * 0.7
					local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
					local place = ground + out * data.radius + UP * (4.5 + math.sin(time * 2 + n * 1.7) * 1.2)
					MeshFx.place(ghost, CFrame.lookAt(place, place + out:Cross(UP)), Vector3.one * 1.3, 0.2, true)
				end
				return time < MAX_AGE
			end
		end
		local params = LaserPath.params()
		local rows, edge = {}, {}
		local count = 9
		local row = data.radius * 2 / count
		for n = 1, count do
			local z = -data.radius + (n - 0.5) * row
			local width = math.sqrt(math.max(0, data.radius ^ 2 - z * z)) * 2
			rows[n] = { block = take(blocks, Vector3.new(width, 0.25, row), data.color:Lerp(BLACK, 0.2 + (n % 2) * 0.1), 0.62, true), z = z }
		end
		for n = 1, 26 do
			edge[n] = take(blocks, Vector3.new(0.8, 0.8, 0.8), data.color:Lerp(WHITE, (n % 3) * 0.2), 0, true)
		end
		local at = data.center
		local before = 0
		return function(time)
			local goal: Vector3 = data.get("Center") or at
			at = at:Lerp(goal, math.min(1, (time - before) * 14))
			before = time
			local ground = Vector3.new(at.X, groundUnder(at, params), at.Z)
			for _, item in rows do
				item.block.CFrame = CFrame.new(ground + Vector3.new(0, 0.2, item.z))
			end
			for n, block in edge do
				local angle = n / #edge * TAU + time * 0.4
				local up = 0.6 + math.abs(math.sin(time * 2 + n * 1.7)) * 2.4
				block.CFrame = CFrame.new(ground + Vector3.new(math.cos(angle) * data.radius, up, math.sin(angle) * data.radius)) * CFrame.Angles(time + n, time * 1.3, 0)
			end
			return time < MAX_AGE
		end
	end

	-- A big rough stone that rolls over the ground.
	function kinds.Boulder(data, blocks, pieces)
		local params = LaserPath.params()
		local direction: Vector3 = data.get("Direction") or Vector3.zAxis
		local speed: number = data.get("Speed") or 30
		local r = data.radius
		local stone = takePiece(pieces, "TempleBoulder")
		if stone then
			local axis = UP:Cross(direction).Unit
			local facing = CFrame.lookAlong(Vector3.zero, direction).Rotation
			local height = data.center.Y
			return function(time)
				if time > data.time then
					return false
				end
				local point = data.center + direction * (speed * time)
				height += (groundUnder(Vector3.new(point.X, height, point.Z), params) - height) * 0.35
				MeshFx.place(stone, CFrame.new(point.X, height + r, point.Z) * CFrame.fromAxisAngle(axis, speed * time / r) * facing, Vector3.one * (r / 4), 0, true)
				return true
			end
		end
		local shapes = {}
		local function piece(at: Vector3, size: Vector3, shade: number)
			table.insert(shapes, { block = take(blocks, size, data.color:Lerp(if shade > 0 then WHITE else BLACK, math.abs(shade)), 0, false), at = CFrame.new(at) })
		end
		piece(Vector3.zero, Vector3.new(r * 1.45, r * 1.45, r * 1.45), -0.25)
		piece(Vector3.zero, Vector3.new(r * 2, r * 1.05, r * 1.05), 0)
		piece(Vector3.zero, Vector3.new(r * 1.05, r * 2, r * 1.05), 0.08)
		piece(Vector3.zero, Vector3.new(r * 1.05, r * 1.05, r * 2), -0.1)
		for n = 1, 6 do
			local side = ({ Vector3.xAxis, -Vector3.xAxis, UP, -UP, Vector3.zAxis, -Vector3.zAxis })[n]
			piece(side * r * 0.85 + Vector3.new(noise(n) - 0.5, noise(n + 1) - 0.5, noise(n + 2) - 0.5) * r * 0.6, Vector3.one * r * (0.4 + noise(n + 3) * 0.2), if n % 2 == 0 then 0.18 else -0.35)
		end
		local moss = take(blocks, Vector3.new(r * 0.9, r * 0.2, r * 0.9), Color3.fromRGB(86, 130, 62), 0, false)
		table.insert(shapes, { block = moss, at = CFrame.new(0, r * 0.98, 0) })
		local axis = UP:Cross(direction).Unit
		local height = data.center.Y
		return function(time)
			if time > data.time then
				for _, item in shapes do
					item.block.CFrame = HIDDEN
				end
				return false
			end
			local point = data.center + direction * (speed * time)
			height += (groundUnder(Vector3.new(point.X, height, point.Z), params) - height) * 0.35
			local frame = CFrame.new(point.X, height + r * 0.95, point.Z) * CFrame.fromAxisAngle(axis, speed * time / r)
			for _, item in shapes do
				item.block.CFrame = frame * item.at
			end
			return true
		end
	end

	-- Blocks of lightning that circle round the boss.
	function kinds.StormShield(data, blocks, pieces)
		local storm = all(pieces, { "StormBolt", "StormCloud" })
		if storm then
			local windup = data.get("Windup") or 1
			local bolts, clouds = { storm[1] }, { storm[2] }
			for n = 2, 26 do
				bolts[n] = takePiece(pieces, "StormBolt") :: MeshFx.Piece
			end
			for n = 2, 9 do
				clouds[n] = takePiece(pieces, "StormCloud") :: MeshFx.Piece
			end
			return function(time)
				local up = math.min(1, time / windup)
				local r = data.radius * (0.4 + 0.6 * up)
				for n, bolt in bolts do
					local lift = (n / #bolts * 2 - 1) * 0.9
					local angle = n * 2.4 + time * (if n % 2 == 0 then 2 else -1.5)
					local flat = math.sqrt(1 - lift * lift)
					local at = data.center + Vector3.new(math.cos(angle) * flat, lift * 1.35, math.sin(angle) * flat) * r
					if up == 1 and noise(n + math.floor(time * 12)) < 0.3 then
						MeshFx.hide(bolt)
					else
						MeshFx.place(bolt, CFrame.new(at) * CFrame.Angles(0, -angle + math.pi / 2, noise(n) - 0.5), Vector3.one * (0.5 + 0.7 * up), 0, true)
					end
				end
				for n, cloud in clouds do
					local angle = n / #clouds * TAU + time * 0.8
					MeshFx.place(cloud, CFrame.new(data.center + Vector3.new(math.cos(angle) * r, data.radius * 1.25, math.sin(angle) * r)) * CFrame.Angles(0, -angle, 0), Vector3.one * up, 0, true)
				end
				return time < MAX_AGE
			end
		end
		local windup = data.get("Windup") or 1
		local cubes = {}
		for n = 1, 54 do
			cubes[n] = take(blocks, Vector3.new(0.5, 2.6, 0.5), data.color:Lerp(if n % 4 == 0 then Color3.fromRGB(120, 190, 255) else BLACK, 0.25), 0, true)
		end
		return function(time)
			local up = math.min(1, time / windup)
			for n, block in cubes do
				local lift = (n / #cubes * 2 - 1) * 0.95
				local angle = n * 2.4 + time * (if n % 2 == 0 then 2 else -1.5)
				local flat = math.sqrt(1 - lift * lift)
				local r = data.radius * (0.4 + 0.6 * up)
				block.Transparency = if noise(n + math.floor(time * 14)) < 0.25 then 0.8 else 1 - up
				block.CFrame = CFrame.new(data.center + Vector3.new(math.cos(angle) * flat, lift * 1.35, math.sin(angle) * flat) * r) * CFrame.Angles(0, -angle, noise(n) * 2 - 1)
			end
			return time < MAX_AGE
		end
	end

	-- A dark figure on the way a player walked, `Delay` seconds behind.
	function kinds.Shadow(data, blocks, pieces)
		local player = Players:GetPlayerByUserId(data.get("UserId") or 0)
		local delay: number, windup: number = data.get("Delay") or 1, data.get("Windup") or 1
		local dark = Color3.fromRGB(24, 16, 34)
		local body = all(pieces, { "ShadowBody", "ShadowLeg", "ShadowArm" })
		local limbs: { { piece: MeshFx.Piece, at: CFrame, long: number, swing: number } } = {}
		if body then
			local leg, arm = takePiece(pieces, "ShadowLeg"), takePiece(pieces, "ShadowArm")
			if leg and arm then
				limbs = {
					{ piece = body[2], at = CFrame.new(-0.55, -0.7, 0), long = 2.4, swing = 1 },
					{ piece = leg, at = CFrame.new(0.55, -0.7, 0), long = 2.4, swing = -1 },
					{ piece = body[3], at = CFrame.new(-1.4, 1.2, -0.2) * CFrame.Angles(math.rad(75), 0, 0), long = 2.6, swing = -0.5 },
					{ piece = arm, at = CFrame.new(1.4, 1.2, -0.2) * CFrame.Angles(math.rad(75), 0, 0), long = 2.6, swing = 0.5 },
				}
			end
		end
		local unseen = if body then 1 else 0
		local parts = {
			{ block = take(blocks, Vector3.new(2, 2.2, 1.1), dark, math.max(0.1, unseen), false), at = CFrame.new(0, 0, 0), swing = 0 },
			{ block = take(blocks, Vector3.new(1.3, 1.3, 1.3), dark, math.max(0.1, unseen), false), at = CFrame.new(0, 1.8, 0), swing = 0 },
			{ block = take(blocks, Vector3.new(0.9, 2.3, 0.9), dark, math.max(0.1, unseen), false), at = CFrame.new(-0.5, -2, 0), swing = 1 },
			{ block = take(blocks, Vector3.new(0.9, 2.3, 0.9), dark, math.max(0.1, unseen), false), at = CFrame.new(0.5, -2, 0), swing = -1 },
			{ block = take(blocks, Vector3.new(0.8, 2.2, 0.8), dark, math.max(0.1, unseen), false), at = CFrame.new(-1.4, 0.3, -0.7) * CFrame.Angles(math.rad(75), 0, 0), swing = -0.5 },
			{ block = take(blocks, Vector3.new(0.8, 2.2, 0.8), dark, math.max(0.1, unseen), false), at = CFrame.new(1.4, 0.3, -0.7) * CFrame.Angles(math.rad(75), 0, 0), swing = 0.5 },
			{ block = take(blocks, Vector3.new(0.35, 0.25, 0.2), data.color, unseen, true), at = CFrame.new(-0.3, 1.9, -0.7), swing = 0 },
			{ block = take(blocks, Vector3.new(0.35, 0.25, 0.2), data.color, unseen, true), at = CFrame.new(0.3, 1.9, -0.7), swing = 0 },
		}
		local wisps = {}
		for n = 1, 8 do
			wisps[n] = take(blocks, Vector3.one * 0.6, data.color:Lerp(BLACK, 0.45), 0.2, true)
		end
		local trail: { { time: number, at: Vector3 } } = {}
		local first = 1
		local facing = Vector3.zAxis
		return function(time)
			local character = player and player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				table.insert(trail, { time = time, at = root.Position })
			end
			while trail[first + 1] and trail[first + 1].time <= time - delay do
				first += 1
			end
			local now = trail[first]
			if not now or time < windup * 0.6 then
				return time < MAX_AGE
			end
			local ahead = trail[math.min(first + 8, #trail)].at - now.at
			local flat = Vector3.new(ahead.X, 0, ahead.Z)
			if flat.Magnitude > 0.3 then
				facing = facing:Lerp(flat.Unit, 0.3)
			end
			local frame = CFrame.lookAt(now.at, now.at + facing)
			local stride = math.sin(time * 11) * math.min(1, flat.Magnitude) * 0.6
			for _, item in parts do
				item.block.CFrame = frame * item.at * CFrame.new(0, 1, 0) * CFrame.Angles(stride * item.swing, 0, 0) * CFrame.new(0, -1, 0)
			end
			if body then
				MeshFx.place(body[1], frame * CFrame.new(0, -0.9, 0))
				for _, limb in limbs do
					MeshFx.place(limb.piece, frame * limb.at * CFrame.Angles(stride * limb.swing, 0, 0) * CFrame.new(0, -limb.long, 0))
				end
			end
			for n, block in wisps do
				local rise = (time * 0.9 + n / #wisps) % 1
				block.CFrame = frame * CFrame.new((noise(n) - 0.5) * 2.6, rise * 5 - 3, 0.6 + noise(n + 2)) * CFrame.Angles(time * 2, n, 0)
			end
			return time < MAX_AGE
		end
	end

	-- Eyes in the dark that grow as his blow comes closer and flicker in the light (attribute Light).
	function kinds.DarkEyes(data, blocks, pieces)
		local face = takePiece(pieces, "DarkEyes")
		local eyes = {}
		if not face then
			for n = 1, 2 do
				eyes[n] = take(blocks, Vector3.new(2.6, 1.4, 0.4), data.color:Lerp(BLACK, GLOW_DIM), 0, true)
			end
		end
		return function(time)
			local at: Vector3 = data.get("Center") or data.center
			local light: number = data.get("Light") or 0
			local frame = CFrame.lookAt(at, workspace.CurrentCamera.CFrame.Position) * CFrame.new(0, 0, -9) -- in front of his body
			local shake = light * 0.7
			frame *= CFrame.new(math.sin(time * 50) * shake, math.cos(time * 43) * shake, 0)
			local size = (0.6 + 0.7 * math.min(1, time / data.time)) * (1 - light * 0.5)
			if face then
				MeshFx.place(face, frame, Vector3.one * size, 0, true)
			else
				for n, eye in eyes do
					local side = if n == 1 then -1 else 1
					eye.CFrame = frame * CFrame.new(side * 2.4 * size, 0, 0) * CFrame.Angles(0, 0, side * 0.35)
				end
			end
			return time < MAX_AGE
		end
	end

	-- A sea of slime round Center that rises to `radius` studs and sinks away at the end.
	function kinds.SlimeFlood(data, blocks, pieces)
		local windup: number = data.get("Windup") or 1
		local model = if MeshFx.ready("SewerSlimeTile") then "SewerSlimeTile" else "SlimeTile" -- the darker one of the sewer
		local modelled = MeshFx.ready(model)
		if not modelled then
			MeshFx.preload(model)
		end
		local tiles = {}
		for x = -SLIME_TILES, SLIME_TILES do
			for z = -SLIME_TILES, SLIME_TILES do
				local at = Vector3.new(x, 0, z) * SLIME_TILE
				if modelled then
					table.insert(tiles, { piece = takePiece(pieces, model), block = nil :: Part?, at = at })
				else
					local shade = data.color:Lerp(BLACK, 0.25 + ((x + z) % 2) * 0.1)
					table.insert(tiles, { piece = nil :: MeshFx.Piece?, block = take(blocks, Vector3.new(SLIME_TILE, 0.5, SLIME_TILE), shade, 0.1, false), at = at })
				end
			end
		end
		return function(time)
			local up = math.clamp((time - windup * 0.3) / (windup * 0.7), 0, 1)
			up = math.min(up, math.max(0, (data.time - time) / 0.6))
			for n, tile in tiles do
				local at = data.center + tile.at + UP * (data.radius * up - 0.6 + math.sin(time * 2 + n * 1.3) * 0.12)
				if tile.piece then
					MeshFx.place(tile.piece, CFrame.new(at), nil, 0, false, math.sin(time * 3 + n) * 0.35)
				elseif tile.block then
					tile.block.CFrame = CFrame.new(at)
				end
			end
			return time < MAX_AGE
		end
	end

	-- The deck of a raft lies at Center.
	function kinds.SlimeRaft(data, blocks, pieces)
		local raft = takePiece(pieces, "SlimeRaft")
		local arrow = take(blocks, Vector3.new(1.2, 3, 1.2), data.color, 0, true)
		local deck = if raft then nil else take(blocks, Vector3.new(data.radius * 2, 0.8, data.radius * 2), Color3.fromRGB(122, 84, 52), 0, false)
		return function(time)
			local rise = math.min(1, time * 2)
			local at = data.center - UP * (1 - rise) * 6
			if raft then
				MeshFx.place(raft, CFrame.new(at - UP * RAFT_HEIGHT), Vector3.one * (data.radius / 4.5))
			elseif deck then
				deck.CFrame = CFrame.new(at - UP * 0.4)
			end
			arrow.CFrame = CFrame.new(at + UP * (8 + math.sin(time * 5) * 0.8)) * CFrame.Angles(0, time * 2, 0)
			return time < MAX_AGE
		end
	end

	-- A tail that lies on the ground and sweeps there and back (LaserPath.sweep, as on the server).
	function kinds.TailSweep(data, blocks, pieces)
		local aim: Vector3 = data.get("Aim") or Vector3.zAxis
		local windup: number, sweepTime: number, arc: number = data.get("Windup") or 1, data.get("Sweep") or 2, data.get("Arc") or 180
		local params = LaserPath.params()
		local count = math.floor(data.radius / TAIL_STEP)
		local parts = all(pieces, { "TailFin", "TailSegment" })
		local segments = {}
		for n = 1, count do
			if parts then
				segments[n] = { piece = if n == count then parts[1] elseif n == 1 then parts[2] else takePiece(pieces, "TailSegment"), block = nil :: Part? }
			else
				local size = 3.2 - n / count * 1.6
				segments[n] = { piece = nil :: MeshFx.Piece?, block = take(blocks, Vector3.new(size, size, TAIL_STEP + 0.4), data.color:Lerp(BLACK, 0.15 + (n % 2) * 0.15), 0, false) }
			end
		end
		return function(time)
			local angle, sweep = LaserPath.sweep(time - windup, sweepTime, data.time - windup, arc)
			local grow = math.min(1, time * 2 / windup)
			local bend = if sweep == 1 then -1 elseif sweep == 2 then 1 else 0
			for n, segment in segments do
				local t = n / count
				-- The end trails a little: what hurts is the straight line, so only slightly.
				local direction = LaserPath.direction(aim, angle + bend * t * t * 0.05)
				local at = data.center + direction * (n * TAIL_STEP * grow)
				at = Vector3.new(at.X, groundUnder(at, params) + 1.3 + math.sin(time * 9 - n * 0.8) * 0.15, at.Z)
				local frame = CFrame.lookAlong(at, direction)
				if segment.piece then
					local size = if n == count then 1 else 1.05 - t * 0.45
					MeshFx.place(segment.piece, frame, Vector3.new(size, size, 1), 0, true)
				elseif segment.block then
					segment.block.CFrame = frame
				end
			end
			return time < MAX_AGE
		end
	end

	-- Thrown from the boss, then it counts down: it swells faster and faster.
	function kinds.Dynamite(data, blocks, pieces)
		local windup: number = data.get("Windup") or 1
		local from: Vector3 = data.get("From") or data.center
		local bomb = takePiece(pieces, "DynamiteBundle")
		local block = if bomb then nil else take(blocks, Vector3.new(2.4, 3, 2.4), Color3.fromRGB(200, 60, 50), 0, false)
		local spark = take(blocks, Vector3.one, data.color, 0, true)
		return function(time)
			local fly = math.min(1, time / windup)
			local at = from:Lerp(data.center, fly) + UP * math.sin(fly * math.pi) * 14
			local turn = if fly < 1 then CFrame.Angles(time * 9, time * 5, 0) else CFrame.identity
			local left = math.max(0.1, data.time - time)
			local beat = math.max(0, math.sin(time * TAU * (1 + 2.5 / left)))
			local size = 1.25 + beat * 0.18
			if bomb then
				MeshFx.place(bomb, CFrame.new(at) * turn, Vector3.one * size)
			elseif block then
				block.CFrame = CFrame.new(at + UP * 1.5) * turn
			end
			spark.Size = Vector3.one * (0.5 + beat * 1.1)
			spark.CFrame = CFrame.new(at + UP * (if fly < 1 then 1 else 6.2)) * CFrame.Angles(time * 8, time * 6, 0)
			return time < MAX_AGE
		end
	end

	-- A traffic light next to the boss that looks at you (attribute Red), and a whistle that jumps at red.
	function kinds.StopLight(data, blocks, pieces)
		local go: Color3 = data.get("GoColor") or Color3.new(0, 1, 0)
		local middle: Vector3 = data.get("Middle") or data.center
		local lights = all(pieces, { "Whistle" })
		local stop = if lights then takePiece(pieces, "StopLightRed", data.color) else nil
		local walk = if stop then takePiece(pieces, "StopLightGreen", go) else nil
		local case = if walk then nil else take(blocks, Vector3.new(4, 8.4, 2), Color3.fromRGB(48, 50, 60), 0, false)
		local lamp = if walk then nil else take(blocks, Vector3.new(2.8, 2.8, 0.4), go, 0, true)
		local redAt = -10
		local wasRed = false
		return function(time)
			local red = data.get("Red") == true
			if red and not wasRed then
				redAt = time
			end
			wasRed = red
			local camera = workspace.CurrentCamera.CFrame.Position
			local grow = math.min(1, time * 3)
			local base = data.center + UP * (2 - (1 - grow) * 14)
			local frame = CFrame.lookAt(base, Vector3.new(camera.X, base.Y, camera.Z))
			if stop and walk and lights then
				MeshFx.place(if red then stop else walk, frame, Vector3.one * 1.4)
				MeshFx.hide(if red then walk else stop)
				local jolt = math.max(0, 1 - (time - redAt) * 2)
				local at = Vector3.new(data.center.X, middle.Y + 3, data.center.Z) + UP * jolt * 1.5
				MeshFx.place(lights[1], CFrame.lookAt(at, Vector3.new(camera.X, at.Y, camera.Z)) * CFrame.Angles(0, 0, math.sin(time * 40) * 0.2 * jolt), Vector3.one * (0.8 + jolt * 0.4), 0, true)
			elseif case and lamp then
				case.CFrame = frame * CFrame.new(0, 4.2, 0)
				lamp.Color = if red then data.color else go
				lamp.CFrame = frame * CFrame.new(0, if red then 6.2 else 2.2, -1.1)
			end
			return time < MAX_AGE
		end
	end

	-- An antidote that turns above the ground, with a pillar of light blocks so you see it from afar.
	function kinds.Syringe(data, blocks, pieces)
		local cure = takePiece(pieces, "Syringe")
		local block = if cure then nil else take(blocks, Vector3.new(1.2, 4, 1.2), data.color, 0, true)
		local rising = {}
		for n = 1, 8 do
			rising[n] = take(blocks, Vector3.one * 0.6, data.color:Lerp(WHITE, (n % 2) * 0.3), 0, true)
		end
		return function(time)
			local at = data.center + UP * (4 + math.sin(time * 3) * 0.5)
			local turn = CFrame.Angles(0, time * 2.5, 0) * CFrame.Angles(0, 0, 0.3)
			if cure then
				MeshFx.place(cure, CFrame.new(at) * turn, Vector3.one * 1.2, 0, true)
			elseif block then
				block.CFrame = CFrame.new(at) * turn
			end
			for n, piece in rising do
				local rise = (time * 0.5 + n / #rising) % 1
				piece.Transparency = rise
				piece.CFrame = CFrame.new(data.center + Vector3.new(math.cos(n * 2.4 + time), rise * 14, math.sin(n * 2.4 + time))) * CFrame.Angles(time + n, n, 0)
			end
			return time < MAX_AGE
		end
	end

	for name, make in kinds do
		draw[name] = make
	end
end

return BossSpecialFx
