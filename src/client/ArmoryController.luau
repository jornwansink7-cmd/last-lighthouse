--!strict
-- The weapon rack menu (opens from the rack's prompt) and weapon switching with keys 1-4.
-- Only sends requests; the server checks ownership, money and the time of day.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Theme = require(ReplicatedStorage.Shared.Config.Theme)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local MenuStack = require(script.Parent.MenuStack)

local Attr = GameState.Attributes
local PlayerAttr = GameState.PlayerAttributes
local Phases = GameState.Phases

local MENU_NAME = "Armory"
local PROMPT_NAME = "ArmoryPrompt"
local SWITCH_ACTION = "SwitchWeapon"
local ROW_HEIGHT = 84
local SLOT_KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four }

local player = Players.LocalPlayer

type Row = { button: TextButton }

local ArmoryController = {}

local order: { string } = {}
local rows: { [string]: Row } = {}
local notice: TextLabel

local function corner(parent: Instance, radius: number?)
	local uiCorner = Instance.new("UICorner")
	uiCorner.CornerRadius = UDim.new(0, radius or 8)
	uiCorner.Parent = parent
end

local function text(name: string, parent: Instance, size: number, font: Font?): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.FontFace = font or Theme.fonts.body
	label.TextSize = size
	label.TextColor3 = Theme.colors.text
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = parent
	return label
end

local function formatNumber(value: number): string
	return if value == math.floor(value) then tostring(value) else (string.gsub(string.format("%.1f", value), "%.", ","))
end

local function describeStats(weapon: Weapons.WeaponConfig): string
	local damage = if weapon.pellets > 1 then `{weapon.damage} × {weapon.pellets}` else tostring(weapon.damage)
	return `Schade {damage}  ·  {formatNumber(weapon.fireRate)} schoten/s  ·  magazijn {weapon.magazineSize}  ·  bereik {weapon.range}`
end

local function owns(weaponId: string): boolean
	local owned = player:GetAttribute(PlayerAttr.OwnedWeapons)
	if typeof(owned) ~= "string" then
		return false
	end
	return table.find(string.split(owned, ","), weaponId) ~= nil
end

local function getNumber(name: string): number
	local value = player:GetAttribute(name)
	return if typeof(value) == "number" then value else 0
end

local function refresh()
	local isDay = ReplicatedStorage:GetAttribute(Attr.Phase) == Phases.Day
	local current = player:GetAttribute(PlayerAttr.WeaponId)
	local doubloons = getNumber(PlayerAttr.Doubloons)
	for _, id in order do
		local weapon = Weapons[id]
		local button = rows[id].button
		if current == id then
			button.Text = "In gebruik"
			button.BackgroundColor3 = Theme.colors.buttonDisabled
		elseif owns(id) then
			button.Text = "Uitrusten"
			button.BackgroundColor3 = Theme.colors.button
		else
			button.Text = `Koop · {weapon.price}`
			button.BackgroundColor3 = if isDay and doubloons >= weapon.price then Theme.colors.button else Theme.colors.buttonDisabled
		end
	end
	notice.Text = if isDay then "Wissel met de toetsen 1-4" else "Kopen kan alleen overdag  ·  wisselen met 1-4"
end

