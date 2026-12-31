--!strict
-- The menu with all weapons (lobby). Opens from the chest menu at the smithy (ChestController).
-- A work surface with left all weapons, right a sheet with the chosen weapon's tier, stats and buttons to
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
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ShopUtil = require(ReplicatedStorage.Shared.ShopUtil)
local Skins = require(ReplicatedStorage.Shared.Config.Skins)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local Viewmodel = require(ReplicatedStorage.Shared.Config.Viewmodel)
local WeaponModels = require(ReplicatedStorage.Shared.WeaponModels)
local WeaponTiers = require(ReplicatedStorage.Shared.Config.WeaponTiers)
local WeaponUtil = require(ReplicatedStorage.Shared.WeaponUtil)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.post.colors

local MENU_NAME = "WeaponMenu"
local EDGE = 20 -- pixels kept free on the work surface and on the sheet
local COLUMNS = 3
local CELL = Vector2.new(134, 134) -- a weapon in the list
local LIST_TOP = 74
local LIST_WIDTH = COLUMNS * (CELL.X + 8) + 14
local SHEET_X = EDGE + LIST_WIDTH + 14
local PHOTO_HEIGHT = 220
local STAT_ROW = 28
local BUTTON_HEIGHT = 58
local SIDE = math.rad(90) -- weapons are seen from the side, muzzle to the right
local SWAY, SWAY_SPEED = 0.6, 0.8 -- the big weapon turns left and right (radians, speed)

local player = Players.LocalPlayer

type Row = { button: TextButton, name: TextLabel, status: TextLabel, tier: TextLabel, window: ViewportFrame, shown: string }
type StatBar = { fill: Frame, value: TextLabel }

local WeaponMenuController = {}

-- Set by ChestController: the button "Smederij" goes back to the chest menu.
WeaponMenuController.onChests = nil :: (() -> ())?

local gui: ScreenGui
local menu: Frame
local coinsLabel: TextLabel
local rows: { [string]: Row } = {}
local selectedId: string = Combat.starterWeaponId
local openedAt: Vector3? = nil
local preview: ViewportFrame
local photo: Frame
local skinButton: TextButton
local previewShown = ""
local turnPreview: ((angle: number) -> ())? = nil
local loadStarted = false

