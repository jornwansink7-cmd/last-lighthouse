--!strict
-- The Schrootexpeditie at the sailboat by the boathouse (after upgrade Boathouse): the prompt
-- "Op expeditie" opens the area menu (ExpeditionMenuController). "Vertrekken" asks to sail to an
-- area on a difficulty; it is checked here for every party member (shared/ExpeditionProgress; PartyService: everyone
-- near the boat) and then the party is teleported together to a reserved expedition server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local Expeditions = require(ReplicatedStorage.Shared.Config.Expeditions)
local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local Places = require(ReplicatedStorage.Shared.Config.Places)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ExpeditionProgress = require(ReplicatedStorage.Shared.ExpeditionProgress)
local DataService = require(script.Parent.Common.DataService)
local PartyService = require(script.Parent.PartyService)

local Kinds = GameState.AnnouncementKinds

local ExpeditionMenuService = {}

local lastSail: { [Player]: number } = {}

local function toast(player: Player, text: string, kind: string)
	Remotes.get("Toast"):FireClient(player, text, kind)
end

local function onStart(player: Player, areaId: any, difficultyId: any)
	if typeof(areaId) ~= "string" or not Expeditions.index(areaId) then
		return
	end
	if typeof(difficultyId) ~= "string" or not Difficulty.expedition[difficultyId] then
		return
	end
	if not DataService.isLoaded(player) then
		toast(player, "Je gegevens worden nog geladen", Kinds.Bad)
		return
	end
	local now = os.clock()
	if now - (lastSail[player] or -math.huge) < Lobby.sailCooldown then
		return
	end
	lastSail[player] = now
	local area = Expeditions.list[Expeditions.index(areaId) :: number]
	local data: Places.ExpeditionTeleportData = { areaId = areaId, difficultyId = difficultyId }
	PartyService.sail(player, Places.expeditionPlaceId, data, function(member: Player): string?
		return ExpeditionProgress.difficultyLock(
			areaId,
			difficultyId,
			DataService.getExpeditionCleared(member),
			DataService.getExpeditionModes(member),
			DataService.getUpgradesBought(member)
		)
	end, area.displayName)
end

local function addPrompt()
	local deck = workspace:WaitForChild("Lobby"):WaitForChild("Upgrades"):WaitForChild(Expeditions.upgradeId)
		:WaitForChild("Restored")
		:WaitForChild(Expeditions.boatPartName)
	if not deck:IsA("BasePart") then
		warn(`[ExpeditionMenuService] Lobby.Upgrades.{Expeditions.upgradeId}.Restored.{Expeditions.boatPartName} is not a part`)
		return
	end
	-- The boat only shows (with its prompt) once the boathouse is restored; checked again anyway.
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ExpeditionPrompt"
	prompt.ActionText = "Op expeditie"
	prompt.ObjectText = "Zeilboot"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Lobby.boatPromptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = deck
	prompt.Triggered:Connect(function(player: Player)
		if not DataService.isLoaded(player) then
			return
		end
		if not DataService.hasUpgrade(player, Expeditions.upgradeId) then
			toast(player, "Herstel eerst het botenhuis", Kinds.Bad)
			return
		end
		if PartyService.open(player, deck) then
			Remotes.get("OpenExpeditionMenu"):FireClient(player)
		end
	end)
end

function ExpeditionMenuService:Init()
	Remotes.get("StartExpedition").OnServerEvent:Connect(onStart)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastSail[player] = nil
	end)
end

function ExpeditionMenuService:Start()
	addPrompt()
end

return ExpeditionMenuService
