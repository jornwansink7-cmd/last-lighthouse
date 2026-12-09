--!strict
-- Server-side shooting: validates every shot, does the raycast and deals damage.
-- The client only sends the direction it aims in; everything else is decided here.
-- Ammo is stored as attributes on the Player ("Ammo", "MagazineSize", "Reloading")
-- so the client can show it, but only this service writes them.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Combat = require(ReplicatedStorage.Shared.Config.Combat)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Lighthouse = require(ReplicatedStorage.Shared.Config.Lighthouse)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local LootMath = require(ReplicatedStorage.Shared.LootMath)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.DataService)
local CoastService = require(script.Parent.CoastService)
local DifficultyService = require(script.Parent.DifficultyService)
local RelicService = require(script.Parent.RelicService)

local ENEMY_TAG = "Enemy"

type WeaponState = {
	weaponId: string,
	stats: Weapons.WeaponConfig, -- the weapon's stats including equipped mods
	ammo: number,
	lastShotTime: number,
	reloading: boolean,
	reloadToken: number, -- bumped to cancel a running reload
}

local CombatService = {}

local states: { [Player]: WeaponState } = {}
local random = Random.new()

local function getWeapon(state: WeaponState): Weapons.WeaponConfig
	return state.stats
end

local function computeStats(player: Player, weaponId: string): Weapons.WeaponConfig
	local base = Weapons[weaponId]
	assert(base, `Unknown weapon id "{weaponId}": add it to Config/Weapons.luau`)
	return LootMath.computeWeaponStats(base, DataService.getEquippedMods(player))
end

local function publish(player: Player, state: WeaponState)
	player:SetAttribute("WeaponId", state.weaponId)
	player:SetAttribute("Ammo", state.ammo)
	player:SetAttribute("MagazineSize", getWeapon(state).magazineSize)
	player:SetAttribute("Reloading", state.reloading)
	player:SetAttribute(GameState.PlayerAttributes.FireRate, getWeapon(state).fireRate)
end

local function refill(player: Player, state: WeaponState)
	state.reloadToken += 1
	state.reloading = false
	state.ammo = getWeapon(state).magazineSize
	publish(player, state)
end

local function startReload(player: Player, state: WeaponState)
	local weapon = getWeapon(state)
	if state.reloading or state.ammo >= weapon.magazineSize then
		return
	end

	state.reloading = true
	state.reloadToken += 1
	local token = state.reloadToken
	publish(player, state)

	task.delay(weapon.reloadTime, function()
		if states[player] == state and state.reloadToken == token then
			state.reloading = false
			state.ammo = weapon.magazineSize
			publish(player, state)
		end
	end)
end

local function isValidDirection(direction: any): boolean
	if typeof(direction) ~= "Vector3" then
		return false
	end
	local magnitude = direction.Magnitude
	-- magnitude ~= magnitude catches NaN; the upper bound catches inf.
	return magnitude == magnitude and magnitude > 0.001 and magnitude < 1e6
end

-- Rotates the aim direction by a random angle of at most `spreadDegrees`.
local function applySpread(direction: Vector3, spreadDegrees: number): Vector3
	if spreadDegrees <= 0 then
		return direction
	end
	local aim = CFrame.lookAt(Vector3.zero, direction)
	local roll = CFrame.Angles(0, 0, random:NextNumber(0, 2 * math.pi))
	local tilt = CFrame.Angles(math.rad(random:NextNumber(0, spreadDegrees)), 0, 0)
	return (aim * roll * tilt).LookVector
end

-- Finds the tagged enemy model a hit part belongs to (parts can sit inside accessories).
local function findEnemy(part: Instance): Model?
	local current: Instance? = part
	while current and current ~= workspace do
		if current:IsA("Model") and CollectionService:HasTag(current, ENEMY_TAG) then
			return current
		end
		current = current.Parent
	end
	return nil
end

