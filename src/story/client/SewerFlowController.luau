--!strict
-- The sewer of stage 10 moves, on this client: slime flows through the channels with bubbles and barrels in
-- it, falls out of the pipes and drips, the water wheel turns and rats run along the walls. Every hidden
-- part in Map.Flow is a place, its name says what happens there and its local +Z is the way it goes.
-- Looks only. Values: Config/SewerFlow. Without the models (set StoryMapK) nothing happens.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MapModelBuilder = require(ReplicatedStorage.Shared.MapModelBuilder)
local SewerFlow = require(ReplicatedStorage.Shared.Config.SewerFlow)
local StoryMapModels = require(ReplicatedStorage.Shared.Config.StoryMapModels)
local StoryMeshParts = require(ReplicatedStorage.Shared.Config.StoryMeshParts)

local HIDDEN = CFrame.new(0, -500, 0)
local PLAIN_SLIME = "SlimeWater" -- the parts in Map.Water that stand for the slime until the model is there

local SewerFlowController = {}

type Piece = { part: BasePart, size: Vector3, at: CFrame }
type Thing = { Piece }
type Place = { part: BasePart, move: (number) -> (), hide: () -> (), hidden: boolean }

local parts: { BasePart } = {}
local frames: { CFrame } = {}

local function put(thing: Thing, frame: CFrame, scale: Vector3?)
	for _, piece in thing do
		if scale then
			piece.part.Size = piece.size * scale
		end
		table.insert(parts, piece.part)
		table.insert(frames, frame * (if scale then CFrame.new(piece.at.Position * scale) else piece.at))
	end
end

local function noise(n: number): number
	return (math.sin(n * 127.1) * 43758.5453) % 1
end

-- Every kind makes the function that moves one place at a time in seconds.
local kinds: { [string]: (place: BasePart, take: (string) -> Thing, seed: number) -> ((number) -> ()) } = {}

function kinds.Stream(place, take, seed)
	local config, bubble = SewerFlow.stream, SewerFlow.bubble
	local length, scale = place.Size.Z, place.Size.X / config.width
	local tiles: { Thing } = {}
	for _ = 1, math.ceil(length / config.length) + 1 do
		table.insert(tiles, take(config.model))
	end
	local bubbles: { Thing } = {}
	for _ = 1, math.floor(length / bubble.every) do
		table.insert(bubbles, take(bubble.model))
	end
	return function(now)
		local start = now * config.speed % config.length - config.length
		for n, tile in tiles do
			-- cut off at both ends
			local from, to = math.max(0, start + (n - 1) * config.length), math.min(length, start + n * config.length)
			if to - from > 0.05 then
				put(tile, place.CFrame * CFrame.new(0, -config.height, (from + to) / 2 - length / 2), Vector3.new(scale, 1, (to - from) / config.length))
			else
				put(tile, HIDDEN)
			end
		end
		for n, thing in bubbles do
			local age = now / bubble.time + noise(seed + n)
			local round = math.floor(age)
			local grow = age - round
			local along = (noise(round + n * 7.3 + seed) - 0.5) * (length - 2)
			local side = (noise(round * 3.1 + n + seed) - 0.5) * (place.Size.X - 1.6)
			local size = if grow < 0.85 then 0.2 + grow else 1.15 - (grow - 0.85) * 7
			put(thing, place.CFrame * CFrame.new(side, -0.15, along), Vector3.one * math.max(0.05, size * scale))
		end
	end
end

function kinds.Barrels(place, take, seed)
	local config = SewerFlow.barrel
	local things: { Thing } = {}
	for _ = 1, config.perPlace do
		table.insert(things, take(config.model))
	end
	local length = place.Size.Z
	return function(now)
		for n, thing in things do
			local along = (now * SewerFlow.stream.speed + (n + noise(seed)) * length / config.perPlace) % length
			local ends = math.min(1, along / 2, (length - along) / 2) -- comes up and goes down at the ends
			local wave = now * 1.7 + n * 2 + seed
			put(thing, place.CFrame * CFrame.new(math.sin(now * 0.23 + n * 3) * config.side, -config.sink + math.sin(wave) * config.bob - (1 - ends) * 2, along - length / 2) * CFrame.Angles(math.sin(wave * 0.7) * 0.25, now * 0.15 + n * 2, math.cos(wave) * 0.08))
		end
	end
end

function kinds.Fall(place, take, seed)
	local config = SewerFlow.fall
	local things: { Thing } = {}
	for _ = 1, config.perPlace do
		table.insert(things, take(config.model))
	end
	local size = place.Size
	return function(now)
		for n, thing in things do
			local age = now / config.time + n / config.perPlace
			local round = math.floor(age)
			local t = age - round
			local side = (noise(round + n * 5.7 + seed) - 0.5) * (size.X - 0.8)
			put(thing, place.CFrame * CFrame.new(side, size.Y * (0.5 - t * t) - 1, 0), Vector3.new(0.55, 0.6 + t * 0.4, 0.5))
		end
	end
