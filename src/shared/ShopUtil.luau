--!strict
-- Rules and texts of the Robux shop (Config/Shop), the same for server and client.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)

local PlayerAttr = GameState.PlayerAttributes

export type Passes = { [string]: boolean } -- Shop item id
export type Credits = { [string]: number } -- Shop item id -> bought and not used yet

local ShopUtil = {}

-- Without an id from Roblox there is nothing to pay for; Studio gives it as a test.
function ShopUtil.isForSale(item: Shop.Item): boolean
	return item.robloxId ~= 0 or RunService:IsStudio()
end

function ShopUtil.encodePasses(passes: Passes): string
	local ids: { string } = {}
	for _, item in Shop.list do
		if passes[item.id] then
			table.insert(ids, item.id)
		end
	end
	return table.concat(ids, ",")
end

function ShopUtil.hasPass(player: Player, itemId: string): boolean
	local value = player:GetAttribute(PlayerAttr.Passes)
	return typeof(value) == "string" and table.find(string.split(value, ","), itemId) ~= nil
end

function ShopUtil.encodeCredits(credits: Credits): string
	return if next(credits) == nil then "" else HttpService:JSONEncode(credits)
end

function ShopUtil.credits(player: Player, itemId: string): number
	local value = player:GetAttribute(PlayerAttr.ShopCredits)
	if typeof(value) ~= "string" or value == "" then
		return 0
	end
	local ok, decoded = pcall(function()
		return HttpService:JSONDecode(value)
	end)
	return if ok and typeof(decoded) == "table" and typeof(decoded[itemId]) == "number" then decoded[itemId] else 0
end

function ShopUtil.cleanCredits(value: any): Credits
	local result: Credits = {}
	if typeof(value) == "table" then
		for id, count in value do
			-- An item that left the shop is kept: it was paid for.
			if typeof(id) == "string" and typeof(count) == "number" and count >= 1 then
				result[id] = math.floor(count)
			end
		end
	end
	return result
end

-- True when the player can have it now: one left over, or for sale.
function ShopUtil.canOffer(player: Player, itemId: string): boolean
	return ShopUtil.credits(player, itemId) > 0 or ShopUtil.isForSale(Shop.byId[itemId])
end

return ShopUtil
