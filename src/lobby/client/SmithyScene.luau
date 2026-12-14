--!strict
-- Life in the restored smithy: the ghost smith, the flickering fire, sparks and smoke.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Chests = require(ReplicatedStorage.Shared.Config.Chests)
local GhostSmith = require(script.Parent.GhostSmith)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)

local SmithyScene = {}

local function emitter(parent: Instance, rate: number, color: ColorSequence): ParticleEmitter
	local particles = Instance.new("ParticleEmitter")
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
	smoke.Size = NumberSequence.new(1.2, 4)
	smoke.Transparency = NumberSequence.new(0.55, 1)
	smoke.Lifetime = NumberRange.new(3, 5)
	smoke.Speed = NumberRange.new(2, 3.5)
	smoke.SpreadAngle = Vector2.new(12, 12)
end

-- The hammer at `time` of his own work, and the number of the blow that has landed last.
local function ownWork(time: number): (number, number)
	local config = LobbyModels.smith
	local series = config.idleGap + config.idleBlows * config.idleBlowTime
	local count = math.floor(time / series)
	local working = time - count * series - config.idleGap
	if working < 0 then
		return 0, count * config.idleBlows
	end
	local blow = math.floor(working / config.idleBlowTime)
	-- He only lifts the hammer halfway.
	return GhostSmith.swing(working / config.idleBlowTime - blow) * 0.5, count * config.idleBlows + blow
end

-- `model`: the restored smithy (in the workspace only once this player has restored it).
function SmithyScene.start(model: Instance)
	local spot = LobbyModels.spots[Chests.upgradeId]
	local fire = model:WaitForChild("FireSpot") :: BasePart
	local anvil = model:WaitForChild(Chests.spotPartName) :: BasePart
	lightFire(fire, model:WaitForChild("SmokeSpot") :: BasePart)
	local light = fire:FindFirstChildOfClass("PointLight")
	local brightness = if light then light.Brightness else 0
	task.spawn(function()
		local ok, err = (pcall :: any)(GhostSmith.load, model, spot.position)
		if not ok then
			warn(`[SmithyScene] no smith: {err}`)
		end
	end)

	local time, landed = 0, 0
	RunService.RenderStepped:Connect(function(dt: number)
		local camera = workspace.CurrentCamera.CFrame.Position
		if not model:IsDescendantOf(workspace) or (camera - anvil.Position).Magnitude > LobbyModels.smith.distance then
			return
		end
		time += dt
		if light then
			local wave = math.noise(time * 5, 0.5) + math.noise(time * 13, 7.5) * 0.5
			light.Brightness = brightness * (1 + wave * LobbyModels.fire.flicker * 2)
		end
		local raise, blows = ownWork(time)
		if blows > landed and not GhostSmith.isControlled() and landed > 0 then
			SoundPlayer.play("SmithIdle", { position = anvil.Position })
		end
		landed = blows
		GhostSmith.update(dt, time, raise, camera)
	end)
end

return SmithyScene
