--!strict
-- The Wrakkenwerf menu: choose how much driftwood to smelt, see the live chances per
-- rarity, and see what came out. Opens from the workbench's ProximityPrompt.
-- The server does the roll; this only sends the chosen amount.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Loot = require(ReplicatedStorage.Shared.Config.Loot)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Theme = require(ReplicatedStorage.Shared.Config.Theme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local LootMath = require(ReplicatedStorage.Shared.LootMath)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local MenuStack = require(script.Parent.MenuStack)

local Attr = GameState.Attributes
local PlayerAttr = GameState.PlayerAttributes
local Phases = GameState.Phases

local MENU_NAME = "Shipyard"
local PROMPT_NAME = "ShipyardPrompt"

local player = Players.LocalPlayer

local ShipyardController = {}

local menu: Frame
local driftwoodLabel: TextLabel
local tideLabel: TextLabel
local optionButtons: { [number]: TextButton } = {}
local chanceLabels: { TextLabel } = {}
local smeltButton: TextButton
local resultLabel: TextLabel
local resultDetail: TextLabel
local selectedPieces = Loot.smeltOptions[1].pieces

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

local function button(name: string, parent: Instance, label: string): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.FontFace = Theme.fonts.title
	b.TextSize = 16
	b.TextColor3 = Theme.colors.text
	b.BackgroundColor3 = Theme.colors.row
	b.Text = label
	b.Parent = parent
	corner(b, 6)
	return b
end

local function getDriftwood(): number
	local value = player:GetAttribute(PlayerAttr.Driftwood)
	return if typeof(value) == "number" then value else 0
end

local function refresh()
	local highTide = ReplicatedStorage:GetAttribute(Attr.HighTide) == true
	local isDay = ReplicatedStorage:GetAttribute(Attr.Phase) == Phases.Day
	local driftwood = getDriftwood()

	driftwoodLabel.Text = `Drijfgoed: {driftwood}   ·   Kans op parel: {math.floor(LootMath.getPearlChance(selectedPieces) * 1000 + 0.5) / 10}%`
	tideLabel.Text = if highTide then `Vloed! Geluk x{Loot.tideLuckMultiplier}` else ""

	for pieces, b in optionButtons do
		b.BackgroundColor3 = if pieces == selectedPieces then Theme.colors.button else Theme.colors.row
	end

	local luck = LootMath.getLuck(selectedPieces, highTide)
	local chances = LootMath.getChances(luck)
	for index, label in chanceLabels do
		local tier = Rarities.tiers[index]
		local percent = chances[index] * 100
		local shown = if percent < 1 then string.format("%.2f", percent) else string.format("%.1f", percent)
		label.Text = `{tier.displayName}  {shown}%`
	end

	local canSmelt = isDay and driftwood >= selectedPieces
	smeltButton.Text = if isDay then `Omsmelten ({selectedPieces} stuks)` else "Alleen overdag"
	smeltButton.BackgroundColor3 = if canSmelt then Theme.colors.button else Theme.colors.buttonDisabled
end

local function showResult(success: boolean, payload: any, gotPearl: boolean?)
	if not success then
		resultLabel.Text = tostring(payload)
		resultLabel.TextColor3 = Theme.colors.danger
		resultDetail.Text = ""
		return
	end
	local item = payload :: LootMath.Item
	local rarity = LootMath.getRarity(item.rarity)
	resultLabel.Text = `{LootMath.getItemName(item)}  ·  {if rarity then rarity.displayName else item.rarity}  ·  {item.grade}`
	resultLabel.TextColor3 = if rarity then rarity.color else Theme.colors.text
	local kindText = if item.kind == "Lens" then "Lens" else "Mod"
	local pearlText = if gotPearl then "  ·  +1 parel!" else ""
	resultDetail.Text = `{kindText}: {LootMath.describeItem(item)}{pearlText}  (inventaris: I)`
end

local function buildGui()
	local gui = Instance.new("ScreenGui")
	gui.Name = "ShipyardHud"
	gui.ResetOnSpawn = false

	menu = Instance.new("Frame")
	menu.Name = "ShipyardMenu"
	menu.AnchorPoint = Vector2.new(0.5, 0.5)
	menu.Position = UDim2.fromScale(0.5, 0.5)
	menu.Size = UDim2.fromOffset(520, 470)
	menu.BackgroundColor3 = Theme.colors.panel
	menu.Active = true
	menu.Parent = gui
	UiKit.fitToScreen(menu)
	corner(menu, 12)

	local title = text("Title", menu, 28, Theme.fonts.title)
	title.Position = UDim2.fromOffset(16, 12)
	title.Size = UDim2.new(1, -80, 0, 36)
	title.Text = "Wrakkenwerf"

	local close = button("Close", menu, "X")
	close.Modal = true -- frees the mouse in first person
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -12, 0, 12)
	close.Size = UDim2.fromOffset(36, 36)
	close.Activated:Connect(function()
		MenuStack.close(MENU_NAME)
	end)

	driftwoodLabel = text("Driftwood", menu, 18, Theme.fonts.title)
	driftwoodLabel.Position = UDim2.fromOffset(16, 54)
	driftwoodLabel.Size = UDim2.fromOffset(340, 24)

	tideLabel = text("Tide", menu, 18, Theme.fonts.title)
	tideLabel.AnchorPoint = Vector2.new(1, 0)
	tideLabel.Position = UDim2.new(1, -16, 0, 54)
	tideLabel.Size = UDim2.fromOffset(150, 24)
	tideLabel.TextXAlignment = Enum.TextXAlignment.Right
	tideLabel.TextColor3 = Theme.colors.info

	local hint = text("Hint", menu, 14)
	hint.Position = UDim2.fromOffset(16, 84)
	hint.Size = UDim2.new(1, -32, 0, 18)
	hint.TextColor3 = Theme.colors.textMuted
	hint.Text = `Meer stukken = meer kans op iets zeldzaams. {math.floor((1 - Loot.lensChance) * 100 + 0.5)}% mod, {math.floor(Loot.lensChance * 100 + 0.5)}% lens.`

	local optionCount = #Loot.smeltOptions
	local optionWidth = (520 - 32 - (optionCount - 1) * 8) / optionCount
	for index, option in Loot.smeltOptions do
		local b = button(`Option{option.pieces}`, menu, `{option.pieces}`)
		b.Position = UDim2.fromOffset(16 + (index - 1) * (optionWidth + 8), 110)
		b.Size = UDim2.fromOffset(optionWidth, 40)
		b.TextSize = 20
		b.Activated:Connect(function()
			selectedPieces = option.pieces
			refresh()
		end)
		optionButtons[option.pieces] = b
	end

	local chancesFrame = Instance.new("Frame")
	chancesFrame.Name = "Chances"
	chancesFrame.Position = UDim2.fromOffset(16, 162)
	chancesFrame.Size = UDim2.new(1, -32, 0, 150)
	chancesFrame.BackgroundColor3 = Theme.colors.row
	chancesFrame.Parent = menu
	corner(chancesFrame)
	for index, tier in Rarities.tiers do
		local column = (index - 1) % 2
		local row = (index - 1) // 2
		local label = text(tier.id, chancesFrame, 18, Theme.fonts.title)
		label.Position = UDim2.new(column * 0.5, 14, 0, 12 + row * 44)
		label.Size = UDim2.new(0.5, -20, 0, 30)
		label.TextColor3 = tier.color
		table.insert(chanceLabels, label)
	end

	smeltButton = button("Smelt", menu, "Omsmelten")
	smeltButton.Position = UDim2.fromOffset(16, 324)
	smeltButton.Size = UDim2.new(1, -32, 0, 46)
	smeltButton.TextSize = 20
	smeltButton.Activated:Connect(function()
		Remotes.get("Smelt"):FireServer(selectedPieces)
	end)

	resultLabel = text("Result", menu, 20, Theme.fonts.title)
	resultLabel.Position = UDim2.fromOffset(16, 384)
	resultLabel.Size = UDim2.new(1, -32, 0, 28)
	resultLabel.Text = ""

	resultDetail = text("ResultDetail", menu, 16)
	resultDetail.Position = UDim2.fromOffset(16, 414)
	resultDetail.Size = UDim2.new(1, -32, 0, 22)
	resultDetail.TextColor3 = Theme.colors.textMuted
	resultDetail.Text = ""

	UiKit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")
end

function ShipyardController:Init()
	buildGui()
	MenuStack.register(MENU_NAME, function(open: boolean)
		menu.Visible = open
		if open then
			refresh()
		end
	end)
end

function ShipyardController:Start()
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, who: Player)
		if prompt.Name == PROMPT_NAME and who == player then
			MenuStack.open(MENU_NAME)
		end
	end)

	Remotes.get("SmeltResult").OnClientEvent:Connect(showResult)
	player:GetAttributeChangedSignal(PlayerAttr.Driftwood):Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(Attr.Phase):Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(Attr.HighTide):Connect(refresh)
	refresh()
end

return ShipyardController