local function buildGui()
	for id in Weapons do
		table.insert(order, id)
	end
	table.sort(order, function(a: string, b: string)
		return Weapons[a].slot < Weapons[b].slot
	end)

	local gui = Instance.new("ScreenGui")
	gui.Name = "ArmoryHud"
	gui.ResetOnSpawn = false

	local menu = Instance.new("Frame")
	menu.Name = "ArmoryMenu"
	menu.AnchorPoint = Vector2.new(0.5, 0.5)
	menu.Position = UDim2.fromScale(0.5, 0.5)
	menu.Size = UDim2.fromOffset(600, 64 + #order * (ROW_HEIGHT + 8) + 44)
	menu.BackgroundColor3 = Theme.colors.panel
	menu.Active = true
	menu.Parent = gui
	corner(menu, 12)
	UiKit.fitToScreen(menu)

	local title = text("Title", menu, 26, Theme.fonts.title)
	title.Position = UDim2.fromOffset(18, 14)
	title.Size = UDim2.new(1, -80, 0, 32)
	title.TextColor3 = Theme.colors.gold
	title.Text = "Wapenrek"

	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.Modal = true -- frees the mouse in first person while the menu is open
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -14, 0, 14)
	close.Size = UDim2.fromOffset(36, 36)
	close.FontFace = Theme.fonts.title
	close.TextSize = 18
	close.Text = "X"
	close.TextColor3 = Theme.colors.text
	close.BackgroundColor3 = Theme.colors.danger
	close.Parent = menu
	corner(close, 18)
	close.Activated:Connect(function()
		MenuStack.close(MENU_NAME)
	end)

	for index, id in order do
		local weapon = Weapons[id]
		local row = Instance.new("Frame")
		row.Name = id
		row.Position = UDim2.new(0, 16, 0, 64 + (index - 1) * (ROW_HEIGHT + 8))
		row.Size = UDim2.new(1, -32, 0, ROW_HEIGHT)
		row.BackgroundColor3 = Theme.colors.row
		row.Parent = menu
		corner(row)

		local name = text("Name", row, 19, Theme.fonts.title)
		name.Position = UDim2.fromOffset(14, 8)
		name.Size = UDim2.new(1, -170, 0, 24)
		name.Text = `[{weapon.slot}]  {weapon.displayName}`

		local description = text("Description", row, 14)
		description.Position = UDim2.fromOffset(14, 32)
		description.Size = UDim2.new(1, -170, 0, 20)
		description.TextColor3 = Theme.colors.textMuted
		description.TextTruncate = Enum.TextTruncate.AtEnd
		description.Text = weapon.description

		local stats = text("Stats", row, 12)
		stats.Position = UDim2.fromOffset(14, 54)
		stats.Size = UDim2.new(1, -170, 0, 18)
		stats.TextColor3 = Theme.colors.info
		stats.TextTruncate = Enum.TextTruncate.AtEnd
		stats.Text = describeStats(weapon)

		local button = Instance.new("TextButton")
		button.Name = "Action"
		button.AnchorPoint = Vector2.new(1, 0.5)
		button.Position = UDim2.new(1, -14, 0.5, 0)
		button.Size = UDim2.fromOffset(140, 36)
		button.FontFace = Theme.fonts.title
		button.TextSize = 16
		button.TextColor3 = Theme.colors.text
		button.Parent = row
		corner(button, 6)
		button.Activated:Connect(function()
			if owns(id) then
				Remotes.get("EquipWeapon"):FireServer(id)
			else
				Remotes.get("BuyWeapon"):FireServer(id)
			end
		end)
		rows[id] = { button = button }
	end

	notice = text("Notice", menu, 14)
	notice.Position = UDim2.new(0, 18, 1, -36)
	notice.Size = UDim2.new(1, -36, 0, 22)
	notice.TextColor3 = Theme.colors.textMuted

	UiKit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")

	MenuStack.register(MENU_NAME, function(visible: boolean)
		menu.Visible = visible
		if visible then
			refresh()
		end
	end)
end

local function onSwitchKey(_action: string, state: Enum.UserInputState, input: InputObject): Enum.ContextActionResult
	if state ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	end
	local slot = table.find(SLOT_KEYS, input.KeyCode)
	for _, id in order do
		if Weapons[id].slot == slot and owns(id) then
			Remotes.get("EquipWeapon"):FireServer(id)
		end
	end
	return Enum.ContextActionResult.Pass
end

function ArmoryController:Init()
	buildGui()
end

function ArmoryController:Start()
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		if prompt.Name == PROMPT_NAME then
			MenuStack.toggle(MENU_NAME)
		end
	end)
	ContextActionService:BindAction(SWITCH_ACTION, onSwitchKey, false, table.unpack(SLOT_KEYS))

	for _, name in { PlayerAttr.WeaponId, PlayerAttr.OwnedWeapons, PlayerAttr.Doubloons } do
		player:GetAttributeChangedSignal(name):Connect(function()
			if MenuStack.isOpen(MENU_NAME) then
				refresh()
			end
		end)
	end
	ReplicatedStorage:GetAttributeChangedSignal(Attr.Phase):Connect(function()
		if MenuStack.isOpen(MENU_NAME) then
			refresh()
		end
	end)
end

return ArmoryController
