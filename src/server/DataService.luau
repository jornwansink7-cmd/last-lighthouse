--!strict
-- Saves and loads player data with ProfileStore (session-locked DataStore).
-- Owns doubloons and upgrade levels; publishes them as Player attributes so the
-- client can show them. Other services change data only through this module.
-- Without DataStore access (unpublished place in Studio) ProfileStore uses a mock
-- store: everything works, but nothing is kept after you stop the game.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Combat = require(ReplicatedStorage.Shared.Config.Combat)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local WeaponConfigs = require(ReplicatedStorage.Shared.Config.Weapons)
local Lenses = require(ReplicatedStorage.Shared.Config.Lenses)
local Loot = require(ReplicatedStorage.Shared.Config.Loot)
local Mods = require(ReplicatedStorage.Shared.Config.Mods)
local LootMath = require(ReplicatedStorage.Shared.LootMath)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local GameState = require(ReplicatedStorage.Shared.GameState)
local ProfileStore = require(script.Parent.Packages.ProfileStore)

local PlayerAttr = GameState.PlayerAttributes

local STORE_NAME = "PlayerData_v1"

type Item = LootMath.Item

export type PlayerData = {
	Doubloons: number,
	Driftwood: number,
	Upgrades: { [string]: number },
	Inventory: { Item },
	Pearls: number,
	Weapons: { string }, -- owned weapon ids
	EquippedWeapon: string,
	Equipped: {
		ModSlots: { string }, -- item ids, "" for an empty slot (no gaps allowed in saved arrays)
		LensSlots: { string },
	},
}

local function emptySlots(count: number): { string }
	local slots: { string } = {}
	for index = 1, count do
		slots[index] = ""
	end
	return slots
end

local function makeTemplate(): PlayerData
	local levels: { [string]: number } = {}
	for _, id in Upgrades.order do
		levels[id] = 0
	end
	return {
		Doubloons = Economy.startingDoubloons,
		Driftwood = 0,
		Pearls = 0,
		Upgrades = levels,
		Inventory = {},
		Weapons = { Combat.starterWeaponId },
		EquippedWeapon = Combat.starterWeaponId,
		Equipped = { ModSlots = emptySlots(Mods.slots), LensSlots = emptySlots(Lenses.slots) },
	}
end

local DataService = {}

-- Fires (player) whenever a player's data is loaded, changed or unloaded.
DataService.Changed = Instance.new("BindableEvent")

local store: any = ProfileStore.New(STORE_NAME, makeTemplate())
local profiles: { [Player]: any } = {}

local function publish(player: Player, data: PlayerData)
	player:SetAttribute(PlayerAttr.Doubloons, data.Doubloons)
	player:SetAttribute(PlayerAttr.Driftwood, data.Driftwood)
	player:SetAttribute(PlayerAttr.Pearls, data.Pearls)
	player:SetAttribute(PlayerAttr.OwnedWeapons, table.concat(data.Weapons, ","))
	for _, id in Upgrades.order do
		player:SetAttribute(Upgrades.playerAttributePrefix .. id, data.Upgrades[id] or 0)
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

	local data: PlayerData = profile.Data

	-- Items saved before Phase 6b used "modType" instead of "subtype".
	local owned: { [string]: string } = {} -- item id -> kind
	for _, item in data.Inventory do
		local old = item :: any
		if old.subtype == nil and old.modType ~= nil then
			old.subtype = old.modType
			old.modType = nil
		end
		owned[item.id] = item.kind
	end

	-- Keep slot lists the size the config says, dropping ids of items that are gone.
	local function cleanSlots(saved: { string }?, count: number, kind: string): { string }
		local slots = emptySlots(count)
		for index = 1, count do
			local id = saved and saved[index]
			if id and owned[id] == kind then
				slots[index] = id
			end
		end
		return slots
	end
	-- Owned weapons: drop ids that no longer exist, always keep the starter weapon.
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
	if not table.find(weapons, data.EquippedWeapon) then
		data.EquippedWeapon = Combat.starterWeaponId
	end

	data.Equipped.ModSlots = cleanSlots(data.Equipped.ModSlots, Mods.slots, "Mod")
	data.Equipped.LensSlots = cleanSlots(data.Equipped.LensSlots, Lenses.slots, "Lens")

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

	-- Testing in Studio: top up money so everything can be bought and tried.
	if RunService:IsStudio() then
		data.Doubloons = math.max(data.Doubloons, Economy.studioDoubloons)
		data.Pearls = math.max(data.Pearls, Economy.studioPearls)
	end

	profiles[player] = profile
	publish(player, profile.Data)
	player:SetAttribute(PlayerAttr.DataLoaded, true)
	DataService.Changed:Fire(player)
	DataService.pushInventory(player)
