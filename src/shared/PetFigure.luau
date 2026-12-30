--!strict
-- The body of a pet (Config/Pets) on this client: it stands on a frame and moves its legs, wings, tail
-- and arms by itself. Used by common/client/PetController and, standing still, by the shop menu.
-- Until the voxel models are imported a pet is two simple blocks.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LobbyMeshParts = require(ReplicatedStorage.Shared.Config.LobbyMeshParts)
local MapModelBuilder = require(ReplicatedStorage.Shared.MapModelBuilder)
local Pets = require(ReplicatedStorage.Shared.Config.Pets)

type Shape = { center: Vector3, joint: Vector3 }

export type Figure = {
	model: Model,
	-- `feet`: where it stands; `speed` in studs per second; `flying` 0..1; `turn`: degrees the head turns
	update: (feet: CFrame, dt: number, speed: number, flying: number, turn: number) -> (),
}

local PetFigure = {}

local function angles(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

local function simpleBody(pet: Pets.Pet): (Model, { [string]: Shape })
	local model = Instance.new("Model")
	local shapes: { [string]: Shape } = {
		Body = { center = Vector3.new(0, 0.6, 0), joint = Vector3.new(0, 0.4, 0) },
		Head = { center = Vector3.new(0, 1.3, -0.4), joint = Vector3.new(0, 1, -0.3) },
	}
	for index, name in { "Body", "Head" } do
		local part = Instance.new("Part")
		part.Name = name
		part.Material = Enum.Material.SmoothPlastic
		part.Color = pet.colors[index]
		part.Size = if name == "Body" then Vector3.new(1, 0.9, 1.3) else Vector3.new(0.7, 0.7, 0.7)
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CFrame = CFrame.new(shapes[name].center)
		part.Parent = model
	end
	return model, shapes
end

-- Not parented yet. Yields the first time a model is needed.
function PetFigure.build(pet: Pets.Pet): Figure
	local model: Model? = nil
	local shapes: { [string]: Shape } = {}
	if MapModelBuilder.has(LobbyMeshParts :: any, pet.model) then
		local ok, result = pcall(MapModelBuilder.place, LobbyMeshParts :: any, pet.model, CFrame.identity, Pets.texture)
		if ok then
			model = result
			shapes = LobbyMeshParts[pet.model] :: any
		else
			warn(`[PetFigure] {pet.model}: {result}`)
		end
	end
	if not model then
		model, shapes = simpleBody(pet)
	end
	local body = model :: Model
	body.Name = pet.model
	local pieces: { [string]: BasePart } = {}
	for _, piece in body:GetChildren() do
		if piece:IsA("BasePart") then
			piece.Size *= pet.scale
			pieces[piece.Name] = piece
		end
	end

	local clock = math.random() * 10 -- not all in step
	local phase = 0

	-- Turns a part (and its glowing bits) around its joint on `base`; returns the frame of that part.
	local function put(name: string, base: CFrame, turned: CFrame): CFrame
		local shape = shapes[name]
		if not shape then
			return base
		end
		local joint = CFrame.new(shape.joint * pet.scale)
		local frame = base * joint * turned * joint:Inverse()
		for _, partName in { name, name .. "Glow" } do
			local piece = pieces[partName]
			if piece then
				piece.CFrame = frame * CFrame.new(shapes[partName].center * pet.scale)
			end
		end
		return frame
	end

	local function update(feet: CFrame, dt: number, speed: number, flying: number, turn: number)
		clock += dt
		local walk = math.clamp(speed / 8, 0, 1) * (1 - flying)
		phase += dt * (3 + math.min(speed, 16))
		local step = math.sin(phase * 1.6) * walk
		local breath = math.sin(clock * 2.2)
		local bob = math.abs(math.cos(phase * 1.6)) * 0.12 * walk + math.sin(clock * 2.4) * 0.16 * flying
		local base = put("Body", feet * CFrame.new(0, bob, 0), angles(breath * 1.5 - 14 * flying * math.clamp(speed / 16, 0, 1), 0, step * 4))
		put("Head", base, angles(breath * 2, turn, math.sin(clock * 0.7) * 5))
		put("Tail", base, angles(breath * 4, math.sin(clock * 3) * 14, 0))
		if shapes.LeftClaw then -- the crab: its legs patter up and down, now and then it waves
			local wave = math.max(0, math.sin(clock * 0.8)) * 26 * (1 - walk)
			put("LeftLegs", base, angles(step * 10, 0, step * 14))
			put("RightLegs", base, angles(-step * 10, 0, step * 14))
			put("LeftClaw", base, angles(wave + math.sin(clock * 9) * wave * 0.4, 0, 0))
			put("RightClaw", base, angles(step * 14 + breath * 4, 0, 0))
		else
			local tuck = -50 * flying
			for _, name in { "LeftLeg", "LeftLegs" } do
				put(name, base, angles(step * 38 + tuck, 0, 0))
			end
			for _, name in { "RightLeg", "RightLegs" } do
				put(name, base, angles(-step * 38 + tuck, 0, 0))
			end
		end
		-- Wings lie against the body and beat while it flies; those of the dragon are always open.
		local open = if shapes.Tail then 0 else 62
		local beat = (open + math.sin(clock * 15) * 34) * flying + breath * 3 * (1 - flying)
		put("LeftWing", base, angles(0, 0, -beat))
		put("RightWing", base, angles(0, 0, beat))
		-- The kraken swims with two groups of arms.
		local swim = math.sin(clock * 3.2)
		put("ArmsA", base, angles(swim * 9 + math.clamp(speed, 0, 16) * 1.4, clock * 14, 0))
		put("ArmsB", base, angles(-swim * 7 + math.clamp(speed, 0, 16) * 1.4, clock * 14, swim * 6))
	end
	update(CFrame.identity, 0, 0, 0, 0)
	return { model = body, update = update }
end

return PetFigure
