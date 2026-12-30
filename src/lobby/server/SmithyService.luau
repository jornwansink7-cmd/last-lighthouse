--!strict
-- The smithy in the lobby (upgrade Smithy): open the chests you earned in Story, buy the chest
-- of your highest cleared stage, and choose the weapons you take into a match.
-- The clients (ChestController, WeaponMenuController) only ask; everything is checked and rolled here.
-- A chest is opened the moment the server rolls it: the animation only shows the result.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ChestUtil = require(ReplicatedStorage.Shared.ChestUtil)
local Chests = require(ReplicatedStorage.Shared.Config.Chests)
local Combat = require(ReplicatedStorage.Shared.Config.Combat)
local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local DataService = require(script.Parent.Common.DataService)

local Kinds = GameState.AnnouncementKinds

local PROMPT_NAME = "ChestPrompt"

local SmithyService = {}

local random = Random.new()
local openedAt: { [Player]: number } = {}

local function toast(player: Player, text: string, kind: string)
	Remotes.get("Toast"):FireClient(player, text, kind)
end

local function canUseSmithy(player: Player): boolean
	if not DataService.isLoaded(player) then
		toast(player, "Je gegevens worden nog geladen", Kinds.Bad)
		return false
	end
	if not DataService.hasUpgrade(player, Chests.upgradeId) then
		toast(player, `Herstel eerst: {Upgrades.byId[Chests.upgradeId].displayName}`, Kinds.Bad)
		return false
	end
	return true
end

local function onBuyChest(player: Player)
	if not canUseSmithy(player) then
		return
	end
	local stage = ChestUtil.stageForSale(DataService.getStoryStageCleared(player))
	if not stage then
		toast(player, "Haal eerst stage 1 in Story", Kinds.Bad)
		return
	end
	local price = Chests.list[stage].price
	local paid, problem = DataService.trySpendCoins(player, price, true) -- a chest is a chance
	if not paid then
		local short = price - DataService.getCoins(player)
		toast(player, if short > 0 then `Je hebt {NumberFormat.short(short)} coins te weinig` else problem or "Dat lukte niet", Kinds.Bad)
		return
	end
	DataService.addChests(player, stage, Difficulty.default, 1)
	toast(player, `{ChestUtil.displayName(stage)} gekocht`, Kinds.Good)
end

local function onOpenChest(player: Player, stage: any, difficultyId: any)
	if typeof(stage) ~= "number" or not Chests.list[stage] or typeof(difficultyId) ~= "string" or not Difficulty.story[difficultyId] then
		return
	end
	if not canUseSmithy(player) then
		return
	end
	local now = os.clock()
	if now - (openedAt[player] or -math.huge) < Chests.openCooldown then
		return
	end
	if not DataService.takeChest(player, stage, difficultyId) then
		return
	end
	openedAt[player] = now

	local weaponId, tierId = ChestUtil.roll(stage, difficultyId, random)
	local previousTier = DataService.getWeaponTier(player, weaponId)
	local result = DataService.grantWeapon(player, weaponId, tierId)
	local refund = 0
	if result == "Duplicate" then
		refund = ChestUtil.refund(stage)
		DataService.addCoins(player, refund)
	end
	Remotes.get("ChestOpened"):FireClient(player, {
		stage = stage,
		difficultyId = difficultyId,
		weaponId = weaponId,
		tier = tierId,
		result = result,
		previousTier = previousTier,
		refund = refund,
	})
end

local function onSetLoadout(player: Player, slot: any, weaponId: any)
	if typeof(slot) ~= "number" or typeof(weaponId) ~= "string" or not canUseSmithy(player) then
		return
	end
	local weapon = Weapons[weaponId]
	if not weapon or not DataService.ownsWeapon(player, weaponId) then
		return
	end
	if slot > DataService.getLoadoutSlots(player) then
		local arsenal = Upgrades.byId[Combat.arsenalUpgradeId]
		toast(player, `Een tweede wapen meenemen kan na: {arsenal.displayName}`, Kinds.Bad)
		return
	end
	if DataService.setLoadout(player, slot, weaponId) then
		toast(player, `{weapon.displayName} gaat mee in slot {slot}`, Kinds.Good)
	end
end

local function addPrompt()
	local spot = workspace:WaitForChild("Lobby"):WaitForChild("Upgrades"):WaitForChild(Chests.upgradeId)
		:WaitForChild("Restored")
		:WaitForChild(Chests.spotPartName)
	-- The smithy only shows (and so the prompt) for players who restored it; IslandController hides the
	-- Restored model for everyone else. The server checks again anyway.
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = PROMPT_NAME
	prompt.ActionText = "Bekijken"
	prompt.ObjectText = Upgrades.byId[Chests.upgradeId].displayName
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Lobby.promptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = spot
	prompt.Triggered:Connect(function(player: Player)
		if canUseSmithy(player) then
			Remotes.get("OpenSmithy"):FireClient(player)
		end
	end)
end

function SmithyService:Init()
	Remotes.get("BuyChest").OnServerEvent:Connect(onBuyChest)
	Remotes.get("OpenChest").OnServerEvent:Connect(onOpenChest)
	Remotes.get("SetLoadout").OnServerEvent:Connect(onSetLoadout)
	Players.PlayerRemoving:Connect(function(player: Player)
		openedAt[player] = nil
	end)
end

function SmithyService:Start()
	addPrompt()
end

return SmithyService