end

-- Sends the player's items and equipped slots to their client.
function DataService.pushInventory(player: Player)
	local data = DataService.getData(player)
	if data then
		Remotes.get("InventoryUpdate"):FireClient(player, {
			items = data.Inventory,
			modSlots = data.Equipped.ModSlots,
			lensSlots = data.Equipped.LensSlots,
		})
	end
end

local function inventoryChanged(player: Player, data: PlayerData)
	publish(player, data)
	DataService.Changed:Fire(player)
	DataService.pushInventory(player)
end

-- The player's data, or nil while it is not loaded.
function DataService.getData(player: Player): PlayerData?
	local profile = profiles[player]
	return if profile then profile.Data else nil
end

function DataService.addDoubloons(player: Player, amount: number)
	local data = DataService.getData(player)
	if not data or amount <= 0 then
		return
	end
	data.Doubloons += amount
	publish(player, data)
end

-- Removes doubloons if the player has enough. Returns whether it succeeded.
function DataService.trySpend(player: Player, amount: number): boolean
	local data = DataService.getData(player)
	if not data or amount < 0 or data.Doubloons < amount then
		return false
	end
	data.Doubloons -= amount
	publish(player, data)
	return true
end

function DataService.addDriftwood(player: Player, amount: number)
	local data = DataService.getData(player)
	if not data or amount <= 0 then
		return
	end
	data.Driftwood += amount
	publish(player, data)
end

function DataService.trySpendDriftwood(player: Player, amount: number): boolean
	local data = DataService.getData(player)
	if not data or amount < 0 or data.Driftwood < amount then
		return false
	end
	data.Driftwood -= amount
	publish(player, data)
	return true
end

function DataService.isInventoryFull(player: Player): boolean
	local data = DataService.getData(player)
	return data == nil or #data.Inventory >= Loot.inventoryLimit
end

-- Adds an item. Returns false when the inventory is full or not loaded.
function DataService.addItem(player: Player, item: Item): boolean
	local data = DataService.getData(player)
	if not data or #data.Inventory >= Loot.inventoryLimit then
		return false
	end
	table.insert(data.Inventory, item)
	inventoryChanged(player, data)
	return true
end

local function findItem(data: PlayerData, id: string): (Item?, number?)
	for index, item in data.Inventory do
		if item.id == id then
			return item, index
		end
	end
	return nil, nil
end

local function slotsFor(data: PlayerData, kind: string): { string }
	return if kind == "Lens" then data.Equipped.LensSlots else data.Equipped.ModSlots
end

-- Clears the id from every slot list. Returns true if it was equipped.
local function clearFromSlots(data: PlayerData, id: string): boolean
	local found = false
	for _, slots in { data.Equipped.ModSlots, data.Equipped.LensSlots } do
		for slot, equippedId in slots do
			if equippedId == id then
				slots[slot] = ""
				found = true
			end
		end
	end
	return found
end

