--!strict
-- Rules of the potions (Config/Potions): prices, what a purchase does to the potion you have, and the
-- form in which a player attribute carries it ("Luck:3"). Server and menu use the same code.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CoinUtil = require(ReplicatedStorage.Shared.CoinUtil)
local Difficulty = require(ReplicatedStorage.Shared.Config.Difficulty)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Potions = require(ReplicatedStorage.Shared.Config.Potions)

export type State = {
	kind: string, -- key in Potions.kinds, "" = none
	matches: number, -- matches it still works
}

local PotionUtil = {}

function PotionUtil.empty(): State
	return { kind = "", matches = 0 }
end

-- Saved data or a test setting: anything that no longer exists becomes no potion.
function PotionUtil.clean(state: any): State
	if typeof(state) ~= "table" or not Potions.kinds[state.kind] or typeof(state.matches) ~= "number" or state.matches < 1 then
		return PotionUtil.empty()
	end
	return { kind = state.kind, matches = math.min(math.floor(state.matches), Potions.maxMatches) }
end

function PotionUtil.encode(state: State): string
	return if state.matches > 0 then `{state.kind}:{state.matches}` else ""
end

function PotionUtil.decode(text: any): State
	local kind, matches = string.match(if typeof(text) == "string" then text else "", "^(%a+):(%d+)$")
	return PotionUtil.clean({ kind = kind, matches = tonumber(matches) })
end

-- Coins and Schroot for a bottle; `win` = what a won match gives this player (CoinUtil.win).
function PotionUtil.price(kind: string, size: string, win: number): (number, number)
	local potion, bottle = Potions.kinds[kind], Potions.sizes[size]
	local coins = CoinUtil.scaled(potion.coins * bottle.coins, win)
	return coins, if potion.scrap then potion.scrap[size :: Potions.SizeId] else bottle.scrap
end

-- What you have after buying `size` of `kind`; nil when it does not fit any more.
function PotionUtil.after(state: State, kind: string, size: string): State?
	local matches = Potions.sizes[size].matches + (if state.kind == kind then state.matches else 0)
	return if matches <= Potions.maxMatches then { kind = kind, matches = matches } else nil
end

-- Whether buying `kind` throws away a potion of another kind.
function PotionUtil.replaces(state: State, kind: string): boolean
	return state.matches > 0 and state.kind ~= kind
end

-- Whether a large potion from the Robux shop can be drunk now.
function PotionUtil.canDrink(state: State, kind: string): boolean
	return not PotionUtil.replaces(state, kind) and PotionUtil.after(state, kind, "Large") ~= nil
end

-- The luck potion in Story: the difficulty of the chest you win, and the chance (0-1) of one more.
function PotionUtil.luckyChest(difficultyId: string): (string, number)
	local index = table.find(Difficulty.order, difficultyId) or 1
	local better = Difficulty.order[index + 1]
	if better then
		return better, 0
	end
	return difficultyId, Potions.extraChest
end

function PotionUtil.matchesText(matches: number): string
	return if matches == 1 then "1 potje" else `{matches} potjes`
end

-- Coins this player earned in the match: the same for everyone, plus what their own potion added.
function PotionUtil.matchCoins(player: Player): number
	local shared = ReplicatedStorage:GetAttribute(GameState.Attributes.MatchCoins)
	local own = player:GetAttribute(GameState.PlayerAttributes.PotionCoins)
	return (if typeof(shared) == "number" then shared else 0) + (if typeof(own) == "number" then own else 0)
end

return PotionUtil
