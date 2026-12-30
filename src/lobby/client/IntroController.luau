--!strict
-- The opening film: the storm (IntroStorm), black, and then you wake up on the beach of your island and
-- look at the lighthouse. Plays by itself the first time a player comes to the island (attribute
-- IntroSeen, saved by the server) and again from the options menu. A click asks, a second one skips.
-- Values and texts: Config/Intro. Without its models (not imported, or too slow) there is no film.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Finds = require(ReplicatedStorage.Shared.Config.Finds)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Intro = require(ReplicatedStorage.Shared.Config.Intro)
local LobbyMeshParts = require(ReplicatedStorage.Shared.Config.LobbyMeshParts)
local MenuStack = require(ReplicatedStorage.Shared.MenuStack)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SoundMenuController = require(script.Parent.Common.SoundMenuController)
local IntroScreen = require(script.Parent.IntroScreen)
local IntroStorm = require(script.Parent.IntroStorm)
local LobbyModelBuilder = require(script.Parent.LobbyModelBuilder)

local MENU_NAME = "Intro"
local KEEP_GUIS = { [MENU_NAME] = true, LoadingScreen = true, TeleportScreen = true }
local EYE_HEIGHT = 1.5 -- studs above the root: where the camera of Roblox is in first person
local WRECK_RANGE = 70 -- studs: the wreckage goes once you are further away
local CORE_GUIS = { Enum.CoreGuiType.Chat, Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.EmotesMenu, Enum.CoreGuiType.Backpack }

local PlayerAttr = GameState.PlayerAttributes
local beach = Intro.beach
local player = Players.LocalPlayer

local IntroController = {}

local playing = false
local skipped = false
local askedUntil = 0
local screen: IntroScreen.Screen? = nil

local function hasModels(): boolean
	for _, modelId in Intro.models do
		if not LobbyMeshParts[modelId] then
			return false
		end
	end
	return true
end

local function click()
	if os.clock() < askedUntil then
		skipped = true
	elseif screen then
		askedUntil = os.clock() + Intro.skipConfirm
		screen.sure(true)
	end
end

local function rootPart(): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- Everything of the game that lies over the picture, until `show` puts it back.
local function hideInterface(): (() -> (), () -> ())
	local hidden: { ScreenGui } = {}
	local function hide()
		for _, gui in player.PlayerGui:GetChildren() do
			if gui:IsA("ScreenGui") and gui.Enabled and not KEEP_GUIS[gui.Name] then
				gui.Enabled = false
				if not table.find(hidden, gui) then
					table.insert(hidden, gui)
				end
			end
		end
	end
	local core: { Enum.CoreGuiType } = {}
	for _, kind in CORE_GUIS do
		if StarterGui:GetCoreGuiEnabled(kind) then
			table.insert(core, kind)
			StarterGui:SetCoreGuiEnabled(kind, false)
		end
	end
	local prompts = ProximityPromptService.Enabled
	ProximityPromptService.Enabled = false
	local function show()
		for _, gui in hidden do
			gui.Enabled = true
		end
		for _, kind in core do
			StarterGui:SetCoreGuiEnabled(kind, true)
		end
		ProximityPromptService.Enabled = prompts
	end
	return hide, show
end

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude

local function onGround(point: Vector3): Vector3
	local hit = workspace:Raycast(Vector3.new(point.X, 60, point.Z), Vector3.new(0, -120, 0), groundParams)
	return Vector3.new(point.X, (if hit then hit.Position.Y else 0) + point.Y, point.Z)
end

-- What washed ashore with you. Yields.
local function buildWreck(folder: Folder)
	for _, item in beach.wreck do
		local frame = CFrame.new(onGround(item.at)) * CFrame.Angles(0, math.rad(item.turn), 0) * CFrame.Angles(0, 0, math.rad(item.lean or 0))
		for name, part in LobbyModelBuilder.build(item.model, frame, Finds.texture) do
			if item.part and name ~= item.part then
				part:Destroy()
			else
				part.Parent = folder
			end
		end
	end
end

