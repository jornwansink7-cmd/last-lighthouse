--!strict
-- Defense HUD (top of the screen): a wave diamond in the middle, the lighthouse's health on the
-- left and the enemies left on the right, with a status line under the diamond (shoot the bell,
-- countdown to the next wave) and the boss health bar with its attack texts. Also the label above
-- the wave bell and the end screen after winning or losing. Everything is read from
-- ReplicatedStorage attributes written by the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local Bosses = require(ReplicatedStorage.Shared.Config.Bosses)
local Waves = require(ReplicatedStorage.Shared.Config.Waves)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local GameState = require(ReplicatedStorage.Shared.GameState)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local Attr = GameState.Attributes
local States = GameState.MatchStates
local colors = Theme.colors

local TOP = 14
local DIAMOND_SIZE = 76
local PANEL_WIDTH = 250
local PANEL_HEIGHT = 58
local PANEL_GAP = 62 -- pixels from the screen centre to the inner edge of a side panel
local BAR_HEIGHT = 8
local END_MENU = "MatchEnd"
local BOSS_BAR_TOP = TOP + 172 -- under the status line
local BOSS_BAR_WIDTH = 560
local BOSS_BAR_HEIGHT = 16

local DefenseHudController = {}

local waveLabel: TextLabel
local healthLabel: TextLabel
local healthFill: Frame
local enemiesLabel: TextLabel
local enemiesFill: Frame
local statusLabel: TextLabel
local bellLabel: TextLabel?
local endTitle: TextLabel
local endText: TextLabel
local unlockText: TextLabel
local rewardText: TextLabel
local locationLabel: TextLabel
local bossPanel: Frame
local bossNameLabel: TextLabel
local bossFill: Frame
local alertLabel: TextLabel
local alertToken = 0

local function attr(name: string, default: any): any
	local value = ReplicatedStorage:GetAttribute(name)
	return if value == nil then default else value
end

local function newLabel(parent: Instance, name: string, font: Font, size: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.FontFace = font
	label.TextSize = size
	label.TextColor3 = color
	label.TextStrokeColor3 = colors.textStroke
	label.TextStrokeTransparency = 0.4
	label.Text = ""
	label.Parent = parent
	return label
end

-- A side panel with a caption, a big value and a bar. Returns the value label and the bar fill.
local function newSidePanel(parent: Instance, name: string, onLeft: boolean, caption: string, barColor: Color3): (TextLabel, Frame)
	local panel = Instance.new("Frame")
	panel.Name = name
	panel.AnchorPoint = Vector2.new(if onLeft then 1 else 0, 0)
	panel.Position = UDim2.new(0.5, if onLeft then -PANEL_GAP else PANEL_GAP, 0, TOP + 6)
	panel.Size = UDim2.fromOffset(PANEL_WIDTH, PANEL_HEIGHT)
	panel.BackgroundColor3 = colors.panel
	panel.BackgroundTransparency = 0.15
	panel.Parent = parent

	local captionLabel = newLabel(panel, "Caption", Theme.fonts.body, 18, colors.textMuted)
	captionLabel.Text = caption
	captionLabel.Position = UDim2.fromOffset(12, 4)
	captionLabel.Size = UDim2.new(0.5, -12, 0, 32)
	captionLabel.TextXAlignment = Enum.TextXAlignment.Left

	local value = newLabel(panel, "Value", Theme.fonts.title, 32, colors.text)
	value.AnchorPoint = Vector2.new(1, 0)
	value.Position = UDim2.new(1, -12, 0, 0)
	value.Size = UDim2.new(0.5, 0, 0, 38)
	value.TextXAlignment = Enum.TextXAlignment.Right

	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -8)
	bar.Size = UDim2.new(1, -24, 0, BAR_HEIGHT)
	bar.BackgroundColor3 = colors.row
	bar.BorderSizePixel = 0
	bar.Parent = panel
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = barColor
	fill.BorderSizePixel = 0
	fill.Parent = bar
	return value, fill
end

