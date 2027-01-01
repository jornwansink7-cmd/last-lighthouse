--!strict
-- The workbench menu (lobby). Opens when the server sends "OpenWorkbench" (prompt at the bench).
-- A work surface. Left: your weapons. Middle: a photo of the chosen weapon with its attachments, its
--   seven slots and its stats before → after. Right: the inventory (attachments not on a weapon), best
--   rarity first, with "Opzetten" and "Ontmantel" (click twice to confirm).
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
local ModelThumb = require(ReplicatedStorage.Shared.ModelThumb)
local ModelWindow = require(ReplicatedStorage.Shared.ModelWindow)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local Viewmodel = require(ReplicatedStorage.Shared.Config.Viewmodel)
local WeaponModels = require(ReplicatedStorage.Shared.WeaponModels)
local WeaponTiers = require(ReplicatedStorage.Shared.Config.WeaponTiers)
local AttachmentSort = require(script.Parent.AttachmentSort)
local AttachmentCatalog = require(script.Parent.AttachmentCatalog)
local WeaponUtil = require(ReplicatedStorage.Shared.WeaponUtil)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.post.colors

local MENU_NAME = "Workbench"
local EDGE, GAP = 20, 14 -- pixels at the sides and between the columns
local TOP = 104 -- where the columns start, under the name plate and the column titles
local WEAPON_COLUMN = 186
local MIDDLE_COLUMN = 540
local WEAPON_ROW = 82
local PHOTO_HEIGHT = 154
local SLOT_COLUMNS = 2
local SLOT_SIZE = Vector2.new(266, 66)
local SLOT_GAP = 8
local ITEM_ROW = 98
local SMALL_BUTTON = Vector2.new(112, 32)
local SIDE = math.rad(90) -- the weapon from the side, muzzle to the right
local WEAPON_PICTURE, WEAPON_PICTURE_X = Vector2.new(118, 50), 52 -- the weapon on its card in the list
local SLOT_PICTURE = Vector2.new(58, 36) -- an attachment in a slot
local ITEM_PICTURE = Vector2.new(62, 48) -- and in the chest
local TIER_BADGE = 38 -- width of the tier letter in front of an attachment's name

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
	{ label = "Schade", get = function(w) return w.damage end, format = function(v) return UiKit.formatNumber(v + 0.5) end, lowerIsBetter = false },
	{ label = "Vuursnelheid", get = function(w) return w.fireRate end, format = function(v) return `{trim(v, 2)}/s` end, lowerIsBetter = false },
	{ label = "Magazijn", get = function(w) return w.magazineSize end, format = function(v) return trim(v, 0) end, lowerIsBetter = false },
	{ label = "Herlaadtijd", get = function(w) return w.reloadTime end, format = function(v) return `{trim(v, 2)} s` end, lowerIsBetter = true },
	{ label = "Spreiding", get = function(w) return w.spread end, format = function(v) return `{trim(v, 2)}°` end, lowerIsBetter = true },
	{ label = "Spreiding (richten)", get = function(w) return w.aimSpread end, format = function(v) return `{trim(v, 2)}°` end, lowerIsBetter = true },
	{ label = "Bereik", get = function(w) return w.range end, format = function(v) return `{trim(v, 0)} studs` end, lowerIsBetter = false },
	{ label = "Terugslag", get = function(w) return w.recoil end, format = function(v) return `{trim(v * 100, 0)}%` end, lowerIsBetter = true },
	{ label = "Kritiek", get = function(w) return w.critChance end, format = function(v) return `{trim(v * 100, 0)}%` end, lowerIsBetter = false },
}

local WorkbenchController = {}

local gui: ScreenGui
local weaponList: ScrollingFrame
local slotsFrame: Frame
local statsLabel: TextLabel
local statsLabelRight: TextLabel -- second column of the stats
local weaponTitle: TextLabel
local setLabel: TextLabel -- how many slots are filled, next to the last slot
local photo: Frame
local preview: ViewportFrame
local shownWeapon = "" -- what the photo shows
local inventoryTitle: TextLabel
local inventoryList: ScrollingFrame
local chosenKind: string? = nil -- slot id: only these attachments in the list on the right; nil = all
local selectedWeapon = Combat.starterWeaponId
local openedAt: Vector3? = nil
local confirmingScrap: string? = nil -- attachment id waiting for the second click
local confirmToken = 0
local shownSlots: { [string]: string } = {} -- weapon/slot -> attachment id shown last, to flash a new one

