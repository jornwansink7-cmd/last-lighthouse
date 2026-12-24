--!strict
-- The chest menu of the smithy (lobby). Opens when the server sends "OpenSmithy" (prompt on the
-- anvil). Left: the 15 chests and how many you have. Right: the odds of the chosen chest, open it or
-- buy it (only the chest of your highest cleared stage is for sale). "Je wapens" opens the weapon menu.
-- Only asks the server ("BuyChest", "OpenChest"); "ChestOpened" plays the animation (ForgeAnimation).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ChestModels = require(script.Parent.ChestModels)
local ForgeAnimation = require(script.Parent.ForgeAnimation)
local ChestUtil = require(ReplicatedStorage.Shared.ChestUtil)
local Chests = require(ReplicatedStorage.Shared.Config.Chests)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local ModelWindow = require(ReplicatedStorage.Shared.ModelWindow)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local WeaponMenuController = require(script.Parent.WeaponMenuController)
local WeaponTiers = require(ReplicatedStorage.Shared.Config.WeaponTiers)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.colors

local MENU_NAME = "ChestMenu"
local LIST_WIDTH = 310
local ROW_HEIGHT = 54
local PADDING = 20
local HEADER_HEIGHT = 70
local ODDS_TOP = 118
local ODDS_HEIGHT = 92
local PREVIEW_WIDTH = 250
local BUTTONS_HEIGHT = 128
local SWAY, SWAY_SPEED = 0.55, 0.8 -- the big chest turns left and right (radians, speed)
local LOAD_TIMEOUT = 20

local player = Players.LocalPlayer

type Row = { button: TextButton, border: UIStroke, status: TextLabel, icon: Frame, window: ViewportFrame }

local ChestController = {}

local gui: ScreenGui
local menu: Frame
local coinsLabel: TextLabel
local list: ScrollingFrame
local detailPanel: Frame
local nameLabel: TextLabel
local placeLabel: TextLabel
local noteLabel: TextLabel
local openButton: TextButton
local buyButton: TextButton
local rows: { Row } = {}
local preview: ViewportFrame
local turnPreview: ((angle: number) -> ())? = nil
local previewStage = 0 -- the chest in the big window
local loadStarted = false
local oddsCells: { [string]: { percent: TextLabel, frame: Frame, tier: TextLabel } } = {}
local selected = 1
local openedAt: Vector3? = nil
local knownTotal: number? = nil
local waiting = false -- asked the server to open a chest, or the animation is playing

local function getNumber(attribute: string): number
	local value = player:GetAttribute(attribute)
	return if typeof(value) == "number" then value else 0
end

local function cleared(): number
	return getNumber(PlayerAttr.StoryStageCleared)
end

local function newButton(parent: Instance, name: string, size: number): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.FontFace = Theme.fonts.title
	button.TextSize = size
	button.TextColor3 = colors.buttonText
	button.BackgroundColor3 = colors.button
	button.Parent = parent
	return button
end

local function setEnabled(button: TextButton, enabled: boolean)
	button.Active = enabled
	button.AutoButtonColor = enabled
	button.BackgroundColor3 = if enabled then colors.button else colors.buttonDisabled
	button.TextColor3 = if enabled then colors.buttonText else colors.textMuted
end

-- "4,5%"
local function percentText(percent: number): string
	return `{(string.gsub(tostring(percent), "%.", ","))}%`
end

-- The big chest next to the note, as soon as it has loaded.
local function refreshPreview()
	if previewStage == selected then
		return
	end
	turnPreview = ChestModels.show(preview, selected)
	if turnPreview then
		previewStage = selected
	else
		preview:ClearAllChildren()
		previewStage = 0
	end
end

-- Loads all chests the first time the menu opens; every row gets its own as soon as it is there.
local function loadChests()
	if loadStarted then
		return
	end
	loadStarted = true
	for stage, row in rows do
		task.spawn(function()
			if ChestModels.load(stage, LOAD_TIMEOUT) then
				ChestModels.show(row.window, stage)
				row.icon.Visible = false
				refreshPreview()
			end
		end)
	end
end