local detail: {
	name: TextLabel,
	description: TextLabel,
	features: TextLabel,
	bars: { [string]: StatBar },
	tier: TextLabel,
	found: TextLabel,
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
			return UiKit.formatNumber(v + 0.5)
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
	if weapon.weakSpotMultiplier > 1.5 then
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
	local key = `{weaponId}:{tierId}:{WeaponModels.isLoaded(weaponId)}:{collection.skins[weaponId]}:{table.concat(ids, ",")}`
	if key == shown then
		return key, nil
	end
	return key, ModelWindow.show(window, ModelWindow.fromPieces(WeaponModels.build(weaponId, tierId, worn, collection.skins[weaponId])), angle, 0.3)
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

-- The skins this player may wear (from the Robux shop), "" = none, first.
local function wearableSkins(): { string }
	local goods = ShopUtil.goods(player)
	local list = { "" }
	for _, skin in Skins.list do
		if ShopUtil.canWear(skin.id, goods, function(passId: string)
			return ShopUtil.hasPass(player, passId)
		end) then
			table.insert(list, skin.id)
		end
	end
	return list
end

-- The button on the photo: the next skin on this weapon.
local function nextSkin()
	local list = wearableSkins()
	local index = table.find(list, AttachmentUtil.forPlayer(player).skins[selectedId] or "") or 1
	Remotes.get("SetSkin"):FireServer(selectedId, list[index % #list + 1])
end

local function refreshDetail()
	local skin = Skins.byId[AttachmentUtil.forPlayer(player).skins[selectedId] or ""]
	skinButton.Visible = #wearableSkins() > 1
	skinButton.Text = `Skin: {if skin then skin.displayName else "geen"}`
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
			ratio = math.log(value) / math.log(statMax[stat.key]) -- damage runs from 12 to millions: every tier one step
		end
		UiKit.setBar(bar.fill, math.clamp(ratio, 0.03, 1))
		bar.value.Text = stat.format(value)
	end

	local tierId = AttachmentUtil.forPlayer(player).tiers[selectedId]
	local isOwned = tierId ~= nil
	detail.tier.Visible = isOwned
	if tierId then
		detail.tier.Text = tierId
		detail.tier.BackgroundColor3 = WeaponTiers.list[tierId].color
	end
	detail.found.Visible = not isOwned
	detail.found.Text = `Nog niet gevonden · {if weapon.minTier == WeaponTiers.order[1] then "zit in kisten" else `in kisten vanaf tier {weapon.minTier}`}`

	local slots = getNumber(PlayerAttr.LoadoutSlots)
	local current = loadout()
	for slot, button in detail.slots do
		if slot > slots then
			button.Text = `Slot {slot} · {Upgrades.byId[Combat.arsenalUpgradeId].displayName}`
			PostKit.setEnabled(button, false, colors.red)
		elseif current[slot] == selectedId then
			button.Text = `In slot {slot} ✓`
			PostKit.setEnabled(button, false, colors.red)
		else
			button.Text = `Meenemen in slot {slot}`
			PostKit.setEnabled(button, isOwned, colors.red)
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
		local tierId = AttachmentUtil.forPlayer(player).tiers[weaponId]
		local slot = table.find(loadout(), weaponId)
		row.tier.Visible = tierId ~= nil
		if tierId then
			row.tier.Text = tierId
			row.tier.BackgroundColor3 = WeaponTiers.list[tierId].color
		end
		row.status.Text = if slot then `Slot {slot}` elseif tierId then "" else "Niet gevonden"
		row.status.TextColor3 = if slot then colors.red else colors.inkMuted
		row.name.TextColor3 = if tierId then colors.ink else colors.inkMuted
		row.window.ImageTransparency = if tierId then 0 else 0.55
		PostKit.choose(row.button, weaponId == selectedId)
	end
	coinsLabel.Text = UiKit.formatNumber(getNumber(PlayerAttr.Coins))
	refreshDetail()
	if gui.Enabled then
		refreshWindows()
	end
end

local function select(weaponId: string)
	if weaponId ~= selectedId then
		PostKit.sway(photo)
	end
	selectedId = weaponId
	refresh()
end

local function buildList(surface: Frame)
	local list = PostKit.list(surface, "WeaponList", UDim2.fromOffset(EDGE - 4, LIST_TOP), UDim2.new(0, LIST_WIDTH, 1, -LIST_TOP - 10), CELL)
	for index, weaponId in WeaponUtil.ordered() do
		local button = PostKit.card(list, weaponId, UDim2.new(), UDim2.new())
		button.LayoutOrder = index
		local window = ModelWindow.new(button, "Model")
		window.Position = UDim2.fromOffset(6, 22)
		window.Size = UDim2.fromOffset(CELL.X - 12, 62)
		local tier = PostKit.tierBadge(button, "", colors.enamel, UDim2.new(1, -46, 0, 6), UDim2.fromOffset(40, 22))
		local function line(name: string, size: number, y: number): TextLabel
			local label = PostKit.text(button, name, "", size, colors.ink)
			label.TextXAlignment = Enum.TextXAlignment.Center
			label.Position = UDim2.fromOffset(2, y)
			label.Size = UDim2.new(1, -4, 0, 20)
			return label
		end
		local name = line("Name", 15, 88)
		name.Text = Weapons[weaponId].displayName
		local status = line("Status", 15, 108)
		button.Activated:Connect(function()
			select(weaponId)
		end)
		rows[weaponId] = { button = button, name = name, status = status, tier = tier, window = window, shown = "" }
	end
end

local function buildDetail(surface: Frame)
	local sheet = PostKit.paper(surface, "Sheet", UDim2.fromOffset(SHEET_X, EDGE + 12), UDim2.new(1, -SHEET_X - EDGE, 1, -EDGE * 2 - 12))
	local window: Frame
	photo, window = PostKit.photo(sheet, "Photo", UDim2.fromOffset(EDGE, EDGE), UDim2.new(1, -EDGE * 2, 0, PHOTO_HEIGHT))
	preview = ModelWindow.new(window, "Weapon")
	preview.Size = UDim2.fromScale(1, 1)
	skinButton = PostKit.button(photo, "Skin", "", UDim2.new(1, -16, 1, -16), UDim2.fromOffset(190, 40))
	skinButton.AnchorPoint = Vector2.new(1, 1)
	skinButton.TextSize = 17
	skinButton.ZIndex = 5
	skinButton.Activated:Connect(nextSkin)

	local y = EDGE + PHOTO_HEIGHT + 12
	local name = PostKit.text(sheet, "Name", "", 32, colors.red, true)
	name.Position = UDim2.fromOffset(EDGE, y)
	name.Size = UDim2.new(1, -EDGE * 2 - 70, 0, 36)
	local tier = PostKit.tierBadge(sheet, "", colors.enamel, UDim2.new(1, -EDGE - 64, 0, y + 2), UDim2.fromOffset(64, 32))
	local found = PostKit.text(sheet, "Found", "", 16, colors.inkMuted)
	found.TextXAlignment = Enum.TextXAlignment.Right
	found.AnchorPoint = Vector2.new(1, 0)
	found.Position = UDim2.new(1, -EDGE, 0, y + 8)
	found.Size = UDim2.fromOffset(300, 24)
	local description = PostKit.paragraph(sheet, "Description", 17, colors.ink, UDim2.fromOffset(EDGE, y + 40), UDim2.new(1, -EDGE * 2, 0, 22))

	local bars: { [string]: StatBar } = {}
	local statsTop = y + 72
	for index, stat in STATS do
		local top = statsTop + (index - 1) * STAT_ROW
		local label = PostKit.text(sheet, stat.key, stat.label, 17, colors.ink)
		label.Position = UDim2.fromOffset(EDGE, top)
		label.Size = UDim2.fromOffset(130, 24)
		local fill = PostKit.bar(sheet, UDim2.fromOffset(EDGE + 130, top + 3), UDim2.new(1, -EDGE * 2 - 240, 0, 18), colors.blue, colors.paperDark)
		local value = PostKit.text(sheet, "Value", "", 19, colors.ink, true)
		value.TextXAlignment = Enum.TextXAlignment.Right
		value.AnchorPoint = Vector2.new(1, 0)
		value.Position = UDim2.new(1, -EDGE, 0, top)
		value.Size = UDim2.fromOffset(110, 24)
		bars[stat.key] = { fill = fill, value = value }
	end
	local below = statsTop + #STATS * STAT_ROW + 6
	local features = PostKit.paragraph(sheet, "Features", 16, colors.blue, UDim2.fromOffset(EDGE, below), UDim2.new(1, -EDGE * 2, 0, 38))

	local slots: { TextButton } = {}
	local count = Combat.arsenalLoadoutSlots
	for slot = 1, count do
		local width = 1 / count
		-- Next to each other, with 10 pixels between them.
		local size = UDim2.new(width, -(EDGE * 2 + 10 * (count - 1)) / count, 0, BUTTON_HEIGHT)
		local x = UDim2.new(width * (slot - 1), EDGE + (slot - 1) * (size.X.Offset + 10), 1, -EDGE)
		local button = PostKit.button(sheet, `Slot{slot}`, "", x, size, colors.red)
		button.AnchorPoint = Vector2.new(0, 1)
		button.TextSize = 19
		button.Activated:Connect(function()
			if button.Active then
				Remotes.get("SetLoadout"):FireServer(slot, selectedId)
			end
		end)
		slots[slot] = button
	end
	local loadoutLabel = PostKit.text(sheet, "Loadout", "", 16, colors.inkMuted)
	loadoutLabel.AnchorPoint = Vector2.new(0, 1)
	loadoutLabel.Position = UDim2.new(0, EDGE, 1, -EDGE - BUTTON_HEIGHT - 8)
	loadoutLabel.Size = UDim2.new(1, -EDGE * 2, 0, 22)

	detail = {
		name = name,
		description = description,
		features = features,
		bars = bars,
		tier = tier,
		found = found,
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
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5

	local board, surface = PostKit.workSurface(gui, Chests.menuSize, "Je wapens", 200)
	menu = board
	local chests = PostKit.button(surface, "Chests", "Smederij", UDim2.fromOffset(EDGE + 212, 14), UDim2.fromOffset(160, 46))
	chests.Activated:Connect(function()
		local onChests = WeaponMenuController.onChests
		if onChests then
			onChests()
		end
	end)
	coinsLabel = PostKit.purse(board, "Coins")
	PostKit.closeButton(board, function()
		MenuStack.close(MENU_NAME)
	end)

	buildList(surface)
	buildDetail(surface)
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
