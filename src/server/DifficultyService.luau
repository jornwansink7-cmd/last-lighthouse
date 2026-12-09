--!strict
-- The difficulty mode (Kalm / Storm / Orkaan) for this server.
-- Players pick it at the board next to the lighthouse, only on day 1 before the first night.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Attr = GameState.Attributes
local Phases = GameState.Phases
local Kinds = GameState.AnnouncementKinds

local CHANGE_COOLDOWN = 0.5 -- seconds between two changes by one player

local DifficultyService = {}

local current = Difficulty.default
local lastChange: { [Player]: number } = {}

function DifficultyService.getId(): string
	return current
end

function DifficultyService.get(): Difficulty.DifficultyConfig
	return Difficulty.list[current]
end

local function canChange(): boolean
	return ReplicatedStorage:GetAttribute(Attr.Phase) == Phases.Day and ReplicatedStorage:GetAttribute(Attr.Night) == 1
end

function DifficultyService:Init()
	ReplicatedStorage:SetAttribute(Attr.Difficulty, current)

	-- The board next to the door: clients open the difficulty menu when this prompt triggers.
	local board = workspace:WaitForChild("Map"):WaitForChild("Lighthouse"):WaitForChild("DifficultyBoard")
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "DifficultyPrompt"
	prompt.ActionText = "Stand kiezen"
	prompt.ObjectText = "Weerbord"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = board

	Remotes.get("SetDifficulty").OnServerEvent:Connect(function(player: Player, id: any)
		if typeof(id) ~= "string" or not Difficulty.list[id] then
			return
		end
		local now = os.clock()
		if now - (lastChange[player] or 0) < CHANGE_COOLDOWN then
			return
		end
		lastChange[player] = now

		if not canChange() then
			Remotes.get("Toast"):FireClient(player, "De stand kies je alleen op Dag 1", Kinds.Bad)
			return
		end
		if id == current then
			return
		end
		current = id
		ReplicatedStorage:SetAttribute(Attr.Difficulty, current)
		Remotes.get("Announcement"):FireAllClients(`Stand: {Difficulty.list[id].displayName}`, Kinds.Info)
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		lastChange[player] = nil
	end)
end

return DifficultyService
