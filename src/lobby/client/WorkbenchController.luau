--!strict
-- The workbench menu (lobby). Opens when the server sends "OpenWorkbench" (prompt at the bench).
--   Left: your weapons. Middle: the chosen weapon's 4 slots and its stats before → after.
--   Right: the inventory (attachments not on a weapon), best rarity first, with "Opzetten" and
--   "Ontmantelen" (click twice to confirm).
-- Only asks the server ("EquipAttachment", "UnequipAttachment", "ScrapAttachment"); the attachments
-- come back in the AttachmentData attribute.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local Attachments = require(ReplicatedStorage.Shared.Config.Attachments)
local Combat = require(ReplicatedStorage.Shared.Config.Combat)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local WeaponTiers = require(ReplicatedStorage.Shared.Config.WeaponTiers)
local AttachmentCatalog = require(script.Parent.AttachmentCatalog)
local WeaponUtil = require(ReplicatedStorage.Shared.WeaponUtil)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.colors

local MENU_NAME = "Workbench"
local PADDING = 20
local HEADER_HEIGHT = 66
local WEAPON_COLUMN = 220
local SLOT_COLUMN = 440
local WEAPON_ROW = 44
local SLOT_ROW = 52
local SLOT_GAP = 5
local SLOTS_HEIGHT = #Attachments.slotOrder * (SLOT_ROW + SLOT_GAP)
local ITEM_ROW = 94
local SMALL_BUTTON = Vector2.new(120, 30)

local player = Players.LocalPlayer

-- Stats shown in the middle: label, value of a weapon, how it is shown, and whether lower is better.
type StatLine = { label: string, get: (Weapons.WeaponConfig) -> number, format: (number) -> string, lowerIsBetter: boolean }

local function trim(value: number, decimals: number): string
	local text = string.format(`%.{decimals}f`, value)
	if string.find(text, "%.") then
		text = string.gsub(string.gsub(text, "0+$", ""), "%.$", "")
	end
	return text
end

local STAT_LINES: { StatLine } = {
	{ label = "Schade", get = function(w) return w.damage end, format = function(v) return trim(v, 1) end, lowerIsBetter = false },
	{ label = "Vuursnelheid", get = function(w) return w.fireRate end, format = function(v) return `{trim(v, 2)}/s` end, lowerIsBetter = false },
	{ label = "Magazijn", get = function(w) return w.magazineSize end, format = function(v) return trim(v, 0) end, lowerIsBetter = false },
	{ label = "Herlaadtijd", get = function(w) return w.reloadTime end, format = function(v) return `{trim(v, 2)} s` end, lowerIsBetter = true },
	{ label = "Spreiding", get = function(w) return w.spread end, format = function(v) return `{trim(v, 2)}°` end, lowerIsBetter = true },
	{ label = "Spreiding (richten)", get = function(w) return w.aimSpread end, format = function(v) return `{trim(v, 2)}°` end, lowerIsBetter = true },
	{ label = "Bereik", get = function(w) return w.range end, format = function(v) return `{trim(v, 0)} studs` end, lowerIsBetter = false },
	{ label = "Terugslag", get = function(w) return w.recoil end, format = function(v) return `{trim(v * 100, 0)}%` end, lowerIsBetter = true },
	{ label = "Kritiek", get = function(w) return w.critChance end, format = function(v) return `{trim(v * 100, 0)}%` end, lowerIsBetter = false },
}

local TIER_BADGE = 36 -- width of the tier letter in front of an attachment's name

local WorkbenchController = {}

local gui: ScreenGui
local weaponList: ScrollingFrame
local slotsFrame: Frame
local statsLabel: TextLabel
local statsLabelRight: TextLabel -- second column of the stats
local weaponTitle: TextLabel
local inventoryTitle: TextLabel
local inventoryList: ScrollingFrame
local selectedWeapon = Combat.starterWeaponId
local openedAt: Vector3? = nil
local confirmingScrap: string? = nil -- attachment id waiting for the second click
local confirmToken = 0
local shownSlots: { [string]: string } = {} -- weapon/slot -> attachment id shown last, to flash a new one

