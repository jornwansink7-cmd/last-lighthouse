# The lobby island: the notice board on the square with the daily assignments (upgrade Botenhuis),
# and the broken board before that. Notices on both sides, a small shingle roof, a lantern.
# Same colours as IslandC, so ISLAND_B_TEXTURE fits. Front is -Y, Roblox x = -i, floor on Z=0.
import voxel_kit as kit
from island_shapes_a import old_wood, tube, wave, weeds
from island_shapes_b import crate, hanging_lantern, make_old
from voxel_kit import box

globals().update(kit.COLORS)

FINE = 0.2
ORIGIN = (0, 0, 0)

# Notices: left, right, bottom, top, paper, pin
NOTICES = ((-13, -6, 15, 24, IB_SAIL, IL_RED), (-4, 3, 13, 22, IL_WHITE, SM_BRASS), (5, 12, 16, 25, IB_SAIL, IB_NAVY))


def parts(**named):
    return {name: ({p: c for p, c in vox.items() if p[2] >= 0}, ORIGIN) for name, vox in named.items()}


def planks(i, j, k):
    if k % 4 == 0:
        return SM_TIMBER_DARK
    return SM_TIMBER_LIGHT if (i // 5 + k // 4) % 4 == 0 else SM_TIMBER


def notice(vox, side, i0, i1, k0, k1, paper, pin, picture):
    """A sheet pinned on the front (side -1) or back: a heading, lines of ink and a small picture."""
    j = -3 if side < 0 else 2
    for i in range(i0, i1 + 1):
        for k in range(k0, k1 + 1):
            vox[(i, j, k)] = paper
    vox[(i0 if side < 0 else i1, j, k0)] = IB_SAIL_DARK  # a curled corner
    for i in range(i0 + 1, i1):
        vox[(i, j, k1 - 2)] = SM_COAL
    for n, k in enumerate(range(k0 + 1, k0 + 4, 2)):
        for i in range(i0 + 1, i1 - n * 2):
            vox[(i, j, k)] = IB_SAIL_DARK
    c = (i0 + i1) // 2
    for i, k in picture:
        vox[(c + i, j, k0 + 5 + k)] = pin
    vox[(c, j + side, k1)] = pin


FISH = ((-1, 0), (0, 0), (1, 0), (2, 1), (2, -1), (0, 1))
SWORD = ((0, -1), (0, 0), (0, 1), (-1, 0), (1, 0))
GEAR = ((-1, 0), (1, 0), (0, 1), (0, -1), (-1, 1), (1, -1), (1, 1), (-1, -1))


def frame(vox):
    for i in (-17, 15):  # posts on stone feet
        box(vox, i, i + 1, -1, 0, 0, 30, SM_TIMBER_DARK)
        box(vox, i - 1, i + 2, -2, 1, 0, 2, lambda i, j, k: SM_STONE_DARK if (i + j + k) % 5 == 0 else SM_STONE)
    box(vox, -15, 14, -1, 0, 10, 27, planks)
    for k in (9, 28):  # frame round the planks
        box(vox, -15, 14, -2, 1, k, k, SM_TIMBER_DARK)
    for i in (-15, 14):
        box(vox, i, i, -2, 1, 9, 28, SM_TIMBER_DARK)
    for i in (-15, 14):
        for k in (9, 28):
            box(vox, i, i, -2, 1, k, k, SM_BRASS)


def roof(vox):
    for j in range(-6, 6):
        k = 34 - round(abs(j + .5) * .8)
        for i in range(-20, 19):
            red = (i // 3 + j // 2) % 3
            vox[(i, j, k)] = IL_RED if red else IL_RED_DARK
            vox[(i, j, k - 1)] = SM_TIMBER_DARK
    box(vox, -20, 18, -1, 0, 35, 35, SM_TIMBER_LIGHT)
    for i in (-17, 15):
        box(vox, i, i + 1, -1, 0, 30, 33, SM_TIMBER_DARK)


def quest_board():
    vox = {}
    frame(vox)
    roof(vox)
    for side in (-1, 1):
        for (i0, i1, k0, k1, paper, pin), picture in zip(NOTICES, (SWORD, FISH, GEAR)):
            notice(vox, side, i0, i1, k0, k1, paper, pin, picture)
    hanging_lantern(vox, -18, -5, 29)
    hanging_lantern(vox, 17, 4, 29)
    crate(vox, 9, 3, 0, 5)  # a crate of scrap behind it
    for i, j in ((10, 4), (12, 6), (13, 4), (11, 7)):
        vox[(i, j, 6)] = SM_BRASS if (i + j) % 2 else SM_IRON
    return parts(Board=vox)


def quest_board_old():
    vox = {}
    frame(vox)
    for (i, j, k) in list(vox):
        # the right half has fallen off, some planks are gone
        if (i > 4 and k > 20 - (i - 4) * .6 and i < 15) or (9 < k < 28 and -15 < i < 14 and (k // 4) % 5 == 4 and i > -7):
            del vox[(i, j, k)]
        elif i >= 15 and k > 17:
            del vox[(i, j, k)]
    box(vox, -11, -7, -3, -3, 17, 22, lambda i, j, k: IB_SAIL_DARK)  # one torn sheet left
    for p in ((-7, -3, 17), (-8, -3, 17), (-7, -3, 18)):
        vox.pop(p, None)
    make_old(vox)
    tube(vox, [(4, -5, .5, .8), (15, -7, .5, .8)], old_wood)  # planks in the grass
    tube(vox, [(-4, 4, .5, .8), (8, 6, .5, .8)], old_wood)
    weeds(vox, 9, 15, 4, 0)
    return parts(Board=vox)


ROLES = [("QuestBoardOld", quest_board_old, FINE), ("QuestBoard", quest_board, FINE)]
