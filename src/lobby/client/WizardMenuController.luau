--!strict
-- The wizard's menu in the tower on the cliff. Opens when the server sends "OpenWizard" (prompt
-- "Betoveren" at the wizard).
--   Left: all your attachments (also those on a weapon), best first, with their enchantments.
--   Right: the chosen one, its places (1, a Mythic 2, a Divine 3) with what is in them and a button to empty a
--   full one, the button "Betoveren" with its price in Schroot, and what the weapon it sits on gets
--   in total (levels added up, combinations). The outcome spins through the kinds (Enchantments.
--   rollTime) and lands with the colour of the enchantment and a stamp; the wizard raises his staff.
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
local OddsUtil = require(ReplicatedStorage.Shared.OddsUtil)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local AttachmentPicker = require(script.Parent.AttachmentPicker)
local OddsPanel = require(script.Parent.OddsPanel)
local Wizard = require(script.Parent.Wizard)

type Attachment = AttachmentUtil.Attachment
type Enchant = AttachmentUtil.Enchant

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.post.colors

local MENU_NAME = "Wizard"
local PLACE_TOP = AttachmentPicker.TOP + AttachmentPicker.PHOTO.Y + 14
local PLACE_ROW = 66
local PLACE_GAP = 6
local PLACES = 3 -- as many as the best rarity has
local LOCKED_PLACE = { "", "alleen bij Mythisch en Goddelijk", "alleen bij Goddelijk" }
local REMOVE_BUTTON = Vector2.new(170, 42)
local ENCHANT_HEIGHT = 48
local WEAPON_HEIGHT = 52
local WAIT_SECONDS = 3 -- give up waiting for the server after this

local player = Players.LocalPlayer

local WizardMenuController = {}

local gui: ScreenGui
local list: AttachmentPicker.List
local scrapLabel: TextLabel
local photo: AttachmentPicker.Photo
local fillName: (attachment: Attachment?, title: string, text: string) -> ()
local placeRows: { Frame } = {}
local enchantButton: TextButton
local weaponSheet: Frame
local weaponText: TextLabel
local outcome: AttachmentPicker.Outcome
local selectedId: string? = nil
local busyUntil = 0 -- os.clock(): waiting for the server or the spin
local rolling = false
local frozen = false -- from the request until the outcome has landed: the menu keeps showing the old state

local function busy(): boolean
	return rolling or os.clock() < busyUntil
end

local function enchantLine(attachment: Attachment): string
	local names: { string } = {}
	for _, enchant in AttachmentUtil.enchantsOf(attachment) do
		table.insert(names, EnchantUtil.name(enchant))
	end
	local free = AttachmentUtil.places(attachment) - #names
	for _ = 1, free do
		table.insert(names, "leeg")
	end
	return if #names == free then "geen betovering" else table.concat(names, ", ")
end

local function renderList(collection: AttachmentUtil.Collection)
	AttachmentPicker.fillList(list, collection, selectedId, function(attachment: Attachment)
		return `{enchantLine(attachment)}  ·  {(AttachmentPicker.where(collection, attachment))}`
	end, function(id: string)
		if not rolling then
			selectedId = id
			outcome.hide()
			WizardMenuController.refresh()
		end
	end)
end

local function requestRemove(index: number)
	if busy() or not selectedId then
		return
	end
	local attachment = AttachmentUtil.find(AttachmentUtil.forPlayer(player), selectedId)
	if not attachment or not AttachmentUtil.enchantsOf(attachment)[index] or AttachmentPicker.scrap() < EnchantUtil.removeCost(attachment) then
		return
	end
	busyUntil = os.clock() + WAIT_SECONDS
	Remotes.get("RemoveEnchant"):FireServer(selectedId, index)
end

local function renderPlaces(attachment: Attachment?)
	local enchants = if attachment then AttachmentUtil.enchantsOf(attachment) else {}
	local places = if attachment then AttachmentUtil.places(attachment) else 0
	for index, row in placeRows do
		row.Visible = attachment ~= nil
		local name = row:FindFirstChild("Name") :: TextLabel
		local text = row:FindFirstChild("Text") :: TextLabel
		local remove = row:FindFirstChild("Remove") :: TextButton
		local enchant = enchants[index]
		local stripe = row:FindFirstChild("Stripe") :: Frame
		if enchant and attachment then
			name.Text = EnchantUtil.name(enchant)
			name.TextColor3 = colors.ink
			stripe.BackgroundColor3 = EnchantUtil.color(enchant.kind)
			text.Text = EnchantUtil.describe(enchant.kind, enchant.level)
			remove.Visible = true
			local cost = EnchantUtil.removeCost(attachment)
			remove.Text = `Leegmaken · {UiKit.formatNumber(cost)}`
			PostKit.setEnabled(remove, AttachmentPicker.scrap() >= cost and not busy(), colors.enamel)
		else
			name.Text = `Plek {index}: leeg`
			name.TextColor3 = colors.inkMuted
			stripe.BackgroundColor3 = colors.paperDark
			text.Text = "Nog geen betovering"
			remove.Visible = false
			if index > places then
				name.Text = `Plek {index}`
				text.Text = LOCKED_PLACE[index]
			end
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
	local scrap = AttachmentPicker.scrap()
	scrapLabel.Text = UiKit.formatNumber(scrap)
	photo.show(attachment)
	local weaponId: string? = nil
	if attachment then
		local place
		place, weaponId = AttachmentPicker.where(collection, attachment)
		fillName(attachment, AttachmentUtil.title(attachment), `{AttachmentUtil.describe(attachment)}\n{place}`)
	else
		fillName(nil, "Kies links een attachment", "De tovenaar legt er een willekeurige betovering op (niveau I tot III). Mythisch heeft twee plekken, Goddelijk drie.")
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
	PostKit.setEnabled(enchantButton, room and scrap >= cost and not busy(), colors.red)
	weaponSheet.Visible = attachment ~= nil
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
	if not attachment or not EnchantUtil.hasRoom(attachment) or AttachmentPicker.scrap() < EnchantUtil.cost(attachment) then
		return
	end
	busyUntil = os.clock() + WAIT_SECONDS
	WizardMenuController.refresh()
	frozen = true
	Remotes.get("EnchantAttachment"):FireServer(selectedId)
