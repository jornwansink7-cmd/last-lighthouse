--!strict
-- The story menu at the old rowboat (lobby, from the start): the prompt "Uitvaren" opens the
-- stage menu (StoryMenuController). "Vertrekken" asks to sail to a story stage; it is checked
-- here for every party member (shared/StoryProgress: previous stage cleared, upgrade, map built, difficulty open;
-- PartyService: everyone near the boat) and then the party is teleported together to a reserved
-- Story server with the stage and difficulty as teleport data.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local Places = require(ReplicatedStorage.Shared.Config.Places)
local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local StoryProgress = require(ReplicatedStorage.Shared.StoryProgress)
local DataService = require(script.Parent.Common.DataService)
local PartyService = require(script.Parent.PartyService)

local Kinds = GameState.AnnouncementKinds

local StoryMenuService = {}

local lastSail: { [Player]: number } = {}

local function toast(player: Player, text: string, kind: string)
	Remotes.get("Toast"):FireClient(player, text, kind)
end

local function onStartStory(player: Player, stage: any, difficultyId: any)
	if typeof(stage) ~= "number" or stage % 1 ~= 0 or not StoryStages.list[stage] then
		return
	end
	if typeof(difficultyId) ~= "string" or not Difficulty.story[difficultyId] then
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
	local data: Places.StoryTeleportData = { stage = stage, difficultyId = difficultyId }
	PartyService.sail(player, Places.storyPlaceId, data, function(member: Player): string?
		local reason = StoryProgress.difficultyLock(
			stage,
			difficultyId,
			DataService.getStoryStageCleared(member),
			DataService.getStoryModes(member),
			DataService.getUpgradesBought(member)
		)
		return if reason then `stage {stage}: {reason}` else nil
	end, StoryStages.list[stage].displayName)
end

local function addPrompt()
	local rowboat = workspace:WaitForChild("Lobby"):WaitForChild("Island"):WaitForChild(Lobby.rowboatPartName)
	if not rowboat:IsA("BasePart") then
		warn(`[StoryMenuService] Lobby.Island.{Lobby.rowboatPartName} is not a part`)
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "StoryPrompt"
	prompt.ActionText = "Uitvaren"
	prompt.ObjectText = "Vissersboot"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Lobby.rowboatPromptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = rowboat
	prompt.Triggered:Connect(function(player: Player)
		if DataService.isLoaded(player) and PartyService.open(player, rowboat) then
			Remotes.get("OpenStoryMenu"):FireClient(player)
		end
	end)
end

function StoryMenuService:Init()
	Remotes.get("StartStory").OnServerEvent:Connect(onStartStory)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastSail[player] = nil
	end)
end

function StoryMenuService:Start()
	addPrompt()
end

return StoryMenuService
