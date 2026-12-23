--!strict
-- The crow trader's menu at the Kraaienmarkt. Opens when the server sends "OpenCrowMarket" (prompt
-- "Handelen" at the crow).
--   Left: all your attachments (also those on a weapon), best first; click one to choose it.
--   Right: the chosen one, three ways to roll it again (Config/Reroll) with their price in Schroot,
--   and the outcome: it spins for a moment (Reroll.rollTime) and lands, green when it got better.
-- Only asks the server ("RerollAttachment"); the result comes back with "RerollResult" and in the
-- AttachmentData attribute.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local Attachments = require(ReplicatedStorage.Shared.Config.Attachments)
local GameState = require(ReplicatedStorage.Shared.GameState)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Reroll = require(ReplicatedStorage.Shared.Config.Reroll)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local WeaponTiers = require(ReplicatedStorage.Shared.Config.WeaponTiers)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local CrowTrader = require(script.Parent.CrowTrader)

type Attachment = AttachmentUtil.Attachment

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.colors

local MENU_NAME = "CrowMarket"
local PADDING = 20
local HEADER_HEIGHT = 70
local LIST_WIDTH = 430
local ROW_HEIGHT = 64
local TIER_BADGE = 36
local MODE_TEXT = {
	Tier = "Nieuwe tier (F tot SSS). De bonus blijft.",
	Rarity = "Een stap hoger of lager, met een nieuwe bonus.",
	Both = "Allebei tegelijk, iets goedkoper.",
}
local WAIT_SECONDS = 3 -- give up waiting for the server after this

local player = Players.LocalPlayer

local CrowMarketController = {}

local gui: ScreenGui
local list: ScrollingFrame
local scrapLabel: TextLabel
local chosenCard: Frame
local chosenTitle: TextLabel
local chosenBadge: TextLabel?
local chosenText: TextLabel
local modeButtons: { [string]: TextButton } = {}
local resultCard: Frame
local resultTitle: TextLabel
local resultText: TextLabel
local selectedId: string? = nil
local busyUntil = 0 -- os.clock(): waiting for the server or the spin
local rolling = false
local frozen = false -- from the request until the outcome has landed: the menu keeps showing the old one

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

local function scrap(): number
	local value = player:GetAttribute(PlayerAttr.Scrap)
	return if typeof(value) == "number" then value else 0
end

-- Every attachment, best first; with the weapon it sits on.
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

local function where(collection: AttachmentUtil.Collection, attachment: Attachment): string
	local weaponId = AttachmentUtil.equippedOn(collection, attachment.id)
	return if weaponId and Weapons[weaponId] then `op {Weapons[weaponId].displayName}` else "in je inventaris"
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
		local info = newLabel(row, `{AttachmentUtil.describe(attachment)}  ·  {where(collection, attachment)}`, Theme.fonts.body, 15, colors.text)
		info.Position = UDim2.fromOffset(12, 34)
		info.Size = UDim2.new(1, -22, 0, 20)
		row.Activated:Connect(function()
			if rolling then
				return
			end
			selectedId = attachment.id
			SoundPlayer.play("Click")
			CrowMarketController.refresh()
		end)
	end
end

