--!strict
-- Story search on this client (Config/StorySearch, server: story/server/StoryObjectives):
--   * minigames the server opens with "SearchStart" (lock, code, fish, radio; story/client/Search),
--     answered with "SearchAnswer" ("result", token, { success, value });
--   * the metal detector while a dig step runs, the receiver in a signal step (beeps faster near a spot);
--   * marks of a marks step: only visible in your flashlight beam, then reported;
--   * the air bar under water (attribute Breath) and the carry hint (attribute Carrying, G = drop).
-- The step being played comes from attribute SearchStep ("<id>:<kind>").

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local StorySearch = require(ReplicatedStorage.Shared.Config.StorySearch)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiImages = require(ReplicatedStorage.Shared.Config.UiImages)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Controls = require(ReplicatedStorage.Shared.Controls)
local ControlsConfig = require(ReplicatedStorage.Shared.Config.Controls)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local UiKit = require(ReplicatedStorage.Shared.UiKit)
local SearchPanel = require(script.Parent.Search.SearchPanel)

local Attr = GameState.Attributes
local PlayerAttr = GameState.PlayerAttributes
local post = Theme.post.colors

local MENU_NAME = "SearchGame"
local MENU_SIZE = Vector2.new(560, 412)
local RESULT_SECONDS = 0.9 -- the result stays on screen this long
local MARK_CHECK = 0.1 -- seconds between two beam checks

local games: { [string]: SearchPanel.Game } = {
	lock = require(script.Parent.Search.LockGame) :: any,
	code = require(script.Parent.Search.CodeGame) :: any,
	fish = require(script.Parent.Search.FishGame) :: any,
	radio = require(script.Parent.Search.RadioGame) :: any,
}

local player = Players.LocalPlayer

local SearchController = {}

local menuGui: ScreenGui
local board: Frame
local content: Frame
local cleanup: (() -> ())? = nil
local activeToken: string? = nil
local hud: ScreenGui
local detectorFrame: Frame
local detectorFill: Frame
local detectorCaption: TextLabel
local breathFrame: Frame
local breathFill: Frame
local carryLabel: TextLabel
local carryPlate: Frame
local stepId, stepKind = "", ""
local nextBeep = 0
local markClock = 0
local reported: { [string]: number } = {} -- mark name -> when it was last sent to the server

local function answer(token: string, success: boolean, value: any?)
	Remotes.get("SearchAnswer"):FireServer("result", token, { success = success, value = value })
end

local function closeGame()
	if cleanup then
		cleanup()
		cleanup = nil
	end
	activeToken = nil
	for _, child in content:GetChildren() do
		child:Destroy()
	end
	MenuStack.close(MENU_NAME)
end

local function cancelGame()
	if activeToken then
		answer(activeToken, false, "cancel")
	end
	closeGame()
end

local function openGame(data: { [string]: any })
	local token = data.token
	if data.kind == "close" then -- the server ended it (step over, or solved another way)
		if token == activeToken then
			closeGame()
		end
		return
	end
	local build = games[data.kind]
	if typeof(token) ~= "string" or not build then
		return
	end
	if activeToken then
		answer(activeToken, false, "cancel")
		closeGame()
	end
	activeToken = token
	MenuStack.setPad(MENU_NAME, { back = cancelGame, noCursor = data.kind ~= "code" }) -- only the keypad is clicked
	MenuStack.open(MENU_NAME)
	UiKit.popIn(board)
	local finished = false
	cleanup = build(content, data, function(success: boolean, value: any?)
		if finished or activeToken ~= token then
			return
		end
		finished = true
		answer(token, success, value)
		task.delay(RESULT_SECONDS, function()
			if activeToken == token then
				closeGame()
			end
		end)
	end)
end

local function buildMenu()
	menuGui = Instance.new("ScreenGui")
	menuGui.Name = "SearchGame"
	menuGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	menuGui.ResetOnSpawn = false
	menuGui.DisplayOrder = 20
	menuGui.Parent = player:WaitForChild("PlayerGui")
	local paper: Frame
	board, paper = PostKit.clipboard(menuGui, MENU_SIZE, "")
	content = UiKit.frame(paper, "Content", post.paper, UDim2.new(), UDim2.fromScale(1, 1))
	content.BackgroundTransparency = 1
	PostKit.closeButton(board, cancelGame)
	MenuStack.register(MENU_NAME, function(visible: boolean)
		menuGui.Enabled = visible
		if not visible and activeToken then -- another menu took its place: the server must know, or the lock stays shut
			answer(activeToken, false, "cancel")
			closeGame()
		end
	end)
