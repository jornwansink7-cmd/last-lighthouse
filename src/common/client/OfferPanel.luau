--!strict
-- A small clipboard during a match that offers one shop product (Config/Shop): what it does, a button
-- with the price (or "you still have one") and a button to say no. Being a menu it frees the mouse.
-- Used by story/client/StandUpController and defense/client/RepairController.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameState = require(ReplicatedStorage.Shared.GameState)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local ShopUtil = require(ReplicatedStorage.Shared.ShopUtil)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local ShopPrices = require(script.Parent.ShopPrices)

local colors = Theme.post.colors

local BOARD = Vector2.new(560, 330)
local EDGE = 28 -- pixels kept free on the paper
local BUTTON_HEIGHT = 58

export type OfferPanel = {
	open: () -> (),
	close: () -> (),
	setNote: (string) -> (), -- the line above the buttons
}

local OfferPanel = {}

-- `backStays`: the back button of a controller does not say no (that would be final).
function OfferPanel.create(itemId: string, title: string, text: string, action: string, onDecline: () -> (), backStays: boolean?): OfferPanel
	local player = Players.LocalPlayer
	local item = Shop.byId[itemId]
	local gui = Instance.new("ScreenGui")
	gui.Name = `Offer{itemId}`
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Enabled = false
	local menu, paper = PostKit.clipboard(gui, BOARD, title)

	local info = PostKit.paragraph(paper, "Info", 20, colors.ink, UDim2.fromOffset(EDGE, 72), UDim2.new(1, -EDGE * 2, 0, 84))
	info.Text = text
	local note = PostKit.text(paper, "Note", "", 17, colors.inkMuted)
	note.Position = UDim2.new(0, EDGE, 1, -(BUTTON_HEIGHT + 54))
	note.Size = UDim2.new(1, -EDGE * 2, 0, 24)

	local width = (BOARD.X - 36 - EDGE * 2 - 16) / 2
	local buy = PostKit.button(paper, "Buy", "", UDim2.new(0, EDGE, 1, -20), UDim2.fromOffset(width, BUTTON_HEIGHT), colors.green)
	local no = PostKit.button(paper, "Decline", "Nee, bedankt", UDim2.new(0, EDGE + width + 16, 1, -20), UDim2.fromOffset(width, BUTTON_HEIGHT))
	for _, button in { buy, no } do
		button.AnchorPoint = Vector2.new(0, 1)
		button.Modal = true -- frees the mouse in first person
	end
	buy.Activated:Connect(function()
		Remotes.get("BuyShopItem"):FireServer(itemId)
	end)
	no.Activated:Connect(onDecline)

	local function refresh()
		local credits = ShopUtil.credits(player, itemId)
		buy.Text = if credits > 0 then `{action} (nog {credits})` else `{action} · {ShopPrices.text(item)}`
	end
	player:GetAttributeChangedSignal(GameState.PlayerAttributes.ShopCredits):Connect(refresh)
	ShopPrices.Changed.Event:Connect(refresh)

	gui.Parent = player:WaitForChild("PlayerGui")
	MenuStack.register(gui.Name, function(visible: boolean)
		gui.Enabled = visible
		if visible then
			refresh()
			UiKit.popIn(menu)
		end
	end, if backStays then { stays = true } else { back = onDecline })

	return {
		open = function()
			if not MenuStack.isOpen(gui.Name) then
				MenuStack.open(gui.Name)
			end
		end,
		close = function()
			MenuStack.close(gui.Name)
		end,
		setNote = function(line: string)
			note.Text = line
		end,
	}
end

return OfferPanel
