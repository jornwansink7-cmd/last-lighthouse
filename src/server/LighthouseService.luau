--!strict
-- The rotating light beam: which enemies stand in the light, oil use, and the Light Keeper.
-- Enemies in the beam get the "InLight" attribute and walk slower; CombatService reads
-- the same attribute to give them extra damage. Clients only draw the beam from the
-- state attributes on ReplicatedStorage (see shared/GameState).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameState = require(ReplicatedStorage.Shared.GameState)
local Lenses = require(ReplicatedStorage.Shared.Config.Lenses)
local Lighthouse = require(ReplicatedStorage.Shared.Config.Lighthouse)
local LootMath = require(ReplicatedStorage.Shared.LootMath)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local CombatService = require(script.Parent.CombatService)
local DataService = require(script.Parent.DataService)
local RelicService = require(script.Parent.RelicService)

local Attr = GameState.Attributes
local EnemyAttr = GameState.EnemyAttributes
local PlayerAttr = GameState.PlayerAttributes
local Phases = GameState.Phases

local ENEMY_TAG = "Enemy"

local LighthouseService = {}

local lampPosition: Vector3
local postPosition: Vector3
local prompt: ProximityPrompt

local yaw = 0 -- degrees, 0 = towards +Z
local oil = Lighthouse.oilStart
local wantLightOn = true -- the keeper's on/off choice for this night
local lightOn = false
local keeper: Player? = nil
local keeperTarget: Vector3? = nil
local lastAimTime: { [Player]: number } = {}
local activeLens: LootMath.Item? = nil
local lensOwner: Player? = nil -- gets the kill reward for burn kills

local function setState(name: string, value: any)
	ReplicatedStorage:SetAttribute(name, value)
end

local function publish()
	setState(Attr.Oil, oil)
	setState(Attr.MaxOil, Lighthouse.oilMax)
	setState(Attr.LightOn, lightOn)
	setState(Attr.BeamYaw, yaw)
	setState(Attr.LightKeeper, if keeper then keeper.UserId else 0)
end

local function isNight(): boolean
	return ReplicatedStorage:GetAttribute(Attr.Phase) == Phases.Night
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
	if offset.Magnitude > Lighthouse.beamRange then
		return false
	end
	return math.abs(angleDelta(yaw, yawTowards(position))) <= Lighthouse.beamAngle / 2
end

-- The keeper's lens counts; without a keeper, the strongest equipped lens in the server.
local function refreshLens()
	local best: LootMath.Item? = nil
	local owner: Player? = nil
	local currentKeeper = keeper
	if currentKeeper then
		best = DataService.getEquippedLens(currentKeeper)
		owner = if best then currentKeeper else nil
	else
		for _, player in Players:GetPlayers() do
			local lens = DataService.getEquippedLens(player)
			if lens and (not best or LootMath.getStrength(lens) > LootMath.getStrength(best)) then
				best = lens
				owner = player
			end
		end
	end
	activeLens = best
	lensOwner = owner
	setState(Attr.LensType, if best then best.subtype else "")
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
	refreshLens()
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

local function updateEnemies(dt: number)
	local lens = activeLens
	local freeze = if lens and lens.subtype == "Freeze" then lens.value else 0
	local burn = if lens and lens.subtype == "Burn" then lens.value else 0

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

		local baseSpeed = model:GetAttribute(EnemyAttr.BaseWalkSpeed)
		if typeof(baseSpeed) == "number" then
			local speedMultiplier = if inLight
				then math.max(Lenses.minSpeedMultiplier, Lighthouse.lightSlowMultiplier - freeze)
				else 1
			humanoid.WalkSpeed = baseSpeed * speedMultiplier
		end

		if inLight and burn > 0 then
			CombatService.damageEnemy(model, burn * dt, lensOwner)
		end
	end
end

local function step(dt: number)
	local currentKeeper = keeper
	if currentKeeper and not isKeeperStillValid(currentKeeper) then
		setKeeper(nil)
	end

	-- Oil and on/off
	lightOn = isNight() and wantLightOn and oil > 0
	if lightOn then
		local drain = Lighthouse.oilDrainPerSecond * (1 - RelicService.getBonus("WhaleOil"))
		oil = math.max(0, oil - drain * dt)
		if oil <= 0 then
			lightOn = false
		end
	end

	-- Rotation
	if keeper and keeperTarget then
		local delta = angleDelta(yaw, yawTowards(keeperTarget))
		local maxTurn = Lighthouse.keeperTurnSpeed * dt
		yaw += math.clamp(delta, -maxTurn, maxTurn)
	elseif not keeper then
		yaw += Lighthouse.autoRotationSpeed * dt
	end
	yaw = (yaw + 180) % 360 - 180

	updateEnemies(dt)
	publish()
end

-- New run: full oil again.
function LighthouseService.reset()
	oil = Lighthouse.oilStart
	publish()
end

function LighthouseService.addOil(amount: number)
	oil = math.clamp(oil + amount, 0, Lighthouse.oilMax)
	publish()
end

function LighthouseService:Init()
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
		if player == keeper and isNight() then
			wantLightOn = not wantLightOn
		end
	end)
	Remotes.get("ReleaseLight").OnServerEvent:Connect(function(player: Player)
		if player == keeper then
			setKeeper(nil)
		end
	end)
	-- Equipped lenses can change at any time (and players join or leave).
	DataService.Changed.Event:Connect(refreshLens)
	setState(Attr.LensType, "")

	Players.PlayerRemoving:Connect(function(player: Player)
		lastAimTime[player] = nil
		if player == keeper then
			setKeeper(nil)
		end
	end)

	-- Every night starts with the light switched on.
	ReplicatedStorage:GetAttributeChangedSignal(Attr.Phase):Connect(function()
		if isNight() then
			wantLightOn = true
		end
	end)

	publish()
end

function LighthouseService:Start()
	local last = os.clock()
	while true do
		task.wait(Lighthouse.updateInterval)
		local now = os.clock()
		step(now - last)
		last = now
	end
end

return LighthouseService