-- Runs `step(time, dt)` every frame until `length` seconds, or until the player skips.
local function run(from: number, length: number, step: (t: number, dt: number) -> ())
	local camera = workspace.CurrentCamera
	local t = from
	while t < length and not skipped do
		local dt = RunService.RenderStepped:Wait()
		t += math.min(dt, 0.1) -- a hitch does not swallow a scene
		if askedUntil > 0 and os.clock() > askedUntil then
			askedUntil = 0
			if screen then
				screen.sure(false)
			end
		end
		camera.CameraType = Enum.CameraType.Scriptable -- also after a respawn
		step(t, dt)
	end
end

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- How far the eyes are open, from the list of blinks.
local function eyesAt(t: number): number
	local before = { 0, 0 }
	for _, blink in beach.blinks do
		if t < blink[1] then
			return before[2] + (blink[2] - before[2]) * smooth((t - before[1]) / (blink[1] - before[1]))
		end
		before = blink
	end
	return before[2]
end

-- Wakes up on the beach; at the end the camera is where the game takes over.
local function wakeUp(view: IntroScreen.Screen, camera: Camera, root: BasePart, hideBody: () -> ())
	local ground = onGround(beach.at)
	local stand = root.Position + Vector3.new(0, EYE_HEIGHT, 0)
	local flat = Vector3.new(beach.look.X, root.Position.Y, beach.look.Z)
	root.CFrame = CFrame.lookAt(root.Position, flat)
	local lieLook = onGround(beach.lieLook)
	local lying = CFrame.lookAt(ground + Vector3.new(0, 0.75, 0), lieLook) * CFrame.Angles(0, 0, math.rad(68))
	local up = CFrame.lookAt(stand, lieLook + Vector3.new(0, 2, 0))
	local tower = CFrame.lookAt(stand, beach.look)
	local bought = player:GetAttribute(PlayerAttr.UpgradesBought)
	local ending = if typeof(bought) == "number" and bought > 0 then beach.laterLines else beach.newLines

	run(-beach.black, beach.length, function(t: number)
		hideBody()
		view.black(if t < 0 then 1 else 0)
		view.eyes(eyesAt(t))
		view.line(if t < ending[1].at - 0.5 then beach.lines else ending, t)
		local rising = smooth((t - beach.getUpFrom) / beach.getUpTime)
		local turning = smooth((t - beach.getUpFrom - beach.getUpTime * 0.8) / beach.turnTime)
		local frame = lying:Lerp(up, rising):Lerp(tower, turning)
		-- a heavy head while getting up
		camera.CFrame = frame * CFrame.Angles(math.rad(math.sin(rising * math.pi) * -9), 0, math.rad(math.sin(t * 1.3) * 1.5 * (1 - turning)))
		camera.FieldOfView = 70
	end)
	camera.CFrame = tower
end