local function buildTop(gui: ScreenGui)
	healthLabel, healthFill = newSidePanel(gui, "LighthousePanel", true, "Vuurtoren", colors.healthFull)
	enemiesLabel, enemiesFill = newSidePanel(gui, "EnemiesPanel", false, "vijanden over", colors.kill)

	-- The wave diamond: a rotated square with the number on top.
	local diamond = Instance.new("Frame")
	diamond.Name = "WaveDiamond"
	diamond.AnchorPoint = Vector2.new(0.5, 0)
	diamond.Position = UDim2.new(0.5, 0, 0, TOP + 8)
	diamond.Size = UDim2.fromOffset(DIAMOND_SIZE, DIAMOND_SIZE)
	diamond.Rotation = 45
	diamond.BackgroundColor3 = colors.wave
	diamond.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Color = colors.gold
	stroke.Thickness = 3
	stroke.Parent = diamond

	local waveCaption = newLabel(gui, "WaveCaption", Theme.fonts.title, 16, colors.buttonText)
	waveCaption.TextStrokeTransparency = 1
	waveCaption.Text = "Wave"
	waveCaption.AnchorPoint = Vector2.new(0.5, 0)
	waveCaption.Position = UDim2.new(0.5, 0, 0, TOP + 22)
	waveCaption.Size = UDim2.fromOffset(80, 18)
	waveLabel = newLabel(gui, "WaveNumber", Theme.fonts.title, 44, colors.buttonText)
	waveLabel.TextStrokeTransparency = 1
	waveLabel.AnchorPoint = Vector2.new(0.5, 0)
	waveLabel.Position = UDim2.new(0.5, 0, 0, TOP + 36)
	waveLabel.Size = UDim2.fromOffset(80, 44)

	statusLabel = newLabel(gui, "Status", Theme.fonts.title, 20, colors.text)
	statusLabel.AnchorPoint = Vector2.new(0.5, 0)
	statusLabel.Position = UDim2.new(0.5, 0, 0, TOP + DIAMOND_SIZE * 1.42 + 14)
	statusLabel.Size = UDim2.fromOffset(600, 26)
end

-- The boss health bar (under the wave diamond) and the big attack text in the middle.
local function buildBoss(gui: ScreenGui)
	bossPanel = Instance.new("Frame")
	bossPanel.Name = "BossBar"
	bossPanel.AnchorPoint = Vector2.new(0.5, 0)
	bossPanel.Position = UDim2.new(0.5, 0, 0, BOSS_BAR_TOP)
	bossPanel.Size = UDim2.fromOffset(BOSS_BAR_WIDTH, BOSS_BAR_HEIGHT + 34)
	bossPanel.BackgroundColor3 = colors.panel
	bossPanel.BackgroundTransparency = 0.15
	bossPanel.Visible = false
	bossPanel.Parent = gui
	bossNameLabel = newLabel(bossPanel, "Name", Theme.fonts.title, 24, colors.text)
	bossNameLabel.Position = UDim2.fromOffset(0, 2)
	bossNameLabel.Size = UDim2.new(1, 0, 0, 26)
	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -6)
	bar.Size = UDim2.new(1, -16, 0, BOSS_BAR_HEIGHT)
	bar.BackgroundColor3 = colors.row
	bar.BorderSizePixel = 0
	bar.Parent = bossPanel
	bossFill = Instance.new("Frame")
	bossFill.Name = "Fill"
	bossFill.Size = UDim2.fromScale(1, 1)
	bossFill.BackgroundColor3 = colors.boss
	bossFill.BorderSizePixel = 0
	bossFill.Parent = bar

	alertLabel = newLabel(gui, "BossAlert", Theme.fonts.title, 34, colors.boss)
	alertLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	alertLabel.Position = UDim2.fromScale(0.5, 0.36)
	alertLabel.Size = UDim2.new(0.8, 0, 0, 44)
	alertLabel.TextStrokeTransparency = 0.2
	alertLabel.TextWrapped = true
	alertLabel.Visible = false
end

local function showAlert(text: string)
	alertToken += 1
	local token = alertToken
	alertLabel.Text = text
	alertLabel.Visible = true
	task.delay(Bosses.announceTime, function()
		if alertToken == token then
			alertLabel.Visible = false
		end
	end)
end

-- Top left: the location and difficulty being played.
local function buildLocationLabel(gui: ScreenGui)
	locationLabel = newLabel(gui, "Location", Theme.fonts.title, 22, colors.text)
	locationLabel.Position = UDim2.fromOffset(16, TOP)
	locationLabel.Size = UDim2.fromOffset(320, 28)
	locationLabel.TextXAlignment = Enum.TextXAlignment.Left
