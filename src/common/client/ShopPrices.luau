--!strict
-- What the shop items cost for this player. Roblox decides the real price (it can differ per country), so
-- it is asked once per item; until then, and in Studio without ids, the price of Config/Shop is shown.

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shop = require(ReplicatedStorage.Shared.Config.Shop)

local ShopPrices = {}

ShopPrices.Changed = Instance.new("BindableEvent") -- a real price came in

local known: { [string]: number } = {}
local asked: { [string]: boolean } = {}

local function ask(item: Shop.Item)
	asked[item.id] = true
	task.spawn(function()
		local kind = if item.kind == "Pass" then Enum.InfoType.GamePass else Enum.InfoType.Product
		local ok, info = pcall(function(): any
			return MarketplaceService:GetProductInfoAsync(item.robloxId, kind)
		end)
		if ok and typeof(info) == "table" and typeof(info.PriceInRobux) == "number" then
			known[item.id] = info.PriceInRobux
			ShopPrices.Changed:Fire()
		else
			asked[item.id] = nil -- next time again
		end
	end)
end

-- "25", for next to the picture of a Robux
function ShopPrices.amount(item: Shop.Item): string
	if item.robloxId ~= 0 and not asked[item.id] then
		ask(item)
	end
	return tostring(known[item.id] or item.price)
end

-- "25 Robux"
function ShopPrices.text(item: Shop.Item): string
	return `{ShopPrices.amount(item)} Robux`
end

return ShopPrices
