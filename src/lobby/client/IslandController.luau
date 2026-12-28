--!strict
-- Your own island: every player sees their own restored buildings, even though the lobby server is
-- shared. The server keeps both the Broken and the Restored model of every upgrade in the workspace;
-- this controller hides one of them locally (client-side changes are not sent to other players).
-- Also plays the restore effect. Buying happens at the ghost fisherman (UpgradeMenuController).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Chests = require(ReplicatedStorage.Shared.Config.Chests)
local Enchantments = require(ReplicatedStorage.Shared.Config.Enchantments)
local IslandNature = require(script.Parent.IslandNature)
local LobbyModelBuilder = require(script.Parent.LobbyModelBuilder)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local FrogBrewer = require(script.Parent.FrogBrewer)
local Potions = require(ReplicatedStorage.Shared.Config.Potions)
local FireEffect = require(script.Parent.FireEffect)
local RestoreAnimation = require(script.Parent.RestoreAnimation)
local RestoreCamera = require(script.Parent.RestoreCamera)
local SmithyScene = require(script.Parent.SmithyScene)
local CrowTrader = require(script.Parent.CrowTrader)
local Wizard = require(script.Parent.Wizard)
local Reroll = require(ReplicatedStorage.Shared.Config.Reroll)
local UpgradeMenuController = require(script.Parent.UpgradeMenuController)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)

local PlayerAttr = GameState.PlayerAttributes

local player = Players.LocalPlayer

type Spot = {
	index: number,
	id: string, -- key in LobbyModels.spots: the upgrade, or one of its `also`
	main: boolean, -- the upgrade itself: the camera flies there
	folder: Instance,
	broken: Model,
	restored: Model,
}

local CAMPFIRE_ID = "Campfire" -- upgrade id

local IslandController = {}

local spots: { Spot } = {}
local shownBought: number? = nil -- nil until the player's data has loaded

-- Hides or shows a model for this player only.
local function setShown(spot: Spot, model: Model, shown: boolean)
	model.Parent = if shown then spot.folder else nil
end

-- Bought at the ghost fisherman (his menu is open): the menu closes, the camera flies to the spot to
-- watch, and afterwards the menu opens again.
local function playRestoreEffect(spot: Spot)
	local watching = spot.main and UpgradeMenuController.isOpen()
	if watching then
		UpgradeMenuController.close()
		RestoreCamera.start(spot.broken, spot.restored, LobbyModels.spots[spot.id].position)
	end
	RestoreAnimation.play(spot.broken, spot.restored, function()
		setShown(spot, spot.broken, false)
	end, function()
		setShown(spot, spot.restored, true)
	end)
	if watching then
		RestoreCamera.finish()
		UpgradeMenuController.open()
	end
end

local function refresh()
	if player:GetAttribute(PlayerAttr.DataLoaded) ~= true then
		return
	end
	local value = player:GetAttribute(PlayerAttr.UpgradesBought)
	local bought = if typeof(value) == "number" then value else 0

	for _, spot in spots do
		local wasRestored = shownBought ~= nil and spot.index <= shownBought
		local isRestored = spot.index <= bought
		if isRestored and not wasRestored and shownBought ~= nil then
			task.spawn(playRestoreEffect, spot) -- just bought: swap with an effect
		elseif isRestored ~= wasRestored or shownBought == nil then
			setShown(spot, spot.broken, not isRestored)
			setShown(spot, spot.restored, isRestored)
		end
	end
	if bought ~= shownBought then
		IslandNature.setBought(bought, shownBought ~= nil)
	end
	shownBought = bought
end

local function findSpot(folder: Instance, index: number, id: string, main: boolean): Spot?
	local spotFolder = folder:WaitForChild(id, 10)
	if not spotFolder then
		warn(`[IslandController] no models for upgrade "{id}"`)
		return nil
	end
	local broken = spotFolder:WaitForChild("Broken") :: Model
	local restored = spotFolder:WaitForChild("Restored") :: Model
	LobbyModelBuilder.dress(id, broken, restored)
	if id == Chests.upgradeId then
		SmithyScene.start(restored)
	elseif id == Reroll.upgradeId then
		task.spawn(CrowTrader.start, restored)
	elseif id == Enchantments.upgradeId then
		task.spawn(Wizard.start, restored)
	elseif id == Potions.upgradeId then
		task.spawn(FrogBrewer.start, restored)
	elseif id == CAMPFIRE_ID then
		task.spawn(FireEffect.start, restored)
	end

	local spot: Spot = {
		index = index,
		id = id,
		main = main,
		folder = spotFolder,
		broken = broken,
		restored = restored,
	}
	return spot
end

function IslandController:Start()
	task.spawn(IslandNature.start)
	local folder = workspace:WaitForChild("Lobby"):WaitForChild("Upgrades")
	for index, upgrade in Upgrades.list do
		local ids = { upgrade.id }
		for _, id in (upgrade.also or {}) :: { string } do
			table.insert(ids, id)
		end
		for _, id in ids do
			local spot = findSpot(folder, index, id, id == upgrade.id)
			if spot then
				table.insert(spots, spot)
				-- Until the data has loaded, everything looks broken.
				setShown(spot, spot.restored, false)
			end
		end
	end
	player:GetAttributeChangedSignal(PlayerAttr.UpgradesBought):Connect(refresh)
	player:GetAttributeChangedSignal(PlayerAttr.DataLoaded):Connect(refresh)
	refresh()
end

return IslandController
