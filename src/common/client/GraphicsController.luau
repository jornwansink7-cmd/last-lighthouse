--!strict
-- Chooses between full and light graphics (Config/Graphics) and applies the light ones to everything in
-- the world: no shadows, no bloom, fewer particles, no decoration on rocks or small models far away. The player's choice is
-- attribute Graphics; "Auto" measures the frames and remembers a slow device for the next place.

local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config.Graphics)
local Controls = require(ReplicatedStorage.Shared.Controls)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Graphics = require(ReplicatedStorage.Shared.Graphics)

local SLOW = "SlowDevice" -- teleport setting: stays on this device, also in the next place

local player = Players.LocalPlayer

local GraphicsController = {}

-- What it was before the light graphics changed it.
local rates: { [ParticleEmitter]: number } = {}
local shadows: { [Light]: boolean } = {}
local hidden: { [BasePart]: boolean } = {}
local small: { MeshPart } = {} -- models of the map that disappear in the distance
local slow = false
local focused = true

-- The choice is saved per kind of device: light on your phone keeps your computer beautiful.
function GraphicsController.device(): string
	return if Controls.isTv() then "Console" elseif UserInputService.TouchEnabled and not UserInputService.MouseEnabled then "Touch" else "Desktop"
end

function GraphicsController.mode(): string
	local saved = player:GetAttribute(GameState.PlayerAttributes.Graphics)
	if typeof(saved) == "string" then
		local ok, modes = pcall(HttpService.JSONDecode, HttpService, saved)
		local mode = if ok and typeof(modes) == "table" then modes[GraphicsController.device()] else nil
		if table.find(Config.modes, mode) then
			return mode
		end
	end
	return Config.defaultMode
end

local function isScenery(part: MeshPart): boolean
	local model = part.Parent
	local folder = model and model.Parent
	return folder ~= nil and Config.farFolders[folder.Name] == true and math.max(part.Size.X, part.Size.Y, part.Size.Z) < Config.farSize
end

local function lighten(instance: Instance)
	if instance:IsA("ParticleEmitter") then
		if not rates[instance] then
			rates[instance] = instance.Rate
			instance.Rate *= Config.particles
		end
	elseif instance:IsA("Light") then
		if (instance :: any).Shadows then
			shadows[instance] = true;
			(instance :: any).Shadows = false
		end
	elseif instance:IsA("BasePart") and Config.hide[instance.Name] then
		hidden[instance] = true
		instance.LocalTransparencyModifier = 1
	elseif instance:IsA("MeshPart") and isScenery(instance) then
		table.insert(small, instance)
	end
end

local function forget(instance: Instance)
	rates[instance :: any] = nil
	shadows[instance :: any] = nil
	hidden[instance :: any] = nil
end

local function applyLighting()
	local full = not Graphics.isLight()
	if Lighting.GlobalShadows ~= full then
		Lighting.GlobalShadows = full
	end
	for _, effect in Lighting:GetChildren() do
		if effect:IsA("BloomEffect") then
			effect.Enabled = full
		end
	end
end

local function apply()
	applyLighting()
	if Graphics.isLight() then
		for _, instance in workspace:GetDescendants() do
			lighten(instance)
		end
	else
		for emitter, rate in rates do
			emitter.Rate = rate
		end
		for light in shadows do
			(light :: any).Shadows = true
		end
		for part in hidden do
			part.LocalTransparencyModifier = 0
		end
		for _, part in small do
			part.LocalTransparencyModifier = 0
		end
		table.clear(small)
		table.clear(rates)
		table.clear(shadows)
		table.clear(hidden)
	end
end

-- Hides and shows the small models, a part of them every step.
local function cull()
	local step = 0
	while true do
		task.wait(Config.farStep)
		if not Graphics.isLight() then
			continue
		end
		step = (step + 1) % Config.farChecks
		local eye = workspace.CurrentCamera.CFrame.Position
		for n = #small - step, 1, -Config.farChecks do
			local part = small[n]
			if part.Parent then
				local wanted = if (part.Position - eye).Magnitude > Config.farDistance then 1 else 0
				if part.LocalTransparencyModifier ~= wanted then
					part.LocalTransparencyModifier = wanted
				end
			else -- streamed out, or the map was replaced
				small[n] = small[#small]
				small[#small] = nil
			end
		end
	end
end

local function choose()
	local mode = GraphicsController.mode()
	Graphics.set(mode == "Light" or (mode == "Auto" and slow))
end

-- Frames per second over one window; nil when the game was not in front (then it always runs slowly).
local function measure(): number?
	local frames, start, inFront = 0, os.clock(), focused
	while os.clock() - start < Config.window do
		RunService.RenderStepped:Wait()
		frames += 1
		inFront = inFront and focused
	end
	return if inFront then frames / (os.clock() - start) else nil
end

local function watch()
	if not game:IsLoaded() then
		game.Loaded:Wait()
	end
	task.wait(Config.settle)
	local count = 0
	while true do
		if slow or GraphicsController.mode() ~= "Auto" then
			count = 0
			task.wait(Config.window)
			continue
		end
		local fps = measure()
		count = if fps and fps < Config.slowFps then count + 1 else 0
		if count >= Config.slowWindows and GraphicsController.mode() == "Auto" then
			slow = true
			pcall(TeleportService.SetTeleportSetting, TeleportService, SLOW, true)
			choose()
		end
	end
end

function GraphicsController:Start()
	local ok, was = pcall(TeleportService.GetTeleportSetting, TeleportService, SLOW)
	slow = ok and was == true
	Graphics.follow(apply)
	choose()
	local last = GraphicsController.mode()
	player:GetAttributeChangedSignal(GameState.PlayerAttributes.Graphics):Connect(function()
		local mode = GraphicsController.mode()
		if mode == "Auto" and last ~= "Auto" then -- chosen again: measure again
			slow = false
			pcall(TeleportService.SetTeleportSetting, TeleportService, SLOW, false)
		end
		last = mode
		choose()
	end)
	workspace.DescendantAdded:Connect(function(instance: Instance)
		if Graphics.isLight() then
			lighten(instance)
		end
	end)
	workspace.DescendantRemoving:Connect(forget)
	-- The server sets the mood of the place, sometimes later than this.
	Lighting:GetPropertyChangedSignal("GlobalShadows"):Connect(applyLighting)
	Lighting.ChildAdded:Connect(applyLighting)
	UserInputService.WindowFocusReleased:Connect(function()
		focused = false
	end)
	UserInputService.WindowFocused:Connect(function()
		focused = true
	end)
	task.spawn(watch)
	task.spawn(cull)
end

return GraphicsController