local function newLabel(parent: Instance, text: string, font: Font, size: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.FontFace = font
	label.TextSize = size
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Text = text
	label.Parent = parent
	return label
end

local function newButton(parent: Instance, text: string, size: number): TextButton
	local button = Instance.new("TextButton")
	button.AutoButtonColor = true
	button.BackgroundColor3 = colors.button
	button.FontFace = Theme.fonts.title
	button.TextSize = size
	button.TextColor3 = colors.buttonText
	button.Text = text
	button.Parent = parent
	return button
end

local function newList(parent: Instance, position: UDim2, size: UDim2): ScrollingFrame
	local list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = position
	list.Size = size
	list.ScrollBarThickness = 6
	list.ScrollBarImageColor3 = colors.gold
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = parent
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 2)
	pad.PaddingLeft = UDim.new(0, 2)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = list
	return list
end

local function clearRows(container: Instance)
	for _, child in container:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function ownedWeapons(): { string }
	local owned = WeaponUtil.splitList(player:GetAttribute(PlayerAttr.OwnedWeapons))
	local ordered: { string } = {}
	for _, weaponId in WeaponUtil.ordered() do
		if table.find(owned, weaponId) then
			table.insert(ordered, weaponId)
		end
	end
	return ordered
end

local function renderWeapons(collection: AttachmentUtil.Collection)
	clearRows(weaponList)
	for index, weaponId in ownedWeapons() do
		local selected = weaponId == selectedWeapon
		local button = newButton(weaponList, "", 20)
		button.LayoutOrder = index
		button.Size = UDim2.new(1, 0, 0, WEAPON_ROW)
		button.BackgroundColor3 = if selected then colors.button else colors.panel
		local name = newLabel(button, Weapons[weaponId].displayName, Theme.fonts.title, 22, if selected then colors.buttonText else colors.text)
		name.Position = UDim2.fromOffset(12, 0)
		name.Size = UDim2.new(1, -40, 1, 0)
		local tierId = collection.tiers[weaponId]
		if tierId then
			local tier = newLabel(button, tierId, Theme.fonts.title, 20, if selected then colors.buttonText else WeaponTiers.list[tierId].color)
			tier.AnchorPoint = Vector2.new(1, 0)
			tier.Position = UDim2.new(1, -32, 0, 0)
			tier.Size = UDim2.new(0, 50, 1, 0)
			tier.TextXAlignment = Enum.TextXAlignment.Right
		end
		-- A dot in the colour of the best attachment on it.
		local best = AttachmentUtil.bestRarity(collection, weaponId)
		if best then
			local dot = Instance.new("Frame")
			dot.Name = "Rarity"
			dot.AnchorPoint = Vector2.new(1, 0.5)
			dot.Position = UDim2.new(1, -12, 0.5, 0)
			dot.Size = UDim2.fromOffset(12, 12)
			dot.BackgroundColor3 = Attachments.rarities[best].color
			dot.Parent = button
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(1, 0)
			corner.Parent = dot
		end
		button.Activated:Connect(function()
			selectedWeapon = weaponId
			WorkbenchController.refresh()
		end)
	end
end

