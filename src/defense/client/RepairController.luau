--!strict
-- Defense: once the lighthouse is badly damaged a button (or key Shop.repair.key) opens the offer to
-- repair it. defense/server/RepairService decides and does it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Controls = require(ReplicatedStorage.Shared.Controls)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local ShopUtil = require(ReplicatedStorage.Shared.ShopUtil)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local OfferPanel = require(script.Parent.Common.OfferPanel)

local Attr = GameState.Attributes
local ITEM_ID = "RepairLighthouse"
local TOP_RIGHT = UDim2.new(1, -24, 0, 66) -- where nothing else stands
local BUTTON_SIZE = UDim2.fromOffset(250, 42)

local RepairController = {}

local function attr(name: string): any
	return ReplicatedStorage:GetAttribute(name)
end

-- `below` = the part of its health under which it counts.
local function canRepair(below: number): boolean
	local health, maxHealth = attr(Attr.LighthouseHealth), attr(Attr.LighthouseMaxHealth)
	return attr(Attr.MatchState) == GameState.MatchStates.Playing
		and attr(Attr.DifficultyId) ~= Difficulty.endless
		and attr(Attr.RepairUsed) ~= true
		and typeof(health) == "number"
		and typeof(maxHealth) == "number"
		and health > 0
		and health < maxHealth * below
		and ShopUtil.canOffer(Players.LocalPlayer, ITEM_ID)
end

function RepairController:Start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "RepairButton"
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	local button = PostKit.button(gui, "Open", "", TOP_RIGHT, BUTTON_SIZE, Theme.post.colors.green)
	button.AnchorPoint = Vector2.new(1, 0)
	button.TextSize = 18
	Controls.caption(button, "Toren herstellen", "repair", Shop.repair.key)
	button.Visible = false
	UiKit.scaleHud(gui)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local panel: OfferPanel.OfferPanel
	panel = OfferPanel.create(
		ITEM_ID,
		"Vuurtoren herstellen",
		`De vuurtoren krijgt {math.floor(Shop.repair.fraction * 100 + 0.5)}% van zijn HP terug, voor iedereen. Dit kan een keer per potje.`,
		"Herstel",
		function()
			panel.close()
		end
	)
	panel.setNote("Pas op: de vijanden gaan gewoon door.")

	local function open()
		if button.Visible and not MenuStack.isAnyOpen() then
			panel.open()
		end
	end
	button.Activated:Connect(open)
	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if not gameProcessed and Controls.is(input, "repair", Shop.repair.key) then
			open()
		end
	end)

	local function refresh()
		button.Visible = canRepair(Shop.repair.offerBelow)
		if not canRepair(1) then -- repaired, lost or won
			panel.close()
		end
	end
	for _, name in { Attr.MatchState, Attr.LighthouseHealth, Attr.RepairUsed, Attr.DifficultyId } do
		ReplicatedStorage:GetAttributeChangedSignal(name):Connect(refresh)
	end
	Players.LocalPlayer:GetAttributeChangedSignal(GameState.PlayerAttributes.ShopCredits):Connect(refresh)
	refresh()
end

return RepairController
