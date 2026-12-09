--!strict
-- Inventory menu (toggle with I): your items, equip/unequip mods, scrap items back into
-- driftwood, and your weapon stats with the equipped mods. Only sends requests.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContextActionService = game:GetService("ContextActionService")

local Combat = require(ReplicatedStorage.Shared.Config.Combat)
local Loot = require(ReplicatedStorage.Shared.Config.Loot)
local Mods = require(ReplicatedStorage.Shared.Config.Mods)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Theme = require(ReplicatedStorage.Shared.Config.Theme)
local GameState = require(ReplicatedStorage.Shared.GameState)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local LootMath = require(ReplicatedStorage.Shared.LootMath)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local MenuStack = require(script.Parent.MenuStack)

local MENU_NAME = "Inventory"
local MENU_KEY = Enum.KeyCode.I
-- Roblox's camera also binds I/O (zoom). Binding above its priority lets I open the menu.
local MENU_ACTION_PRIORITY = Enum.ContextActionPriority.High.Value + 1
local CARD_SIZE = Vector2.new(200, 150)

type Item = LootMath.Item
type Snapshot = { items: { Item }, modSlots: { string }, lensSlots: { string } }

local player = Players.LocalPlayer

local InventoryController = {}

local menu: Frame
local grid: ScrollingFrame
local header: TextLabel
local statsLabel: TextLabel
local emptyLabel: TextLabel
local snapshot: Snapshot = { items = {}, modSlots = {}, lensSlots = {} }

local function corner(parent: Instance, radius: number?)
	local uiCorner = Instance.new("UICorner")
	uiCorner.CornerRadius = UDim.new(0, radius or 8)
	uiCorner.Parent = parent
end

local function text(name: string, parent: Instance, size: number, font: Font?): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.FontFace = font or Theme.fonts.body
	label.TextSize = size
	label.TextColor3 = Theme.colors.text
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = parent
	return label
end

