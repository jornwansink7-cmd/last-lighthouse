--!strict
-- Life in the restored smithy: the ghost smith and the fire.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Chests = require(ReplicatedStorage.Shared.Config.Chests)
local FireEffect = require(script.Parent.FireEffect)
local GhostSmith = require(script.Parent.GhostSmith)
local LobbyModels = require(ReplicatedStorage.Shared.Config.LobbyModels)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)

local SmithyScene = {}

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
	local anvil = model:WaitForChild(Chests.spotPartName) :: BasePart
	FireEffect.start(model)
	task.spawn(function()
		local ok, err = (pcall :: any)(GhostSmith.load, model, LobbyModels.frame(spot))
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
		local raise, blows = ownWork(time)
		if blows > landed and not GhostSmith.isControlled() and landed > 0 then
			SoundPlayer.play("SmithIdle", { position = anvil.Position })
		end
		landed = blows
		GhostSmith.update(dt, time, raise, camera)
	end)
end

return SmithyScene
