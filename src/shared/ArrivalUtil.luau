--!strict
-- Movements that the server (who sits in it) and the clients (who draw it) work out in the same way,
-- from the server time. Values in Config/Arrivals.

local Arrivals = require(script.Parent.Config.Arrivals)

local ArrivalUtil = {}

function ArrivalUtil.smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- X of the middle of the metro: it comes from +X, stands still at 0 and leaves to -X.
function ArrivalUtil.trainX(now: number, startAt: number, arriveAt: number, leaveAt: number?): number
	local metro = Arrivals.Metro
	if leaveAt and now > leaveAt then
		return -metro.farX * math.min((now - leaveAt) / metro.leave, 1) ^ 2
	end
	local t = math.clamp((now - startAt) / (arriveAt - startAt), 0, 1)
	return metro.farX * (1 - t) ^ 2
end

-- Middle of a whirlwind that comes from `from` and stops at `to`; it staggers less and less.
function ArrivalUtil.wind(now: number, startAt: number, arriveAt: number, from: Vector3, to: Vector3): Vector3
	local t = math.clamp((now - startAt) / (arriveAt - startAt), 0, 1)
	local side = math.sin(now * 2.6) * 5 * (1 - t)
	return from:Lerp(to, ArrivalUtil.smooth(t)) + Vector3.new(side, 0, 0)
end

-- X of the ghost coach, from the place where it stops. It drives to -X.
function ArrivalUtil.coachX(now: number, startAt: number, arriveAt: number, leaveAt: number?): number
	local coach = Arrivals.Coach
	if leaveAt and now > leaveAt then
		return -coach.way * math.min((now - leaveAt) / coach.leave, 1) ^ 2
	end
	return coach.way * (1 - math.clamp((now - startAt) / (arriveAt - startAt), 0, 1)) ^ 2
end

-- Angle of a liana in radians, `time` seconds after the swing began; positive = outside the field.
function ArrivalUtil.swing(time: number): number
	local liana = Arrivals.Liana
	return math.rad(liana.angle) * math.cos(math.max(time, 0) * liana.speed)
end

return ArrivalUtil
