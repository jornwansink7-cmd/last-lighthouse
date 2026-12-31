--!strict
-- The lucky wheel beside the lane to the square (open after the guide for new players): one free spin a day, and an
-- extra one for every seventh day in a row. The rules are in shared/WheelUtil, the server rolls
-- (lobby/server/WheelService), the menu shows these odds as they are. Never sold: free spins only.

export type Prize = {
	id: string,
	kind: "Coins" | "Scrap" | "Attachment" | "Chest",
	amount: number, -- coins: in won matches (CoinUtil.win), Schroot, attachments or chests
	percent: number, -- all prizes together: 100
	text: string?, -- in the list with the odds; coins have none, their amount grows (WheelUtil.text)
	short: { string }?, -- on the wheel, two lines
	color: Color3, -- its part of the wheel
	light: boolean?, -- dark letters on it
}

local RED = Color3.fromRGB(178, 58, 50)
local CREAM = Color3.fromRGB(240, 231, 208)
local NAVY = Color3.fromRGB(47, 95, 144)
local GOLD = Color3.fromRGB(226, 178, 74)

local Wheel = {
	daySeconds = 86400, -- a day starts at 0:00 UTC, like the assignments
	streakDays = 7, -- this many days in a row gives an extra spin; then it starts again at 1
	streakSpins = 1,
	missedStep = 1, -- days the streak goes back per missed day

	-- In the order of the wheel, clockwise: big prizes between small ones. The coins are half a
	-- win, one win and two wins at the furthest place you have won.
	prizes = {
		{ id = "CoinsSmall", kind = "Coins", amount = 0.5, percent = 26, color = CREAM, light = true },
		{ id = "Scrap100", kind = "Scrap", amount = 100, percent = 12, text = "100 Schroot", short = { "100", "Schroot" }, color = NAVY },
		{ id = "CoinsMedium", kind = "Coins", amount = 1, percent = 20, color = RED },
		{ id = "Chest", kind = "Chest", amount = 1, percent = 6, text = "Kist van je hoogste stage", short = { "Kist", "wapen" }, color = CREAM, light = true },
		{ id = "Scrap50", kind = "Scrap", amount = 50, percent = 20, text = "50 Schroot", short = { "50", "Schroot" }, color = NAVY },
		{ id = "Attachment", kind = "Attachment", amount = 1, percent = 7, text = "Zeldzaam attachment", short = { "Attach-", "ment" }, color = RED },
		{ id = "CoinsLarge", kind = "Coins", amount = 2, percent = 8, color = CREAM, light = true },
		{ id = "Jackpot", kind = "Scrap", amount = 500, percent = 1, text = "Jackpot: 500 Schroot", short = { "JACKPOT", "Schroot" }, color = GOLD, light = true },
	} :: { Prize },
	attachmentRarity = "Rare", -- key in Config/Attachments.rarities
	attachmentPlace = { location = 2, level = 1, difficulty = "Normal" }, -- its tier is drawn with the chances of this level (AttachmentUtil.tierChances)

	cooldown = 5, -- seconds between two spins of one player (the wheel is still turning)
	distance = 16, -- studs from the wheel the server accepts
	promptDistance = 10,
	menuDistance = 14, -- studs: walk further away and the menu closes
	restoredBy = "Boathouse", -- upgrade after which it is no longer worn

	-- Menu
	menuSize = Vector2.new(1040, 670), -- pixels
	spinTime = 4.8, -- seconds until it stands still (shorter than the cooldown)
	turns = 5, -- whole turns before it stops
	jitter = 16, -- degrees it stops at most beside the middle of a prize

	-- In the world
	idleSpeed = 14, -- degrees per second while a spin is waiting for you
	viewDistance = 120, -- studs: further away it stands still
}

return Wheel
