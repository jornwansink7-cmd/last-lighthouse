--!strict
-- Server-side shooting: validates every shot, does the raycast and deals damage.
-- The client only sends the direction it aims in; everything else is decided here.
-- Ammo is stored as attributes on the Player ("Ammo", "MagazineSize", "Reloading")
-- so the client can show it, but only this service writes them.
-- Weapon extras (Config/Weapons): pellets (shotgun), pierce, explosion, burning over time,
-- slowing (through EnemySpeed, together with the light beam) and spin-up (Minigun).
-- Players take their loadout into the match and switch between its slots with 1/2.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local AttachmentUtil = require(ReplicatedStorage.Shared.AttachmentUtil)
local Attachments = require(ReplicatedStorage.Shared.Config.Attachments)
local Combat = require(ReplicatedStorage.Shared.Config.Combat)
local Bosses = require(ReplicatedStorage.Shared.Config.Bosses)
local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)
local Lighthouse = require(ReplicatedStorage.Shared.Config.Lighthouse)
local GameState = require(ReplicatedStorage.Shared.GameState)
local WeaponUtil = require(ReplicatedStorage.Shared.WeaponUtil)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local EnchantUtil = require(ReplicatedStorage.Shared.EnchantUtil)
local DataService = require(script.Parent.Parent.Common.DataService)
local BlockFx = require(script.Parent.BlockFx)
local PotionService = require(script.Parent.PotionService)
local EnchantEffects = require(script.Parent.EnchantEffects)
local EnemySpeed = require(script.Parent.EnemySpeed)
local WorldSound = require(script.Parent.WorldSound)

local ENEMY_TAG = "Enemy"

type WeaponState = {
	weaponId: string,
	stats: Weapons.WeaponConfig, -- the weapon's stats including attachment bonuses
	effects: EnchantUtil.Effects, -- the enchantments on its attachments together (Config/Enchantments)
	ready: boolean, -- the player's data has loaded; before that they hold the starter weapon
	loadout: { string }, -- weapons taken into the match, by slot
	activeSlot: number,
	ammo: number,
	ammoByWeapon: { [string]: number }, -- ammo left in the other weapons, so switching never refills
	lastShotTime: number,
	reloading: boolean,
	reloadToken: number, -- bumped to cancel a running reload
	triggerHeld: boolean,
	triggerDownAt: number, -- os.clock() when the trigger was pressed (spin-up)
}

type Burn = { damagePerSecond: number, endsAt: number, attacker: Player? }

local CombatService = {}

local states: { [Player]: WeaponState } = {}
local burns: { [Model]: Burn } = {}
local random = Random.new()

local function getWeapon(state: WeaponState): Weapons.WeaponConfig
	return state.stats
end

-- The weapon's stats including the bonuses of the attachments on it.
local function computeStats(player: Player, weaponId: string): Weapons.WeaponConfig
	return AttachmentUtil.stats(DataService.getAttachments(player), weaponId)
end

local function computeEffects(player: Player, weaponId: string): EnchantUtil.Effects
	return EnchantUtil.forWeapon(DataService.getAttachments(player), weaponId)
end

local function publish(player: Player, state: WeaponState)
	player:SetAttribute(GameState.PlayerAttributes.WeaponId, state.weaponId)
	player:SetAttribute(GameState.PlayerAttributes.ActiveSlot, state.activeSlot)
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

-- Fires (enemy: Model, attacker: Player?) when an enemy dies from damage dealt here.
-- The enemy code (a later phase) listens to it to hand out coins to the whole group.
CombatService.EnemyKilled = Instance.new("BindableEvent")

-- Parts with this attribute set to true react to being shot (e.g. the wave bell): TargetShot fires
-- (part: BasePart, shooter: Player) when a bullet hits one.
CombatService.SHOOT_TARGET_ATTRIBUTE = "ShootTarget"
CombatService.TargetShot = Instance.new("BindableEvent")
-- Fires (enemy: Model, shooter: Player) when a bullet or blast hits an enemy that nothing can hurt (attribute Guarded).
CombatService.GuardedShot = Instance.new("BindableEvent")

