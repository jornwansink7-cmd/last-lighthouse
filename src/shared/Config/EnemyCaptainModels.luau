--!strict
-- The bodies of the captains (Config/Captains): the location's own enemy model made bigger, with a glowing
-- weak point ("Core", a plain block without a mesh) on its chest, or on its head when it walks on
-- all fours, and movements for its special attacks.

local Captains = require(script.Parent.Captains)
local EnemyMeshParts = require(script.Parent.EnemyMeshParts)
local EnemyMotions = require(script.Parent.EnemyMotions)

local v = Vector3.new

local CORE_WIDTH = 0.32 -- of the chest or head it sits on
local CORE_MAX = 2.4 -- studs
local CORE_OUT = 0.12 -- of its own width: how far it sticks out
local CHEST_HEIGHT = 0.12 -- of the chest's height above its middle

type Specials = { [string]: { [string]: EnemyMotions.Special } }

-- Per part what it does during a special attack. Keep the body calm (small angles, no high jumps): the
-- server only knows the pose at rest, and a shot at the weak point has to count.
local SPECIALS: Specials = {
	Torso = {
		Stomp = { angles = v(8, 0, 0), hit = v(-12, 0, 0) },
		Laser = { angles = v(6, 0, 0), turn = 0.4 },
		RocketRain = { angles = v(10, 0, 0), hit = v(-8, 0, 0) },
		Summon = { shake = v(0, 4, 0) },
		Charge = { angles = v(-14, 0, 0) },
	},
	Head = {
		Stomp = { angles = v(10, 0, 0), hit = v(-12, 0, 0) },
		Laser = { angles = v(-8, 0, 0), turn = 0.4 },
		RocketRain = { angles = v(18, 0, 0), shake = v(3, 0, 0), hit = v(-16, 0, 0) },
		Summon = { angles = v(22, 0, 0), shake = v(3, 0, 0) },
		Charge = { angles = v(8, 0, 0) },
	},
	LeftArm = {
		Stomp = { angles = v(120, 0, 0), hit = v(35, 0, 0) },
		Laser = { angles = v(-20, 0, 0) },
		RocketRain = { angles = v(130, 0, 0), hit = v(40, 0, 0) },
		Summon = { angles = v(110, 0, 0), shake = v(10, 0, 0) },
		Charge = { angles = v(-30, 0, 0) },
	},
	RightArm = {
		Stomp = { angles = v(120, 0, 0), hit = v(35, 0, 0) },
		Laser = { angles = v(-20, 0, 0) },
		RocketRain = { angles = v(130, 0, 0), hit = v(40, 0, 0) },
		Summon = { angles = v(110, 0, 0), shake = v(10, 0, 0) },
		Charge = { angles = v(-30, 0, 0) },
	},
	Shield = {
		Stomp = { move = v(0, 1.6, 0), hitMove = v(0, -0.8, 0) },
		Charge = { move = v(0, 0, -0.8) },
	},
	Body = {
		Stomp = { angles = v(10, 0, 0), hit = v(-6, 0, 0) },
		Summon = { angles = v(10, 0, 0) },
		Charge = { angles = v(-6, 0, 0), move = v(0, -0.6, 0), shake = v(0, 0, 2) },
	},
	Tail = {
		Stomp = { angles = v(-20, 0, 0) },
		Summon = { shake = v(0, 20, 0) },
		Charge = { shake = v(0, 14, 0) },
	},
}

local function times(value: Vector3?, factor: number): Vector3?
	return if value then value * factor else nil
end

local function captainModel(captain: Captains.Captain, base: EnemyMotions.ModelConfig): EnemyMotions.ModelConfig
	local scale = captain.config.scale * EnemyMotions.bossSize
	local shift = v(0, 0, captain.config.back * EnemyMotions.bossSize)
	local parts: { [string]: EnemyMeshParts.Part } = {}
	for name, part in base.parts do
		local copy = table.clone(part)
		copy.size *= scale
		copy.center = copy.center * scale + shift
		copy.joint = copy.joint * scale + shift
		parts[name] = copy
	end

	local hostName = if parts.Torso then "Torso" elseif parts.Head then "Head" else "Body"
	local host = parts[hostName]
	local width = math.min(host.size.X * CORE_WIDTH, host.size.Y * CORE_WIDTH, CORE_MAX)
	local center: Vector3, size: Vector3
	if hostName == "Torso" then
		-- Deep into the chest: the box of a chest also counts what sticks out of it.
		local depth = host.size.Z * 0.6
		size = v(width, width, depth)
		center = host.center + v(0, host.size.Y * CHEST_HEIGHT, -host.size.Z / 2 + depth / 2 - width * CORE_OUT)
	else
		local depth = host.size.Y * 0.6
		size = v(width, depth, width)
		center = host.center + v(0, host.size.Y / 2 - depth / 2 + width * CORE_OUT, 0)
	end
	parts.Core = { mesh = "", size = size, center = center, joint = host.joint, glow = captain.color }

	local parents = table.clone(base.parents)
	parents.Core = hostName
	local motions: { [string]: EnemyMotions.Motion } = {}
	for name, motion in base.motions do
		local copy = table.clone(motion)
		copy.idleMove = times(motion.idleMove, scale)
		copy.attackMove = times(motion.attackMove, scale)
		copy.fall = if motion.fall then motion.fall * scale else nil
		motions[name] = copy
	end
	for name, special in SPECIALS do
		if parts[name] then
			local motion = motions[name] or {} :: EnemyMotions.Motion
			motion.special = special
			motions[name] = motion
		end
	end

	return {
		texture = base.texture,
		rootSize = base.rootSize * scale,
		rootHeight = base.rootHeight * scale,
		parts = parts,
		parents = parents,
		strideLength = base.strideLength * scale,
		attackTime = math.max(base.attackTime, 0.8),
		motions = motions,
		precise = true, -- the weak point must be free
	}
end

-- Adds a model for every captain, made of the enemy models in `models`.
return function(models: { [string]: EnemyMotions.ModelConfig })
	for id, captain in Captains.byId do
		local base = models[captain.modelId]
		assert(base, `Captain {id}: no enemy model "{captain.modelId}"`)
		models[id] = captainModel(captain, base)
	end
end
