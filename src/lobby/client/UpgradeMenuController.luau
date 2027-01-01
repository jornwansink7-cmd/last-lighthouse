--!strict
-- The upgrade menu of the ghost fisherman by the lighthouse (GhostFisherController opens it): the island
-- from above, as far as it is restored now (UiImages.island). Restored buildings have a green mark and
-- their name, the next one a gold ring, the others a lock with their price. Click on one to see it on the
-- panel: its picture, what changes, what it does and the button to restore it (only the next one).
-- Only asks the server ("BuyUpgrade"); the result comes back in the UpgradesBought and Coins attributes.
-- Walking away from the fisherman closes it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameState = require(ReplicatedStorage.Shared.GameState)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Relief = require(ReplicatedStorage.Shared.Relief)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SceneKit = require(ReplicatedStorage.Shared.SceneKit)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiImages = require(ReplicatedStorage.Shared.Config.UiImages)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.post.colors
local island = UiImages.island

local MENU_NAME = "Upgrades"
local TAG_HEIGHT = 27 -- a name or a price on the map
local LOCK = 46
local RING = 76
local WIDE, TALL = 238, 166 -- the picture on the panel
local PANEL_X, PANEL_WIDTH = 932, 282 -- what lies on the wooden panel

local player = Players.LocalPlayer

type Place = {
	button: TextButton, -- as large as its lock, ring or name
	tag: Frame,
	label: TextLabel,
	coin: ImageLabel,
	done: Frame,
	lock: Frame,
	ring: Frame,
}

local UpgradeMenuController = {}

local gui: ScreenGui
local menu: Frame
local scene: ImageLabel
local coinsLabel: TextLabel
local countLabel: TextLabel
local places: { Place } = {}
local card: Frame
local jobLabel: TextLabel
local nameLabel: TextLabel
local picture: ImageLabel
local changeLabel: TextLabel
local effectLabel: TextLabel
local stamp: TextLabel
local button: TextButton
local setButton: (text: string, coins: number?, scrap: number?) -> ()
local says: TextLabel
local chosen: number? = nil -- nil = the next one
local shownBought: number? = nil -- when the menu was last open

local function number(attribute: string): number
	local value = player:GetAttribute(attribute)
	return if typeof(value) == "number" then value else 0
end

local function bought(): number
	return number(PlayerAttr.UpgradesBought)
end

