--!strict
-- The chest menu of the smithy (lobby). Opens when the server sends "OpenSmithy" (prompt on the
-- anvil). A work surface with left the 15 chests and how many you have, right a sheet with the odds of the chosen chest, open it or
-- buy it (only the chest of your highest cleared stage is for sale). The three cards on the sheet choose
-- between the chests earned on Normal, Hard and Nightmare (better odds, never for sale). "Je wapens" opens the weapon menu.
-- Only asks the server ("BuyChest", "OpenChest"); "ChestOpened" plays the animation (ForgeAnimation).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ChestModels = require(ReplicatedStorage.Shared.ChestModels)
local ForgeAnimation = require(script.Parent.ForgeAnimation)
local ChestUtil = require(ReplicatedStorage.Shared.ChestUtil)
local Chests = require(ReplicatedStorage.Shared.Config.Chests)
local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Lobby = require(ReplicatedStorage.Shared.Config.Lobby)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local ModelWindow = require(ReplicatedStorage.Shared.ModelWindow)
local OddsPanel = require(script.Parent.OddsPanel)
local OddsUtil = require(ReplicatedStorage.Shared.OddsUtil)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Relief = require(ReplicatedStorage.Shared.Relief)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local WeaponMenuController = require(script.Parent.WeaponMenuController)
local WeaponTiers = require(ReplicatedStorage.Shared.Config.WeaponTiers)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.post.colors

local MENU_NAME = "ChestMenu"
local EDGE = 20 -- pixels kept free on the work surface and on the sheet
local COLUMNS = 3
local CELL = Vector2.new(134, 150) -- a chest in the list
local LIST_TOP = 74
local LIST_WIDTH = COLUMNS * (CELL.X + 8) + 14
local SHEET_X = EDGE + LIST_WIDTH + 14
local PHOTO_HEIGHT = 178
local MODE_HEIGHT = 36 -- cards Normaal, Hard, Nightmare under the photo
local BUTTON_HEIGHT = 62
local SWAY, SWAY_SPEED = 0.55, 0.8 -- the big chest turns left and right (radians, speed)
local LOAD_TIMEOUT = 20

local player = Players.LocalPlayer

type Row = { button: TextButton, name: TextLabel, status: TextLabel, badges: { [string]: TextLabel }, icon: Frame, window: ViewportFrame }

local ChestController = {}

local gui: ScreenGui
local menu: Frame
local coinsLabel: TextLabel
local list: ScrollingFrame
local sheet: Frame
local photo: Frame
local countLabel: TextLabel
local nameLabel: TextLabel
local placeLabel: TextLabel
local noteLabel: TextLabel
local openButton: TextButton
local buyButton: TextButton
local rows: { Row } = {}
local oddsPanel: OddsPanel.Panel
local preview: ViewportFrame
local turnPreview: ((angle: number) -> ())? = nil
local previewStage = 0 -- the chest in the big window
local loadStarted = false
local oddsCells: { [string]: { percent: TextLabel, frame: Frame, tier: TextLabel } } = {}
local selected = 1
local selectedMode = Difficulty.default
local modeCards: { [string]: TextButton } = {}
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
	local count = ChestUtil.count(counts, selected, selectedMode)
	local modeName = Difficulty.list[selectedMode].displayName
	local normal = selectedMode == Difficulty.default
	local odds = ChestUtil.odds(selected, selectedMode)
	local forSale = ChestUtil.stageForSale(cleared())
	refreshPreview()
	nameLabel.Text = ChestUtil.displayName(selected, selectedMode)
	for difficultyId, card in modeCards do
		local owned = ChestUtil.count(counts, selected, difficultyId)
		card.Text = `{Difficulty.list[difficultyId].displayName}  ×{owned}`
		card.TextColor3 = if owned > 0 then Difficulty.story[difficultyId].color else colors.inkMuted
		PostKit.choose(card, difficultyId == selectedMode)
	end
	placeLabel.Text = `Haal stage {selected}, {StoryStages.list[selected].displayName}{if normal then "" else `, op {modeName}`}, en je krijgt er {if ChestUtil.clearReward(selected, true) > 1 then "de eerste keer twee, daarna steeds één." else "één. Elke keer opnieuw."}`
	for tierId, cell in oddsCells do
		local percent = odds[tierId]
		cell.percent.Text = if percent then OddsUtil.percent(percent) else "–"
		cell.percent.TextColor3 = if percent then colors.ink else colors.inkMuted
		cell.frame.BackgroundColor3 = if percent then colors.card else colors.paperDark
		Relief.setSunken(cell.frame, percent == nil)
		cell.tier.BackgroundColor3 = if percent then WeaponTiers.list[tierId].color else colors.inkMuted
		cell.tier.TextTransparency = if percent then 0 else 0.4
	end
	noteLabel.Text = `In elke kist zit één wapen. Heb je het al in die tier of hoger, dan krijg je {UiKit.formatNumber(ChestUtil.refund(selected))} coins terug.`

	countLabel.Text = if count > 0 then `Je hebt er {count}` else "Je hebt deze kist niet"
	countLabel.TextColor3 = if count > 0 then colors.green else colors.inkMuted
	PostKit.setEnabled(openButton, count > 0 and not waiting, colors.red)
	if not normal then
		buyButton.Text = `Niet te koop: alleen te verdienen op {modeName}`
		PostKit.setEnabled(buyButton, false, colors.enamel)
	elseif selected == forSale then
		buyButton.Text = `Kopen  ·  {UiKit.formatNumber(config.price)} coins`
		-- Too expensive: you can press it, the server says you are short.
		PostKit.setEnabled(buyButton, true, if getNumber(PlayerAttr.Coins) >= config.price then colors.enamel else colors.enamelLight)
	else
		buyButton.Text = if selected > (forSale or 0) then `Te koop als je stage {selected} hebt gehaald` else `Alleen {ChestUtil.displayName(forSale or 1)} is nu te koop`
		PostKit.setEnabled(buyButton, false, colors.enamel)
	end
