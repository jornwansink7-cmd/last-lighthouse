--!strict
-- Defense HUD (top of the screen): a brass gauge with the wave in the middle (its hand shows how many
-- enemies of the wave are beaten), enamel plates with the lighthouse's health on the left and the
-- enemies left on the right, and a status line under them (shoot the bell, countdown to the next
-- wave). The boss bar is match/client/BossHudController. Also the label above the wave bell and the
-- end screen (match/client/MatchEndScreen). Everything is read from ReplicatedStorage attributes
-- written by the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local DefenseLevels = require(ReplicatedStorage.Shared.Config.DefenseLevels)
local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local Endless = require(ReplicatedStorage.Shared.Config.Endless)
local Waves = require(ReplicatedStorage.Shared.Config.Waves)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local GameState = require(ReplicatedStorage.Shared.GameState)
local EndlessUtil = require(ReplicatedStorage.Shared.EndlessUtil)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local MatchEndScreen = require(script.Parent.Match.MatchEndScreen)

local Attr = GameState.Attributes
local States = GameState.MatchStates
local colors = Theme.post.colors

local GAUGE_TOP = 14 -- pixels from the top
local GAUGE_SIZE = 116
local PANEL_TOP = 32
local PANEL_WIDTH = 270
local PANEL_HEIGHT = 58
local PANEL_GAP = 40 -- pixels from the screen centre to the inner edge of a plate (behind the gauge)
local TEXT_MARGIN = 34 -- the gauge covers this much of a plate
local STATUS_TOP = 138
local STOP_TOP = 178
local END_MENU = "MatchEnd"

local DefenseHudController = {}

local waveGauge: PostKit.Gauge
local healthLabel: TextLabel
local healthFill: Frame
local enemiesLabel: TextLabel
local statusLabel: TextLabel
local stopButton: TextButton -- endless, during a pause
local stopAskedAt = -math.huge -- the first press
local stopSent = false
local bellLabel: TextLabel?
local endScreen: MatchEndScreen.EndScreen
local locationLabel: TextLabel

local function attr(name: string, default: any): any
	local value = ReplicatedStorage:GetAttribute(name)
	return if value == nil then default else value
end

-- An enamel plate that comes out from behind the gauge.
local function newSidePlate(parent: Instance, name: string, onLeft: boolean, caption: string): (Frame, TextLabel)
	local plate = PostKit.plate(
		parent,
		name,
		UDim2.new(0.5, if onLeft then -PANEL_GAP else PANEL_GAP, 0, PANEL_TOP),
		UDim2.fromOffset(PANEL_WIDTH, PANEL_HEIGHT)
	)
	plate.AnchorPoint = Vector2.new(if onLeft then 1 else 0, 0)
	local left = if onLeft then 18 else TEXT_MARGIN
	local captionLabel = PostKit.text(plate, "Caption", caption, 20, colors.cream)
	captionLabel.Position = UDim2.fromOffset(left, 0)
	captionLabel.Size = UDim2.new(0.6, 0, 1, 0)
	local value = PostKit.text(plate, "Value", "", 26, colors.cream, true)
	value.AnchorPoint = Vector2.new(1, 0)
	value.Position = UDim2.new(1, if onLeft then -TEXT_MARGIN else -18, 0, 2)
	value.Size = UDim2.new(0.4, 0, 1, 0)
	value.TextXAlignment = Enum.TextXAlignment.Right
	return plate, value
end

