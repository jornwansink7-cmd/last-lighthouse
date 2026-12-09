--!strict
-- Lobby upgrades: puts a "Herstellen" prompt on every board and handles buying.
-- Upgrades go in order (Config/Upgrades.list). The server checks the order and the price;
-- the client only shows which board is next and swaps the Broken/Restored models.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local DataService = require(script.Parent.Common.DataService)

local Kinds = GameState.AnnouncementKinds

local PROMPT_NAME = "RestorePrompt"

local UpgradeService = {}

local function toast(player: Player, text: string, kind: string)
	Remotes.get("Toast"):FireClient(player, text, kind)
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
	if not DataService.trySpendCoins(player, upgrade.price) then
		toast(player, `Niet genoeg coins: je hebt er {upgrade.price} nodig`, Kinds.Bad)
		return
	end
	DataService.addNextUpgrade(player)
	toast(player, `Hersteld: {upgrade.displayName}!`, Kinds.Good)
end

function UpgradeService:Init()
	local folder = workspace:WaitForChild("Lobby"):WaitForChild("Upgrades")
	for index, upgrade in Upgrades.list do
		local spot = folder:FindFirstChild(upgrade.id)
		local board = spot and spot:FindFirstChild("Board")
		local sign = board and board:FindFirstChild("Sign")
		if not sign or not sign:IsA("BasePart") then
			warn(`[UpgradeService] no board for upgrade "{upgrade.id}" in Workspace.Lobby.Upgrades`)
			continue
		end
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = PROMPT_NAME
		prompt.ActionText = "Herstellen"
		prompt.ObjectText = `{upgrade.displayName} · {upgrade.price} coins`
		prompt.HoldDuration = Lobby.promptHoldTime
		prompt.MaxActivationDistance = Lobby.promptDistance
		prompt.RequiresLineOfSight = false
		prompt.Parent = sign
		prompt.Triggered:Connect(function(player: Player)
			tryBuy(player, index)
		end)
	end
end

return UpgradeService
