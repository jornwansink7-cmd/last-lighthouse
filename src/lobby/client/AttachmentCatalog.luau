--!strict
-- The list of all attachments (button "Alle attachments" in the workbench): per slot what it does,
-- the bonus of every rarity and what the tier adds, with the attachment in 3D, alone (turning) and on
-- a weapon of your choice. Click a rarity or a tier to see its colour and glow. Shows every attachment
-- that exists, also the ones you do not have; it only reads Config/Attachments.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local Attachments = require(ReplicatedStorage.Shared.Config.Attachments)
local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local Viewmodel = require(ReplicatedStorage.Shared.Config.Viewmodel)
local WeaponModels = require(ReplicatedStorage.Shared.WeaponModels)
local WeaponTiers = require(ReplicatedStorage.Shared.Config.WeaponTiers)
local WeaponUtil = require(ReplicatedStorage.Shared.WeaponUtil)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local ModelWindow = require(ReplicatedStorage.Shared.ModelWindow)

local colors = Theme.colors
local MENU_NAME = "AttachmentCatalog"
local PADDING = 20
local HEADER_HEIGHT = 66
local SLOT_COLUMN = 230
local SLOT_ROW = 62
local INFO_COLUMN = 430
local RARITY_ROW = 40
local SIDE = math.rad(90) -- weapons from the side, muzzle to the right

local player = Players.LocalPlayer

local AttachmentCatalog = {}

local gui: ScreenGui? = nil
local slotList: Frame
local slotTitle: TextLabel
local summaryLabel: TextLabel
local rarityRows: Frame
local tierRow: Frame
local tierText: TextLabel
local aloneWindow: ViewportFrame
local weaponWindow: ViewportFrame
local weaponName: TextLabel
local selectedSlot = Attachments.slotOrder[1]
local selectedRarity = "Rare"
local selectedTier = WeaponTiers.order[1]
local weaponIndex = 1
local turnAlone: ((angle: number) -> ())? = nil
local onBack: (() -> ())? = nil
local loading = false

local function newLabel(parent: Instance, text: string, font: Font, size: number, color: Color3): TextLabel
	local label = UiKit.label(parent, "Label", text, font, size, color)
	label.TextXAlignment = Enum.TextXAlignment.Left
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

local function clear(container: Instance)
	for _, child in container:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

-- A made-up attachment, only to show its look on a weapon.
local function example(): AttachmentUtil.Attachment
	local slot = Attachments.slots[selectedSlot]
	return {
		id = "catalog",
		slot = selectedSlot,
		rarity = selectedRarity,
		tier = selectedTier,
		stat = slot.stat,
		stat2 = if Attachments.rarities[selectedRarity].secondBonus then slot.mythicStat else "",
		bonus = 0,
		bonus2 = 0,
	} :: any
end

local function modelOf(pieces: { WeaponModels.Piece }): Model
	local model = Instance.new("Model")
	for _, piece in pieces do
		piece.part.CFrame = CFrame.new(piece.offset)
		piece.part.Parent = model
	end
	return model
end

local function weaponIds(): { string }
	return WeaponUtil.ordered()
end

local function renderModels()
	local pieces = WeaponModels.buildAttachment(selectedSlot, selectedRarity, selectedTier)
	if pieces then
		turnAlone = ModelWindow.show(aloneWindow, modelOf(pieces), SIDE, 0.35)
	else
		aloneWindow:ClearAllChildren()
		turnAlone = nil
	end
	local weaponId = weaponIds()[weaponIndex]
	weaponName.Text = Weapons[weaponId].displayName
	local onWeapon = WeaponModels.build(weaponId, AttachmentUtil.forPlayer(player).tiers[weaponId], { [selectedSlot] = example() })
	-- The laser sits on the left of the weapon: then show that side (muzzle to the left).
	ModelWindow.show(weaponWindow, modelOf(onWeapon), if selectedSlot == "Laser" then -SIDE else SIDE, 0.25)
end

-- Loads the shown weapon (and with it all seven attachments) and shows it when ready.
local function loadShown()
	local weaponId = weaponIds()[weaponIndex]
	if WeaponModels.isLoaded(weaponId) and WeaponModels.isLoaded("Attachment" .. selectedSlot) then
		return
	end
	task.spawn(function()
		if WeaponModels.load(weaponId, Viewmodel.loadTimeout) and gui and gui.Enabled and weaponIds()[weaponIndex] == weaponId then
			renderModels()
		end
	end)
