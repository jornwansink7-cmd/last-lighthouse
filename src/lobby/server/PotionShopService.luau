--!strict
-- The frog at the potion hut (upgrade Config/Potions.upgradeId): sells potions for coins and Schroot.
-- Every request is checked here: the upgrade, the distance to the frog, the price and a short cooldown.
-- DataService does the change; the client only asks (BuyPotion) and hears that it worked (PotionBought).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameState = require(ReplicatedStorage.Shared.GameState)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local Potions = require(ReplicatedStorage.Shared.Config.Potions)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local DataService = require(script.Parent.Common.DataService)
local PotionUtil = require(ReplicatedStorage.Shared.PotionUtil)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local ShopService = require(script.Parent.Common.ShopService)

local Kinds = GameState.AnnouncementKinds

local SPOT_NAME = "PotionSpot" -- invisible part at the frog (tools/generate_lobby.py); else the restored hut

local PotionShopService = {}

local lastRequest: { [Player]: number } = {}

local function toast(player: Player, text: string, kind: string)
	Remotes.get("Toast"):FireClient(player, text, kind)
end

-- Where the frog stands and how close a player must be.
local function frogSpot(): (Vector3?, number)
	local hut = workspace:FindFirstChild("Lobby")
	hut = hut and hut:FindFirstChild("Upgrades")
	hut = hut and hut:FindFirstChild(Potions.upgradeId)
	hut = hut and hut:FindFirstChild("Restored")
	if not hut then
		return nil, 0
	end
	local spot = hut:FindFirstChild(SPOT_NAME, true)
	if spot and spot:IsA("BasePart") then
		return spot.Position, Potions.distance
	end
	if hut:IsA("Model") then
		local center, size = hut:GetBoundingBox()
		return center.Position, Potions.distance + math.max(size.X, size.Z) / 2
	end
	return nil, 0
end

local function nearFrog(player: Player): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local position, reach = frogSpot()
	if not root or not root:IsA("BasePart") or not position then
		return false
	end
	return (root.Position - position).Magnitude <= reach
end

-- Whether this player may use the frog now (an error toast when not).
function PotionShopService.canUse(player: Player): boolean
	if not DataService.isLoaded(player) then
		toast(player, "Je gegevens worden nog geladen", Kinds.Bad)
		return false
	end
	if not DataService.hasUpgrade(player, Potions.upgradeId) then
		toast(player, `Herstel eerst: {Upgrades.byId[Potions.upgradeId].displayName}`, Kinds.Bad)
		return false
	end
	if not nearFrog(player) then
		toast(player, "Je staat te ver van de kikker", Kinds.Bad)
		return false
	end
	return true
end

-- Cooldown and checks of a request.
local function allowed(player: Player): boolean
	local now = os.clock()
	if now - (lastRequest[player] or -math.huge) < Potions.cooldown then
		return false
	end
	if not PotionShopService.canUse(player) then
		return false
	end
	lastRequest[player] = now
	return true
end

local function onBuy(player: Player, kind: any, size: any, replace: any)
	if typeof(kind) ~= "string" or typeof(size) ~= "string" or not Potions.kinds[kind] or not Potions.sizes[size] or not allowed(player) then
		return
	end
	local err = DataService.buyPotion(player, kind, size, replace == true)
	if err then
		toast(player, err, Kinds.Bad)
		return
	end
	Remotes.get("PotionBought"):FireClient(player, kind)
end

-- "Dranken kopen" on the invisible block at the frog; only visible to players who restored the hut
-- (IslandController shows the restored model), checked again here.
local function addPrompt()
	local spot = workspace:WaitForChild("Lobby"):WaitForChild("Upgrades"):WaitForChild(Potions.upgradeId)
		:WaitForChild("Restored")
		:WaitForChild(SPOT_NAME)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PotionPrompt"
	prompt.ActionText = "Dranken kopen"
	prompt.ObjectText = "Kikker"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = LobbyModels.brewer.promptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = spot
	prompt.Triggered:Connect(function(player: Player)
		if PotionShopService.canUse(player) then
			Remotes.get("OpenPotions"):FireClient(player)
		end
	end)
end

function PotionShopService:Start()
	addPrompt()
end

-- Large potions from the Robux shop: drunk as soon as they are paid.
local function registerShop()
	for _, item in Shop.list do
		local kind = item.potion
		if kind then
			ShopService.register(item.id, {
				canUse = function(player: Player): boolean
					return DataService.canDrink(player, kind)
				end,
				use = function(player: Player)
					DataService.drinkPotion(player, kind)
					toast(player, `{Potions.kinds[kind].displayName} gedronken: {PotionUtil.matchesText(Potions.sizes.Large.matches)}`, Kinds.Good)
				end,
			})
		end
	end
end

function PotionShopService:Init()
	registerShop()
	Remotes.get("BuyPotion").OnServerEvent:Connect(onBuy)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastRequest[player] = nil
	end)
end

return PotionShopService
