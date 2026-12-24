--!strict
-- Flyer (Vlieger): flies straight to its target at Enemies.flyHeight, over every obstacle, and
-- dives down when it gets close. It never uses physics or pathfinding: the server moves it a
-- little every frame, horizontally at its speed and vertically at Enemies.flyerClimbSpeed, so it
-- always arrives (the old Spookmeeuw got stuck and never reached the door).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)
local EnemyAI = require(script.Parent.Parent.EnemyAI)
local WalkGraph = require(script.Parent.Parent.WalkGraph)

local STOP_FRACTION = 0.6 -- horizontal stop distance as a fraction of the attack range

local Flyer = {}

Flyer.spawnHeight = Enemies.flyHeight

function Flyer.step(enemy: EnemyAI.Enemy, dt: number)
	-- Flyers can reach players at any height (on the gallery too).
	local target = EnemyAI.updateTarget(enemy, Enemies.aggroRange, nil)
	if not target then
		return
	end
	local config = enemy.config
	local feet = enemy.feet

	-- Horizontal: straight towards the target (in tunnels along the way there, Map.Nav).
	local waypoint = WalkGraph.waypoint(feet, target.position, enemy.state)
	local aim = waypoint or target.position
	local toTarget = Vector3.new(aim.X - feet.X, 0, aim.Z - feet.Z)
	local horizontal = toTarget.Magnitude
	if horizontal > 0.01 then
		enemy.facing = toTarget.Unit
	end
	local stop = if waypoint then 0 else config.attackRange * STOP_FRACTION
	if horizontal > stop then
		local stepSize = math.min(enemy.humanoid.WalkSpeed * dt, horizontal - stop)
		feet += toTarget.Unit * stepSize
		horizontal -= stepSize
	end

	-- Vertical: cruise above the ground, dive to the target's height when close.
	local desiredY: number
	if horizontal > Enemies.flyerDiveDistance or waypoint then
		-- In a tunnel the ground right below counts, not the level the target is on.
		local lookFrom = if WalkGraph.active() then feet.Y else target.position.Y
		local ground = EnemyAI.groundAt(Vector3.new(feet.X, lookFrom, feet.Z))
		desiredY = (if ground then ground.Y else target.position.Y) + (WalkGraph.flyHeight() or Enemies.flyHeight)
	else
		desiredY = target.position.Y + Enemies.flyerAttackHeight - config.size.Y / 2
	end
	local climb = Enemies.flyerClimbSpeed * dt
	feet = Vector3.new(feet.X, feet.Y + math.clamp(desiredY - feet.Y, -climb, climb), feet.Z)

	enemy.feet = feet
	EnemyAI.place(enemy)

	local center = feet + Vector3.new(0, config.size.Y / 2, 0)
	if (target.position - center).Magnitude <= config.attackRange and EnemyAI.attackReady(enemy) then
		EnemyAI.hitTarget(enemy, target, EnemyAI.damage(enemy))
	end
end

return Flyer
