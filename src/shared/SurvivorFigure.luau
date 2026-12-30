--!strict
-- The voxel body of a survivor (Config/Survivors `model`, assets/blender/story_map_shapes_i.py) on this
-- client: it follows a frame at the feet and moves its arms, legs and head by itself (walking, breathing,
-- looking at you, talking, lying down). Used by story/client/SurvivorFigureController (behind the players
-- to the boat) and lobby/client/SurvivorController (on the island).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapModelBuilder = require(ReplicatedStorage.Shared.MapModelBuilder)
local StoryMapModels = require(ReplicatedStorage.Shared.Config.StoryMapModels)
local StoryMeshParts = require(ReplicatedStorage.Shared.Config.StoryMeshParts)
local Survivors = require(ReplicatedStorage.Shared.Config.Survivors)

local motion = Survivors.motion

export type Figure = {
	model: Model,
	-- Every frame: `feet` = where they stand (tilted when they lie down), `look` = what they look at.
	-- `sitLegs` = they sit: `feet` is then the seat, their legs point this many degrees forwards.
	update: (feet: CFrame, dt: number, look: Vector3?, talking: boolean?, sitLegs: number?) -> (),
}

local SurvivorFigure = {}

local function angles(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

-- The figure at `feet`, or nil while its model is not imported or cannot load. Yields.
function SurvivorFigure.build(modelId: string, feet: CFrame, parent: Instance): Figure?
	local texture = StoryMapModels.textureOf(modelId)
	if texture == "" or not MapModelBuilder.has(StoryMeshParts, modelId) then
		return nil
	end
	local ok, result = pcall(MapModelBuilder.place, StoryMeshParts, modelId, feet, texture)
	if not ok then
		warn(`[SurvivorFigure] {modelId}: {result}`)
		return nil
	end
	local model: Model = result
	model.Parent = parent
	local shapes = StoryMeshParts[modelId]
	local pieces: { [string]: BasePart } = {}
	for _, piece in model:GetChildren() do
		if piece:IsA("BasePart") then
			pieces[piece.Name] = piece
		end
	end

	local shown = feet
	local phase = 0
	local speed = 0 -- studs/s, smoothed
	local talk = 0 -- 0..1
	local turn = 0 -- degrees the head is turned
	local clock = math.random() * 10 -- not all in step

	local function put(name: string, base: CFrame, turned: CFrame): CFrame
		local shape = shapes[name]
		if not shape then
			return base
		end
		local joint = CFrame.new(shape.joint)
		local frame = base * joint * turned * joint:Inverse()
		for _, partName in { name, name .. "Glow" } do
			local piece = pieces[partName]
			if piece then
				piece.CFrame = frame * CFrame.new(shapes[partName].center)
			end
		end
		return frame
	end

	local function update(target: CFrame, dt: number, look: Vector3?, talking: boolean?, sitLegs: number?)
		clock += dt
		local before = shown.Position
		if (target.Position - before).Magnitude > motion.snapDistance then
			shown = target
			before = target.Position
		else
			shown = shown:Lerp(target, 1 - math.exp(-dt * motion.follow))
		end
		local upright = math.clamp(shown.UpVector.Y, 0, 1)
		local moved = (shown.Position - before) * Vector3.new(1, 0, 1)
		speed += (moved.Magnitude / math.max(dt, 1 / 240) - speed) * math.min(1, dt * 8)
		phase += moved.Magnitude / motion.stride * math.pi * 2
		local walk = math.clamp(speed / motion.fullSpeed, 0, 1) * upright
		local swing = math.sin(phase) * walk
		local breath = math.sin(clock * motion.breathSpeed) * (1 - walk)
		talk += ((if talking then 1 else 0) - talk) * math.min(1, dt * 8)

		local wanted = 0
		if look and upright > 0.7 then
			local direction = shown:PointToObjectSpace(look)
			wanted = math.clamp(math.deg(math.atan2(-direction.X, -direction.Z)), -motion.lookAngle, motion.lookAngle)
		end
		turn += (wanted - turn) * math.min(1, dt * 6)

		local bob = math.abs(math.cos(phase)) * motion.bob * walk
		local base = shown * CFrame.new(0, bob, 0)
		if sitLegs and shapes.LeftLeg then
			base = shown * CFrame.new(0, motion.sitLift - shapes.LeftLeg.joint.Y, 0)
		end
		local body = put("Torso", base, angles(-motion.lean * walk + breath, swing * 4, 0))
		put("Head", body, angles(motion.lean * walk + math.sin(clock * 9) * 3 * talk, turn, math.sin(clock * 0.7) * 2 * (1 - walk)))
		local spread = if sitLegs then motion.sitSpread else 0
		put("LeftLeg", base, angles(sitLegs or swing * motion.legSwing, 0, 0) * angles(0, 0, -spread))
		put("RightLeg", base, angles(sitLegs or -swing * motion.legSwing, 0, 0) * angles(0, 0, spread))
		-- Lying down the arms fall open; talking raises the left hand (the right one holds something).
		local open = (1 - upright) * motion.fallenArms
		local rest = if sitLegs then motion.sitArms else 0
		put("LeftArm", body, angles(rest * (1 - talk) - swing * motion.armSwing + talk * (motion.talkArm + math.sin(clock * 5) * 12), 0, breath - open))
		put("RightArm", body, angles(rest + swing * motion.armSwing * 0.6, 0, open - breath))
	end
	update(feet, 0)
	return { model = model, update = update }
end

return SurvivorFigure
