--!strict
-- The location menu at the harbour (lobby): a prompt "Uitvaren" at the motorboat once upgrade
-- Harbor is restored opens the menu (LocationMenuController). "Vertrekken" asks to sail to a Defense
-- location, on a difficulty and a level; it is checked here against the saved progress (shared/DefenseProgress)
-- for every party member (PartyService: everyone near the boat) and then the party is teleported
-- together to a reserved Defense server with that choice as teleport data.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DefenseLevels = require(ReplicatedStorage.Shared.Config.DefenseLevels)
local DefenseLocations = require(ReplicatedStorage.Shared.Config.DefenseLocations)
local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local Places = require(ReplicatedStorage.Shared.Config.Places)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local DefenseProgress = require(ReplicatedStorage.Shared.DefenseProgress)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.Common.DataService)
local PartyService = require(script.Parent.PartyService)

local Kinds = GameState.AnnouncementKinds

local LocationMenuService = {}

local lastSail: { [Player]: number } = {}

local function toast(player: Player, text: string, kind: string)
	Remotes.get("Toast"):FireClient(player, text, kind)
end

local function canUseHarbor(player: Player): boolean
	if not DataService.isLoaded(player) then
		toast(player, "Je gegevens worden nog geladen", Kinds.Bad)
		return false
	end
	if not DataService.hasUpgrade(player, Lobby.harborUpgradeId) then
		toast(player, `Herstel eerst: {Upgrades.byId[Lobby.harborUpgradeId].displayName}`, Kinds.Bad)
		return false
	end
	return true
end

local function onStartDefense(player: Player, locationId: any, difficultyId: any, level: any)
	if typeof(locationId) ~= "string" or typeof(difficultyId) ~= "string" or typeof(level) ~= "number" or not canUseHarbor(player) then
		return
	end
	local location = DefenseLocations.byId[locationId]
	local difficulty = Difficulty.list[difficultyId]
	if not location or not difficulty or not DefenseLevels.list[level] then
		return
	end
	local now = os.clock()
	if now - (lastSail[player] or -math.huge) < Lobby.sailCooldown then
		return
	end
	lastSail[player] = now
	local data: Places.DefenseTeleportData = { locationId = locationId, difficultyId = difficultyId, level = level }
	local where = if difficultyId == Difficulty.endless then location.displayName else `{location.displayName} level {level}`
	PartyService.sail(player, Places.defensePlaceId, data, function(member: Player): string?
		return if DefenseProgress.isLevelUnlocked(DataService.getDefenseLevels(member), locationId, difficultyId, level)
			then nil
			else `{where} op {difficulty.displayName} is nog dicht`
	end, `{where} ({difficulty.displayName})`)
end

local function addPrompt()
	local boat = workspace:WaitForChild("Lobby"):WaitForChild("Upgrades"):WaitForChild(Lobby.harborUpgradeId)
		:WaitForChild("Restored")
		:WaitForChild(Lobby.boatPartName)
	if not boat:IsA("BasePart") then
		warn(`[LocationMenuService] Lobby.Upgrades.{Lobby.harborUpgradeId}.Restored.{Lobby.boatPartName} is not a part`)
		return
	end
	-- The boat is only visible (so the prompt only shows) after the Harbor is restored; the server
	-- checks again anyway.
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "SailPrompt"
	prompt.ActionText = "Uitvaren"
	prompt.ObjectText = "Motorboot"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Lobby.boatPromptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = boat
	prompt.Triggered:Connect(function(player: Player)
		if canUseHarbor(player) and PartyService.open(player, boat) then
			Remotes.get("OpenLocationMenu"):FireClient(player)
		end
	end)
end

function LocationMenuService:Init()
	Remotes.get("StartDefense").OnServerEvent:Connect(onStartDefense)
	game:GetService("Players").PlayerRemoving:Connect(function(player: Player)
		lastSail[player] = nil
	end)
end

function LocationMenuService:Start()
	addPrompt()
end

return LocationMenuService