-- Deals damage to an enemy, with the light bonus when it stands in the beam.
-- If `attacker` lands the killing blow they earn the kill reward. Returns true on a kill.
function CombatService.damageEnemy(enemy: Model, baseDamage: number, attacker: Player?): boolean
	local humanoid = enemy:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return false
	end
	local inLight = enemy:GetAttribute(GameState.EnemyAttributes.InLight) == true
	local damage = baseDamage * (1 + RelicService.getBonus("SharkTooth"))
	if inLight then
		damage *= Lighthouse.lightDamageMultiplier + RelicService.getBonus("Prism")
	end
	humanoid:TakeDamage(damage)

	local killed = humanoid.Health <= 0
	if killed and attacker then
		local reward = Economy.killReward * DifficultyService.get().reward * CoastService.get().reward * (1 + RelicService.getBonus("PirateLoot"))
		DataService.addDoubloons(attacker, math.floor(reward + 0.5))
	end
	return killed
end

local function buildRaycastParams(): RaycastParams
	-- Shots pass through all players: no friendly fire and teammates never block a shot.
	local ignore: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	return params
end

local function onFire(player: Player, direction: any)
	local state = states[player]
	if not state or state.reloading or state.ammo <= 0 then
		return
	end
	if not isValidDirection(direction) then
		return
	end
	-- The Light Keeper steers the beam and cannot shoot.
	if player:GetAttribute(GameState.PlayerAttributes.IsLightKeeper) == true then
		return
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local head = character and character:FindFirstChild("Head")
	if not humanoid or humanoid.Health <= 0 or not head or not head:IsA("BasePart") then
		return
	end

	local weapon = getWeapon(state)
	local now = os.clock()
	if now - state.lastShotTime < (1 / weapon.fireRate) * Combat.fireRateTolerance then
		return
	end
	state.lastShotTime = now
	state.ammo -= 1
	publish(player, state)

	local origin = head.Position
	local shotDirection = applySpread((direction :: Vector3).Unit, weapon.spread)
	local result = workspace:Raycast(origin, shotDirection * weapon.range, buildRaycastParams())
	local hitPosition = if result then result.Position else origin + shotDirection * weapon.range

	if result then
		local enemy = findEnemy(result.Instance)
		local enemyHumanoid = enemy and enemy:FindFirstChildOfClass("Humanoid")
		if enemy and enemyHumanoid and enemyHumanoid.Health > 0 then
			local killed = CombatService.damageEnemy(enemy, weapon.damage, player)
			Remotes.get("HitConfirmed"):FireClient(player, killed)
		end
	end

	Remotes.get("ShotFired"):FireAllClients(player, origin, hitPosition)

	if state.ammo <= 0 then
		startReload(player, state)
	end
end

local function onPlayerAdded(player: Player)
	local state: WeaponState = {
		weaponId = Combat.starterWeaponId,
		stats = computeStats(player, Combat.starterWeaponId),
		ammo = 0,
		lastShotTime = 0,
		reloading = false,
		reloadToken = 0,
	}
	states[player] = state
	refill(player, state)

	-- A fresh character starts with a full magazine.
	player.CharacterAdded:Connect(function()
		if states[player] == state then
			refill(player, state)
		end
	end)
end

function CombatService:Init()
	Remotes.get("Fire").OnServerEvent:Connect(onFire)
	Remotes.get("Reload").OnServerEvent:Connect(function(player: Player)
		local state = states[player]
		if state then
			startReload(player, state)
		end
	end)

	-- Mods changed (or data loaded): recalculate stats; keep ammo within the new magazine.
	DataService.Changed.Event:Connect(function(player: Player)
		local state = states[player]
		if not state then
			return
		end
		state.stats = computeStats(player, state.weaponId)
		state.ammo = math.min(state.ammo, state.stats.magazineSize)
		publish(player, state)
	end)

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player: Player)
		states[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

return CombatService