local GUARDED = -1 -- "hits left" of a boss that nothing can hurt (DamageNumber shows "Beschermd!")
local shotNumber = 0 -- goes up with every shot, so one shot counts once on a shield
local SHIELD_HITS_ATTRIBUTE = "HitsLeft"
local SHIELD_TOTAL_ATTRIBUTE = Enemies.shieldHitsAttribute
local SHIELD_SHOT_ATTRIBUTE = "LastShot"
local SHIELD_CRACKS_NAME = "ShieldCracks"

-- The shield drops off the enemy and fades; from now on every hit does damage.
local function breakShield(enemy: Model, shield: BasePart)
	WorldSound.play("ShieldBreak", shield.Position)
	local joint = shield:FindFirstChildOfClass("Motor6D")
	if joint then
		joint:Destroy()
	end
	local cracks = enemy:FindFirstChild(SHIELD_CRACKS_NAME)
	if cracks then
		cracks:Destroy()
	end
	local fade = TweenInfo.new(Enemies.shieldBreakTime)
	for _, part in enemy:GetChildren() do -- glowing edges (ShieldGlow) hang on the shield: they fall along
		if part:IsA("BasePart") and string.match(part.Name, `^{Enemies.shieldPartName}Glow`) then
			part.Parent = shield
			TweenService:Create(part, fade, { Transparency = 1 }):Play()
		end
	end
	shield.Parent = workspace
	shield.CanQuery = false
	shield.Anchored = false
	shield.AssemblyLinearVelocity = shield.CFrame.LookVector * 8 + Vector3.new(0, 12, 0)
	shield.AssemblyAngularVelocity = shield.CFrame.RightVector * 6
	TweenService:Create(shield, fade, { Transparency = 1 }):Play()
	Debris:AddItem(shield, Enemies.shieldBreakTime)
end

-- A hit stopped by a shield: it breaks after Enemies.shieldHits shots. All pellets of one shot
-- (and a bullet plus its explosion) count once. The attacker sees how many hits are left.
local function hitShield(enemy: Model, attacker: Player?, position: Vector3)
	local shield = enemy:FindFirstChild(Enemies.shieldPartName)
	if not shield or not shield:IsA("BasePart") or shield:GetAttribute(SHIELD_SHOT_ATTRIBUTE) == shotNumber then
		return
	end
	shield:SetAttribute(SHIELD_SHOT_ATTRIBUTE, shotNumber)
	local own = shield:GetAttribute(SHIELD_TOTAL_ATTRIBUTE)
	local total = if typeof(own) == "number" then own else Enemies.shieldHits
	local before = shield:GetAttribute(SHIELD_HITS_ATTRIBUTE)
	local left = (if typeof(before) == "number" then before else total) - 1
	shield:SetAttribute(SHIELD_HITS_ATTRIBUTE, left)
	if attacker then
		Remotes.get("DamageNumber"):FireClient(attacker, position, 0, false, left)
	end
	if left <= 0 then
		breakShield(enemy, shield)
	else
		shield.Color = Enemies.shieldColor:Lerp(Enemies.shieldDamagedColor, 1 - left / total)
		-- A 3D shield has a texture instead of a colour: red cracks show up bit by bit.
		local cracks = enemy:FindFirstChild(SHIELD_CRACKS_NAME)
		if cracks and cracks:IsA("BasePart") then
			cracks.Transparency = left / total * 0.8
		end
	end
end

-- True when the enemy carries a shield (ShieldBearer) that faces `from` (within Enemies.shieldFrontAngle).
function CombatService.isShielded(enemy: Model, from: Vector3): boolean
	local root = enemy.PrimaryPart
	if not root or not enemy:FindFirstChild(Enemies.shieldPartName) then
		return false
	end
	local toSource = Vector3.new(from.X - root.Position.X, 0, from.Z - root.Position.Z)
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if toSource.Magnitude < 0.1 or look.Magnitude < 0.1 then
		return false
	end
	local angle = math.deg(math.acos(math.clamp(toSource.Unit:Dot(look.Unit), -1, 1)))
	return angle <= Enemies.shieldFrontAngle / 2
end

