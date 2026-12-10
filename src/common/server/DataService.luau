--!strict
-- Saves and loads player data with ProfileStore (session-locked DataStore). Runs in every place.
-- Publishes the parts the client shows as Player attributes (see shared/GameState).
-- Other services change data only through this module.
-- Without DataStore access (unpublished place in Studio) ProfileStore uses a mock store:
-- everything works, but nothing is kept after you stop the game.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Combat = require(ReplicatedStorage.Shared.Config.Combat)
local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local Studio = require(ReplicatedStorage.Shared.Config.Studio)
local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local WeaponConfigs = require(ReplicatedStorage.Shared.Config.Weapons)
local DefenseProgress = require(ReplicatedStorage.Shared.DefenseProgress)
local GameState = require(ReplicatedStorage.Shared.GameState)
local ProfileStore = require(script.Parent.Packages.ProfileStore)

local PlayerAttr = GameState.PlayerAttributes

-- A new name starts everyone with fresh data (v1 belonged to the old game design).
local STORE_NAME = "PlayerData_v2"

export type Attachment = {
	id: string,
	slot: string, -- key in Config/Attachments.slots
	rarity: string, -- key in Config/Attachments.rarities
	stat: string,
	bonus: number, -- fraction, 0.05 = 5%
	stat2: string, -- Mythic only, "" otherwise
	bonus2: number,
}

export type PlayerData = {
	Coins: number,
	UpgradesBought: number, -- lobby upgrades go in order, so this many from the start of the list
	Weapons: { string }, -- owned weapon ids
	Loadout: { string }, -- weapons taken into a match: one, or two after upgrade Arsenal
	Attachments: { Attachment },
	WeaponAttachments: { [string]: { [string]: string } }, -- weapon id -> slot -> attachment id
	NextAttachmentId: number,
	StoryStageCleared: number, -- highest story stage cleared (0 = none)
	DefenseCleared: { [string]: number }, -- location id -> difficulties cleared (1 Normal, 2 Hard, 3 Nightmare)
	SurvivorsRescued: boolean,
}

local function makeTemplate(): PlayerData
	return {
		Coins = 0,
		UpgradesBought = 0,
		Weapons = { Combat.starterWeaponId },
		Loadout = { Combat.starterWeaponId },
		Attachments = {},
		WeaponAttachments = {},
		NextAttachmentId = 1,
		StoryStageCleared = 0,
		DefenseCleared = {},
		SurvivorsRescued = false,
	}
end

local DataService = {}

-- Fires (player) whenever a player's data is loaded, changed or unloaded.
DataService.Changed = Instance.new("BindableEvent")

local store: any = ProfileStore.New(STORE_NAME, makeTemplate())
local profiles: { [Player]: any } = {}

-- How many weapons the player may take into a match: one, or two after upgrade Arsenal.
local function loadoutSlots(data: PlayerData): number
	local arsenal = Upgrades.byId[Combat.arsenalUpgradeId]
	local index = if arsenal then table.find(Upgrades.list, arsenal) else nil
	return if index and data.UpgradesBought >= index then Combat.arsenalLoadoutSlots else Combat.loadoutSlots
end

local function publish(player: Player, data: PlayerData)
	player:SetAttribute(PlayerAttr.Coins, data.Coins)
	player:SetAttribute(PlayerAttr.UpgradesBought, data.UpgradesBought)
	player:SetAttribute(PlayerAttr.OwnedWeapons, table.concat(data.Weapons, ","))
	player:SetAttribute(PlayerAttr.Loadout, table.concat(data.Loadout, ","))
	player:SetAttribute(PlayerAttr.LoadoutSlots, loadoutSlots(data))
	player:SetAttribute(PlayerAttr.StoryStageCleared, data.StoryStageCleared)
	player:SetAttribute(PlayerAttr.DefenseCleared, DefenseProgress.encode(data.DefenseCleared))
end

local function changed(player: Player, data: PlayerData)
	publish(player, data)
	DataService.Changed:Fire(player)
end

