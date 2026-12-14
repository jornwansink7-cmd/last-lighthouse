--!strict
-- The weapon shop in the lobby: opens at the weapon rack once upgrade WeaponShop is restored.
-- Choosing the loadout is checked here; the client (ShopController) only asks: the weapon must be
-- owned and the slot must exist (slot 2 needs upgrade Arsenal). Weapons come out of chests.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Combat = require(ReplicatedStorage.Shared.Config.Combat)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local DataService = require(script.Parent.Common.DataService)

local Kinds = GameState.AnnouncementKinds

local SHOP_UPGRADE_ID = "WeaponShop"
local PROMPT_NAME = "ShopPrompt"

local WeaponShopService = {}

local function toast(player: Player, text: string, kind: string)
	Remotes.get("Toast"):FireClient(player, text, kind)
end

local function canUseShop(player: Player): boolean
	if not DataService.isLoaded(player) then
		toast(player, "Je gegevens worden nog geladen", Kinds.Bad)
		return false
	end
	if not DataService.hasUpgrade(player, SHOP_UPGRADE_ID) then
		toast(player, `Herstel eerst: {Upgrades.byId[SHOP_UPGRADE_ID].displayName}`, Kinds.Bad)
		return false
	end
	return true
end

local function onSetLoadout(player: Player, slot: any, weaponId: any)
	if typeof(slot) ~= "number" or typeof(weaponId) ~= "string" or not canUseShop(player) then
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
	local rack = workspace:WaitForChild("Lobby"):WaitForChild("Upgrades"):WaitForChild(SHOP_UPGRADE_ID)
		:WaitForChild("Restored")
		:WaitForChild("WeaponRack")
	if not rack:IsA("BasePart") then
		warn("[WeaponShopService] Workspace.Lobby.Upgrades.WeaponShop.Restored.WeaponRack is not a part")
		return
	end
	-- The rack is only visible (and so the prompt only shows) for players who restored the shop;
	-- IslandController hides the Restored model for everyone else. The server checks again anyway.
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = PROMPT_NAME
	prompt.ActionText = "Bekijken"
	prompt.ObjectText = "Wapenwinkel"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Lobby.promptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = rack
	prompt.Triggered:Connect(function(player: Player)
		if canUseShop(player) then
			Remotes.get("OpenShop"):FireClient(player)
		end
	end)
end

function WeaponShopService:Init()
	Remotes.get("SetLoadout").OnServerEvent:Connect(onSetLoadout)
end

function WeaponShopService:Start()
	addPrompt()
end

return WeaponShopService
