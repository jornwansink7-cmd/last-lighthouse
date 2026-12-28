--!strict
-- Which voxel models (Config/DefenseMeshParts, made by assets/blender/defense_shapes_*.py) dress
-- which Defense map. defense/client/DefenseMapModels lays them over the blocks of the map; the blocks
-- turn invisible once a model has loaded, but stay for collisions. A map or model that is missing
-- here or in DefenseMeshParts (not imported yet) keeps its blocks.
--   lighthouse   over Map.Lighthouse (its feet at the bottom of the Tower); the Lamp stays visible
--   bridge       over every part in Map.Moat.Bridges (and the rails inside it)
--   Map.Lanterns every lantern gets the model of `lanterns`; its glowing cube stays visible inside
--   Map.Scenery  like Map.Props, for what is far away or in the sky (set DefenseN; no shadows)
--   Map.Props    marker parts named after a model: the model stands on the marker, the blocks
--                inside the marker are its placeholder
-- Models look along -Z; `turn` (degrees round Y) points the lighthouse door at the front (+Z).

export type MapModels = {
	texture: string, -- the texture of the Studio import of that set
	lighthouse: string?,
	bridge: string?,
	bell: string?, -- over Map.WaveBell (feet at the foot of the Post); its Bell part swings with the Bell block
	bellLight: number?, -- brightness of the lamp in the bell (softer for pale models)
}

-- The door of the lighthouse (defense/client/LighthouseDoor): a voxel model of set DefenseK, or built
-- from blocks in these colours while that is not imported.
export type Door = {
	model: string,
	panel: Color3, -- planks or steel panels, in two shades
	panelDark: Color3,
	trim: Color3, -- jambs and rails
	metal: Color3, -- hinges, handles, window frames
	glow: Color3, -- windows and the lamp
	porch: number?, -- (the model has the same) studs the door stands in front of the tower (something of the tower is in the way there: a cable, kelp, a stone foot)
	steel: boolean?, -- steel panels instead of planks
	light: number?, -- brightness of the lamp (nil = 0.8)
}

local rgb = Color3.fromRGB

local DefenseMapModels = {
	lighthouseTurn = 180,
	lighthouseHide = { "Tower", "StripeLow", "StripeHigh", "Gallery", "Roof", "Door" },
	bellHide = { "Post", "Arm", "Bell", "Trim" },
	doorLight = 0.5, -- brightness of the lamp over a door without its own `light`
	bridgeDepth = 2, -- studs from a bridge model's feet to the top of its deck (BRIDGE_DEPTH)
	TEXTURE_A = "rbxassetid://140469955211025", -- texture of the import of assets/models/defense/DefenseA.fbx
	TEXTURE_B = "rbxassetid://104320290040093", -- texture of the import of assets/models/defense/DefenseB.fbx
	TEXTURE_C = "rbxassetid://137340582252619", -- texture of the import of assets/models/defense/DefenseC.fbx
	TEXTURE_D = "rbxassetid://133563044107864", -- texture of the import of assets/models/defense/DefenseD.fbx
	TEXTURE_E = "rbxassetid://107761552464908", -- texture of the import of assets/models/defense/DefenseE.fbx (decoration of every map)
	TEXTURE_F = "rbxassetid://82444407982652", -- texture of the import of assets/models/defense/DefenseF.fbx (spawn holes, gate, jungle bridges, void path)
	TEXTURE_G = "rbxassetid://92512631072824", -- texture of the import of assets/models/defense/DefenseG.fbx (one landmark behind every map)
	TEXTURE_H = "rbxassetid://134129875494481", -- texture of the import of assets/models/defense/DefenseH.fbx (the land in front of the field)
	TEXTURE_I = "rbxassetid://96585615126376", -- texture of the import of assets/models/defense/DefenseI.fbx (what the enemies arrive in: Config/Arrivals)
	TEXTURE_J = "rbxassetid://126500245883826", -- the same of assets/models/defense/DefenseJ.fbx
	TEXTURE_N = "rbxassetid://125686370128866", -- texture of the import of assets/models/defense/DefenseN.fbx (lanterns, Map.Scenery)
	TEXTURE_M = "rbxassetid://116652973939901", -- texture of the import of assets/models/defense/DefenseM.fbx (what enemies and bosses shoot: Config/BlockFx)
	TEXTURE_L = "rbxassetid://90974227614176", -- texture of the import of assets/models/defense/DefenseL.fbx (the ring round the lighthouse)
	TEXTURE_K = "rbxassetid://90743480249123", -- texture of the import of assets/models/defense/DefenseK.fbx (doors, crystals, what bosses let fall)
}