end

local function refresh()
	local counts = ChestUtil.forPlayer(player)
	local forSale = ChestUtil.stageForSale(cleared())
	for stage, row in rows do
		local count = ChestUtil.stageCount(counts, stage)
		for difficultyId, badge in row.badges do
			badge.Visible = ChestUtil.count(counts, stage, difficultyId) > 0
		end
		local muted = count == 0 and stage ~= forSale
		row.status.Text = if count > 0 then `×{count}` elseif stage == forSale then "Te koop" elseif stage > cleared() then "Nog dicht" else "×0"
		row.status.TextColor3 = if count > 0 then colors.green elseif muted then colors.inkMuted else colors.red
		row.name.TextColor3 = if muted then colors.inkMuted else colors.ink
		row.window.ImageTransparency = if muted then 0.55 else 0
		PostKit.choose(row.button, stage == selected)
	end
	coinsLabel.Text = UiKit.formatNumber(getNumber(PlayerAttr.Coins))
	refreshDetail(counts)
	-- Bought one while the menu is open: a gold flash.
	local total = ChestUtil.total(counts)
	if knownTotal and total > knownTotal and gui.Enabled then
		SoundPlayer.play("Buy")
		UiKit.flash(sheet)
		UiKit.flash(rows[selected].button)
	end
	knownTotal = total
end

-- Without `mode`: the best one you have of this stage.
local function select(stage: number, mode: string?)
	if stage ~= selected then
		PostKit.sway(photo)
	end
	selected = stage
	selectedMode = mode or Difficulty.default
	if not mode then
		local counts = ChestUtil.forPlayer(player)
		for _, difficultyId in Difficulty.order do
			if ChestUtil.count(counts, stage, difficultyId) > 0 then
				selectedMode = difficultyId
			end
		end
	end
	refresh()
end