-- Removes an item (unequipping it first). Returns the removed item.
function DataService.removeItem(player: Player, id: string): Item?
	local data = DataService.getData(player)
	if not data then
		return nil
	end
	local item, index = findItem(data, id)
	if not item or not index then
		return nil
	end
	clearFromSlots(data, id)
	table.remove(data.Inventory, index)
	inventoryChanged(player, data)
	return item
end

function DataService.getItem(player: Player, id: string): Item?
	local data = DataService.getData(player)
	return if data then (findItem(data, id)) else nil
end

-- Replaces an item's rolled traits (reroll). Rarity, kind and id stay the same.
function DataService.updateItem(player: Player, id: string, subtype: string, grade: string, value: number)
	local data = DataService.getData(player)
	local item = data and findItem(data, id)
	if not data or not item then
		return
	end
	item.subtype = subtype
	item.grade = grade
	item.value = value
	inventoryChanged(player, data)
end

local function getEquipped(player: Player, kind: string): { Item }
	local data = DataService.getData(player)
	local result: { Item } = {}
	if not data then
		return result
	end
	for _, id in slotsFor(data, kind) do
		if id ~= "" then
			local item = findItem(data, id)
			if item and item.kind == kind then
				table.insert(result, item)
			end
		end
	end
	return result
end

function DataService.getEquippedMods(player: Player): { Item }
	return getEquipped(player, "Mod")
end

function DataService.getEquippedLens(player: Player): Item?
	return getEquipped(player, "Lens")[1]
end

-- Mods go in the first free slot; a lens replaces the lens that is in its slot.
-- Returns success and a message for the player.
function DataService.equip(player: Player, id: string): (boolean, string)
	local data = DataService.getData(player)
	if not data then
		return false, "Je gegevens worden nog geladen"
	end
	local item = findItem(data, id)
	if not item then
		return false, "Dit item bestaat niet"
	end
	local slots = slotsFor(data, item.kind)
	if table.find(slots, id) then
		return false, "Al uitgerust"
	end

	local freeSlot = table.find(slots, "")
	if not freeSlot then
		if item.kind ~= "Lens" then
			return false, "Alle modsloten zijn vol"
		end
		freeSlot = 1 -- swap out the current lens
	end
	slots[freeSlot :: number] = id
	inventoryChanged(player, data)
	return true, `{LootMath.getItemName(item)} uitgerust`
end

function DataService.unequip(player: Player, id: string): boolean
	local data = DataService.getData(player)
	if not data or not clearFromSlots(data, id) then
		return false
	end
	inventoryChanged(player, data)
	return true
end

function DataService.addPearls(player: Player, amount: number)
	local data = DataService.getData(player)
	if not data or amount <= 0 then
		return
	end
	data.Pearls += amount
	publish(player, data)
end

function DataService.trySpendPearls(player: Player, amount: number): boolean
	local data = DataService.getData(player)
	if not data or amount < 0 or data.Pearls < amount then
		return false
	end
	data.Pearls -= amount
	publish(player, data)
	return true
end

function DataService.getUpgradeLevel(player: Player, id: string): number
	local data = DataService.getData(player)
	return if data then data.Upgrades[id] or 0 else 0
end

function DataService.setUpgradeLevel(player: Player, id: string, level: number)
	local data = DataService.getData(player)
	if not data then
		return
	end
	data.Upgrades[id] = level
	publish(player, data)
	DataService.Changed:Fire(player)
end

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
	publish(player, data)
	DataService.Changed:Fire(player)
end

-- The weapon the player last chose (the starter weapon while data is not loaded).
function DataService.getEquippedWeapon(player: Player): string
	local data = DataService.getData(player)
	return if data then data.EquippedWeapon else Combat.starterWeaponId
end

function DataService.setEquippedWeapon(player: Player, weaponId: string): boolean
	local data = DataService.getData(player)
	if not data or not table.find(data.Weapons, weaponId) then
		return false
	end
	if data.EquippedWeapon ~= weaponId then
		data.EquippedWeapon = weaponId
		DataService.Changed:Fire(player)
	end
	return true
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