local function refreshDetail(counts: ChestUtil.Counts)
	local config = Chests.list[selected]
	local count = ChestUtil.count(counts, selected)
	local forSale = ChestUtil.stageForSale(cleared())
	refreshPreview()
	nameLabel.Text = ChestUtil.displayName(selected)
	placeLabel.Text = `Haal stage {selected}, {StoryStages.list[selected].displayName}, en je krijgt er {if ChestUtil.clearReward(selected) > 1 then "twee" else "één"}. Elke keer opnieuw.`
	for tierId, cell in oddsCells do
		local percent = config.odds[tierId]
		cell.percent.Text = if percent then percentText(percent) else "–"
		cell.percent.TextColor3 = if percent then colors.text else colors.textMuted
		cell.frame.BackgroundTransparency = if percent then 0 else 0.6
		cell.tier.TextTransparency = if percent then 0 else 0.6
	end
	noteLabel.Text = `In elke kist zit één wapen. Heb je het al in die tier of hoger, dan krijg je {UiKit.formatNumber(ChestUtil.refund(selected))} coins terug.`

	if count > 0 then
		openButton.Text = if count > 1 then `Openen  ·  je hebt er {count}` else "Openen"
	else
		openButton.Text = "Je hebt deze kist niet"
	end
	setEnabled(openButton, count > 0 and not waiting)
	if selected == forSale then
		buyButton.Text = `Kopen  ·  {UiKit.formatNumber(config.price)} coins`
		setEnabled(buyButton, true)
		if getNumber(PlayerAttr.Coins) < config.price then
			buyButton.BackgroundColor3 = colors.goldDark -- you can press it, the server says you are short
		end
	else
		buyButton.Text = if selected > (forSale or 0) then `Te koop als je stage {selected} hebt gehaald` else `Alleen {ChestUtil.displayName(forSale or 1)} is nu te koop`
		setEnabled(buyButton, false)
	end
end

local function refresh()
	local counts = ChestUtil.forPlayer(player)
	local forSale = ChestUtil.stageForSale(cleared())
	for stage, row in rows do
		local count = ChestUtil.count(counts, stage)
		if count > 0 then
			row.status.Text = if count > 1 then `{count} kisten om te openen` else "1 kist om te openen"
			row.status.TextColor3 = colors.good
		elseif stage == forSale then
			row.status.Text = `Te koop: {UiKit.formatNumber(Chests.list[stage].price)} coins`
			row.status.TextColor3 = colors.coin
		else
			row.status.Text = if stage > cleared() then `Haal stage {stage}` else "Geen kisten"
			row.status.TextColor3 = colors.textMuted
		end
		local isSelected = stage == selected
		row.button.BackgroundColor3 = if isSelected then colors.row else colors.panel
		row.border.Color = if isSelected then colors.goldHover else colors.goldDark
		row.border.Thickness = if isSelected then 3 else 1
	end
	coinsLabel.Text = `{UiKit.formatNumber(getNumber(PlayerAttr.Coins))} coins`
	refreshDetail(counts)
	-- Bought one while the menu is open: a gold flash.
	local total = ChestUtil.total(counts)
	if knownTotal and total > knownTotal and gui.Enabled then
		SoundPlayer.play("Buy")
		UiKit.flash(detailPanel)
		UiKit.flash(rows[selected].button)
	end
	knownTotal = total
end

local function select(stage: number)
	selected = stage
	refresh()
end

local function buildList()
	list = Instance.new("ScrollingFrame")
	list.Name = "ChestList"
	list.Position = UDim2.fromOffset(PADDING, HEADER_HEIGHT)
	list.Size = UDim2.new(0, LIST_WIDTH, 1, -HEADER_HEIGHT - PADDING)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.ScrollBarImageColor3 = colors.gold
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = menu
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	local pad = Instance.new("UIPadding") -- room for the border of the chosen row
	pad.PaddingTop = UDim.new(0, 3)
	pad.PaddingBottom = UDim.new(0, 3)
	pad.PaddingLeft = UDim.new(0, 3)
	pad.Parent = list

	for stage, config in Chests.list do
		local button = newButton(list, `Chest{stage}`, 20)
		button.Text = ""
		button.AutoButtonColor = false
		button.LayoutOrder = stage
		button.Size = UDim2.new(1, -12, 0, ROW_HEIGHT)
		button.BackgroundColor3 = colors.panel
		button.BorderSizePixel = 0
		local border = UiKit.border(button, colors.goldDark, 1)
		-- A small chest in the colours of this one.
		local icon = UiKit.frame(button, "Icon", config.wood, UDim2.fromOffset(12, 13), UDim2.fromOffset(36, 28))
		UiKit.border(icon, config.metal, 2)
		UiKit.frame(icon, "Seam", config.metal, UDim2.fromOffset(0, 10), UDim2.new(1, 0, 0, 3))
		UiKit.frame(icon, "Lock", config.metal, UDim2.new(0.5, -4, 0, 8), UDim2.fromOffset(8, 10))
		local window = ModelWindow.new(button, "Model")
		window.Position = UDim2.fromOffset(3, 2)
		window.Size = UDim2.fromOffset(54, ROW_HEIGHT - 4)
		local name = UiKit.label(button, "Name", `{ChestUtil.displayName(stage)}  ·  {StoryStages.list[stage].displayName}`, Theme.fonts.title, 19, colors.text)
		name.TextTruncate = Enum.TextTruncate.AtEnd
		name.Position = UDim2.fromOffset(64, 3)
		name.Size = UDim2.new(1, -70, 0, 26)
		local status = UiKit.label(button, "Status", "", Theme.fonts.body, 17, colors.textMuted)
		status.Position = UDim2.fromOffset(64, 28)
		status.Size = UDim2.new(1, -70, 0, 20)
		button.Activated:Connect(function()
			select(stage)
		end)
		rows[stage] = { button = button, border = border, status = status, icon = icon, window = window }
	end