local function buildList(surface: Frame)
	list = PostKit.list(surface, "ChestList", UDim2.fromOffset(EDGE - 4, LIST_TOP), UDim2.new(0, LIST_WIDTH, 1, -LIST_TOP - 12), CELL)
	for stage, config in Chests.list do
		local button = PostKit.card(list, `Chest{stage}`, UDim2.new(), UDim2.new())
		button.LayoutOrder = stage
		-- A small chest in the colours of this one, until its model is there.
		local icon = UiKit.frame(button, "Icon", config.wood, UDim2.new(0.5, 0, 0, 50), UDim2.fromOffset(54, 40))
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		UiKit.border(icon, config.metal, 2)
		UiKit.frame(icon, "Seam", config.metal, UDim2.fromOffset(0, 14), UDim2.new(1, 0, 0, 3))
		UiKit.frame(icon, "Lock", config.metal, UDim2.new(0.5, -4, 0, 11), UDim2.fromOffset(8, 10))
		local window = ModelWindow.new(button, "Model")
		window.Position = UDim2.fromOffset(6, 4)
		window.Size = UDim2.fromOffset(CELL.X - 12, 94)
		local function line(name: string, size: number, y: number, typed: boolean?): TextLabel
			local label = PostKit.text(button, name, "", size, colors.ink, typed)
			label.TextXAlignment = Enum.TextXAlignment.Center
			label.Position = UDim2.fromOffset(0, y)
			label.Size = UDim2.new(1, 0, 0, 22)
			return label
		end
		local name = line("Name", 16, 100)
		name.Text = ChestUtil.displayName(stage)
		local status = line("Status", 19, 122, true)
		button.Activated:Connect(function()
			select(stage)
		end)
		-- Marks for chests earned on Hard and Nightmare
		local badges: { [string]: TextLabel } = {}
		for index, difficultyId in Difficulty.order do
			if difficultyId ~= Difficulty.default then
				local badge = PostKit.tierBadge(
					button,
					Difficulty.list[difficultyId].displayName,
					Difficulty.story[difficultyId].color,
					UDim2.fromOffset(5, 5 + (index - 2) * 22),
					UDim2.fromOffset(if index == 2 then 46 else 80, 19)
				)
				badge.Visible = false
				badge.ZIndex = 3
				badges[difficultyId] = badge
			end
		end
		rows[stage] = { button = button, name = name, status = status, badges = badges, icon = icon, window = window }
	end
end

