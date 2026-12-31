--!strict
-- The 15 weapon chests, one per story stage. Clearing a stage gives its chest; at the smithy
-- (upgrade Smithy) you open them and buy the chest of your highest cleared stage.
-- A chest rolls a tier (`odds`, in percent), then a weapon that exists in that tier (equal chances).

local WeaponTiers = require(script.Parent.WeaponTiers)

export type ChestConfig = {
	model: string, -- voxel chest in LobbyMeshParts, in the theme of its stage (assets/blender/chest_shapes.py)
	price: number, -- coins
	odds: { [string]: number }, -- tier -> percent; together 100
	wood: Color3, -- look of the simple chest, shown while the model loads
	metal: Color3,
}

local rgb = Color3.fromRGB

-- Percentages in the order F, E, D, C, B, A, S, SS, SSS.
local function odds(...: number): { [string]: number }
	local result: { [string]: number } = {}
	for index, percent in { ... } do
		if percent > 0 then
			result[WeaponTiers.order[index]] = percent
		end
	end
	return result
end

local Chests = {
	upgradeId = "Smithy",
	texture = "rbxassetid://117688180922133", -- the palette (assets/models/lobby/Chests_texture.png) as imported with Chests.fbx
	perClear = 1, -- chests for clearing a stage, for everyone in the group
	firstBossClear = 2, -- a stage with a boss gives this many the first time you win it on a difficulty
	duplicateRefund = 0.1, -- part of the chest's price you get back for a weapon you already have
	openCooldown = 0.5, -- seconds between two chests of a player (server)

	-- The best tier of a chest is rare: B from chest 6, A from 8, S from 10, SS from 12, SSS from 14. What the
	-- next stages need (StoryStages.powers) comes out of about one in five chests.
	list = {
		{ model = "ChestDriftwood", price = 300, odds = odds(88, 12), wood = rgb(124, 104, 84), metal = rgb(96, 92, 88) },
		{ model = "ChestNest", price = 1_000, odds = odds(74, 25, 1), wood = rgb(134, 100, 66), metal = rgb(100, 98, 96) },
		{ model = "ChestRoots", price = 3_100, odds = odds(48, 42, 10), wood = rgb(96, 88, 58), metal = rgb(112, 108, 96) },
		{ model = "ChestShip", price = 7_800, odds = odds(32, 45, 22, 1), wood = rgb(112, 72, 46), metal = rgb(140, 92, 60) },
		{ model = "ChestCoffin", price = 20_000, odds = odds(18, 40, 36, 6), wood = rgb(62, 84, 92), metal = rgb(160, 110, 66) },
		{ model = "ChestMinecart", price = 49_000, odds = odds(10, 33, 42, 14, 1), wood = rgb(88, 70, 60), metal = rgb(184, 122, 70) },
		{ model = "ChestIce", price = 120_000, odds = odds(0, 24, 46, 25, 5), wood = rgb(84, 118, 140), metal = rgb(190, 205, 215) },
		{ model = "ChestPirate", price = 290_000, odds = odds(0, 14, 43, 34, 8, 1), wood = rgb(104, 50, 40), metal = rgb(205, 170, 90) },
		{ model = "ChestJellyfish", price = 660_000, odds = odds(0, 8, 37, 38, 13, 4), wood = rgb(44, 92, 100), metal = rgb(190, 200, 210) },
		{ model = "ChestSafe", price = 1_500_000, odds = odds(0, 0, 29, 45, 20, 5, 1), wood = rgb(58, 66, 52), metal = rgb(170, 180, 120) },
		{ model = "ChestMushroom", price = 3_200_000, odds = odds(0, 0, 20, 45, 24, 8, 3), wood = rgb(86, 48, 104), metal = rgb(150, 210, 160) },
		{ model = "ChestCopper", price = 7_000_000, odds = odds(0, 0, 12, 43, 31, 9.5, 4, 0.5), wood = rgb(46, 56, 96), metal = rgb(235, 215, 110) },
		{ model = "ChestLava", price = 15_000_000, odds = odds(0, 0, 0, 42, 37, 13, 6, 2), wood = rgb(52, 34, 32), metal = rgb(255, 120, 50) },
		{ model = "ChestSilver", price = 29_000_000, odds = odds(0, 0, 0, 31, 41, 17.25, 8, 2.5, 0.25), wood = rgb(176, 186, 200), metal = rgb(110, 150, 190) },
		{ model = "ChestLighthouse", price = 55_000_000, odds = odds(0, 0, 0, 20, 44, 21.25, 10, 4, 0.75), wood = rgb(120, 28, 38), metal = rgb(255, 205, 80) },
	} :: { ChestConfig },

	-- The smithy in the lobby (Lobby.Upgrades.Smithy.Restored)
	spotPartName = "ChestSpot", -- on the anvil: the chest stands here, with the "Kisten" prompt
	menuSize = Vector2.new(1120, 700), -- pixels (shrinks on small screens)

	-- The opening animation (client only), in seconds
	animation = {
		drop = 0.35, -- the chest falls onto the anvil
		pause = 0.25, -- before the smith starts
		lockBlows = 2, -- blows that break the lock
		lockBlowTime = 0.6,
		lockRaise = 0.35, -- how far the hammer stays up when it hits the chest instead of the anvil (0-1)
		loadTimeout = 1.5, -- waits this long for the model of the chest
		pour = 0.75, -- the chest is gone and the glowing metal lies on the anvil
		-- Forging: every blow can lift the colour one tier; in between some blows do nothing, so you
		-- never know whether it goes on.
		blowTime = 0.5,
		slowBlowTime = 0.8, -- blows that lead to tier A and higher
		lastBlowTime = { S = 1.2, SS = 1.6, SSS = 2.6 } :: { [string]: number }, -- the blow that makes one of the best tiers
		dudChance = 0.3, -- chance of a blow without effect before every step
		duds = 2, -- blows on metal that stays tier F
		hold = 0.5, -- after the last blow
		fly = 0.35, -- the metal goes into the water
		quench = 0.8, -- it hisses in the water
		rise = 0.8, -- the weapon floats up
		fireworks = { S = 5, SS = 8, SSS = 14 } :: { [string]: number }, -- number of bursts
		fireworkGap = 0.22,
		spinSpeed = 45, -- degrees per second the weapon turns
		weaponScale = 1.7, -- the weapon is shown bigger than in your hand
		cameraOffset = Vector3.new(0, 3.1, -8.4), -- from the spot, in front of the smithy (-Z)
		lookOffset = Vector3.new(0, 1.35, 0),
		fieldOfView = 50,
		zoomFieldOfView = 36, -- while the hammer goes up for one of the best tiers
		weaponOffset = Vector3.new(0, 2, -2.8), -- from the spot: where the finished weapon floats
		metalLight = 0.5, -- brightness of the light of the glowing metal
		flashLight = 2.5, -- extra at every step up
		-- What a step up looks like, from this tier on
		firesFrom = "A", -- flames out of the furnace and a white flash
		lightningFrom = "S",
		darkFrom = "SS", -- the world goes dark and the screen shakes
		pillarFrom = "SSS", -- a pillar of light through the roof
		shakeAmount = 0.22, -- studs
		frontLight = 0.2, -- soft light on the weapon from the front
		hideRange = 14, -- studs: characters this close to the chest are hidden while it plays
	},
}

return Chests