DefenseMapModels.maps = {
	NeonLighthouse = { texture = DefenseMapModels.TEXTURE_A, lighthouse = "NeonTower", bridge = "NeonBridge", bell = "NeonBell" },
	VolcanoLighthouse = { texture = DefenseMapModels.TEXTURE_A, lighthouse = "VolcanoTower", bridge = "VolcanoBridge", bell = "VolcanoBell" },
	MoonBase = { texture = DefenseMapModels.TEXTURE_A, lighthouse = "MoonTower", bridge = "MoonBridge", bell = "MoonBell" },
	PolarLighthouse = { texture = DefenseMapModels.TEXTURE_B, lighthouse = "PolarTower", bridge = "PolarBridge", bell = "PolarBell" },
	UnderwaterDome = { texture = DefenseMapModels.TEXTURE_B, lighthouse = "DomeTower", bridge = "DomeBridge", bell = "DomeBell", bellLight = 0.4 },
	DesertLighthouse = { texture = DefenseMapModels.TEXTURE_B, lighthouse = "DesertTower", bridge = "DesertBridge", bell = "DesertBell", bellLight = 0.3 },
	GhostLighthouse = { texture = DefenseMapModels.TEXTURE_C, lighthouse = "GhostTower", bridge = "GhostBridge", bell = "GhostBell" },
	JungleTemple = { texture = DefenseMapModels.TEXTURE_C, lighthouse = "JungleTower", bridge = "JungleBridge", bell = "JungleBell" },
	CloudIsland = { texture = DefenseMapModels.TEXTURE_D, lighthouse = "CloudTower", bridge = "CloudBridge", bell = "CloudBell", bellLight = 0.3 },
	TheAbyss = { texture = DefenseMapModels.TEXTURE_D, lighthouse = "AbyssTower", bridge = "AbyssBridge", bell = "AbyssBell" },
} :: { [string]: MapModels }

DefenseMapModels.doors = {
	NeonLighthouse = { model = "DoorNeon", panel = rgb(165, 176, 220), panelDark = rgb(120, 130, 175), trim = rgb(84, 90, 130), metal = rgb(215, 222, 245), glow = rgb(255, 190, 120), steel = true, light = 1.6, porch = 2.2 },
	VolcanoLighthouse = { model = "DoorVolcano", panel = rgb(137, 81, 56), panelDark = rgb(109, 63, 46), trim = rgb(67, 56, 56), metal = rgb(168, 147, 133), glow = rgb(255, 160, 70), porch = 3.6 },
	MoonBase = { model = "DoorMoon", panel = rgb(235, 235, 235), panelDark = rgb(210, 217, 235), trim = rgb(133, 140, 161), metal = rgb(98, 104, 123), glow = rgb(140, 255, 160), steel = true, light = 0.6 },
	PolarLighthouse = { model = "DoorPolar", panel = rgb(210, 70, 73), panelDark = rgb(171, 56, 62), trim = rgb(235, 235, 235), metal = rgb(98, 104, 123), glow = rgb(255, 214, 140) },
	UnderwaterDome = { model = "DoorSea", panel = rgb(98, 165, 176), panelDark = rgb(67, 120, 134), trim = rgb(210, 165, 84), metal = rgb(235, 207, 106), glow = rgb(150, 245, 255), steel = true, light = 0.6, porch = 2.8 },
	DesertLighthouse = { model = "DoorDesert", panel = rgb(171, 112, 64), panelDark = rgb(137, 87, 50), trim = rgb(235, 204, 137), metal = rgb(235, 218, 87), glow = rgb(255, 205, 110), light = 0.25, porch = 3.6 },
	GhostLighthouse = { model = "DoorGhost", panel = rgb(118, 104, 92), panelDark = rgb(90, 78, 73), trim = rgb(64, 67, 76), metal = rgb(134, 140, 146), glow = rgb(140, 245, 225), light = 0.5 },
	JungleTemple = { model = "DoorJungle", panel = rgb(157, 104, 64), panelDark = rgb(123, 81, 53), trim = rgb(154, 162, 126), metal = rgb(98, 168, 84), glow = rgb(130, 255, 200) },
	CloudIsland = { model = "DoorCloud", panel = rgb(104, 154, 235), panelDark = rgb(78, 120, 218), trim = rgb(235, 235, 235), metal = rgb(235, 218, 87), glow = rgb(255, 236, 170), light = 0.25 },
	TheAbyss = { model = "DoorAbyss", panel = rgb(109, 73, 146), panelDark = rgb(81, 56, 112), trim = rgb(56, 50, 73), metal = rgb(168, 140, 196), glow = rgb(235, 130, 255), light = 0.6, porch = 2.8 },
} :: { [string]: Door }

