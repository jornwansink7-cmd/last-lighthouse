--!strict
-- What enchantments (Config/Enchantments) do in a fight, on the server, in every mode. CombatService
-- asks `damageFactor` before a hit (Licht) and calls `onHit` after it; kills come in through
-- CombatService.EnemyKilled. The damage itself goes through the functions given to `setup`, so shields,
-- the light bonus, damage numbers and kills work as for any other hit.
--   Vuur = burn (CombatService's burn), IJs = slow (EnemySpeed), Gif = stacks (own loop here),
--   Bliksem = jumps to enemies close by, Licht = extra damage, Bloeddorst = health per kill;
--   combos: Stoom, Verdoven, Pestvuur, Onweer, Heilig licht, Bloedzuiger.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DefenseLocations = require(ReplicatedStorage.Shared.Config.DefenseLocations)
local EnchantUtil = require(ReplicatedStorage.Shared.EnchantUtil)
local Enchantments = require(ReplicatedStorage.Shared.Config.Enchantments)
local GameState = require(ReplicatedStorage.Shared.GameState)
local StoryStages = require(ReplicatedStorage.Shared.Config.StoryStages)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local EnemySpeed = require(script.Parent.EnemySpeed)
local WorldSound = require(script.Parent.WorldSound)

type Effects = EnchantUtil.Effects
type Damage = (enemy: Model, amount: number, attacker: Player?, from: Vector3?) -> boolean
type Burn = (enemy: Model, damagePerSecond: number, duration: number, attacker: Player?) -> ()
type Poison = { stacks: number, max: number, perStack: number, endsAt: number, attacker: Player?, leech: boolean }

local ENEMY_TAG = "Enemy"
local EnemyAttr = GameState.EnemyAttributes

local EnchantEffects = {}

local dealDamage: Damage? = nil
local startBurn: Burn? = nil
local poisons: { [Model]: Poison } = {}
local lastEffects: { [Player]: { effects: Effects, weapon: Weapons.WeaponConfig } } = {}
local random = Random.new()

local function root(enemy: Model): BasePart?
	local part = enemy:FindFirstChild("HumanoidRootPart") or enemy.PrimaryPart
	return if part and part:IsA("BasePart") then part else nil
end

local function alive(enemy: Model): boolean
	local humanoid = enemy:FindFirstChildOfClass("Humanoid")
	return enemy.Parent ~= nil and humanoid ~= nil and humanoid.Health > 0
end

local function isBoss(enemy: Model): boolean
	return enemy:GetAttribute(EnemyAttr.Role) == "Boss"
end

-- Living enemies within `radius` of `center`, nearest first, without `skip`.
local function enemiesNear(center: Vector3, radius: number, skip: { [Model]: boolean }): { Model }
	local found: { { model: Model, distance: number } } = {}
	for _, enemy in CollectionService:GetTagged(ENEMY_TAG) do
		if enemy:IsA("Model") and not skip[enemy] and alive(enemy) then
			local part = root(enemy)
			local distance = if part then (part.Position - center).Magnitude else math.huge
			if distance <= radius then
				table.insert(found, { model = enemy, distance = distance })
			end
		end
	end
	table.sort(found, function(a, b)
		return a.distance < b.distance
	end)
	local list: { Model } = {}
	for _, entry in found do
		table.insert(list, entry.model)
	end
	return list
end

-- The weapon's damage per second while shooting (reloads left out): burn and poison scale with it.
local function weaponDps(weapon: Weapons.WeaponConfig): number
	return weapon.damage * weapon.fireRate * math.max(1, weapon.pellets)
end

local function proc(chance: number, weapon: Weapons.WeaponConfig): boolean
	return random:NextNumber() < EnchantUtil.procChance(chance, weapon.fireRate, weapon.pellets)
end

-- Dark maps (Licht counts there everywhere): flashlight or ghost locations and stages.
local function darkMap(): boolean
	local stage = ReplicatedStorage:GetAttribute(GameState.Attributes.StoryStage)
	local config = if typeof(stage) == "number" then StoryStages.list[stage] else nil
	if config and (config.dark or config.ghosts) then
		return true
	end
	local locationId = ReplicatedStorage:GetAttribute(GameState.Attributes.LocationId)
	local location = if typeof(locationId) == "string" then DefenseLocations.byId[locationId] else nil
	return location ~= nil and (location.dark == true or location.ghosts == true)
end

local function heal(player: Player, fraction: number)
	if player:GetAttribute(GameState.PlayerAttributes.Downed) == true then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * fraction)
	end
end

local function healAmount(player: Player, amount: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 and player:GetAttribute(GameState.PlayerAttributes.Downed) ~= true then
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + amount)
	end
end

local function addPoison(enemy: Model, max: number, perStack: number, attacker: Player?, leech: boolean, stacks: number?)
	local current = poisons[enemy]
	local now = os.clock()
	if current and now < current.endsAt then
		current.max = math.max(current.max, max)
		current.stacks = math.min(current.max, current.stacks + (stacks or 1))
		current.perStack = math.max(current.perStack, perStack)
		current.endsAt = now + Enchantments.poison.duration
		current.attacker = attacker or current.attacker
		current.leech = current.leech or leech
	else
		poisons[enemy] = {
			stacks = math.min(max, stacks or 1),
			max = max,
			perStack = perStack,
			endsAt = now + Enchantments.poison.duration,
			attacker = attacker,
			leech = leech,
		}
	end
	enemy:SetAttribute("Poisoned", true)
end