end

local render: () -> ()

local function renderSlots()
	clear(slotList)
	for index, slotId in Attachments.slotOrder do
		local slot = Attachments.slots[slotId]
		local selected = slotId == selectedSlot
		local button = newButton(slotList, "", 20)
		button.Name = slotId
		button.Position = UDim2.fromOffset(0, (index - 1) * (SLOT_ROW + 6))
		button.Size = UDim2.new(1, 0, 0, SLOT_ROW)
		button.BackgroundColor3 = if selected then colors.button else colors.panel
		local name = newLabel(button, slot.displayName, Theme.fonts.title, 24, if selected then colors.buttonText else colors.text)
		name.Position = UDim2.fromOffset(12, 6)
		name.Size = UDim2.new(1, -20, 0, 26)
		local stat = Attachments.stats[slot.stat]
		local what = newLabel(button, `{if stat.less then "minder" else "meer"} {stat.displayName}`, Theme.fonts.body, 17, if selected then colors.buttonText else colors.textMuted)
		what.Position = UDim2.fromOffset(12, 34)
		what.Size = UDim2.new(1, -20, 0, 20)
		button.Activated:Connect(function()
			selectedSlot = slotId
			render()
		end)
	end
end

local function renderInfo()
	local slot = Attachments.slots[selectedSlot]
	slotTitle.Text = slot.displayName
	summaryLabel.Text = slot.summary

	clear(rarityRows)
	for index, rarityId in Attachments.rarityOrder do
		local rarity = Attachments.rarities[rarityId]
		local selected = rarityId == selectedRarity
		local row = newButton(rarityRows, "", 18)
		row.Name = rarityId
		row.AutoButtonColor = false
		row.BackgroundColor3 = if selected then colors.row else colors.panel
		row.Position = UDim2.fromOffset(0, (index - 1) * (RARITY_ROW + 4))
		row.Size = UDim2.new(1, 0, 0, RARITY_ROW)
		local stripe = Instance.new("Frame")
		stripe.BorderSizePixel = 0
		stripe.BackgroundColor3 = rarity.color
		stripe.Size = UDim2.new(0, if selected then 8 else 4, 1, 0)
		stripe.Parent = row
		local name = newLabel(row, if slot.neuter then rarity.displayName else rarity.deName, Theme.fonts.title, 20, rarity.color)
		name.Position = UDim2.fromOffset(16, 0)
		name.Size = UDim2.new(0, 130, 1, 0)
		local bonus = AttachmentUtil.rangeText(slot.stat, rarity.minBonus, rarity.maxBonus)
		if rarity.secondBonus then
			local factor = Attachments.mythicFactor
			bonus ..= "\n" .. AttachmentUtil.rangeText(slot.mythicStat, rarity.minBonus * factor, rarity.maxBonus * factor)
		end
		local text = newLabel(row, bonus, Theme.fonts.body, if rarity.secondBonus then 15 else 17, colors.text)
		text.Position = UDim2.fromOffset(150, 0)
		text.Size = UDim2.new(1, -160, 1, 0)
		text.TextTruncate = Enum.TextTruncate.None
		text.LineHeight = 0.95
		row.Activated:Connect(function()
			selectedRarity = rarityId
			render()
		end)
	end

	clear(tierRow)
	local count = #WeaponTiers.order
	for index, tierId in WeaponTiers.order do
		local tier = WeaponTiers.list[tierId]
		local width = 1 / count
		local badge = UiKit.tierBadge(tierRow, tierId, tier.color, UDim2.new(width * (index - 1), 2, 0, 0), UDim2.new(width, -4, 0, 30))
		badge.BackgroundTransparency = if tierId == selectedTier then 0 else 0.55
		local click = Instance.new("TextButton")
		click.BackgroundTransparency = 1
		click.Text = ""
		click.Size = UDim2.fromScale(1, 1)
		click.Parent = badge
		click.Activated:Connect(function()
			selectedTier = tierId
			render()
		end)
	end
	local factor = Attachments.tierFactors[selectedTier] or 1
	local glows = if WeaponTiers.list[selectedTier].glow then "Het gekleurde deel gloeit." else "Het gloeit vanaf tier B."
	tierText.Text = `Tier {selectedTier}: de bonus ×{string.gsub(string.format("%.2f", factor), "%.?0+$", "")}. {glows}`
