--!strict
-- Where the sweeping attack of a boss (BossAttacks.Laser) ends, the same for the server that hurts
-- and the clients that draw it. A beam or spray stops at the first wall between the eyes and its end,
-- so a tower or a house gives cover; a swing (`through`) passes everything.

local LaserPath = {}

local ABOVE = 0.4 -- studs above the ground that the end is aimed at

function LaserPath.params(): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local map = workspace:FindFirstChild("Map")
	params.FilterDescendantsInstances = if map then { map } else {}
	return params
end

-- Turns `aim` (flat) by `angle` (radians).
function LaserPath.direction(aim: Vector3, angle: number): Vector3
	return CFrame.Angles(0, angle, 0):VectorToWorldSpace(aim)
end

-- A sweep there and back within `hold` seconds: the angle at `time`, and which sweep it is (nil before,
-- between and after them; then the angle where it rests).
function LaserPath.sweep(time: number, sweepTime: number, hold: number, arc: number): (number, number?)
	local half = math.rad(arc / 2)
	local second = hold - sweepTime
	if time < 0 then
		return -half, nil
	elseif time <= sweepTime then
		return -half + 2 * half * (time / sweepTime), 1
	elseif time < second then
		return half, nil
	end
	return half - 2 * half * math.min(1, (time - second) / sweepTime), 2
end

function LaserPath.finish(feet: Vector3, eyes: Vector3, direction: Vector3, length: number, through: boolean, params: RaycastParams): Vector3
	local point = feet + direction * length
	local top = Vector3.new(point.X, math.max(eyes.Y, feet.Y + 4), point.Z)
	local ground = workspace:Raycast(top, Vector3.new(0, -top.Y + feet.Y - 60, 0), params)
	local target = if ground then ground.Position else point
	if through then
		return target
	end
	local aimed = target + Vector3.new(0, ABOVE, 0)
	local wall = workspace:Raycast(eyes, aimed - eyes, params)
	return if wall then wall.Position else target
end

return LaserPath