local function poisonLoop()
	local interval = Enchantments.poison.interval
	while true do
		task.wait(interval)
		local now = os.clock()
		for enemy, poison in poisons do
			if not alive(enemy) or now >= poison.endsAt then
				poisons[enemy] = nil
				if enemy.Parent then
					enemy:SetAttribute("Poisoned", false)
				end
			elseif dealDamage then
				local attacker = poison.attacker
				if attacker and attacker.Parent ~= Players then
					attacker = nil
				end
				local amount = poison.stacks * poison.perStack * interval
				dealDamage(enemy, amount, attacker)
				if poison.leech and attacker then
					healAmount(attacker, amount * Enchantments.leech.fraction)
				end
			end
		end
	end
end

-- Damage multiplier of Licht against this enemy (1 without).
function EnchantEffects.damageFactor(effects: Effects, enemy: Model): number
	local light = EnchantUtil.value(effects, "Light")
	if light and (enemy:GetAttribute(EnemyAttr.InLight) == true or darkMap()) then
		return 1 + light
	end
	return 1
end

-- Lightning: the hit jumps to the nearest enemies (Onweer: more of them, harder).
local function chain(player: Player, effects: Effects, enemy: Model, damage: number)
	local part = root(enemy)
	if not part or not dealDamage then
		return
	end
	local storm = effects.combos.Storm == true
	local jumps = if storm then Enchantments.storm.jumps else Enchantments.lightning.jumps
	local fraction = if storm then Enchantments.storm.damage else Enchantments.lightning.damage
	local skip = { [enemy] = true }
	local from = part.Position
	WorldSound.play("EnchantZap", from)
	for index, target in enemiesNear(from, Enchantments.lightning.radius, skip) do
		if index > jumps then
			break
		end
		dealDamage(target, damage * fraction, player)
		target:SetAttribute("Zapped", os.clock()) -- match/client/EnchantFxController shows a flash
	end
end

-- After a hit with an enchanted weapon. `damage` = what the hit did; `killed` = it died from it.
function EnchantEffects.onHit(player: Player, weapon: Weapons.WeaponConfig, effects: Effects, enemy: Model, damage: number, killed: boolean)
	if not effects.any then
		return
	end
	lastEffects[player] = { effects = effects, weapon = weapon }
	if not killed then
		local fire = EnchantUtil.value(effects, "Fire")
		if fire and startBurn then
			startBurn(enemy, weaponDps(weapon) * fire, Enchantments.burnDuration, player)
		end
		local ice = EnchantUtil.value(effects, "Ice")
		if ice then
			EnemySpeed.applySlow(enemy, ice, Enchantments.slowDuration)
		end
		local poison = EnchantUtil.value(effects, "Poison")
		if poison then
			addPoison(enemy, poison, weapon.damage * Enchantments.poison.stackDamage * weapon.fireRate, player, effects.combos.Leech == true)
		end
		if effects.combos.Stun and not isBoss(enemy) and proc(Enchantments.stun.chance, weapon) then
			EnemySpeed.applySlow(enemy, 0, Enchantments.stun.duration)
			enemy:SetAttribute("Stunned", os.clock())
		end
	end
	local lightning = EnchantUtil.value(effects, "Lightning")
	if lightning and proc(lightning, weapon) then
		chain(player, effects, enemy, damage)
	end
	if effects.combos.Steam and dealDamage and proc(Enchantments.steam.chance, weapon) then
		local part = root(enemy)
		if part then
			local center = part.Position
			for _, target in enemiesNear(center, Enchantments.steam.radius, { [enemy] = true }) do
				dealDamage(target, damage * Enchantments.steam.damage, player, center)
			end
			enemy:SetAttribute("Steam", os.clock())
			WorldSound.play("EnchantSteam", center)
		end
	end
end

-- A kill by `attacker` (any damage: a bullet, burn, poison, lightning).
local function onKilled(enemy: Model, attacker: Player?)
	local poison = poisons[enemy]
	poisons[enemy] = nil
	if not attacker then
		return
	end
	local last = lastEffects[attacker]
	if not last then
		return
	end
	local effects, weapon = last.effects, last.weapon
	local bloodlust = EnchantUtil.value(effects, "Bloodlust")
	if bloodlust then
		heal(attacker, bloodlust)
		if effects.combos.Holy then
			local mine = attacker.Character and attacker.Character:FindFirstChild("HumanoidRootPart")
			for _, other in Players:GetPlayers() do
				local theirs = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
				if other ~= attacker and mine and theirs and mine:IsA("BasePart") and theirs:IsA("BasePart")
					and (mine.Position - theirs.Position).Magnitude <= Enchantments.holy.radius then
					heal(other, bloodlust)
				end
			end
		end
	end
	if effects.combos.Plague then
		local part = root(enemy)
		local burning = enemy:GetAttribute(EnemyAttr.Burning) == true
		if part and (burning or poison) then
			local fire = EnchantUtil.value(effects, "Fire")
			local max = EnchantUtil.value(effects, "Poison")
			for _, target in enemiesNear(part.Position, Enchantments.plague.radius, { [enemy] = true }) do
				if fire and startBurn then
					startBurn(target, weaponDps(weapon) * fire, Enchantments.burnDuration, attacker)
				end
				if max then
					addPoison(target, max, weapon.damage * Enchantments.poison.stackDamage * weapon.fireRate, attacker, effects.combos.Leech == true, if poison then poison.stacks else 1)
				end
			end
		end
	end
end

-- `damage` and `burn` come from CombatService (no require loop); `killed` = its EnemyKilled event.
function EnchantEffects.setup(damage: Damage, burn: Burn, killed: BindableEvent)
	dealDamage = damage
	startBurn = burn
	killed.Event:Connect(onKilled)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastEffects[player] = nil
	end)
	task.spawn(poisonLoop)
end

return EnchantEffects
