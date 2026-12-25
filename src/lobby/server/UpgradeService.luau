--!strict
-- Lobby upgrades: buying happens in the menu of the ghost fisherman by the lighthouse (remote "BuyUpgrade").
-- Upgrades go in order (Config/Upgrades.list). The server checks the order, the price and that you
-- stand near him; the client only shows the menu and swaps the Broken/Restored models.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameState = require(ReplicatedStorage.Shared.GameState)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local DataService = require(script.Parent.Common.DataService)

local Kinds = GameState.AnnouncementKinds

local ALLOWED_EXTRA_DISTANCE = 4 -- studs on top of the menu distance (lag)
local MIN_INTERVAL = 0.5 -- seconds between two requests of one player

local UpgradeService = {}

local lastRequest: { [Player]: number } = {}

local function toast(player: Player, text: string, kind: string)
	Remotes.get("Toast"):FireClient(player, text, kind)
end

local function nearFisher(player: Player): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	local config = LobbyModels.fisher
	local offset = root.Position - config.position
	return Vector3.new(offset.X, 0, offset.Z).Magnitude <= config.menuDistance + ALLOWED_EXTRA_DISTANCE
end

local function tryBuy(player: Player, index: number)
	local upgrade = Upgrades.list[index]
	if not DataService.isLoaded(player) then
		toast(player, "Je gegevens worden nog geladen", Kinds.Bad)
		return
	end
	local bought = DataService.getUpgradesBought(player)
	if index <= bought then
		toast(player, `{upgrade.displayName} is al hersteld`, Kinds.Info)
		return
	end
	if index ~= bought + 1 then
		toast(player, `Herstel eerst: {Upgrades.list[bought + 1].displayName}`, Kinds.Bad)
		return
	end
	if not nearFisher(player) then
		toast(player, "Ga terug naar de visser", Kinds.Bad)
		return
	end
	if not DataService.trySpendCoins(player, upgrade.price) then
		toast(player, `Niet genoeg coins: je hebt er {NumberFormat.short(upgrade.price)} nodig`, Kinds.Bad)
		return
	end
	DataService.addNextUpgrade(player)
	toast(player, `Hersteld: {upgrade.displayName}!`, Kinds.Good)
end

function UpgradeService:Init()
	Remotes.get("BuyUpgrade").OnServerEvent:Connect(function(player: Player, index: unknown)
		if typeof(index) ~= "number" or index ~= math.floor(index) or not Upgrades.list[index] then
			return
		end
		local now = os.clock()
		if now - (lastRequest[player] or 0) < MIN_INTERVAL then
			return
		end
		lastRequest[player] = now
		tryBuy(player, index)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastRequest[player] = nil
	end)
end

return UpgradeService
