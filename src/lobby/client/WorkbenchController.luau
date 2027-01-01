--!strict
-- The workbench menu (lobby). Opens when the server sends "OpenWorkbench" (prompt at the bench).
-- The pegboard above the bench: the chosen weapon in the middle with its seven slots around it and its
--   stats before → after. Right: the chest (attachments not on a weapon), best rarity first, with
--   "Opzetten" and "Ontmantel" (click twice to confirm). Below: your weapons.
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
local SceneKit = require(ReplicatedStorage.Shared.SceneKit)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiImages = require(ReplicatedStorage.Shared.Config.UiImages)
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
local WEAPON_CARD = Vector2.new(143, 76)
local VIEW = { x = 206, y = 176, width = 474, height = 218 } -- the weapon on the pegboard
local SLOT = Vector2.new(150, 74) -- the hollow for an attachment; its paper hangs below it
local SLOT_PAPER, SLOT_GAP = 56, 6
-- Where each slot is, and the place on the weapon its dotted line goes to (pixels of the board). `beside`:
-- the paper hangs next to a narrow hollow.
local SLOT_PLACES: { [string]: { x: number, y: number, to: Vector2, beside: boolean? } } = {
	Stock = { x = 30, y = 80, to = Vector2.new(262, 262) },
	RearGrip = { x = 30, y = 244, to = Vector2.new(352, 322) },
	Magazine = { x = 30, y = 408, to = Vector2.new(440, 330) },
	Foregrip = { x = 330, y = 80, to = Vector2.new(520, 300), beside = true },
	Sight = { x = 694, y = 80, to = Vector2.new(440, 232) },
	Barrel = { x = 694, y = 244, to = Vector2.new(640, 262) },
	Laser = { x = 694, y = 408, to = Vector2.new(560, 290) },
}
local CHEST_X = 906 -- the panel on the right, inside its frame
local CHEST_WIDTH = 314
local ITEM_ROW = 106
local SMALL_BUTTON = Vector2.new(112, 30)
local SIDE = math.rad(90) -- the weapon from the side, muzzle to the right
local WEAPON_PICTURE = Vector2.new(112, 46) -- the weapon on its card
local SLOT_PICTURE = Vector2.new(84, 66) -- an attachment in a slot
local ITEM_PICTURE = Vector2.new(66, 56) -- and in the chest
local TIER_BADGE = 38 -- width of a tier letter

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
local slotsFrame: Frame -- as large as the board
local statsLabel: TextLabel
local statsLabelRight: TextLabel -- second column of the stats
local weaponTitle: TextLabel
local weaponTier: TextLabel
local setLabel: TextLabel -- how many slots are filled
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
		local card = PostKit.card(weaponList, weaponId, UDim2.new(), UDim2.fromOffset(WEAPON_CARD.X, WEAPON_CARD.Y))
		card.LayoutOrder = index
		SceneKit.chooseTab(card, weaponId == selectedWeapon)
		local name = line(card, "Name", Weapons[weaponId].displayName, 14, colors.ink, UDim2.fromOffset(6, 2), UDim2.new(1, -12, 0, 18))
		name.TextXAlignment = Enum.TextXAlignment.Center
		ModelThumb.weapon(card, collection, weaponId, UDim2.fromOffset((WEAPON_CARD.X - WEAPON_PICTURE.X) / 2, 20), WEAPON_PICTURE)
		local tierId = collection.tiers[weaponId]
		if tierId then
			PostKit.tierBadge(card, tierId, WeaponTiers.list[tierId].color, UDim2.new(0, 6, 1, -23), UDim2.fromOffset(TIER_BADGE, 18)).ZIndex = 3
		end
		-- A stone in the colour of the best attachment on it.
		local best = AttachmentUtil.bestRarity(collection, weaponId)
		if best then
			PostKit.gem(card, UDim2.new(1, -14, 1, -14), 18, Attachments.rarities[best].color)
		end
		card.Activated:Connect(function()
			selectedWeapon = weaponId
			WorkbenchController.refresh()
		end)
	end
end