end

-- The outcome spins through random kinds and levels, slows down and lands on `enchant`.
local function showResult(enchant: Enchant)
	rolling = true
	local start = os.clock()
	local step = 0.05
	while os.clock() - start < Enchantments.rollTime do
		local kind = Enchantments.kindOrder[math.random(1, #Enchantments.kindOrder)]
		local fake = { kind = kind, level = math.random(1, Enchantments.maxLevel) }
		outcome.show(EnchantUtil.name(fake), "De tovenaar mompelt...", EnchantUtil.color(kind))
		SoundPlayer.play("RerollTick")
		task.wait(step)
		step *= 1.18 -- slows down
	end
	local color = EnchantUtil.color(enchant.kind)
	local strong = enchant.level >= Enchantments.maxLevel
	outcome.show(EnchantUtil.name(enchant), EnchantUtil.describe(enchant.kind, enchant.level), color, if strong then "NIVEAU III" else "BETOVERD")
	UiKit.flash(outcome.sheet, color)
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
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Enabled = false
	local menu, surface = PostKit.workSurface(gui, Enchantments.menuSize, "Tovenaarstoren", 300)
	scrapLabel = PostKit.purse(menu, "Scrap")
	PostKit.closeButton(menu, function()
		MenuStack.close(MENU_NAME)
	end)
	list = AttachmentPicker.newList(surface, function()
		WizardMenuController.refresh()
	end)
	photo = AttachmentPicker.newPhoto(surface)
	fillName = AttachmentPicker.newNameSheet(surface)

	local x = AttachmentPicker.RIGHT
	local width = UDim.new(1, -x - AttachmentPicker.EDGE)
	local y = PLACE_TOP
	for index = 1, PLACES do
		local row = PostKit.paper(surface, `Place{index}`, UDim2.fromOffset(x, y), UDim2.new(width, UDim.new(0, PLACE_ROW)))
		UiKit.frame(row, "Stripe", colors.paperDark, UDim2.new(), UDim2.new(0, 12, 1, 0))
		AttachmentPicker.line(row, "Name", "", 20, colors.ink, UDim2.fromOffset(26, 4), UDim2.new(1, -REMOVE_BUTTON.X - 44, 0, 25))
		PostKit.paragraph(row, "Text", 16, colors.inkMuted, UDim2.fromOffset(26, 28), UDim2.new(1, -REMOVE_BUTTON.X - 44, 0, 38))
		local remove = PostKit.button(row, "Remove", "", UDim2.new(1, -8, 0.5, 0), UDim2.fromOffset(REMOVE_BUTTON.X, REMOVE_BUTTON.Y))
		remove.AnchorPoint = Vector2.new(1, 0.5)
		remove.TextSize = 17
		remove.Activated:Connect(function()
			requestRemove(index)
		end)
		placeRows[index] = row
		y += PLACE_ROW + PLACE_GAP
	end
	enchantButton = PostKit.button(surface, "Enchant", "Betoveren", UDim2.fromOffset(x, y + 2), UDim2.new(width, UDim.new(0, ENCHANT_HEIGHT)), colors.red)
	enchantButton.TextSize = 22
	enchantButton.Activated:Connect(requestEnchant)
	y += ENCHANT_HEIGHT + 12

	-- What the weapon it sits on gets in total.
	weaponSheet = PostKit.paper(surface, "Weapon", UDim2.fromOffset(x, y), UDim2.new(width, UDim.new(0, WEAPON_HEIGHT)))
	weaponText = PostKit.paragraph(weaponSheet, "Text", 17, colors.ink, UDim2.fromOffset(14, 6), UDim2.new(1, -28, 1, -10))
	weaponText.TextYAlignment = Enum.TextYAlignment.Center
	outcome = AttachmentPicker.newOutcome(surface, y + WEAPON_HEIGHT + 10)
	local panel = OddsPanel.new(menu)
	OddsPanel.button(surface, UDim2.fromOffset(x, 22), function()
		if not rolling then
			panel.open({
				title = "Betoveren: alle kansen",
				tabs = { "Betoveren" },
				tab = 1,
				sheet = function(): OddsUtil.Sheet
					return OddsUtil.enchant()
				end,
			})
		end
	end)

	gui.Parent = player:WaitForChild("PlayerGui")
	MenuStack.register(MENU_NAME, function(visible: boolean)
		gui.Enabled = visible
		if visible then
			UiKit.popIn(menu)
		else
			outcome.hide()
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
		outcome.hide()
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
