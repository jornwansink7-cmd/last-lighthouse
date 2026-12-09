--!strict
-- Saves and loads player data with ProfileStore (session-locked DataStore).
-- Owns doubloons and upgrade levels; publishes them as Player attributes so the
-- client can show them. Other services change data only through this module.
-- Without DataStore access (unpublished place in Studio) ProfileStore uses a mock
-- store: everything works, but nothing is kept after you stop the game.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local GameState = require(ReplicatedStorage.Shared.GameState)
local ProfileStore = require(script.Parent.Packages.ProfileStore)

local PlayerAttr = GameState.PlayerAttributes

local STORE_NAME = "PlayerData_v1"

export type PlayerData = {
	Doubloons: number,
	Upgrades: { [string]: number },
	Inventory: { any }, -- filled in Phase 6
}

local function makeTemplate(): PlayerData
	local levels: { [string]: number } = {}
	for _, id in Upgrades.order do
		levels[id] = 0
	end
	return {
		Doubloons = Economy.startingDoubloons,
		Upgrades = levels,
		Inventory = {},
	}
end

local DataService = {}

-- Fires (player) whenever a player's data is loaded, changed or unloaded.
DataService.Changed = Instance.new("BindableEvent")

local store: any = ProfileStore.New(STORE_NAME, makeTemplate())
local profiles: { [Player]: any } = {}

local function publish(player: Player, data: PlayerData)
	player:SetAttribute(PlayerAttr.Doubloons, data.Doubloons)
	for _, id in Upgrades.order do
		player:SetAttribute(Upgrades.playerAttributePrefix .. id, data.Upgrades[id] or 0)
	end
end

local function onPlayerAdded(player: Player)
	local profile = store:StartSessionAsync(`Player_{player.UserId}`, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})
	if profile == nil then
		if player.Parent == Players then
			player:Kick("Je gegevens konden niet geladen worden. Probeer het later opnieuw.")
		end
		return
	end

	profile:AddUserId(player.UserId) -- GDPR compliance
	profile:Reconcile() -- fill in fields added to the template later

	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		DataService.Changed:Fire(player)
		if player.Parent == Players then
			player:Kick("Je gegevens zijn in een andere server geopend. Join opnieuw.")
		end
	end)

	if player.Parent ~= Players then
		profile:EndSession() -- left while loading
		return
	end

	profiles[player] = profile
	publish(player, profile.Data)
	player:SetAttribute(PlayerAttr.DataLoaded, true)
	DataService.Changed:Fire(player)
end

-- The player's data, or nil while it is not loaded.
function DataService.getData(player: Player): PlayerData?
	local profile = profiles[player]
	return if profile then profile.Data else nil
end

function DataService.addDoubloons(player: Player, amount: number)
	local data = DataService.getData(player)
	if not data or amount <= 0 then
		return
	end
	data.Doubloons += amount
	publish(player, data)
end

-- Removes doubloons if the player has enough. Returns whether it succeeded.
function DataService.trySpend(player: Player, amount: number): boolean
	local data = DataService.getData(player)
	if not data or amount < 0 or data.Doubloons < amount then
		return false
	end
	data.Doubloons -= amount
	publish(player, data)
	return true
end

function DataService.getUpgradeLevel(player: Player, id: string): number
	local data = DataService.getData(player)
	return if data then data.Upgrades[id] or 0 else 0
end

function DataService.setUpgradeLevel(player: Player, id: string, level: number)
	local data = DataService.getData(player)
	if not data then
		return
	end
	data.Upgrades[id] = level
	publish(player, data)
	DataService.Changed:Fire(player)
end

function DataService:Init()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player: Player)
		local profile = profiles[player]
		if profile then
			profile:EndSession()
		end
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return DataService
