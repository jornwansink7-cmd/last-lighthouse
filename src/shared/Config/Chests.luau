--!strict
-- The 15 weapon chests, one per story stage. Clearing a stage gives its chest; at the stall
-- (upgrade ChestStall) you open them and buy the chest of your highest cleared stage.
-- A chest rolls a tier (`odds`, in percent), then a weapon that exists in that tier (equal chances).

local WeaponTiers = require(script.Parent.WeaponTiers)

export type ChestConfig = {
	price: number, -- coins
	odds: { [string]: number }, -- tier -> percent; together 100
	wood: Color3, -- look of the chest (placeholder blocks)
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
	upgradeId = "ChestStall",
	perClear = 1, -- chests for clearing a stage, for everyone in the group
	perBossClear = 2, -- the same for a stage with a boss
	duplicateRefund = 0.1, -- part of the chest's price you get back for a weapon you already have
	openCooldown = 0.5, -- seconds between two chests of a player (server)

	list = {
		{ price = 150, odds = odds(80, 18, 2), wood = rgb(124, 104, 84), metal = rgb(96, 92, 88) },
		{ price = 200, odds = odds(65, 28, 6, 1), wood = rgb(134, 100, 66), metal = rgb(100, 98, 96) },
		{ price = 300, odds = odds(50, 33, 14, 3), wood = rgb(96, 88, 58), metal = rgb(112, 108, 96) },
		{ price = 400, odds = odds(35, 36, 21, 7, 1), wood = rgb(112, 72, 46), metal = rgb(140, 92, 60) },
		{ price = 550, odds = odds(22, 35, 28, 12, 3), wood = rgb(62, 84, 92), metal = rgb(160, 110, 66) },
		{ price = 700, odds = odds(12, 30, 32, 19, 6, 1), wood = rgb(88, 70, 60), metal = rgb(184, 122, 70) },
		{ price = 900, odds = odds(0, 24, 34, 26, 13, 3), wood = rgb(84, 118, 140), metal = rgb(190, 205, 215) },
		{ price = 1200, odds = odds(0, 14, 31, 31, 18, 5, 1), wood = rgb(104, 50, 40), metal = rgb(205, 170, 90) },
		{ price = 1500, odds = odds(0, 6, 25, 33, 24, 10, 2), wood = rgb(44, 92, 100), metal = rgb(190, 200, 210) },
		{ price = 1900, odds = odds(0, 0, 17, 32, 29, 17, 4.5, 0.5), wood = rgb(58, 66, 52), metal = rgb(170, 180, 120) },
		{ price = 2400, odds = odds(0, 0, 9, 27, 33, 22, 7.5, 1.5), wood = rgb(86, 48, 104), metal = rgb(150, 210, 160) },
		{ price = 3000, odds = odds(0, 0, 0, 20, 33, 30, 13, 3.5, 0.5), wood = rgb(46, 56, 96), metal = rgb(235, 215, 110) },
		{ price = 3700, odds = odds(0, 0, 0, 12, 29, 34, 18, 6, 1), wood = rgb(52, 34, 32), metal = rgb(255, 120, 50) },
		{ price = 4500, odds = odds(0, 0, 0, 5, 23, 36, 24, 10, 2), wood = rgb(176, 186, 200), metal = rgb(110, 150, 190) },
		{ price = 5500, odds = odds(0, 0, 0, 0, 15, 35, 30, 16, 4), wood = rgb(120, 28, 38), metal = rgb(255, 205, 80) },
	} :: { ChestConfig },

	-- The stall in the lobby (Lobby.Upgrades.ChestStall.Restored)
	spotPartName = "ChestSpot", -- on the counter: the chest stands here, with the "Kisten" prompt
	menuSize = Vector2.new(980, 600), -- pixels (shrinks on small screens)

	-- The opening animation (client only), in seconds
	animation = {
		drop = 0.35, -- the chest falls onto the counter
		shake = 1.2,
		bestShake = { S = 1.8, SS = 2.3, SSS = 2.9 } :: { [string]: number }, -- longer for the best tiers
		open = 0.45, -- the lid swings open
		rise = 0.8, -- the weapon floats up
		fireworks = { S = 5, SS = 8, SSS = 14 } :: { [string]: number }, -- number of bursts
		fireworkGap = 0.22,
		spinSpeed = 45, -- degrees per second the weapon turns
		weaponScale = 1.7, -- the weapon is shown bigger than in your hand
		lidAngle = 108, -- degrees
		cameraOffset = Vector3.new(0, 3.4, -8.6), -- from the spot, in front of the stall (-Z)
		lookOffset = Vector3.new(0, 1.7, 0),
		fieldOfView = 50,
		seamLight = 0.8, -- brightness of the light that leaks out while it shakes
		openLight = 0.9, -- extra brightness once it is open
		frontLight = 0.5, -- soft light on the weapon from the front
		hideRange = 14, -- studs: characters this close to the chest are hidden while it plays
	},
}

return Chests
