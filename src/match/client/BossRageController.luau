--!strict
-- The furious boss of level 7 on this client (attribute BossRaging, match/server/BossRage): a red flash
-- when it starts, and snow or sand blowing past the camera where the location has a storm.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config.BossRage)
local VoxelMaterials = require(ReplicatedStorage.Shared.Config.VoxelMaterials)
local GameState = require(ReplicatedStorage.Shared.GameState)

local Attr = GameState.Attributes

local BOX = Vector3.new(50, 24, 50) -- studs round the camera where flakes appear
local FLAKE_LIFE = 1.4 -- seconds

local BossRageController = {}

local flakes: Part? = nil
local connection: RBXScriptConnection? = nil

local function clear()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	if flakes then
		flakes:Destroy()
		flakes = nil
	end
end

local function blow(settings: Config.Flakes)
	clear()
	local box = Instance.new("Part")
	box.Name = "RageStorm"
	box.Size = BOX
	box.Transparency = 1
	box.Anchored = true
	box.CanCollide = false
	box.CanQuery = false
	box.CanTouch = false
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = VoxelMaterials.particle
	emitter.Color = ColorSequence.new(settings.color)
	emitter.Size = NumberSequence.new(settings.size * 0.6)
	emitter.Rate = settings.rate
	emitter.Lifetime = NumberRange.new(FLAKE_LIFE)
	emitter.Speed = NumberRange.new(0)
	emitter.Acceleration = settings.speed
	emitter.LightInfluence = 0
	emitter.Shape = Enum.ParticleEmitterShape.Box
	emitter.Parent = box
	box.Parent = workspace.CurrentCamera
	flakes = box
	connection = RunService.RenderStepped:Connect(function()
		box.CFrame = CFrame.new(workspace.CurrentCamera.CFrame.Position - settings.speed * FLAKE_LIFE * 0.3)
	end)
end

local function flash()
	local effect = Instance.new("ColorCorrectionEffect")
	effect.Name = "RageFlash"
	effect.TintColor = Config.color
	effect.Parent = Lighting
	local tween = TweenService:Create(effect, TweenInfo.new(Config.flashTime), { TintColor = Color3.new(1, 1, 1) })
	tween.Completed:Connect(function()
		effect:Destroy()
	end)
	tween:Play()
end

local function refresh()
	if ReplicatedStorage:GetAttribute(Attr.BossRaging) ~= true then
		clear()
		return
	end
	flash()
	local locationId = ReplicatedStorage:GetAttribute(Attr.LocationId)
	local danger = if typeof(locationId) == "string" then Config.byLocation[locationId] else nil
	local settings = if danger then danger.flakes else nil
	if settings then
		task.delay(Config.dangerDelay, function()
			if ReplicatedStorage:GetAttribute(Attr.BossRaging) == true then
				blow(settings)
			end
		end)
	end
end

function BossRageController:Start()
	ReplicatedStorage:GetAttributeChangedSignal(Attr.BossRaging):Connect(refresh)
end

return BossRageController