local function selected(): number
	return chosen or math.min(bought() + 1, #Upgrades.list)
end

local function round(target: GuiObject, radius: UDim)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = target
end

local function buildPlace(index: number, upgrade: Upgrades.UpgradeConfig): Place
	local area = Instance.new("TextButton")
	area.Name = upgrade.id
	area.Text = ""
	area.BackgroundTransparency = 1
	area.AnchorPoint = Vector2.new(0.5, 0.5)
	area.ZIndex = 2
	area.Parent = menu

	local tag = PostKit.tile(area, "Tag", UDim2.new(), UDim2.fromOffset(100, TAG_HEIGHT))
	tag.AnchorPoint = Vector2.new(0.5, 1)
	tag.Position = UDim2.fromScale(0.5, 1)
	tag.ZIndex = 2
	local label = PostKit.text(tag, "Text", "", 16, colors.ink)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.Size = UDim2.fromScale(1, 1)
	local coin = Relief.icon(tag, "Coin", UiImages.sprites.coin, UDim2.new(0, 16, 0.5, 0), UDim2.fromOffset(21, 21))
	coin.AnchorPoint = Vector2.new(0.5, 0.5)

	local done = UiKit.frame(tag, "Done", colors.green, UDim2.new(0, 2, 0.5, 0), UDim2.fromOffset(28, 28))
	done.AnchorPoint = Vector2.new(0.5, 0.5)
	done.ZIndex = 3
	round(done, UDim.new(1, 0))
	UiKit.border(done, colors.card, 3)
	local mark = PostKit.text(done, "Mark", "✓", 19, colors.card)
	mark.TextXAlignment = Enum.TextXAlignment.Center
	mark.Size = UDim2.fromScale(1, 1)

	local lock = UiKit.frame(area, "Lock", colors.enamelLight, UDim2.fromScale(0.5, 0), UDim2.fromOffset(LOCK, LOCK))
	lock.AnchorPoint = Vector2.new(0.5, 0)
	round(lock, UDim.new(0, 11))
	Relief.raise(lock)
	UiKit.border(lock, colors.brass, 3)
	local picked = Relief.icon(lock, "Icon", UiImages.sprites.lock, UDim2.fromScale(0.5, 0.48), UDim2.fromOffset(30, 34))
	picked.AnchorPoint = Vector2.new(0.5, 0.5)

	local ring = UiKit.frame(area, "Ring", colors.gold, UDim2.fromScale(0.5, 0), UDim2.fromOffset(RING, RING))
	ring.AnchorPoint = Vector2.new(0.5, 0)
	ring.BackgroundTransparency = 0.75
	round(ring, UDim.new(1, 0))
	UiKit.border(ring, colors.goldText, 6)

	area.Activated:Connect(function()
		chosen = index
		UpgradeMenuController.refresh()
		UiKit.reveal(card)
	end)
	return { button = area, tag = tag, label = label, coin = coin, done = done, lock = lock, ring = ring }
end

local function refreshPlace(index: number, place: Place, done: number)
	local upgrade = Upgrades.list[index]
	local spot = island.places[upgrade.id]
	local isDone, isNext, isChosen = index <= done, index == done + 1, index == selected()
	local at = if isDone then spot.name else spot.lock
	place.done.Visible = isDone
	place.lock.Visible = not isDone and not isNext
	place.ring.Visible = isNext
	place.coin.Visible = not isDone and not isNext
	place.label.Text = if isDone or isNext then (upgrade.displayName:gsub(" herstellen$", "")) else UiKit.formatNumber(upgrade.price)
	place.label.Position = UDim2.fromOffset(if isDone then 8 elseif isNext then 0 else 11, 0)
	local measured = math.ceil(place.label.TextBounds.X / UiKit.menuScale(place.label))
	local width = math.clamp(measured, 10, 190) + (if isDone then 36 elseif isNext then 26 else 42)
	place.tag.Size = UDim2.fromOffset(width, TAG_HEIGHT)
	local high = if isDone then TAG_HEIGHT elseif isNext then RING + TAG_HEIGHT - 8 else LOCK + TAG_HEIGHT - 5
	place.button.Size = UDim2.fromOffset(math.max(width, LOCK), high)
	place.button.Position = UDim2.fromOffset(at.X, math.min(at.Y, Theme.post.sceneSize.Y - high / 2 - 10))
	place.button.ZIndex = if isChosen or isNext then 3 else 2
	place.tag.BackgroundColor3 = if isChosen then colors.gold else colors.card
end

local function refreshPanel(done: number)
	local index = selected()
	local upgrade = Upgrades.list[index]
	local money = number(PlayerAttr.Coins)
	local isDone, isNext = index <= done, index == done + 1
	jobLabel.Text = `Klus {index} van {#Upgrades.list}`
	nameLabel.Text = upgrade.displayName
	local spot = island.places[upgrade.id]
	SceneKit.setPicture(picture, spot.picture)
	local high = if spot.tall then TALL else WIDE -- a tower fills its picture from top to bottom
	picture.Size = UDim2.fromOffset(high, high)
	changeLabel.Text = upgrade.change
	effectLabel.Text = upgrade.effect
	stamp.Visible = isDone
	local affordable = money >= upgrade.price
	if isDone then
		setButton("Hersteld")
	elseif isNext then
		setButton("Herstel", upgrade.price)
	else
		setButton(`Eerst: {Upgrades.list[done + 1].displayName}`)
	end
	PostKit.setEnabled(button, isNext and affordable, colors.green)
	says.Text = if done >= #Upgrades.list
		then LobbyModels.fisher.doneLines[1]
		elseif isNext and not affordable then `Je komt nog {UiKit.formatNumber(upgrade.price - money)} coins tekort, maat.`
		else upgrade.says
end

function UpgradeMenuController.refresh()
	if not gui then
		return
	end
	local done = bought()
	scene.Image = island.stands[math.clamp(done, 0, #island.stands - 1) + 1]
	coinsLabel.Text = UiKit.formatNumber(number(PlayerAttr.Coins))
	countLabel.Text = `{done} van {#Upgrades.list} hersteld`
	for index, place in places do
		refreshPlace(index, place, done)
	end
	refreshPanel(done)
end

-- The upgrade you just bought flashes when the menu is back.
local function greetNewest()
	local done = bought()
	local place = places[done]
	if place and shownBought and done > shownBought then
		UiKit.flash(place.tag, colors.green)
		PostKit.sway(place.tag)
	end
	shownBought = done
end

local function buildPanel()
	card = PostKit.paper(menu, "Card", UDim2.fromOffset(PANEL_X, 108), UDim2.fromOffset(PANEL_WIDTH, 350))
	local function centered(label: TextLabel): TextLabel
		label.TextXAlignment = Enum.TextXAlignment.Center
		return label
	end
	jobLabel = centered(PostKit.text(card, "Job", "", 16, colors.brassDark))
	jobLabel.Position, jobLabel.Size = UDim2.fromOffset(0, 10), UDim2.new(1, 0, 0, 20)
	nameLabel = centered(PostKit.text(card, "UpgradeName", "", 26, colors.red, true))
	nameLabel.Position, nameLabel.Size = UDim2.fromOffset(6, 30), UDim2.new(1, -12, 0, 34)
	picture = SceneKit.picture(card, "Harbor", UDim2.new(0.5, 0, 0, 147), UDim2.fromOffset(WIDE, WIDE))
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	changeLabel = centered(PostKit.paragraph(card, "Change", 16, colors.ink, UDim2.fromOffset(14, 230), UDim2.new(1, -28, 0, 52)))
	effectLabel = centered(PostKit.paragraph(card, "Effect", 16, colors.green, UDim2.fromOffset(14, 284), UDim2.new(1, -28, 0, 60)))
	stamp = PostKit.stamp(card, "KLAAR", UDim2.fromOffset(206, 196), UDim2.fromOffset(112, 38))

	button = PostKit.button(menu, "Restore", "", UDim2.fromOffset(PANEL_X, 474), UDim2.fromOffset(PANEL_WIDTH, 52), colors.green)
	button.TextSize = 21
	setButton = SceneKit.price(button)
	button.Activated:Connect(function()
		local index = selected()
		if button.Active and index == bought() + 1 and number(PlayerAttr.Coins) >= Upgrades.list[index].price then
			chosen = nil
			Remotes.get("BuyUpgrade"):FireServer(index)
		end
	end)
	SceneKit.picture(menu, "GhostFisher", UDim2.fromOffset(852, 496), UDim2.fromOffset(206, 206))
	says = SceneKit.bubble(menu, UDim2.fromOffset(1040, 552), UDim2.fromOffset(170, 84), 8)
	says.TextSize = 15
	says.Position, says.Size = UDim2.fromOffset(11, 6), UDim2.new(1, -20, 1, -12)
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "UpgradeMenu"
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Enabled = false
	menu = SceneKit.board(gui, island.stands[1])
	scene = menu:FindFirstChild("Scene") :: ImageLabel
	SceneKit.sign(menu, "Jouw eiland", 144, 10, 264)
	local count = PostKit.tile(menu, "Count", UDim2.fromOffset(292, 17), UDim2.fromOffset(168, 40))
	countLabel = PostKit.text(count, "Text", "", 17, colors.ink)
	countLabel.TextXAlignment = Enum.TextXAlignment.Center
	countLabel.Size = UDim2.fromScale(1, 1)
	coinsLabel = PostKit.money(menu, "Purse", UDim2.fromOffset(988, 20), UDim2.fromOffset(176, 40), "Coins")
	PostKit.closeButton(menu, function()
		MenuStack.close(MENU_NAME)
	end)
	for index, upgrade in Upgrades.list do
		table.insert(places, buildPlace(index, upgrade))
	end
	buildPanel()
	gui.Parent = player:WaitForChild("PlayerGui")

	MenuStack.register(MENU_NAME, function(visible: boolean)
		gui.Enabled = visible
		if visible then
			chosen = nil
			UpgradeMenuController.refresh()
			UiKit.popIn(menu)
			task.delay(Theme.openTime + 0.05, function()
				if gui.Enabled then
					UpgradeMenuController.refresh() -- texts only know their width once they are on the screen
					greetNewest()
				end
			end)
		end
	end)
end

function UpgradeMenuController.open()
	if player:GetAttribute(PlayerAttr.DataLoaded) ~= true then
		return
	end
	MenuStack.open(MENU_NAME)
end

function UpgradeMenuController.isOpen(): boolean
	return MenuStack.isOpen(MENU_NAME)
end

function UpgradeMenuController.close()
	MenuStack.close(MENU_NAME)
end

function UpgradeMenuController:Start()
	build()
	player:GetAttributeChangedSignal(PlayerAttr.UpgradesBought):Connect(UpgradeMenuController.refresh)
	player:GetAttributeChangedSignal(PlayerAttr.Coins):Connect(UpgradeMenuController.refresh)
	-- Walking away from the fisherman closes the menu.
	RunService.Heartbeat:Connect(function()
		if not MenuStack.isOpen(MENU_NAME) then
			return
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local offset = root.Position - LobbyModels.fisher.position
			if Vector3.new(offset.X, 0, offset.Z).Magnitude > LobbyModels.fisher.menuDistance then
				MenuStack.close(MENU_NAME)
			end
		end
	end)
end

return UpgradeMenuController
