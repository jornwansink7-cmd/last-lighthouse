--!strict
-- The finds corner on the square: puts the prompt on its cabinet and opens the menu. Looking at it
-- counts as seen (DataService.seeFinds), so the "!" of lobby/client/FindsCornerController goes away.
-- What is in the cabinet follows from the stages cleared: there is nothing to ask for here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Finds = require(ReplicatedStorage.Shared.Config.Finds)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.Common.DataService)

local BLOCK_NAME = "FindsCabinet" -- invisible block in Lobby.Island (tools/generate_lobby.py)

local FindsService = {}

function FindsService:Start()
	local block = workspace:WaitForChild("Lobby"):WaitForChild("Island"):WaitForChild(BLOCK_NAME) :: BasePart
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "FindsPrompt"
	prompt.ActionText = "Vondsten bekijken"
	prompt.ObjectText = "Vondstenkast"
	prompt.MaxActivationDistance = Finds.promptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = block
	prompt.Triggered:Connect(function(player: Player)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") or (root.Position - block.Position).Magnitude > Finds.distance then
			return
		end
		Remotes.get("OpenFinds"):FireClient(player)
		DataService.seeFinds(player)
	end)
end

return FindsService
