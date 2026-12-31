--!strict
-- Schrootexpeditie: the signal rocket that calls the boat (expedition/client/SignalRocketController).
-- It stands on the flare post, its fuse burns, it shoots up, bursts, and a red flare then hangs from a
-- parachute until the boat is there. The models are set ExpMapE (assets/blender/expedition_map_shapes_e.py);
-- until they are imported every model is one plain block (`blocks`). Times in seconds, sizes in studs.

local rgb = Color3.fromRGB

export type Block = { size: Vector3, color: Color3, glow: boolean }

return {
	models = {
		rocket = "SignalRocket",
		flame = "SignalFlame",
		star = "SignalStar",
		parachute = "SignalParachute",
		sparkRed = "SignalSparkRed",
		sparkGold = "SignalSparkGold",
		puff = "SignalPuff",
	},
	blocks = {
		SignalRocket = { size = Vector3.new(1.4, 5, 1.4), color = rgb(180, 64, 46), glow = false },
		SignalFlame = { size = Vector3.new(1, 3.4, 1), color = rgb(255, 196, 108), glow = true },
		SignalStar = { size = Vector3.new(1.8, 1.8, 1.8), color = rgb(240, 60, 48), glow = true },
		SignalParachute = { size = Vector3.new(7, 1.5, 7), color = rgb(226, 214, 184), glow = false },
		SignalSparkRed = { size = Vector3.new(0.5, 0.5, 0.5), color = rgb(240, 60, 48), glow = true },
		SignalSparkGold = { size = Vector3.new(0.5, 0.5, 0.5), color = rgb(255, 196, 108), glow = true },
		SignalPuff = { size = Vector3.new(1.8, 1.8, 1.8), color = rgb(226, 214, 184), glow = false },
	} :: { [string]: Block },

	postHeight = 4.75, -- the rocket stands this high above the foot of the post

	-- 1. The fuse
	fuse = {
		time = 1.1,
		sparksPerSecond = 26,
		sparkSpeed = 9,
		sparkLife = 0.35,
		shake = 0.06, -- the rocket trembles, more and more
	},
	-- 2. Up it goes
	rise = {
		time = 2.4,
		height = 105, -- above the post
		lean = Vector3.new(-8, 0, -34), -- it bends over the land, so you can see it hang while you fight
		wobble = 0.7,
		flameScale = 1.5,
		flameBelow = 3.4, -- the flame's foot is this far below the rocket's
		puffsPerSecond = 22,
		puffLife = 3,
		puffSize = { 0.8, 3.2 }, -- times the model, at the start and the end of its life
		sparksPerSecond = 34,
		launchPuffs = 14, -- the cloud round the post
		launchSpeed = 11,
		light = { range = 34, brightness = 1, color = rgb(255, 170, 90) }, -- brighter burns the smoke out to white
	},
	-- 3. The burst
	burst = {
		sparks = 56,
		speed = 34,
		drag = 1.5,
		gravity = 13,
		life = { 1.5, 2.6 },
		sparkSize = 2.6, -- times the model
		flash = 0.22, -- brightness of the screen flash
		flashTime = 0.7,
		tint = rgb(255, 190, 180), -- of that flash
	},
	-- 4. The flare hangs until the boat comes
	hang = {
		openTime = 0.8, -- the parachute unfolds
		parachuteScale = 1.7,
		starScale = 1.7,
		starBelow = 5, -- the middle of the star under the parachute's hook
		sink = 50, -- it comes down this much before the boat is there
		drift = Vector3.new(10, 0, -6), -- and is blown this far
		light = 0.35, -- brightness of the flare on its own parachute
		sway = 7, -- degrees
		swayTime = 4.5,
		sparksPerSecond = 9,
		sparkFall = 16,
		sparkLife = 1.6,
		puffsPerSecond = 1.6,
		fadeTime = 3, -- it burns out in the last seconds
	},
	-- The red light on the ground: a light cannot reach that far, so it hangs above the camera.
	glow = {
		height = 34,
		range = 60,
		brightness = 1.5,
		color = rgb(255, 70, 50),
		flicker = 0.35, -- part of the brightness that comes and goes
	},
	lightShare = 0.4, -- of the puffs and sparks in the light graphics (Config/Graphics)
}
