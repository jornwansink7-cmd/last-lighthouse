--!strict
-- The rotating light beam: which enemies stand in the light, and the Light Keeper.
-- The beam always works; the lobby upgrades LighthouseLamp and Lighthouse give it more range
-- (and Lighthouse a wider cone).
-- Enemies in the beam get the "InLight" attribute and walk slower; CombatService reads the same
-- attribute to give them extra damage. Clients draw the beam from the attributes on ReplicatedStorage.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Lighthouse = require(ReplicatedStorage.Shared.Config.Lighthouse)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.Common.DataService)
local EnemySpeed = require(script.Parent.Match.EnemySpeed)

local Attr = GameState.Attributes
local EnemyAttr = GameState.EnemyAttributes
local PlayerAttr = GameState.PlayerAttributes

local ENEMY_TAG = "Enemy"

local LighthouseService = {}

local lampPosition: Vector3
local postPosition: Vector3
local prompt: ProximityPrompt

local yaw = 0 -- degrees, 0 = towards +Z
local beamRange = Lighthouse.beamRange
local beamAngle = Lighthouse.beamAngle
local wantLightOn = true -- the keeper's on/off choice
local lightOn = false
local knockedOutUntil = 0 -- os.clock(): a Climber put the light out until then
local keeper: Player? = nil
local keeperTarget: Vector3? = nil
local lastAimTime: { [Player]: number } = {}

local function setState(name: string, value: any)
	ReplicatedStorage:SetAttribute(name, value)
end

local function publish()
	setState(Attr.LightOn, lightOn)
	setState(Attr.BeamRange, beamRange)
	setState(Attr.BeamAngle, beamAngle)
	setState(Attr.BeamYaw, yaw)
	setState(Attr.LightKeeper, if keeper then keeper.UserId else 0)
end

-- Signed difference b - a in degrees, wrapped to [-180, 180).
local function angleDelta(a: number, b: number): number
	return (b - a + 180) % 360 - 180
end

local function yawTowards(position: Vector3): number
	return math.deg(math.atan2(position.X - lampPosition.X, position.Z - lampPosition.Z))
end

local function isInBeam(position: Vector3): boolean
	local offset = Vector2.new(position.X - lampPosition.X, position.Z - lampPosition.Z)
	if offset.Magnitude > beamRange then
		return false
	end
	return math.abs(angleDelta(yaw, yawTowards(position))) <= beamAngle / 2
end

-- The best lamp upgrade among the players in the server counts (the group shares one lighthouse).
local function refreshUpgrades()
	local anyLamp, anyRestored = false, false
	for _, player in Players:GetPlayers() do
		anyLamp = anyLamp or DataService.hasUpgrade(player, Lighthouse.lampUpgradeId)
		anyRestored = anyRestored or DataService.hasUpgrade(player, Lighthouse.restoredUpgradeId)
	end
	local rangeBonus = if anyRestored
		then Lighthouse.restoredRangeBonus
		elseif anyLamp then Lighthouse.lampRangeBonus
		else 0
	beamRange = Lighthouse.beamRange * (1 + rangeBonus)
	beamAngle = Lighthouse.beamAngle + (if anyRestored then Lighthouse.restoredAngleBonus else 0)
	publish()
end

-- The beam shines in the colour the Light Keeper bought, otherwise of who joined first.
local function refreshColor()
	local color = if keeper then DataService.getBeamColor(keeper) else nil
	for _, player in Players:GetPlayers() do
		color = color or DataService.getBeamColor(player)
	end
	setState(Attr.BeamColor, color)
end

local function setKeeper(player: Player?)
	if keeper == player then
		return
	end
	if keeper then
		keeper:SetAttribute(PlayerAttr.IsLightKeeper, nil)
	end
	keeper = player
	keeperTarget = nil
	if player then
		player:SetAttribute(PlayerAttr.IsLightKeeper, true)
	end
	prompt.Enabled = player == nil
	refreshColor()
	publish()
end