local function play(again: boolean)
	if playing or MenuStack.isAnyOpen() and not again or not hasModels() then
		return
	end
	playing = true
	skipped = false
	askedUntil = 0
	local view = IntroScreen.build(MENU_NAME, click)
	screen = view
	view.eyes(1)
	view.black(1)
	view.title(0)
	MenuStack.open(MENU_NAME) -- the controls and the guide wait
	local hide, show = hideInterface()
	hide()
	local camera = workspace.CurrentCamera
	local oldFov = camera.FieldOfView
	local root = rootPart()
	local home = root and root.CFrame
	if root then
		root.Anchored = true
	end

	local wreck = Instance.new("Folder")
	wreck.Name = "IntroWreck"
	groundParams.FilterDescendantsInstances = if player.Character then { player.Character, wreck } else { wreck }

	-- Loads behind the title; a click skips that too.
	local storm: IntroStorm.Storm? = nil
	local failure: string? = nil
	local ready, given = false, false
	local started = os.clock()
	task.spawn(function()
		local ok, result = (pcall :: any)(function()
			buildWreck(wreck)
			return IntroStorm.build()
		end)
		if not ok then
			failure = tostring(result)
		elseif given then
			result.destroy() -- too late
		else
			storm = result
			ContentProvider:PreloadAsync({ workspace:FindFirstChild("IntroStorm") :: Instance }) -- otherwise things appear in pieces
		end
		ready = true
	end)
	while not skipped and not failure and os.clock() - started < Intro.loadTimeout do
		RunService.RenderStepped:Wait()
		hide()
		local shown = os.clock() - started
		view.title(shown / 0.6)
		if ready and shown > Intro.titleTime then
			break
		end
	end
	given = true
	if not storm and not skipped then
		warn(`[IntroController] no opening film: {failure or "loading took too long"}`)
	end

	local film = storm
	if film or skipped then
		ReplicatedStorage:SetAttribute(GameState.Attributes.FilmTheme, "IntroStorm")
		camera.CameraType = Enum.CameraType.Scriptable
		if film then
			run(0, Intro.stormEnd, function(t: number, dt: number)
				hide()
				local frame, fov = IntroStorm.camera(t)
				camera.CFrame = frame
				camera.FieldOfView = fov
				film.update(t, dt)
				view.title(1 - t / 0.8)
				local crash = Intro.crash
				local blow = if t >= crash.at + 0.12 and t < crash.at + crash.black + 0.12 then 1 else 0
				view.black(math.max(1 - (t - 0.4) / 1.2, blow, (t - Intro.stormEnd + Intro.fadeOut) / Intro.fadeOut))
				view.line(Intro.lines, t)
			end)
			film.destroy()
		end
		view.title(0)
		view.black(1)
		view.line({}, 0)
		ReplicatedStorage:SetAttribute(GameState.Attributes.FilmTheme, "")

		root = rootPart()
		if root then
			root.Anchored = true
			local above = onGround(beach.at)
			local humanoid = (root.Parent :: Instance):FindFirstChildOfClass("Humanoid")
			local height = if humanoid then humanoid.HipHeight + root.Size.Y / 2 else 3
			root.CFrame = CFrame.lookAt(above + Vector3.new(0, height, 0), Vector3.new(beach.look.X, above.Y + height, beach.look.Z))
			wreck.Parent = workspace
			local character = root.Parent :: Instance
			wakeUp(view, camera, root, function()
				hide()
				for _, item in character:GetDescendants() do
					if item:IsA("BasePart") then -- you look through your own eyes
						item.LocalTransparencyModifier = 1
					elseif item:IsA("Decal") then
						item.LocalTransparencyModifier = 1
					end
				end
			end)
		end
		Remotes.get("IntroDone"):FireServer()
	end

	-- Back to the game
	view.black(1)
	RunService.RenderStepped:Wait()
	if again and home and root then
		root.CFrame = home
		camera.CFrame = home + Vector3.new(0, EYE_HEIGHT, 0)
	end
	camera.FieldOfView = oldFov
	camera.CameraType = Enum.CameraType.Custom
	if root then
		root.Anchored = false
	end
	screen = nil
	MenuStack.close(MENU_NAME)
	show()
	playing = false
	local fade = 0
	while fade < 1 do
		fade += RunService.RenderStepped:Wait() / (if skipped then 0.5 else 0.25)
		view.black(if skipped or again then 1 - fade else 0)
	end
	view.destroy()

	-- The wreckage stays while you are near it.
	while wreck.Parent and not playing do
		local current = rootPart()
		if again or not current or (current.Position - beach.at).Magnitude > WRECK_RANGE then
			break
		end
		task.wait(1)
	end
	wreck:Destroy()
end

function IntroController:Start()
	MenuStack.register(MENU_NAME, function() end, { noCursor = true, accept = click, back = click })
	UserInputService.InputBegan:Connect(function(input: InputObject)
		if playing and table.find(Intro.skipKeys, input.KeyCode) then
			click()
		end
	end)
	if hasModels() then
		SoundMenuController.addAction(Intro.replayText, function()
			play(true)
		end)
	end

	while player:GetAttribute(PlayerAttr.DataLoaded) ~= true do
		player:GetAttributeChangedSignal(PlayerAttr.DataLoaded):Wait()
	end
	if player:GetAttribute(PlayerAttr.IntroSeen) == false then
		play(false)
	end
end

return IntroController
