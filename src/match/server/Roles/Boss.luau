--!strict
-- Boss: walks to the goal and slams it like a Giant, and every few seconds uses one of its special
-- attacks (Config/Bosses, match/server/BossAttacks) on the nearest player: first the attack's text
-- on everyone's screen and a red warning on the ground, then the attack. While a boss lives its
-- name and health are on ReplicatedStorage for the health bar at the top of the screen.
-- Which boss it is (its attacks) is set by the place with Boss.setBossId.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Bosses = require(ReplicatedStorage.Shared.Config.Bosses)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Signatures = require(ReplicatedStorage.Shared.Config.BossSpecials)
local Studio = require(ReplicatedStorage.Shared.Config.Studio)
local Rage = require(ReplicatedStorage.Shared.Config.BossRage)
local BossSpecials = require(script.Parent.Parent.BossSpecials)
local BossRage = require(script.Parent.Parent.BossRage)
local BossAttacks = require(script.Parent.Parent.BossAttacks)
local BossTricks = require(script.Parent.Parent.BossTricks)
local EnemyAI = require(script.Parent.Parent.EnemyAI)
local WorldSound = require(script.Parent.Parent.WorldSound)
local Giant = require(script.Parent.Giant)

local Attr = GameState.Attributes

local Boss = {}

local bossId = Bosses.default
local random = Random.new()

function Boss.setBossId(id: string?)
	bossId = if id and Bosses.list[id] then id else Bosses.default
	-- EnemyModels and EnemyService read it here (colours, health) without requiring this module.
	ReplicatedStorage:SetAttribute(Attr.BossId, bossId)
end

local danger: Rage.Danger? = nil -- set: this boss gets furious at half its health

-- Level 7: the boss gets furious and this danger starts (nil = it stays calm).
function Boss.setRage(newDanger: Rage.Danger?)
	danger = newDanger
end

local function clearHealthBar()
	ReplicatedStorage:SetAttribute(Attr.BossName, "")
	ReplicatedStorage:SetAttribute(Attr.BossHealth, 0)
	ReplicatedStorage:SetAttribute(Attr.BossGuarded, false)
end

local function start(enemy: EnemyAI.Enemy, config: Bosses.BossConfig)
	local humanoid = enemy.humanoid
	ReplicatedStorage:SetAttribute(Attr.BossName, enemy.displayName)
	ReplicatedStorage:SetAttribute(Attr.BossMaxHealth, humanoid.MaxHealth)
	ReplicatedStorage:SetAttribute(Attr.BossHealth, humanoid.Health)
	humanoid.HealthChanged:Connect(function(health: number)
		ReplicatedStorage:SetAttribute(Attr.BossHealth, math.max(health, 0))
	end)
	enemy.model.Destroying:Connect(clearHealthBar) -- also when the match clears all enemies
	enemy.state.started = true
	enemy.state.nextSpecial = os.clock() + config.firstSpecialAfter
	enemy.state.busyUntil = 0
	enemy.state.blowScale = config.blowScale
	WorldSound.play("BossRoar", enemy.feet)
end