end

function render()
	renderSlots()
	renderInfo()
	renderModels()
	loadShown()
end

local function build(): ScreenGui
	local screen = Instance.new("ScreenGui")
	screen.Name = "AttachmentCatalog"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 6
	screen.Enabled = false
	local menu = UiKit.menuBoard(screen, Lobby.catalogMenuSize)

	local title = newLabel(menu, "Alle attachments", Theme.fonts.title, 44, colors.gold)
	title.Position = UDim2.fromOffset(PADDING, 10)
	title.Size = UDim2.fromOffset(380, 46)
	local hint = newLabel(menu, "Win Verdedigen en je krijgt er een. Rarity en tier worden apart geloot.", Theme.fonts.body, 19, colors.text)
	hint.Position = UDim2.fromOffset(410, 24)
	hint.Size = UDim2.new(1, -(410 + 190), 0, 24)
	local back = newButton(menu, "Terug", 20)
	back.Name = "Back"
	back.AnchorPoint = Vector2.new(1, 0)
	back.Position = UDim2.new(1, -40, 0, 16)
	back.Size = UDim2.fromOffset(130, 40)
	local function close()
		MenuStack.close(MENU_NAME)
		local after = onBack
		if after then
			after()
		end
	end
	back.Activated:Connect(close)
	UiKit.closeButton(menu, close)

	local top = HEADER_HEIGHT + 6
	slotList = Instance.new("Frame")
	slotList.Name = "Slots"
	slotList.BackgroundTransparency = 1
	slotList.Position = UDim2.fromOffset(PADDING, top)
	slotList.Size = UDim2.fromOffset(SLOT_COLUMN, #Attachments.slotOrder * (SLOT_ROW + 6))
	slotList.Parent = menu

	local infoX = PADDING + SLOT_COLUMN + PADDING
	slotTitle = newLabel(menu, "", Theme.fonts.title, 32, colors.gold)
	slotTitle.Position = UDim2.fromOffset(infoX, top - 4)
	slotTitle.Size = UDim2.fromOffset(INFO_COLUMN, 36)
	summaryLabel = newLabel(menu, "", Theme.fonts.body, 18, colors.text)
	summaryLabel.TextWrapped = true
	summaryLabel.TextTruncate = Enum.TextTruncate.None
	summaryLabel.TextYAlignment = Enum.TextYAlignment.Top
	summaryLabel.Position = UDim2.fromOffset(infoX, top + 34)
	summaryLabel.Size = UDim2.fromOffset(INFO_COLUMN, 48)
	local rarityHeader = newLabel(menu, "Bonus per rarity (klik voor de kleur)", Theme.fonts.title, 20, colors.textMuted)
	rarityHeader.Position = UDim2.fromOffset(infoX, top + 86)
	rarityHeader.Size = UDim2.fromOffset(INFO_COLUMN, 24)
	rarityRows = Instance.new("Frame")
	rarityRows.Name = "Rarities"
	rarityRows.BackgroundTransparency = 1
	rarityRows.Position = UDim2.fromOffset(infoX, top + 114)
	rarityRows.Size = UDim2.fromOffset(INFO_COLUMN, #Attachments.rarityOrder * (RARITY_ROW + 4))
	rarityRows.Parent = menu
	local tierTop = top + 114 + #Attachments.rarityOrder * (RARITY_ROW + 4) + 10
	local tierHeader = newLabel(menu, "Tier: maakt de bonus sterker", Theme.fonts.title, 20, colors.textMuted)
	tierHeader.Position = UDim2.fromOffset(infoX, tierTop)
	tierHeader.Size = UDim2.fromOffset(INFO_COLUMN, 24)
	tierRow = Instance.new("Frame")
	tierRow.Name = "Tiers"
	tierRow.BackgroundTransparency = 1
	tierRow.Position = UDim2.fromOffset(infoX, tierTop + 28)
	tierRow.Size = UDim2.fromOffset(INFO_COLUMN, 30)
	tierRow.Parent = menu
	tierText = newLabel(menu, "", Theme.fonts.body, 17, colors.text)
	tierText.TextWrapped = true
	tierText.TextTruncate = Enum.TextTruncate.None
	tierText.Position = UDim2.fromOffset(infoX, tierTop + 62)
	tierText.Size = UDim2.fromOffset(INFO_COLUMN, 40)

	local viewX = infoX + INFO_COLUMN + PADDING
	local viewWidth = Lobby.catalogMenuSize.X - viewX - PADDING
	local function panel(name: string, y: number, height: number): Frame
		local frame = UiKit.frame(menu, name, colors.panel, UDim2.fromOffset(viewX, y), UDim2.fromOffset(viewWidth, height))
		UiKit.border(frame, colors.goldDark, Theme.strokes.row)
		return frame
	end
	local alone = panel("Alone", top, 250)
	local aloneCaption = newLabel(alone, "Zo ziet hij eruit", Theme.fonts.title, 18, colors.textMuted)
	aloneCaption.Position = UDim2.fromOffset(10, 4)
	aloneCaption.Size = UDim2.new(1, -20, 0, 22)
	aloneWindow = ModelWindow.new(alone, "Model")
	aloneWindow.Position = UDim2.fromOffset(0, 26)
	aloneWindow.Size = UDim2.new(1, 0, 1, -26)

	local onWeaponTop = top + 250 + 12
	local onWeapon = panel("OnWeapon", onWeaponTop, Lobby.catalogMenuSize.Y - onWeaponTop - PADDING)
	local weaponCaption = newLabel(onWeapon, "Op een wapen", Theme.fonts.title, 18, colors.textMuted)
	weaponCaption.Position = UDim2.fromOffset(10, 4)
	weaponCaption.Size = UDim2.new(1, -20, 0, 22)
	weaponWindow = ModelWindow.new(onWeapon, "Model")
	weaponWindow.Position = UDim2.fromOffset(0, 26)
	weaponWindow.Size = UDim2.new(1, 0, 1, -76)
	local function arrow(text: string, anchorX: number, x: UDim, step: number)
		local button = newButton(onWeapon, text, 24)
		button.Name = if step < 0 then "Previous" else "Next"
		button.AnchorPoint = Vector2.new(anchorX, 1)
		button.Position = UDim2.new(x.Scale, x.Offset, 1, -8)
		button.Size = UDim2.fromOffset(44, 36)
		button.Activated:Connect(function()
			local count = #weaponIds()
			weaponIndex = (weaponIndex - 1 + step) % count + 1
			renderModels()
			loadShown()
		end)
	end
	arrow("<", 0, UDim.new(0, 10), -1)
	arrow(">", 1, UDim.new(1, -10), 1)
	weaponName = UiKit.label(onWeapon, "Weapon", "", Theme.fonts.title, 22, colors.text)
	weaponName.AnchorPoint = Vector2.new(0.5, 1)
	weaponName.Position = UDim2.new(0.5, 0, 1, -8)
	weaponName.Size = UDim2.new(1, -120, 0, 36)
	weaponName.TextXAlignment = Enum.TextXAlignment.Center

	UiKit.skin(screen)
	screen.Parent = player:WaitForChild("PlayerGui")

	MenuStack.register(MENU_NAME, function(visible: boolean)
		screen.Enabled = visible
		if visible then
			UiKit.popIn(menu)
		end
	end)
	RunService.RenderStepped:Connect(function()
		local turn = turnAlone
		if screen.Enabled and turn then
			turn(SIDE + os.clock() * Lobby.catalogSpin)
		end
	end)
	return screen
end

-- Opens the list; `back` runs when it closes (the workbench opens again).
function AttachmentCatalog.open(back: (() -> ())?)
	onBack = back
	if not gui then
		gui = build()
	end
	if not loading then
		loading = true
		task.spawn(function()
			-- The first weapon brings all seven attachments with it.
			if WeaponModels.load(weaponIds()[weaponIndex], Viewmodel.loadTimeout) and gui and gui.Enabled then
				renderModels()
			end
		end)
	end
	MenuStack.open(MENU_NAME)
	render()
end

return AttachmentCatalog