-- Deals damage to an enemy, with the light bonus when it stands in the beam. Returns true on a kill.
-- `from` is where an area hit (explosion) comes from: a shield facing it blocks the damage.
-- `weakPoint`: the hit landed on a boss weak point; `critical`: a critical hit (the damage number shows both).
function CombatService.damageEnemy(enemy: Model, baseDamage: number, attacker: Player?, from: Vector3?, weakPoint: boolean?, critical: boolean?): boolean
	local humanoid = enemy:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return false
	end
	if enemy:GetAttribute(GameState.EnemyAttributes.Guarded) == true then
		local root = enemy.PrimaryPart
		if attacker and root then
			Remotes.get("DamageNumber"):FireClient(attacker, root.Position + Vector3.new(0, root.Size.Y / 2 + 1, 0), 0, false, GUARDED)
		end
		return false
	end
	if from and CombatService.isShielded(enemy, from) then
		local root = enemy.PrimaryPart
		shotNumber += 1 -- an area hit from outside this module (Klifkanon, Ontploffer)
		hitShield(enemy, attacker, if root then root.Position else from)
		return false
	end
	local damage = baseDamage
	if enemy:GetAttribute(GameState.EnemyAttributes.InLight) == true then
		damage *= Lighthouse.lightDamageMultiplier
	end
	if attacker then
		damage *= PotionService.damageFactor(attacker)
	end
	humanoid:TakeDamage(damage)

	if attacker then
		local root = enemy.PrimaryPart or enemy:FindFirstChild("Head") or enemy:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			Remotes.get("DamageNumber"):FireClient(attacker, root.Position + Vector3.new(0, root.Size.Y / 2 + 1, 0), damage, weakPoint == true, nil, critical == true)
		end
	end

	local killed = humanoid.Health <= 0
	if killed then
		CombatService.EnemyKilled:Fire(enemy, attacker)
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

local function enemyRoot(enemy: Model): BasePart?
	local root = enemy:FindFirstChild("HumanoidRootPart") or enemy.PrimaryPart
	return if root and root:IsA("BasePart") then root else nil
end

local function stopBurning(enemy: Model)
	burns[enemy] = nil
	if enemy.Parent then
		enemy:SetAttribute(GameState.EnemyAttributes.Burning, false)
	end
end

-- Sets an enemy on fire; a new hit restarts the burn (the strongest damage is kept).
local function startBurning(enemy: Model, damagePerSecond: number, duration: number, attacker: Player?)
	local current = burns[enemy]
	local strongest = if current then math.max(current.damagePerSecond, damagePerSecond) else damagePerSecond
	burns[enemy] = { damagePerSecond = strongest, endsAt = os.clock() + duration, attacker = attacker }
	enemy:SetAttribute(GameState.EnemyAttributes.Burning, true)
end

-- Deals burn damage in ticks until the burn runs out or the enemy dies.
local function burnLoop()
	while true do
		task.wait(Combat.burnTickInterval)
		local now = os.clock()
		for enemy, burn in burns do
			local humanoid = enemy:FindFirstChildOfClass("Humanoid")
			if not enemy.Parent or not humanoid or humanoid.Health <= 0 or now >= burn.endsAt then
				stopBurning(enemy)
			else
				local attacker = burn.attacker
				if attacker and attacker.Parent ~= Players then
					attacker = nil
				end
				CombatService.damageEnemy(enemy, burn.damagePerSecond * Combat.burnTickInterval, attacker)
			end
		end
	end
end

-- One hit on an enemy with a weapon: damage plus the weapon's burn and slow. Returns true on a kill.
-- `from` is set for explosions (a shield facing it blocks everything, burn and slow too).
local function hitEnemy(player: Player, weapon: Weapons.WeaponConfig, enemy: Model, from: Vector3?, weakPoint: boolean?): boolean
	if from and CombatService.isShielded(enemy, from) then
		local root = enemy.PrimaryPart
		hitShield(enemy, player, if root then root.Position else from)
		return false
	end
	if enemy:GetAttribute(GameState.EnemyAttributes.Guarded) == true then
		CombatService.GuardedShot:Fire(enemy, player)
	end
	local damage = if weakPoint then weapon.damage * weapon.weakSpotMultiplier else weapon.damage
	-- Laser attachments: a chance of a critical hit (also on top of a weak point).
	local critical = weapon.critChance > 0 and random:NextNumber() < weapon.critChance
	if critical then
		damage *= Attachments.criticalMultiplier
	end
	local state = states[player]
	local effects = state and state.effects
	if effects and effects.any then
		damage *= EnchantEffects.damageFactor(effects, enemy) -- Licht
	end
	local killed = CombatService.damageEnemy(enemy, damage, player, nil, weakPoint, critical)
	if effects and effects.any then
		EnchantEffects.onHit(player, weapon, effects, enemy, damage, killed)
	end
	if killed then
		return true
	end
	if weapon.burnDamagePerSecond > 0 and weapon.burnDuration > 0 then
		startBurning(enemy, weapon.burnDamagePerSecond, weapon.burnDuration, player)
	end
	if weapon.slowMultiplier < 1 then
		EnemySpeed.applySlow(enemy, weapon.slowMultiplier, weapon.slowDuration)
	end
	return false
