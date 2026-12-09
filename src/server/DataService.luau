--!strict
-- Saves and loads player data with ProfileStore (session-locked DataStore).
-- Owns doubloons and upgrade levels; publishes them as Player attributes so the
-- client can show them. Other services change data only through this module.
-- Without DataStore access (unpublished place in Studio) ProfileStore uses a mock
-- store: everything works, but nothing is kept after you stop the game.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Config.Economy)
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
	Equipped: {
		ModSlots: { string }, -- item ids, "" for an empty slot (no gaps allowed in saved arrays)
	},
}

local function emptySlots(): { string }
	local slots: { string } = {}
	for index = 1, Mods.slots do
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
		Upgrades = levels,
		Inventory = {},
		Equipped = { ModSlots = emptySlots() },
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

	-- Keep the slot list the size the config says, dropping ids of items that no longer exist.
	local data: PlayerData = profile.Data
	local owned: { [string]: boolean } = {}
	for _, item in data.Inventory do
		owned[item.id] = true
	end
	local slots = emptySlots()
	for index = 1, #slots do
		local id = data.Equipped.ModSlots[index]
		if id and owned[id] then
			slots[index] = id
		end
	end
	data.Equipped.ModSlots = slots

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
	for slot, equippedId in data.Equipped.ModSlots do
		if equippedId == id then
			data.Equipped.ModSlots[slot] = ""
		end
	end
	table.remove(data.Inventory, index)
	inventoryChanged(player, data)
	return item
end

function DataService.getEquippedMods(player: Player): { Item }
	local data = DataService.getData(player)
	local result: { Item } = {}
	if not data then
		return result
	end
	for _, id in data.Equipped.ModSlots do
		if id ~= "" then
			local item = findItem(data, id)
			if item and item.kind == "Mod" then
				table.insert(result, item)
			end
		end
	end
	return result
end

-- Puts a mod in the first free slot. Returns success and a message for the player.
function DataService.equip(player: Player, id: string): (boolean, string)
	local data = DataService.getData(player)
	if not data then
		return false, "Je gegevens worden nog geladen"
	end
	local item = findItem(data, id)
	if not item or item.kind ~= "Mod" then
		return false, "Dit item bestaat niet"
	end
	local freeSlot: number? = nil
	for slot, equippedId in data.Equipped.ModSlots do
		if equippedId == id then
			return false, "Al uitgerust"
		end
		if equippedId == "" and not freeSlot then
			freeSlot = slot
		end
	end
	if not freeSlot then
		return false, "Alle modsloten zijn vol"
	end
	data.Equipped.ModSlots[freeSlot] = id
	inventoryChanged(player, data)
	return true, `{LootMath.getItemName(item)} uitgerust`
end

function DataService.unequip(player: Player, id: string): boolean
	local data = DataService.getData(player)
	if not data then
		return false
	end
	for slot, equippedId in data.Equipped.ModSlots do
		if equippedId == id then
			data.Equipped.ModSlots[slot] = ""
			inventoryChanged(player, data)
			return true
		end
	end
	return false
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
