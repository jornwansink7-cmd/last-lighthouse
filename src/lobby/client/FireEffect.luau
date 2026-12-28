--!strict
-- A burning fire in a restored building (smithy, campfire plaza): sparks and a flickering light at its
-- part FireSpot, smoke at SmokeSpot. Values in Config/LobbyModels.fire.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local VoxelMaterials = require(ReplicatedStorage.Shared.Config.VoxelMaterials)

local FireEffect = {}

local function emitter(parent: Instance, rate: number, color: ColorSequence): ParticleEmitter
	local particles = Instance.new("ParticleEmitter")
	particles.Texture = VoxelMaterials.particle
	particles.Rate = rate
	particles.Color = color
	particles.EmissionDirection = Enum.NormalId.Top
	particles.Parent = parent
	return particles
end

local function lightFire(fire: BasePart, chimney: BasePart)
	local sparks = emitter(fire, LobbyModels.fire.sparksPerSecond, ColorSequence.new(Color3.fromRGB(255, 220, 120), Color3.fromRGB(255, 90, 30)))
	sparks.LightEmission = 1
	sparks.LightInfluence = 0
	sparks.Size = NumberSequence.new(0.14, 0)
	sparks.Lifetime = NumberRange.new(0.5, 1.1)
	sparks.Speed = NumberRange.new(2, 4)
	sparks.SpreadAngle = Vector2.new(25, 25)
	local smoke = emitter(chimney, LobbyModels.fire.smokePerSecond, ColorSequence.new(Color3.fromRGB(95, 98, 115)))
	smoke.Size = NumberSequence.new(0.8, 2.4)
	smoke.Transparency = NumberSequence.new(0.55, 1)
	smoke.Lifetime = NumberRange.new(3, 5)
	smoke.Speed = NumberRange.new(2, 3.5)
	smoke.SpreadAngle = Vector2.new(12, 12)
end

-- `model`: the restored building (in the workspace only once this player has restored it). Yields
-- until its parts are there.
function FireEffect.start(model: Instance)
	local fire = model:WaitForChild("FireSpot") :: BasePart
	lightFire(fire, model:WaitForChild("SmokeSpot") :: BasePart)
	local light = fire:WaitForChild("Light") :: PointLight
	local brightness = light.Brightness
	local time = 0
	RunService.RenderStepped:Connect(function(dt: number)
		if not model:IsDescendantOf(workspace) or (workspace.CurrentCamera.CFrame.Position - fire.Position).Magnitude > LobbyModels.fire.distance then
			return
		end
		time += dt
		local wave = math.noise(time * 5, 0.5) + math.noise(time * 13, 7.5) * 0.5
		light.Brightness = brightness * (1 + wave * LobbyModels.fire.flicker * 2)
	end)
end

return FireEffect
