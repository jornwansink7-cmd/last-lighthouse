--!strict
-- What the own attacks of the big bosses (Config/BossSpecials) do to you: the magnet pulls your body, you
-- float up without gravity, the mask blinds you, frost creeps over the screen while you stand still, it
-- gets dark round the soul light and a shock flashes. Reads the folders of match/server/BossSpecials (tag
-- of Config/BlockFx) and the attribute BossCold; the damage is all done by the server.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config.BlockFx)
local GameState = require(ReplicatedStorage.Shared.GameState)
local LaserPath = require(ReplicatedStorage.Shared.LaserPath)
local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)

local WALL_ROOM = 1.6 -- studs the magnet keeps you off a wall
local FALL_SPEED = -45 -- studs per second when gravity comes back
local FROST = Color3.fromRGB(190, 232, 255)
local SICK = Color3.fromRGB(110, 200, 60)
local DARK = Color3.fromRGB(5, 7, 10)
local DIM_TIME = 0.6

local player = Players.LocalPlayer

local BossSpecialController = {}

local gui: ScreenGui
local cover: Frame -- blinded, or a shock
local frostEdges: { Frame } = {}

local function body(): (BasePart?, Humanoid?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root and root:IsA("BasePart") and humanoid and humanoid.Health > 0 then
		return root, humanoid
	end
	return nil, nil
end

-- The values of an effect (match/server/BlockFx).
local function get(folder: Instance, name: string): any
	return folder:GetAttribute(name)
end

local function isMine(folder: Instance): boolean
	return get(folder, "UserId") == player.UserId
end

local personal: { [string]: (folder: Instance) -> () } = {}

function personal.Magnet(folder: Instance)
	local center: Vector3 = get(folder, "Center")
	local startAt = get(folder, "StartAt") + get(folder, "Windup")
	local range, pull = get(folder, "Radius"), get(folder, "Pull")
	local params = LaserPath.params()
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function(dt: number)
		if not folder.Parent then
			connection:Disconnect()
			return
		end
		local root = body()
		if not root or root.Anchored or workspace:GetServerTimeNow() < startAt then
			return
		end
		local offset = Vector3.new(center.X - root.Position.X, 0, center.Z - root.Position.Z)
		if offset.Magnitude > range or offset.Magnitude < 4 then
			return
		end
		local step = offset.Unit * pull * math.min(dt, 0.1)
		if not workspace:Raycast(root.Position, offset.Unit * (step.Magnitude + WALL_ROOM), params) then
			root.CFrame += step
		end
	end)
end

function personal.Float(folder: Instance)
	local root = body()
	if not isMine(folder) or not root then
		return
	end
	local attachment = Instance.new("Attachment")
	attachment.Parent = root
	local lift = Instance.new("LinearVelocity")
	lift.Attachment0 = attachment
	lift.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
	lift.LineDirection = Vector3.yAxis
	lift.LineVelocity = get(folder, "Speed")
	lift.MaxForce = math.huge
	lift.Parent = root
	root.CFrame += Vector3.new(0, 0.5, 0)
	task.delay(get(folder, "Time"), function()
		lift:Destroy()
		attachment:Destroy()
		if root.Parent then
			root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, FALL_SPEED, root.AssemblyLinearVelocity.Z)
		end
	end)
end

local function flash(color: Color3, from: number, hold: number, time: number)
	cover.BackgroundColor3 = color
	cover.BackgroundTransparency = from
	TweenService:Create(cover, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, hold), { BackgroundTransparency = 1 }):Play()
end

function personal.Blind(folder: Instance)
	if isMine(folder) then
		local time: number = get(folder, "Time")
		flash(get(folder, "Color"):Lerp(Color3.new(1, 1, 1), 0.6), 0.03, time * 0.45, time * 0.55)
	end
end

function personal.Shock(folder: Instance)
	if isMine(folder) then
		flash(get(folder, "Color"), 0.55, 0, get(folder, "Time"))
	end
end

function personal.Dim(folder: Instance)
	local effect = Instance.new("ColorCorrectionEffect")
	effect.Name = "SoulDim"
	effect.Parent = Lighting
	TweenService:Create(effect, TweenInfo.new(DIM_TIME), { Brightness = -0.07, Saturation = -0.5 }):Play()
	folder.Destroying:Connect(function()
		local tween = TweenService:Create(effect, TweenInfo.new(DIM_TIME), { Brightness = 0, Saturation = 0 })
		tween.Completed:Connect(function()
			effect:Destroy()
		end)
		tween:Play()
	end)
end

