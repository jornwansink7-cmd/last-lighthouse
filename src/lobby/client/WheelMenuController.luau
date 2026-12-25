--!strict
-- The menu of the lucky wheel (opens when the server sends "OpenWheel"): the wheel itself, the odds of
-- every prize, the days in a row and what you won. The server has already given the prize when the
-- wheel starts to turn; until it stands still the counters do not show it (attribute HoldMoney).
-- Walking away closes the menu.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CoinUtil = require(ReplicatedStorage.Shared.CoinUtil)
local GameState = require(ReplicatedStorage.Shared.GameState)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Relief = require(ReplicatedStorage.Shared.Relief)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiImages = require(ReplicatedStorage.Shared.Config.UiImages)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local Wheel = require(ReplicatedStorage.Shared.Config.Wheel)
local WheelUtil = require(ReplicatedStorage.Shared.WheelUtil)

local PlayerAttr = GameState.PlayerAttributes
local colors = Theme.post.colors
local sprites = UiImages.sprites

local MENU_NAME = "LuckyWheel"
local EDGE = 24 -- pixels kept free on the paper
-- The wheel, in pixels
local MIDDLE = Vector2.new(234, 326)
local HANDLE = 220 -- from the middle to the end of the handles
local HANDLE_SIZE = Vector2.new(28, 44)
local STUD_AT = 176 -- brass studs on the rim
local WHEEL_SIZE = Vector2.new(400, 408) -- the picture, its middle at 200, 200
local POINTER_TOP = 208 -- above the middle of the wheel
local FACE = 164 -- the painted parts
local HUB = 42
local LABEL_AT = 118
local RAYS = 12 -- strips that together make one painted part
-- Right of it
local COLUMN = 484
local ROW = 30
local ODDS_TOP = 128
local STREAK_TOP = 384
local BOX_GAP = 7
local RESULT_TOP = 522
local ANSWER_TIME = 3 -- seconds: no answer from the server, then you may try again

local player = Players.LocalPlayer

type Spin = { startedAt: number, from: number, to: number, result: WheelUtil.Result, passed: number }

local WheelMenuController = {}

local random = Random.new()
local gui: ScreenGui
local menu: Frame
local disc: Frame
local studs: Frame -- turns with the disc, above the rim
local pointer: ImageLabel
local button: TextButton
local rows: { Frame } = {}
local writers: { (factor: number) -> () } = {} -- write the prizes; the coins grow with your progress
local boxes: { { frame: Frame, label: TextLabel } } = {}
local streakText: TextLabel
local resultCard: Frame
local resultText: TextLabel
local stamp: TextLabel? = nil
local angle = 0 -- degrees, more = clockwise
local spin: Spin? = nil
local askedAt = -math.huge -- the server has not answered yet

local function round(target: GuiObject, radius: UDim?)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius or UDim.new(1, 0)
	corner.Parent = target
end

local function circle(parent: Instance, name: string, radius: number, color: Color3, layer: number): Frame
	local frame = UiKit.frame(parent, name, color, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(radius * 2, radius * 2))
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.ZIndex = layer
	round(frame)
	return frame
end

-- A strip from `inner` to `outer` pixels out of the middle, `degrees` clockwise from the top.
local function ray(name: string, degrees: number, inner: number, outer: number, width: number, color: Color3, layer: number)
	local radians, middle = math.rad(degrees), (inner + outer) / 2
	local position = UDim2.new(0.5, math.sin(radians) * middle, 0.5, -math.cos(radians) * middle)
	local strip = UiKit.frame(disc, name, color, position, UDim2.fromOffset(width, outer - inner))
	strip.AnchorPoint = Vector2.new(0.5, 0.5)
	strip.Rotation = degrees
	strip.ZIndex = layer
end

-- A picture `distance` pixels out of the middle, that turns along.
local function turning(parent: Frame, name: string, sprite: UiImages.Sprite, degrees: number, distance: number, size: Vector2)
	local radians = math.rad(degrees)
	local image = Relief.icon(parent, name, sprite, UDim2.new(0.5, math.sin(radians) * distance, 0.5, -math.cos(radians) * distance), UDim2.fromOffset(size.X, size.Y))
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Rotation = degrees
end

local function showAngle()
	disc.Rotation = angle % 360
	studs.Rotation = disc.Rotation
end

