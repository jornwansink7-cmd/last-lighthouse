--!strict
-- Rules of the lucky wheel (Config/Wheel): whether a spin is waiting, the streak of days, drawing a
-- prize. Works on plain tables, so the server and the menu use the same code.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CoinUtil = require(ReplicatedStorage.Shared.CoinUtil)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local Wheel = require(ReplicatedStorage.Shared.Config.Wheel)

export type State = {
	day: number, -- of the last free spin; 0 = never
	streak: number, -- 1..streakDays, as it stood after that spin
	extra: number, -- extra spins still waiting
}

-- What the server tells the menu about a spin.
export type Result = {
	prizeId: string,
	text: string, -- e.g. "+250 coins" or "Zeldzaam vizier (tier C)"
	streakBonus: boolean, -- this spin filled the streak: there is an extra one
}

local WheelUtil = {}

function WheelUtil.empty(): State
	return { day = 0, streak = 0, extra = 0 }
end

function WheelUtil.today(now: number): number
	return math.floor(now / Wheel.daySeconds)
end

function WheelUtil.secondsLeft(now: number): number
	return Wheel.daySeconds - now % Wheel.daySeconds
end

function WheelUtil.isFree(state: State, today: number): boolean
	return today > state.day
end

-- Spins waiting for the player: today's free one and the extra ones.
function WheelUtil.spins(state: State, today: number): number
	return state.extra + (if WheelUtil.isFree(state, today) then 1 else 0)
end

-- The days in a row that count right now; a full streak starts again, a missed day takes some off.
function WheelUtil.streak(state: State, today: number): number
	if not WheelUtil.isFree(state, today) then
		return state.streak
	end
	local before = if state.streak >= Wheel.streakDays then 0 else state.streak
	local missed = today - state.day - 1
	return math.max(0, before - missed * Wheel.missedStep)
end

-- Uses up a spin (the free one first). Returns whether there was one, and whether it filled the streak.
function WheelUtil.useSpin(state: State, today: number): (boolean, boolean)
	if WheelUtil.isFree(state, today) then
		state.streak = WheelUtil.streak(state, today) + 1
		state.day = today
		if state.streak >= Wheel.streakDays then
			state.extra += Wheel.streakSpins
			return true, true
		end
		return true, false
	elseif state.extra > 0 then
		state.extra -= 1
		return true, false
	end
	return false, false
end

-- How much a prize gives; `factor` = CoinUtil.factor of the player (counts for coins only).
function WheelUtil.amount(prize: Wheel.Prize, factor: number): number
	return if prize.kind == "Coins" then CoinUtil.scaled(prize.amount, factor) else prize.amount
end

function WheelUtil.text(prize: Wheel.Prize, factor: number): string
	return prize.text or `{NumberFormat.short(WheelUtil.amount(prize, factor))} coins`
end

function WheelUtil.short(prize: Wheel.Prize, factor: number): { string }
	return prize.short or { NumberFormat.short(WheelUtil.amount(prize, factor)), "coins" }
end

function WheelUtil.roll(random: Random): Wheel.Prize
	local total = 0
	for _, prize in Wheel.prizes do
		total += prize.percent
	end
	local pick = random:NextNumber() * total
	for _, prize in Wheel.prizes do
		pick -= prize.percent
		if pick < 0 then
			return prize
		end
	end
	return Wheel.prizes[1]
end

function WheelUtil.indexOf(prizeId: string): number?
	for index, prize in Wheel.prizes do
		if prize.id == prizeId then
			return index
		end
	end
	return nil
end

-- Where the wheel stands still with this prize at the pointer, in degrees (more = clockwise), after
-- `Wheel.turns` whole turns from `angle`. `jitter` = degrees beside the middle.
function WheelUtil.stopAngle(prizeId: string, angle: number, jitter: number): number
	local index = WheelUtil.indexOf(prizeId) or 1
	local target = -(index - 1) * 360 / #Wheel.prizes + jitter
	return angle + (target - angle) % 360 + Wheel.turns * 360
end

-- Fast first, then slower and slower (0..1).
function WheelUtil.ease(fraction: number): number
	return 1 - (1 - math.clamp(fraction, 0, 1)) ^ 3
end

-- Saved data may be old or broken.
function WheelUtil.clean(value: any): State
	if typeof(value) ~= "table" then
		return WheelUtil.empty()
	end
	local function whole(number: any): number
		return if typeof(number) == "number" and number == number then math.max(0, math.floor(number)) else 0
	end
	return { day = whole(value.day), streak = math.min(whole(value.streak), Wheel.streakDays), extra = whole(value.extra) }
end

function WheelUtil.encode(state: State): string
	return HttpService:JSONEncode(state)
end

function WheelUtil.decode(value: any): State
	if typeof(value) ~= "string" or value == "" then
		return WheelUtil.empty()
	end
	local ok, decoded = pcall(function()
		return HttpService:JSONDecode(value)
	end)
	return if ok then WheelUtil.clean(decoded) else WheelUtil.empty()
end

return WheelUtil
