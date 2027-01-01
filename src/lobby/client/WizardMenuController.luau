--!strict
-- The wizard's menu in the tower on the cliff. Opens when the server sends "OpenWizard" (prompt
-- "Betoveren" at the wizard).
-- His tower: the chosen attachment floats in a magic circle with the six enchantments around it, the
-- seven kinds and your attachments (also those on a weapon) lie on the shelf below. On the right its places
-- (1, a Mythic 2, a Divine 3) with a button to empty a full one, the button "Betoveren" with its price in
-- Schroot, and what the weapon it sits on gets in total (levels added up, combinations). A light runs
-- around the circle (Enchantments.rollTime) and stops at the outcome; the wizard raises his staff.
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
local SceneKit = require(ReplicatedStorage.Shared.SceneKit)
local UiImages = require(ReplicatedStorage.Shared.Config.UiImages)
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
local PLACES = 3 -- as many as the best rarity has
local LOCKED_PLACE = { "", "alleen bij Mythisch en Goddelijk", "alleen bij Goddelijk" }
local PLACE_TOP, PLACE_ROW, PLACE_GAP = 52, 62, 7
-- The circle in the picture (assets/ui/scenes.html, "tower")
local CIRCLE = Vector2.new(519, 277)
local ORBS, ORB = Vector2.new(191, 187.5), 92
local TILE = Vector2.new(84, 86)
local KIND_WIDTHS = { 84, 116, 110, 146, 152, 164, 104, 112 } -- "Alles", then Attachments.slotOrder
local WAIT_SECONDS = 3 -- give up waiting for the server after this

local player = Players.LocalPlayer

local WizardMenuController = {}

local gui: ScreenGui
local list: AttachmentPicker.List
local scrapLabel: TextLabel
local photo: AttachmentPicker.Photo
local says: TextLabel
local board: Frame
local panelFrame: Frame
local nameLabel: TextLabel
local infoLabel: TextLabel
local badge: TextLabel
local light: Frame -- around one of the enchantments
local lightRim: UIStroke
local outcome: Frame
local outcomeText: TextLabel
local placeRows: { Frame } = {}
local enchantButton: TextButton
local setPrice: (text: string, coins: number?, scrap: number?) -> ()
local weaponTitle: TextLabel
local weaponText: TextLabel
local selectedId: string? = nil
local busyUntil = 0 -- os.clock(): waiting for the server or the spin
local rolling = false
local frozen = false -- from the request until the outcome has landed: the menu keeps showing the old state

local function busy(): boolean
	return rolling or os.clock() < busyUntil
end

-- The light stands at this enchantment (nil = off).
local function shine(kind: string?)
	local index = if kind then table.find(Enchantments.kindOrder, kind :: any) else nil
	light.Visible = index ~= nil
	if index and kind then
		local angle = math.rad(index * 60 - 120)
		light.Position = UDim2.fromOffset(CIRCLE.X + math.cos(angle) * ORBS.X, CIRCLE.Y + math.sin(angle) * ORBS.Y)
		lightRim.Color = EnchantUtil.color(kind):Lerp(Color3.new(1, 1, 1), 0.45)
	end
end

local function showOutcome(text: string?, color: Color3?)
	outcome.Visible = text ~= nil
	outcomeText.Text = text or ""
	outcome.BackgroundColor3 = (color or colors.card):Lerp(Color3.new(1, 1, 1), 0.55)
end