end

local function bar(name: string, caption: string, y: number, color: Color3): (Frame, Frame)
	local frame = PostKit.plate(hud, name, UDim2.new(0.5, -140, 1, y), UDim2.fromOffset(280, 60))
	local label = PostKit.text(frame, "Caption", caption, 17, post.cream)
	label.Position = UDim2.fromOffset(16, 9)
	label.Size = UDim2.new(1, -32, 0, 20)
	local fill = PostKit.bar(frame, UDim2.fromOffset(16, 34), UDim2.new(1, -32, 0, 14), color)
	frame.Visible = false
	return frame, fill
end

-- The pictures of the games, ready before the first one opens: without them you do not see the pick yet.
local function preloadPictures()
	local sprites = UiImages.sprites
	local pictures: { any } = {}
	for _, sprite in { sprites.lockPlate, sprites.pick, sprites.safeDoor, sprites.seaView, sprites.seaFront, sprites.bobber, sprites.radio, sprites.knob } do
		local image = Instance.new("ImageLabel")
		image.Image = sprite.image
		table.insert(pictures, image)
	end
	pcall(function()
		ContentProvider:PreloadAsync(pictures)
	end)
end

local function buildHud()
	hud = Instance.new("ScreenGui")
	hud.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	hud.Name = "SearchHud"
	hud.ResetOnSpawn = false
	hud.Parent = player:WaitForChild("PlayerGui")
	detectorFrame, detectorFill = bar("Detector", "Detector", -204, post.blue)
	detectorCaption = detectorFrame:FindFirstChild("Caption") :: TextLabel
	breathFrame, breathFill = bar("Breath", "Adem", -270, post.blue)
	carryLabel = PostKit.namePlate(hud, "Carry", UDim2.new(0.5, 0, 1, -140), 42, 20)
	carryPlate = carryLabel.Parent :: Frame
	carryPlate.AnchorPoint = Vector2.new(0.5, 0)
	carryPlate.Visible = false
	Controls.follow(function()
		carryPlate.Position = if Controls.isTouch() then ControlsConfig.touch.carry else UDim2.new(0.5, 0, 1, -140)
	end)
	UiKit.scaleHud(hud)
end

local function stepFolder(): Instance?
	local map = workspace:FindFirstChild("Map")
	local search = map and map:FindFirstChild("Search")
	return search and search:FindFirstChild(stepId)
end

local function rootPart(): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- The detector: beeps faster the closer the nearest hidden spot is.
local function updateDetector()
	local signal = stepKind == StorySearch.kinds.signal
	local active = signal or stepKind == StorySearch.kinds.dig
	detectorFrame.Visible = active
	if not active then
		return
	end
	detectorCaption.Text = if signal then "Ontvanger" else "Detector"
	local folder = stepFolder()
	local spots = folder and folder:FindFirstChild("Spots")
	local root = rootPart()
	local settings: { range: number, slowBeep: number, fastBeep: number } = if signal then StorySearch.signal :: any else StorySearch.dig :: any
	local nearest = math.huge
	if spots and root then
		for _, spot in spots:GetChildren() do
			if spot:IsA("BasePart") then
				nearest = math.min(nearest, (spot.Position - root.Position).Magnitude)
			end
		end
	end
	local closeness = math.clamp(1 - nearest / settings.range, 0, 1)
	detectorFill.Size = UDim2.fromScale(closeness, 1)
	if closeness > 0 and os.clock() >= nextBeep then
		SoundPlayer.play("DetectorBeep")
		nextBeep = os.clock() + settings.slowBeep + (settings.fastBeep - settings.slowBeep) * closeness
	end
end