end

local function buildEndScreen(gui: ScreenGui)
	local menu = Instance.new("Frame")
	menu.Name = "MatchEnd"
	menu.AnchorPoint = Vector2.new(0.5, 0.5)
	menu.Position = UDim2.fromScale(0.5, 0.5)
	menu.Size = UDim2.fromOffset(560, 350)
	menu.BackgroundColor3 = colors.panel
	menu.BackgroundTransparency = 0.05
	menu.Parent = gui

	endTitle = newLabel(menu, "Title", Theme.fonts.title, 52, colors.gold)
	endTitle.Position = UDim2.fromOffset(0, 18)
	endTitle.Size = UDim2.new(1, 0, 0, 60)
	endText = newLabel(menu, "Text", Theme.fonts.body, 20, colors.text)
	endText.Position = UDim2.fromOffset(20, 84)
	endText.Size = UDim2.new(1, -40, 0, 56)
	endText.TextWrapped = true
	unlockText = newLabel(menu, "Unlocks", Theme.fonts.title, 24, colors.good)
	unlockText.Position = UDim2.fromOffset(20, 146)
	unlockText.Size = UDim2.new(1, -40, 0, 60)
	unlockText.TextWrapped = true
	rewardText = newLabel(menu, "Reward", Theme.fonts.title, 20, colors.gold)
	rewardText.Position = UDim2.fromOffset(20, 210)
	rewardText.Size = UDim2.new(1, -40, 0, 48)
	rewardText.TextWrapped = true

	-- Two buttons side by side. Modal frees the mouse in first person.
	local function newButton(name: string, text: string, xScale: number, remoteName: string): TextButton
		local button = Instance.new("TextButton")
		button.Name = name
		button.Modal = true
		button.AnchorPoint = Vector2.new(0.5, 1)
		button.Position = UDim2.new(xScale, 0, 1, -20)
		button.Size = UDim2.fromOffset(220, 48)
		button.BackgroundColor3 = colors.button
		button.FontFace = Theme.fonts.title
		button.TextSize = 24
		button.TextColor3 = colors.buttonText
		button.Text = text
		button.Parent = menu
		Instance.new("UICorner").Parent = button
		button.Activated:Connect(function()
			Remotes.get(remoteName):FireServer()
		end)
		return button
	end
	newButton("PlayAgain", "Opnieuw spelen", 0.27, "RestartMatch")
	newButton("ReturnToLobby", "Terug naar eiland", 0.73, "ReturnToLobby")

	UiKit.fitToScreen(menu)
	MenuStack.register(END_MENU, function(visible: boolean)
		menu.Visible = visible
	end)
end

-- Text above the wave bell.
local function buildBellLabel()
	local bellModel = workspace:WaitForChild("Map"):WaitForChild("WaveBell")
	local bell = bellModel:WaitForChild("Bell") :: BasePart
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "BellHint"
	billboard.Size = UDim2.fromOffset(240, 34)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, bell.Size.Y / 2 + 3, 0)
	billboard.AlwaysOnTop = true
	billboard.LightInfluence = 0
	billboard.MaxDistance = 250
	billboard.Adornee = bell
	billboard.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local label = newLabel(billboard, "Text", Theme.fonts.title, 22, colors.gold)
	label.Size = UDim2.fromScale(1, 1)
	bellLabel = label
end

