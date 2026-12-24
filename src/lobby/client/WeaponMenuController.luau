--!strict
-- The menu with all weapons (lobby). Opens from the chest menu at the smithy (ChestController).
-- Left: all weapons with their status. Right: the chosen weapon's tier, stats and buttons to
-- take it into a match (slot 1, or slot 2 after upgrade Arsenal).
-- Only asks the server ("SetLoadout"); what you own comes back as Player attributes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local Chests = require(ReplicatedStorage.Shared.Config.Chests)
local Combat = require(ReplicatedStorage.Shared.Config.Combat)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local ModelWindow = require(ReplicatedStorage.Shared.ModelWindow)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local Viewmodel = require(ReplicatedStorage.Shared.Config.Viewmodel)
local WeaponModels = require(ReplicatedStorage.Shared.WeaponModels)
local WeaponTiers = require(ReplicatedStorage.Shared.Config.WeaponTiers)
local WeaponUtil = require(ReplicatedStorage.Shared.WeaponUtil)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.colors

local MENU_NAME = "WeaponMenu"
local LIST_WIDTH = 310
local ROW_HEIGHT = 54
local PADDING = 20
local HEADER_HEIGHT = 70
local DETAIL_PADDING = 22
local ICON_WIDTH = 84
local PREVIEW_TOP, PREVIEW_HEIGHT = 258, 120
local SIDE = math.rad(90) -- weapons are seen from the side, muzzle to the right
local SWAY, SWAY_SPEED = 0.6, 0.8 -- the big weapon turns left and right (radians, speed)

local player = Players.LocalPlayer

type Row = { button: TextButton, border: UIStroke, status: TextLabel, window: ViewportFrame, shown: string }
type StatBar = { fill: Frame, value: TextLabel }

local WeaponMenuController = {}

-- Set by ChestController: the button "Kisten" goes back to the chest menu.
WeaponMenuController.onChests = nil :: (() -> ())?

local gui: ScreenGui
local menu: Frame
local coinsLabel: TextLabel
local rows: { [string]: Row } = {}
local selectedId: string = Combat.starterWeaponId
local openedAt: Vector3? = nil
local preview: ViewportFrame
local previewShown = ""
local turnPreview: ((angle: number) -> ())? = nil
local loadStarted = false

local detail: {
	name: TextLabel,
	description: TextLabel,
	features: TextLabel,
	bars: { [string]: StatBar },
	tier: TextLabel,
	slots: { TextButton },
	loadout: TextLabel,
}

-- Stat bars: label, value for a weapon, and how the number is shown.
local STATS: { { key: string, label: string, get: (Weapons.WeaponConfig) -> number, format: (number) -> string } } = {
	{
		key = "damage",
		label = "Schade",
		get = function(w)
			return w.damage * w.pellets
		end,
		format = function(v)
			return tostring(math.floor(v + 0.5))
		end,
	},
	{
		key = "fireRate",
		label = "Vuursnelheid",
		get = function(w)
			return w.fireRate
		end,
		format = function(v)
			return `{v}/s`
		end,
	},
	{
		key = "magazine",
		label = "Magazijn",
		get = function(w)
			return w.magazineSize
		end,
		format = function(v)
			return tostring(v)
		end,
	},
	{
		key = "range",
		label = "Bereik",
		get = function(w)
			return w.range
		end,
		format = function(v)
			return `{v} studs`
		end,
	},
}

local statMax: { [string]: number } = {}