local function pickAttack(enemy: EnemyAI.Enemy, config: Bosses.BossConfig): string
	local test = if RunService:IsStudio() then Studio.bossAttacks else nil
	if test then
		return test[(enemy.state.specials or 0) % #test + 1]
	end
	if config.signature and (enemy.state.specials or 0) % Signatures.signatureEvery == 1 then
		return config.signature -- its own attack (Config/BossSpecials)
	end
	local options = table.clone(config.attacks)
	local last = enemy.state.lastSpecial
	local favourite = config.favourite
	if favourite and last ~= favourite then
		return favourite
	end
	if #options > 1 and last then
		local index = table.find(options, last)
		if index then
			table.remove(options, index)
		end
	end
	return options[random:NextInteger(1, #options)]
end

local function useSpecial(enemy: EnemyAI.Enemy, config: Bosses.BossConfig, target: Vector3)
	local attackId = pickAttack(enemy, config)
	local attackConfig = (Bosses.attacks :: any)[attackId]
	local attack = ((BossAttacks :: any)[attackConfig.kind] or (BossTricks :: any)[attackConfig.kind] or (BossSpecials :: any)[attackConfig.kind]) :: (EnemyAI.Enemy, Vector3, any) -> number
	local text = string.gsub(attackConfig.text, "{boss}", enemy.displayName)
	Remotes.get("BossAlert"):FireAllClients(text)
	WorldSound.play("BossWarning", enemy.feet)
	EnemyAI.face(enemy, target)
	EnemyAI.place(enemy)
	enemy.state.specials = (enemy.state.specials or 0) + 1
	enemy.model:SetAttribute(GameState.EnemyAttributes.Special, `{attackId}:{enemy.state.specials}`)
	local busy = attack(enemy, target, attackConfig)
	local now = os.clock()
	enemy.state.lastSpecial = attackId
	enemy.state.busyUntil = now + busy
	enemy.state.nextSpecial = now + busy + config.specialInterval * (if enemy.state.raging then Rage.interval else 1)
end

-- A guarding boss (config.guardRadius): is any player close to the place it guards?
local function intruderNear(home: Vector3, radius: number): boolean
	for _, player in Players:GetPlayers() do
		local root = EnemyAI.playerBody(player)
		if root and EnemyAI.horizontalDistance(root.Position, home) <= radius then
			return true
		end
	end
	return false
end

function Boss.step(enemy: EnemyAI.Enemy, dt: number)
	local config = Bosses.list[bossId]
	local guardRadius = config.guardRadius
	if guardRadius then
		enemy.state.home = enemy.state.home or enemy.feet
		local health = enemy.humanoid.Health
		if health < (enemy.state.lastHealth or health) then
			enemy.state.angryUntil = os.clock() + (config.guardAnger or 0) -- shot: comes for the players for a while
		end
		enemy.state.lastHealth = health
		local angry = os.clock() < (enemy.state.angryUntil or 0)
		if not angry and not intruderNear(enemy.state.home, guardRadius) and os.clock() >= (enemy.state.busyUntil or 0) then
			enemy.target = nil
			EnemyAI.walkTowards(enemy, enemy.state.home, dt, 1) -- back to its post; no health bar until someone comes close
			return
		end
	end
	if not enemy.state.started then
		start(enemy, config)
	end
	local now = os.clock()
	if now < enemy.state.busyUntil then
		return -- stands still during a special attack
	end
	if danger and not enemy.state.raging and enemy.humanoid.Health <= enemy.humanoid.MaxHealth * Rage.at then
		enemy.state.raging = true
		enemy.state.busyUntil = now + Rage.pause
		enemy.state.nextSpecial = now + Rage.dangerDelay + Bosses.announceTime
		BossRage.begin(enemy, danger)
		return
	end
	if config.trick then
		BossTricks.step(enemy, config.trick)
	end
	Boss.fight(enemy, dt)
end

-- Special attacks, and in between walking and slamming (also Roles/BossCopy).
function Boss.fight(enemy: EnemyAI.Enemy, dt: number)
	local config = Bosses.list[bossId]
	local now = os.clock()
	if now < (enemy.state.busyUntil or 0) then
		return
	end
	if now >= (enemy.state.nextSpecial or math.huge) then
		local nearest: Vector3? = nil
		local nearestDistance = config.specialRange
		for _, player in Players:GetPlayers() do
			local root = EnemyAI.playerBody(player)
			if root then
				local distance = EnemyAI.horizontalDistance(root.Position, enemy.feet)
				if distance <= nearestDistance then
					nearest, nearestDistance = root.Position, distance
				end
			end
		end
		if nearest then
			useSpecial(enemy, config, nearest)
			return
		end
	end
	Giant.step(enemy, dt) -- walk to the goal (or a close player) and slam it
	BossTricks.keepApart(enemy, dt)
end

function Boss.onDeath(_enemy: EnemyAI.Enemy, _killer: Player?)
	clearHealthBar()
end

return Boss