local function refresh()
	local state = attr(Attr.MatchState, States.Waiting)
	local wave = attr(Attr.Wave, 0)
	local waveCount = attr(Attr.WaveCount, 0)
	local active = attr(Attr.ActiveWaves, 0)
	local bellReady = attr(Attr.BellReady, false)

	waveLabel.Text = tostring(math.max(wave, 1))

	local health = attr(Attr.LighthouseHealth, 0)
	local maxHealth = math.max(attr(Attr.LighthouseMaxHealth, 1), 1)
	local healthFraction = math.clamp(health / maxHealth, 0, 1)
	healthLabel.Text = `{math.ceil(healthFraction * 100)}%`
	healthFill.Size = UDim2.fromScale(healthFraction, 1)
	healthFill.BackgroundColor3 = colors.healthEmpty:Lerp(colors.healthFull, healthFraction)

	local left = attr(Attr.EnemiesLeft, 0)
	local total = attr(Attr.EnemiesTotal, 0)
	enemiesLabel.Text = tostring(left)
	enemiesFill.Size = UDim2.fromScale(if total > 0 then left / total else 0, 1)

	local status = ""
	if state == States.Waiting then
		status = "Schiet op de bel om te beginnen"
	elseif state == States.Playing then
		local pauseEndsAt = attr(Attr.PauseEndsAt, 0)
		if pauseEndsAt > 0 then
			local seconds = math.max(0, math.ceil(pauseEndsAt - workspace:GetServerTimeNow()))
			status = `Wave {wave + 1} over {seconds} s · of schiet op de bel`
		elseif active > 1 then
			status = `{active} waves tegelijk`
		end
	end
	statusLabel.Text = status

	local label = bellLabel
	if label then
		local wavesLeft = wave < waveCount and (state == States.Waiting or state == States.Playing)
		label.Visible = wavesLeft
		if bellReady then
			label.Text = if state == States.Waiting then "Schiet op de bel" else "Bel: volgende wave"
			label.TextColor3 = colors.gold
		else
			label.Text = `Max. {Waves.maxActiveWaves} waves tegelijk`
			label.TextColor3 = colors.textMuted
		end
	end

	locationLabel.Text = `{attr(Attr.LocationName, "")}  ·  {attr(Attr.DifficultyName, "")}`

	local bossName = attr(Attr.BossName, "")
	bossPanel.Visible = bossName ~= "" and state ~= States.Won and state ~= States.Lost
	if bossPanel.Visible then
		local bossHealth = attr(Attr.BossHealth, 0)
		local bossMax = math.max(attr(Attr.BossMaxHealth, 1), 1)
		bossNameLabel.Text = `{bossName}  ·  {math.ceil(bossHealth)} / {math.ceil(bossMax)}`
		bossFill.Size = UDim2.fromScale(math.clamp(bossHealth / bossMax, 0, 1), 1)
	end

	local ended = state == States.Won or state == States.Lost
	if ended then
		endTitle.Text = if state == States.Won then "Gewonnen!" else "Verloren"
		endTitle.TextColor3 = if state == States.Won then colors.gold else colors.danger
		local reason = if state == States.Won then "De vuurtoren houdt stand." else "De vuurtoren is gevallen."
		endText.Text = `{reason}\nWave {wave} van {waveCount} · {attr(Attr.MatchKills, 0)} verslagen · +{attr(Attr.MatchCoins, 0)} coins`
		local unlocks = Players.LocalPlayer:GetAttribute(GameState.PlayerAttributes.MatchUnlocks)
		unlockText.Text = if state == States.Won and typeof(unlocks) == "string" then unlocks else ""
		local reward = AttachmentUtil.decodeReward(Players.LocalPlayer:GetAttribute(GameState.PlayerAttributes.MatchAttachment))
		rewardText.Text = if reward then AttachmentUtil.rewardText(reward) else ""
		rewardText.TextColor3 = if reward then AttachmentUtil.color(reward.attachment) else colors.gold
		if not MenuStack.isOpen(END_MENU) then
			MenuStack.open(END_MENU)
		end
	elseif MenuStack.isOpen(END_MENU) then
		MenuStack.close(END_MENU)
	end
end

function DefenseHudController:Start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "DefenseHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 2

	buildTop(gui)
	buildBoss(gui)
	buildLocationLabel(gui)
	buildEndScreen(gui)
	UiKit.skin(gui)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	task.spawn(buildBellLabel)

	ReplicatedStorage.AttributeChanged:Connect(refresh)
	Players.LocalPlayer:GetAttributeChangedSignal(GameState.PlayerAttributes.MatchUnlocks):Connect(refresh)
	Players.LocalPlayer:GetAttributeChangedSignal(GameState.PlayerAttributes.MatchAttachment):Connect(refresh)
	Remotes.get("BossAlert").OnClientEvent:Connect(showAlert)
	-- The pause countdown ticks every second without an attribute change.
	local lastSecond = -1
	RunService.Heartbeat:Connect(function()
		local second = math.floor(workspace:GetServerTimeNow())
		if second ~= lastSecond then
			lastSecond = second
			refresh()
		end
	end)
	refresh()
end

return DefenseHudController