-- The lantern of every map (set DefenseN).
DefenseMapModels.lanterns = {
	NeonLighthouse = "LanternNeon",
	VolcanoLighthouse = "LanternVolcano",
	MoonBase = "LanternMoon",
	PolarLighthouse = "LanternPolar",
	UnderwaterDome = "LanternSea",
	DesertLighthouse = "LanternDesert",
	GhostLighthouse = "LanternGhost",
	JungleTemple = "LanternJungle",
	CloudIsland = "LanternCloud",
	TheAbyss = "LanternAbyss",
} :: { [string]: string }
-- Times the light of every lantern and of the bulbs next to pale marble and sand (default 1).
DefenseMapModels.lanternLight = { CloudIsland = 0.45, DesertLighthouse = 0.7 } :: { [string]: number }
DefenseMapModels.lightConsole = "LightConsole" -- over Lighthouse.LightPost, on every map

-- What goes round the lighthouse (set DefenseL, laid out by defense/client/MoatRing).
--   flow    a moat: <flow>Shore and <flow>Bank (under a bridge) stand still, <flow>Flow and <flow>Drift go round
--   pieces  a wall, trench or fence between the openings: pieces of about `width` degrees, one after the
--           other; `finish` stands at both sides of an opening, `sides` along the parts called TrenchPlank
export type Ring = {
	flow: string?,
	glow: number?, -- 0..1: how bright the glowing parts of a moat are (default 1)
	pieces: { string }?,
	width: number?,
	radius: number?, -- studs from the middle of the lighthouse
	feet: number?, -- height of the feet above the field
	finish: string?,
	sides: string?,
	hide: { string }?, -- names of the parts that a model takes the place of
}

DefenseMapModels.rings = {
	NeonLighthouse = { flow = "Neon" },
	VolcanoLighthouse = { flow = "Volcano" },
	MoonBase = { pieces = { "MoonRim", "MoonRimB" }, width = 17.5, finish = "MoonRimEnd", hide = { "RingWall" } },
	PolarLighthouse = { pieces = { "IceWall", "IceWallB" }, width = 17.5, finish = "IceWallEnd", hide = { "RingWall" } },
	UnderwaterDome = { flow = "Sea" },
	DesertLighthouse = { pieces = { "TrenchWall" }, width = 17.5, feet = -3.2, sides = "TrenchSide", hide = { "Sandbags" } },
	GhostLighthouse = { pieces = { "GraveFence", "GraveFenceB", "GraveFenceB", "GraveFenceB" }, width = 9, radius = 47, hide = { "FenceBar", "FenceRail" } },
	JungleTemple = { flow = "Jungle", glow = 0.45 },
	CloudIsland = { flow = "Cloud" },
	TheAbyss = { flow = "Abyss", glow = 0.6 },
} :: { [string]: Ring }

