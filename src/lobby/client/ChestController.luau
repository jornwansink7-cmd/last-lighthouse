--!strict
-- The chest menu of the smithy (lobby). Opens when the server sends "OpenSmithy" (prompt on the
-- anvil). The forge itself: the ghost smith, the chosen chest above the anvil, all 15 chests on the bench
-- below, and a panel with the odds, open it or buy it (only the chest of your highest cleared stage is for
-- sale). Three buttons choose between the chests earned on Normal, Hard and Nightmare (better odds, never
-- for sale). "Je wapens" opens the weapon menu.
-- Only asks the server ("BuyChest", "OpenChest"); "ChestOpened" plays the animation (ForgeAnimation).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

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
local SceneKit = require(ReplicatedStorage.Shared.SceneKit)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiImages = require(ReplicatedStorage.Shared.Config.UiImages)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local WeaponMenuController = require(script.Parent.WeaponMenuController)
local WeaponTiers = require(ReplicatedStorage.Shared.Config.WeaponTiers)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.post.colors

local MENU_NAME = "ChestMenu"
local CARD = Vector2.new(126, 118) -- a chest on the bench
local CARD_GAP = 12
local STEP = 4 -- chests an arrow moves the row
local PANEL = { x = 862, y = 88, width = 346, height = 416 }
local EDGE = 20 -- free left and right in the panel
local ODDS_TOP, ODDS_HEIGHT = 112, 158
local ODDS_BAR = 150 -- pixels of the highest chance
local ANVIL_X = 620 -- middle of the anvil
local SWAY, SWAY_SPEED = 0.55, 0.8 -- the big chest turns left and right (radians, speed)
local LOAD_TIMEOUT = 20
local CLOSED_COLOR = Color3.fromRGB(70, 62, 60) -- over the picture of a chest you cannot get yet

local player = Players.LocalPlayer

type Row = { button: TextButton, name: TextLabel, count: TextLabel, badges: { [string]: TextLabel }, picture: ImageLabel, rim: UIStroke }
type Odds = { frame: Frame, bar: Frame, percent: TextLabel }

local ChestController = {}

local gui: ScreenGui
local menu: Frame
local coinsLabel: TextLabel
local list: ScrollingFrame
local panel: Frame
local nameLabel: TextLabel
local placeLabel: TextLabel
local smithSays: TextLabel
local noteLabel: TextLabel
local openButton: TextButton
local buyButton: TextButton
local rows: { Row } = {}
local oddsPanel: OddsPanel.Panel
local preview: ViewportFrame
local turnPreview: ((angle: number) -> ())? = nil
local previewStage = 0 -- the chest in the big window
local still: ImageLabel -- its picture, until the model is there
local oddsRows: { [string]: Odds } = {}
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

-- The big chest above the anvil: its picture at once, the model as soon as it has loaded.
local function refreshPreview()
	if previewStage == selected then
		return
	end
	local stage = selected
	turnPreview = ChestModels.show(preview, stage)
	still.Visible = turnPreview == nil
	SceneKit.setPicture(still, Chests.list[stage].model)
	if turnPreview then
		previewStage = stage
		return
	end
	preview:ClearAllChildren()
	previewStage = 0
	task.spawn(function()
		if gui.Enabled and ChestModels.load(stage, LOAD_TIMEOUT) and selected == stage then
			refreshPreview()
		end
	end)
end

