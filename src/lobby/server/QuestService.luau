--!strict
-- The notice board on the square (upgrade Quests.upgradeId): draws three assignments every day, pays
-- out finished ones in Schroot and swaps one a day. Every request is checked here: the upgrade, the
-- distance to the board and a short cooldown. The rules are in shared/QuestUtil, saving in DataService.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Quests = require(ReplicatedStorage.Shared.Config.Quests)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local DataService = require(script.Parent.Common.DataService)

local Kinds = GameState.AnnouncementKinds

local BOARD_NAME = "QuestBoard" -- invisible block in Lobby.Island (tools/generate_lobby.py)

local QuestService = {}

local random = Random.new()
local lastRequest: { [Player]: number } = {}
local board: BasePart

local function toast(player: Player, text: string, kind: string)
	Remotes.get("Toast"):FireClient(player, text, kind)
end

-- New assignments when a day has started (or the board was just restored).
local function refresh(player: Player)
	if not DataService.isLoaded(player) or not DataService.hasUpgrade(player, Quests.upgradeId) then
		return
	end
	local isNew, paid = DataService.refreshQuests(player, random)
	if paid > 0 then
		toast(player, `Opdrachten van gisteren uitbetaald: +{paid} Schroot`, Kinds.Good)
	end
	if isNew then
		toast(player, "Er hangen nieuwe opdrachten op het prikbord", Kinds.Info)
	end
end

local function canUse(player: Player): boolean
	if not DataService.isLoaded(player) then
		toast(player, "Je gegevens worden nog geladen", Kinds.Bad)
		return false
	end
	if not DataService.hasUpgrade(player, Quests.upgradeId) then
		toast(player, `Herstel eerst: {Upgrades.byId[Quests.upgradeId].displayName}`, Kinds.Bad)
		return false
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") or (root.Position - board.Position).Magnitude > Quests.distance then
		toast(player, "Je staat te ver van het prikbord", Kinds.Bad)
		return false
	end
	return true
end

-- A valid place in the list, not too fast after the last request, at the board.
local function allowed(player: Player, index: any): boolean
	if typeof(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > #Quests.tierOrder then
		return false
	end
	local now = os.clock()
	if now - (lastRequest[player] or -math.huge) < Quests.cooldown or not canUse(player) then
		return false
	end
	lastRequest[player] = now
	return true
end

local function onClaim(player: Player, index: any)
	if not allowed(player, index) then
		return
	end
	local scrap = DataService.claimQuest(player, index)
	if scrap then
		toast(player, `Opdracht ingeleverd: +{scrap} Schroot`, Kinds.Good)
	else
		toast(player, "Deze opdracht is nog niet klaar", Kinds.Bad)
	end
end

local function onSwap(player: Player, index: any)
	if not allowed(player, index) then
		return
	end
	local problem = DataService.swapQuest(player, index, random)
	if problem then
		toast(player, problem, Kinds.Bad)
	end
end

function QuestService:Init()
	Remotes.get("ClaimQuest").OnServerEvent:Connect(onClaim)
	Remotes.get("SwapQuest").OnServerEvent:Connect(onSwap)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastRequest[player] = nil
	end)
end

function QuestService:Start()
	board = workspace:WaitForChild("Lobby"):WaitForChild("Island"):WaitForChild(BOARD_NAME) :: BasePart
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "QuestPrompt"
	prompt.ActionText = "Opdrachten bekijken"
	prompt.ObjectText = "Prikbord"
	prompt.MaxActivationDistance = Quests.promptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = board
	prompt.Triggered:Connect(function(player: Player)
		if canUse(player) then
			refresh(player)
			Remotes.get("OpenQuests"):FireClient(player)
		end
	end)

	-- Also right after the upgrade is bought, and at midnight for whoever is on the island.
	DataService.Changed.Event:Connect(refresh)
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				refresh(player)
			end
			task.wait(Quests.checkInterval)
		end
	end)
end

return QuestService