local function buildTop(gui: ScreenGui)
	local healthPlate, healthValue = newSidePlate(gui, "LighthousePanel", true, "Vuurtoren")
	healthLabel = healthValue
	healthFill = PostKit.bar(healthPlate, UDim2.new(0, 18, 1, -15), UDim2.new(1, -18 - TEXT_MARGIN, 0, 5), colors.green)
	local _, enemiesValue = newSidePlate(gui, "EnemiesPanel", false, "Vijanden over")
	enemiesLabel = enemiesValue

	waveGauge = PostKit.gauge(gui, "WaveGauge", UDim2.new(0.5, -GAUGE_SIZE / 2, 0, GAUGE_TOP), GAUGE_SIZE, "WAVE")
	waveGauge.root.ZIndex = 2

	statusLabel = PostKit.text(gui, "Status", "", 20, colors.cream)
	statusLabel.AutomaticSize = Enum.AutomaticSize.X
	statusLabel.BackgroundColor3 = colors.enamel
	statusLabel.BackgroundTransparency = 0.1
	statusLabel.AnchorPoint = Vector2.new(0.5, 0)
	statusLabel.Position = UDim2.new(0.5, 0, 0, STATUS_TOP)
	statusLabel.Size = UDim2.fromOffset(0, 32)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, Theme.post.corner)
	corner.Parent = statusLabel
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 18)
	padding.PaddingRight = UDim.new(0, 18)
	padding.Parent = statusLabel
end

local function canStop(): boolean
	return attr(Attr.DifficultyId, "") == Difficulty.endless
		and attr(Attr.MatchState, "") == States.Playing
		and attr(Attr.PauseEndsAt, 0) > 0
end

local function refreshStop()
	stopButton.Visible = canStop()
	if not stopButton.Visible then
		stopAskedAt, stopSent = -math.huge, false
		return
	end
	stopButton.Text = if stopSent
		then "Wachten op de anderen"
		elseif os.clock() - stopAskedAt < Endless.stopConfirmTime then `Zeker weten? Nog een keer [{Endless.stopKey.Name}]`
		else `Stoppen [{Endless.stopKey.Name}]`
end

-- The first press asks, the second one within a few seconds stops.
local function pressStop()
	if not canStop() or stopSent then
		return
	end
	if os.clock() - stopAskedAt < Endless.stopConfirmTime then
		stopSent = true
		Remotes.get("StopEndless"):FireServer()
	else
		stopAskedAt = os.clock()
	end
	refreshStop()
end

local function buildStop(gui: ScreenGui)
	stopButton = PostKit.button(gui, "Stop", "", UDim2.new(0.5, 0, 0, STOP_TOP), UDim2.fromOffset(330, 40), colors.red)
	stopButton.AnchorPoint = Vector2.new(0.5, 0)
	stopButton.TextSize = 18
	stopButton.Visible = false
	stopButton.Activated:Connect(pressStop)
	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if not gameProcessed and input.KeyCode == Endless.stopKey then
			pressStop()
		end
	end)
end

-- Top left, under the Roblox buttons: the location and difficulty being played.
local function buildLocationLabel(gui: ScreenGui)
	local plate = PostKit.plate(gui, "Location", UDim2.fromOffset(24, 66), UDim2.fromOffset(0, 42))
	plate.AutomaticSize = Enum.AutomaticSize.X
	locationLabel = PostKit.text(plate, "Text", "", 18, colors.cream)
	locationLabel.AutomaticSize = Enum.AutomaticSize.X
	locationLabel.Position = UDim2.fromOffset(18, 0)
	locationLabel.Size = UDim2.new(0, 0, 1, 0)
	local padding = Instance.new("UIPadding") -- the same space right of the text
	padding.PaddingRight = UDim.new(0, 18)
	padding.Parent = locationLabel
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
	local label = PostKit.text(billboard, "Text", "", 22, colors.note)
	label.TextXAlignment = Enum.TextXAlignment.Center
	PostKit.outline(label)
	label.Size = UDim2.fromScale(1, 1)
	bellLabel = label
end