-- How a moat moves: degrees per second round the lighthouse, and how far up and down (studs, seconds).
DefenseMapModels.moat = {
	radius = 46, -- middle of the pieces
	pieces = 12,
	bankFeet = -2.3, -- above the field; the edge itself ends 0.2 above it, under the bridges
	bridgeRoom = 24, -- degrees round a bridge without tall things
	flow = { turn = 1.1, sink = 0.32, rise = 0.08, time = 5 },
	drift = { turn = 2.4, sink = 0.15, rise = 0.14, time = 3.4 },
}

-- The models of set DefenseE (extra decoration on every map): they use TEXTURE_E.
local decor: { [string]: boolean } = {}
for _, id in { "Anchor", "Balloon", "BambooScaffold", "BrokenScaffold", "CagePost", "Canoe", "ChainPillar", "Coffins", "DesertTent", "DivingBell", "FishingHut", "Fountain", "GhostJetty", "GhostWell", "LavaVent", "MarketStall", "MineCart", "MineScaffold", "MoonAntenna", "MoonContainer", "MoonLander", "NeonBarrier", "NeonJetty", "NeonScaffold", "NeonVending", "PolarJetty", "PotCart", "SeaPipes", "Sled", "StiltHut", "Windmill", "ZombieBoat" } do
	decor[id] = true
end

-- The models of set DefenseF (where enemies come out, the cemetery gate, the jungle bridges and the
-- narrow path over the Abyss): they use TEXTURE_F.
local holes: { [string]: boolean } = {}
for _, id in { "SewerManhole", "LavaCrack", "CrashPod", "IceHole", "BubbleVent", "SandSwirl", "OpenGrave", "JungleBush", "VoidRift", "GraveGate", "LogBridge", "RopeBridge", "VoidPath" } do
	holes[id] = true
end

-- The models of set DefenseG (one big landmark behind every map): they use TEXTURE_G.
local landmarks: { [string]: boolean } = {}
for _, id in { "NeonHighrise", "VolcanoPeak", "MoonRocket", "IceArch", "Shipwreck", "SandGate", "RuinedChurch", "Waterfall", "SkyTemple", "SkullRock" } do
	landmarks[id] = true
end

-- The models of set DefenseH (what stands on the land in front of the field): they use TEXTURE_H.
local land: { [string]: boolean } = {}
for _, id in { "MetroTrack", "MetroStation", "LavaCone", "BasaltColumns", "CharredTree", "SatelliteWreck", "MoonArch", "FrozenShip", "GlacierTooth", "SubmarineWreck", "GiantCoral", "TubeSponge", "BuriedPharaoh", "RuinWall", "Mausoleum", "AngelStatue", "TwistedTree", "GiantTree" } do
	land[id] = true
end

-- The texture of a model on this map.
function DefenseMapModels.textureOf(config: MapModels, modelId: string): string
	if decor[modelId] then
		return DefenseMapModels.TEXTURE_E
	elseif holes[modelId] then
		return DefenseMapModels.TEXTURE_F
	elseif landmarks[modelId] then
		return DefenseMapModels.TEXTURE_G
	elseif land[modelId] then
		return DefenseMapModels.TEXTURE_H
	elseif modelId == "MetroTunnel" then
		return DefenseMapModels.TEXTURE_I
	end
	return config.texture
end

-- Texture of a model that enemies arrive in (defense/client/ArrivalController).
function DefenseMapModels.arrivalTexture(modelId: string): string
	return if table.find({ "MetroHead", "MetroCar", "Ufo", "LavaBoulder", "IceBlock", "AirBubble" }, modelId)
		then DefenseMapModels.TEXTURE_I
		else DefenseMapModels.TEXTURE_J
end

return DefenseMapModels
