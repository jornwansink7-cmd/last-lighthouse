--!strict
-- Page "Extra's" of the Robux shop: the passes, help in a match and the thank-yous (Shop.sections). Click
-- on one to read what it does.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PostKit = require(ReplicatedStorage.Shared.PostKit)
local SceneKit = require(ReplicatedStorage.Shared.SceneKit)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local ShopUtil = require(ReplicatedStorage.Shared.ShopUtil)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local ShopParts = require(script.Parent.ShopParts)
local ShopShelves = require(script.Parent.ShopShelves)

local colors = Theme.post.colors

local player = Players.LocalPlayer

local ShopExtraPage = {}

function ShopExtraPage.new(board: Frame): (ShopParts.Page, (itemId: string) -> ())
	local root = ShopParts.page(board, "ExtraPage")
	local stage = ShopParts.stage(root, 284, 84)
	local section = PostKit.text(stage.panel, "Section", "", 16, colors.cream)
	section.TextXAlignment = Enum.TextXAlignment.Center
	section.Position = UDim2.fromOffset(0, 50)
	section.Size = UDim2.new(1, 0, 0, 20)
	local picture = SceneKit.picture(stage.panel, "Vip", UDim2.new(0.5, -102, 0, 74), UDim2.fromOffset(204, 204))
	picture.ZIndex = 2
	local saved = PostKit.text(stage.panel, "Saved", "", 17, colors.goldText)
	saved.TextXAlignment = Enum.TextXAlignment.Center
	saved.Position = UDim2.new(0, 0, 1, -92)
	saved.Size = UDim2.new(1, 0, 0, 22)
	PostKit.outline(saved)

	local ids: { string } = {}
	local names: { [string]: string } = {} -- item id -> name of its section
	local selected = ""
	local refresh: () -> ()
	ShopParts.onBuy(stage.buy, function()
		return selected
	end)
	local shelves = ShopShelves.new(root, ShopParts.SHELVES, ShopParts.RIGHT - ShopParts.SHELVES, function(id: string)
		selected = id
		refresh()
	end)
	for _, group in Shop.sections do
		for _, item in Shop.list do
			if item.section == group.id then
				table.insert(ids, item.id)
				names[item.id] = group.displayName
				local cell = shelves.add(item.id, item.displayName, item.id)
				ShopParts.onBuy(cell.buy, function()
					return item.id
				end)
			end
		end
	end
	selected = ids[1]
	shelves.layout(ids, 4, 2)

	function refresh()
		local goods = ShopUtil.goods(player)
		local function owns(item: Shop.Item): boolean
			return if item.kind == "Pass" then ShopUtil.hasPass(player, item.id) else ShopUtil.ownsItem(item, goods)
		end
		for id, cell in shelves.cells do
			local credits = ShopUtil.credits(player, id)
			ShopParts.setBuy(cell.buy, Shop.byId[id], owns(Shop.byId[id]))
			cell.count.Visible = credits > 0
			cell.count.Text = tostring(credits)
		end
		shelves.choose(selected)
		local item = Shop.byId[selected]
		local credits = ShopUtil.credits(player, selected)
		stage.title.Text = item.displayName
		section.Text = names[selected]
		stage.text.Text = item.text
		saved.Text = if credits > 0 then `Je hebt er nog {credits}` else ""
		SceneKit.setPicture(picture, selected)
		ShopParts.setBuy(stage.buy, item, owns(item))
	end
	return { root = root, refresh = refresh }, function(itemId: string)
		selected = itemId
	end
end

return ShopExtraPage