end

function kinds.Drip(place, take, seed)
	local config = SewerFlow.drip
	local thing = take(config.model)
	local height = place.Size.Y
	return function(now)
		local t = ((now + noise(seed) * 9) % config.every) / config.time
		local grow = math.min(1, t * 3)
		put(thing, if t < 1.5 then place.CFrame * CFrame.new(0, height / 2 - height * math.max(0, t - 0.4) ^ 2 / 1.21, 0) else HIDDEN, Vector3.new(grow, grow * 1.8, grow))
	end
end

function kinds.Rats(place, take, seed)
	local config = SewerFlow.rat
	local thing = take(config.model)
	local length = place.Size.Z
	local run = length / config.speed
	return function(now)
		local age = (now + noise(seed) * 20) / (run + config.wait)
		local round = math.floor(age)
		local t = (age - round) * (run + config.wait) / run
		if t > 1 then
			put(thing, HIDDEN)
			return
		end
		local back = round % 2 == 1
		local along = (if back then 1 - t else t) * length - length / 2
		put(thing, place.CFrame * CFrame.new(math.sin(t * 9) * 0.3, math.abs(math.sin(now * 22)) * config.hop, along) * CFrame.Angles(0, if back then math.pi else 0, 0))
	end
end

function kinds.Wheel(place, take)
	local config = SewerFlow.wheel
	local thing = take(config.model)
	local scale = place.Size.Y / 2 / config.radius
	return function(now)
		-- the lowest paddles go along with the slime (+Z)
		put(thing, place.CFrame * CFrame.Angles(-math.rad(now * config.turn), 0, 0) * CFrame.new(0, -config.radius * scale, 0), Vector3.new(1, scale, scale))
	end
end

local function build(modelId: string, parent: Instance): Thing
	local model = MapModelBuilder.place(StoryMeshParts, modelId, CFrame.identity, StoryMapModels.textureOf(modelId))
	local thing: Thing = {}
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			part.CastShadow = false
			table.insert(thing, { part = part, size = part.Size, at = part.CFrame })
			part.CFrame = HIDDEN
			part.Parent = parent
		end
	end
	model:Destroy()
	return thing
end

local function onMap(map: Instance)
	local flow = map:WaitForChild("Flow", 10)
	if not flow then
		return
	end
	for _, config in SewerFlow :: { [string]: any } do
		if typeof(config) == "table" and (StoryMapModels.textureOf(config.model) == "" or not MapModelBuilder.has(StoryMeshParts, config.model)) then
			return
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = "FlowModels"
	local places: { Place } = {}
	local ok, problem = pcall(function()
		for n, part in flow:GetChildren() do
			local kind = kinds[part.Name]
			if part:IsA("BasePart") and kind then
				local mine: { Thing } = {}
				local move = kind(part, function(modelId)
					local thing = build(modelId, folder)
					table.insert(mine, thing)
					return thing
				end, n)
				table.insert(places, { part = part, move = move, hidden = true, hide = function()
					for _, thing in mine do
						put(thing, HIDDEN)
					end
				end })
			end
		end
	end)
	if not ok then
		warn(`[SewerFlow] {problem}`)
		folder:Destroy()
		return
	end
	folder.Parent = map
	for _, part in map:GetDescendants() do
		if part:IsA("BasePart") and part.Name == PLAIN_SLIME then
			part.Transparency = 1
		end
	end
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		if not map:IsDescendantOf(workspace) then
			connection:Disconnect()
			return
		end
		table.clear(parts)
		table.clear(frames)
		local eye, now = workspace.CurrentCamera.CFrame.Position, os.clock()
		for _, place in places do
			local at = place.part.CFrame:PointToObjectSpace(eye)
			local half = place.part.Size / 2
			local away = Vector3.new(math.max(0, math.abs(at.X) - half.X), math.max(0, math.abs(at.Y) - half.Y), math.max(0, math.abs(at.Z) - half.Z)).Magnitude
			if away < SewerFlow.range then
				place.hidden = false
				place.move(now)
			elseif not place.hidden then
				place.hidden = true
				place.hide()
			end
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

function SewerFlowController:Start()
	-- The map is replaced on every restart.
	workspace.ChildAdded:Connect(function(child)
		if child.Name == "Map" then
			task.spawn(onMap, child)
		end
	end)
	local current = workspace:FindFirstChild("Map")
	if current then
		task.spawn(onMap, current)
	end
end

return SewerFlowController
