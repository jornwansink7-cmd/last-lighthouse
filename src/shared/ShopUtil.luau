--!strict
-- Rules and texts of the Robux shop (Config/Shop), the same for server and client.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Attachments = require(ReplicatedStorage.Shared.Config.Attachments)
local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local CoinUtil = require(ReplicatedStorage.Shared.CoinUtil)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Pets = require(ReplicatedStorage.Shared.Config.Pets)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local ShopPacks = require(ReplicatedStorage.Shared.Config.ShopPacks)
local Skins = require(ReplicatedStorage.Shared.Config.Skins)
local Titles = require(ReplicatedStorage.Shared.Config.Titles)
local WeaponUtil = require(ReplicatedStorage.Shared.WeaponUtil)

local PlayerAttr = GameState.PlayerAttributes

export type Passes = { [string]: boolean } -- Shop item id
export type Credits = { [string]: number } -- Shop item id -> bought and not used yet
-- Bought once and kept: ids of Shop items with `once`, skins (also from a pack), and the chosen beam colour and pet ("" = normal, none).
export type Goods = { owned: { [string]: boolean }, skins: { [string]: boolean }, beam: string, pet: string }

local ShopUtil = {}

-- Without an id from Roblox there is nothing to pay for; Studio gives it as a test.
function ShopUtil.isForSale(item: Shop.Item): boolean
	return item.robloxId ~= 0 or RunService:IsStudio()
end

-- Whether this player may buy it: paid random items are not allowed everywhere (Config/Shop `chance`).
function ShopUtil.isAllowed(player: Player, item: Shop.Item): boolean
	return not item.chance or player:GetAttribute(PlayerAttr.PaidChance) == true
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

-- Coins in a bag of the shop; `win` = what a won match gives this player (CoinUtil.win).
function ShopUtil.coinAmount(item: Shop.Item, win: number): number
	return CoinUtil.scaled(item.coins or 0, win)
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

-- Things you buy once -----------------------------------------------------------------------------------

function ShopUtil.beamColor(id: string): Shop.BeamColor?
	for _, color in Shop.beam.list do
		if color.id == id then
			return color
		end
	end
	return nil
end

local function cleanSet(value: any): { [string]: boolean }
	local result: { [string]: boolean } = {}
	if typeof(value) == "table" then
		for id, has in value do
			if typeof(id) == "string" and has == true then -- one that left the shop is kept: it was paid for
				result[id] = true
			end
		end
	end
	return result
end

-- Whether a pet is theirs: bought, or in a pack they bought.
function ShopUtil.hasPet(petId: string, goods: Goods): boolean
	for itemId in goods.owned do
		local item = Shop.byId[itemId]
		local pack = if item and item.pack then ShopPacks.byId[item.pack] else nil
		if (item and item.pet == petId) or (pack and pack.pet == petId) then
			return true
		end
	end
	return false
end

-- Everything they gave as a thank-you, in Robux (0 = nothing): only for the order on the support board.
function ShopUtil.supportTotal(goods: Goods): number
	local total = 0
	for itemId in goods.owned do
		local item = Shop.byId[itemId]
		if item and item.support then
			total += item.price
		end
	end
	return total
end

-- Titles from the shop are not earned: they come with a pass or a thank-you.
function ShopUtil.isShopTitle(title: Titles.Title): boolean
	return title.pass ~= nil or title.support == true
end

function ShopUtil.hasShopTitle(title: Titles.Title, goods: Goods, hasPass: (passId: string) -> boolean): boolean
	return (title.support == true and ShopUtil.supportTotal(goods) > 0) or (title.pass ~= nil and hasPass(title.pass))
end

function ShopUtil.cleanGoods(value: any): Goods
	local goods: Goods = { owned = {}, skins = {}, beam = "", pet = "" }
	if typeof(value) == "table" then
		goods.owned = cleanSet(value.owned)
		goods.skins = cleanSet(value.skins)
		goods.beam = if typeof(value.beam) == "string" and ShopUtil.beamColor(value.beam) then value.beam else ""
		goods.pet = if typeof(value.pet) == "string" and Pets.byId[value.pet] and ShopUtil.hasPet(value.pet, goods) then value.pet else ""
	end
	return goods
end

function ShopUtil.encodeGoods(goods: Goods): string
	return HttpService:JSONEncode(goods)
end

function ShopUtil.goods(player: Player): Goods
	local value = player:GetAttribute(PlayerAttr.ShopGoods)
	local ok, decoded = pcall(function()
		return HttpService:JSONDecode(value :: any)
	end)
	return ShopUtil.cleanGoods(if ok then decoded else nil)
end

-- Whether a skin may be worn: owned, or from a pass the player has now.
function ShopUtil.canWear(skinId: string, goods: Goods, hasPass: (passId: string) -> boolean): boolean
	local skin = Skins.byId[skinId]
	return skin ~= nil and (goods.skins[skinId] == true or (skin.pass ~= nil and hasPass(skin.pass)))
end

function ShopUtil.ownsItem(item: Shop.Item, goods: Goods): boolean
	return goods.owned[item.id] == true or (item.skin ~= nil and goods.skins[item.skin] == true)
end

-- The pack for this many upgrades, and its place in the list.
function ShopUtil.currentPack(upgrades: number): (ShopPacks.Pack, number)
	local index = math.clamp(math.floor(upgrades / ShopPacks.upgradesPerPack) + 1, 1, #ShopPacks.list)
	return ShopPacks.list[index], index
end

-- What a pack gives this player. With the weapon in this tier or better (`weapon` false) it is the first
-- skin of the shop they do not have yet; nil when they have them all.
function ShopUtil.packOffer(pack: ShopPacks.Pack, tiers: { [string]: string }, goods: Goods): { weapon: boolean, extraSkin: string? }
	local tier = tiers[pack.weapon]
	if not tier or WeaponUtil.tierRank(tier) < WeaponUtil.tierRank(pack.tier) then
		return { weapon = true, extraSkin = nil }
	end
	for _, skin in Skins.list do
		if skin.item and not goods.skins[skin.id] then
			return { weapon = false, extraSkin = skin.id }
		end
	end
	return { weapon = false, extraSkin = nil }
end

-- The attachment of a pack, always the same (id still empty: DataService gives it one).
function ShopUtil.packAttachment(pack: ShopPacks.Pack): AttachmentUtil.Attachment
	local rarity, slot = Attachments.rarities[pack.rarity], Attachments.slots[pack.slot]
	return {
		id = "",
		slot = pack.slot,
		rarity = pack.rarity,
		tier = pack.tier,
		stat = slot.stat,
		bonus = rarity.maxBonus,
		stat2 = if rarity.secondBonus then slot.mythicStat else "",
		bonus2 = if rarity.secondBonus then math.floor(rarity.maxBonus * Attachments.mythicFactor * 100 + 0.5) / 100 else 0,
		bound = true,
	}
end

-- Whether a product you keep (`once`) can be bought now. A pack only with this number of upgrades, and
-- only when it still gives a weapon or a skin instead.
function ShopUtil.canBuyOnce(item: Shop.Item, goods: Goods, upgrades: number, tiers: { [string]: string }): boolean
	if ShopUtil.ownsItem(item, goods) then
		return false
	end
	local pack = if item.pack then ShopPacks.byId[item.pack] else nil
	if pack then
		local offer = ShopUtil.packOffer(pack, tiers, goods)
		return ShopUtil.currentPack(upgrades) == pack and (offer.weapon or offer.extraSkin ~= nil)
	end
	return true
end

return ShopUtil