-- Keeps only known locations, with a level between 1 and the number of difficulties.
local function cleanDefenseCleared(cleared: { [string]: number }): { [string]: number }
	local result: { [string]: number } = {}
	for locationId, level in cleared do
		if DefenseProgress.locationIndex(locationId) and typeof(level) == "number" and level >= 1 then
			result[locationId] = math.clamp(math.floor(level), 1, #Difficulty.order)
		end
	end
	return result
end

-- Removes anything that no longer exists in the config (renamed weapons and so on).
local function clean(data: PlayerData)
	local weapons: { string } = {}
	for _, id in data.Weapons do
		if WeaponConfigs[id] and not table.find(weapons, id) then
			table.insert(weapons, id)
		end
	end
	if not table.find(weapons, Combat.starterWeaponId) then
		table.insert(weapons, 1, Combat.starterWeaponId)
	end
	data.Weapons = weapons

	local loadout: { string } = {}
	for _, id in data.Loadout do
		if table.find(weapons, id) and not table.find(loadout, id) then
			table.insert(loadout, id)
		end
	end
	if #loadout == 0 then
		loadout[1] = Combat.starterWeaponId
	end
	data.Loadout = loadout

	data.UpgradesBought = math.clamp(data.UpgradesBought, 0, #Upgrades.list)
	data.StoryStageCleared = math.clamp(data.StoryStageCleared, 0, #StoryStages.list)
	data.DefenseCleared = cleanDefenseCleared(data.DefenseCleared)
end

-- Drops loadout slots the player no longer has (e.g. Studio settings lowered the upgrades).
local function trimLoadout(data: PlayerData)
	local slots = loadoutSlots(data)
	while #data.Loadout > slots do
		table.remove(data.Loadout)
	end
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
	local studioCleared = Studio.defenseCleared
	if studioCleared then
		data.DefenseCleared = cleanDefenseCleared(studioCleared)
	end
	local studioLoadout = Studio.loadout
	if studioLoadout then
		local loadout: { string } = {}
		for _, id in studioLoadout do
			if WeaponConfigs[id] and not table.find(loadout, id) then
				table.insert(loadout, id)
				if not table.find(data.Weapons, id) then
					table.insert(data.Weapons, id)
				end
			end
		end
		if #loadout > 0 then
			data.Loadout = loadout
		end
	end
end

local function onPlayerAdded(player: Player)
	local profile = store:StartSessionAsync(`Player_{player.UserId}`, {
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

	if player.Parent ~= Players then
		profile:EndSession() -- left while loading
		return
	end

	local data: PlayerData = profile.Data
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

-- Removes coins if the player has enough. Returns whether it succeeded.
function DataService.trySpendCoins(player: Player, amount: number): boolean
	local data = DataService.getData(player)
	if not data or amount < 0 or data.Coins < amount then
		return false
	end
	data.Coins -= amount
	changed(player, data)
	return true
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

function DataService.getDefenseCleared(player: Player): { [string]: number }
	local data = DataService.getData(player)
	return if data then data.DefenseCleared else {}
end

-- Saves a won Defense match. Returns the texts of what it newly unlocked (for the end screen).
function DataService.markDefenseCleared(player: Player, locationId: string, difficultyId: string): { string }
	local data = DataService.getData(player)
	local level = table.find(Difficulty.order, difficultyId)
	if not data or not level or not DefenseProgress.locationIndex(locationId) then
		return {}
	end
	local unlocked = DefenseProgress.unlocksAfterWin(data.DefenseCleared, locationId, difficultyId)
	if (data.DefenseCleared[locationId] or 0) < level then
		data.DefenseCleared[locationId] = level
		changed(player, data)
	end
	return unlocked
end

-- Weapons

function DataService.ownsWeapon(player: Player, weaponId: string): boolean
	local data = DataService.getData(player)
	return data ~= nil and table.find(data.Weapons, weaponId) ~= nil
end

function DataService.addWeapon(player: Player, weaponId: string)
	local data = DataService.getData(player)
	if not data or table.find(data.Weapons, weaponId) or not WeaponConfigs[weaponId] then
		return
	end
	table.insert(data.Weapons, weaponId)
	changed(player, data)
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
	if not data or not table.find(data.Weapons, weaponId) then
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

-- Story progress

function DataService.getStoryStageCleared(player: Player): number
	local data = DataService.getData(player)
	return if data then data.StoryStageCleared else 0
end

function DataService:Init()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player: Player)
		local profile = profiles[player]
		if profile then
			profile:EndSession()
		end
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return DataService