end

local function wrapped(parent: Instance, name: string, size: number, color: Color3, y: number, height: number): TextLabel
	local label = UiKit.label(parent, name, "", Theme.fonts.body, size, color)
	label.TextWrapped = true
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.Position = UDim2.fromOffset(0, y)
	label.Size = UDim2.new(1, 0, 0, height)
	return label
end

local function buildDetail()
	local x = PADDING * 2 + LIST_WIDTH
	detailPanel = UiKit.frame(menu, "Detail", colors.panel, UDim2.fromOffset(x, HEADER_HEIGHT), UDim2.new(1, -x - PADDING, 1, -HEADER_HEIGHT - PADDING))
	UiKit.addRivets(detailPanel)
	local panel = Instance.new("Frame")
	panel.Name = "Content"
	panel.BackgroundTransparency = 1
	panel.Position = UDim2.fromOffset(22, 12)
	panel.Size = UDim2.new(1, -44, 1, -32)
	panel.Parent = detailPanel

	nameLabel = UiKit.label(panel, "Name", "", Theme.fonts.title, 40, colors.gold)
	nameLabel.Size = UDim2.new(1, 0, 0, 40)
	placeLabel = wrapped(panel, "Place", 19, colors.text, 46, 44)
	local title = UiKit.label(panel, "OddsTitle", "Kans per tier", Theme.fonts.body, 18, colors.textMuted)
	title.Position = UDim2.fromOffset(0, ODDS_TOP - 24)
	title.Size = UDim2.new(1, 0, 0, 20)
	for index, tierId in WeaponTiers.order do
		local width = 1 / #WeaponTiers.order
		local frame = UiKit.frame(panel, `Odds{tierId}`, colors.row, UDim2.new(width * (index - 1), 2, 0, ODDS_TOP), UDim2.new(width, -4, 0, ODDS_HEIGHT))
		local stripe = UiKit.frame(frame, "Stripe", WeaponTiers.list[tierId].color, UDim2.new(), UDim2.new(1, 0, 0, 5))
		stripe.BorderSizePixel = 0
		local tier = UiKit.label(frame, "Tier", tierId, Theme.fonts.title, 30, WeaponTiers.list[tierId].color)
		tier.TextXAlignment = Enum.TextXAlignment.Center
		tier.Position = UDim2.fromOffset(0, 12)
		tier.Size = UDim2.new(1, 0, 0, 34)
		local percent = UiKit.label(frame, "Percent", "", Theme.fonts.title, 21, colors.text)
		percent.TextXAlignment = Enum.TextXAlignment.Center
		percent.Position = UDim2.fromOffset(0, 52)
		percent.Size = UDim2.new(1, 0, 0, 28)
		oddsCells[tierId] = { percent = percent, frame = frame, tier = tier }
	end
	noteLabel = wrapped(panel, "Note", 19, colors.info, ODDS_TOP + ODDS_HEIGHT + 16, 110)
	noteLabel.Size = UDim2.new(1, -PREVIEW_WIDTH - 12, 0, 110)
	preview = ModelWindow.new(panel, "Chest")
	preview.AnchorPoint = Vector2.new(1, 0)
	preview.Position = UDim2.new(1, 0, 0, ODDS_TOP + ODDS_HEIGHT + 6)
	preview.Size = UDim2.new(0, PREVIEW_WIDTH, 1, -(ODDS_TOP + ODDS_HEIGHT + 12 + BUTTONS_HEIGHT))

	openButton = newButton(panel, "Open", 32)
	openButton.AnchorPoint = Vector2.new(0, 1)
	openButton.Position = UDim2.new(0, 0, 1, -64)
	openButton.Size = UDim2.new(1, 0, 0, 64)
	openButton.Activated:Connect(function()
		if openButton.Active and not waiting then
			waiting = true
			refresh()
			Remotes.get("OpenChest"):FireServer(selected)
			-- The server may refuse (too fast): do not stay stuck.
			task.delay(Chests.openCooldown * 4, function()
				if waiting and gui.Enabled then
					waiting = false
					refresh()
				end
			end)
		end
	end)
	buyButton = newButton(panel, "Buy", 24)
	buyButton.AnchorPoint = Vector2.new(0, 1)
	buyButton.Position = UDim2.fromScale(0, 1)
	buyButton.Size = UDim2.new(1, 0, 0, 52)
	buyButton.Activated:Connect(function()
		if buyButton.Active then
			Remotes.get("BuyChest"):FireServer()
		end
	end)
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = MENU_NAME
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	menu = UiKit.menuBoard(gui, Chests.menuSize)
	local title = UiKit.label(menu, "Title", "Kisten", Theme.fonts.title, 44, colors.gold)
	title.Position = UDim2.fromOffset(PADDING, 8)
	title.Size = UDim2.new(0.3, 0, 0, 54)
	local weapons = newButton(menu, "Weapons", 20)
	weapons.Text = "Je wapens"
	weapons.Position = UDim2.fromOffset(PADDING + 230, 16)
	weapons.Size = UDim2.fromOffset(150, 40)
	weapons.Activated:Connect(function()
		WeaponMenuController.open()
	end)
	coinsLabel = UiKit.label(menu, "Coins", "", Theme.fonts.title, 30, colors.coin)
	coinsLabel.TextXAlignment = Enum.TextXAlignment.Right
	coinsLabel.AnchorPoint = Vector2.new(1, 0)
	coinsLabel.Position = UDim2.new(1, -44, 0, 10)
	coinsLabel.Size = UDim2.new(0.4, 0, 0, 50)
	UiKit.closeButton(menu, function()
		MenuStack.close(MENU_NAME)
	end)
	buildList()
	buildDetail()
	UiKit.skin(gui)
	gui.Parent = player:WaitForChild("PlayerGui")
	MenuStack.register(MENU_NAME, function(visible: boolean)
		gui.Enabled = visible
		if visible then
			UiKit.popIn(menu)
			loadChests()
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

-- The best chest you can open, otherwise the one for sale.
local function bestStage(): number
	local counts = ChestUtil.forPlayer(player)
	for stage = #Chests.list, 1, -1 do
		if ChestUtil.count(counts, stage) > 0 then
			return stage
		end
	end
	return ChestUtil.stageForSale(cleared()) or 1
end

local function open()
	if waiting then
		return
	end
	select(bestStage())
	openedAt = rootPosition()
	MenuStack.open(MENU_NAME)
	-- The list only knows its length once it is visible.
	task.defer(function()
		list.CanvasPosition = Vector2.new(0, math.max(0, (selected - 4) * (ROW_HEIGHT + 6)))
	end)
end

local function onOpened(reward: any)
	local spot = workspace.Lobby.Upgrades[Chests.upgradeId]:FindFirstChild("Restored")
	local anvil = spot and spot:FindFirstChild(Chests.spotPartName)
	if anvil and anvil:IsA("BasePart") then
		waiting = true
		ForgeAnimation.play(anvil, reward)
	end
	waiting = false
	if MenuStack.isAnyOpen() then
		refresh()
		return -- another menu took over
	end
	-- Back to the menu: on the same chest while there are more of it.
	local stage = reward.stage
	open()
	if ChestUtil.count(ChestUtil.forPlayer(player), stage) > 0 then
		select(stage)
	end
end

function ChestController:Start()
	build()
	WeaponMenuController.onChests = open
	Remotes.get("OpenSmithy").OnClientEvent:Connect(open)
	Remotes.get("ChestOpened").OnClientEvent:Connect(onOpened)
	for _, attribute in { PlayerAttr.Coins, PlayerAttr.Chests, PlayerAttr.StoryStageCleared } do
		player:GetAttributeChangedSignal(attribute):Connect(refresh)
	end
	refresh()
	-- Walking away closes the menu.
	RunService.Heartbeat:Connect(function()
		if gui.Enabled and turnPreview then
			turnPreview(math.sin(os.clock() * SWAY_SPEED) * SWAY)
		end
		local from = openedAt
		local position = rootPosition()
		if from and position and (position - from).Magnitude > Lobby.smithyCloseDistance then
			MenuStack.close(MENU_NAME)
		end
	end)
end

return ChestController