local function refresh()
	local state = attr(Attr.MatchState, States.Waiting)
	local wave = attr(Attr.Wave, 0)
	local waveCount = attr(Attr.WaveCount, 0)
	local active = attr(Attr.ActiveWaves, 0)
	local bellReady = attr(Attr.BellReady, false)

	local health = attr(Attr.LighthouseHealth, 0)
	local maxHealth = math.max(attr(Attr.LighthouseMaxHealth, 1), 1)
	local healthFraction = math.clamp(health / maxHealth, 0, 1)
	healthLabel.Text = `{math.ceil(healthFraction * 100)}%`
	UiKit.setBar(healthFill, healthFraction)
	healthFill.BackgroundColor3 = PostKit.healthColor(healthFraction)

	local left = attr(Attr.EnemiesLeft, 0)
	local total = attr(Attr.EnemiesTotal, 0)
	enemiesLabel.Text = tostring(left)
	waveGauge.value.Text = if waveCount > 0 then `{math.max(wave, 1)}/{waveCount}` else tostring(math.max(wave, 1))
	waveGauge.set(if total > 0 then 1 - left / total else 0, colors.red)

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
	-- The boss bar takes this place while a boss lives.
	statusLabel.Visible = status ~= "" and attr(Attr.BossName, "") == ""

	local label = bellLabel
	if label then
		local wavesLeft = (waveCount == 0 or wave < waveCount) and (state == States.Waiting or state == States.Playing)
		label.Visible = wavesLeft
		if bellReady then
			label.Text = if state == States.Waiting then "Schiet op de bel" else "Bel: volgende wave"
			label.TextColor3 = colors.note
		else
			label.Text = `Max. {Waves.maxActiveWaves} waves tegelijk`
			label.TextColor3 = colors.creamMuted
		end
	end

	refreshStop()
	local level = attr(Attr.DefenseLevel, 0)
	locationLabel.Text = if level > 0
		then `{attr(Attr.LocationName, "")}  ·  Level {level}  ·  {attr(Attr.DifficultyName, "")}`
		else `{attr(Attr.LocationName, "")}  ·  {attr(Attr.DifficultyName, "")}`

	if (state == States.Won or state == States.Lost) and waveCount == 0 then
		local player = Players.LocalPlayer
		local beaten = attr(Attr.WavesBeaten, 0)
		local isRecord = player:GetAttribute(GameState.PlayerAttributes.MatchRecord) == true
		local best = EndlessUtil.decodeBest(player:GetAttribute(GameState.PlayerAttributes.EndlessBest))[attr(Attr.LocationId, "")] or 0
		local reason = if attr(Attr.StoppedByPlayers, false) then "Je bent op tijd gestopt." else "De vuurtoren is gevallen."
		endScreen.update({
			won = isRecord or state == States.Won,
			title = `{beaten} {if beaten == 1 then "wave" else "waves"} verslagen`,
			text = if isRecord then `{reason} Dit is je nieuwe record!` else `{reason} Je record is {best}.`,
			stamp = if isRecord then "RECORD" else "EINDELOOS",
			stats = {
				{ value = tostring(beaten), caption = "waves" },
				{ value = tostring(attr(Attr.MatchKills, 0)), caption = "verslagen" },
				{ value = `+{UiKit.formatNumber(attr(Attr.MatchCoins, 0))}`, caption = "coins" },
			},
		})
	elseif state == States.Won or state == States.Lost then
		local won = state == States.Won
		endScreen.update({
			won = won,
			title = if won then `Level {level} gehaald!` else "Verloren",
			nextText = if won and DefenseLevels.list[level + 1] then `Level {level + 1} spelen` else nil,
			text = if won then "De vuurtoren houdt stand." else "De vuurtoren is gevallen.",
			stats = {
				{ value = `{wave} / {waveCount}`, caption = "wave" },
				{ value = tostring(attr(Attr.MatchKills, 0)), caption = "verslagen" },
				{ value = `+{UiKit.formatNumber(attr(Attr.MatchCoins, 0))}`, caption = "coins" },
			},
		})
	else
		endScreen.close()
	end
end

function DefenseHudController:Start()
	local gui = Instance.new("ScreenGui")
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Name = "DefenseHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 2

	buildTop(gui)
	buildLocationLabel(gui)
	buildStop(gui)
	endScreen = MatchEndScreen.create(END_MENU)
	UiKit.scaleHud(gui)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	task.spawn(buildBellLabel)

	ReplicatedStorage.AttributeChanged:Connect(refresh)
	Players.LocalPlayer:GetAttributeChangedSignal(GameState.PlayerAttributes.MatchUnlocks):Connect(refresh)
	Players.LocalPlayer:GetAttributeChangedSignal(GameState.PlayerAttributes.MatchAttachment):Connect(refresh)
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
