--!strict
-- Spitter (Spuger): stops at range and spits slow projectiles. A projectile hits the first player
-- it comes close to (so you can dodge it), or the goal when it was aimed at the goal.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)
local EnemyAI = require(script.Parent.Parent.EnemyAI)
local WorldSound = require(script.Parent.Parent.WorldSound)

local MOUTH_HEIGHT = 0.85 -- fraction of the body height where projectiles start

local Spitter = {}

local function spit(enemy: EnemyAI.Enemy, target: EnemyAI.Target)
	EnemyAI.markAttack(enemy)
	local damage = EnemyAI.damage(enemy)
	local from = enemy.feet + Vector3.new(0, enemy.config.size.Y * MOUTH_HEIGHT, 0) + enemy.facing
	local aimAt = target.position
	local toTarget = aimAt - from
	if toTarget.Magnitude < 0.1 then
		return
	end
	local velocity = toTarget.Unit * Enemies.spitterProjectileSpeed
	local aimedAtGoal = target.kind == "Goal"

	local ball = Instance.new("Part")
	ball.Name = "SpitterProjectile"
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.one * Enemies.spitterProjectileSize
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CanTouch = false
	ball.Material = Enum.Material.Neon
	ball.Color = Enemies.spitterProjectileColor
	ball.Position = from
	ball.Parent = workspace
	WorldSound.play("Spit", from)

	local position = from
	local age = 0
	local connection: RBXScriptConnection
	local function finish()
		connection:Disconnect()
		ball:Destroy()
	end
	connection = RunService.Heartbeat:Connect(function(dt: number)
		age += dt
		position += velocity * dt
		ball.Position = position
		local radius = Enemies.spitterProjectileHitRadius
		for _, player in Players:GetPlayers() do
			local root = EnemyAI.playerBody(player)
			if root and (root.Position - position).Magnitude <= radius then
				EnemyAI.damagePlayer(player, damage)
				finish()
				return
			end
		end
		if EnemyAI.hurtAlliesWithin(position, radius, radius, damage) then
			finish()
			return
		end
		if aimedAtGoal and (aimAt - position).Magnitude <= radius then
			EnemyAI.damageGoal(enemy, damage)
			finish()
		elseif age >= Enemies.spitterProjectileLifetime then
			finish()
		end
	end)
end

function Spitter.step(enemy: EnemyAI.Enemy, dt: number)
	local range = enemy.config.attackRange
	local target = EnemyAI.updateTarget(enemy, math.max(Enemies.aggroRange, range), nil)
	if not target then
		return
	end
	local distance = EnemyAI.walkTowards(enemy, target.position, dt, range * Enemies.spitterKeepDistance)
	if distance <= range and EnemyAI.attackReady(enemy) then
		spit(enemy, target)
	end
end

return Spitter