local function isKeeperStillValid(player: Player): boolean
	if player.Parent ~= Players then
		return false
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return false
	end
	return (root.Position - postPosition).Magnitude <= Lighthouse.keeperMaxDistance
end

local function updateEnemies()
	for _, model in CollectionService:GetTagged(ENEMY_TAG) do
		if not model:IsA("Model") then
			continue
		end
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local root = model:FindFirstChild("HumanoidRootPart")
		if not humanoid or not root or not root:IsA("BasePart") then
			continue
		end

		local inLight = lightOn and humanoid.Health > 0 and isInBeam(root.Position)
		if (model:GetAttribute(EnemyAttr.InLight) == true) ~= inLight then
			model:SetAttribute(EnemyAttr.InLight, inLight)
		end

		EnemySpeed.refresh(model) -- combines the light with weapon slows
	end
end

local function step(dt: number)
	local currentKeeper = keeper
	if currentKeeper and not isKeeperStillValid(currentKeeper) then
		setKeeper(nil)
	end

	lightOn = wantLightOn and os.clock() >= knockedOutUntil

	-- Rotation
	if keeper and keeperTarget then
		local delta = angleDelta(yaw, yawTowards(keeperTarget))
		local maxTurn = Lighthouse.keeperTurnSpeed * dt
		yaw += math.clamp(delta, -maxTurn, maxTurn)
	elseif not keeper then
		yaw += Lighthouse.autoRotationSpeed * dt
	end
	yaw = (yaw + 180) % 360 - 180

	updateEnemies()
	publish()
end

-- Puts the light out for `duration` seconds (a Climber hit the lamp). Returns true when the
-- light was shining just before, so the caller can tell the players.
function LighthouseService.knockOut(duration: number): boolean
	local wasOn = lightOn
	knockedOutUntil = math.max(knockedOutUntil, os.clock() + duration)
	lightOn = false
	return wasOn
end

-- Waits for the map: in the real game DefenseMatchService puts it there only in Start, after the
-- first player's teleport data, so this must not run in Init (that blocked every Start).
local function setup()
	local lighthouse = workspace:WaitForChild("Map"):WaitForChild("Lighthouse")
	lampPosition = (lighthouse:WaitForChild("Lamp") :: BasePart).Position
	local post = lighthouse:WaitForChild("LightPost") :: BasePart
	postPosition = post.Position

	prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Word Lichtwachter"
	prompt.ObjectText = "Lichtpost"
	prompt.KeyboardKeyCode = Lighthouse.releaseKey
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = post
	prompt.Triggered:Connect(function(player: Player)
		if keeper == nil then
			setKeeper(player)
		end
	end)

	Remotes.get("AimLight").OnServerEvent:Connect(function(player: Player, target: any)
		if player ~= keeper or typeof(target) ~= "Vector3" then
			return
		end
		if target ~= target or target.Magnitude > 1e5 then -- NaN / absurd values
			return
		end
		local now = os.clock()
		if now - (lastAimTime[player] or 0) < Lighthouse.aimMinInterval then
			return
		end
		lastAimTime[player] = now
		keeperTarget = target
	end)
	Remotes.get("ToggleLight").OnServerEvent:Connect(function(player: Player)
		if player == keeper then
			wantLightOn = not wantLightOn
		end
	end)
	Remotes.get("ReleaseLight").OnServerEvent:Connect(function(player: Player)
		if player == keeper then
			setKeeper(nil)
		end
	end)
	-- Data loads after joining, and players join or leave.
	DataService.Changed.Event:Connect(refreshUpgrades)
	DataService.Changed.Event:Connect(refreshColor)
	Players.PlayerRemoving:Connect(function()
		task.defer(refreshUpgrades)
		task.defer(refreshColor)
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		lastAimTime[player] = nil
		if player == keeper then
			setKeeper(nil)
		end
	end)

	refreshUpgrades()
	refreshColor()
end

function LighthouseService:Start()
	setup()
	local last = os.clock()
	while true do
		task.wait(Lighthouse.updateInterval)
		local now = os.clock()
		step(now - last)
		last = now
	end
end

return LighthouseService