local function renderChosen(collection: AttachmentUtil.Collection)
	local attachment = if selectedId then AttachmentUtil.find(collection, selectedId) else nil
	if chosenBadge then
		chosenBadge:Destroy()
		chosenBadge = nil
	end
	scrapLabel.Text = `Schroot: {UiKit.formatNumber(scrap())}`
	if not attachment then
		chosenTitle.Text = "Kies links een attachment"
		chosenTitle.TextColor3 = colors.textMuted
		chosenTitle.Position = UDim2.fromOffset(16, 12)
		chosenText.Text = "De kraai lot het opnieuw voor Schroot. Het is een gok: de uitkomst blijft, ook als hij slechter is."
	else
		chosenBadge = UiKit.tierBadge(chosenCard, AttachmentUtil.tierOf(attachment), AttachmentUtil.tierColor(attachment), UDim2.fromOffset(16, 16), UDim2.fromOffset(TIER_BADGE + 6, 24))
		chosenTitle.Text = AttachmentUtil.title(attachment)
		chosenTitle.TextColor3 = AttachmentUtil.color(attachment)
		chosenTitle.Position = UDim2.fromOffset(28 + TIER_BADGE, 12)
		chosenText.Text = `{AttachmentUtil.describe(attachment)}\n{Attachments.rarities[attachment.rarity].displayName}, tier {AttachmentUtil.tierOf(attachment)}, {where(collection, attachment)}`
	end
	local busy = rolling or os.clock() < busyUntil
	for _, mode in Reroll.modes do
		local button = modeButtons[mode]
		local cost = if attachment then AttachmentUtil.rerollCost(attachment, mode) else 0
		local affordable = attachment ~= nil and scrap() >= cost
		button.Text = if attachment then `{Reroll.modeNames[mode]}  ·  {UiKit.formatNumber(cost)} Schroot` else Reroll.modeNames[mode]
		button.BackgroundColor3 = if affordable and not busy then colors.button else colors.buttonDisabled
		button.TextColor3 = if affordable and not busy then colors.buttonText else colors.textMuted
		button.AutoButtonColor = affordable and not busy
	end
end

function CrowMarketController.refresh(force: boolean?)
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

local function request(mode: string)
	if rolling or os.clock() < busyUntil or not selectedId then
		return
	end
	local attachment = AttachmentUtil.find(AttachmentUtil.forPlayer(player), selectedId)
	if not attachment or scrap() < AttachmentUtil.rerollCost(attachment, mode) then
		return
	end
	busyUntil = os.clock() + WAIT_SECONDS
	SoundPlayer.play("Click")
	CrowMarketController.refresh()
	frozen = true
	Remotes.get("RerollAttachment"):FireServer(selectedId, mode)
end

