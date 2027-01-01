--!strict
-- Saves and loads player data with ProfileStore (session-locked DataStore). Runs in every place.
-- Publishes the parts the client shows as Player attributes (see shared/GameState).
-- Other services change data only through this module.
-- Without DataStore access (unpublished place in Studio) ProfileStore uses a mock store:
-- everything works, but nothing is kept after you stop the game.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Attachments = require(ReplicatedStorage.Shared.Config.Attachments)
local Enchantments = require(ReplicatedStorage.Shared.Config.Enchantments)
local Combat = require(ReplicatedStorage.Shared.Config.Combat)
local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local Expeditions = require(ReplicatedStorage.Shared.Config.Expeditions)
local Restarts = require(ReplicatedStorage.Shared.Config.Restarts)
local Sounds = require(ReplicatedStorage.Shared.Config.Sounds)
local Studio = require(ReplicatedStorage.Shared.Config.Studio)
local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local WeaponConfigs = require(ReplicatedStorage.Shared.Config.Weapons)
local ChestUtil = require(ReplicatedStorage.Shared.ChestUtil)
local CoinUtil = require(ReplicatedStorage.Shared.CoinUtil)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local EnchantUtil = require(ReplicatedStorage.Shared.EnchantUtil)
local DefenseProgress = require(ReplicatedStorage.Shared.DefenseProgress)
local ExpeditionProgress = require(ReplicatedStorage.Shared.ExpeditionProgress)
local GameState = require(ReplicatedStorage.Shared.GameState)
local GraphicsConfig = require(ReplicatedStorage.Shared.Config.Graphics)
local GuideConfig = require(ReplicatedStorage.Shared.Config.Guide)
local GuideUtil = require(ReplicatedStorage.Shared.GuideUtil)
local PotionUtil = require(ReplicatedStorage.Shared.PotionUtil)
local QuestUtil = require(ReplicatedStorage.Shared.QuestUtil)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local ShopPacks = require(ReplicatedStorage.Shared.Config.ShopPacks)
local Skins = require(ReplicatedStorage.Shared.Config.Skins)
local ShopUtil = require(ReplicatedStorage.Shared.ShopUtil)
local StoryProgress = require(ReplicatedStorage.Shared.StoryProgress)
local EndlessUtil = require(ReplicatedStorage.Shared.EndlessUtil)
local TitleUtil = require(ReplicatedStorage.Shared.TitleUtil)
local Titles = require(ReplicatedStorage.Shared.Config.Titles)
local WheelUtil = require(ReplicatedStorage.Shared.WheelUtil)
local WheelConfig = require(ReplicatedStorage.Shared.Config.Wheel)
local WeaponUtil = require(ReplicatedStorage.Shared.WeaponUtil)
local ProfileStore = require(script.Parent.Packages.ProfileStore)

local PlayerAttr = GameState.PlayerAttributes

-- A new name starts everyone with fresh data (v1: the old game design, v2: weapons without tiers,
-- v3: small numbers, v4: testing before the game opened).
local STORE_NAME = "PlayerData_v5"
local PAID_STORE_NAME = "PlayerData_v4" -- only read: what was bought with Robux there comes along
local RECEIPT_RETRY = 10 -- seconds between tries to save a purchase

export type Attachment = AttachmentUtil.Attachment

export type PlayerData = {
	Coins: number,
	UpgradesBought: number, -- lobby upgrades go in order, so this many from the start of the list
	Weapons: { [string]: string }, -- owned weapon id -> its tier (Config/WeaponTiers)
	Chests: ChestUtil.Counts, -- unopened weapon chests: see ChestUtil.key -> how many
	Loadout: { string }, -- weapons taken into a match: one, or two after upgrade Arsenal
	Attachments: { Attachment },
	WeaponAttachments: { [string]: { [string]: string } }, -- weapon id -> slot -> attachment id
	NextAttachmentId: number,
	StoryStageCleared: number, -- highest story stage cleared (0 = none)
	StoryModes: StoryProgress.Modes, -- story stage -> difficulties cleared there, when more than Normal
	DefenseCleared: { [string]: number }, -- the same as whole difficulties (1 Normal, 2 Hard, 3 Nightmare); follows DefenseLevels
	DefenseLevels: DefenseProgress.Levels, -- location id -> levels won, all difficulties together (1..21)
	EndlessBest: EndlessUtil.Best, -- location id -> most waves beaten in endless mode
	SurvivorsRescued: boolean,
	FindsSeen: number, -- finds looked at in the finds corner: the later ones are new
	Scrap: number, -- Schroot, from the Schrootexpeditie
	ScrapHome: number, -- Schroot brought home from expeditions, all together (titles)
	Titles: TitleUtil.Earned, -- titles earned (Config/Titles)
	Title: string, -- the one above their head ("" = none)
	ExpeditionCleared: number, -- how many expedition areas the player got away from (they open in order)
	ExpeditionModes: ExpeditionProgress.Modes, -- area id -> difficulties they got away from there, when more than Normal
	Quests: QuestUtil.State, -- today's assignments from the notice board (Config/Quests)
	Wheel: WheelUtil.State, -- lucky wheel: last free spin, days in a row, extra spins (Config/Wheel)
	Potion: PotionUtil.State, -- from the potion hut (Config/Potions)
	Guide: { [string]: boolean }, -- what the guide for new players showed (Config/Guide.flags)
	TotalKills: number, -- enemies this player finished off, in every match (Trofeeënhal ranking)
	BossesDefeated: { string }, -- boss names (as shown in the boss bar) this player helped defeat
	IntroSeen: boolean, -- watched (or skipped) the opening film (lobby/client/IntroController)
	AutoFire: boolean, -- on a touch screen the weapon fires by itself
	Graphics: { [string]: string }, -- kind of device -> mode of Config/Graphics
	Volumes: { [string]: number }, -- Config/Sounds group -> 0..1
	Credits: ShopUtil.Credits, -- Robux shop: products bought and not used yet
	Goods: ShopUtil.Goods, -- Robux shop: what was bought for good
	WeaponSkins: { [string]: string }, -- weapon id -> chosen skin (a pass skin only shows with the pass)
	PaidCoins: number, -- the part of Coins that was bought with Robux and not spent yet (see `spend`)
	PaidScrap: number, -- the same for Scrap
	Receipts: { string }, -- Robux shop: the last purchases that were given, so none is given twice
	PaidMoved: boolean, -- purchases from the previous store (PAID_STORE_NAME) were brought along
}

local function makeTemplate(): PlayerData
	return {
		Coins = 0,
		UpgradesBought = 0,
		Weapons = { [Combat.starterWeaponId] = Combat.starterTier },
		Chests = {},
		Loadout = { Combat.starterWeaponId },
		Attachments = {},
		WeaponAttachments = {},
		NextAttachmentId = 1,
		StoryStageCleared = 0,
		StoryModes = {},
		DefenseCleared = {},
		DefenseLevels = {},
		EndlessBest = {},
		SurvivorsRescued = false,
		FindsSeen = 0,
		Scrap = 0,
		ScrapHome = 0,
		Titles = {},
		Title = "",
		ExpeditionCleared = 0,
		ExpeditionModes = {},
		Quests = QuestUtil.empty(),
		Wheel = WheelUtil.empty(),
		Potion = PotionUtil.empty(),
		Guide = {},
		TotalKills = 0,
		BossesDefeated = {},
		IntroSeen = false,
		AutoFire = true,
		Graphics = {},
		Volumes = table.clone(Sounds.defaultVolumes),
		Credits = {},
		Goods = ShopUtil.cleanGoods(nil),
		WeaponSkins = {},
		PaidCoins = 0,
		PaidScrap = 0,
		Receipts = {},
		PaidMoved = false,
	}
end

local DataService = {}

DataService.DEVICES = { "Desktop", "Touch", "Console" } -- see common/client/GraphicsController.device

-- Fires (player) whenever a player's data is loaded, changed or unloaded.
DataService.Changed = Instance.new("BindableEvent")

