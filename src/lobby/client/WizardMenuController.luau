--!strict
-- The wizard's menu in the tower on the cliff. Opens when the server sends "OpenWizard" (prompt
-- "Betoveren" at the wizard).
--   Left: all your attachments (also those on a weapon), best first, with their enchantments.
--   Right: the chosen one, its places (1, a Mythic 2) with what is in them and a button to empty a
--   full one, the button "Betoveren" with its price in Schroot, and what the weapon it sits on gets
--   in total (levels added up, combinations). The outcome spins through the kinds (Enchantments.
--   rollTime) and lands in the colour of the enchantment; the wizard raises his staff.
-- Only asks the server ("EnchantAttachment", "RemoveEnchant"); the result comes back with
-- "EnchantResult" and in the AttachmentData attribute. Sounds: RerollTick while it spins, then
-- EnchantCast (EnchantStrong for level III); EnchantRemove after emptying a place.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local EnchantUtil = require(ReplicatedStorage.Shared.EnchantUtil)
local Enchantments = require(ReplicatedStorage.Shared.Config.Enchantments)
local GameState = require(ReplicatedStorage.Shared.GameState)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Wizard = require(script.Parent.Wizard)

type Attachment = AttachmentUtil.Attachment
type Enchant = AttachmentUtil.Enchant

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.colors

local MENU_NAME = "Wizard"
local PADDING = 20
local HEADER_HEIGHT = 70
local LIST_WIDTH = 430
local ROW_HEIGHT = 64
local TIER_BADGE = 36
local PLACE_HEIGHT = 50
local WAIT_SECONDS = 3 -- give up waiting for the server after this

local player = Players.LocalPlayer

local WizardMenuController = {}

local gui: ScreenGui
local list: ScrollingFrame
local scrapLabel: TextLabel
local chosenCard: Frame
local chosenTitle: TextLabel
local chosenBadge: TextLabel?
local chosenText: TextLabel
local placeRows: { Frame } = {}
local enchantButton: TextButton
local weaponText: TextLabel
local resultCard: Frame
local resultTitle: TextLabel
local resultText: TextLabel
local selectedId: string? = nil
local busyUntil = 0 -- os.clock(): waiting for the server or the spin
local rolling = false
local frozen = false -- from the request until the outcome has landed: the menu keeps showing the old state

local function newLabel(parent: Instance, text: string, font: Font, size: number, color: Color3): TextLabel
	local label = UiKit.label(parent, "Label", text, font, size, color)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextTruncate = Enum.TextTruncate.AtEnd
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

local function setEnabled(button: TextButton, enabled: boolean)
	button.BackgroundColor3 = if enabled then colors.button else colors.buttonDisabled
	button.TextColor3 = if enabled then colors.buttonText else colors.textMuted
	button.AutoButtonColor = enabled
end

local function scrap(): number
	local value = player:GetAttribute(PlayerAttr.Scrap)
	return if typeof(value) == "number" then value else 0
end

local function busy(): boolean
	return rolling or os.clock() < busyUntil
end

-- Every attachment, best first.
local function allAttachments(collection: AttachmentUtil.Collection): { Attachment }
	local items = table.clone(collection.items)
	table.sort(items, function(a, b)
		local ra, rb = AttachmentUtil.rarityRank(a.rarity), AttachmentUtil.rarityRank(b.rarity)
		if ra ~= rb then
			return ra > rb
		end
		local ta, tb = AttachmentUtil.tierRank(a), AttachmentUtil.tierRank(b)
		if ta ~= tb then
			return ta > tb
		end
		return a.id < b.id
	end)
	return items
end

local function enchantLine(attachment: Attachment): string
	local names = {}
	for _, enchant in AttachmentUtil.enchantsOf(attachment) do
		table.insert(names, EnchantUtil.name(enchant))
	end
	local free = AttachmentUtil.places(attachment) - #names
	for _ = 1, free do
		table.insert(names, "leeg")
	end
	return table.concat(names, ", ")
end

local function where(collection: AttachmentUtil.Collection, attachment: Attachment): (string, string?)
	local weaponId = AttachmentUtil.equippedOn(collection, attachment.id)
	if weaponId and Weapons[weaponId] then
		return `op {Weapons[weaponId].displayName}`, weaponId
	end
	return "in je inventaris", nil
