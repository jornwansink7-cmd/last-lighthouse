--!strict
-- The crow trader at the Kraaienmarkt (upgrade Config/Reroll.upgradeId): rolls an attachment again
-- for Schroot (Config/Reroll, AttachmentUtil.reroll). Every request is checked here: the upgrade,
-- the distance to the crow, the mode, the price and a short cooldown. DataService does the change;
-- the client only asks and shows the result (remote RerollResult).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Reroll = require(ReplicatedStorage.Shared.Config.Reroll)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local DataService = require(script.Parent.Common.DataService)

local Kinds = GameState.AnnouncementKinds

local SPOT_NAME = "CrowSpot" -- invisible part at the crow (tools/generate_lobby.py); else the restored stall

local RerollService = {}

local random = Random.new()
local lastReroll: { [Player]: number } = {}

local function toast(player: Player, text: string, kind: string)
	Remotes.get("Toast"):FireClient(player, text, kind)
end

-- Where the crow stands and how close a player must be.
local function crowSpot(): (Vector3?, number)
	local stall = workspace:FindFirstChild("Lobby")
	stall = stall and stall:FindFirstChild("Upgrades")
	stall = stall and stall:FindFirstChild(Reroll.upgradeId)
	stall = stall and stall:FindFirstChild("Restored")
	if not stall then
		return nil, 0
	end
	local spot = stall:FindFirstChild(SPOT_NAME, true)
	if spot and spot:IsA("BasePart") then
		return spot.Position, Reroll.distance
	end
	if stall:IsA("Model") then
		local center, size = stall:GetBoundingBox()
		return center.Position, Reroll.distance + math.max(size.X, size.Z) / 2
	end
	return nil, 0
end

local function nearCrow(player: Player): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local position, reach = crowSpot()
	if not root or not root:IsA("BasePart") or not position then
		return false
	end
	return (root.Position - position).Magnitude <= reach
end

-- Whether this player may use the crow now (an error toast when not).
function RerollService.canUse(player: Player): boolean
	if not DataService.isLoaded(player) then
		toast(player, "Je gegevens worden nog geladen", Kinds.Bad)
		return false
	end
	if not DataService.hasUpgrade(player, Reroll.upgradeId) then
		toast(player, `Herstel eerst: {Upgrades.byId[Reroll.upgradeId].displayName}`, Kinds.Bad)
		return false
	end
	if not nearCrow(player) then
		toast(player, "Je staat te ver van de kraai", Kinds.Bad)
		return false
	end
	return true
end

local function onReroll(player: Player, attachmentId: any, mode: any)
	if typeof(attachmentId) ~= "string" or typeof(mode) ~= "string" or not table.find(Reroll.modes, mode :: any) then
		return
	end
	local now = os.clock()
	if now - (lastReroll[player] or -math.huge) < Reroll.cooldown then
		return
	end
	if not RerollService.canUse(player) then
		return
	end
	lastReroll[player] = now
	local old, new = DataService.rerollAttachment(player, attachmentId, mode, random)
	if not old or typeof(new) == "string" then
		toast(player, if typeof(new) == "string" then new else "Dat lukte niet", Kinds.Bad)
		return
	end
	Remotes.get("RerollResult"):FireClient(player, old, new, mode) -- the menu shows the outcome
end

-- "Handelen" on the invisible block at the crow; only visible to players who restored the market
-- (IslandController shows the restored model), checked again here.
local function addPrompt()
	local spot = workspace:WaitForChild("Lobby"):WaitForChild("Upgrades"):WaitForChild(Reroll.upgradeId)
		:WaitForChild("Restored")
		:WaitForChild(SPOT_NAME)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "CrowPrompt"
	prompt.ActionText = "Handelen"
	prompt.ObjectText = "Kraai-handelaar"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Reroll.promptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = spot
	prompt.Triggered:Connect(function(player: Player)
		if RerollService.canUse(player) then
			Remotes.get("OpenCrowMarket"):FireClient(player)
		end
	end)
end

function RerollService:Start()
	addPrompt()
end

function RerollService:Init()
	Remotes.get("RerollAttachment").OnServerEvent:Connect(onReroll)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastReroll[player] = nil
	end)
end

return RerollService