local function pick(id: string)
	if not rolling and id ~= selectedId then
		selectedId = id
		shine(nil)
		showOutcome(nil)
		local lines = LobbyModels.wizard.menuLines
		says.Text = lines[math.random(1, #lines)]
		WizardMenuController.refresh()
		UiKit.reveal(panelFrame)
	end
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
		local name = row:FindFirstChild("Name") :: TextLabel
		local text = row:FindFirstChild("Text") :: TextLabel
		local remove = row:FindFirstChild("Remove") :: TextButton
		local charm = row:FindFirstChild("Picture") :: ImageLabel
		local rim = row:FindFirstChildOfClass("UIStroke") :: UIStroke
		local enchant = enchants[index]
		row.Visible = attachment ~= nil
		charm.Visible = enchant ~= nil
		remove.Visible = enchant ~= nil
		name.Position = UDim2.fromOffset(if enchant then 62 else 16, 5)
		text.Position = UDim2.fromOffset(if enchant then 62 else 16, 26)
		name.Size = UDim2.new(1, if enchant then -62 - 104 else -32, 0, 22)
		text.Size = UDim2.new(1, if enchant then -62 - 104 else -32, 0, 34)
		if enchant and attachment then
			local color = EnchantUtil.color(enchant.kind)
			rim.Color = color
			row.BackgroundColor3 = color:Lerp(colors.night, 0.75)
			SceneKit.setPicture(charm, `Charm{enchant.kind}`)
			name.Text = EnchantUtil.name(enchant)
			name.TextColor3 = colors.cream
			text.Text = EnchantUtil.describe(enchant.kind, enchant.level)
			local cost = EnchantUtil.removeCost(attachment)
			remove.Text = `Leegmaken\n{UiKit.formatNumber(cost)} Schroot`
			PostKit.setEnabled(remove, AttachmentPicker.scrap() >= cost and not busy(), colors.enamel)
		else
			local open = index <= places
			rim.Color = if open then Color3.fromRGB(185, 155, 232) else colors.enamelLight
			row.BackgroundColor3 = colors.night
			name.Text = if open then `Plek {index} is nog leeg` else `Plek {index}`
			name.TextColor3 = if open then Color3.fromRGB(217, 200, 255) else colors.creamMuted
			text.Text = if open then "Hier komt je volgende betovering" else LOCKED_PLACE[index]
		end
	end
end

local function weaponSummary(collection: AttachmentUtil.Collection, weaponId: string?): (string, string)
	if not weaponId then
		return "Nog in je kist", "Zet het op een wapen in de werkbank om de betovering te gebruiken."
	end
	local weapon = Weapons[weaponId].displayName
	local effects = EnchantUtil.forWeapon(collection, weaponId)
	if not effects.any then
		return weapon, "Heeft nog geen betoveringen."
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
	local text = table.concat(parts, " · ")
	if #combos > 0 then
		text ..= `\nCombinatie: {table.concat(combos, ", ")}`
	end
	return `{weapon} samen`, text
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
		nameLabel.Text = AttachmentUtil.title(attachment)
		infoLabel.Text = `{AttachmentUtil.describe(attachment)}, {place}`
		badge.Text = AttachmentUtil.tierOf(attachment)
		badge.BackgroundColor3 = AttachmentUtil.tierColor(attachment)
	else
		nameLabel.Text = "Kies een attachment"
		infoLabel.Text = "De tovenaar legt er een willekeurige betovering op, van niveau I tot III. De meeste attachments hebben één plek, een Mythisch twee en een Goddelijk drie."
		says.Text = "Kies iets van de plank. De sterren kiezen de betovering."
	end
	badge.Visible = attachment ~= nil
	infoLabel.Size = UDim2.new(1, -36, 0, if attachment then 18 else 90)
	nameLabel.Position = UDim2.fromOffset(if attachment then 76 else 18, 8)
	renderPlaces(attachment)
	local cost = if attachment then EnchantUtil.cost(attachment) else 0
	local room = attachment ~= nil and EnchantUtil.hasRoom(attachment)
	if not attachment then
		setPrice("Betoveren")
	elseif room then
		setPrice("Betoveren", 0, cost)
	else
		setPrice("Maak eerst een plek leeg")
	end
	PostKit.setEnabled(enchantButton, room and scrap >= cost and not busy(), colors.gold)
	weaponTitle.Visible, weaponText.Visible = attachment ~= nil, attachment ~= nil
	if attachment then
		weaponTitle.Text, weaponText.Text = weaponSummary(collection, weaponId)
	end
end

function WizardMenuController.refresh(force: boolean?)
	if not gui or (frozen and not force) then
		return
	end
	local collection = AttachmentUtil.forPlayer(player)
	if selectedId and not AttachmentUtil.find(collection, selectedId) then
		selectedId = nil
	end
	if gui.Enabled then
		list.update(collection, selectedId)
	end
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
	says.Text = "Mompel, mompel... hocus..."
	local start = os.clock()
	local step = 0.05
	while os.clock() - start < Enchantments.rollTime do
		local kind = Enchantments.kindOrder[math.random(1, #Enchantments.kindOrder)]
		local fake = { kind = kind, level = math.random(1, Enchantments.maxLevel) }
		shine(kind)
		showOutcome(EnchantUtil.name(fake), EnchantUtil.color(kind))
		SoundPlayer.play("RerollTick")
		task.wait(step)
		step *= 1.18 -- slows down
	end
	local color = EnchantUtil.color(enchant.kind)
	local strong = enchant.level >= Enchantments.maxLevel
	shine(enchant.kind)
	showOutcome(EnchantUtil.name(enchant), color)
	says.Text = `{EnchantUtil.name(enchant)}! {EnchantUtil.describe(enchant.kind, enchant.level)}.`
	UiKit.flash(outcome, color)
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
	board = SceneKit.board(gui, UiImages.scenes.Tower)
	SceneKit.sign(board, "Tovenaarstoren", CIRCLE.X, 4, 340)
	scrapLabel = PostKit.money(board, "Purse", UDim2.fromOffset(18, 14), UDim2.fromOffset(160, 40), "Scrap")
	PostKit.closeButton(board, function()
		MenuStack.close(MENU_NAME)
	end)
	SceneKit.picture(board, "Wizard", UDim2.fromOffset(-36, 158), UDim2.fromOffset(346, 346))
	says = SceneKit.bubble(board, UDim2.fromOffset(14, 74), UDim2.fromOffset(284, 104), 92)

	-- The circle
	photo = AttachmentPicker.newPhoto(board, UDim2.fromOffset(CIRCLE.X - 110, CIRCLE.Y - 96), Vector2.new(220, 166))
	light = UiKit.frame(board, "Light", colors.goldText, UDim2.new(), UDim2.fromOffset(ORB, ORB))
	light.AnchorPoint = Vector2.new(0.5, 0.5)
	light.BackgroundTransparency = 1
	light.Visible = false
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = light
	lightRim = UiKit.border(light, colors.goldText, 6)
	outcome = PostKit.tile(board, "Outcome", UDim2.fromOffset(CIRCLE.X - 90, CIRCLE.Y + 78), UDim2.fromOffset(180, 44))
	outcome.ZIndex = 3
	outcome.Visible = false
	outcomeText = PostKit.text(outcome, "Text", "", 25, colors.ink, true)
	outcomeText.TextXAlignment = Enum.TextXAlignment.Center
	outcomeText.Position, outcomeText.Size = UDim2.fromOffset(0, 3), UDim2.fromScale(1, 1)

	-- The chosen attachment and its places
	local panel = SceneKit.panel(board, "Panel", UDim2.fromOffset(824, 74), UDim2.fromOffset(394, 420), colors.night)
	panelFrame = panel
	nameLabel = AttachmentPicker.line(panel, "Title", "", 22, colors.goldText, UDim2.fromOffset(76, 8), UDim2.new(1, -90, 0, 30))
	nameLabel.FontFace = Theme.post.fonts.typed
	badge = PostKit.tierBadge(panel, "F", colors.inkMuted, UDim2.fromOffset(18, 12), UDim2.fromOffset(48, 24))
	infoLabel = PostKit.paragraph(panel, "Info", 15, colors.creamMuted, UDim2.fromOffset(18, 37), UDim2.new())
	local y = PLACE_TOP + 7
	for index = 1, PLACES do
		local row = UiKit.frame(panel, `Place{index}`, colors.night, UDim2.fromOffset(16, y), UDim2.new(1, -32, 0, PLACE_ROW))
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 9)
		corner.Parent = row
		UiKit.border(row, colors.enamelLight, 2)
		SceneKit.picture(row, "CharmFire", UDim2.fromOffset(5, 5), UDim2.fromOffset(52, 52))
		AttachmentPicker.line(row, "Name", "", 18, colors.cream, UDim2.new(), UDim2.new())
		PostKit.paragraph(row, "Text", 14, colors.creamMuted, UDim2.new(), UDim2.new())
		local remove = PostKit.button(row, "Remove", "", UDim2.new(1, -7, 0.5, 0), UDim2.fromOffset(92, 46))
		remove.AnchorPoint = Vector2.new(1, 0.5)
		remove.TextSize = 13
		remove.Activated:Connect(function()
			requestRemove(index)
		end)
		placeRows[index] = row
		y += PLACE_ROW + PLACE_GAP
	end
	enchantButton = PostKit.button(panel, "Enchant", "", UDim2.fromOffset(16, y + 4), UDim2.new(1, -32, 0, 54), colors.gold)
	enchantButton.TextSize = 24
	setPrice = SceneKit.price(enchantButton)
	enchantButton.Activated:Connect(requestEnchant)
	y += 70
	weaponTitle = AttachmentPicker.line(panel, "WeaponTitle", "", 16, colors.goldText, UDim2.fromOffset(18, y), UDim2.new(1, -36, 0, 20))
	weaponText = PostKit.paragraph(panel, "WeaponText", 14, colors.cream, UDim2.fromOffset(18, y + 21), UDim2.new(1, -36, 1, -y - 29))

	-- The shelf: the seven kinds, and the tiles next to each other
	local kinds = {}
	local x = 22
	for _, width in KIND_WIDTHS do
		table.insert(kinds, { position = UDim2.fromOffset(x, 520), size = Vector2.new(width, 42) })
		x += width + 8
	end
	list = AttachmentPicker.newList(board, {
		list = SceneKit.row(board, "Attachments", UDim2.fromOffset(16, 568), UDim2.fromOffset(1208, 116), 12),
		tile = TILE,
		sort = { position = UDim2.fromOffset(1096, 521), size = UDim2.fromOffset(122, 38) },
		kinds = kinds,
		wide = true,
		pick = pick,
	})
	local odds = OddsPanel.new(board)
	local details = OddsPanel.button(board, UDim2.fromOffset(1050, 16), function()
		if not rolling then
			odds.open({
				title = "Betoveren: alle kansen",
				tabs = { "Betoveren" },
				tab = 1,
				sheet = function(): OddsUtil.Sheet
					return OddsUtil.enchant()
				end,
			})
		end
	end)
	details.Size = UDim2.fromOffset(112, 38)

	gui.Parent = player:WaitForChild("PlayerGui")
	MenuStack.register(MENU_NAME, function(visible: boolean)
		gui.Enabled = visible
		if visible then
			WizardMenuController.refresh()
			UiKit.popIn(board)
		else
			shine(nil)
			showOutcome(nil)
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
		MenuStack.open(MENU_NAME)
	end)
	Remotes.get("EnchantResult").OnClientEvent:Connect(function(_attachment: Attachment?, enchant: Enchant, removed: boolean)
		if removed then
			busyUntil = 0
			SoundPlayer.play("EnchantRemove")
			Wizard.removed()
			shine(nil)
			showOutcome(nil)
			says.Text = "Poef! Weg is weg. De plek is weer vrij."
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