-- One line of text; too long texts end in "...".
local function line(parent: Instance, name: string, text: string, size: number, color: Color3, position: UDim2, area: UDim2): TextLabel
	local label = PostKit.text(parent, name, text, size, color)
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Position = position
	label.Size = area
	return label
end

-- A stripe in the rarity colour at the left of a card, the tier letter and the name; `free` pixels on
-- the right stay free for the picture.
local function drawTitle(card: Frame, attachment: AttachmentUtil.Attachment, y: number, free: number)
	PostKit.stripe(card, AttachmentUtil.color(attachment), 7)
	PostKit.tierBadge(card, AttachmentUtil.tierOf(attachment), AttachmentUtil.tierColor(attachment), UDim2.fromOffset(15, y), UDim2.fromOffset(TIER_BADGE, 20))
	line(card, "Title", AttachmentUtil.title(attachment), 17, colors.ink, UDim2.fromOffset(21 + TIER_BADGE, y), UDim2.new(1, -28 - TIER_BADGE - free, 0, 20))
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
	PostKit.clear(weaponList)
	for index, weaponId in ownedWeapons() do
		local card = PostKit.card(weaponList, weaponId, UDim2.new(), UDim2.new(1, 0, 0, WEAPON_ROW))
		card.LayoutOrder = index
		PostKit.choose(card, weaponId == selectedWeapon)
		line(card, "Name", Weapons[weaponId].displayName, 17, colors.ink, UDim2.fromOffset(10, 5), UDim2.new(1, -40, 0, 22))
		local tierId = collection.tiers[weaponId]
		if tierId then
			PostKit.tierBadge(card, tierId, WeaponTiers.list[tierId].color, UDim2.fromOffset(10, WEAPON_ROW - 26), UDim2.fromOffset(TIER_BADGE, 19))
		end
		ModelThumb.weapon(card, collection, weaponId, UDim2.fromOffset(WEAPON_PICTURE_X, 26), WEAPON_PICTURE)
		-- A stone in the colour of the best attachment on it.
		local best = AttachmentUtil.bestRarity(collection, weaponId)
		if best then
			PostKit.gem(card, UDim2.new(1, -16, 0, 16), 20, Attachments.rarities[best].color)
		end
		card.Activated:Connect(function()
			selectedWeapon = weaponId
			WorkbenchController.refresh()
		end)
	end
end

-- The weapon on the photo, with what is on it; loads its model the first time.
local function renderPhoto(collection: AttachmentUtil.Collection)
	if not gui.Enabled then
		return
	end
	local weaponId = selectedWeapon
	local worn = AttachmentUtil.onWeapon(collection, weaponId)
	local tierId = collection.tiers[weaponId]
	local isLoaded = WeaponModels.isLoaded(weaponId)
	local ids: { string } = {}
	for slotId, attachment in worn do
		table.insert(ids, `{slotId}={attachment.id}`)
	end
	table.sort(ids)
	local key = `{weaponId}:{tierId}:{isLoaded}:{collection.skins[weaponId]}:{table.concat(ids, ",")}`
	if key == shownWeapon then
		return
	end
	shownWeapon = key
	ModelWindow.show(preview, ModelWindow.fromPieces(WeaponModels.build(weaponId, tierId, worn, collection.skins[weaponId])), SIDE, 0.25)
	PostKit.sway(photo)
	if not isLoaded then
		task.spawn(function()
			if WeaponModels.load(weaponId, Viewmodel.loadTimeout) and selectedWeapon == weaponId then
				WorkbenchController.refresh()
			end
		end)
	end
end

-- Shows only this kind in the list on the right, or everything again.
local function chooseKind(slotId: string?)
	chosenKind = if chosenKind == slotId then nil else slotId
	inventoryList.CanvasPosition = Vector2.zero
	WorkbenchController.refresh()
end

