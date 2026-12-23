--!strict
-- The wizard in the tower on the cliff (upgrade Config/Enchantments.upgradeId): enchants an attachment
-- for Schroot (a random kind and level in an empty place) or empties a place (Schroot too). Every
-- request is checked here: the upgrade, the distance to the wizard, the price and a short cooldown.
-- DataService does the change; the client only asks and shows the result (remote EnchantResult).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EnchantUtil = require(ReplicatedStorage.Shared.EnchantUtil)
local Enchantments = require(ReplicatedStorage.Shared.Config.Enchantments)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local DataService = require(script.Parent.Common.DataService)

local Kinds = GameState.AnnouncementKinds

local SPOT_NAME = "WizardSpot" -- invisible part at the wizard (tools/generate_lobby.py); else the restored tower

local WizardService = {}

local random = Random.new()
local lastRequest: { [Player]: number } = {}

local function toast(player: Player, text: string, kind: string)
	Remotes.get("Toast"):FireClient(player, text, kind)
end

-- Where the wizard stands and how close a player must be.
local function wizardSpot(): (Vector3?, number)
	local tower = workspace:FindFirstChild("Lobby")
	tower = tower and tower:FindFirstChild("Upgrades")
	tower = tower and tower:FindFirstChild(Enchantments.upgradeId)
	tower = tower and tower:FindFirstChild("Restored")
	if not tower then
		return nil, 0
	end
	local spot = tower:FindFirstChild(SPOT_NAME, true)
	if spot and spot:IsA("BasePart") then
		return spot.Position, Enchantments.distance
	end
	if tower:IsA("Model") then
		local center, size = tower:GetBoundingBox()
		return center.Position, Enchantments.distance + math.max(size.X, size.Z) / 2
	end
	return nil, 0
end

local function nearWizard(player: Player): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local position, reach = wizardSpot()
	if not root or not root:IsA("BasePart") or not position then
		return false
	end
	return (root.Position - position).Magnitude <= reach
end

-- Whether this player may use the wizard now (an error toast when not).
function WizardService.canUse(player: Player): boolean
	if not DataService.isLoaded(player) then
		toast(player, "Je gegevens worden nog geladen", Kinds.Bad)
		return false
	end
	if not DataService.hasUpgrade(player, Enchantments.upgradeId) then
		toast(player, `Herstel eerst: {Upgrades.byId[Enchantments.upgradeId].displayName}`, Kinds.Bad)
		return false
	end
	if not nearWizard(player) then
		toast(player, "Je staat te ver van de tovenaar", Kinds.Bad)
		return false
	end
	return true
end

-- Cooldown and checks shared by both requests.
local function allowed(player: Player): boolean
	local now = os.clock()
	if now - (lastRequest[player] or -math.huge) < Enchantments.cooldown then
		return false
	end
	if not WizardService.canUse(player) then
		return false
	end
	lastRequest[player] = now
	return true
end

local function onEnchant(player: Player, attachmentId: any)
	if typeof(attachmentId) ~= "string" or not allowed(player) then
		return
	end
	local enchant, result = DataService.enchantAttachment(player, attachmentId, random)
	if not enchant or typeof(result) == "string" then
		toast(player, if typeof(result) == "string" then result else "Dat lukte niet", Kinds.Bad)
		return
	end
	Remotes.get("EnchantResult"):FireClient(player, result, enchant, false)
end

local function onRemove(player: Player, attachmentId: any, index: any)
	if typeof(attachmentId) ~= "string" or typeof(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > 2 then
		return
	end
	if not allowed(player) then
		return
	end
	local removed, err = DataService.removeEnchant(player, attachmentId, index)
	if not removed then
		toast(player, err or "Dat lukte niet", Kinds.Bad)
		return
	end
	toast(player, `{EnchantUtil.name(removed)} is weg`, Kinds.Good)
	Remotes.get("EnchantResult"):FireClient(player, nil, removed, true)
end

-- "Betoveren" on the invisible block at the wizard; only visible to players who restored the tower
-- (IslandController shows the restored model), checked again here.
local function addPrompt()
	local spot = workspace:WaitForChild("Lobby"):WaitForChild("Upgrades"):WaitForChild(Enchantments.upgradeId)
		:WaitForChild("Restored")
		:WaitForChild(SPOT_NAME)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "WizardPrompt"
	prompt.ActionText = "Betoveren"
	prompt.ObjectText = "Tovenaar"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Enchantments.promptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = spot
	prompt.Triggered:Connect(function(player: Player)
		if WizardService.canUse(player) then
			Remotes.get("OpenWizard"):FireClient(player)
		end
	end)
end

function WizardService:Start()
	addPrompt()
end

function WizardService:Init()
	Remotes.get("EnchantAttachment").OnServerEvent:Connect(onEnchant)
	Remotes.get("RemoveEnchant").OnServerEvent:Connect(onRemove)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastRequest[player] = nil
	end)
end

return WizardService