local function buildDetail(surface: Frame)
	sheet = PostKit.paper(surface, "Sheet", UDim2.fromOffset(SHEET_X, EDGE + 12), UDim2.new(1, -SHEET_X - EDGE, 1, -EDGE * 2 - 12))
	local window: Frame
	photo, window = PostKit.photo(sheet, "Photo", UDim2.fromOffset(EDGE, EDGE), UDim2.new(1, -EDGE * 2, 0, PHOTO_HEIGHT))
	preview = ModelWindow.new(window, "Chest")
	preview.Size = UDim2.fromScale(1, 1)

	local cardWidth = 1 / #Difficulty.order
	for index, difficultyId in Difficulty.order do
		local card = PostKit.card(
			sheet,
			difficultyId,
			UDim2.new(cardWidth * (index - 1), EDGE * (1 - (index - 1) * 2 * cardWidth) + 2, 0, EDGE + PHOTO_HEIGHT + 10),
			UDim2.new(cardWidth, -EDGE * 2 * cardWidth - 4, 0, MODE_HEIGHT)
		)
		card.TextSize = 17
		card.FontFace = Theme.post.fonts.body
		card.Activated:Connect(function()
			select(selected, difficultyId)
		end)
		modeCards[difficultyId] = card
	end

	local y = EDGE + PHOTO_HEIGHT + MODE_HEIGHT + 20
	nameLabel = PostKit.text(sheet, "Name", "", 32, colors.red, true)
	nameLabel.Position = UDim2.fromOffset(EDGE, y)
	nameLabel.Size = UDim2.new(1, -EDGE * 2 - 200, 0, 36)
	countLabel = PostKit.text(sheet, "Count", "", 18, colors.ink)
	countLabel.TextXAlignment = Enum.TextXAlignment.Right
	countLabel.AnchorPoint = Vector2.new(1, 0)
	countLabel.Position = UDim2.new(1, -EDGE, 0, y)
	countLabel.Size = UDim2.fromOffset(200, 36)
	placeLabel = PostKit.paragraph(sheet, "Place", 17, colors.ink, UDim2.fromOffset(EDGE, y + 36), UDim2.new(1, -EDGE * 2, 0, 38))
	local title = PostKit.text(sheet, "OddsTitle", "Kans op een wapen van tier", 16, colors.inkMuted)
	title.Position = UDim2.fromOffset(EDGE, y + 84)
	title.Size = UDim2.new(1, -EDGE * 2 - 130, 0, 20)
	OddsPanel.button(sheet, UDim2.new(1, -EDGE - 112, 0, y + 74), function()
		local names = {}
		for _, difficultyId in Difficulty.order do
			table.insert(names, Difficulty.list[difficultyId].displayName)
		end
		local stage = selected
		oddsPanel.open({
			title = `{ChestUtil.displayName(stage)}: alle kansen`,
			tabs = names,
			tab = table.find(Difficulty.order, selectedMode) or 1,
			sheet = function(tab: number): OddsUtil.Sheet
				return OddsUtil.chest(stage, Difficulty.order[tab], UiKit.formatNumber(ChestUtil.refund(stage)))
			end,
		})
	end)

	local odds = UiKit.frame(sheet, "Odds", colors.paper, UDim2.fromOffset(EDGE, y + 108), UDim2.new(1, -EDGE * 2, 0, 74))
	for index, tierId in WeaponTiers.order do
		local width = 1 / #WeaponTiers.order
		local frame = PostKit.tile(odds, `Odds{tierId}`, UDim2.new(width * (index - 1), 2, 0, 0), UDim2.new(width, -4, 1, 0))
		local tier = PostKit.tierBadge(frame, tierId, WeaponTiers.list[tierId].color, UDim2.new(0.5, -22, 0, 10), UDim2.fromOffset(44, 28))
		local percent = PostKit.text(frame, "Percent", "", 17, colors.ink)
		percent.TextXAlignment = Enum.TextXAlignment.Center
		percent.Position = UDim2.fromOffset(0, 44)
		percent.Size = UDim2.new(1, 0, 0, 24)
		oddsCells[tierId] = { percent = percent, frame = frame, tier = tier }
	end
	noteLabel = PostKit.paragraph(sheet, "Note", 16, colors.inkMuted, UDim2.fromOffset(EDGE, y + 192), UDim2.new(1, -EDGE * 2, 0, 40))

	openButton = PostKit.button(sheet, "Open", "Openen", UDim2.new(0, EDGE, 1, -EDGE), UDim2.new(0.5, -EDGE - 5, 0, BUTTON_HEIGHT), colors.red)
	openButton.AnchorPoint = Vector2.new(0, 1)
	openButton.TextSize = 24
	openButton.Activated:Connect(function()
		if openButton.Active and not waiting then
			waiting = true
			refresh()
			Remotes.get("OpenChest"):FireServer(selected, selectedMode)
			-- The server may refuse (too fast): do not stay stuck.
			task.delay(Chests.openCooldown * 4, function()
				if waiting and gui.Enabled then
					waiting = false
					refresh()
				end
			end)
		end
	end)
	buyButton = PostKit.button(sheet, "Buy", "", UDim2.new(1, -EDGE, 1, -EDGE), UDim2.new(0.5, -EDGE - 5, 0, BUTTON_HEIGHT))
	buyButton.AnchorPoint = Vector2.new(1, 1)
	buyButton.TextSize = 18
	buyButton.TextWrapped = true
	buyButton.Activated:Connect(function()
		if buyButton.Active then
			Remotes.get("BuyChest"):FireServer()
		end
	end)
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = MENU_NAME
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	local board, surface = PostKit.workSurface(gui, Chests.menuSize, "Smederij", 200)
	menu = board
	local weapons = PostKit.button(surface, "Weapons", "Je wapens", UDim2.fromOffset(EDGE + 212, 14), UDim2.fromOffset(160, 46))
	weapons.Activated:Connect(function()
		WeaponMenuController.open()
	end)
	coinsLabel = PostKit.purse(board, "Coins")
	PostKit.closeButton(board, function()
		MenuStack.close(MENU_NAME)
	end)
	buildList(surface)
	buildDetail(surface)
	oddsPanel = OddsPanel.new(board)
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
		if ChestUtil.stageCount(counts, stage) > 0 then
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
	-- The list only knows its length once the menu has popped open.
	task.delay(Theme.openTime + 0.05, function()
		list.CanvasPosition = Vector2.new(0, math.max(0, ((selected - 1) // COLUMNS - 1) * (CELL.Y + 8)))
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
	local stage, mode = reward.stage, reward.difficultyId
	local counts = ChestUtil.forPlayer(player)
	open()
	if ChestUtil.count(counts, stage, mode) > 0 then
		select(stage, mode)
	elseif ChestUtil.stageCount(counts, stage) > 0 then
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