end

local function renderList(collection: AttachmentUtil.Collection)
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local items = allAttachments(collection)
	if #items == 0 then
		local empty = newLabel(list, "Je hebt nog geen attachments. Win een potje Verdedigen om er een te krijgen.", Theme.fonts.body, 18, colors.textMuted)
		empty.TextWrapped = true
		empty.TextTruncate = Enum.TextTruncate.None
		empty.Size = UDim2.new(1, 0, 0, 60)
		return
	end
	for index, attachment in items do
		local selected = attachment.id == selectedId
		local row = newButton(list, "", 18)
		row.Name = `Item{attachment.id}`
		row.LayoutOrder = index
		row.BackgroundColor3 = if selected then colors.row else colors.panel
		row.Size = UDim2.new(1, 0, 0, ROW_HEIGHT)
		UiKit.border(row, if selected then colors.gold else colors.goldDark, if selected then 2 else 1)
		local stripe = Instance.new("Frame")
		stripe.BorderSizePixel = 0
		stripe.BackgroundColor3 = AttachmentUtil.color(attachment)
		stripe.Size = UDim2.new(0, 4, 1, 0)
		stripe.Parent = row
		UiKit.tierBadge(row, AttachmentUtil.tierOf(attachment), AttachmentUtil.tierColor(attachment), UDim2.fromOffset(12, 8), UDim2.fromOffset(TIER_BADGE, 20))
		local title = newLabel(row, AttachmentUtil.title(attachment), Theme.fonts.title, 20, AttachmentUtil.color(attachment))
		title.Position = UDim2.fromOffset(18 + TIER_BADGE, 6)
		title.Size = UDim2.new(1, -28 - TIER_BADGE, 0, 24)
		local enchants = AttachmentUtil.enchantsOf(attachment)
		local info = newLabel(row, `Betovering: {enchantLine(attachment)}  ·  {(where(collection, attachment))}`, Theme.fonts.body, 15, if #enchants > 0 then EnchantUtil.color(enchants[1].kind) else colors.text)
		info.Position = UDim2.fromOffset(12, 34)
		info.Size = UDim2.new(1, -22, 0, 20)
		row.Activated:Connect(function()
			if rolling then
				return
			end
			selectedId = attachment.id
			SoundPlayer.play("Click")
			WizardMenuController.refresh()
		end)
	end
end

local function requestRemove(index: number)
	if busy() or not selectedId then
		return
	end
	local attachment = AttachmentUtil.find(AttachmentUtil.forPlayer(player), selectedId)
	if not attachment or not AttachmentUtil.enchantsOf(attachment)[index] or scrap() < EnchantUtil.removeCost(attachment) then
		return
	end
	busyUntil = os.clock() + WAIT_SECONDS
	SoundPlayer.play("Click")
	Remotes.get("RemoveEnchant"):FireServer(selectedId, index)
end

local function renderPlaces(attachment: Attachment?)
	local enchants = if attachment then AttachmentUtil.enchantsOf(attachment) else {}
	local places = if attachment then AttachmentUtil.places(attachment) else 0
	for index, row in placeRows do
		row.Visible = index <= places
		local name = row:FindFirstChild("Name") :: TextLabel
		local text = row:FindFirstChild("Text") :: TextLabel
		local remove = row:FindFirstChild("Remove") :: TextButton
		local enchant = enchants[index]
		if enchant and attachment then
			name.Text = EnchantUtil.name(enchant)
			name.TextColor3 = EnchantUtil.color(enchant.kind)
			text.Text = EnchantUtil.describe(enchant.kind, enchant.level)
			remove.Visible = true
			local cost = EnchantUtil.removeCost(attachment)
			remove.Text = `Leegmaken · {UiKit.formatNumber(cost)}`
			setEnabled(remove, scrap() >= cost and not busy())
		else
			name.Text = `Plek {index}: leeg`
			name.TextColor3 = colors.textMuted
			text.Text = "Nog geen betovering"
			remove.Visible = false
		end
	end
end

local function weaponSummary(collection: AttachmentUtil.Collection, weaponId: string?): string
	if not weaponId then
		return "Zet het op een wapen in de werkbank om de betovering te gebruiken."
	end
	local effects = EnchantUtil.forWeapon(collection, weaponId)
	if not effects.any then
		return `{Weapons[weaponId].displayName} heeft nog geen betoveringen.`
	end
	local parts = {}
	for _, kind in Enchantments.kindOrder do
		local level = effects.levels[kind]
		if level then
			table.insert(parts, EnchantUtil.name({ kind = kind, level = level }))
		end
	end
	local combos = {}
	for _, comboId in Enchantments.comboOrder do
		if effects.combos[comboId] then
			table.insert(combos, Enchantments.combos[comboId].displayName)
		end
	end
	local text = `{Weapons[weaponId].displayName} samen: {table.concat(parts, ", ")}`
	if #combos > 0 then
		text ..= `\nCombinatie: {table.concat(combos, ", ")}`
	end
	return text
end

local function renderChosen(collection: AttachmentUtil.Collection)
	local attachment = if selectedId then AttachmentUtil.find(collection, selectedId) else nil
	if chosenBadge then
		chosenBadge:Destroy()
		chosenBadge = nil
	end
	scrapLabel.Text = `Schroot: {UiKit.formatNumber(scrap())}`
	local weaponId: string? = nil
	if not attachment then
		chosenTitle.Text = "Kies links een attachment"
		chosenTitle.TextColor3 = colors.textMuted
		chosenTitle.Position = UDim2.fromOffset(16, 12)
		chosenText.Text = "De tovenaar legt er een willekeurige betovering op (soort en niveau I tot III). Mythisch heeft twee plekken."
	else
		chosenBadge = UiKit.tierBadge(chosenCard, AttachmentUtil.tierOf(attachment), AttachmentUtil.tierColor(attachment), UDim2.fromOffset(16, 16), UDim2.fromOffset(TIER_BADGE + 6, 24))
		chosenTitle.Text = AttachmentUtil.title(attachment)
		chosenTitle.TextColor3 = AttachmentUtil.color(attachment)
		chosenTitle.Position = UDim2.fromOffset(28 + TIER_BADGE, 12)
		local place
		place, weaponId = where(collection, attachment)
		chosenText.Text = `{AttachmentUtil.describe(attachment)}, {place}`
	end
	renderPlaces(attachment)
	local cost = if attachment then EnchantUtil.cost(attachment) else 0
	local room = attachment ~= nil and EnchantUtil.hasRoom(attachment)
	if not attachment then
		enchantButton.Text = "Betoveren"
	elseif room then
		enchantButton.Text = `Betoveren  ·  {UiKit.formatNumber(cost)} Schroot`
	else
		enchantButton.Text = "Geen plek vrij: maak er eerst een leeg"
	end
	setEnabled(enchantButton, room and scrap() >= cost and not busy())
	weaponText.Text = if attachment then weaponSummary(collection, weaponId) else ""
end

function WizardMenuController.refresh(force: boolean?)
	if not gui or (frozen and not force) then
		return
	end
	local collection = AttachmentUtil.forPlayer(player)
	if selectedId and not AttachmentUtil.find(collection, selectedId) then
		selectedId = nil
	end
	renderList(collection)
	renderChosen(collection)
end

local function requestEnchant()
	if busy() or not selectedId then
		return
	end
	local attachment = AttachmentUtil.find(AttachmentUtil.forPlayer(player), selectedId)
	if not attachment or not EnchantUtil.hasRoom(attachment) or scrap() < EnchantUtil.cost(attachment) then
		return
	end
	busyUntil = os.clock() + WAIT_SECONDS
	SoundPlayer.play("Click")
	WizardMenuController.refresh()
	frozen = true
	Remotes.get("EnchantAttachment"):FireServer(selectedId)
end

-- The outcome spins through random kinds and levels, slows down and lands on `enchant`.
local function showResult(enchant: Enchant)
	rolling = true
	resultCard.Visible = true
	resultText.Text = ""
	local start = os.clock()
	local step = 0.05
	while os.clock() - start < Enchantments.rollTime do
		local kind = Enchantments.kindOrder[math.random(1, #Enchantments.kindOrder)]
		local fake = { kind = kind, level = math.random(1, Enchantments.maxLevel) }
		resultTitle.Text = EnchantUtil.name(fake)
		resultTitle.TextColor3 = EnchantUtil.color(kind)
		SoundPlayer.play("RerollTick")
		task.wait(step)
		step *= 1.18 -- slows down
	end
	local color = EnchantUtil.color(enchant.kind)
	local strong = enchant.level >= Enchantments.maxLevel
	resultTitle.Text = EnchantUtil.name(enchant)
	resultTitle.TextColor3 = color
	resultText.Text = EnchantUtil.describe(enchant.kind, enchant.level)
	resultText.TextColor3 = colors.text
	UiKit.flash(resultCard, color)
	SoundPlayer.play(if strong then "EnchantStrong" else "EnchantCast")
	Wizard.cast(color, strong)
	rolling = false
	frozen = false
	busyUntil = 0
	WizardMenuController.refresh()
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "Wizard"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Enabled = false
	local size = Enchantments.menuSize
	local menu = UiKit.menuBoard(gui, size)
	local title = newLabel(menu, "Tovenaarstoren", Theme.fonts.title, 44, colors.gold)
	title.Position = UDim2.fromOffset(PADDING, 10)
	title.Size = UDim2.fromOffset(360, 46)
	scrapLabel = newLabel(menu, "", Theme.fonts.title, 24, colors.text)
	scrapLabel.AnchorPoint = Vector2.new(1, 0)
	scrapLabel.TextXAlignment = Enum.TextXAlignment.Right
	scrapLabel.Position = UDim2.new(1, -70, 0, 20)
	scrapLabel.Size = UDim2.fromOffset(260, 30)
	UiKit.closeButton(menu, function()
		MenuStack.close(MENU_NAME)
	end)

	local top = HEADER_HEIGHT
	local header = newLabel(menu, "Je attachments", Theme.fonts.title, 22, colors.text)
	header.Position = UDim2.fromOffset(PADDING, top)
	header.Size = UDim2.fromOffset(LIST_WIDTH, 28)
	list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(PADDING, top + 34)
	list.Size = UDim2.new(0, LIST_WIDTH, 1, -(top + 34 + PADDING))
	list.ScrollBarThickness = 6
	list.ScrollBarImageColor3 = colors.gold
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = menu
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 2)
	pad.PaddingLeft = UDim.new(0, 2)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = list

	local rightX = PADDING + LIST_WIDTH + PADDING
	local rightWidth = size.X - rightX - PADDING
	chosenCard = UiKit.frame(menu, "Chosen", colors.row, UDim2.fromOffset(rightX, top), UDim2.fromOffset(rightWidth, 84))
	UiKit.border(chosenCard, colors.goldDark, 1)
	chosenTitle = newLabel(chosenCard, "", Theme.fonts.title, 26, colors.text)
	chosenTitle.Size = UDim2.new(1, -(40 + TIER_BADGE), 0, 32)
	chosenText = newLabel(chosenCard, "", Theme.fonts.body, 16, colors.text)
	chosenText.TextWrapped = true
	chosenText.TextTruncate = Enum.TextTruncate.None
	chosenText.TextYAlignment = Enum.TextYAlignment.Top
	chosenText.Position = UDim2.fromOffset(16, 46)
	chosenText.Size = UDim2.new(1, -32, 0, 36)

	local y = top + 92
	for index = 1, 2 do
		local row = UiKit.frame(menu, `Place{index}`, colors.panel, UDim2.fromOffset(rightX, y), UDim2.fromOffset(rightWidth, PLACE_HEIGHT))
		UiKit.border(row, colors.goldDark, 1)
		local name = newLabel(row, "", Theme.fonts.title, 20, colors.text)
		name.Name = "Name"
		name.Position = UDim2.fromOffset(12, 3)
		name.Size = UDim2.new(1, -190, 0, 24)
		local text = newLabel(row, "", Theme.fonts.body, 14, colors.textMuted)
		text.Name = "Text"
		text.Position = UDim2.fromOffset(12, 27)
		text.Size = UDim2.new(1, -190, 0, 18)
		local remove = newButton(row, "", 16)
		remove.Name = "Remove"
		remove.AnchorPoint = Vector2.new(1, 0.5)
		remove.Position = UDim2.new(1, -8, 0.5, 0)
		remove.Size = UDim2.fromOffset(168, 34)
		remove.Activated:Connect(function()
			requestRemove(index)
		end)
		placeRows[index] = row
		y += PLACE_HEIGHT + 6
	end

	enchantButton = newButton(menu, "Betoveren", 24)
	enchantButton.Name = "Enchant"
	enchantButton.Position = UDim2.fromOffset(rightX, y + 4)
	enchantButton.Size = UDim2.fromOffset(rightWidth, 46)
	enchantButton.Activated:Connect(requestEnchant)
	y += 58

	weaponText = newLabel(menu, "", Theme.fonts.body, 15, colors.textMuted)
	weaponText.TextWrapped = true
	weaponText.TextTruncate = Enum.TextTruncate.None
	weaponText.TextYAlignment = Enum.TextYAlignment.Top
	weaponText.Position = UDim2.fromOffset(rightX + 4, y)
	weaponText.Size = UDim2.fromOffset(rightWidth - 8, 40)
	y += 46

	resultCard = UiKit.frame(menu, "Result", colors.panel, UDim2.fromOffset(rightX, y), UDim2.new(0, rightWidth, 1, -(y + PADDING)))
	UiKit.border(resultCard, colors.gold, 2)
	resultCard.Visible = false
	resultTitle = newLabel(resultCard, "", Theme.fonts.title, 34, colors.text)
	resultTitle.TextXAlignment = Enum.TextXAlignment.Center
	resultTitle.Position = UDim2.fromOffset(12, 12)
	resultTitle.Size = UDim2.new(1, -24, 0, 42)
	resultText = newLabel(resultCard, "", Theme.fonts.body, 18, colors.text)
	resultText.TextXAlignment = Enum.TextXAlignment.Center
	resultText.TextYAlignment = Enum.TextYAlignment.Top
	resultText.TextWrapped = true
	resultText.TextTruncate = Enum.TextTruncate.None
	resultText.Position = UDim2.fromOffset(12, 60)
	resultText.Size = UDim2.new(1, -24, 1, -68)

	UiKit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")
	MenuStack.register(MENU_NAME, function(visible: boolean)
		gui.Enabled = visible
		if visible then
			UiKit.popIn(menu)
		else
			resultCard.Visible = false
		end
	end)
end

local function rootPosition(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

function WizardMenuController:Start()
	build()
	WizardMenuController.refresh()
	Remotes.get("OpenWizard").OnClientEvent:Connect(function()
		resultCard.Visible = false
		WizardMenuController.refresh()
		MenuStack.open(MENU_NAME)
	end)
	Remotes.get("EnchantResult").OnClientEvent:Connect(function(_attachment: Attachment?, enchant: Enchant, removed: boolean)
		if removed then
			busyUntil = 0
			SoundPlayer.play("EnchantRemove")
			Wizard.removed()
			WizardMenuController.refresh()
		else
			task.spawn(showResult, enchant)
		end
	end)
	player:GetAttributeChangedSignal(PlayerAttr.AttachmentData):Connect(function()
		WizardMenuController.refresh()
	end)
	player:GetAttributeChangedSignal(PlayerAttr.Scrap):Connect(function()
		WizardMenuController.refresh()
	end)
	-- Walking away from the wizard closes the menu.
	RunService.Heartbeat:Connect(function()
		if busyUntil > 0 and os.clock() > busyUntil and not rolling then
			busyUntil = 0
			frozen = false -- no answer (too far away, too little Schroot): the server sent a toast
			WizardMenuController.refresh()
		end
		local position = rootPosition()
		if MenuStack.isOpen(MENU_NAME) and position and (position - Wizard.position()).Magnitude > LobbyModels.wizard.menuDistance then
			MenuStack.close(MENU_NAME)
		end
	end)
end

return WizardMenuController