end

-- Hits every living enemy within the weapon's explosion radius of `center` once (Granaatwerper), and
-- always the one that was hit directly: a boss is much wider than its root.
local function explode(player: Player, weapon: Weapons.WeaponConfig, center: Vector3, direct: Model?): (boolean, boolean)
	local radius = weapon.explosionRadius
	BlockFx.blast(center, radius)

	local hit, killed = false, false
	for _, enemy in CollectionService:GetTagged(ENEMY_TAG) do
		if enemy:IsA("Model") then
			local root = enemyRoot(enemy)
			if enemy == direct or (root and (root.Position - center).Magnitude <= radius + root.Size.Magnitude / 2) then
				local enemyHumanoid = enemy:FindFirstChildOfClass("Humanoid")
				if enemyHumanoid and enemyHumanoid.Health > 0 then
					hit = true
					killed = hitEnemy(player, weapon, enemy, center) or killed
				end
			end
		end
	end
	return hit, killed
end

-- Whether a bullet that hit a boss at `position` counts for a weak point. Its body moves on the screens of
-- the players while the server only knows the pose at rest, so just past a weak point is good enough.
local function hitsWeakPoint(enemy: Model, hitPart: BasePart, position: Vector3, direction: Vector3): boolean
	if hitPart:GetAttribute(Bosses.WEAK_POINT_ATTRIBUTE) == true then
		return true
	end
	local own = enemy:GetAttribute(Bosses.WEAK_POINT_MARGIN_ATTRIBUTE)
	local margin = if typeof(own) == "number" then own else Bosses.weakPointMargin
	for _, part in enemy:GetChildren() do
		if part:IsA("BasePart") and part:GetAttribute(Bosses.WEAK_POINT_ATTRIBUTE) == true then
			local offset = part.Position - position
			local along = offset:Dot(direction)
			local aside = (offset - direction * along).Magnitude
			if math.abs(along) <= Bosses.weakPointDepth and aside <= math.min(part.Size.X, part.Size.Y) / 2 + margin then
				return true
			end
		end
	end
	return false
end

-- One bullet (or pellet): passes through up to `weapon.pierce` enemies and may explode where it stops.
-- Returns where it ended, whether it hit an enemy and whether it killed one.
local function fireBullet(player: Player, weapon: Weapons.WeaponConfig, origin: Vector3, direction: Vector3): (Vector3, boolean, boolean)
	local params = buildRaycastParams()
	local ignore = params.FilterDescendantsInstances
	local start = origin
	local remaining = weapon.range
	local hit, killed = false, false
	local enemiesHit = 0
	local endPosition = origin + direction * weapon.range
	local lastEnemy: Model? = nil

	while remaining > 0 do
		local result = workspace:Raycast(start, direction * remaining, params)
		if not result then
			break
		end
		endPosition = result.Position
		local enemy = findEnemy(result.Instance)
		local enemyHumanoid = enemy and enemy:FindFirstChildOfClass("Humanoid")
		if not (enemy and enemyHumanoid and enemyHumanoid.Health > 0) then
			if result.Instance:GetAttribute(CombatService.SHOOT_TARGET_ATTRIBUTE) == true then
				CombatService.TargetShot:Fire(result.Instance, player)
			end
			break -- a wall, rock or the ground stops the bullet
		end
		if result.Instance.Name == Enemies.shieldPartName then
			hitShield(enemy, player, result.Position) -- the ShieldBearer's shield stops the bullet
			break
		end
		hit = true
		lastEnemy = enemy
		if weapon.explosionRadius <= 0 then
			local weakPoint = enemy:GetAttribute(GameState.EnemyAttributes.Role) == "Boss"
				and hitsWeakPoint(enemy, result.Instance :: BasePart, result.Position, direction)
			killed = hitEnemy(player, weapon, enemy, nil, weakPoint) or killed
		end
		enemiesHit += 1
		if enemiesHit >= weapon.pierce or weapon.explosionRadius > 0 then
			break
		end
		-- Fly on through this enemy.
		table.insert(ignore, enemy)
		params.FilterDescendantsInstances = ignore
		remaining -= (result.Position - start).Magnitude
		start = result.Position
	end

	if weapon.explosionRadius > 0 and (hit or (endPosition - origin).Magnitude < weapon.range - 0.01) then
		local blastHit, blastKilled = explode(player, weapon, endPosition, lastEnemy)
		hit = hit or blastHit
		killed = killed or blastKilled
	end
	return endPosition, hit, killed