local function renderSlots(collection: AttachmentUtil.Collection)
	clearRows(slotsFrame)
	local onWeapon = AttachmentUtil.onWeapon(collection, selectedWeapon)
	for index, slotId in Attachments.slotOrder do
		local row = Instance.new("Frame")
		row.Name = slotId
		row.BackgroundColor3 = colors.panel
		row.Position = UDim2.fromOffset(0, (index - 1) * (SLOT_ROW + SLOT_GAP))
		row.Size = UDim2.new(1, 0, 0, SLOT_ROW)
		row.Parent = slotsFrame
		local slotName = newLabel(row, Attachments.slots[slotId].displayName, Theme.fonts.body, 16, colors.textMuted)
		slotName.Position = UDim2.fromOffset(12, 2)
		slotName.Size = UDim2.new(1, -150, 0, 16)

		local attachment = onWeapon[slotId]
		local title = newLabel(row, if attachment then AttachmentUtil.title(attachment) else "Leeg", Theme.fonts.title, 22, if attachment then AttachmentUtil.color(attachment) else colors.textMuted)
		title.TextSize = 20
		title.Position = UDim2.fromOffset(12, 17)
		title.Size = UDim2.new(1, -150, 0, 20)
		if attachment then
			UiKit.tierBadge(row, AttachmentUtil.tierOf(attachment), AttachmentUtil.tierColor(attachment), UDim2.fromOffset(12, 18), UDim2.fromOffset(TIER_BADGE, 18))
			title.Position = UDim2.fromOffset(18 + TIER_BADGE, 17)
		end
		local bonus = newLabel(row, if attachment then AttachmentUtil.describe(attachment) else "", Theme.fonts.body, 16, colors.text)
		bonus.Position = UDim2.fromOffset(12, 35)
		bonus.Size = UDim2.new(1, -150, 0, 16)

		local key = `{selectedWeapon}/{slotId}`
		local id = if attachment then attachment.id else ""
		if attachment and shownSlots[key] and shownSlots[key] ~= id then
			SoundPlayer.play("Equip")
			UiKit.flash(row, AttachmentUtil.color(attachment))
		end
		shownSlots[key] = id
		if attachment then
			local stripe = Instance.new("Frame")
			stripe.BorderSizePixel = 0
			stripe.BackgroundColor3 = AttachmentUtil.color(attachment)
			stripe.Size = UDim2.new(0, 4, 1, 0)
			stripe.Parent = row
			local off = newButton(row, "Afhalen", 18)
			off.Name = "Unequip"
			off.AnchorPoint = Vector2.new(1, 0.5)
			off.Position = UDim2.new(1, -12, 0.5, 0)
			off.Size = UDim2.fromOffset(SMALL_BUTTON.X, SMALL_BUTTON.Y)
			off.Activated:Connect(function()
				Remotes.get("UnequipAttachment"):FireServer(selectedWeapon, slotId)
			end)
		end
	end

	-- Stats: base → with attachments (green when better).
	local base = WeaponUtil.atTier(selectedWeapon, collection.tiers[selectedWeapon])
	local current = AttachmentUtil.stats(collection, selectedWeapon)
	local lines: { string } = {}
	local good = colors.good
	local hex = string.format("#%02X%02X%02X", good.R * 255, good.G * 255, good.B * 255)
	for _, line in STAT_LINES do
		local before, after = line.get(base), line.get(current)
		local text = `{line.label}: {line.format(before)}`
		if math.abs(after - before) > 1e-6 then
			text ..= `  →  <font color="{hex}">{line.format(after)}</font>`
		end
		table.insert(lines, text)
	end
	local half = math.ceil(#lines / 2)
	statsLabel.Text = table.concat(lines, "\n", 1, half)
	statsLabelRight.Text = table.concat(lines, "\n", half + 1)
	weaponTitle.Text = base.displayName
end

local function renderInventory(collection: AttachmentUtil.Collection)
	clearRows(inventoryList)
	local items = AttachmentUtil.inventory(collection)
	inventoryTitle.Text = `Inventaris  {#items}/{Attachments.inventoryLimit}`
	if #items == 0 then
		local empty = newLabel(inventoryList, "Nog geen attachments. Win een potje Verdedigen om er een te krijgen.", Theme.fonts.body, 18, colors.textMuted)
		empty.TextWrapped = true
		empty.TextTruncate = Enum.TextTruncate.None
		empty.Size = UDim2.new(1, 0, 0, 60)
		return
	end
	local onWeapon = AttachmentUtil.onWeapon(collection, selectedWeapon)
	for index, attachment in items do
		local row = Instance.new("Frame")
		row.Name = `Item{attachment.id}`
		row.LayoutOrder = index
		row.BackgroundColor3 = colors.panel
		row.Size = UDim2.new(1, 0, 0, ITEM_ROW)
		row.Parent = inventoryList
		local stripe = Instance.new("Frame")
		stripe.BorderSizePixel = 0
		stripe.BackgroundColor3 = AttachmentUtil.color(attachment)
		stripe.Size = UDim2.new(0, 4, 1, 0)
		stripe.Parent = row

		local title = newLabel(row, AttachmentUtil.title(attachment), Theme.fonts.title, 22, AttachmentUtil.color(attachment))
		UiKit.tierBadge(row, AttachmentUtil.tierOf(attachment), AttachmentUtil.tierColor(attachment), UDim2.fromOffset(14, 8), UDim2.fromOffset(TIER_BADGE, 20))
		title.Position = UDim2.fromOffset(20 + TIER_BADGE, 6)
		title.Size = UDim2.new(1, -30 - TIER_BADGE, 0, 24)
		local bonus = newLabel(row, AttachmentUtil.describe(attachment), Theme.fonts.body, 18, colors.text)
		bonus.Position = UDim2.fromOffset(14, 30)
		bonus.Size = UDim2.new(1, -24, 0, 18)

		-- "Opzetten" on the chosen weapon; says "Wisselen" when that slot is taken.
		local equip = newButton(row, if onWeapon[attachment.slot] then "Wisselen" else "Opzetten", 18)
		equip.Name = "Equip"
		equip.Position = UDim2.fromOffset(14, ITEM_ROW - SMALL_BUTTON.Y - 6)
		equip.Size = UDim2.fromOffset(SMALL_BUTTON.X, SMALL_BUTTON.Y)
		equip.Activated:Connect(function()
			Remotes.get("EquipAttachment"):FireServer(selectedWeapon, attachment.id)
		end)

		local coins = AttachmentUtil.scrapCoins(attachment)
		local confirming = confirmingScrap == attachment.id
		local scrap = newButton(row, if confirming then `Zeker? +{coins}` else `Ontmantel +{coins}`, 18)
		scrap.Name = "Scrap"
		scrap.BackgroundColor3 = if confirming then colors.danger else colors.buttonDisabled
		scrap.TextColor3 = colors.text
		scrap.AnchorPoint = Vector2.new(1, 0)
		scrap.Position = UDim2.new(1, -10, 0, ITEM_ROW - SMALL_BUTTON.Y - 6)
		scrap.Size = UDim2.fromOffset(150, SMALL_BUTTON.Y)
		scrap.Activated:Connect(function()
			if confirmingScrap == attachment.id then
				confirmingScrap = nil
				Remotes.get("ScrapAttachment"):FireServer(attachment.id)
			else
				confirmingScrap = attachment.id
				confirmToken += 1
				local token = confirmToken
				task.delay(Lobby.scrapConfirmSeconds, function()
					if token == confirmToken and confirmingScrap then
						confirmingScrap = nil
						WorkbenchController.refresh()
					end
				end)
			end
			WorkbenchController.refresh()
		end)
	end
end

function WorkbenchController.refresh()
	if not gui then
		return
	end
	local owned = ownedWeapons()
	if not table.find(owned, selectedWeapon) then
		selectedWeapon = owned[1] or Combat.starterWeaponId
	end
	local collection = AttachmentUtil.forPlayer(player)
	renderWeapons(collection)
	renderSlots(collection)
	renderInventory(collection)
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "Workbench"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Enabled = false

	local menu = UiKit.menuBoard(gui, Lobby.workbenchMenuSize)

	local title = newLabel(menu, "Werkbank", Theme.fonts.title, 44, colors.gold)
	title.Position = UDim2.fromOffset(PADDING, 10)
	title.Size = UDim2.fromOffset(300, 46)
	local hint = newLabel(menu, "Zet attachments op je wapens: elk slot past één attachment van dat soort.", Theme.fonts.body, 19, colors.text)
	hint.Position = UDim2.fromOffset(250, 24)
	hint.Size = UDim2.new(1, -(250 + 270), 0, 24)
	local catalog = newButton(menu, "Alle attachments", 20)
	catalog.Name = "Catalog"
	catalog.AnchorPoint = Vector2.new(1, 0)
	catalog.Position = UDim2.new(1, -40, 0, 16)
	catalog.Size = UDim2.fromOffset(210, 40)
	catalog.Activated:Connect(function()
		local from = openedAt
		AttachmentCatalog.open(function()
			-- Back to the workbench, still closing when you walk away from where it opened.
			WorkbenchController.refresh()
			MenuStack.open(MENU_NAME)
			openedAt = from
		end)
	end)

	UiKit.closeButton(menu, function()
		MenuStack.close(MENU_NAME)
	end)

	local top = HEADER_HEIGHT + 6
	local weaponsHeader = newLabel(menu, "Wapens", Theme.fonts.title, 22, colors.text)
	weaponsHeader.Position = UDim2.fromOffset(PADDING, top)
	weaponsHeader.Size = UDim2.fromOffset(WEAPON_COLUMN, 28)
	weaponList = newList(menu, UDim2.fromOffset(PADDING, top + 34), UDim2.new(0, WEAPON_COLUMN, 1, -(top + 34 + PADDING)))

	local middleX = PADDING + WEAPON_COLUMN + PADDING
	weaponTitle = newLabel(menu, "", Theme.fonts.title, 22, colors.text)
	weaponTitle.Position = UDim2.fromOffset(middleX, top)
	weaponTitle.Size = UDim2.fromOffset(SLOT_COLUMN, 28)
	slotsFrame = Instance.new("Frame")
	slotsFrame.Name = "Slots"
	slotsFrame.BackgroundTransparency = 1
	slotsFrame.Position = UDim2.fromOffset(middleX, top + 34)
	slotsFrame.Size = UDim2.fromOffset(SLOT_COLUMN, SLOTS_HEIGHT)
	slotsFrame.Parent = menu
	-- Stats in two columns under the seven slots.
	local statsTop = top + 34 + SLOTS_HEIGHT + 4
	local function statsColumn(x: number): TextLabel
		local label = newLabel(menu, "", Theme.fonts.body, 17, colors.text)
		label.RichText = true
		label.TextYAlignment = Enum.TextYAlignment.Top
		label.TextTruncate = Enum.TextTruncate.None
		label.Position = UDim2.fromOffset(x, statsTop)
		label.Size = UDim2.new(0, SLOT_COLUMN / 2 - 6, 1, -(statsTop + PADDING))
		label.LineHeight = 1.05
		return label
	end
	statsLabel = statsColumn(middleX)
	statsLabelRight = statsColumn(middleX + SLOT_COLUMN / 2 + 6)

	local rightX = middleX + SLOT_COLUMN + PADDING
	inventoryTitle = newLabel(menu, "", Theme.fonts.title, 22, colors.text)
	inventoryTitle.Position = UDim2.fromOffset(rightX, top)
	inventoryTitle.Size = UDim2.new(1, -(rightX + PADDING), 0, 28)
	inventoryList = newList(menu, UDim2.fromOffset(rightX, top + 34), UDim2.new(1, -(rightX + PADDING), 1, -(top + 34 + PADDING)))

	UiKit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")

	MenuStack.register(MENU_NAME, function(visible: boolean)
		gui.Enabled = visible
		if visible then
			UiKit.popIn(menu)
		else
			openedAt = nil
			confirmingScrap = nil
		end
	end)
end

local function rootPosition(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

function WorkbenchController:Start()
	build()
	WorkbenchController.refresh()
	Remotes.get("OpenWorkbench").OnClientEvent:Connect(function()
		WorkbenchController.refresh()
		openedAt = rootPosition()
		MenuStack.open(MENU_NAME)
	end)
	player:GetAttributeChangedSignal(PlayerAttr.AttachmentData):Connect(WorkbenchController.refresh)
	player:GetAttributeChangedSignal(PlayerAttr.OwnedWeapons):Connect(WorkbenchController.refresh)
	-- Walking away closes the menu.
	RunService.Heartbeat:Connect(function()
		local from = openedAt
		local position = rootPosition()
		if from and position and (position - from).Magnitude > Lobby.workbenchCloseDistance then
			MenuStack.close(MENU_NAME)
		end
	end)
end

return WorkbenchController
