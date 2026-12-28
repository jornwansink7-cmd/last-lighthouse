--!strict
-- How the things you carry in Story (Config/StorySearch, kind "carry") look: small blocks round the
-- part of the map with the same name (story/client/CarryModelsController). Offsets and sizes in studs
-- from the middle of that part.

export type Block = { at: Vector3, size: Vector3, color: Color3, glow: boolean? }

local rgb = Color3.fromRGB
local STEEL, DARK, BRASS, WOOD, WOOD_DARK = rgb(168, 176, 186), rgb(58, 62, 74), rgb(196, 152, 70), rgb(146, 98, 60), rgb(104, 68, 44)
local RED, WARM, GREEN = rgb(196, 58, 48), rgb(255, 205, 110), rgb(120, 255, 150)

local function block(x: number, y: number, z: number, sx: number, sy: number, sz: number, color: Color3, glow: boolean?): Block
	return { at = Vector3.new(x, y, z), size = Vector3.new(sx, sy, sz), color = color, glow = glow }
end

local CarryModels: { [string]: { Block } } = {
	-- A mast on a foot with cross bars that get shorter, a small dish and a red light. (part 0.5 x 2.4 x 0.5)
	Antenne = {
		block(0, -1.1, 0, 1.6, 0.2, 1.6, DARK),
		block(0, -0.9, 0, 0.8, 0.2, 0.8, STEEL),
		block(0, 0.2, 0, 0.2, 2.2, 0.2, STEEL),
		block(0, -0.1, 0, 2, 0.2, 0.2, STEEL),
		block(0, 0.5, 0, 1.6, 0.2, 0.2, STEEL),
		block(0, 1, 0, 1.2, 0.2, 0.2, STEEL),
		block(-0.9, -0.1, 0, 0.2, 0.4, 0.4, BRASS),
		block(0.9, -0.1, 0, 0.2, 0.4, 0.4, BRASS),
		block(0, -0.45, -0.3, 1, 0.6, 0.2, DARK),
		block(0, -0.45, -0.45, 0.6, 0.4, 0.2, BRASS),
		block(0, -0.45, -0.65, 0.2, 0.2, 0.3, STEEL),
		block(0, 1.45, 0, 0.4, 0.3, 0.4, RED, true),
	},
	-- A battery with two poles, a handle and a charge light. (part 1.6 x 1.2 x 1.2)
	Accu = {
		block(0, -0.1, 0, 1.6, 1, 1.2, DARK),
		block(0, 0.45, 0, 1.4, 0.1, 1, STEEL),
		block(0, -0.2, 0, 1.7, 0.2, 1.3, rgb(205, 165, 55)),
		block(-0.5, 0.6, 0, 0.3, 0.3, 0.3, RED),
		block(0.5, 0.6, 0, 0.3, 0.3, 0.3, STEEL),
		block(0, 0.75, -0.3, 1, 0.15, 0.2, WOOD_DARK),
		block(-0.4, 0.6, -0.3, 0.2, 0.3, 0.2, WOOD_DARK),
		block(0.4, 0.6, -0.3, 0.2, 0.3, 0.2, WOOD_DARK),
		block(-0.4, 0.15, -0.62, 0.2, 0.2, 0.1, GREEN, true),
		block(-0.1, 0.15, -0.62, 0.2, 0.2, 0.1, GREEN, true),
		block(0.2, 0.15, -0.62, 0.2, 0.2, 0.1, DARK:Lerp(GREEN, 0.3)),
	},
	-- A wooden box with a round cone and a brass edge. (part 1.4 x 1.4 x 1)
	Luidspreker = {
		block(0, 0, 0.05, 1.4, 1.4, 0.9, WOOD),
		block(0, 0.65, 0.05, 1.5, 0.15, 1, WOOD_DARK),
		block(0, -0.65, 0.05, 1.5, 0.15, 1, WOOD_DARK),
		block(0, 0, -0.42, 1, 0.6, 0.1, BRASS),
		block(0, 0, -0.42, 0.6, 1, 0.1, BRASS),
		block(0, 0, -0.48, 0.8, 0.4, 0.1, DARK),
		block(0, 0, -0.48, 0.4, 0.8, 0.1, DARK),
		block(0, 0, -0.54, 0.3, 0.3, 0.1, STEEL),
		block(0.5, 0.45, -0.44, 0.15, 0.15, 0.1, WARM, true),
		block(0, 0.8, 0.05, 0.7, 0.15, 0.2, BRASS),
	},
}

return CarryModels
