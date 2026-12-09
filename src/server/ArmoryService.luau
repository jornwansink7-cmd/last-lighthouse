--!strict
-- The weapon rack next to the lighthouse: buying weapons (only during the day) and
-- switching between owned weapons (keys 1-4, any time). Everything is checked here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.DataService)
local CombatService = require(script.Parent.CombatService)

local Attr = GameState.Attributes
local Phases = GameState.Phases
local Kinds = GameState.AnnouncementKinds

local REQUEST_COOLDOWN = 0.2 -- seconds between two requests by one player

local ArmoryService = {}

local lastRequest: { [Player]: number } = {}

local function allowRequest(player: Player): boolean
	local now = os.clock()
	if now - (lastRequest[player] or 0) < REQUEST_COOLDOWN then
		return false
	end
	lastRequest[player] = now
	return true
end

local function toast(player: Player, text: string, kind: string)
	Remotes.get("Toast"):FireClient(player, text, kind)
end

local function equip(player: Player, weaponId: string)
	if DataService.setEquippedWeapon(player, weaponId) then
		CombatService.switchWeapon(player, weaponId)
	end
end

local function onBuy(player: Player, weaponId: any)
	if typeof(weaponId) ~= "string" or not allowRequest(player) then
		return
	end
	local weapon = Weapons[weaponId]
	if not weapon then
		return
	end
	if DataService.ownsWeapon(player, weaponId) then
		equip(player, weaponId)
		return
	end
	if ReplicatedStorage:GetAttribute(Attr.Phase) ~= Phases.Day then
		toast(player, "Wapens koop je alleen overdag", Kinds.Bad)
		return
	end
	if not DataService.trySpend(player, weapon.price) then
		toast(player, `Te weinig doubloons ({weapon.price} nodig)`, Kinds.Bad)
		return
	end
	DataService.addWeapon(player, weaponId)
	equip(player, weaponId)
	toast(player, `{weapon.displayName} gekocht! Toets {weapon.slot}`, Kinds.Good)
end

local function onEquip(player: Player, weaponId: any)
	if typeof(weaponId) ~= "string" or not Weapons[weaponId] or not allowRequest(player) then
		return
	end
	if DataService.ownsWeapon(player, weaponId) then
		equip(player, weaponId)
	end
end

function ArmoryService:Init()
	local rack = workspace:WaitForChild("Map"):WaitForChild("Lighthouse"):WaitForChild("WeaponRack")
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ArmoryPrompt"
	prompt.ActionText = "Bekijken"
	prompt.ObjectText = "Wapenrek"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = rack

	Remotes.get("BuyWeapon").OnServerEvent:Connect(onBuy)
	Remotes.get("EquipWeapon").OnServerEvent:Connect(onEquip)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastRequest[player] = nil
	end)
end

return ArmoryService