local store: any = ProfileStore.New(STORE_NAME, makeTemplate())
local paidStore: any = ProfileStore.New(PAID_STORE_NAME, {})
local profiles: { [Player]: any } = {}
local paidChance: { [Player]: boolean } = {} -- Roblox allows this player paid random items (ShopService); never saved
local passes: { [Player]: ShopUtil.Passes } = {} -- shop passes, as Roblox last told ShopService; never saved

local function ownedWeaponIds(data: PlayerData): { string }
	local ids: { string } = {}
	for _, weaponId in WeaponUtil.ordered() do
		if data.Weapons[weaponId] then
			table.insert(ids, weaponId)
		end
	end
	return ids
end

local function collection(data: PlayerData): AttachmentUtil.Collection
	return { items = data.Attachments, equipped = data.WeaponAttachments, tiers = data.Weapons, skins = {} }
end

-- With the skins this player may wear now (clients and the weapon in their hand).
local function dressedCollection(player: Player, data: PlayerData): AttachmentUtil.Collection
	local all = collection(data)
	for weaponId, skinId in data.WeaponSkins do
		if ShopUtil.canWear(skinId, data.Goods, function(passId: string)
			return DataService.hasPass(player, passId)
		end) then
			all.skins[weaponId] = skinId
		end
	end
	return all
end

-- How many weapons the player may take into a match: one, or two after upgrade Arsenal.
local function loadoutSlots(data: PlayerData): number
	local arsenal = Upgrades.byId[Combat.arsenalUpgradeId]
	local index = if arsenal then table.find(Upgrades.list, arsenal) else nil
	return if index and data.UpgradesBought >= index then Combat.arsenalLoadoutSlots else Combat.loadoutSlots
end

-- Until Roblox has told which passes they have, a player gets the benefit of the doubt: a full chest
-- dismantles what comes in.
local function inventoryLimit(player: Player): number
	local owned = passes[player]
	return if owned == nil or owned.MoreSpace then Attachments.inventoryLimitPass else Attachments.inventoryLimit
end

local function publish(player: Player, data: PlayerData)
	player:SetAttribute(PlayerAttr.Passes, ShopUtil.encodePasses(passes[player] or {}))
	player:SetAttribute(PlayerAttr.PaidChance, paidChance[player] == true)
	player:SetAttribute(PlayerAttr.ShopCredits, ShopUtil.encodeCredits(data.Credits))
	player:SetAttribute(PlayerAttr.ShopGoods, ShopUtil.encodeGoods(data.Goods))
	player:SetAttribute(PlayerAttr.InventoryLimit, inventoryLimit(player))
	player:SetAttribute(PlayerAttr.Coins, data.Coins)
	player:SetAttribute(PlayerAttr.UpgradesBought, data.UpgradesBought)
	player:SetAttribute(PlayerAttr.OwnedWeapons, table.concat(ownedWeaponIds(data), ","))
	player:SetAttribute(PlayerAttr.Loadout, table.concat(data.Loadout, ","))
	player:SetAttribute(PlayerAttr.LoadoutSlots, loadoutSlots(data))
	player:SetAttribute(PlayerAttr.Chests, ChestUtil.encode(data.Chests))
	player:SetAttribute(PlayerAttr.StoryStageCleared, data.StoryStageCleared)
	player:SetAttribute(PlayerAttr.StoryModes, StoryProgress.encodeModes(data.StoryModes))
	player:SetAttribute(PlayerAttr.DefenseLevels, DefenseProgress.encode(data.DefenseLevels))
	player:SetAttribute(PlayerAttr.EndlessBest, EndlessUtil.encode(data.EndlessBest))
	player:SetAttribute(PlayerAttr.AttachmentData, AttachmentUtil.encode(dressedCollection(player, data)))
	player:SetAttribute(PlayerAttr.TotalKills, data.TotalKills)
	player:SetAttribute(PlayerAttr.BossesDefeated, HttpService:JSONEncode(data.BossesDefeated))
	player:SetAttribute(PlayerAttr.SurvivorsRescued, data.SurvivorsRescued)
	player:SetAttribute(PlayerAttr.FindsSeen, data.FindsSeen)
	player:SetAttribute(PlayerAttr.Scrap, data.Scrap)
	player:SetAttribute(PlayerAttr.ExpeditionCleared, data.ExpeditionCleared)
	player:SetAttribute(PlayerAttr.ExpeditionModes, ExpeditionProgress.encodeModes(data.ExpeditionModes))
	player:SetAttribute(PlayerAttr.Quests, QuestUtil.encode(data.Quests))
	player:SetAttribute(PlayerAttr.Titles, TitleUtil.encodeEarned(data.Titles))
	player:SetAttribute(PlayerAttr.Title, data.Title)
	player:SetAttribute(PlayerAttr.TitleStats, TitleUtil.encodeStats(TitleUtil.stats(data)))
	player:SetAttribute(PlayerAttr.Wheel, WheelUtil.encode(data.Wheel))
	player:SetAttribute(PlayerAttr.Potion, PotionUtil.encode(data.Potion))
	player:SetAttribute(PlayerAttr.Guide, GuideUtil.encode(data.Guide))
	player:SetAttribute(PlayerAttr.IntroSeen, data.IntroSeen)
	player:SetAttribute(PlayerAttr.AutoFire, data.AutoFire)
	player:SetAttribute(PlayerAttr.Graphics, HttpService:JSONEncode(data.Graphics))
	for _, group in Sounds.groups do
		player:SetAttribute(GameState.VolumeAttributes[group], data.Volumes[group])
	end
end

local function changed(player: Player, data: PlayerData)
	publish(player, data)
	DataService.Changed:Fire(player)
end

-- Pays with coins and Schroot. Returns nil, or why it cannot. What was bought with Robux goes first, but
-- for a player who may not have paid random items it never pays for something with a chance (`chance`).
local function spend(player: Player, data: PlayerData, coins: number, scrap: number, chance: boolean): string?
	local paidCoins, paidScrap = math.min(data.PaidCoins, data.Coins), math.min(data.PaidScrap, data.Scrap)
	local locked = chance and not paidChance[player]
	if data.Coins < coins then
		return `Te weinig coins (nodig: {NumberFormat.short(coins)})`
	elseif data.Scrap < scrap then
		return `Te weinig Schroot (nodig: {scrap})`
	elseif locked and data.Coins - paidCoins < coins then
		return "Gekochte coins kun je hier niet uitgeven: dit gaat om een kans"
	elseif locked and data.Scrap - paidScrap < scrap then
		return "Gekocht Schroot kun je hier niet uitgeven: dit gaat om een kans"
	end
	data.Coins -= coins
	data.Scrap -= scrap
	data.PaidCoins = if locked then paidCoins else math.max(0, paidCoins - coins)
	data.PaidScrap = if locked then paidScrap else math.max(0, paidScrap - scrap)
	return nil
end

-- Data from before there were levels only has DefenseCleared: those locations keep all their levels.
local function cleanDefense(data: PlayerData)
	local levels = DefenseProgress.clean(data.DefenseLevels)
	for locationId, count in DefenseProgress.fromDifficulties(data.DefenseCleared) do
		levels[locationId] = math.max(levels[locationId] or 0, count)
	end
	data.DefenseLevels = levels
	data.DefenseCleared = DefenseProgress.toDifficulties(levels)
end

-- Attachments in the inventory (not on a weapon); the limit (Config/Attachments) counts these.
local function inventoryCount(data: PlayerData): number
	return AttachmentUtil.inventoryCount(collection(data))
end

