--!strict
-- The Robux shop (Config/Shop), in every place: opens Roblox's payment window, handles the receipts and
-- keeps track of the passes.
--   * Products: MarketplaceService.ProcessReceipt adds one to the player's saved credits and only tells
--     Roblox "granted" once that is really saved (DataService.recordPurchaseAsync). So a crash never
--     loses a purchase and none is given twice. A match service that can use a credit registers itself
--     (`register`); what cannot be used now waits for the next match.
--     A product you keep (`once`: packs, skins, pets, the beam colours, thank-yous) is given at once and sold only once.
--   * Passes: asked from Roblox again and again, never saved: a refund or a free trial can end one.
--   * Paid random items (Config/Shop `chance`): PolicyService says who may buy them. Until we know, nobody.
--   * In Studio an item without a Roblox id is given for free, over the same road as a real one.

local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local ShopUtil = require(ReplicatedStorage.Shared.ShopUtil)
local Studio = require(ReplicatedStorage.Shared.Config.Studio)
local DataService = require(script.Parent.DataService)

local Kinds = GameState.AnnouncementKinds
local Granted, NotYet = Enum.ProductPurchaseDecision.PurchaseGranted, Enum.ProductPurchaseDecision.NotProcessedYet

-- What a match does with a product. `use` must work whenever `canUse` just said yes (no yielding between).
export type User = {
	canUse: (Player) -> boolean,
	use: (Player) -> (),
}

local ShopService = {}

local users: { [string]: User } = {}
local lastRequest: { [Player]: number } = {}
local lastChoice: { [Player]: number } = {}
local busyUntil: { [Player]: number } = {} -- a payment window is open, or a paid product is on its way
local testPasses: { [Player]: ShopUtil.Passes } = {} -- Studio

local function toast(player: Player, text: string, kind: string)
	Remotes.get("Toast"):FireClient(player, text, kind)
end

-- A match service that can use this product.
function ShopService.register(itemId: string, user: User)
	users[itemId] = user
end

-- True while the player is paying (the match waits a little for them).
function ShopService.isBusy(player: Player): boolean
	return os.clock() < (busyUntil[player] or 0)
end

-- Uses a saved credit when the match can use it now.
local function tryUse(player: Player, item: Shop.Item): boolean
	local user = users[item.id]
	if user and user.canUse(player) and DataService.trySpendCredit(player, item.id) then
		user.use(player)
		return true
	end
	return false
end

-- Products -------------------------------------------------------------------------------------------

local function grantProduct(player: Player, item: Shop.Item, purchaseId: string): boolean
	while player.Parent == Players and not DataService.isLoaded(player) do
		task.wait(0.2)
	end
	local saved = DataService.recordPurchaseAsync(player, purchaseId, item.id, function()
		busyUntil[player] = nil
		if item.once then
			toast(player, `Gekocht: {item.displayName}. Bedankt!`, Kinds.Good)
		elseif item.coins or item.scrap then
			toast(player, `{item.displayName} staat op je rekening. Bedankt!`, Kinds.Good)
		elseif not tryUse(player, item) then
			toast(player, `Gekocht: {item.displayName}. Hij wordt voor je bewaard.`, Kinds.Good)
		end
	end)
	return saved
end

local function processReceipt(receipt: { PlayerId: number, ProductId: number, PurchaseId: string }): Enum.ProductPurchaseDecision
	local item = Shop.byRobloxId[receipt.ProductId]
	if not item or item.kind ~= "Product" then
		warn(`[ShopService] receipt for product {receipt.ProductId}, which is not in Config/Shop`)
		return NotYet
	end
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player then
		return NotYet
	end
	local ok, saved = pcall(grantProduct, player, item, tostring(receipt.PurchaseId))
	if not ok then
		warn(`[ShopService] receipt {receipt.PurchaseId} failed: {saved}`)
	end
	return if ok and saved then Granted else NotYet
end

-- Passes ---------------------------------------------------------------------------------------------

-- Asks Roblox which passes the player has. When that fails they keep what they had.
local function refreshPasses(player: Player)
	local passes: ShopUtil.Passes = table.clone(testPasses[player] or {})
	for _, item in Shop.list do
		if item.kind == "Pass" and item.robloxId ~= 0 then
			local ok, owns = pcall(function(): boolean
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, item.robloxId)
			end)
			if not ok then
				warn(`[ShopService] could not check pass {item.id}: {owns}`)
				return
			end
			if owns then
				passes[item.id] = true
			end
		end
	end
	if player.Parent == Players then
		DataService.setPasses(player, passes)
	end
end

local function onPassBought(player: Player, item: Shop.Item)
	refreshPasses(player)
	if DataService.hasPass(player, item.id) then
		toast(player, `Gekocht: {item.displayName}. Bedankt!`, Kinds.Good)
	end
end

-- Paid random items -----------------------------------------------------------------------------------

