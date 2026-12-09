--!strict
-- Handles inventory requests: equip, unequip and scrap (turn an item back into driftwood).
-- DataService holds the data; this service only validates what the client asks.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameState = require(ReplicatedStorage.Shared.GameState)
local LootMath = require(ReplicatedStorage.Shared.LootMath)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Loot = require(ReplicatedStorage.Shared.Config.Loot)
local DataService = require(script.Parent.DataService)
local LootService = require(script.Parent.LootService)

local Kinds = GameState.AnnouncementKinds

local REQUEST_COOLDOWN = 0.15 -- seconds between two inventory requests of one player

local InventoryService = {}

local lastRequest: { [Player]: number } = {}

local function toast(player: Player, text: string, kind: string)
	Remotes.get("Toast"):FireClient(player, text, kind)
end

-- Basic spam and type guard shared by all requests.
local function accept(player: Player, itemId: any): boolean
	if typeof(itemId) ~= "string" or #itemId > 64 then
		return false
	end
	local now = os.clock()
	if now - (lastRequest[player] or 0) < REQUEST_COOLDOWN then
		return false
	end
	lastRequest[player] = now
	return true
end

function InventoryService:Init()
	Remotes.get("RequestInventory").OnServerEvent:Connect(function(player: Player)
		DataService.pushInventory(player)
	end)

	Remotes.get("EquipItem").OnServerEvent:Connect(function(player: Player, itemId: any)
		if not accept(player, itemId) then
			return
		end
		local success, message = DataService.equip(player, itemId)
		toast(player, message, if success then Kinds.Good else Kinds.Bad)
	end)

	Remotes.get("UnequipItem").OnServerEvent:Connect(function(player: Player, itemId: any)
		if accept(player, itemId) then
			DataService.unequip(player, itemId)
		end
	end)

	Remotes.get("ScrapItem").OnServerEvent:Connect(function(player: Player, itemId: any)
		if not accept(player, itemId) then
			return
		end
		local item = DataService.removeItem(player, itemId)
		local rarity = item and LootMath.getRarity(item.rarity)
		if item and rarity then
			DataService.addDriftwood(player, rarity.scrapValue)
			toast(player, `{LootMath.getItemName(item)} omgesmolten: +{rarity.scrapValue} drijfgoed`, Kinds.Good)
		end
	end)

	-- Spend pearls to reroll an item's type and grade; its rarity stays the same.
	Remotes.get("RerollItem").OnServerEvent:Connect(function(player: Player, itemId: any)
		if not accept(player, itemId) then
			return
		end
		local item = DataService.getItem(player, itemId)
		if not item then
			return
		end
		if not DataService.trySpendPearls(player, Loot.rerollCost) then
			toast(player, "Niet genoeg parels", Kinds.Bad)
			return
		end
		local traits = LootService.rollTraits(item.kind, item.rarity)
		DataService.updateItem(player, itemId, traits.subtype, traits.grade, traits.value)
		local updated = DataService.getItem(player, itemId)
		if updated then
			toast(player, `Herrold: {LootMath.getItemName(updated)} {updated.grade} ({LootMath.describeItem(updated)})`, Kinds.Good)
		end
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		lastRequest[player] = nil
	end)
end

return InventoryService