local function buildWheel(paper: Frame)
	disc = UiKit.frame(paper, "Wheel", colors.wood, UDim2.fromOffset(MIDDLE.X, MIDDLE.Y), UDim2.fromOffset(HANDLE * 2, HANDLE * 2))
	disc.AnchorPoint = Vector2.new(0.5, 0.5)
	disc.BackgroundTransparency = 1
	studs = disc:Clone()
	studs.Name = "Studs"
	studs.ZIndex = 3
	studs.Parent = paper
	local part = 360 / #Wheel.prizes
	for n = 1, #Wheel.prizes do
		turning(disc, "Handle", sprites.wheelHandle, (n - 0.5) * part, HANDLE - HANDLE_SIZE.Y / 2, HANDLE_SIZE)
		turning(studs, "Stud", sprites.stud, (n - 0.5) * part, STUD_AT, Vector2.new(13, 14))
	end
	circle(disc, "Back", FACE, colors.brassDark, 3)
	local width = 2 * math.pi * FACE / (#Wheel.prizes * RAYS) + 1.5
	for n, prize in Wheel.prizes do
		local middle = (n - 1) * part
		for strip = 1, RAYS do
			ray("Paint", middle + ((strip - 0.5) / RAYS - 0.5) * part, HUB - 6, FACE, width, prize.color, 4)
		end
		local radians = math.rad(middle)
		local holder = UiKit.frame(disc, prize.id, prize.color, UDim2.new(0.5, math.sin(radians) * LABEL_AT, 0.5, -math.cos(radians) * LABEL_AT), UDim2.fromOffset(100, 48))
		holder.AnchorPoint = Vector2.new(0.5, 0.5)
		holder.BackgroundTransparency = 1
		holder.Rotation = middle
		holder.ZIndex = 6
		local ink = if prize.light then colors.ink else colors.cream
		for line = 1, 2 do
			local label = PostKit.text(holder, "Line", "", 15, ink, line == 1)
			table.insert(writers, function(factor: number)
				local text = WheelUtil.short(prize, factor)[line]
				if label.Text ~= text then -- a new TextSize undoes the bigger letters of a small screen
					label.TextSize = if line == 2 then 15 elseif #text > 5 then 18 else 24
					label.Text = text
				end
			end)
			label.TextXAlignment = Enum.TextXAlignment.Center
			label.Position = UDim2.fromOffset(0, if line == 1 then 0 else 28)
			label.Size = UDim2.new(1, 0, 0, if line == 1 then 28 else 18)
		end
	end
	for n = 1, #Wheel.prizes do -- lines between the parts
		ray("Line", (n - 0.5) * part, HUB - 6, FACE, 4, colors.brassDark, 5)
	end
	-- Rim, glass and hub do not turn, so the light always comes from above.
	local still = Relief.icon(paper, "Rim", sprites.wheel, UDim2.fromOffset(MIDDLE.X - 200, MIDDLE.Y - 200), UDim2.fromOffset(WHEEL_SIZE.X, WHEEL_SIZE.Y))
	still.ZIndex = 2

	pointer = Relief.icon(paper, "Pointer", sprites.wheelPointer, UDim2.fromOffset(MIDDLE.X, MIDDLE.Y - POINTER_TOP), UDim2.fromOffset(52, 66))
	pointer.AnchorPoint = Vector2.new(0.5, 0)
	pointer.ZIndex = 10
end

local function buildOdds(paper: Frame)
	local width = UDim2.new(1, -COLUMN - EDGE, 0, ROW)
	local title = PostKit.text(paper, "OddsTitle", "Wat je kunt winnen", 22, colors.ink, true)
	title.Position = UDim2.fromOffset(COLUMN, ODDS_TOP - 34)
	title.Size = width
	for n, prize in Wheel.prizes do
		local row = UiKit.frame(paper, `Odds{prize.id}`, colors.card, UDim2.fromOffset(COLUMN, ODDS_TOP + (n - 1) * ROW), width)
		row.BackgroundTransparency = 1
		round(row, UDim.new(0, Theme.post.corner))
		PostKit.gem(row, UDim2.new(0, 16, 0.5, 1), 24, prize.color)
		local text = PostKit.text(row, "Text", "", 18, colors.ink)
		table.insert(writers, function(factor: number)
			text.Text = WheelUtil.text(prize, factor)
		end)
		text.Position = UDim2.fromOffset(34, 0)
		text.Size = UDim2.new(1, -110, 1, 0)
		local percent = PostKit.text(row, "Percent", `{prize.percent}%`, 19, colors.ink, true)
		percent.TextXAlignment = Enum.TextXAlignment.Right
		percent.Position = UDim2.new(1, -76, 0, 0)
		percent.Size = UDim2.new(0, 68, 1, 0)
		table.insert(rows, row)
	end
end

local function buildStreak(paper: Frame, paperWidth: number)
	local title = PostKit.text(paper, "StreakTitle", "Dagen op rij", 22, colors.ink, true)
	title.Position = UDim2.fromOffset(COLUMN, STREAK_TOP)
	title.Size = UDim2.new(1, -COLUMN - EDGE, 0, 28)
	local width = (paperWidth - COLUMN - EDGE - (Wheel.streakDays - 1) * BOX_GAP) / Wheel.streakDays
	for n = 1, Wheel.streakDays do
		local frame = PostKit.tile(paper, `Day{n}`, UDim2.fromOffset(COLUMN + (n - 1) * (width + BOX_GAP), STREAK_TOP + 32), UDim2.fromOffset(width, 46))
		local label = PostKit.text(frame, "Text", if n == Wheel.streakDays then `+{Wheel.streakSpins}` else tostring(n), 24, colors.ink, true)
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.Position = UDim2.fromOffset(0, 2)
		label.Size = UDim2.fromScale(1, 1)
		table.insert(boxes, { frame = frame, label = label })
	end
	streakText = PostKit.paragraph(paper, "StreakText", 16, colors.inkMuted, UDim2.fromOffset(COLUMN, STREAK_TOP + 90), UDim2.new(1, -COLUMN - EDGE, 0, 44))
end

local function state(): (WheelUtil.State, number)
	return WheelUtil.decode(player:GetAttribute(PlayerAttr.Wheel)), WheelUtil.today(workspace:GetServerTimeNow())
end

local function isBusy(): boolean
	return spin ~= nil or os.clock() - askedAt < ANSWER_TIME
end

local function refresh()
	local factor = CoinUtil.factorOf(player)
	for _, write in writers do
		write(factor)
	end
	if not gui or spin then
		return -- shown once the wheel stands still
	end
	local current, today = state()
	local free = WheelUtil.isFree(current, today)
	local streak = WheelUtil.streak(current, today)
	button.Text = if isBusy() then "Het rad draait..."
		elseif free then "Gratis draaien"
		elseif current.extra > 0 then `Extra draai ({current.extra})`
		else "Morgen weer"
	PostKit.setEnabled(button, not isBusy() and WheelUtil.spins(current, today) > 0, colors.red)
	for n, box in boxes do
		local isDone, isNext = n <= streak, free and n == streak + 1
		box.frame.BackgroundColor3 = if isDone then colors.green elseif isNext then colors.note else colors.card
		box.label.TextColor3 = if isDone then colors.cream else colors.ink
	end
	local left = WheelUtil.secondsLeft(workspace:GetServerTimeNow())
	local hours, minutes = math.floor(left / 3600), math.floor(left % 3600 / 60)
	local again = if hours > 0 then `{hours} uur en {minutes} min` else `{minutes + 1} min`
	local rule = `Dag {Wheel.streakDays} op rij geeft een extra draai. Een dag gemist? Dan ga je één dag terug.`
	streakText.Text = if free then rule else `{rule} Weer gratis over {again}.`
end

local function clearResult()
	resultCard.Visible = false
	if stamp then
		stamp:Destroy()
		stamp = nil
	end
	for _, row in rows do
		row.BackgroundTransparency = 1
	end
end

-- The wheel stands still: show the prize and let the counters go.
local function land(result: WheelUtil.Result)
	spin = nil
	pointer.Rotation = 0
	player:SetAttribute(PlayerAttr.HoldMoney, nil)
	local index = WheelUtil.indexOf(result.prizeId)
	local row = if index then rows[index] else nil
	if row then
		row.BackgroundTransparency = 0
		row.BackgroundColor3 = colors.note
	end
	resultText.Text = if result.streakBonus then `{result.text}\n{Wheel.streakDays} dagen op rij: je mag nog een keer!` else result.text
	resultCard.Visible = true
	local isJackpot = result.prizeId == "Jackpot"
	stamp = PostKit.stamp(resultCard, if isJackpot then "JACKPOT" else "GEWONNEN", UDim2.new(1, -86, 0.5, 0), UDim2.fromOffset(142, 42), true)
	if MenuStack.isOpen(MENU_NAME) then
		SoundPlayer.play(if isJackpot or result.streakBonus then "WheelJackpot" else "WheelPrize")
	end
	refresh()
end

local function onResult(result: WheelUtil.Result)
	askedAt = -math.huge
	local jitter = random:NextNumber(-Wheel.jitter, Wheel.jitter)
	angle %= 360
	spin = { startedAt = os.clock(), from = angle, to = WheelUtil.stopAngle(result.prizeId, angle, jitter), result = result, passed = 0 }
	if not MenuStack.isOpen(MENU_NAME) then
		land(result) -- walked away in the meantime
	end
end

local function turn()
	local current = spin
	if not current then
		return
	end
	local fraction = (os.clock() - current.startedAt) / Wheel.spinTime
	angle = current.from + (current.to - current.from) * WheelUtil.ease(fraction)
	showAngle()
	-- A click every time a line between two prizes passes the pointer, which bends along.
	local part = 360 / #Wheel.prizes
	local passed = math.floor((angle + part / 2) / part)
	if passed ~= current.passed then
		current.passed = passed
		SoundPlayer.play("WheelTick")
	end
	local since = (angle + part / 2) % part / part
	pointer.Rotation = 16 * math.max(0, 1 - since * 4)
	if fraction >= 1 then
		land(current.result)
	end
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "WheelMenu"
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Enabled = false

	local board, paper = PostKit.clipboard(gui, Wheel.menuSize, "Geluksrad")
	menu = board
	local hint = PostKit.text(paper, "Hint", "Elke dag één keer gratis.", 17, colors.inkMuted)
	hint.Position = UDim2.fromOffset(EDGE, 56)
	hint.Size = UDim2.new(0, 400, 0, 24)
	buildWheel(paper)
	buildOdds(paper)
	buildStreak(paper, Wheel.menuSize.X - 36)

	button = PostKit.button(paper, "Spin", "", UDim2.fromOffset(MIDDLE.X, MIDDLE.Y + HANDLE + 20), UDim2.fromOffset(280, 52), colors.red)
	button.AnchorPoint = Vector2.new(0.5, 0)
	button.TextSize = 23
	button.Activated:Connect(function()
		local current, today = state()
		if isBusy() or WheelUtil.spins(current, today) < 1 then
			return
		end
		askedAt = os.clock()
		clearResult()
		refresh()
		player:SetAttribute(PlayerAttr.HoldMoney, true)
		Remotes.get("SpinWheel"):FireServer()
		task.delay(ANSWER_TIME, function()
			if not spin then -- refused, or finished already
				player:SetAttribute(PlayerAttr.HoldMoney, nil)
				refresh()
			end
		end)
	end)

	resultCard = PostKit.tile(paper, "Result", UDim2.fromOffset(COLUMN, RESULT_TOP), UDim2.new(1, -COLUMN - EDGE, 0, 80))
	resultText = PostKit.text(resultCard, "Text", "", 20, colors.ink)
	resultText.TextWrapped = true
	resultText.Position = UDim2.fromOffset(16, 0)
	resultText.Size = UDim2.new(1, -190, 1, 0)
	clearResult()

	PostKit.closeButton(board, function()
		MenuStack.close(MENU_NAME)
	end)
	gui.Parent = player:WaitForChild("PlayerGui")

	MenuStack.register(MENU_NAME, function(visible: boolean)
		gui.Enabled = visible
		if visible then
			clearResult()
			refresh()
			UiKit.popIn(menu)
		elseif spin then
			angle = spin.to
			showAngle()
			land(spin.result) -- the prize is yours, also without watching
		end
	end)
end

function WheelMenuController:Start()
	build()
	player:GetAttributeChangedSignal(PlayerAttr.Wheel):Connect(refresh)
	Remotes.get("OpenWheel").OnClientEvent:Connect(function()
		MenuStack.open(MENU_NAME)
	end)
	Remotes.get("WheelResult").OnClientEvent:Connect(onResult)
	RunService.RenderStepped:Connect(turn)
	RunService.Heartbeat:Connect(function()
		if not MenuStack.isOpen(MENU_NAME) then
			return
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local offset = root.Position - LobbyModels.luckyWheel.position
			if Vector3.new(offset.X, 0, offset.Z).Magnitude > Wheel.menuDistance then
				MenuStack.close(MENU_NAME)
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(15)
			if MenuStack.isOpen(MENU_NAME) then
				refresh()
			end
		end
	end)
end

return WheelMenuController
