--!strict
-- The weapon shop menu (lobby). Opens when the server sends "OpenShop" (prompt at the weapon rack).
-- Left: all weapons with their status. Right: the chosen weapon's stats and buttons to buy it or
-- take it into a match (slot 1, or slot 2 after upgrade Arsenal).
-- Only asks the server ("BuyWeapon", "SetLoadout"); what you own comes back as Player attributes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Combat = require(ReplicatedStorage.Shared.Config.Combat)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local WeaponUtil = require(ReplicatedStorage.Shared.WeaponUtil)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.colors

local MENU_NAME = "WeaponShop"
local LIST_WIDTH = 310
local ROW_HEIGHT = 54
local PADDING = 20
local HEADER_HEIGHT = 70
local DETAIL_PADDING = 22

local player = Players.LocalPlayer

type Row = { button: TextButton, border: UIStroke, status: TextLabel }
type StatBar = { fill: Frame, value: TextLabel }

local ShopController = {}

local gui: ScreenGui
local menu: Frame
local detailPanel: Frame
local coinsLabel: TextLabel
local knownOwned: number? = nil
local rows: { [string]: Row } = {}
local selectedId: string = Combat.starterWeaponId
local openedAt: Vector3? = nil

local detail: {
	name: TextLabel,
	description: TextLabel,
	features: TextLabel,
	bars: { [string]: StatBar },
	buy: TextButton,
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

local function owned(): { string }
	return WeaponUtil.splitList(player:GetAttribute(PlayerAttr.OwnedWeapons))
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

-- Status of a weapon for this player: text and whether it can be bought now.
local function statusOf(weaponId: string): (string, Color3)
	local weapon = Weapons[weaponId]
	if table.find(owned(), weaponId) then
		local slot = table.find(loadout(), weaponId)
		return if slot then `In bezit · slot {slot}` else "In bezit", colors.good
	end
	if getNumber(PlayerAttr.StoryStageCleared) < weapon.unlockStage then
		return `Te koop na stage {weapon.unlockStage}`, colors.textMuted
	end
	return `{UiKit.formatNumber(weapon.price)} coins`, if getNumber(PlayerAttr.Coins) >= weapon.price then colors.coin else colors.dangerText
end

local function refreshDetail()
	local weapon = Weapons[selectedId]
	detail.name.Text = weapon.displayName
	detail.description.Text = weapon.description
	detail.features.Text = featureText(weapon)
	for _, stat in STATS do
		local bar = detail.bars[stat.key]
		local value = stat.get(weapon)
		UiKit.setBar(bar.fill, math.max(value / statMax[stat.key], 0.03))
		bar.value.Text = stat.format(value)
	end

	local isOwned = table.find(owned(), selectedId) ~= nil
	local locked = getNumber(PlayerAttr.StoryStageCleared) < weapon.unlockStage
	if isOwned then
		detail.buy.Text = "In bezit"
		setEnabled(detail.buy, false)
	elseif locked then
		detail.buy.Text = `Te koop na stage {weapon.unlockStage}`
		setEnabled(detail.buy, false)
	else
		detail.buy.Text = `Kopen · {UiKit.formatNumber(weapon.price)} coins`
		setEnabled(detail.buy, true)
		if getNumber(PlayerAttr.Coins) < weapon.price then
			detail.buy.BackgroundColor3 = colors.goldDark -- you can press it, the server says you are short
		end
	end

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
	-- Something was bought while the menu is open: a gold flash.
	local count = #owned()
	if knownOwned and count > knownOwned and gui.Enabled then
		SoundPlayer.play("Buy")
		UiKit.flash(detailPanel)
		UiKit.flash(rows[selectedId].button)
	end
	knownOwned = count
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
		local name = newLabel(button, weapon.displayName, Theme.fonts.title, 20, colors.text)
		name.Position = UDim2.fromOffset(12, 2)
		name.Size = UDim2.new(1, -24, 0, 28)
		local status = newLabel(button, "", Theme.fonts.body, 17, colors.textMuted)
		status.Position = UDim2.fromOffset(12, 28)
		status.Size = UDim2.new(1, -24, 0, 20)
		button.Activated:Connect(function()
			select(weaponId)
		end)
		rows[weaponId] = { button = button, border = border, status = status }
	end
end

local function buildDetail(parent: Instance)
	local x = PADDING * 2 + LIST_WIDTH
	local frame = UiKit.frame(parent, "Detail", colors.panel, UDim2.fromOffset(x, HEADER_HEIGHT), UDim2.new(1, -x - PADDING, 1, -HEADER_HEIGHT - PADDING))
	UiKit.addRivets(frame)
	detailPanel = frame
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
	features.Size = UDim2.new(1, 0, 0, 48)
	features.TextYAlignment = Enum.TextYAlignment.Top

	local buy = newButton(panel, "")
	buy.Name = "Buy"
	buy.AnchorPoint = Vector2.new(0, 1)
	buy.Position = UDim2.new(0, 0, 1, -64)
	buy.Size = UDim2.new(1, 0, 0, 60)
	buy.TextSize = 30
	buy.Activated:Connect(function()
		if buy.Active then
			Remotes.get("BuyWeapon"):FireServer(selectedId)
		end
	end)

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
		buy = buy,
		slots = slots,
		loadout = loadoutLabel,
	}
end

local function build()
	for _, stat in STATS do
		local best = 0
		for _, weapon in Weapons do
			best = math.max(best, stat.get(weapon))
		end
		statMax[stat.key] = math.max(best, 1)
	end

	gui = Instance.new("ScreenGui")
	gui.Name = "WeaponShop"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5

	menu = UiKit.menuBoard(gui, Lobby.shopMenuSize)

	local title = newLabel(menu, "Wapenwinkel", Theme.fonts.title, 44, colors.gold)
	title.Position = UDim2.fromOffset(PADDING, 8)
	title.Size = UDim2.new(0.5, 0, 0, 54)
	coinsLabel = newLabel(menu, "", Theme.fonts.title, 30, colors.coin)
	coinsLabel.TextXAlignment = Enum.TextXAlignment.Right
	coinsLabel.AnchorPoint = Vector2.new(1, 0)
	coinsLabel.Position = UDim2.new(1, -44, 0, 10)
	coinsLabel.Size = UDim2.new(0.4, 0, 0, 50)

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

local function open()
	-- Start on the weapon you take into a match.
	selectedId = loadout()[1] or Combat.starterWeaponId
	refresh()
	openedAt = rootPosition()
	MenuStack.open(MENU_NAME)
end

function ShopController:Start()
	build()
	Remotes.get("OpenShop").OnClientEvent:Connect(open)
	for _, attribute in
		{ PlayerAttr.Coins, PlayerAttr.OwnedWeapons, PlayerAttr.Loadout, PlayerAttr.LoadoutSlots, PlayerAttr.StoryStageCleared }
	do
		player:GetAttributeChangedSignal(attribute):Connect(refresh)
	end
	-- Walking away closes the menu.
	RunService.Heartbeat:Connect(function()
		local from = openedAt
		local position = rootPosition()
		if from and position and (position - from).Magnitude > Lobby.shopCloseDistance then
			MenuStack.close(MENU_NAME)
		end
	end)
end

return ShopController
