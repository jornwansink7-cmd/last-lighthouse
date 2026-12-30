--!strict
-- The lucky wheel beside the lane to the square: a free spin every day, open once the player has done
-- all the steps of the guide for new players (shared/GuideUtil). Every request is checked here: the distance, a cooldown and whether a spin is waiting. The server
-- draws the prize and gives it at once; the menu only plays the wheel. Rules in shared/WheelUtil,
-- saving in DataService.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Guide = require(ReplicatedStorage.Shared.Config.Guide)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Wheel = require(ReplicatedStorage.Shared.Config.Wheel)
local DataService = require(script.Parent.Common.DataService)

local Kinds = GameState.AnnouncementKinds

local BLOCK_NAME = "LuckyWheel" -- invisible block in Lobby.Island (tools/generate_lobby.py)

local WheelService = {}

local random = Random.new()
local lastSpin: { [Player]: number } = {}
local block: BasePart

local function toast(player: Player, text: string)
	Remotes.get("Toast"):FireClient(player, text, Kinds.Bad)
end

local function canUse(player: Player): boolean
	if not DataService.isLoaded(player) then
		toast(player, "Je gegevens worden nog geladen")
		return false
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") or (root.Position - block.Position).Magnitude > Wheel.distance then
		toast(player, "Je staat te ver van het rad")
		return false
	end
	local step = DataService.unfinishedGuideStep(player)
	if step then
		local text = string.gsub(Guide.wheelClosedText, "{(%w+)}", { step = tostring(Guide.steps[step].number), count = tostring(Guide.stepCount) })
		toast(player, text)
		DataService.resumeGuide(player)
		return false
	end
	return true
end

local function onSpin(player: Player)
	local now = os.clock()
	if now - (lastSpin[player] or -math.huge) < Wheel.cooldown or not canUse(player) then
		return
	end
	local result = DataService.spinWheel(player, random)
	if result then
		lastSpin[player] = now
		Remotes.get("WheelResult"):FireClient(player, result)
	else
		toast(player, "Je hebt vandaag al gedraaid")
	end
end

function WheelService:Init()
	Remotes.get("SpinWheel").OnServerEvent:Connect(onSpin)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastSpin[player] = nil
	end)
end

function WheelService:Start()
	block = workspace:WaitForChild("Lobby"):WaitForChild("Island"):WaitForChild(BLOCK_NAME) :: BasePart
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "WheelPrompt"
	prompt.ActionText = "Draaien"
	prompt.ObjectText = "Geluksrad"
	prompt.MaxActivationDistance = Wheel.promptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = block
	prompt.Triggered:Connect(function(player: Player)
		if canUse(player) then
			Remotes.get("OpenWheel"):FireClient(player)
		end
	end)
end

return WheelService