-- The outcome spins through random tiers and rarities, slows down and lands on `new`.
local function showResult(old: Attachment, new: Attachment, mode: string)
	rolling = true
	resultCard.Visible = true
	resultText.Text = ""
	local start = os.clock()
	local step = 0.05
	while os.clock() - start < Reroll.rollTime do
		local fake = table.clone(new)
		if mode ~= "Rarity" then
			fake.tier = WeaponTiers.order[math.random(1, #WeaponTiers.order)]
		end
		if mode ~= "Tier" then
			fake.rarity = Attachments.rarityOrder[math.random(1, #Attachments.rarityOrder)]
		end
		resultTitle.Text = `{AttachmentUtil.tierOf(fake)}  {AttachmentUtil.title(fake)}`
		resultTitle.TextColor3 = AttachmentUtil.color(fake)
		SoundPlayer.play("RerollTick")
		task.wait(step)
		step *= 1.18 -- slows down
	end
	local oldValue, newValue = AttachmentUtil.bonusOf(old), AttachmentUtil.bonusOf(new)
	local better = newValue > oldValue + 1e-6
	local same = math.abs(newValue - oldValue) <= 1e-6
	resultTitle.Text = `{AttachmentUtil.tierOf(new)}  {AttachmentUtil.title(new)}`
	resultTitle.TextColor3 = AttachmentUtil.color(new)
	local verdict = if better then "Beter!" elseif same then "Even goed." else "Slechter..."
	resultText.Text = `{verdict}  Was: {AttachmentUtil.tierOf(old)} {AttachmentUtil.title(old)}\n{AttachmentUtil.describe(new)}`
	resultText.TextColor3 = if better then colors.good elseif same then colors.text else colors.dangerText
	UiKit.flash(resultCard, if better then colors.good else colors.danger)
	SoundPlayer.play(if better then "RerollBetter" else "RerollWorse")
	CrowTrader.react(better)
	rolling = false
	frozen = false
	busyUntil = 0
	CrowMarketController.refresh()
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "CrowMarket"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Enabled = false
	local menu = UiKit.menuBoard(gui, Reroll.menuSize)
	local title = newLabel(menu, "Kraaienmarkt", Theme.fonts.title, 44, colors.gold)
	title.Position = UDim2.fromOffset(PADDING, 10)
	title.Size = UDim2.fromOffset(320, 46)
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
	local rightWidth = Reroll.menuSize.X - rightX - PADDING
	chosenCard = UiKit.frame(menu, "Chosen", colors.row, UDim2.fromOffset(rightX, top), UDim2.fromOffset(rightWidth, 116))
	UiKit.border(chosenCard, colors.goldDark, 1)
	chosenTitle = newLabel(chosenCard, "", Theme.fonts.title, 26, colors.text)
	chosenTitle.Size = UDim2.new(1, -(40 + TIER_BADGE), 0, 32)
	chosenText = newLabel(chosenCard, "", Theme.fonts.body, 17, colors.text)
	chosenText.TextWrapped = true
	chosenText.TextTruncate = Enum.TextTruncate.None
	chosenText.TextYAlignment = Enum.TextYAlignment.Top
	chosenText.Position = UDim2.fromOffset(16, 50)
	chosenText.Size = UDim2.new(1, -32, 0, 60)

	local y = top + 128
	for _, mode in Reroll.modes do
		local button = newButton(menu, "", 22)
		button.Name = mode
		button.Position = UDim2.fromOffset(rightX, y)
		button.Size = UDim2.fromOffset(rightWidth, 40)
		button.Activated:Connect(function()
			request(mode)
		end)
		modeButtons[mode] = button
		local hint = newLabel(menu, MODE_TEXT[mode], Theme.fonts.body, 15, colors.textMuted)
		hint.Position = UDim2.fromOffset(rightX + 4, y + 42)
		hint.Size = UDim2.fromOffset(rightWidth, 18)
		y += 68
	end

	resultCard = UiKit.frame(menu, "Result", colors.panel, UDim2.fromOffset(rightX, y + 4), UDim2.new(0, rightWidth, 1, -(y + 4 + PADDING)))
	UiKit.border(resultCard, colors.gold, 2)
	resultCard.Visible = false
	resultTitle = newLabel(resultCard, "", Theme.fonts.title, 30, colors.text)
	resultTitle.TextXAlignment = Enum.TextXAlignment.Center
	resultTitle.Position = UDim2.fromOffset(12, 12)
	resultTitle.Size = UDim2.new(1, -24, 0, 40)
	resultText = newLabel(resultCard, "", Theme.fonts.body, 18, colors.text)
	resultText.TextXAlignment = Enum.TextXAlignment.Center
	resultText.TextYAlignment = Enum.TextYAlignment.Top
	resultText.TextWrapped = true
	resultText.TextTruncate = Enum.TextTruncate.None
	resultText.Position = UDim2.fromOffset(12, 58)
	resultText.Size = UDim2.new(1, -24, 1, -66)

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

function CrowMarketController:Start()
	build()
	CrowMarketController.refresh()
	Remotes.get("OpenCrowMarket").OnClientEvent:Connect(function()
		resultCard.Visible = false
		CrowMarketController.refresh()
		MenuStack.open(MENU_NAME)
	end)
	Remotes.get("RerollResult").OnClientEvent:Connect(function(old: Attachment, new: Attachment, mode: string)
		task.spawn(showResult, old, new, mode)
	end)
	player:GetAttributeChangedSignal(PlayerAttr.AttachmentData):Connect(function()
		CrowMarketController.refresh()
	end)
	player:GetAttributeChangedSignal(PlayerAttr.Scrap):Connect(function()
		CrowMarketController.refresh()
	end)
	-- Walking away from the crow closes the menu.
	RunService.Heartbeat:Connect(function()
		if busyUntil > 0 and os.clock() > busyUntil and not rolling then
			busyUntil = 0
			frozen = false -- no answer (too far away, too little Schroot): the server sent a toast
			CrowMarketController.refresh()
		end
		local position = rootPosition()
		if MenuStack.isOpen(MENU_NAME) and position and (position - CrowTrader.position()).Magnitude > LobbyModels.crow.menuDistance then
			MenuStack.close(MENU_NAME)
		end
	end)
end

return CrowMarketController
