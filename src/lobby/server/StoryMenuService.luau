--!strict
-- The story menu at the old rowboat (lobby, from the start): the prompt "Uitvaren" opens the
-- stage menu (StoryMenuController). "Vertrekken" asks to sail to a story stage; it is checked
-- here (shared/StoryProgress: previous stage cleared, upgrade, map built) and then the player is
-- teleported alone to the Story place with the stage as teleport data. Parties follow in phase 10.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local Places = require(ReplicatedStorage.Shared.Config.Places)
local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local StoryProgress = require(ReplicatedStorage.Shared.StoryProgress)
local DataService = require(script.Parent.Common.DataService)
local TeleportUtil = require(script.Parent.Common.TeleportUtil)

local Kinds = GameState.AnnouncementKinds

local StoryMenuService = {}

local lastSail: { [Player]: number } = {}

local function toast(player: Player, text: string, kind: string)
	Remotes.get("Toast"):FireClient(player, text, kind)
end

local function onStartStory(player: Player, stage: any)
	if typeof(stage) ~= "number" or stage % 1 ~= 0 or not StoryStages.list[stage] then
		return
	end
	if not DataService.isLoaded(player) then
		toast(player, "Je gegevens worden nog geladen", Kinds.Bad)
		return
	end
	local reason = StoryProgress.lockReason(stage, DataService.getStoryStageCleared(player), DataService.getUpgradesBought(player))
	if reason then
		toast(player, `Stage {stage}: {reason}`, Kinds.Bad)
		return
	end
	local now = os.clock()
	if now - (lastSail[player] or -math.huge) < Lobby.sailCooldown then
		return
	end
	lastSail[player] = now
	local data: Places.StoryTeleportData = { stage = stage }
	if TeleportUtil.teleport({ player }, Places.storyPlaceId, data) then
		toast(player, `Op weg naar {StoryStages.list[stage].displayName}...`, Kinds.Info)
	end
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
	prompt.ObjectText = "Roeiboot"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Lobby.promptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = rowboat
	prompt.Triggered:Connect(function(player: Player)
		if DataService.isLoaded(player) then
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