-- Short descriptions of what makes a weapon special.
local function featureText(weapon: Weapons.WeaponConfig): string
	local parts: { string } = {}
	if weapon.pellets > 1 then
		table.insert(parts, `Hagel ×{weapon.pellets}`)
	end
	if weapon.pierce > 1 then
		table.insert(parts, `Doorboort {weapon.pierce} vijanden`)
	end
	if weapon.explosionRadius > 0 then
		table.insert(parts, `Explosie {weapon.explosionRadius} studs`)
	end
	if weapon.burnDamagePerSecond > 0 then
		table.insert(parts, `Brand {weapon.burnDamagePerSecond}/s, {weapon.burnDuration} s`)
	end
	if weapon.slowMultiplier < 1 then
		table.insert(parts, `Vertraagt {math.floor((1 - weapon.slowMultiplier) * 100 + 0.5)}%`)
	end
	if weapon.spinUpTime > 0 then
		table.insert(parts, `Warmt op in {weapon.spinUpTime} s`)
	end
	if weapon.scope then
		table.insert(parts, "Scope")
	end
	if weapon.weakSpotMultiplier > 2 then
		table.insert(parts, `×{weapon.weakSpotMultiplier} op zwakke plekken`)
	end
	return table.concat(parts, "  ·  ")
end

local function getNumber(attribute: string): number
	local value = player:GetAttribute(attribute)
	return if typeof(value) == "number" then value else 0
end

local function loadout(): { string }
	return WeaponUtil.splitList(player:GetAttribute(PlayerAttr.Loadout))
end

