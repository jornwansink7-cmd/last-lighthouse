--!strict
-- Climber (Kruiper): walks to the lighthouse, climbs straight up the tower wall and sits on the
-- edge of the top floor, half over it (so it can still be shot from the ground). Every
-- Enemies.climberLightOutTime seconds it hits the lamp, which puts the light out (Goal.onLamp),
-- so it has to be shot off the tower. It ignores players.
-- Without a tower to climb (Goal.climb is nil, e.g. a story island) it acts like a Walker.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Enemies = require(ReplicatedStorage.Shared.Config.Enemies)
local EnemyAI = require(script.Parent.Parent.EnemyAI)
local Walker = require(script.Parent.Walker)

local WALL_GAP = 0.3 -- studs between the wall and the Climber's belly while climbing
local ARRIVED = 0.05

local Climber = {}

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

-- Speed factor from the light beam and weapon slows (they lower humanoid.WalkSpeed).
local function speedFactor(enemy: EnemyAI.Enemy): number
	return enemy.humanoid.WalkSpeed / enemy.config.walkSpeed
end

function Climber.step(enemy: EnemyAI.Enemy, dt: number)
	local goal = EnemyAI.getGoal()
	local climb = goal and goal.climb
	if not goal or not climb then
		Walker.step(enemy, dt)
		return
	end

	local state = enemy.state
	if state.phase == nil then
		-- Climb the side of the tower that faces where it comes from.
		local away = flat(enemy.feet - climb.center)
		state.side = if away.Magnitude > 0.1 then away.Unit else Vector3.new(0, 0, 1)
		state.phase = "walk"
	end
	local side: Vector3 = state.side
	local wallPoint = climb.center + side * (climb.radius + WALL_GAP)

	if state.phase == "walk" then
		local distance = EnemyAI.walkTowards(enemy, Vector3.new(wallPoint.X, enemy.feet.Y, wallPoint.Z), dt, 0)
		if distance <= ARRIVED then
			state.phase = "climb"
		end
	elseif state.phase == "climb" then
		local y = enemy.feet.Y + Enemies.climberClimbSpeed * speedFactor(enemy) * dt
		if y >= climb.top then
			y = climb.top
			state.phase = "toLamp"
		end
		enemy.feet = Vector3.new(wallPoint.X, y, wallPoint.Z)
		enemy.facing = -side
		-- Belly against the wall, head up.
		enemy.model:PivotTo(CFrame.lookAt(enemy.feet, enemy.feet + Vector3.yAxis, side) * enemy.offset)
	elseif state.phase == "toLamp" then
		-- On the very edge, half over it: from the ground you can still hit it.
		local perch = climb.center + side * climb.edgeRadius
		local toPerch = flat(perch - enemy.feet)
		local distance = toPerch.Magnitude
		local stepSize = math.min(enemy.humanoid.WalkSpeed * dt, distance)
		if distance > ARRIVED then
			enemy.feet += toPerch.Unit * stepSize
		end
		enemy.facing = -side
		EnemyAI.place(enemy)
		if distance - stepSize <= ARRIVED then
			state.phase = "perched"
		end
	else -- perched by the lamp
		enemy.facing = -side
		EnemyAI.place(enemy)
		local now = os.clock()
		if now >= (state.nextLampHit or 0) then
			state.nextLampHit = now + Enemies.climberLightOutTime
			EnemyAI.markAttack(enemy)
			if goal.onLamp then
				goal.onLamp(enemy)
			end
		end
	end
end

return Climber
