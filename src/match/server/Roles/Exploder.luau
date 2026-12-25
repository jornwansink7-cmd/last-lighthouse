--!strict
-- Exploder (Ontploffer): chases the nearest player (otherwise the goal). Close to its target it
-- lights its fuse, blinks for Enemies.exploderFuseTime and explodes; that gives no coins.
-- It also explodes when it is shot down. The blast hits players, the goal and other enemies.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)
local CombatService = require(script.Parent.Parent.CombatService)
local EnemyAI = require(script.Parent.Parent.EnemyAI)
local WorldSound = require(script.Parent.Parent.WorldSound)

local STOP_FRACTION = 0.5
local BLINK_INTERVAL = 0.1
local BLINK_WIDTH = 1.6 -- the burning fuse is this much thicker

local Exploder = {}

local function setGlow(enemy: EnemyAI.Enemy, on: boolean)
	local fuse = enemy.model:FindFirstChild("Fuse")
	if fuse and fuse:IsA("BasePart") then
		fuse.Transparency = if on then 0 else 0.8
		local rest: Vector3 = enemy.state.fuseSize or fuse.Size -- models have fuses of different sizes
		enemy.state.fuseSize = rest
		fuse.Size = if on then rest * Vector3.new(BLINK_WIDTH, 1, BLINK_WIDTH) else rest
	end
end

function Exploder.step(enemy: EnemyAI.Enemy, dt: number)
	local state = enemy.state
	local now = os.clock()
	local fuseEndsAt: number? = state.fuseEndsAt
	if fuseEndsAt then
		setGlow(enemy, math.floor((fuseEndsAt - now) / BLINK_INTERVAL) % 2 == 0)
		if now >= fuseEndsAt then
			enemy.noReward = true -- it blew itself up
			enemy.humanoid.Health = 0 -- EnemyService handles the death; onDeath makes the blast
		end
		return
	end

	local target = EnemyAI.updateTarget(enemy, Enemies.exploderChaseRange, Enemies.aggroMaxHeight)
	if not target then
		return
	end
	local range = enemy.config.attackRange
	local distance = EnemyAI.walkTowards(enemy, target.position, dt, range * STOP_FRACTION)
	if distance <= range then
		state.fuseEndsAt = now + Enemies.exploderFuseTime
		WorldSound.play("Fuse", enemy.feet)
	end
end

-- The blast, when it blows itself up and when it is shot down. `killer` gets the kills it causes.
function Exploder.onDeath(enemy: EnemyAI.Enemy, killer: Player?)
	local center = enemy.feet + Vector3.new(0, enemy.config.size.Y / 2, 0)
	local radius = Enemies.exploderRadius

	local blast = Instance.new("Explosion")
	blast.Position = center
	blast.BlastRadius = radius
	blast.BlastPressure = 0 -- visual only; damage is dealt below
	blast.DestroyJointRadiusPercent = 0
	blast.Parent = workspace

	local playerDamage = Enemies.exploderDamage * enemy.damageMultiplier
	for _, player in EnemyAI.playersWithin(center, radius, radius) do
		EnemyAI.damagePlayer(player, playerDamage)
	end
	EnemyAI.hurtAlliesWithin(center, radius, radius, playerDamage)
	local goal = EnemyAI.getGoal()
	if goal and (goal.position - center).Magnitude <= radius then
		EnemyAI.damageGoal(enemy, playerDamage)
	end
	for _, other in EnemyAI.enemiesWithin(center, radius, enemy.model) do
		CombatService.damageEnemy(other, Enemies.exploderEnemyDamage * enemy.healthMultiplier, killer, center)
	end
end

return Exploder