local function checkPolicy(player: Player)
	if RunService:IsStudio() and Studio.paidChance ~= nil then
		DataService.setPaidChance(player, Studio.paidChance :: boolean)
		return
	end
	while player.Parent == Players do
		local ok, info = pcall(function(): any
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if ok and typeof(info) == "table" then
			DataService.setPaidChance(player, info.ArePaidRandomItemsRestricted == false)
			return
		end
		warn(`[ShopService] could not ask the policy: {info}`)
		task.wait(Shop.policyRetry)
	end
end

-- Buying ---------------------------------------------------------------------------------------------

local function buyTest(player: Player, item: Shop.Item)
	busyUntil[player] = os.clock() + Shop.testDelay + 1
	task.wait(Shop.testDelay)
	if player.Parent ~= Players then
		return
	end
	print(`[ShopService] test purchase (free, only in Studio): {item.id}`)
	if item.kind == "Pass" then
		testPasses[player] = testPasses[player] or {}
		testPasses[player][item.id] = true
		onPassBought(player, item)
	else
		grantProduct(player, item, `Test-{HttpService:GenerateGUID(false)}`)
	end
end

local function onRequest(player: Player, itemId: any)
	local now = os.clock()
	if typeof(itemId) ~= "string" or now - (lastRequest[player] or -math.huge) < Shop.cooldown then
		return
	end
	lastRequest[player] = now
	local item = Shop.byId[itemId]
	if not item or not DataService.isLoaded(player) or ShopService.isBusy(player) then
		return
	end
	if not ShopUtil.isAllowed(player, item) and ShopUtil.credits(player, item.id) < 1 then
		toast(player, "Dit staat Roblox voor jouw account niet toe", Kinds.Info)
		return
	end
	-- In a match a product is only for sale while it can be used, and a saved one goes first.
	local user = users[item.id]
	if user and (not user.canUse(player) or tryUse(player, item)) then
		return
	end
	if item.kind == "Pass" and DataService.hasPass(player, item.id) then
		return
	end
	if item.once and not DataService.canBuyOnce(player, item) then
		return
	end
	if not ShopUtil.isForSale(item) then
		toast(player, "Dit is er nog niet, kom later terug", Kinds.Info)
		return
	end
	if item.robloxId == 0 then
		task.spawn(buyTest, player, item)
		return
	end
	busyUntil[player] = now + Shop.promptTimeout
	if item.kind == "Pass" then
		MarketplaceService:PromptGamePassPurchase(player, item.robloxId)
	else
		MarketplaceService:PromptProductPurchase(player, item.robloxId)
	end
end

-- Choosing what you wear. DataService checks that it is yours.
local function onChoice(player: Player, choose: () -> ())
	local now = os.clock()
	if now - (lastChoice[player] or -math.huge) >= Shop.choiceCooldown then
		lastChoice[player] = now
		choose()
	end
end

function ShopService:Init()
	-- Set at once: a purchase from outside the game (Store page) arrives as soon as the player joins.
	MarketplaceService.ProcessReceipt = processReceipt
	Remotes.get("BuyShopItem").OnServerEvent:Connect(onRequest)
	Remotes.get("SetSkin").OnServerEvent:Connect(function(player: Player, weaponId: any, skinId: any)
		if typeof(weaponId) == "string" and typeof(skinId) == "string" then
			onChoice(player, function()
				DataService.setSkin(player, weaponId, skinId)
			end)
		end
	end)
	Remotes.get("SetBeamColor").OnServerEvent:Connect(function(player: Player, colorId: any)
		if typeof(colorId) == "string" then
			onChoice(player, function()
				DataService.setBeamColor(player, colorId)
			end)
		end
	end)
	Remotes.get("SetPet").OnServerEvent:Connect(function(player: Player, petId: any)
		if typeof(petId) == "string" then
			onChoice(player, function()
				DataService.setPet(player, petId)
			end)
		end
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, bought: boolean)
		busyUntil[player] = nil
		local item = Shop.byRobloxId[passId]
		if bought and item and item.kind == "Pass" then
			onPassBought(player, item)
		end
	end)
	-- Only tells that the window closed; the receipt gives the product.
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId: number, _productId: number, bought: boolean)
		local player = Players:GetPlayerByUserId(userId)
		if player and busyUntil[player] then
			busyUntil[player] = if bought then os.clock() + Shop.receiptWait else 0
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastRequest[player] = nil
		lastChoice[player] = nil
		busyUntil[player] = nil
		testPasses[player] = nil
	end)
end

function ShopService:Start()
	local function onPlayerAdded(player: Player)
		if RunService:IsStudio() and Studio.shopPasses then
			testPasses[player] = {}
			for _, id in Studio.shopPasses do
				testPasses[player][id] = true
			end
		end
		task.spawn(checkPolicy, player)
		refreshPasses(player)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	while true do
		task.wait(Shop.passRefresh)
		for _, player in Players:GetPlayers() do
			task.spawn(refreshPasses, player)
		end
	end
end

return ShopService