-- A bar per tier that can come out.
local function refreshOdds()
	local odds = ChestUtil.odds(selected, selectedMode)
	local shown: { string } = {}
	local highest = 0
	for _, tierId in WeaponTiers.order do
		local percent = odds[tierId]
		if percent then
			table.insert(shown, tierId)
			highest = math.max(highest, percent)
		end
		oddsRows[tierId].frame.Visible = percent ~= nil
	end
	local height = math.min(30, math.floor(ODDS_HEIGHT / math.max(#shown, 1)))
	for index, tierId in shown do
		local row, percent = oddsRows[tierId], odds[tierId]
		row.frame.Position = UDim2.fromOffset(EDGE, ODDS_TOP + (index - 1) * height)
		local width = 12 + ODDS_BAR * percent / highest
		TweenService:Create(row.bar, TweenInfo.new(Theme.barTime), { Size = UDim2.fromOffset(width, 13) }):Play()
		row.percent.Position = UDim2.fromOffset(62 + width + 10, 0)
		row.percent.Text = OddsUtil.percent(percent)
	end
end

local function refreshDetail(counts: ChestUtil.Counts)
	local config = Chests.list[selected]
	local count = ChestUtil.count(counts, selected, selectedMode)
	local modeName = Difficulty.list[selectedMode].displayName
	local normal = selectedMode == Difficulty.default
	local forSale = ChestUtil.stageForSale(cleared())
	refreshPreview()
	refreshOdds()
	nameLabel.Text = ChestUtil.displayName(selected, selectedMode)
	placeLabel.Text = `{StoryStages.list[selected].displayName}  ·  {if count > 0 then `je hebt er {count}` else "je hebt er geen"}`
	for difficultyId, card in modeCards do
		local owned = ChestUtil.count(counts, selected, difficultyId)
		card.Text = `{Difficulty.list[difficultyId].displayName}  ×{owned}`
		card.TextColor3 = if difficultyId == selectedMode or owned > 0 then colors.cream else colors.creamMuted
		card.BackgroundColor3 = if difficultyId == selectedMode then Difficulty.story[difficultyId].color:Lerp(colors.shadow, 0.25) else colors.nook
	end
	if count > 0 then
		smithSays.Text = if count > 1 then `Je hebt er {count} van. Zal ik er een openbreken?` else "Mooie kist. Zal ik hem voor je openbreken?"
	else
		smithSays.Text = `Haal stage {selected}{if normal then "" else ` op {modeName}`} en je krijgt er {if ChestUtil.clearReward(selected, true) > 1 then "de eerste keer twee, daarna steeds één." else "één. Elke keer opnieuw."}`
	end
	noteLabel.Text = `In elke kist zit één wapen. Heb je het al zo goed of beter, dan krijg je {UiKit.formatNumber(ChestUtil.refund(selected))} coins terug.`
	PostKit.setEnabled(openButton, count > 0 and not waiting, colors.gold)
	if not normal then
		buyButton.Text = `Alleen te verdienen op {modeName}`
		PostKit.setEnabled(buyButton, false, colors.green)
	elseif selected == forSale then
		buyButton.Text = `Koop er een  ·  {UiKit.formatNumber(config.price)} coins`
		-- Too expensive: you can press it, the server says you are short.
		PostKit.setEnabled(buyButton, true, if getNumber(PlayerAttr.Coins) >= config.price then colors.green else colors.enamelLight)
	else
		buyButton.Text = if selected > (forSale or 0) then `Te koop als je stage {selected} hebt gehaald` else `Alleen {ChestUtil.displayName(forSale or 1)} is nu te koop`
		PostKit.setEnabled(buyButton, false, colors.green)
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
		local closed = count == 0 and stage > cleared() and stage ~= forSale
		row.count.Visible = count > 0
		row.count.Text = tostring(count)
		row.name.Text = if closed then "Nog dicht" elseif count == 0 and stage == forSale then "Te koop" else ChestUtil.displayName(stage)
		row.picture.ImageColor3 = if closed then CLOSED_COLOR else Color3.new(1, 1, 1)
		row.picture.ImageTransparency = if closed then 0.3 else 0
		local chosen = stage == selected
		row.button.BackgroundColor3 = if chosen then colors.nookChosen else colors.nook
		row.rim.Color = if chosen then colors.goldText else colors.nookRim
		row.rim.Thickness = if chosen then 4 else 3
	end
	coinsLabel.Text = UiKit.formatNumber(getNumber(PlayerAttr.Coins))
	refreshDetail(counts)
	-- Bought one while the menu is open: a gold flash.
	local total = ChestUtil.total(counts)
	if knownTotal and total > knownTotal and gui.Enabled then
		SoundPlayer.play("Buy")
		UiKit.flash(panel)
		UiKit.flash(rows[selected].button)
	end
	knownTotal = total
end

-- Without `mode`: the best one you have of this stage.
local function select(stage: number, mode: string?)
	if stage ~= selected then
		PostKit.sway(still)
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

-- The bench with all chests next to each other.
local function buildList(board: Frame)
	list = SceneKit.row(board, "ChestList", UDim2.fromOffset(66, 532), UDim2.fromOffset(1108, 148), CARD_GAP)
	for stage, config in Chests.list do
		local button = Instance.new("TextButton")
		button.Name = `Chest{stage}`
		button.Text = ""
		button.BorderSizePixel = 0
		button.Size = UDim2.fromOffset(CARD.X, CARD.Y)
		button.LayoutOrder = stage
		button.Parent = list
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 10)
		corner.Parent = button
		Relief.pressable(button)
		local rim = UiKit.border(button, colors.nookRim, 3)
		local picture = SceneKit.picture(button, config.model, UDim2.new(0.5, -46, 0, 1), UDim2.fromOffset(92, 92))
		local name = PostKit.text(button, "Name", "", 16, colors.goldText)
		name.TextXAlignment = Enum.TextXAlignment.Center
		name.Position = UDim2.new(0, 0, 1, -26)
		name.Size = UDim2.new(1, 0, 0, 22)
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
					UDim2.fromOffset(5, 5 + (index - 2) * 21),
					UDim2.fromOffset(if index == 2 then 44 else 78, 18)
				)
				badge.Visible = false
				badge.ZIndex = 3
				badges[difficultyId] = badge
			end
		end
		rows[stage] = { button = button, name = name, count = SceneKit.count(button, UDim2.new(1, -6, 0, 5)), badges = badges, picture = picture, rim = rim }
	end
	for name, step in { Previous = -1, Next = 1 } :: { [string]: number } do
		local arrow = PostKit.button(board, name, if step < 0 then "<" else ">", if step < 0 then UDim2.fromOffset(16, 570) else UDim2.new(1, -60, 0, 570), UDim2.fromOffset(44, 60))
		arrow.TextSize = 26
		arrow.Activated:Connect(function()
			local way = step * STEP * (CARD.X + CARD_GAP) * UiKit.menuScale(list)
			TweenService:Create(list, TweenInfo.new(Theme.barTime), { CanvasPosition = Vector2.new(math.max(0, list.CanvasPosition.X + way), 0) }):Play()
		end)
	end
end

-- The ghost smith, the anvil and the chosen chest above it.
local function buildForge(board: Frame)
	SceneKit.picture(board, "GhostSmith", UDim2.fromOffset(16, 142), UDim2.fromOffset(366, 366))
	smithSays = SceneKit.bubble(board, UDim2.fromOffset(112, 82), UDim2.fromOffset(320, 76), 70)
	SceneKit.picture(board, "Anvil", UDim2.fromOffset(ANVIL_X - 170, 284), UDim2.fromOffset(340, 340))
	still = SceneKit.picture(board, Chests.list[1].model, UDim2.fromOffset(ANVIL_X - 125, 96), UDim2.fromOffset(250, 250))
	preview = ModelWindow.new(board, "Chest")
	preview.Position = UDim2.fromOffset(ANVIL_X - 165, 92)
	preview.Size = UDim2.fromOffset(330, 258)
	preview.ZIndex = 2
end

local function buildDetail(board: Frame)
	panel = SceneKit.panel(board, "Panel", UDim2.fromOffset(PANEL.x, PANEL.y), UDim2.fromOffset(PANEL.width, PANEL.height), colors.night)
	nameLabel = PostKit.text(panel, "Name", "", 27, colors.goldText, true)
	nameLabel.Position = UDim2.fromOffset(EDGE, 12)
	nameLabel.Size = UDim2.new(1, -EDGE * 2 - 92, 0, 32)
	placeLabel = PostKit.text(panel, "Place", "", 15, colors.creamMuted)
	placeLabel.Position = UDim2.fromOffset(EDGE, 44)
	placeLabel.Size = UDim2.new(1, -EDGE * 2, 0, 20)
	local details = OddsPanel.button(panel, UDim2.new(1, -EDGE - 86, 0, 14), function()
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
	details.Size = UDim2.fromOffset(86, 28)
	details.TextSize = 15

	-- Chests earned on a higher difficulty are different ones.
	local cardWidth = (PANEL.width - EDGE * 2 + 6) / #Difficulty.order
	for index, difficultyId in Difficulty.order do
		local card = PostKit.button(panel, difficultyId, "", UDim2.fromOffset(EDGE + (index - 1) * cardWidth, 72), UDim2.fromOffset(cardWidth - 6, 28), colors.nook)
		card.TextSize = 14
		card.Activated:Connect(function()
			select(selected, difficultyId)
		end)
		modeCards[difficultyId] = card
	end

	for _, tierId in WeaponTiers.order do
		local color = WeaponTiers.list[tierId].color
		local frame = Instance.new("Frame")
		frame.Name = `Odds{tierId}`
		frame.BackgroundTransparency = 1
		frame.Size = UDim2.new(1, -EDGE * 2, 0, 22)
		frame.Parent = panel
		PostKit.tierBadge(frame, tierId, color, UDim2.fromOffset(0, 1), UDim2.fromOffset(50, 20))
		local bar = UiKit.frame(frame, "Bar", color, UDim2.fromOffset(62, 5), UDim2.fromOffset(12, 13))
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = bar
		local percent = PostKit.text(frame, "Percent", "", 17, colors.cream)
		percent.Size = UDim2.fromOffset(70, 22)
		oddsRows[tierId] = { frame = frame, bar = bar, percent = percent }
	end
	noteLabel = PostKit.paragraph(panel, "Note", 13, colors.creamMuted, UDim2.fromOffset(EDGE, 274), UDim2.new(1, -EDGE * 2, 0, 32))

	openButton = PostKit.button(panel, "Open", "Openen", UDim2.new(0, EDGE, 0, 312), UDim2.new(1, -EDGE * 2, 0, 46), colors.gold)
	openButton.TextSize = 25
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
	buyButton = PostKit.button(panel, "Buy", "", UDim2.new(0, EDGE, 0, 368), UDim2.new(1, -EDGE * 2, 0, 34), colors.green)
	buyButton.TextSize = 17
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
	local board = SceneKit.board(gui, UiImages.scenes.Forge)
	menu = board
	SceneKit.sign(board, "De Smederij", ANVIL_X, 10, 376)
	local weapons = PostKit.button(board, "Weapons", "Je wapens", UDim2.new(1, -206, 0, 18), UDim2.fromOffset(150, 40))
	weapons.Activated:Connect(function()
		WeaponMenuController.open()
	end)
	coinsLabel = PostKit.money(board, "Purse", UDim2.fromOffset(22, 18), UDim2.fromOffset(176, 40), "Coins")
	PostKit.closeButton(board, function()
		MenuStack.close(MENU_NAME)
	end)
	buildForge(board)
	buildList(board)
	buildDetail(board)
	oddsPanel = OddsPanel.new(board)
	gui.Parent = player:WaitForChild("PlayerGui")
	MenuStack.register(MENU_NAME, function(visible: boolean)
		gui.Enabled = visible
		if visible then
			UiKit.popIn(menu)
			refresh()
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
		list.CanvasPosition = Vector2.new(math.max(0, (selected - STEP) * (CARD.X + CARD_GAP)) * UiKit.menuScale(list), 0)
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