local function renderSlots(collection: AttachmentUtil.Collection)
	PostKit.clear(slotsFrame)
	local onWeapon = AttachmentUtil.onWeapon(collection, selectedWeapon)
	for index, slotId in Attachments.slotOrder do
		local column, row = (index - 1) % SLOT_COLUMNS, (index - 1) // SLOT_COLUMNS
		local attachment = onWeapon[slotId]
		-- An empty slot is a hollow in the wood, an attachment lies on it as a card.
		local place = UDim2.fromOffset(column * (SLOT_SIZE.X + SLOT_GAP), row * (SLOT_SIZE.Y + SLOT_GAP))
		local area = UDim2.fromOffset(SLOT_SIZE.X, SLOT_SIZE.Y)
		local card = if attachment then PostKit.tile(slotsFrame, slotId, place, area) else PostKit.hollow(slotsFrame, slotId, place, area)
		line(card, "Slot", Attachments.slots[slotId].displayName, 14, if attachment then colors.inkMuted else colors.cream, UDim2.fromOffset(15, 3), UDim2.new(1, -110, 0, 18))

		-- A click on a slot shows what fits in it.
		local press = Instance.new("TextButton")
		press.Name = "Choose"
		press.Text = ""
		press.BackgroundTransparency = 1
		press.Size = UDim2.fromScale(1, 1)
		press.ZIndex = 4
		press.Parent = card
		press.Activated:Connect(function()
			chooseKind(slotId)
		end)
		if chosenKind == slotId then
			UiKit.border(press, colors.red, 3)
		end

		local key = `{selectedWeapon}/{slotId}`
		local id = if attachment then attachment.id else ""
		if attachment then
			drawTitle(card, attachment, 26, SLOT_PICTURE.X)
			ModelThumb.attachment(card, attachment, UDim2.new(1, -SLOT_PICTURE.X - 4, 0, 27), SLOT_PICTURE)
			line(card, "Bonus", AttachmentUtil.describe(attachment), 14, colors.ink, UDim2.fromOffset(15, 47), UDim2.new(1, -20 - SLOT_PICTURE.X, 0, 16))
			local off = PostKit.button(card, "Unequip", "Afhalen", UDim2.new(1, -82, 0, 3), UDim2.fromOffset(76, 18))
			off.TextSize = 13
			off.ZIndex = 5
			off.Activated:Connect(function()
				Remotes.get("UnequipAttachment"):FireServer(selectedWeapon, slotId)
			end)
			if shownSlots[key] and shownSlots[key] ~= id then
				SoundPlayer.play("Equip")
				UiKit.flash(card, AttachmentUtil.color(attachment))
			end
		else
			line(card, "Empty", "Leeg", 17, colors.creamMuted, UDim2.fromOffset(15, 26), UDim2.new(1, -30, 0, 22))
		end
		shownSlots[key] = id
	end

	-- Stats: base → with attachments (green when better).
	local base = WeaponUtil.atTier(selectedWeapon, collection.tiers[selectedWeapon])
	local current = AttachmentUtil.stats(collection, selectedWeapon)
	local lines: { string } = {}
	local hex = colors.green:ToHex()
	for _, stat in STAT_LINES do
		local before, after = stat.get(base), stat.get(current)
		local text = `{stat.label}: {stat.format(before)}`
		if math.abs(after - before) > 1e-6 then
			text ..= `  →  <font color="#{hex}">{stat.format(after)}</font>`
		end
		table.insert(lines, text)
	end
	local half = math.ceil(#lines / 2)
	statsLabel.Text = table.concat(lines, "\n", 1, half)
	statsLabelRight.Text = table.concat(lines, "\n", half + 1)
	weaponTitle.Text = base.displayName
	local filled, all = AttachmentUtil.setCount(collection, selectedWeapon), #Attachments.slotOrder
	local bonus = `+{math.round(Attachments.setBonus * 100)}% schade`
	setLabel.Text = if filled >= all then `Volle set! {bonus}` else `Volle set: {bonus} ({filled}/{all})`
	setLabel.TextColor3 = if filled >= all then colors.note else colors.creamMuted
end

local function renderInventory(collection: AttachmentUtil.Collection)
	PostKit.clear(inventoryList)
	local items: { AttachmentUtil.Attachment } = {}
	for _, attachment in AttachmentUtil.inventory(collection) do
		if chosenKind == nil or attachment.slot == chosenKind then
			table.insert(items, attachment)
		end
	end
	AttachmentSort.apply(items)
	if chosenKind then
		local all = PostKit.button(inventoryList, "ShowAll", `{Attachments.slots[chosenKind].displayName}  {#items}  ·  Alles tonen`, UDim2.new(), UDim2.new(1, 0, 0, 36))
		all.TextSize = 16
		all.Activated:Connect(function()
			chooseKind(nil)
		end)
	end
	inventoryTitle.Text = `In je kist  {AttachmentUtil.inventoryCount(collection)}/{player:GetAttribute(PlayerAttr.InventoryLimit) or Attachments.inventoryLimit}`
	if #items == 0 then
		local empty = PostKit.paper(inventoryList, "Empty", UDim2.new(), UDim2.new(1, 0, 0, 84))
		local label = PostKit.paragraph(empty, "Text", 16, colors.ink, UDim2.fromOffset(14, 12), UDim2.new(1, -28, 1, -20))
		label.Text = `Nog geen {if chosenKind then string.lower(Attachments.slots[chosenKind].displayName) else "attachments"} in je kist. Win een potje Verdedigen om er een te krijgen.`
		return
	end
	local onWeapon = AttachmentUtil.onWeapon(collection, selectedWeapon)
	for index, attachment in items do
		local card = PostKit.tile(inventoryList, `Item{attachment.id}`, UDim2.new(), UDim2.new(1, 0, 0, ITEM_ROW))
		card.LayoutOrder = index
		drawTitle(card, attachment, 9, ITEM_PICTURE.X)
		ModelThumb.attachment(card, attachment, UDim2.new(1, -ITEM_PICTURE.X - 8, 0, 5), ITEM_PICTURE)
		line(card, "Bonus", AttachmentUtil.describe(attachment), 15, colors.ink, UDim2.fromOffset(15, 34), UDim2.new(1, -24 - ITEM_PICTURE.X, 0, 18))

		-- "Opzetten" on the chosen weapon; says "Wisselen" when that slot is taken.
		local buttonY = ITEM_ROW - SMALL_BUTTON.Y - 8
		local equip = PostKit.button(card, "Equip", if onWeapon[attachment.slot] then "Wisselen" else "Opzetten", UDim2.fromOffset(15, buttonY), UDim2.fromOffset(SMALL_BUTTON.X, SMALL_BUTTON.Y), colors.red)
		equip.TextSize = 16
		equip.Activated:Connect(function()
			Remotes.get("EquipAttachment"):FireServer(selectedWeapon, attachment.id)
		end)

		local coins = AttachmentUtil.scrapCoins(attachment)
		if attachment.bound then
			line(card, "Bound", "Uit je pakket", 15, colors.inkMuted, UDim2.new(1, -SMALL_BUTTON.X - 4, 0, buttonY + 6), UDim2.fromOffset(SMALL_BUTTON.X, 20))
			continue
		end
		local confirming = confirmingScrap == attachment.id
		local scrap = PostKit.button(card, "Scrap", if confirming then `Zeker? +{UiKit.formatNumber(coins)}` else `Ontmantel +{UiKit.formatNumber(coins)}`, UDim2.new(1, -8, 0, buttonY), UDim2.new(1, -SMALL_BUTTON.X - 31, 0, SMALL_BUTTON.Y), if confirming then colors.green else colors.enamel)
		scrap.AnchorPoint = Vector2.new(1, 0)
		scrap.TextSize = 15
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
	renderPhoto(collection)
	renderSlots(collection)
	renderInventory(collection)
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "Workbench"
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Enabled = false

	local menu, surface = PostKit.workSurface(gui, Lobby.workbenchMenuSize, "Werkbank", 200)
	local catalog = PostKit.button(surface, "Catalog", "Alle attachments", UDim2.fromOffset(EDGE + 212, 14), UDim2.fromOffset(200, 46))
	catalog.Activated:Connect(function()
		local from = openedAt
		AttachmentCatalog.open(function()
			-- Back to the workbench, still closing when you walk away from where it opened.
			WorkbenchController.refresh()
			MenuStack.open(MENU_NAME)
			openedAt = from
		end)
	end)
	PostKit.closeButton(menu, function()
		MenuStack.close(MENU_NAME)
	end)

	local function heading(name: string, text: string, x: number, width: UDim): TextLabel
		local label = PostKit.text(surface, name, text, 20, colors.cream, true)
		label.Position = UDim2.fromOffset(x, TOP - 34)
		label.Size = UDim2.new(width, UDim.new(0, 30))
		return label
	end
	heading("WeaponsTitle", "Wapens", EDGE, UDim.new(0, WEAPON_COLUMN))
	weaponList = PostKit.list(surface, "Weapons", UDim2.fromOffset(EDGE - 4, TOP - 4), UDim2.new(0, WEAPON_COLUMN + 8, 1, -TOP - 10))

	local middleX = EDGE + WEAPON_COLUMN + GAP
	weaponTitle = heading("WeaponTitle", "", middleX, UDim.new(0, MIDDLE_COLUMN))
	local window: Frame
	photo, window = PostKit.photo(surface, "Photo", UDim2.fromOffset(middleX, TOP), UDim2.fromOffset(MIDDLE_COLUMN, PHOTO_HEIGHT))
	preview = ModelWindow.new(window, "Weapon")
	preview.Size = UDim2.fromScale(1, 1)

	local slotRows = math.ceil(#Attachments.slotOrder / SLOT_COLUMNS)
	local slotsTop = TOP + PHOTO_HEIGHT + 10
	local slotsHeight = slotRows * (SLOT_SIZE.Y + SLOT_GAP)
	slotsFrame = UiKit.frame(surface, "Slots", colors.paper, UDim2.fromOffset(middleX, slotsTop), UDim2.fromOffset(MIDDLE_COLUMN, slotsHeight))
	slotsFrame.BackgroundTransparency = 1
	-- The free place after the last slot.
	local hint = PostKit.paragraph(surface, "Hint", 15, colors.cream, UDim2.fromOffset(middleX + SLOT_SIZE.X + SLOT_GAP + 10, slotsTop + (slotRows - 1) * (SLOT_SIZE.Y + SLOT_GAP) + 26), UDim2.fromOffset(SLOT_SIZE.X - 20, 40))
	setLabel = line(surface, "Set", "", 17, colors.cream, UDim2.fromOffset(middleX + SLOT_SIZE.X + SLOT_GAP + 10, slotsTop + (slotRows - 1) * (SLOT_SIZE.Y + SLOT_GAP) + 3), UDim2.fromOffset(SLOT_SIZE.X - 20, 22))
	hint.Text = "Klik op een vak om alleen dat soort in je kist te zien."

	-- Stats in two columns on a sheet under the seven slots.
	local stats = PostKit.paper(surface, "Stats", UDim2.fromOffset(middleX, slotsTop + slotsHeight), UDim2.new(0, MIDDLE_COLUMN, 1, -(slotsTop + slotsHeight + 12)))
	local function statsColumn(name: string, x: number): TextLabel
		local label = PostKit.paragraph(stats, name, 17, colors.ink, UDim2.new(x, 15, 0, 8), UDim2.new(0.5, -20, 1, -12))
		label.RichText = true
		return label
	end
	statsLabel = statsColumn("Left", 0)
	statsLabelRight = statsColumn("Right", 0.5)

	local rightX = middleX + MIDDLE_COLUMN + GAP
	inventoryTitle = heading("InventoryTitle", "", rightX, UDim.new(1, -(rightX + EDGE)))
	AttachmentSort.button(surface, UDim2.new(1, -EDGE - 112, 0, TOP - 38), UDim2.fromOffset(112, 30), function()
		WorkbenchController.refresh()
	end)
	inventoryList = PostKit.list(surface, "Inventory", UDim2.fromOffset(rightX - 4, TOP - 4), UDim2.new(1, -(rightX + 8), 1, -TOP - 10))

	gui.Parent = player:WaitForChild("PlayerGui")

	MenuStack.register(MENU_NAME, function(visible: boolean)
		gui.Enabled = visible
		if visible then
			renderPhoto(AttachmentUtil.forPlayer(player))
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
	player:GetAttributeChangedSignal(PlayerAttr.InventoryLimit):Connect(WorkbenchController.refresh)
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
