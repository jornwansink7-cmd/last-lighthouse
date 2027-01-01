--!strict
-- Test settings. They ONLY work in Roblox Studio (RunService:IsStudio()) and never in the real game.
-- nil = off: the player's saved data is used.

local Studio = {
	coins = 100000 :: number?, -- set the player's coins to exactly this when joining
	upgradesBought = 10 :: number?, -- pretend the first N lobby upgrades are bought (0-14); 4 = Boathouse, 8 = PotionHut, 10 = Arsenal (2 slots)
	storyStageCleared = 15 :: number?, -- pretend story stages 1..N are cleared
	survivorsRescued = true :: boolean?, -- pretend the survivors of stage 15 are rescued (they stand on the island)
	findsSeen = nil :: number?, -- finds already looked at in the finds corner (0-15): the later ones are new
	scrap = nil :: number?, -- set the player's Schroot to exactly this when joining
	expeditionCleared = nil :: number?, -- pretend you got away from expedition areas 1..N (0-3)
	expeditionModes = nil :: { [string]: number }?, -- difficulties you got away from per area (2 Hard, 3 Nightmare), e.g. { Outskirts = 2 }
	potion = nil :: string?, -- have this potion when joining, with the matches it still works, e.g. "Luck:3" (kinds in Config/Potions)
	guide = nil :: boolean?, -- true: the guide for new players starts again (set coins, upgradesBought and storyStageCleared to 0 as well)
	intro = nil :: boolean?, -- true: the opening film plays when you join
	quests = nil :: { string }?, -- have exactly these assignments today, with their progress after the colon (ids in Config/Quests), e.g. { "Kill40:38", "DefenseWin1", "Boss2:2" }
	-- The lucky wheel: days in a row so far, days missed since then (0 = spun yesterday, -1 = already
	-- today), extra spins, and a prize that always comes up (ids in Config/Wheel), e.g.
	-- { streak = 6, missed = 0, extra = 2, prize = "Jackpot" }. nil = your own.
	wheel = nil :: { streak: number, missed: number, extra: number, prize: string? }?,
	kills = nil :: number?, -- set the number of enemies you defeated (titles, ranking)
	scrapHome = nil :: number?, -- set the Schroot you brought home so far (title Schrootkoning)
	-- Robux shop: passes you have, e.g. { "MoreSpace", "Vip" }, and products waiting to be used, e.g.
	-- { StandUp = 2, RepairLighthouse = 1 } (ids in Config/Shop). nil = none / your saved ones.
	shopPasses = nil :: { string }?,
	shopCredits = nil :: { [string]: number }?,
	-- true / false: pretend Roblox allows / forbids paid random items (coins, Schroot and the luck potion in the shop). nil = ask Roblox.
	paidChance = nil :: boolean?,
	-- Things you keep from the shop, e.g. { "SkinLava", "PackSailor", "Beam" } ({} = nothing bought). nil = your saved ones.
	shopGoods = nil :: { string }?,
	-- Pretend these Defense locations are cleared (location id -> 1 Normal, 2 Hard, 3 Nightmare), e.g.
	-- { NeonLighthouse = 1 } opens Hard there and the Vulkaanvuurtoren. nil = your saved progress.
	defenseCleared = nil :: { [string]: number }?,
	-- The same per level: location id -> levels won (1-7 Normal, 8-14 Hard, 15-21 Nightmare), e.g. { NeonLighthouse = 4 }.
	defenseLevels = nil :: { [string]: number }?,
	-- Give these test attachments (rarity id, optionally ":" and a tier; random slot and bonus) when you
	-- have none at all, e.g. { "Common", "Rare:S", "Epic:B", "Mythic:SSS" } to try the workbench.
	-- nil = your saved attachments.
	attachments = nil :: { string }?,
	-- Put a full set of this rarity and tier on the first weapon of your loadout, e.g. "Rare:C". nil = your own.
	attachmentSet = nil :: string?,
	-- Put these enchantments on the first weapon of your loadout (kind ":" level), each on its own new
	-- Common attachment in a free slot, e.g. { "Fire:3", "Ice:1" } (= combo Stoom). Replaces whatever
	-- was on that weapon. Kinds in Config/Enchantments. nil = your own.
	enchants = nil :: { string }?,
	-- Take these weapons into a match (slot 1, slot 2), owned or not, with a tier after the colon, e.g.
	-- { "StormRifle:C", "Minigun:SSS" } (ids in Config/Weapons). nil = your own loadout.
	loadout = nil :: { string }?,

	-- Have exactly these unopened chests when joining (story stage, or stage:difficulty -> count), e.g. { ["1"] = 5, ["15:Hard"] = 20 }.
	chests = nil :: { [string]: number }?,

	-- Match places started directly in Studio (without teleport data from the lobby):
	defenseLocation = "NeonLighthouse", -- key in Config/DefenseLocations
	defenseLevel = 1, -- 1..7 (Config/DefenseLevels)
	endlessBest = nil :: { [string]: number }?, -- your record per location in endless mode, e.g. { NeonLighthouse = 12 }
	difficulty = "Normal", -- key in Config/Difficulty
	storyStage = 1,
	storyDifficulty = "Normal", -- Story: Normal, Hard or Nightmare
	storyModes = nil :: { [string]: number }?, -- difficulties cleared per story stage (2 Hard, 3 Nightmare), e.g. { ["1"] = 2 }
	storySearchTest = false, -- true: the Story place loads the test map with every way of searching (StorySearch.testMap)
	expeditionArea = "Military", -- key in Config/Expeditions
	expeditionDifficulty = "Normal", -- Schrootexpeditie: Normal, Hard or Nightmare
	startWave = 1, -- Defense: begin at this wave
	bossAttacks = nil :: { string }?, -- a big boss does only these, one after the other (ids in Config/BossSpecials or Bosses.attacks), e.g. { "Magnet" }
	wavePause = 3 :: number?, -- Defense: seconds between waves instead of Config/Waves.pauseBetweenWaves (nil = normal)

	-- Enemy test panel in match places: press the key to open it, then click a role to spawn it.
	enemyTestPanel = true,
	gamepad = false, -- true: everything shows and works as with a controller
	enemyTestPanelKey = Enum.KeyCode.P,
	enemyTestMixCount = 12, -- "Mix" button: this many random enemies of the panel's roles
	enemyTestRoles = { "Walker", "Runner", "Flyer", "Climber", "Spitter", "Exploder", "ShieldBearer", "Healer", "Giant", "Boss" }, -- one button per role ("Mix" leaves the Boss out)
}

return Studio
