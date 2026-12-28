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

return ArrivalUtil