-- Drops attachments that no longer match the config, and slots pointing at a missing attachment,
-- a weapon the player does not own or the wrong slot.
local function cleanAttachments(data: PlayerData)
	local items: { Attachment } = {}
	local seen: { [string]: Attachment } = {}
	for _, attachment in data.Attachments do
		AttachmentUtil.migrate(attachment) -- saved with the old four slots
		if AttachmentUtil.isValid(attachment) and not seen[attachment.id] then
			attachment.tier = AttachmentUtil.tierOf(attachment) -- saved before tiers existed: F
			local enchants = AttachmentUtil.enchantsOf(attachment) -- broken ones and extra places dropped
			attachment.enchants = if #enchants > 0 then enchants else nil
			seen[attachment.id] = attachment
			table.insert(items, attachment)
		end
	end
	data.Attachments = items

	local equipped: { [string]: { [string]: string } } = {}
	local used: { [string]: boolean } = {}
	for weaponId, slots in data.WeaponAttachments do
		if WeaponConfigs[weaponId] and data.Weapons[weaponId] and typeof(slots) == "table" then
			for _, id in slots do
				-- Its own slot, not the saved key: a migrated attachment moved slot.
				local attachment = seen[id]
				local slotId = attachment and attachment.slot
				if attachment and slotId and not used[id] and not (equipped[weaponId] and equipped[weaponId][slotId]) then
					used[id] = true
					equipped[weaponId] = equipped[weaponId] or {}
					equipped[weaponId][slotId] = id
				end
			end
		end
	end
	data.WeaponAttachments = equipped
	data.NextAttachmentId = math.max(math.floor(data.NextAttachmentId), 1)
end

-- Saves an attachment with a new id. The caller makes sure there is room.
local function storeAttachment(data: PlayerData, attachment: Attachment): Attachment
	local stored = table.clone(attachment)
	stored.id = tostring(data.NextAttachmentId)
	data.NextAttachmentId += 1
	table.insert(data.Attachments, stored)
	return stored
end

local function cleanVolumes(volumes: { [string]: number }): { [string]: number }
	local result: { [string]: number } = {}
	for _, group in Sounds.groups do
		local volume = volumes[group]
		result[group] = if typeof(volume) == "number" then math.clamp(volume, 0, 1) else Sounds.defaultVolumes[group]
	end
	return result
end

local function cleanGraphics(modes: any): { [string]: string }
	local result: { [string]: string } = {}
	for _, device in DataService.DEVICES do
		local mode = if typeof(modes) == "table" then modes[device] else nil
		if table.find(GraphicsConfig.modes, mode) then
			result[device] = mode
		end
	end
	return result
end