local function newLabel(parent: Instance, text: string, font: Font, size: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.FontFace = font
	label.TextSize = size
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextWrapped = true
	label.Text = text
	label.Parent = parent
	return label
end

local function newButton(parent: Instance, text: string): TextButton
	local button = Instance.new("TextButton")
	button.AutoButtonColor = true
	button.BackgroundColor3 = colors.button
	button.FontFace = Theme.fonts.title
	button.TextSize = 20
	button.TextColor3 = colors.buttonText
	button.Text = text
	button.Parent = parent
	return button
end

local function setEnabled(button: TextButton, enabled: boolean)
	button.Active = enabled
	button.AutoButtonColor = enabled
	button.BackgroundColor3 = if enabled then colors.button else colors.buttonDisabled
	button.TextColor3 = if enabled then colors.buttonText else colors.textMuted
end

-- Status of a weapon for this player.
local function statusOf(weaponId: string): (string, Color3)
	local tierId = AttachmentUtil.forPlayer(player).tiers[weaponId]
	if tierId then
		local slot = table.find(loadout(), weaponId)
		return if slot then `Tier {tierId} · slot {slot}` else `Tier {tierId}`, WeaponTiers.list[tierId].color
	end
	return "Nog niet gevonden", colors.textMuted
end

-- Shows a weapon in its tier, when that is not what the window already shows (`shown`).
local function showWeapon(window: ViewportFrame, shown: string, weaponId: string, angle: number): (string, ((angle: number) -> ())?)
	local collection = AttachmentUtil.forPlayer(player)
	local tierId = collection.tiers[weaponId]
	local worn = AttachmentUtil.onWeapon(collection, weaponId)
	local ids: { string } = {}
	for slotId, attachment in worn do
		table.insert(ids, `{slotId}={attachment.id}`)
	end
	table.sort(ids)
	local key = `{weaponId}:{tierId}:{WeaponModels.isLoaded(weaponId)}:{table.concat(ids, ",")}`
	if key == shown then
		return key, nil
	end
	local model = Instance.new("Model")
	for _, piece in WeaponModels.build(weaponId, tierId, worn) do
		piece.part.CFrame = CFrame.new(piece.offset)
		piece.part.Parent = model
	end
	return key, ModelWindow.show(window, model, angle, 0.3)
end

local function refreshWindows()
	for weaponId, row in rows do
		row.shown = showWeapon(row.window, row.shown, weaponId, SIDE)
	end
	local shown, turn = showWeapon(preview, previewShown, selectedId, SIDE)
	previewShown = shown
	turnPreview = turn or turnPreview
end

-- Loads all weapons the first time the menu opens; until then you see their simple blocks.
local function loadWeapons()
	if loadStarted then
		return
	end
	loadStarted = true
	for weaponId in rows do
		task.spawn(function()
			if WeaponModels.load(weaponId, Viewmodel.loadTimeout) then
				refreshWindows()
			end
		end)
	end
end

local function refreshDetail()
	-- With its tier, without attachments (those are on the workbench).
	local weapon = WeaponUtil.atTier(selectedId, AttachmentUtil.forPlayer(player).tiers[selectedId])
	detail.name.Text = weapon.displayName
	detail.description.Text = weapon.description
	detail.features.Text = featureText(weapon)
	for _, stat in STATS do
		local bar = detail.bars[stat.key]
		local value = stat.get(weapon)
		local ratio = value / statMax[stat.key]
		if stat.key == "damage" then
			ratio = math.sqrt(ratio) -- damage runs from 10 to almost 1000: keep low tiers visible
		end
		UiKit.setBar(bar.fill, math.clamp(ratio, 0.03, 1))
		bar.value.Text = stat.format(value)
	end

	local tierId = AttachmentUtil.forPlayer(player).tiers[selectedId]
	local isOwned = tierId ~= nil
	local tier = WeaponTiers.list[tierId or weapon.minTier]
	detail.tier.Text = if isOwned then `Tier {tierId}` else `Nog niet gevonden · {if weapon.minTier == WeaponTiers.order[1] then "zit in kisten" else `zit in kisten vanaf tier {weapon.minTier}`}`
	detail.tier.BackgroundColor3 = if isOwned then tier.color else colors.buttonDisabled
	detail.tier.TextColor3 = if isOwned then colors.text else colors.textMuted

	local slots = getNumber(PlayerAttr.LoadoutSlots)
	local current = loadout()
	for slot, button in detail.slots do
		if slot > slots then
			button.Text = `Slot {slot} · {Upgrades.byId[Combat.arsenalUpgradeId].displayName}`
			setEnabled(button, false)
		elseif current[slot] == selectedId then
			button.Text = `In slot {slot} ✓`
			setEnabled(button, false)
		else
			button.Text = `Meenemen in slot {slot}`
			setEnabled(button, isOwned)
		end
	end

	local names: { string } = {}
	for slot = 1, math.max(slots, 1) do
		local id = current[slot]
		table.insert(names, `{slot}: {if id and Weapons[id] then Weapons[id].displayName else "—"}`)
	end
	detail.loadout.Text = `Je neemt mee   {table.concat(names, "   ·   ")}`
end

local function refresh()
	if not menu then
		return
	end
	for weaponId, row in rows do
		local text, color = statusOf(weaponId)
		row.status.Text = text
		row.status.TextColor3 = color
		local selected = weaponId == selectedId
		row.button.BackgroundColor3 = if selected then colors.row else colors.panel
		row.border.Color = if selected then colors.goldHover else colors.goldDark
		row.border.Thickness = if selected then 3 else 1
	end
	coinsLabel.Text = `{UiKit.formatNumber(getNumber(PlayerAttr.Coins))} coins`
	refreshDetail()
	if gui.Enabled then
		refreshWindows()
	end
end

local function select(weaponId: string)
	selectedId = weaponId
	refresh()
end

local function buildList(parent: Instance)
	local list = Instance.new("ScrollingFrame")
	list.Name = "WeaponList"
	list.Position = UDim2.fromOffset(PADDING, HEADER_HEIGHT)
	list.Size = UDim2.new(0, LIST_WIDTH, 1, -HEADER_HEIGHT - PADDING)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.ScrollBarImageColor3 = colors.gold
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = parent
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	local pad = Instance.new("UIPadding") -- room for the border of the chosen row
	pad.PaddingTop = UDim.new(0, 3)
	pad.PaddingBottom = UDim.new(0, 3)
	pad.PaddingLeft = UDim.new(0, 3)
	pad.Parent = list

	for index, weaponId in WeaponUtil.ordered() do
		local weapon = Weapons[weaponId]
		local button = Instance.new("TextButton")
		button.Name = weaponId
		button.LayoutOrder = index
		button.Size = UDim2.new(1, -12, 0, ROW_HEIGHT)
		button.BackgroundColor3 = colors.panel
		button.BorderSizePixel = 0
		button.AutoButtonColor = false
		button.Text = ""
		button.Parent = list
		local border = UiKit.border(button, colors.goldDark, 1)
		local window = ModelWindow.new(button, "Model")
		window.Position = UDim2.fromOffset(4, 3)
		window.Size = UDim2.fromOffset(ICON_WIDTH, ROW_HEIGHT - 6)
		local name = newLabel(button, weapon.displayName, Theme.fonts.title, 20, colors.text)
		name.Position = UDim2.fromOffset(ICON_WIDTH + 12, 2)
		name.Size = UDim2.new(1, -ICON_WIDTH - 14, 0, 28)
		local status = newLabel(button, "", Theme.fonts.body, 17, colors.textMuted)
		status.Position = UDim2.fromOffset(ICON_WIDTH + 12, 28)
		status.Size = UDim2.new(1, -ICON_WIDTH - 14, 0, 20)
		button.Activated:Connect(function()
			select(weaponId)
		end)
		rows[weaponId] = { button = button, border = border, status = status, window = window, shown = "" }
	end
end

local function buildDetail(parent: Instance)
	local x = PADDING * 2 + LIST_WIDTH
	local frame = UiKit.frame(parent, "Detail", colors.panel, UDim2.fromOffset(x, HEADER_HEIGHT), UDim2.new(1, -x - PADDING, 1, -HEADER_HEIGHT - PADDING))
	UiKit.addRivets(frame)
	local panel = Instance.new("Frame")
	panel.Name = "Content"
	panel.Position = UDim2.fromOffset(DETAIL_PADDING, DETAIL_PADDING / 2)
	panel.Size = UDim2.new(1, -DETAIL_PADDING * 2, 1, -DETAIL_PADDING * 1.5)
	panel.BackgroundTransparency = 1
	panel.Parent = frame

	local name = newLabel(panel, "", Theme.fonts.title, 40, colors.gold)
	name.Size = UDim2.new(1, 0, 0, 40)
	local description = newLabel(panel, "", Theme.fonts.body, 20, colors.text)
	description.Position = UDim2.fromOffset(0, 42)
	description.Size = UDim2.new(1, 0, 0, 26)

	local bars: { [string]: StatBar } = {}
	for index, stat in STATS do
		local y = 84 + (index - 1) * 36
		local label = newLabel(panel, stat.label, Theme.fonts.body, 19, colors.textMuted)
		label.Position = UDim2.fromOffset(0, y)
		label.Size = UDim2.fromOffset(130, 26)
		local track = Instance.new("Frame")
		track.Position = UDim2.fromOffset(130, y + 6)
		track.Size = UDim2.new(1, -240, 0, 14)
		track.BackgroundColor3 = colors.row
		track.BorderSizePixel = 0
		track.Parent = panel
		local fill = Instance.new("Frame")
		fill.Size = UDim2.fromScale(0.5, 1)
		fill.BackgroundColor3 = colors.gold
		fill.BorderSizePixel = 0
		fill.Parent = track
		local value = newLabel(panel, "", Theme.fonts.title, 22, colors.text)
		value.AnchorPoint = Vector2.new(1, 0)
		value.Position = UDim2.new(1, 0, 0, y)
		value.Size = UDim2.fromOffset(100, 26)
		value.TextXAlignment = Enum.TextXAlignment.Right
		bars[stat.key] = { fill = fill, value = value }
	end

	local features = newLabel(panel, "", Theme.fonts.body, 19, colors.info)
	features.Position = UDim2.fromOffset(0, 84 + #STATS * 36 + 8)
	features.Size = UDim2.new(1, 0, 0, 24)
	features.TextYAlignment = Enum.TextYAlignment.Top

	preview = ModelWindow.new(panel, "Weapon")
	preview.Position = UDim2.fromOffset(0, PREVIEW_TOP)
	preview.Size = UDim2.new(1, 0, 0, PREVIEW_HEIGHT)

	local tier = newLabel(panel, "", Theme.fonts.title, 30, colors.text)
	tier.Name = "Tier"
	tier.AnchorPoint = Vector2.new(0, 1)
	tier.Position = UDim2.new(0, 0, 1, -64)
	tier.Size = UDim2.new(1, 0, 0, 60)
	tier.BackgroundTransparency = 0
	tier.BorderSizePixel = 0
	tier.TextXAlignment = Enum.TextXAlignment.Center

	local slots: { TextButton } = {}
	for slot = 1, Combat.arsenalLoadoutSlots do
		local button = newButton(panel, "")
		button.Name = `Slot{slot}`
		button.AnchorPoint = Vector2.new(0, 1)
		local width = 1 / Combat.arsenalLoadoutSlots
		button.Position = UDim2.new(width * (slot - 1), if slot > 1 then 5 else 0, 1, 0)
		button.Size = UDim2.new(width, -5, 0, 52)
		button.TextSize = 22
		button.Activated:Connect(function()
			if button.Active then
				Remotes.get("SetLoadout"):FireServer(slot, selectedId)
			end
		end)
		slots[slot] = button
	end

	local loadoutLabel = newLabel(panel, "", Theme.fonts.body, 18, colors.textMuted)
	loadoutLabel.AnchorPoint = Vector2.new(0, 1)
	loadoutLabel.Position = UDim2.new(0, 0, 1, -132)
	loadoutLabel.Size = UDim2.new(1, 0, 0, 24)

	detail = {
		name = name,
		description = description,
		features = features,
		bars = bars,
		tier = tier,
		slots = slots,
		loadout = loadoutLabel,
	}
end

local function build()
	for _, stat in STATS do
		local best = 0
		for weaponId in Weapons do
			best = math.max(best, stat.get(WeaponUtil.atTier(weaponId, WeaponTiers.order[#WeaponTiers.order])))
		end
		statMax[stat.key] = math.max(best, 1)
	end

	gui = Instance.new("ScreenGui")
	gui.Name = "WeaponMenu"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5

	menu = UiKit.menuBoard(gui, Chests.menuSize)

	local title = newLabel(menu, "Je wapens", Theme.fonts.title, 44, colors.gold)
	title.Position = UDim2.fromOffset(PADDING, 8)
	title.Size = UDim2.new(0.5, 0, 0, 54)
	coinsLabel = newLabel(menu, "", Theme.fonts.title, 30, colors.coin)
	coinsLabel.TextXAlignment = Enum.TextXAlignment.Right
	coinsLabel.AnchorPoint = Vector2.new(1, 0)
	coinsLabel.Position = UDim2.new(1, -44, 0, 10)
	coinsLabel.Size = UDim2.new(0.4, 0, 0, 50)

	local chests = newButton(menu, "Kisten")
	chests.Name = "Chests"
	chests.Position = UDim2.fromOffset(PADDING + 230, 16)
	chests.Size = UDim2.fromOffset(150, 40)
	chests.Activated:Connect(function()
		local onChests = WeaponMenuController.onChests
		if onChests then
			onChests()
		end
	end)

	UiKit.closeButton(menu, function()
		MenuStack.close(MENU_NAME)
	end)

	buildList(menu)
	buildDetail(menu)
	UiKit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")

	MenuStack.register(MENU_NAME, function(visible: boolean)
		gui.Enabled = visible
		if visible then
			UiKit.popIn(menu)
			refreshWindows()
			loadWeapons()
		else
			openedAt = nil
		end
	end)
end

local function rootPosition(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

function WeaponMenuController.open()
	-- Start on the weapon you take into a match.
	selectedId = loadout()[1] or Combat.starterWeaponId
	refresh()
	openedAt = rootPosition()
	MenuStack.open(MENU_NAME)
end

function WeaponMenuController:Start()
	build()
	for _, attribute in
		{ PlayerAttr.Coins, PlayerAttr.AttachmentData, PlayerAttr.Loadout, PlayerAttr.LoadoutSlots }
	do
		player:GetAttributeChangedSignal(attribute):Connect(refresh)
	end
	-- Walking away closes the menu.
	RunService.Heartbeat:Connect(function()
		if gui.Enabled and turnPreview then
			turnPreview(SIDE + math.sin(os.clock() * SWAY_SPEED) * SWAY)
		end
		local from = openedAt
		local position = rootPosition()
		if from and position and (position - from).Magnitude > Lobby.smithyCloseDistance then
			MenuStack.close(MENU_NAME)
		end
	end)
end

return WeaponMenuController