-- Marks: shown while they are in your flashlight beam (and not behind a wall). A lit mark is sent again
-- after a while, in case the server refused it the first time.
local function updateMarks(dt: number)
	if stepKind ~= StorySearch.kinds.marks then
		return
	end
	markClock += dt
	if markClock < MARK_CHECK then
		return
	end
	markClock = 0
	local folder = stepFolder()
	local marks = folder and folder:FindFirstChild("Marks")
	local camera = workspace.CurrentCamera
	if not marks or not camera then
		return
	end
	local settings = StorySearch.marks
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character :: Instance, marks }
	local eye = camera.CFrame.Position
	local look = camera.CFrame.LookVector
	-- Before the character stands in the map the camera is somewhere else: that does not count.
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") or (root.Position - eye).Magnitude > settings.eyeDistance then
		return
	end
	for _, mark in marks:GetChildren() do
		if mark:IsA("BasePart") then
			local offset = mark.Position - eye
			local distance = offset.Magnitude
			local lit = false
			if distance < settings.range and distance > 0.1 then
				local angle = math.deg(math.acos(math.clamp(look:Dot(offset.Unit), -1, 1)))
				if angle < settings.angle then
					local hit = workspace:Raycast(eye, offset, params)
					lit = hit == nil or (hit.Position - eye).Magnitude >= distance - 1
				end
			end
			mark.Color = settings.color
			mark.Material = Enum.Material.Neon
			mark.Transparency = if lit then 0 else 1 -- only on this client
			if lit and os.clock() - (reported[mark.Name] or -math.huge) > settings.resend then
				reported[mark.Name] = os.clock()
				Remotes.get("SearchAnswer"):FireServer("mark", stepId, mark.Name)
			end
		end
	end
end

local function updateBreath()
	local air = player:GetAttribute(PlayerAttr.Breath)
	local show = typeof(air) == "number" and air < 1
	breathFrame.Visible = show
	if show then
		breathFill.Size = UDim2.fromScale(air :: number, 1)
		breathFill.BackgroundColor3 = if (air :: number) < 0.25 then post.red else post.blue
	end
end

local function dropCarried()
	local carrying = player:GetAttribute(PlayerAttr.Carrying)
	if typeof(carrying) == "string" and carrying ~= "" then
		Remotes.get("SearchAnswer"):FireServer("drop")
	end
end

local function updateCarry()
	local carrying = player:GetAttribute(PlayerAttr.Carrying)
	local show = typeof(carrying) == "string" and carrying ~= ""
	carryPlate.Visible = show
	if show then
		local key = if Controls.isPad() then Controls.button("drop") elseif not Controls.isTouch() then StorySearch.carry.dropKey.Name else "tik"
		carryLabel.Text = `Je draagt: {carrying}  ({key} = neerleggen)`
	end
end

local function onStepChanged()
	local value = ReplicatedStorage:GetAttribute(Attr.SearchStep)
	local id, kind = "", ""
	if typeof(value) == "string" then
		local matchedId, matchedKind = string.match(value, "^(.-):(.*)$")
		id, kind = matchedId or "", matchedKind or ""
	end
	if stepId ~= "" and id ~= stepId then
		SoundPlayer.play("StepDone")
	end
	stepId, stepKind = id, kind
	table.clear(reported)
end

function SearchController:Start()
	buildMenu()
	buildHud()
	task.spawn(preloadPictures)
	Remotes.get("SearchStart").OnClientEvent:Connect(function(data: any)
		if typeof(data) == "table" then
			openGame(data)
		end
	end)
	ReplicatedStorage:GetAttributeChangedSignal(Attr.SearchStep):Connect(onStepChanged)
	onStepChanged()
	player:GetAttributeChangedSignal(PlayerAttr.Breath):Connect(updateBreath)
	player:GetAttributeChangedSignal(PlayerAttr.Carrying):Connect(updateCarry)
	updateBreath()
	Controls.follow(updateCarry)
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if not processed and Controls.is(input, "drop", StorySearch.carry.dropKey) and not MenuStack.isBusy() then
			dropCarried()
		end
	end)
	-- A phone has no keys: there you tap the line itself.
	local tap = Instance.new("TextButton")
	tap.Name = "Tap"
	tap.Text = ""
	tap.BackgroundTransparency = 1
	tap.Size = UDim2.fromScale(1, 1)
	tap.Parent = carryPlate
	tap.Activated:Connect(dropCarried)
	player.CharacterAdded:Connect(function()
		if activeToken then
			answer(activeToken, false, "cancel")
			closeGame()
		end
	end)
	RunService.Heartbeat:Connect(function(dt: number)
		updateDetector()
		updateMarks(dt)
	end)
end

return SearchController