-- The weapon on the pegboard, with what is on it; loads its model the first time.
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
	PostKit.sway(preview)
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
	for _, slotId in Attachments.slotOrder do
		local place = SLOT_PLACES[slotId]
		local attachment = onWeapon[slotId]
		local width = if place.beside then SLOT.Y else SLOT.X
		local hollow = PostKit.hollow(slotsFrame, slotId, UDim2.fromOffset(place.x, place.y), UDim2.fromOffset(width, SLOT.Y))
		hollow.BackgroundTransparency = 0.78
		local from = if place.beside then Vector2.new(place.x + width / 2, place.y + SLOT.Y)
			else Vector2.new(if place.x < VIEW.x then place.x + width else place.x, place.y + SLOT.Y / 2)
		SceneKit.dotted(slotsFrame, from, place.to).ImageTransparency = if attachment then 0 else 0.55

		-- A click on a slot shows what fits in it.
		local press = Instance.new("TextButton")
		press.Name = "Choose"
		press.Text = ""
		press.BackgroundTransparency = 1
		press.Size = if place.beside then UDim2.new(1, SLOT_GAP + SLOT.X, 1, 0) else UDim2.new(1, 0, 1, SLOT_GAP + SLOT_PAPER)
		press.ZIndex = 4
		press.Parent = hollow
		press.Activated:Connect(function()
			chooseKind(slotId)
		end)

		local paper = PostKit.tile(
			slotsFrame,
			`{slotId}Paper`,
			if place.beside then UDim2.fromOffset(place.x + width + SLOT_GAP, place.y + 8) else UDim2.fromOffset(place.x, place.y + SLOT.Y + SLOT_GAP),
			UDim2.fromOffset(SLOT.X, SLOT_PAPER),
			if chosenKind == slotId then colors.note else colors.card
		)
		local key = `{selectedWeapon}/{slotId}`
		local id = if attachment then attachment.id else ""
		if attachment then
			PostKit.stripe(paper, AttachmentUtil.color(attachment), 6)
			ModelThumb.attachment(hollow, attachment, UDim2.fromOffset((width - SLOT_PICTURE.X) / 2, 4), SLOT_PICTURE)
			PostKit.tierBadge(hollow, AttachmentUtil.tierOf(attachment), AttachmentUtil.tierColor(attachment), UDim2.fromOffset(4, 4), UDim2.fromOffset(TIER_BADGE - 4, 18)).ZIndex = 3
			line(paper, "Title", AttachmentUtil.title(attachment), 14, colors.ink, UDim2.fromOffset(12, 2), UDim2.new(1, -16, 0, 19))
			local bonus = PostKit.paragraph(paper, "Bonus", 13, colors.green, UDim2.fromOffset(12, 21), UDim2.new(1, -16, 0, 32))
			bonus.Text = AttachmentUtil.describe(attachment)
			local off = PostKit.button(
				if place.beside then slotsFrame else hollow,
				"Unequip",
				"Afhalen",
				if place.beside then UDim2.fromOffset(place.x + width + SLOT_GAP, place.y + SLOT_PAPER + 14) else UDim2.new(1, -60, 1, -21),
				UDim2.fromOffset(58, 19)
			)
			off.TextSize = 12
			off.ZIndex = 5
			off.Activated:Connect(function()
				Remotes.get("UnequipAttachment"):FireServer(selectedWeapon, slotId)
			end)
			if shownSlots[key] and shownSlots[key] ~= id then
				SoundPlayer.play("Equip")
				UiKit.flash(hollow, AttachmentUtil.color(attachment))
			end
		else
			line(paper, "Title", Attachments.slots[slotId].displayName, 15, colors.ink, UDim2.fromOffset(12, 6), UDim2.new(1, -16, 0, 20))
			line(paper, "Empty", "Leeg", 14, colors.inkMuted, UDim2.fromOffset(12, 28), UDim2.new(1, -16, 0, 18))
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
	-- As many lines as on the left, so both columns grow the same on a phone.
	statsLabelRight.Text = table.concat(lines, "\n", half + 1) .. string.rep("\n ", half * 2 - #lines)
	weaponTitle.Text = base.displayName
	local tierId = collection.tiers[selectedWeapon]
	weaponTier.Visible = tierId ~= nil
	if tierId then
		weaponTier.Text = tierId
		weaponTier.BackgroundColor3 = WeaponTiers.list[tierId].color
	end
	local filled, all = AttachmentUtil.setCount(collection, selectedWeapon), #Attachments.slotOrder
	local bonus = `+{math.round(Attachments.setBonus * 100)}% schade`
	setLabel.Text = if filled >= all then `Volle set! {bonus}` else `Volle set: {bonus} ({filled}/{all})`
	setLabel.BackgroundColor3 = if filled >= all then colors.gold else colors.paperDark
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
		PostKit.stripe(card, AttachmentUtil.color(attachment), 7)
		ModelThumb.attachment(card, attachment, UDim2.fromOffset(12, 5), ITEM_PICTURE)
		local textX = 18 + ITEM_PICTURE.X
		PostKit.tierBadge(card, AttachmentUtil.tierOf(attachment), AttachmentUtil.tierColor(attachment), UDim2.fromOffset(textX, 7), UDim2.fromOffset(TIER_BADGE, 20))
		line(card, "Title", AttachmentUtil.title(attachment), 16, colors.ink, UDim2.fromOffset(textX + TIER_BADGE + 6, 7), UDim2.new(1, -textX - TIER_BADGE - 12, 0, 20))
		local bonus = PostKit.paragraph(card, "Bonus", 14, colors.green, UDim2.fromOffset(textX, 30), UDim2.new(1, -textX - 8, 0, 34))
		bonus.Text = AttachmentUtil.describe(attachment)

		-- "Opzetten" on the chosen weapon; says "Wisselen" when that slot is taken.
		local buttonY = ITEM_ROW - SMALL_BUTTON.Y - 8
		local equip = PostKit.button(card, "Equip", if onWeapon[attachment.slot] then "Wisselen" else "Opzetten", UDim2.fromOffset(15, buttonY), UDim2.fromOffset(SMALL_BUTTON.X, SMALL_BUTTON.Y), colors.red)
		equip.TextSize = 16
		equip.Activated:Connect(function()
			Remotes.get("EquipAttachment"):FireServer(selectedWeapon, attachment.id)
		end)

		local coins = AttachmentUtil.scrapCoins(attachment)
		if attachment.bound then
			line(card, "Bound", "Uit je pakket", 15, colors.inkMuted, UDim2.new(1, -SMALL_BUTTON.X - 4, 0, buttonY + 5), UDim2.fromOffset(SMALL_BUTTON.X, 20))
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

	local menu = SceneKit.board(gui, UiImages.scenes.Workshop)
	SceneKit.sign(menu, "Werkbank", 437, 4, 320)
	PostKit.closeButton(menu, function()
		MenuStack.close(MENU_NAME)
	end)

	-- The pegboard
	slotsFrame = Instance.new("Frame")
	slotsFrame.Name = "Slots"
	slotsFrame.BackgroundTransparency = 1
	slotsFrame.Size = UDim2.fromScale(1, 1)
	slotsFrame.Parent = menu
	preview = ModelWindow.new(menu, "Weapon")
	preview.Position = UDim2.fromOffset(VIEW.x, VIEW.y)
	preview.Size = UDim2.fromOffset(VIEW.width, VIEW.height)
	preview.ZIndex = 2

	local stats = PostKit.tile(menu, "Stats", UDim2.fromOffset(VIEW.x - 4, VIEW.y + VIEW.height + 4), UDim2.fromOffset(VIEW.width, 166))
	weaponTitle = PostKit.text(stats, "WeaponTitle", "", 22, colors.red, true)
	weaponTitle.Position = UDim2.fromOffset(16, 5)
	weaponTitle.Size = UDim2.new(1, -84, 0, 28)
	weaponTier = PostKit.tierBadge(stats, "F", colors.inkMuted, UDim2.new(1, -60, 0, 8), UDim2.fromOffset(48, 22))
	local function statsColumn(name: string, x: number): TextLabel
		local label = PostKit.paragraph(stats, name, 16, colors.ink, UDim2.new(x, 16, 0, 34), UDim2.new(0.5, -18, 0, 94))
		label.RichText = true
		return label
	end
	statsLabel = statsColumn("Left", 0)
	statsLabelRight = statsColumn("Right", 0.5)
	setLabel = PostKit.text(stats, "Set", "", 16, colors.ink)
	setLabel.TextXAlignment = Enum.TextXAlignment.Center
	setLabel.BackgroundTransparency = 0
	setLabel.BorderSizePixel = 0
	setLabel.Position = UDim2.new(0, 14, 1, -36)
	setLabel.Size = UDim2.new(1, -28, 0, 26)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, Theme.post.corner)
	corner.Parent = setLabel

	-- The chest
	inventoryTitle = PostKit.text(menu, "InventoryTitle", "", 20, colors.goldText, true)
	inventoryTitle.Position = UDim2.fromOffset(CHEST_X, 62)
	inventoryTitle.Size = UDim2.fromOffset(CHEST_WIDTH - 116, 32)
	AttachmentSort.button(menu, UDim2.fromOffset(CHEST_X + CHEST_WIDTH - 110, 62), UDim2.fromOffset(108, 30), function()
		WorkbenchController.refresh()
	end)
	inventoryList = PostKit.list(menu, "Inventory", UDim2.fromOffset(CHEST_X - 4, 100), UDim2.fromOffset(CHEST_WIDTH + 12, 416))
	local catalog = PostKit.button(menu, "Catalog", "Alle attachments", UDim2.fromOffset(CHEST_X, 524), UDim2.fromOffset(CHEST_WIDTH, 36))
	catalog.TextSize = 18
	catalog.Activated:Connect(function()
		local from = openedAt
		AttachmentCatalog.open(function()
			-- Back to the workbench, still closing when you walk away from where it opened.
			WorkbenchController.refresh()
			MenuStack.open(MENU_NAME)
			openedAt = from
		end)
	end)

	weaponList = SceneKit.row(menu, "Weapons", UDim2.fromOffset(12, 594), UDim2.fromOffset(1216, 98), 8)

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
