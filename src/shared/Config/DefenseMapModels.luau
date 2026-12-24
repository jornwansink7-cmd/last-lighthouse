--!strict
-- Which voxel models (Config/DefenseMeshParts, made by assets/blender/defense_shapes_*.py) dress
-- which Defense map. defense/client/DefenseMapModels lays them over the blocks of the map; the blocks
-- turn invisible once a model has loaded, but stay for collisions. A map or model that is missing
-- here or in DefenseMeshParts (not imported yet) keeps its blocks.
--   lighthouse   over Map.Lighthouse (its feet at the bottom of the Tower); the Lamp stays visible
--   bridge       over every part in Map.Moat.Bridges (and the rails inside it)
--   Map.Props    marker parts named after a model: the model stands on the marker, the blocks
--                inside the marker are its placeholder
-- Models look along -Z; `turn` (degrees round Y) points the lighthouse door at the sea (+Z).

export type MapModels = {
	texture: string, -- the texture of the Studio import of that set
	lighthouse: string?,
	bridge: string?,
	bell: string?, -- over Map.WaveBell (feet at the foot of the Post); its Bell part swings with the Bell block
}

local DefenseMapModels = {
	lighthouseTurn = 180,
	lighthouseHide = { "Tower", "StripeLow", "StripeHigh", "Gallery", "Roof", "Door" },
	bellHide = { "Post", "Arm", "Bell", "Trim" },
	bridgeDepth = 2, -- studs from a bridge model's feet to the top of its deck (BRIDGE_DEPTH)
	TEXTURE_A = "rbxassetid://140469955211025", -- texture of the import of assets/models/defense/DefenseA.fbx
	TEXTURE_B = "rbxassetid://104320290040093", -- texture of the import of assets/models/defense/DefenseB.fbx
	TEXTURE_C = "rbxassetid://137340582252619", -- texture of the import of assets/models/defense/DefenseC.fbx
	TEXTURE_D = "rbxassetid://133563044107864", -- texture of the import of assets/models/defense/DefenseD.fbx
	TEXTURE_E = "rbxassetid://107761552464908", -- texture of the import of assets/models/defense/DefenseE.fbx (decoration of every map, the zombie boat)
	TEXTURE_F = "rbxassetid://82444407982652", -- texture of the import of assets/models/defense/DefenseF.fbx (spawn holes, gate, jungle bridges, void path)
	TEXTURE_G = "rbxassetid://92512631072824", -- texture of the import of assets/models/defense/DefenseG.fbx (one landmark behind every map)
}

DefenseMapModels.maps = {
	NeonLighthouse = { texture = DefenseMapModels.TEXTURE_A, lighthouse = "NeonTower", bridge = "NeonBridge", bell = "NeonBell" },
	VolcanoLighthouse = { texture = DefenseMapModels.TEXTURE_A, lighthouse = "VolcanoTower", bridge = "VolcanoBridge", bell = "VolcanoBell" },
	MoonBase = { texture = DefenseMapModels.TEXTURE_A, lighthouse = "MoonTower", bridge = "MoonBridge", bell = "MoonBell" },
	PolarLighthouse = { texture = DefenseMapModels.TEXTURE_B, lighthouse = "PolarTower", bridge = "PolarBridge", bell = "PolarBell" },
	UnderwaterDome = { texture = DefenseMapModels.TEXTURE_B, lighthouse = "DomeTower", bridge = "DomeBridge", bell = "DomeBell" },
	DesertLighthouse = { texture = DefenseMapModels.TEXTURE_B, lighthouse = "DesertTower", bridge = "DesertBridge", bell = "DesertBell" },
	GhostLighthouse = { texture = DefenseMapModels.TEXTURE_C, lighthouse = "GhostTower", bridge = "GhostBridge", bell = "GhostBell" },
	JungleTemple = { texture = DefenseMapModels.TEXTURE_C, lighthouse = "JungleTower", bridge = "JungleBridge", bell = "JungleBell" },
	CloudIsland = { texture = DefenseMapModels.TEXTURE_D, lighthouse = "CloudTower", bridge = "CloudBridge", bell = "CloudBell" },
	TheAbyss = { texture = DefenseMapModels.TEXTURE_D, lighthouse = "AbyssTower", bridge = "AbyssBridge", bell = "AbyssBell" },
} :: { [string]: MapModels }

-- The models of set DefenseE (extra decoration on every map, the zombie boat): they use TEXTURE_E.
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

-- The texture of a model on this map.
function DefenseMapModels.textureOf(config: MapModels, modelId: string): string
	if decor[modelId] then
		return DefenseMapModels.TEXTURE_E
	elseif holes[modelId] then
		return DefenseMapModels.TEXTURE_F
	elseif landmarks[modelId] then
		return DefenseMapModels.TEXTURE_G
	end
	return config.texture
end

return DefenseMapModels
