--!strict
-- Buying upgrades (server-checked) and working out which level counts in this server:
-- per upgrade, the highest level among the players present (co-op rule).
-- The counting level is published on ReplicatedStorage as "UpgradeActive_<id>".

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.DataService)

local Attr = GameState.Attributes
local Phases = GameState.Phases

local UpgradeService = {}

-- Fires () when any effective (server-wide) upgrade level changed.
UpgradeService.Changed = Instance.new("BindableEvent")

local effective: { [string]: number } = {}

local function recompute()
	local changed = false
	for _, id in Upgrades.order do
		local best = 0
		for _, player in Players:GetPlayers() do
			best = math.max(best, DataService.getUpgradeLevel(player, id))
		end
		if effective[id] ~= best then
			effective[id] = best
			ReplicatedStorage:SetAttribute(Upgrades.effectiveAttributePrefix .. id, best)
			changed = true
		end
	end
	if changed then
		UpgradeService.Changed:Fire()
	end
end

-- The level of an upgrade that counts in this server right now.
function UpgradeService.getEffectiveLevel(id: string): number
	return effective[id] or 0
end

local function feedback(player: Player, success: boolean, message: string)
	Remotes.get("UpgradeFeedback"):FireClient(player, success, message)
end

local function onBuy(player: Player, id: any)
	if typeof(id) ~= "string" then
		return
	end
	local upgrade = Upgrades.list[id]
	if not upgrade then
		return
	end
	if ReplicatedStorage:GetAttribute(Attr.Phase) ~= Phases.Day then
		feedback(player, false, "Kopen kan alleen overdag")
		return
	end
	if not DataService.getData(player) then
		feedback(player, false, "Je gegevens worden nog geladen")
		return
	end

	local level = DataService.getUpgradeLevel(player, id)
	if level >= upgrade.maxLevel then
		feedback(player, false, "Al op het hoogste niveau")
		return
	end
	if not DataService.trySpend(player, Upgrades.getCost(id, level)) then
		feedback(player, false, "Niet genoeg doubloons")
		return
	end

	DataService.setUpgradeLevel(player, id, level + 1)
	feedback(player, true, `{upgrade.displayName}: niveau {level + 1}`)
end

function UpgradeService:Init()
	for _, id in Upgrades.order do
		effective[id] = 0
		ReplicatedStorage:SetAttribute(Upgrades.effectiveAttributePrefix .. id, 0)
	end
	DataService.Changed.Event:Connect(recompute)
	Remotes.get("BuyUpgrade").OnServerEvent:Connect(onBuy)
end

return UpgradeService