-- Removes anything that no longer exists in the config (renamed weapons and so on).
local function clean(data: PlayerData)
	local weapons: { [string]: string } = {}
	for id, tier in data.Weapons do
		if WeaponUtil.hasTier(id, tier) then
			weapons[id] = tier
		end
	end
	weapons[Combat.starterWeaponId] = weapons[Combat.starterWeaponId] or Combat.starterTier
	data.Weapons = weapons

	local loadout: { string } = {}
	for _, id in data.Loadout do
		if weapons[id] and not table.find(loadout, id) then
			table.insert(loadout, id)
		end
	end
	if #loadout == 0 then
		loadout[1] = Combat.starterWeaponId
	end
	data.Loadout = loadout

	data.UpgradesBought = math.clamp(data.UpgradesBought, 0, #Upgrades.list)
	data.StoryStageCleared = math.clamp(data.StoryStageCleared, 0, #StoryStages.list)
	data.StoryModes = StoryProgress.cleanModes(data.StoryModes)
	data.Scrap = math.max(0, math.floor(data.Scrap))
	data.PaidCoins = math.clamp(data.PaidCoins, 0, data.Coins)
	data.PaidScrap = math.clamp(data.PaidScrap, 0, data.Scrap)
	data.ExpeditionCleared = math.clamp(math.floor(data.ExpeditionCleared), 0, #Expeditions.list)
	data.ExpeditionModes = ExpeditionProgress.cleanModes(data.ExpeditionModes)
	data.FindsSeen = math.clamp(math.floor(data.FindsSeen), 0, data.StoryStageCleared)
	data.Quests = QuestUtil.clean(data.Quests)
	data.Wheel = WheelUtil.clean(data.Wheel)
	data.Potion = PotionUtil.clean(data.Potion)
	data.ScrapHome = math.max(0, math.floor(data.ScrapHome))
	data.Titles = TitleUtil.cleanEarned(data.Titles)
	local worn = Titles.byId[data.Title]
	if not data.Titles[data.Title] and not (worn and ShopUtil.isShopTitle(worn)) then -- TitleService checks the pass
		data.Title = ""
	end
	data.Credits = ShopUtil.cleanCredits(data.Credits)
	data.Goods = ShopUtil.cleanGoods(data.Goods)
	local skins: { [string]: string } = {}
	for weaponId, skinId in data.WeaponSkins do
		if WeaponConfigs[weaponId] and Skins.byId[skinId] then
			skins[weaponId] = skinId
		end
	end
	data.WeaponSkins = skins
	cleanDefense(data)
	data.EndlessBest = EndlessUtil.cleanBest(data.EndlessBest)
	data.IntroSeen = data.IntroSeen == true
	data.AutoFire = data.AutoFire ~= false
	data.Graphics = cleanGraphics(data.Graphics)
	data.Volumes = cleanVolumes(data.Volumes)
	cleanAttachments(data)
end

-- Drops loadout slots the player no longer has (e.g. Studio settings lowered the upgrades).
local function trimLoadout(data: PlayerData)
	local slots = loadoutSlots(data)
	while #data.Loadout > slots do
		table.remove(data.Loadout)
	end
end

-- Gives something from the Robux shop that stays (Shop item with `once`).
local function giveGoods(data: PlayerData, item: Shop.Item)
	local goods = data.Goods
	local pack = if item.pack then ShopPacks.byId[item.pack] else nil
	if pack then
		local offer = ShopUtil.packOffer(pack, data.Weapons, goods)
		if offer.weapon then
			data.Weapons[pack.weapon] = pack.tier
			-- Better than what you take along: it comes with you (the smithy may not be there yet).
			local first = data.Loadout[1]
			if not table.find(data.Loadout, pack.weapon) and WeaponUtil.tierRank(data.Weapons[first]) < WeaponUtil.tierRank(pack.tier) then
				table.insert(data.Loadout, 1, pack.weapon)
				while #data.Loadout > loadoutSlots(data) do
					table.remove(data.Loadout)
				end
			end
		elseif offer.extraSkin then
			goods.skins[offer.extraSkin] = true
		end
		local attachment = storeAttachment(data, ShopUtil.packAttachment(pack))
		local slots = data.WeaponAttachments[pack.weapon] or {}
		if not slots[attachment.slot] then
			slots[attachment.slot] = attachment.id
			data.WeaponAttachments[pack.weapon] = slots
		end
		if pack.skin then
			goods.skins[pack.skin] = true
			data.WeaponSkins[pack.weapon] = pack.skin
		end
		goods.pet = pack.pet or goods.pet
	elseif item.skin then
		goods.skins[item.skin] = true
		for weaponId in WeaponConfigs do -- see it at once; a skin already chosen stays
			data.WeaponSkins[weaponId] = data.WeaponSkins[weaponId] or item.skin
		end
	elseif item.beam then
		goods.beam = Shop.beam.list[1].id
	elseif item.pet then -- it comes along at once
		goods.pet = item.pet
	elseif item.support and data.Title == "" then
		data.Title = Shop.support.titleId
	end
	goods.owned[item.id] = true
end

-- How many times this player started over (Config/Restarts).
local function restartsOf(userId: number): number
	return Restarts.everyone + (Restarts.players[userId] or 0)
end

-- Someone who starts over gets a new key; the old data stays under the old one.
local function dataKey(userId: number, restart: number): string
	return if restart > 0 then `Player_{userId}_{restart}` else `Player_{userId}`
end

-- Everyone started over in this store, but what was bought with Robux stays theirs: things for good are
-- given again (a pack with its weapon and attachment), unused products and receipts come along. Once per
-- player, and again after a restart (Config/Restarts): then from the data they had
-- until now. Returns false when the old data could not be read.
local function movePurchasesAsync(data: PlayerData, userId: number): boolean
	if data.PaidMoved then
		return true
	end
	-- GetAsync keeps trying; nil = never played before, or the server is closing.
	local old: any = nil
	for restart = restartsOf(userId) - 1, 0, -1 do
		old = store:GetAsync(dataKey(userId, restart))
		if old or ProfileStore.IsClosing then
			break
		end
	end
	if old == nil and not ProfileStore.IsClosing then
		old = paidStore:GetAsync(dataKey(userId, 0))
	end
	if old == nil and ProfileStore.IsClosing then
		return false
	end
	if old then
		local goods = ShopUtil.cleanGoods(old.Data.Goods)
		for _, item in Shop.list do
			if item.once and goods.owned[item.id] then
				giveGoods(data, item)
			end
		end
		data.Goods = goods -- exactly what they had, with the chosen pet and beam
		data.Credits = ShopUtil.cleanCredits(old.Data.Credits)
		data.Receipts = if typeof(old.Data.Receipts) == "table" then table.clone(old.Data.Receipts) else {}
	end
	data.PaidMoved = true
	return true
end

-- Testing in Studio: Config/Studio can set coins and progress.
local function applyStudioSettings(data: PlayerData)
	if not RunService:IsStudio() then
		return
	end
	if Studio.coins then
		data.Coins = Studio.coins
	end
	if Studio.upgradesBought then
		data.UpgradesBought = math.clamp(Studio.upgradesBought, 0, #Upgrades.list)
	end
	if Studio.storyStageCleared then
		data.StoryStageCleared = math.clamp(Studio.storyStageCleared, 0, #StoryStages.list)
	end
	if Studio.findsSeen then
		data.FindsSeen = math.clamp(Studio.findsSeen, 0, data.StoryStageCleared)
	end
	if Studio.storyModes then
		data.StoryModes = StoryProgress.cleanModes(Studio.storyModes)
	end
	if Studio.survivorsRescued ~= nil then
		data.SurvivorsRescued = Studio.survivorsRescued
	end
	if Studio.scrap then
		data.Scrap = Studio.scrap
	end
	if Studio.potion then
		data.Potion = PotionUtil.decode(Studio.potion)
	end
	if Studio.kills then
		data.TotalKills = Studio.kills
	end
	if Studio.shopCredits then
		data.Credits = ShopUtil.cleanCredits(Studio.shopCredits)
	end
	if Studio.scrapHome then
		data.ScrapHome = Studio.scrapHome
	end
	if Studio.expeditionCleared then
		data.ExpeditionCleared = math.clamp(Studio.expeditionCleared, 0, #Expeditions.list)
	end
	if Studio.expeditionModes then
		data.ExpeditionModes = ExpeditionProgress.cleanModes(Studio.expeditionModes)
	end
	if Studio.guide then
		data.Guide = {}
	end
	data.IntroSeen = Studio.intro ~= true
	local studioQuests = Studio.quests
	if studioQuests then
		local list: { QuestUtil.Quest } = {}
		for _, text in studioQuests do
			local id, progress = string.match(text, "^(%w+):?(%d*)$")
			table.insert(list, { id = id or text, progress = tonumber(progress) or 0, claimed = false })
		end
		data.Quests = QuestUtil.clean({ day = QuestUtil.today(os.time()), list = list, swaps = 0 })
	end
	local studioWheel = Studio.wheel
	if studioWheel then
		local day = WheelUtil.today(os.time()) - 1 - studioWheel.missed
		data.Wheel = WheelUtil.clean({ day = day, streak = studioWheel.streak, extra = studioWheel.extra })
	end
	if Studio.endlessBest then
		data.EndlessBest = EndlessUtil.cleanBest(Studio.endlessBest)
	end
	local studioCleared = Studio.defenseCleared
	local studioLevels = Studio.defenseLevels
	if studioCleared or studioLevels then
		data.DefenseCleared = studioCleared or {}
		data.DefenseLevels = studioLevels or {}
		cleanDefense(data)
	end
	local studioGoods = Studio.shopGoods
	if studioGoods then
		data.Goods = ShopUtil.cleanGoods(nil)
		data.WeaponSkins = {}
		for _, id in studioGoods do
			local item = Shop.byId[id]
			if item and item.once then
				giveGoods(data, item)
			else
				warn(`[DataService] Config/Studio.shopGoods: unknown item "{id}"`)
			end
		end
	end
	-- Test attachments, only into an empty collection so they do not pile up every join.
	local studioAttachments = Studio.attachments
	if studioAttachments and #data.Attachments == 0 then
		local random = Random.new()
		for _, entry in studioAttachments do
			-- "Rare" (tier F) or "Rare:S"
			local rarityId, tierId = string.match(entry, "^([^:]+):?(.*)$")
			if rarityId and Attachments.rarities[rarityId] then
				local tier = if tierId and Attachments.tierFactors[tierId] then tierId else "F"
				storeAttachment(data, AttachmentUtil.rollWithRarity(rarityId, tier, random))
			end
		end
	end
	local studioChests = Studio.chests
	if studioChests then
		data.Chests = {}
		for stage, count in studioChests do
			data.Chests[tostring(stage)] = count
		end
	end
	local studioLoadout = Studio.loadout
	if studioLoadout then
		local loadout: { string } = {}
		for _, text in studioLoadout do
			local id, tier = WeaponUtil.parseTiered(text)
			local weapon = WeaponConfigs[id]
			if weapon and not table.find(loadout, id) then
				table.insert(loadout, id)
				if tier and WeaponUtil.hasTier(id, tier) then
					data.Weapons[id] = tier
				else
					data.Weapons[id] = data.Weapons[id] or weapon.minTier
				end
			else
				warn(`[DataService] Config/Studio.loadout: unknown or double weapon "{text}"`)
			end
		end
		if #loadout > 0 then
			data.Loadout = loadout
		end
	end
	local studioEnchants = Studio.enchants
	local weaponId = data.Loadout[1]
	local setRarity, setTier = string.match(Studio.attachmentSet or "", "^(%a+):(%a+)$")
	if setRarity and setTier and weaponId and Attachments.rarities[setRarity] and Attachments.tierFactors[setTier] then
		local random = Random.new()
		data.WeaponAttachments[weaponId] = {}
		for _, slotId in Attachments.slotOrder do
			local attachment = AttachmentUtil.rollWithRarity(setRarity, setTier, random)
			while attachment.slot ~= slotId do
				attachment = AttachmentUtil.rollWithRarity(setRarity, setTier, random)
			end
			data.WeaponAttachments[weaponId][slotId] = storeAttachment(data, attachment).id
		end
	end
	if studioEnchants and weaponId then
		local random = Random.new()
		data.WeaponAttachments[weaponId] = {}
		for index, entry in studioEnchants do
			local kind, level = string.match(entry, "^(%a+):(%d)$")
			local slotId = Attachments.slotOrder[index]
			if kind and Enchantments.kinds[kind] and slotId then
				local attachment = AttachmentUtil.rollWithRarity("Common", "F", random)
				attachment.slot = slotId
				attachment.stat = Attachments.slots[slotId].stat
				attachment.enchants = { { kind = kind, level = math.clamp(tonumber(level) :: number, 1, Enchantments.maxLevel) } }
				local stored = storeAttachment(data, attachment)
				data.WeaponAttachments[weaponId][slotId] = stored.id
			else
				warn(`[DataService] Config/Studio.enchants: cannot use "{entry}"`)
			end
		end
	end
end

local function onPlayerAdded(player: Player)
	local key = dataKey(player.UserId, restartsOf(player.UserId))
	local profile = store:StartSessionAsync(key, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})
	if profile == nil then
		if player.Parent == Players then
			player:Kick("Je gegevens konden niet geladen worden. Probeer het later opnieuw.")
		end
		return
	end

	profile:AddUserId(player.UserId) -- GDPR compliance
	profile:Reconcile() -- fill in fields added to the template later

	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		DataService.Changed:Fire(player)
		if player.Parent == Players then
			player:Kick("Je gegevens zijn in een andere server geopend. Join opnieuw.")
		end
	end)

	local data: PlayerData = profile.Data
	local moved = movePurchasesAsync(data, player.UserId)
	if not moved or not profile:IsActive() or player.Parent ~= Players then
		profile:EndSession() -- left while loading
		return
	end

	clean(data)
	applyStudioSettings(data)
	trimLoadout(data)

	profiles[player] = profile
	publish(player, data)
	player:SetAttribute(PlayerAttr.DataLoaded, true)
	DataService.Changed:Fire(player)
end

-- The player's data, or nil while it is not loaded.
function DataService.getData(player: Player): PlayerData?
	local profile = profiles[player]
	return if profile then profile.Data else nil
end

function DataService.isLoaded(player: Player): boolean
	return profiles[player] ~= nil
end

-- Coins

function DataService.getCoins(player: Player): number
	local data = DataService.getData(player)
	return if data then data.Coins else 0
end

function DataService.addCoins(player: Player, amount: number)
	local data = DataService.getData(player)
	if not data or amount <= 0 then
		return
	end
	data.Coins += math.floor(amount + 0.5)
	changed(player, data)
end

-- Removes coins if the player has enough. `chance`: for something random (see `spend`). Returns whether
-- it succeeded, and why not.
function DataService.trySpendCoins(player: Player, amount: number, chance: boolean?): (boolean, string?)
	local data = DataService.getData(player)
	if not data or amount < 0 then
		return false, "Je gegevens worden nog geladen"
	end
	local problem = spend(player, data, amount, 0, chance == true)
	if problem then
		return false, problem
	end
	changed(player, data)
	return true, nil
end

-- Kills and bosses (Trofeeënhal)

function DataService.addKill(player: Player)
	local data = DataService.getData(player)
	if data then
		data.TotalKills += 1
		changed(player, data)
	end
end

function DataService.getTotalKills(player: Player): number
	local data = DataService.getData(player)
	return if data then data.TotalKills else 0
end

-- Remembers a defeated boss (by the name in the boss bar); nothing happens the second time.
function DataService.markBossDefeated(player: Player, bossName: string)
	local data = DataService.getData(player)
	if data and bossName ~= "" and not table.find(data.BossesDefeated, bossName) then
		table.insert(data.BossesDefeated, bossName)
		changed(player, data)
	end
end

-- Sound settings

-- `group` is one of Sounds.groups (the caller checks), `volume` 0..1.
function DataService.setVolume(player: Player, group: string, volume: number)
	local data = DataService.getData(player)
	if data then
		data.Volumes[group] = math.clamp(volume, 0, 1)
		player:SetAttribute(GameState.VolumeAttributes[group], data.Volumes[group])
	end
end

function DataService.setGraphics(player: Player, device: string, mode: string)
	local data = DataService.getData(player)
	if data then
		data.Graphics[device] = mode
		player:SetAttribute(PlayerAttr.Graphics, HttpService:JSONEncode(data.Graphics))
	end
end

function DataService.setIntroSeen(player: Player)
	local data = DataService.getData(player)
	if data and not data.IntroSeen then
		data.IntroSeen = true
		player:SetAttribute(PlayerAttr.IntroSeen, true)
	end
end

function DataService.setAutoFire(player: Player, on: boolean)
	local data = DataService.getData(player)
	if data then
		data.AutoFire = on
		player:SetAttribute(PlayerAttr.AutoFire, on)
	end
end

-- Upgrades

function DataService.getUpgradesBought(player: Player): number
	local data = DataService.getData(player)
	return if data then data.UpgradesBought else 0
end

function DataService.hasUpgrade(player: Player, upgradeId: string): boolean
	local upgrade = Upgrades.byId[upgradeId]
	assert(upgrade, `Unknown upgrade id "{upgradeId}": add it to Config/Upgrades.luau`)
	return (table.find(Upgrades.list, upgrade) or math.huge) <= DataService.getUpgradesBought(player)
end

-- Marks the next upgrade in the list as bought (the caller checks and pays the price).
function DataService.addNextUpgrade(player: Player)
	local data = DataService.getData(player)
	if not data or data.UpgradesBought >= #Upgrades.list then
		return
	end
	data.UpgradesBought += 1
	trimLoadout(data)
	changed(player, data)
end

-- Defense progress

function DataService.getDefenseLevels(player: Player): DefenseProgress.Levels
	local data = DataService.getData(player)
	return if data then data.DefenseLevels else {}
end

-- Saves a won Defense level (only the next one: levels cannot be skipped). Returns the texts of what it newly unlocked (for the end screen).
function DataService.markDefenseLevel(player: Player, locationId: string, difficultyId: string, level: number): { string }
	local data = DataService.getData(player)
	local step = DefenseProgress.step(difficultyId, level)
	if not data or not step or not DefenseProgress.locationIndex(locationId) or step ~= (data.DefenseLevels[locationId] or 0) + 1 then
		return {}
	end
	local unlocked = DefenseProgress.unlocksAfterWin(data.DefenseLevels, locationId, difficultyId, level)
	data.DefenseLevels[locationId] = step
	data.DefenseCleared = DefenseProgress.toDifficulties(data.DefenseLevels)
	changed(player, data)
	return unlocked
end

function DataService.getEndlessBest(player: Player): EndlessUtil.Best
	local data = DataService.getData(player)
	return if data then data.EndlessBest else {}
end

-- Saves the number of waves beaten in endless mode when it is a record. Returns whether it is.
function DataService.markEndlessWaves(player: Player, locationId: string, waves: number): boolean
	local data = DataService.getData(player)
	if not data or not DefenseProgress.locationIndex(locationId) or waves <= (data.EndlessBest[locationId] or 0) then
		return false
	end
	data.EndlessBest[locationId] = waves
	changed(player, data)
	return true
end

-- Weapons

function DataService.ownsWeapon(player: Player, weaponId: string): boolean
	local data = DataService.getData(player)
	return data ~= nil and data.Weapons[weaponId] ~= nil
end

-- The tier the player has of a weapon, or nil without it.
function DataService.getWeaponTier(player: Player, weaponId: string): string?
	local data = DataService.getData(player)
	return if data then data.Weapons[weaponId] else nil
end

-- Gives a weapon in a tier. "New": the player did not have it; "Upgrade": it was a lower tier and is
-- replaced (its attachments stay on it); "Duplicate": they had this tier or better, nothing changes.
function DataService.grantWeapon(player: Player, weaponId: string, tierId: string): string?
	local data = DataService.getData(player)
	if not data or not WeaponUtil.hasTier(weaponId, tierId) then
		return nil
	end
	local current = data.Weapons[weaponId]
	if current and WeaponUtil.tierRank(current) >= WeaponUtil.tierRank(tierId) then
		return "Duplicate"
	end
	data.Weapons[weaponId] = tierId
	changed(player, data)
	return if current then "Upgrade" else "New"
end

-- The weapons the player takes into a match (the starter weapon while data is not loaded).
function DataService.getLoadout(player: Player): { string }
	local data = DataService.getData(player)
	return if data then table.clone(data.Loadout) else { Combat.starterWeaponId }
end

function DataService.getLoadoutSlots(player: Player): number
	local data = DataService.getData(player)
	return if data then loadoutSlots(data) else Combat.loadoutSlots
end

-- Puts an owned weapon in a loadout slot. If the weapon already sits in the other slot, the two swap.
-- Returns whether it worked (the caller shows the reason).
function DataService.setLoadout(player: Player, slot: number, weaponId: string): boolean
	local data = DataService.getData(player)
	if not data or not data.Weapons[weaponId] then
		return false
	end
	if slot < 1 or slot > loadoutSlots(data) or slot % 1 ~= 0 then
		return false
	end
	local loadout = data.Loadout
	local slotCount = math.max(#loadout, slot)
	local current = table.find(loadout, weaponId)
	if current == slot then
		return true
	end
	if current then
		loadout[current] = loadout[slot] -- swap (slot 2 may be empty)
	end
	loadout[slot] = weaponId
	-- Keep the list without holes: an empty slot 2 is simply left out.
	local compact: { string } = {}
	for index = 1, slotCount do
		local id = loadout[index]
		if id then
			table.insert(compact, id)
		end
	end
	data.Loadout = compact
	changed(player, data)
	return true
end

-- Attachments

function DataService.getAttachments(player: Player): AttachmentUtil.Collection
	local data = DataService.getData(player)
	return if data then dressedCollection(player, data) else AttachmentUtil.empty()
end

-- Gives a dropped attachment. With a full inventory it is dismantled at once.
-- Returns the saved attachment (nil when dismantled) and the coins it gave instead.
function DataService.grantAttachment(player: Player, attachment: Attachment): (Attachment?, number)
	local data = DataService.getData(player)
	if not data then
		return nil, 0
	end
	if inventoryCount(data) >= inventoryLimit(player) then
		local coins = AttachmentUtil.scrapCoins(attachment)
		data.Coins += coins
		changed(player, data)
		return nil, coins
	end
	local stored = storeAttachment(data, attachment)
	changed(player, data)
	return stored, 0
end

-- Puts an inventory attachment on an owned weapon, in its own slot. An attachment already in that
-- slot goes back to the inventory (a swap, so the inventory never grows).
-- Returns an error text, or nil when it worked.
function DataService.equipAttachment(player: Player, weaponId: string, attachmentId: string): string?
	local data = DataService.getData(player)
	if not data then
		return "Je gegevens worden nog geladen"
	end
	if not data.Weapons[weaponId] then
		return "Dat wapen heb je niet"
	end
	local all = collection(data)
	local attachment = AttachmentUtil.find(all, attachmentId)
	if not attachment then
		return "Dat attachment bestaat niet meer"
	end
	if AttachmentUtil.equippedOn(all, attachmentId) then
		return "Dat attachment zit al op een wapen"
	end
	local slots = data.WeaponAttachments[weaponId] or {}
	data.WeaponAttachments[weaponId] = slots
	slots[attachment.slot] = attachmentId
	changed(player, data)
	return nil
end

-- Takes the attachment in a slot off a weapon, back into the inventory (needs room).
function DataService.unequipAttachment(player: Player, weaponId: string, slotId: string): string?
	local data = DataService.getData(player)
	if not data then
		return "Je gegevens worden nog geladen"
	end
	local slots = data.WeaponAttachments[weaponId]
	if not slots or not slots[slotId] then
		return "Dat slot is leeg"
	end
	local worn = AttachmentUtil.find(collection(data), slots[slotId])
	if not (worn and worn.bound) and inventoryCount(data) >= inventoryLimit(player) then
		return `Inventaris vol ({inventoryLimit(player)}): ontmantel eerst iets`
	end
	slots[slotId] = nil
	if next(slots) == nil then
		data.WeaponAttachments[weaponId] = nil
	end
	changed(player, data)
	return nil
end

-- Dismantles an inventory attachment for coins. Returns the coins (0 when it did not work).
function DataService.scrapAttachment(player: Player, attachmentId: string): number
	local data = DataService.getData(player)
	if not data then
		return 0
	end
	local all = collection(data)
	local attachment = AttachmentUtil.find(all, attachmentId)
	if not attachment or attachment.bound or AttachmentUtil.equippedOn(all, attachmentId) then
		return 0
	end
	table.remove(data.Attachments, table.find(data.Attachments, attachment) :: number)
	local coins = AttachmentUtil.scrapCoins(attachment)
	data.Coins += coins
	changed(player, data)
	return coins
end

-- Rerolls an attachment at the crow trader (AttachmentUtil.reroll) for Schroot; it may sit on a weapon.
-- Returns (old, new) on success, or nil and an error text.
function DataService.rerollAttachment(player: Player, attachmentId: string, mode: string, random: Random): (Attachment?, Attachment | string)
	local data = DataService.getData(player)
	if not data then
		return nil, "Je gegevens worden nog geladen"
	end
	local attachment = AttachmentUtil.find(collection(data), attachmentId)
	if not attachment then
		return nil, "Dat attachment bestaat niet meer"
	end
	if attachment.bound then
		return nil, "Dit attachment hoort bij je pakket en blijft zoals het is"
	end
	local problem = spend(player, data, 0, AttachmentUtil.rerollCost(attachment, mode), true)
	if problem then
		return nil, problem
	end
	local old = table.clone(attachment)
	local new = AttachmentUtil.reroll(attachment, mode, random)
	data.Attachments[table.find(data.Attachments, attachment) :: number] = new
	changed(player, data)
	return old, new
end

-- Enchanting at the wizard (Config/Enchantments): fills an empty place of the attachment with a
-- random enchantment for Schroot. Returns the enchantment and the attachment, or nil and an error text.
function DataService.enchantAttachment(player: Player, attachmentId: string, random: Random): (AttachmentUtil.Enchant?, Attachment | string)
	local data = DataService.getData(player)
	if not data then
		return nil, "Je gegevens worden nog geladen"
	end
	local attachment = AttachmentUtil.find(collection(data), attachmentId)
	if not attachment then
		return nil, "Dat attachment bestaat niet meer"
	end
	if not EnchantUtil.hasRoom(attachment) then
		return nil, "Geen plek vrij: maak er eerst een leeg"
	end
	local problem = spend(player, data, 0, EnchantUtil.cost(attachment), true)
	if problem then
		return nil, problem
	end
	local enchant = EnchantUtil.roll(random)
	local enchants = AttachmentUtil.enchantsOf(attachment)
	table.insert(enchants, enchant)
	attachment.enchants = enchants
	changed(player, data)
	return enchant, attachment
end

-- Empties place `index` of the attachment (costs Schroot too). Returns the removed enchantment, or nil and an error text.
function DataService.removeEnchant(player: Player, attachmentId: string, index: number): (AttachmentUtil.Enchant?, string?)
	local data = DataService.getData(player)
	if not data then
		return nil, "Je gegevens worden nog geladen"
	end
	local attachment = AttachmentUtil.find(collection(data), attachmentId)
	if not attachment then
		return nil, "Dat attachment bestaat niet meer"
	end
	local enchants = AttachmentUtil.enchantsOf(attachment)
	local removed = enchants[index]
	if not removed then
		return nil, "Die plek is al leeg"
	end
	-- Counts as a chance too: it is only done to roll again.
	local problem = spend(player, data, 0, EnchantUtil.removeCost(attachment), true)
	if problem then
		return nil, problem
	end
	table.remove(enchants, index)
	attachment.enchants = if #enchants > 0 then enchants else nil
	changed(player, data)
	return removed, nil
end

-- Chests

function DataService.addChests(player: Player, stage: number, difficultyId: string, count: number)
	local data = DataService.getData(player)
	if data and count > 0 then
		data.Chests[ChestUtil.key(stage, difficultyId)] = ChestUtil.count(data.Chests, stage, difficultyId) + count
		changed(player, data)
	end
end

-- Takes one unopened chest away. Returns whether there was one.
function DataService.takeChest(player: Player, stage: number, difficultyId: string): boolean
	local data = DataService.getData(player)
	local count = if data then ChestUtil.count(data.Chests, stage, difficultyId) else 0
	if not data or count < 1 then
		return false
	end
	local key = ChestUtil.key(stage, difficultyId)
	if count > 1 then
		data.Chests[key] = count - 1
	else
		data.Chests[key] = nil
	end
	changed(player, data)
	return true
end

-- Story progress

function DataService.getStoryStageCleared(player: Player): number
	local data = DataService.getData(player)
	return if data then data.StoryStageCleared else 0
end

function DataService.getStoryModes(player: Player): StoryProgress.Modes
	local data = DataService.getData(player)
	return if data then data.StoryModes else {}
end

-- Saves a cleared story stage. Returns the texts of what it newly unlocked (for the end screen).
function DataService.markStoryStageCleared(player: Player, stage: number, difficultyId: string): { string }
	local data = DataService.getData(player)
	if not data or not StoryStages.list[stage] then
		return {}
	end
	local unlocked = StoryProgress.unlocksAfterWin(data.StoryStageCleared, data.StoryModes, stage, difficultyId)
	if StoryStages.list[stage].rescue and not data.SurvivorsRescued then
		data.SurvivorsRescued = true -- they now live on the player's island (lobby/client/SurvivorController)
		changed(player, data)
	end
	if stage > data.StoryStageCleared then
		data.StoryStageCleared = stage
		changed(player, data)
	end
	local level = table.find(Difficulty.order, difficultyId) or 1
	if level > StoryProgress.clearedLevel(data.StoryStageCleared, data.StoryModes, stage) then
		data.StoryModes[tostring(stage)] = level
		changed(player, data)
	end
	return unlocked
end

function DataService.getScrap(player: Player): number
	local data = DataService.getData(player)
	return if data then data.Scrap else 0
end

function DataService.addScrap(player: Player, amount: number)
	local data = DataService.getData(player)
	if not data or amount <= 0 then
		return
	end
	data.Scrap += math.floor(amount)
	changed(player, data)
end

-- The player looks at the cabinet of the finds corner: nothing in it is new any more.
function DataService.seeFinds(player: Player)
	local data = DataService.getData(player)
	if data and data.FindsSeen ~= data.StoryStageCleared then
		data.FindsSeen = data.StoryStageCleared
		player:SetAttribute(PlayerAttr.FindsSeen, data.FindsSeen)
	end
end

-- Schroot from an expedition: also counts for the titles.
function DataService.bringScrapHome(player: Player, amount: number)
	local data = DataService.getData(player)
	if data and amount > 0 then
		data.ScrapHome += math.floor(amount)
		DataService.addScrap(player, amount)
	end
end

-- Buys a bottle at the potion hut (Config/Potions). `replace`: throw away a potion of another kind.
-- Returns nil, or why it failed.
function DataService.buyPotion(player: Player, kind: string, size: string, replace: boolean): string?
	local data = DataService.getData(player)
	if not data then
		return "Je gegevens worden nog geladen"
	end
	if PotionUtil.replaces(data.Potion, kind) and not replace then
		return "Je hebt nog een andere drank"
	end
	local after = PotionUtil.after(data.Potion, kind, size)
	if not after then
		return "Zoveel kun je niet meenemen"
	end
	local coins, scrap = PotionUtil.price(kind, size, CoinUtil.win(data.DefenseLevels, data.StoryStageCleared))
	local problem = spend(player, data, coins, scrap, kind == "Luck")
	if problem then
		return problem
	end
	data.Potion = after
	changed(player, data)
	return nil
end

-- A large potion from the Robux shop: only when there is room, and never instead of another kind.
function DataService.canDrink(player: Player, kind: string): boolean
	local data = DataService.getData(player)
	return data ~= nil and PotionUtil.canDrink(data.Potion, kind)
end

function DataService.drinkPotion(player: Player, kind: string)
	local data = DataService.getData(player)
	local after = if data then PotionUtil.after(data.Potion, kind, "Large") else nil
	if data and after then
		data.Potion = after
		changed(player, data)
	end
end

-- A match starts: uses up one match of the potion. Returns its kind ("" = none) and the matches left.
function DataService.usePotion(player: Player): (string, number)
	local data = DataService.getData(player)
	if not data or data.Potion.matches <= 0 then
		return "", 0
	end
	local kind, left = data.Potion.kind, data.Potion.matches - 1
	data.Potion = if left > 0 then { kind = kind, matches = left } else PotionUtil.empty()
	changed(player, data)
	return kind, left
end

-- The guide for new players (Config/Guide.flags; the caller checks the name)
function DataService.setGuideFlag(player: Player, flag: string)
	local data = DataService.getData(player)
	if data and GuideConfig.flags[flag] and not data.Guide[flag] then
		data.Guide[flag] = true
		changed(player, data)
	end
end

-- The next step of the guide this player still has to do (nil = done, the lucky wheel is open).
function DataService.unfinishedGuideStep(player: Player): string?
	local data = DataService.getData(player)
	return if data
		then GuideUtil.unfinished({
			flags = data.Guide,
			coins = data.Coins,
			upgradesBought = data.UpgradesBought,
			storyCleared = data.StoryStageCleared,
			chests = data.Chests,
		})
		else nil
end

-- Shows the guide again to a player who skipped it.
function DataService.resumeGuide(player: Player)
	local data = DataService.getData(player)
	if data and data.Guide[GuideConfig.flags.Skipped] then
		data.Guide[GuideConfig.flags.Skipped] = nil
		changed(player, data)
	end
end

-- Assignments (Config/Quests; the rules are in shared/QuestUtil)

local function questProgress(data: PlayerData): QuestUtil.Progress
	return { storyCleared = data.StoryStageCleared, defenseCleared = data.DefenseCleared }
end

-- Draws three new assignments when a new day has started. A finished one of yesterday that was not
-- fetched is paid out. Returns whether there are new ones, and that scrap.
function DataService.refreshQuests(player: Player, random: Random): (boolean, number)
	local data = DataService.getData(player)
	local day = QuestUtil.today(os.time())
	if not data or data.Quests.day == day and #data.Quests.list > 0 then
		return false, 0
	end
	local paid = 0
	for _, quest in data.Quests.list do
		if QuestUtil.isReady(quest) then
			paid += QuestUtil.reward(quest)
		end
	end
	data.Scrap += paid
	data.Quests = QuestUtil.newDay(data.Quests, day, questProgress(data), random)
	changed(player, data)
	return true, paid
end

-- Counts something a player did (Config/Quests.Event). Returns what is worth a message.
function DataService.countQuests(player: Player, event: string, amount: number): { QuestUtil.Step }
	local data = DataService.getData(player)
	if not data then
		return {}
	end
	local steps, didChange = QuestUtil.count(data.Quests, event, amount)
	if didChange then
		player:SetAttribute(PlayerAttr.Quests, QuestUtil.encode(data.Quests)) -- only this: it can be every kill
	end
	return steps
end

-- Pays out a finished assignment. Returns the scrap, or nil when there is nothing to fetch.
function DataService.claimQuest(player: Player, index: number): number?
	local data = DataService.getData(player)
	local quest = data and data.Quests.list[index]
	if not data or not quest or not QuestUtil.isReady(quest) then
		return nil
	end
	quest.claimed = true
	local scrap = QuestUtil.reward(quest)
	data.Scrap += scrap
	changed(player, data)
	return scrap
end

-- Another assignment in this place. Returns why not, or nil when it worked.
function DataService.swapQuest(player: Player, index: number, random: Random): string?
	local data = DataService.getData(player)
	if not data then
		return "Je gegevens worden nog geladen"
	end
	local problem = QuestUtil.swap(data.Quests, index, questProgress(data), random)
	if not problem then
		changed(player, data)
	end
	return problem
end

-- Titles (Config/Titles; the rules are in shared/TitleUtil)

-- Saves the titles the player has reached by now and pays their Schroot. Returns the new ones. With the
-- very first ones the player wears the last of them at once.
function DataService.earnTitles(player: Player): { string }
	local data = DataService.getData(player)
	if not data then
		return {}
	end
	local new = TitleUtil.newlyEarned(TitleUtil.stats(data), data.Titles)
	if #new > 0 then
		if next(data.Titles) == nil then
			data.Title = new[#new]
		end
		for _, id in new do
			data.Titles[id] = true
		end
		data.Scrap += #new * Titles.rewardScrap
		changed(player, data)
	end
	return new
end

function DataService.getTitleProgress(player: Player): (TitleUtil.Stats, TitleUtil.Earned)
	local data = DataService.getData(player)
	if not data then
		return {}, {}
	end
	return TitleUtil.stats(data), data.Titles
end

function DataService.getTitle(player: Player): string
	local data = DataService.getData(player)
	return if data then data.Title else ""
end

-- Wears an earned title, or none ("").
function DataService.setTitle(player: Player, id: string)
	local data = DataService.getData(player)
	if data and data.Title ~= id and (id == "" or data.Titles[id] or DataService.hasShopTitle(player, id)) then
		data.Title = id
		changed(player, data)
	end
end

-- Robux shop (common/server/ShopService)

function DataService.setPasses(player: Player, owned: ShopUtil.Passes)
	local before = passes[player]
	passes[player] = owned
	local data = DataService.getData(player)
	if data and (before == nil or ShopUtil.encodePasses(before) ~= ShopUtil.encodePasses(owned)) then
		changed(player, data)
	end
end

-- What Roblox says about this player and paid random items (ShopService asks).
function DataService.setPaidChance(player: Player, allowed: boolean)
	local data = DataService.getData(player)
	local before = paidChance[player]
	paidChance[player] = allowed
	if data and before ~= allowed then
		changed(player, data)
	end
end

function DataService.hasPass(player: Player, itemId: string): boolean
	local owned = passes[player]
	return owned ~= nil and owned[itemId] == true
end

-- Uses up one bought product. Returns whether there was one.
function DataService.trySpendCredit(player: Player, itemId: string): boolean
	local data = DataService.getData(player)
	local count = if data then data.Credits[itemId] or 0 else 0
	if not data or count < 1 then
		return false
	end
	data.Credits[itemId] = (if count > 1 then count - 1 else nil) :: any
	changed(player, data)
	return true
end

-- Whether this product that stays yours can be sold to the player now.
function DataService.canBuyOnce(player: Player, item: Shop.Item): boolean
	local data = DataService.getData(player)
	return data ~= nil and ShopUtil.canBuyOnce(item, data.Goods, data.UpgradesBought, data.Weapons)
end

-- Puts a skin on a weapon, or on "All" (also those found later); "" takes it off.
function DataService.setSkin(player: Player, weaponId: string, skinId: string)
	local data = DataService.getData(player)
	if not data or (weaponId ~= "All" and not WeaponConfigs[weaponId]) then
		return
	end
	if skinId ~= "" and not ShopUtil.canWear(skinId, data.Goods, function(passId: string)
		return DataService.hasPass(player, passId)
	end) then
		return
	end
	for id in WeaponConfigs do
		if weaponId == "All" or weaponId == id then
			data.WeaponSkins[id] = (if skinId ~= "" then skinId else nil) :: any
		end
	end
	changed(player, data)
end

function DataService.setBeamColor(player: Player, colorId: string)
	local data = DataService.getData(player)
	if data and data.Goods.owned[Shop.beam.itemId] and (colorId == "" or ShopUtil.beamColor(colorId)) then
		data.Goods.beam = colorId
		changed(player, data)
	end
end

-- The player's own colour of the light beam, or nil.
function DataService.getBeamColor(player: Player): Color3?
	local data = DataService.getData(player)
	local color = if data and data.Goods.owned[Shop.beam.itemId] then ShopUtil.beamColor(data.Goods.beam) else nil
	return if color then color.color else nil
end

-- The pet that walks along, or "" for none.
function DataService.setPet(player: Player, petId: string)
	local data = DataService.getData(player)
	if data and data.Goods.pet ~= petId and (petId == "" or ShopUtil.hasPet(petId, data.Goods)) then
		data.Goods.pet = petId
		changed(player, data)
	end
end

-- What this player gave as a thank-you, in Robux (support board).
function DataService.getSupport(player: Player): number
	local data = DataService.getData(player)
	return if data then ShopUtil.supportTotal(data.Goods) else 0
end

-- Whether a title from the shop is theirs now.
function DataService.hasShopTitle(player: Player, titleId: string): boolean
	local data = DataService.getData(player)
	local title = Titles.byId[titleId]
	return data ~= nil and title ~= nil and ShopUtil.hasShopTitle(title, data.Goods, function(passId: string)
		return DataService.hasPass(player, passId)
	end)
end

-- Adds a paid product to the player's credits (or gives it for good, Shop item with `once`), once per purchase, and waits until that is saved.
-- `onGiven` runs right after adding it. Returns true when it is saved: only then may Roblox hear
-- that the purchase was granted (this is ProfileStore's own recipe for receipts).
function DataService.recordPurchaseAsync(player: Player, purchaseId: string, itemId: string, onGiven: () -> ()): boolean
	local profile = profiles[player]
	if not profile or not profile:IsActive() then
		return false
	end
	local data: PlayerData = profile.Data
	if not table.find(data.Receipts, purchaseId) then
		local item = Shop.byId[itemId]
		if item and item.once and ShopUtil.ownsItem(item, data.Goods) then
			return false -- never sold twice; not granted, so Roblox does not count it as delivered
		end
		while #data.Receipts >= Shop.receiptsKept do
			table.remove(data.Receipts, 1)
		end
		table.insert(data.Receipts, purchaseId)
		if item and item.once then
			giveGoods(data, item)
		elseif item and item.coins then
			local amount = ShopUtil.coinAmount(item, CoinUtil.win(data.DefenseLevels, data.StoryStageCleared))
			data.Coins += amount
			data.PaidCoins += amount
		elseif item and item.scrap then
			data.Scrap += item.scrap
			data.PaidScrap += item.scrap
		else
			data.Credits[itemId] = (data.Credits[itemId] or 0) + 1
		end
		changed(player, data)
		task.spawn(onGiven)
	end
	local function isSaved(): boolean
		local saved = profile.LastSavedData.Receipts
		return saved ~= nil and table.find(saved, purchaseId) ~= nil
	end
	while not isSaved() do
		if not profile:IsActive() then
			return false -- saved with the session's end; the next server finds the receipt
		end
		local last = profile.LastSavedData
		profile:Save()
		if profile.LastSavedData == last then
			profile.OnAfterSave:Wait()
		end
		if not isSaved() and profile:IsActive() then
			task.wait(RECEIPT_RETRY)
		end
	end
	return true
end

-- Lucky wheel

-- Uses a spin of the lucky wheel and gives its prize at once. Returns nil when no spin is waiting.
function DataService.spinWheel(player: Player, random: Random): WheelUtil.Result?
	local data = DataService.getData(player)
	if not data then
		return nil
	end
	local didSpin, streakBonus = WheelUtil.useSpin(data.Wheel, WheelUtil.today(os.time()))
	if not didSpin then
		return nil
	end
	local prize = WheelUtil.roll(random)
	local studioWheel = Studio.wheel
	if RunService:IsStudio() and studioWheel and studioWheel.prize then
		prize = WheelConfig.prizes[WheelUtil.indexOf(studioWheel.prize) or 1]
	end

	local win = CoinUtil.win(data.DefenseLevels, data.StoryStageCleared)
	local text = `+{WheelUtil.text(prize, win)}`
	if prize.kind == "Coins" then
		data.Coins += WheelUtil.amount(prize, win)
	elseif prize.kind == "Scrap" then
		data.Scrap += prize.amount
		text = `+{prize.amount} Schroot`
	elseif prize.kind == "Chest" then
		local stage = ChestUtil.stageForSale(data.StoryStageCleared) or 1
		DataService.addChests(player, stage, Difficulty.default, prize.amount)
		text = `{ChestUtil.displayName(stage)} voor de smederij`
	else
		local place = WheelConfig.attachmentPlace
		local tierId = AttachmentUtil.rollTier(AttachmentUtil.tierChances(place.location, place.difficulty, place.level), random)
		local attachment = AttachmentUtil.rollWithRarity(WheelConfig.attachmentRarity, tierId, random)
		local stored, coins = DataService.grantAttachment(player, attachment)
		text = if stored then `{AttachmentUtil.title(attachment)}, tier {tierId}` else `Magazijn vol, dus +{NumberFormat.short(coins)} coins`
	end
	changed(player, data)
	return { prizeId = prize.id, text = text, streakBonus = streakBonus }
end

function DataService.getExpeditionCleared(player: Player): number
	local data = DataService.getData(player)
	return if data then data.ExpeditionCleared else 0
end

function DataService.getExpeditionModes(player: Player): ExpeditionProgress.Modes
	local data = DataService.getData(player)
	return if data then data.ExpeditionModes else {}
end

-- Saves that the player got away from an area. Returns what it newly opened (texts for the end screen).
function DataService.markExpeditionCleared(player: Player, areaId: string, difficultyId: string): { string }
	local data = DataService.getData(player)
	local index = Expeditions.index(areaId)
	if not data or not index then
		return {}
	end
	local unlocked = ExpeditionProgress.unlocksAfterEscape(data.ExpeditionCleared, data.ExpeditionModes, areaId, difficultyId)
	data.ExpeditionCleared = math.max(data.ExpeditionCleared, index)
	local level = table.find(Difficulty.order, difficultyId) or 1
	if level > ExpeditionProgress.clearedLevel(data.ExpeditionCleared, data.ExpeditionModes, areaId) then
		data.ExpeditionModes[areaId] = level
	end
	changed(player, data)
	return unlocked
end

function DataService:Init()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player: Player)
		local profile = profiles[player]
		if profile then
			profile:EndSession()
		end
		passes[player] = nil
		paidChance[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return DataService
