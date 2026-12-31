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
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local Viewmodel = require(ReplicatedStorage.Shared.Config.Viewmodel)
local WeaponModels = require(ReplicatedStorage.Shared.WeaponModels)
local WeaponTiers = require(ReplicatedStorage.Shared.Config.WeaponTiers)
local WeaponUtil = require(ReplicatedStorage.Shared.WeaponUtil)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local ModelWindow = require(ReplicatedStorage.Shared.ModelWindow)

local colors = Theme.post.colors
local MENU_NAME = "AttachmentCatalog"
local EDGE = 24 -- pixels kept free on the paper
local TOP = 94 -- under the title
local SLOT_COLUMN = 220
local SLOT_ROW = 62
local INFO_COLUMN = 440
local PRICE_COLUMN = 112 -- in a rarity row: what dismantling gives
local RARITY_ROW = 42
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

local function weaponIds(): { string }
	return WeaponUtil.ordered()
end

local function renderModels()
	local pieces = WeaponModels.buildAttachment(selectedSlot, selectedRarity, selectedTier)
	if pieces then
		turnAlone = ModelWindow.show(aloneWindow, ModelWindow.fromPieces(pieces), SIDE, 0.35)
	else
		aloneWindow:ClearAllChildren()
		turnAlone = nil
	end
	local weaponId = weaponIds()[weaponIndex]
	weaponName.Text = Weapons[weaponId].displayName
	local onWeapon = WeaponModels.build(weaponId, AttachmentUtil.forPlayer(player).tiers[weaponId], { [selectedSlot] = example() })
	-- The laser sits on the left of the weapon: then show that side (muzzle to the left).
	ModelWindow.show(weaponWindow, ModelWindow.fromPieces(onWeapon), if selectedSlot == "Laser" then -SIDE else SIDE, 0.25)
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
	PostKit.clear(slotList)
	for index, slotId in Attachments.slotOrder do
		local slot = Attachments.slots[slotId]
		local button = PostKit.card(slotList, slotId, UDim2.fromOffset(0, (index - 1) * (SLOT_ROW + 8)), UDim2.new(1, 0, 0, SLOT_ROW))
		PostKit.choose(button, slotId == selectedSlot)
		local name = PostKit.text(button, "Name", slot.displayName, 20, colors.ink)
		name.Position = UDim2.fromOffset(14, 8)
		name.Size = UDim2.new(1, -20, 0, 24)
		local stat = Attachments.stats[slot.stat]
		local what = PostKit.text(button, "What", `{if stat.less then "minder" else "meer"} {stat.displayName}`, 15, colors.inkMuted)
		what.Position = UDim2.fromOffset(14, 33)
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

	-- What you see is the bonus and the price in the chosen tier.
	local factor = Attachments.tierFactors[selectedTier] or 1
	PostKit.clear(rarityRows)
	for index, rarityId in Attachments.rarityOrder do
		local rarity = Attachments.rarities[rarityId]
		local row = PostKit.card(rarityRows, rarityId, UDim2.fromOffset(0, (index - 1) * (RARITY_ROW + 5)), UDim2.new(1, 0, 0, RARITY_ROW))
		PostKit.choose(row, rarityId == selectedRarity)
		PostKit.gem(row, UDim2.new(0, 22, 0.5, 1), 26, rarity.color)
		local name = PostKit.text(row, "Name", if slot.neuter then rarity.displayName else rarity.deName, 18, colors.ink)
		name.Position = UDim2.fromOffset(42, 0)
		name.Size = UDim2.new(0, 116, 1, 0)
		local bonus = AttachmentUtil.bonusText(slot.stat, rarity.bonus * factor)
		if rarity.secondBonus then
			bonus ..= "\n" .. AttachmentUtil.bonusText(slot.mythicStat, rarity.bonus * Attachments.mythicFactor * factor)
		end
		local text = PostKit.text(row, "Bonus", bonus, if rarity.secondBonus then 15 else 17, colors.ink)
		text.Position = UDim2.fromOffset(164, 0)
		text.Size = UDim2.new(1, -172 - PRICE_COLUMN, 1, 0)
		local price = PostKit.text(row, "Price", `{UiKit.formatNumber(Attachments.scrapCoins[rarityId][selectedTier])} coins`, 15, colors.inkMuted)
		price.Position = UDim2.new(1, -PRICE_COLUMN - 10, 0, 0)
		price.Size = UDim2.new(0, PRICE_COLUMN, 1, 0)
		price.TextXAlignment = Enum.TextXAlignment.Right
		row.Activated:Connect(function()
			selectedRarity = rarityId
			render()
		end)
	end

	PostKit.clear(tierRow)
	local count = #WeaponTiers.order
	for index, tierId in WeaponTiers.order do
		local tier = WeaponTiers.list[tierId]
		local width = 1 / count
		local badge = PostKit.tierBadge(tierRow, tierId, tier.color, UDim2.new(width * (index - 1), 2, 0, 0), UDim2.new(width, -4, 0, 30))
		badge.Name = tierId
		local rim = badge:FindFirstChildOfClass("UIStroke")
		if rim and tierId == selectedTier then
			rim.Color = colors.red
			rim.Thickness = 4
		end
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
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 6
	screen.Enabled = false
	local menu, paper = PostKit.clipboard(screen, Lobby.catalogMenuSize, "Alle attachments")
	local hint = PostKit.text(paper, "Hint", "Win Verdedigen en je krijgt er een. Rarity en tier worden apart geloot.", 17, colors.inkMuted)
	hint.Position = UDim2.fromOffset(EDGE, 56)
	hint.Size = UDim2.new(1, -EDGE * 2 - 160, 0, 24)
	local back = PostKit.button(paper, "Back", "Terug", UDim2.new(1, -EDGE - 140, 0, 28), UDim2.fromOffset(140, 44))
	local function close()
		MenuStack.close(MENU_NAME)
		local after = onBack
		if after then
			after()
		end
	end
	back.Activated:Connect(close)
	PostKit.closeButton(menu, close)

	local function container(name: string, x: number, y: number, width: number, height: number): Frame
		local frame = UiKit.frame(paper, name, colors.paper, UDim2.fromOffset(x, y), UDim2.fromOffset(width, height))
		frame.BackgroundTransparency = 1
		return frame
	end
	slotList = container("Slots", EDGE, TOP, SLOT_COLUMN, #Attachments.slotOrder * (SLOT_ROW + 8))

	local infoX = EDGE + SLOT_COLUMN + EDGE
	local function infoLine(name: string, text: string, size: number, color: Color3, y: number, height: number, typed: boolean?): TextLabel
		local label = PostKit.text(paper, name, text, size, color, typed)
		label.Position = UDim2.fromOffset(infoX, y)
		label.Size = UDim2.fromOffset(INFO_COLUMN, height)
		return label
	end
	slotTitle = infoLine("SlotTitle", "", 30, colors.red, TOP - 2, 34, true)
	summaryLabel = PostKit.paragraph(paper, "Summary", 17, colors.ink, UDim2.fromOffset(infoX, TOP + 36), UDim2.fromOffset(INFO_COLUMN, 42))
	infoLine("RarityHeader", "Bonus en wat ontmantelen geeft, in de gekozen tier", 16, colors.inkMuted, TOP + 86, 22)
	local rarityTop = TOP + 114
	local rarityHeight = #Attachments.rarityOrder * (RARITY_ROW + 5)
	rarityRows = container("Rarities", infoX, rarityTop, INFO_COLUMN, rarityHeight)
	local tierTop = rarityTop + rarityHeight + 14
	infoLine("TierHeader", "Tier: klik om bonus en prijs te zien", 16, colors.inkMuted, tierTop, 22)
	tierRow = container("Tiers", infoX, tierTop + 30, INFO_COLUMN, 30)
	tierText = infoLine("TierText", "", 17, colors.ink, tierTop + 68, 24)

	local viewX = infoX + INFO_COLUMN + EDGE
	local function hang(name: string, y: number, height: number, caption: string?, bottom: number?): (Frame, ViewportFrame)
		local photo, window = PostKit.photo(paper, name, UDim2.fromOffset(viewX, y), UDim2.new(1, -viewX - EDGE, 0, height), caption, bottom)
		local view = ModelWindow.new(window, "Model")
		view.Size = UDim2.fromScale(1, 1)
		return photo, view
	end
	local _, alone = hang("Alone", TOP, 262, "Zo ziet hij eruit")
	aloneWindow = alone
	local onWeapon, onWeaponView = hang("OnWeapon", TOP + 262 + 18, 268, nil, 56)
	weaponWindow = onWeaponView
	local function arrow(text: string, x: UDim2, step: number)
		local button = PostKit.button(onWeapon, if step < 0 then "Previous" else "Next", text, x, UDim2.fromOffset(44, 36))
		button.Activated:Connect(function()
			local count = #weaponIds()
			weaponIndex = (weaponIndex - 1 + step) % count + 1
			renderModels()
			loadShown()
		end)
	end
	arrow("<", UDim2.new(0, 12, 1, -46), -1)
	arrow(">", UDim2.new(1, -56, 1, -46), 1)
	weaponName = PostKit.text(onWeapon, "Weapon", "", 21, colors.ink, true)
	weaponName.TextXAlignment = Enum.TextXAlignment.Center
	weaponName.AnchorPoint = Vector2.new(0.5, 1)
	weaponName.Position = UDim2.new(0.5, 0, 1, -10)
	weaponName.Size = UDim2.new(1, -120, 0, 36)

	screen.Parent = player:WaitForChild("PlayerGui")

	MenuStack.register(MENU_NAME, function(visible: boolean)
		screen.Enabled = visible
		if visible then
			UiKit.popIn(menu)
		end
	end, { back = close })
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