end

-- Where a shot starts. The server sees a moving player a moment late, so shots from its own head
-- position miss while you walk. The client's camera position is used when it is close to the head
-- (Combat.shotOriginTolerance) and nothing solid is in between; otherwise the head.
local function shotOrigin(headPosition: Vector3, from: any): Vector3
	if typeof(from) ~= "Vector3" then
		return headPosition
	end
	local offset = from - headPosition
	if not (offset.Magnitude <= Combat.shotOriginTolerance) then -- also refuses NaN
		return headPosition
	end
	if workspace:Raycast(headPosition, offset, buildRaycastParams()) then
		return headPosition
	end
	return from
end

local function onFire(player: Player, direction: any, aiming: any, from: any)
	local state = states[player]
	if not state or state.reloading or state.ammo <= 0 then
		return
	end
	if not isValidDirection(direction) then
		return
	end
	-- The Light Keeper steers the beam and cannot shoot; nor can a fallen player (Schrootexpeditie).
	if player:GetAttribute(GameState.PlayerAttributes.IsLightKeeper) == true or player:GetAttribute(GameState.PlayerAttributes.Downed) == true then
		return
	end
	local carrying = player:GetAttribute(GameState.PlayerAttributes.Carrying) -- Story: hands full
	if typeof(carrying) == "string" and carrying ~= "" then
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
	-- Spin-up (Minigun): the rate grows while the trigger stays held. A long pause restarts it,
	-- also when the client never said it let go.
	if weapon.spinUpTime > 0 then
		local slowestInterval = 1 / (weapon.fireRate * weapon.spinUpStartRate)
		if not state.triggerHeld or now - state.lastShotTime > slowestInterval + Combat.triggerReleaseGrace then
			state.triggerHeld = true
			state.triggerDownAt = now
		end
	end
	local fireRate = WeaponUtil.fireRateAt(weapon, now - state.triggerDownAt)
	if now - state.lastShotTime < (1 / fireRate) * Combat.fireRateTolerance then
		return
	end
	state.lastShotTime = now
	shotNumber += 1
	state.ammo -= 1
	publish(player, state)

	local origin = shotOrigin(head.Position, from)
	local aim = (direction :: Vector3).Unit
	local hitPositions: { Vector3 } = {}
	local anyHit, anyKill = false, false
	for _ = 1, weapon.pellets do
		local spread = if aiming == true then weapon.aimSpread else weapon.spread
		local hitPosition, hit, killed = fireBullet(player, weapon, origin, applySpread(aim, spread))
		table.insert(hitPositions, hitPosition)
		anyHit = anyHit or hit
		anyKill = anyKill or killed
	end
	if anyHit then
		Remotes.get("HitConfirmed"):FireClient(player, anyKill)
	end

	Remotes.get("ShotFired"):FireAllClients(player, origin, hitPositions, state.weaponId)

	if state.ammo <= 0 then
		startReload(player, state)
	end
end