local function smallButton(name: string, parent: Instance, label: string, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.FontFace = Theme.fonts.title
	b.TextSize = 13
	b.TextColor3 = Theme.colors.text
	b.BackgroundColor3 = color
	b.Text = label
	b.Parent = parent
	corner(b, 6)
	return b
end

local function isEquipped(id: string): boolean
	return table.find(snapshot.modSlots, id) ~= nil or table.find(snapshot.lensSlots or {}, id) ~= nil
end

local function equippedItems(): { Item }
	local result: { Item } = {}
	for _, item in snapshot.items do
		if isEquipped(item.id) then
			table.insert(result, item)
		end
	end
	return result
end

local function formatNumber(value: number): string
	return if value == math.floor(value) then tostring(value) else string.format("%.2f", value)
end

local function refreshStats()
	local weaponId = player:GetAttribute(GameState.PlayerAttributes.WeaponId)
	local base = Weapons[if typeof(weaponId) == "string" then weaponId else Combat.starterWeaponId]
	if not base then
		statsLabel.Text = ""
		return
	end
	local stats = LootMath.computeWeaponStats(base, equippedItems())
	local function stat(name: string, from: number, to: number, unit: string): string
		if math.abs(from - to) < 0.001 then
			return `{name} {formatNumber(from)}{unit}`
		end
		return `{name} {formatNumber(from)} → {formatNumber(to)}{unit}`
	end
	statsLabel.Text = table.concat({
		stat("Schade", base.damage, stats.damage, ""),
		stat("Vuursnelheid", base.fireRate, stats.fireRate, "/s"),
		stat("Magazijn", base.magazineSize, stats.magazineSize, ""),
		stat("Herladen", base.reloadTime, stats.reloadTime, "s"),
		stat("Spreiding", base.spread, stats.spread, "°"),
	}, "   ·   ")
end

local function buildCard(item: Item, order: number)
	local rarity = LootMath.getRarity(item.rarity)
	local rarityColor = if rarity then rarity.color else Theme.colors.text
	local equipped = isEquipped(item.id)

	local card = Instance.new("Frame")
	card.Name = item.id
	card.LayoutOrder = order
	card.BackgroundColor3 = Theme.colors.row
	card.Parent = grid
	corner(card)

	local stroke = Instance.new("UIStroke")
	stroke.Color = rarityColor
	stroke.Thickness = if equipped then 3 else 1
	stroke.Parent = card

	local name = text("Name", card, 16, Theme.fonts.title)
	name.Position = UDim2.fromOffset(10, 6)
	name.Size = UDim2.new(1, -40, 0, 20)
	name.TextTruncate = Enum.TextTruncate.AtEnd
	name.Text = LootMath.getItemName(item)

	local grade = text("Grade", card, 18, Theme.fonts.title)
	grade.AnchorPoint = Vector2.new(1, 0)
	grade.Position = UDim2.new(1, -10, 0, 5)
	grade.Size = UDim2.fromOffset(30, 22)
	grade.TextXAlignment = Enum.TextXAlignment.Right
	grade.Text = item.grade

	local rarityLabel = text("Rarity", card, 13)
	rarityLabel.Position = UDim2.fromOffset(10, 28)
	rarityLabel.Size = UDim2.new(1, -20, 0, 16)
	rarityLabel.TextColor3 = rarityColor
	local kindText = if item.kind == "Lens" then "Lens" else "Mod"
	rarityLabel.Text = `{kindText}  ·  {if rarity then rarity.displayName else item.rarity}`

	local effect = text("Effect", card, 15, Theme.fonts.title)
	effect.Position = UDim2.fromOffset(10, 48)
	effect.Size = UDim2.new(1, -20, 0, 20)
	effect.Text = LootMath.describeItem(item)

	local equipButton = smallButton(
		"Equip",
		card,
		if equipped then "Afdoen" else "Uitrusten",
		if equipped then Theme.colors.buttonDisabled else Theme.colors.button
	)
	equipButton.Position = UDim2.new(0, 10, 1, -72)
	equipButton.Size = UDim2.new(0.5, -14, 0, 28)
	equipButton.Activated:Connect(function()
		Remotes.get(if equipped then "UnequipItem" else "EquipItem"):FireServer(item.id)
	end)

	local scrapValue = if rarity then rarity.scrapValue else 0
	local scrapButton = smallButton("Scrap", card, `Omsmelten +{scrapValue}`, Theme.colors.buttonDisabled)
	scrapButton.Position = UDim2.new(0.5, 4, 1, -72)
	scrapButton.Size = UDim2.new(0.5, -14, 0, 28)
	scrapButton.Activated:Connect(function()
		Remotes.get("ScrapItem"):FireServer(item.id)
	end)

	local rerollButton = smallButton("Reroll", card, `Herrol ({Loot.rerollCost} parel)`, Theme.colors.row)
	rerollButton.TextColor3 = Theme.colors.pearl
	rerollButton.Position = UDim2.new(0, 10, 1, -38)
	rerollButton.Size = UDim2.new(1, -20, 0, 28)
	rerollButton.Activated:Connect(function()
		Remotes.get("RerollItem"):FireServer(item.id)
	end)
end

local function refresh()
	for _, child in grid:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end

	-- Equipped items first, then rarest first.
	local rank: { [string]: number } = {}
	for index, item in snapshot.items do
		local rarityRank = 0
		for tierIndex, tier in Rarities.tiers do
			if tier.id == item.rarity then
				rarityRank = tierIndex
			end
		end
		rank[item.id] = (if isEquipped(item.id) then 1000 else 0) + rarityRank * 10 - index / 1000
	end
	local sorted = table.clone(snapshot.items)
	table.sort(sorted, function(a: Item, b: Item)
		return rank[a.id] > rank[b.id]
	end)
	for order, item in sorted do
		buildCard(item, order)
	end

	local usedSlots = 0
	local lensText = "geen"
	for _, item in equippedItems() do
		if item.kind == "Lens" then
			lensText = `{LootMath.getItemName(item)} ({LootMath.describeItem(item)})`
		else
			usedSlots += 1
		end
	end
	header.Text = `Items {#snapshot.items}/{Loot.inventoryLimit}   ·   Modsloten {usedSlots}/{Mods.slots}   ·   Lens: {lensText}`
	emptyLabel.Visible = #snapshot.items == 0
	refreshStats()
end

local function buildGui()
	local gui = Instance.new("ScreenGui")
	gui.Name = "InventoryHud"
	gui.ResetOnSpawn = false

	menu = Instance.new("Frame")
	menu.Name = "InventoryMenu"
	menu.AnchorPoint = Vector2.new(0.5, 0.5)
	menu.Position = UDim2.fromScale(0.5, 0.5)
	menu.Size = UDim2.fromOffset(700, 520)
	menu.BackgroundColor3 = Theme.colors.panel
	menu.Active = true
	menu.Parent = gui
	UiKit.fitToScreen(menu)
	corner(menu, 12)

	local title = text("Title", menu, 28, Theme.fonts.title)
	title.Position = UDim2.fromOffset(16, 12)
	title.Size = UDim2.new(1, -80, 0, 36)
	title.Text = "Inventaris"

	local close = smallButton("Close", menu, "X", Theme.colors.row)
	close.Modal = true -- frees the mouse in first person
	close.TextSize = 20
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -12, 0, 12)
	close.Size = UDim2.fromOffset(36, 36)
	close.Activated:Connect(function()
		MenuStack.close(MENU_NAME)
	end)

	header = text("Header", menu, 16, Theme.fonts.title)
	header.Position = UDim2.fromOffset(16, 52)
	header.Size = UDim2.new(1, -32, 0, 22)
	header.TextColor3 = Theme.colors.textMuted
	header.TextTruncate = Enum.TextTruncate.AtEnd

	statsLabel = text("Stats", menu, 14)
	statsLabel.Position = UDim2.fromOffset(16, 76)
	statsLabel.Size = UDim2.new(1, -32, 0, 20)
	statsLabel.TextColor3 = Theme.colors.info
	statsLabel.TextTruncate = Enum.TextTruncate.AtEnd

	grid = Instance.new("ScrollingFrame")
	grid.Name = "Items"
	grid.Position = UDim2.fromOffset(16, 104)
	grid.Size = UDim2.new(1, -32, 1, -120)
	grid.BackgroundTransparency = 1
	grid.BorderSizePixel = 0
	grid.ScrollBarThickness = 6
	grid.AutomaticCanvasSize = Enum.AutomaticSize.Y
	grid.CanvasSize = UDim2.new()
	grid.Parent = menu

	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(CARD_SIZE.X, CARD_SIZE.Y)
	layout.CellPadding = UDim2.fromOffset(10, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid

	emptyLabel = text("Empty", menu, 16)
	emptyLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	emptyLabel.Position = UDim2.fromScale(0.5, 0.55)
	emptyLabel.Size = UDim2.fromOffset(500, 24)
	emptyLabel.TextXAlignment = Enum.TextXAlignment.Center
	emptyLabel.TextColor3 = Theme.colors.textMuted
	emptyLabel.Text = "Nog geen items. Smelt drijfgoed om bij de Wrakkenwerf."

	local note = text("LensNote", menu, 12)
	note.AnchorPoint = Vector2.new(1, 0)
	note.Position = UDim2.new(1, -60, 0, 22)
	note.Size = UDim2.fromOffset(330, 16)
	note.TextXAlignment = Enum.TextXAlignment.Right
	note.TextColor3 = Theme.colors.textMuted
	note.Text = "Lens telt als jij Lichtwachter bent, of als die de sterkste is"

	UiKit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")
end

function InventoryController:Init()
	buildGui()
	MenuStack.register(MENU_NAME, function(open: boolean)
		menu.Visible = open
		if open then
			refresh()
		end
	end)
end

function InventoryController:Start()
	player:GetAttributeChangedSignal(GameState.PlayerAttributes.WeaponId):Connect(refreshStats)
	Remotes.get("InventoryUpdate").OnClientEvent:Connect(function(newSnapshot: Snapshot)
		snapshot = newSnapshot
		if MenuStack.isOpen(MENU_NAME) then
			refresh()
		end
	end)

	ContextActionService:BindActionAtPriority("ToggleInventory", function(_action: string, state: Enum.UserInputState)
		if state == Enum.UserInputState.Begin then
			MenuStack.toggle(MENU_NAME)
		end
		return Enum.ContextActionResult.Sink
	end, false, MENU_ACTION_PRIORITY, MENU_KEY)

	Remotes.get("RequestInventory"):FireServer()
end

return InventoryController
