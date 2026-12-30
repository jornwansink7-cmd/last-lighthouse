--!strict
-- What moves in the sewer of Story stage 10 (story/client/SewerFlowController). The places are hidden
-- parts in Map.Flow (tools/story_stages_b.py, sewer_things); the models are set StoryMapK.

return {
	range = 110, -- studs from the camera to a place: further away nothing moves
	stream = { model = "SlimeWaves", width = 6, length = 8, height = 0.5, speed = 2.6 }, -- size of the model; studs per second
	bubble = { model = "SlimeBubble", every = 7, time = 1.8 }, -- one per this many studs of stream; seconds from small to burst
	barrel = { model = "SlimeBarrel", perPlace = 2, sink = 1.1, bob = 0.15, side = 1.4 }, -- drifts with the stream
	fall = { model = "SlimeBlob", perPlace = 5, time = 0.55 }, -- lumps that drop from a pipe, seconds per fall
	drip = { model = "SlimeDrop", every = 2.6, time = 0.6 },
	rat = { model = "SewerRatling", speed = 11, wait = 5, hop = 0.18 }, -- seconds away between two runs
	wheel = { model = "WaterWheel", radius = 7, turn = 22 }, -- degrees per second
}