-- Switches to another owned weapon. Ammo of the old weapon is kept for later; a reload is cancelled.
local function switchWeapon(player: Player, state: WeaponState, weaponId: string, slot: number)
	state.activeSlot = slot
	if state.weaponId == weaponId then
		publish(player, state)
		return
	end
	state.ammoByWeapon[state.weaponId] = state.ammo
	state.reloadToken += 1
	state.reloading = false
	state.triggerHeld = false
	state.weaponId = weaponId
	state.stats = computeStats(player, weaponId)
	state.effects = computeEffects(player, weaponId)
	local saved = state.ammoByWeapon[weaponId]
	state.ammo = if saved then math.min(saved, state.stats.magazineSize) else state.stats.magazineSize
	state.lastShotTime = os.clock() -- no instant shot right after switching
	publish(player, state)
	if state.ammo <= 0 then
		startReload(player, state)
	end
end

-- Switches to the weapon in a loadout slot (keys 1 and 2).
local function onSwitchWeapon(player: Player, slot: any)
	local state = states[player]
	if not state or typeof(slot) ~= "number" then
		return
	end
	local weaponId = state.loadout[slot]
	if weaponId and Weapons[weaponId] and slot ~= state.activeSlot then
		switchWeapon(player, state, weaponId, slot)
	end
end

local function onTrigger(player: Player, held: any)
	local state = states[player]
	if not state or typeof(held) ~= "boolean" then
		return
	end
	if held and not state.triggerHeld then
		state.triggerDownAt = os.clock()
	end
	state.triggerHeld = held
end

-- The loadout from the player's data, with only weapons that exist and that they own.
local function readLoadout(player: Player): { string }
	local loadout: { string } = {}
	for _, weaponId in DataService.getLoadout(player) do
		if Weapons[weaponId] and #loadout < DataService.getLoadoutSlots(player) then
			table.insert(loadout, weaponId)
		end
	end
	if #loadout == 0 then
		loadout[1] = Combat.starterWeaponId
	end
	return loadout
end

local function onPlayerAdded(player: Player)
	local loadout = readLoadout(player)
	local weaponId = loadout[1]
	local state: WeaponState = {
		weaponId = weaponId,
		stats = computeStats(player, weaponId),
		effects = computeEffects(player, weaponId),
		ready = DataService.isLoaded(player),
		loadout = loadout,
		activeSlot = 1,
		ammo = 0,
		ammoByWeapon = {},
		lastShotTime = 0,
		reloading = false,
		reloadToken = 0,
		triggerHeld = false,
		triggerDownAt = 0,
	}
	states[player] = state
	refill(player, state)

	-- A fresh character starts with a full magazine.
	player.CharacterAdded:Connect(function()
		if states[player] == state then
			table.clear(state.ammoByWeapon)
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
	Remotes.get("Trigger").OnServerEvent:Connect(onTrigger)
	Remotes.get("SwitchWeapon").OnServerEvent:Connect(onSwitchWeapon)

	-- Data loaded: start with the weapon of slot 1. Data changed: refresh the loadout. A weapon that left the loadout is swapped for
	-- slot 1; otherwise keep the weapon in hand and its ammo within the magazine.
	DataService.Changed.Event:Connect(function(player: Player)
		local state = states[player]
		if not state then
			return
		end
		state.loadout = readLoadout(player)
		if not state.ready and DataService.isLoaded(player) then
			state.ready = true
			state.activeSlot = 1
			state.weaponId = state.loadout[1]
			state.stats = computeStats(player, state.weaponId)
			state.effects = computeEffects(player, state.weaponId)
			table.clear(state.ammoByWeapon)
			refill(player, state)
			return
		end
		local slot = table.find(state.loadout, state.weaponId)
		if not slot then
			switchWeapon(player, state, state.loadout[1], 1)
			return
		end
		state.activeSlot = slot
		state.stats = computeStats(player, state.weaponId)
		state.effects = computeEffects(player, state.weaponId)
		state.ammo = math.min(state.ammo, state.stats.magazineSize)
		publish(player, state)
	end)
	task.spawn(burnLoop)
	EnchantEffects.setup(function(enemy: Model, amount: number, attacker: Player?, from: Vector3?): boolean
		return CombatService.damageEnemy(enemy, amount, attacker, from)
	end, startBurning, CombatService.EnemyKilled)

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player: Player)
		states[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

return CombatService