-- Pitch dark: no lamps and no sky, and you see the boss only in your own beam.
function personal.DarkEyes(folder: Instance)
	local saved = { Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient, Brightness = Lighting.Brightness, ExposureCompensation = Lighting.ExposureCompensation }
	local lamps: { Light } = {}
	local glows: { [BasePart]: Color3 } = {}
	local air = Lighting:FindFirstChildOfClass("Atmosphere")
	local airColor, airDecay = air and air.Color, air and air.Decay
	local map = workspace:FindFirstChild("Map")
	for _, item in if map then map:GetDescendants() else {} do
		if item:IsA("Light") and item.Enabled then
			item.Enabled = false
			table.insert(lamps, item)
			local glow = item.Parent
			if glow and glow:IsA("BasePart") and glow.Material == Enum.Material.Neon and not glows[glow] then
				glows[glow] = glow.Color
				glow.Color = DARK
			end
		end
	end
	if air then
		air.Color = DARK
		air.Decay = DARK
	end
	Lighting.Ambient = DARK
	Lighting.OutdoorAmbient = DARK
	Lighting.Brightness = 0
	local enemies = workspace:FindFirstChild("Enemies")
	local boss = enemies and enemies:FindFirstChild("Boss")
	local beam = math.cos(math.rad(StoryStages.flashlight.angle / 2))
	local function showBoss(visible: boolean)
		for _, part in if boss then boss:GetDescendants() else {} do
			if part:IsA("BasePart") then
				part.LocalTransparencyModifier = if visible then 0 else 1
			end
		end
	end
	local drawn = RunService.RenderStepped:Connect(function()
		if boss then
			local camera = workspace.CurrentCamera.CFrame
			local flat = Vector3.new(1, 0, 1) -- he is tall: only left and right count
			local offset = ((boss :: Model):GetPivot().Position - camera.Position) * flat
			local look = camera.LookVector * flat
			showBoss(offset.Magnitude > 0.1 and look.Magnitude > 0.1 and look.Unit:Dot(offset.Unit) >= beam)
		end
	end)
	folder.Destroying:Connect(function()
		drawn:Disconnect()
		showBoss(true)
		for name, value in saved :: any do
			(Lighting :: any)[name] = value
		end
		for _, lamp in lamps do
			lamp.Enabled = true
		end
		for glow, color in glows do
			glow.Color = color
		end
		if air and airColor and airDecay then
			air.Color = airColor
			air.Decay = airDecay
		end
	end)
end

local function showEdges(color: Color3, amount: number)
	for _, edge in frostEdges do
		edge.BackgroundColor3 = color
		TweenService:Create(edge, TweenInfo.new(0.12), { BackgroundTransparency = 1 - amount }):Play()
	end
end

-- The edges of the screen show the colour of the light, for who does not see it.
function personal.StopLight(folder: Instance)
	local function show()
		showEdges(get(folder, if get(folder, "Red") then "Color" else "GoColor"), if get(folder, "Red") then 0.45 else 0.2)
	end
	show()
	folder:GetAttributeChangedSignal("Red"):Connect(show)
	folder.Destroying:Connect(function()
		showEdges(FROST, 0)
	end)
end

local function onEffect(folder: Instance)
	local play = personal[tostring(get(folder, "Kind"))]
	if play and folder:IsDescendantOf(workspace) then
		play(folder)
	end
end

local function showCold()
	local cold = player:GetAttribute(GameState.PlayerAttributes.BossCold)
	local amount = if typeof(cold) == "number" then cold else 0
	showEdges(FROST, amount * 0.85)
end

local function showSick()
	showEdges(SICK, if player:GetAttribute(GameState.PlayerAttributes.BossSick) == true then 0.6 else 0)
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "BossSpecials"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = -1 -- under the HUD: your health stays readable
	local function area(name: string, color: Color3, position: UDim2, size: UDim2): Frame
		local frame = Instance.new("Frame")
		frame.Name = name
		frame.BorderSizePixel = 0
		frame.BackgroundColor3 = color
		frame.BackgroundTransparency = 1
		frame.Position = position
		frame.Size = size
		frame.Parent = gui
		return frame
	end
	-- Frost grows from the four sides, fading towards the middle.
	for _, side in {
		{ UDim2.new(), UDim2.fromScale(0.28, 1), 0 },
		{ UDim2.fromScale(0.72, 0), UDim2.fromScale(0.28, 1), 180 },
		{ UDim2.new(), UDim2.fromScale(1, 0.32), 90 },
		{ UDim2.fromScale(0, 0.68), UDim2.fromScale(1, 0.32), 270 },
	} :: { { any } } do
		local edge = area("Frost", FROST, side[1], side[2])
		local fade = Instance.new("UIGradient")
		fade.Rotation = side[3]
		fade.Transparency = NumberSequence.new(0, 1)
		fade.Parent = edge
		table.insert(frostEdges, edge)
	end
	cover = area("Cover", Color3.new(1, 1, 1), UDim2.new(), UDim2.fromScale(1, 1))
	gui.Parent = player:WaitForChild("PlayerGui")
end

function BossSpecialController:Start()
	build()
	CollectionService:GetInstanceAddedSignal(Config.tag):Connect(onEffect)
	for _, folder in CollectionService:GetTagged(Config.tag) do
		onEffect(folder)
	end
	player:GetAttributeChangedSignal(GameState.PlayerAttributes.BossCold):Connect(showCold)
	player:GetAttributeChangedSignal(GameState.PlayerAttributes.BossSick):Connect(showSick)
end

return BossSpecialController
