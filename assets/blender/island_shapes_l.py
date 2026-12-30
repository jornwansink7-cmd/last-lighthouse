# The lobby island: the finds corner (vondstenhoek) on the square: a shelter with on the left a cabinet
# of 15 compartments (one find per Story stage) and on the right a chart with 16 places. The finds are in
# island_shapes_l_finds.py, the little islands on the chart in island_shapes_l_isles.py; the game puts
# them in place. Front is -Y, Roblox x = -i, floor on Z=0, voxel 0.2.
# Places, in voxels (the game uses the same numbers, see Config/Finds):
#   compartment (column 0-4 from the left, row 0-2 from the top): middle i = -27 + 6 * column + .5,
#   floor k = 23 - 7 * row, 5 wide, 6 high, open from j 3 to 8
#   chart: paper from i 4 to 27 and k 10 to 27 on j 7
import voxel_kit as kit
from island_shapes_a import old_wood, tube as bend, wave
from island_shapes_b import hanging_lantern
from voxel_kit import box

globals().update(kit.COLORS)

FINE = 0.2
ORIGIN = (0, 0, 0)
COLUMNS, ROWS = 5, 3


def tube(vox, points, fn):
    """A bending limb in one colour or with a function."""
    bend(vox, points, fn if callable(fn) else kit.solid(fn))


def ellipsoid(vox, center, radii, fn, keep=None):
    kit.ellipsoid(vox, center, radii, fn if callable(fn) else kit.solid(fn), keep)


def parts(**named):
    return {name: ({p: c for p, c in vox.items() if p[2] >= 0}, ORIGIN) for name, vox in named.items()}


def boards(i, j, k):
    """Standing planks of the back wall."""
    if i % 5 == 0:
        return SM_TIMBER_DARK
    return SM_TIMBER_LIGHT if (i // 5 * 3 + k // 9) % 4 == 0 else SM_TIMBER


def floor(i, j, k):
    if j % 4 == 0:
        return SM_TIMBER_DARK
    return SM_TIMBER_LIGHT if (j // 4 * 2 + i // 11) % 5 == 0 else SM_TIMBER


def shelter(vox):
    box(vox, -33, 32, -11, 11, 0, 1, floor)
    for i in range(-33, 33):  # stone edge
        for j in (-12, 12):
            box(vox, i, i, j, j, 0, 1 - (i // 4 % 3 == 0), SM_STONE_DARK if i // 4 % 2 else SM_STONE)
    box(vox, -31, 30, 10, 11, 2, 35, boards)
    for i in (-33, 31):  # four posts with braces
        for j in (-10, 9):
            box(vox, i, i + 1, j, j + 1, 2, 36, SM_TIMBER_DARK)
            box(vox, i - (i < 0), i + 1 + (i > 0), j - 1, j + 2, 2, 4, SM_STONE)
    for i0, step in ((-31, 1), (30, -1)):
        for n in range(6):
            box(vox, i0 + n * step, i0 + n * step, -10, -9, 30 + n, 31 + n, SM_TIMBER_DARK)
    for i in (-33, 31):  # low rail at the sides
        box(vox, i, i, -8, 8, 10, 11, SM_TIMBER_LIGHT)
        for j in (-5, 0, 5):
            box(vox, i, i, j, j, 2, 9, SM_TIMBER)
    box(vox, -33, 32, -10, -9, 35, 37, SM_TIMBER_DARK)
    box(vox, -33, 32, 9, 10, 35, 37, SM_TIMBER_DARK)


def roof(vox):
    for j in range(-15, 15):
        k = 47 - round(abs(j + .5) * .65)
        for i in range(-37, 37):
            shade = (i // 4 + j // 2 * 3) % 5
            vox[(i, j, k)] = IL_RED_DARK if j % 2 == 0 and shade < 2 or shade == 3 and j % 2 else IL_RED
            vox[(i, j, k - 1)] = SM_TIMBER_DARK
    box(vox, -38, 37, -1, 0, 48, 48, SM_TIMBER_LIGHT)
    for i in (-38, 37):  # white bargeboards
        for j in range(-15, 15):
            k = 47 - round(abs(j + .5) * .65)
            box(vox, i, i, j, j, k - 1, k, IL_WHITE)
    for i in (-32, 31):  # closed gables
        for j in range(-9, 9):
            box(vox, i, i, j, j, 37, 45 - round(abs(j + .5) * .65), boards if j % 4 else SM_TIMBER_DARK)


def sign(vox):
    """A round compass plate on the front beam, with a rope garland on both sides."""
    for i in range(-8, 8):
        for k in range(-6, 7):
            d = ((i + .5) ** 2 + k ** 2) ** .5
            if d < 6.6:
                vox[(i, -17, 39 + k)] = SM_BRASS if d > 5.3 else IB_NAVY
                vox[(i, -16, 39 + k)] = SM_TIMBER_DARK
    for n in range(5):
        for i, k, c in ((0, n, IL_RED), (-1, n, IL_RED), (0, -n, IL_WHITE), (-1, -n, IL_WHITE), (n, 0, IL_WHITE), (-1 - n, 0, IL_WHITE)):
            if (abs(i + .5), abs(k)) != (.5, 0):
                vox[(i, -18, 39 + k)] = c
    box(vox, -1, 0, -18, -18, 39, 39, SM_BRASS)
    for side in (-1, 1):
        for n in range(22):
            i = side * (8 + n) - (side < 0)
            k = 36 - round((1 - ((n - 10.5) / 11) ** 2) * 1.6)
            vox[(i, -11, k)] = IL_ROPE if n % 2 else IL_ROPE_DARK
            if n % 5 == 2:  # little flags
                c = (IL_RED, IL_YELLOW, IB_NAVY, IL_WHITE)[n // 5 % 4]
                for d in range(2):
                    box(vox, i - 1 + d, i + 1 - d, -11, -11, k - 1 - d, k - 1 - d, c)


def cabinet(vox):
    """i -30..0: a chest of drawers with 5 x 3 compartments on top."""
    box(vox, -30, 0, 2, 9, 2, 8, lambda i, j, k: SM_TIMBER_DARK if k in (2, 8) or i in (-30, 0) else SM_TIMBER)
    for n in range(3):  # drawers with brass knobs
        i = -29 + n * 10
        box(vox, i, i + 8, 1, 1, 3, 7, lambda a, j, k: SM_TIMBER if k in (3, 7) or a in (i, i + 8) else SM_TIMBER_LIGHT)
        box(vox, i + 3, i + 5, 0, 0, 5, 5, SM_BRASS)
    box(vox, -30, 0, 9, 9, 9, 30, IB_NAVY_DARK)
    for column in range(COLUMNS + 1):
        box(vox, -30 + column * 6, -30 + column * 6, 3, 8, 9, 30, SM_TIMBER)
        box(vox, -30 + column * 6, -30 + column * 6, 2, 2, 9, 30, SM_TIMBER_LIGHT)
    for row in range(ROWS + 1):
        box(vox, -30, 0, 3, 8, 29 - row * 7 + 0, 29 - row * 7 + 0, SM_TIMBER)
        box(vox, -30, 0, 2, 2, 29 - row * 7, 29 - row * 7, SM_TIMBER_LIGHT)
    for row in range(ROWS):  # a brass plate under every compartment
        for column in range(COLUMNS):
            i = -27 + column * 6
            box(vox, i - 1, i + 1, 1, 1, 22 - row * 7, 22 - row * 7, SM_BRASS)
    box(vox, -31, 1, 1, 9, 30, 31, lambda i, j, k: SM_TIMBER_DARK if k == 31 else SM_TIMBER_LIGHT)  # cornice
    for i in (-31, 1):
        box(vox, i, i, 1, 9, 2, 3, SM_TIMBER_DARK)


def lamp():
    """On top of the cabinet; burns when all 15 finds are there."""
    vox = {}
    box(vox, -17, -13, 3, 7, 32, 32, SM_BRASS)
    box(vox, -16, -14, 4, 6, 33, 34, FI_LAMP_GLOW)
    for i in (-17, -13):
        for j in (3, 7):
            box(vox, i, i, j, j, 33, 34, SM_IRON_DARK)
    box(vox, -17, -13, 3, 7, 35, 35, SM_BRASS)
    vox[(-15, 5, 36)] = SM_IRON_DARK
    return vox


def chart(vox):
    """i 2..29, k 8..29: the paper in a frame. The islands, route and mist are added in the game."""
    box(vox, 2, 29, 7, 9, 8, 29, SM_TIMBER_DARK)
    for i in range(2, 30):
        for k in range(8, 30):
            edge = min(i - 2, 29 - i, k - 8, 29 - k)
            if edge < 2:
                vox[(i, 6, k)] = SM_BRASS if edge == 0 and (i in (2, 29)) and (k in (8, 29)) else (SM_TIMBER_LIGHT if edge == 0 else SM_TIMBER)
                continue
            c = FI_WATER_LIGHT if wave(i, 0, k, .8) > 1.5 else FI_WATER
            if edge == 2:
                c = FI_PAPER if (i + k) // 2 % 2 else FI_PAPER_DARK  # a scale bar round the sea
            elif wave(i + 9, 3, k, .8) > 1.7:
                c = FI_WATER_DARK
            vox[(i, 7, k)] = c
    # a table under it with rolled charts, a pair of compasses and an ink pot
    box(vox, 2, 29, 1, 9, 7, 7, lambda i, j, k: SM_TIMBER_LIGHT if j == 1 else SM_TIMBER)
    for i in (3, 28):
        box(vox, i, i, 2, 3, 2, 6, SM_TIMBER_DARK)
        box(vox, i, i, 8, 9, 2, 6, SM_TIMBER_DARK)
    for i0, j, k, c in ((5, 3, 8, FI_PAPER), (8, 5, 8, FI_PAPER_DARK)):
        box(vox, i0, i0 + 10, j, j + 1, k, k + 1, lambda i, a, b: IL_RED if i == i0 + 5 else c)
    box(vox, 23, 24, 3, 4, 8, 9, IB_NAVY)
    vox[(24, 4, 10)] = IL_WHITE
    vox[(25, 4, 11)] = IL_WHITE
    # a basket with more rolls under the table
    box(vox, 6, 12, 3, 7, 2, 5, lambda i, j, k: IB_STRAW if (i + k) % 2 else FI_CORK)
    for i, j, k in ((7, 4, 6), (9, 6, 6), (11, 5, 6)):
        box(vox, i, i, j, j, k, k, FI_PAPER)


def sea_chest(vox):
    """Under the table with the charts."""
    box(vox, 17, 26, 3, 7, 2, 5, lambda i, j, k: SM_BRASS if i in (17, 26) else (SM_TIMBER_DARK if k == 4 else SM_TIMBER))
    box(vox, 21, 22, 2, 2, 3, 4, SM_BRASS)


def finds_corner():
    vox = {}
    shelter(vox)
    roof(vox)
    sign(vox)
    cabinet(vox)
    chart(vox)
    sea_chest(vox)
    hanging_lantern(vox, -36, -7, 37)
    hanging_lantern(vox, 35, -7, 37)
    return parts(Body=vox, Lamp=lamp())


def finds_corner_old():
    vox = {}
    shelter(vox)
    roof(vox)
    cabinet(vox)
    chart(vox)
    for (i, j, k) in list(vox):
        if k > 36 and (wave(i, j, 0, .45) > 1.0 or i > 24):  # holes in the roof
            del vox[(i, j, k)]
        elif j >= 10 and 2 < k < 35 and i // 5 in (-4, 0, 4) and k > 20 + (i // 5) * 2:  # planks gone from the wall
            del vox[(i, j, k)]
        elif i in (-33, 31) and k in (10, 11) and j > 1:
            del vox[(i, j, k)]
        elif j == 1 and -20 < i < -9 and 3 <= k <= 7:  # a drawer is gone
            del vox[(i, j, k)]
    # one grey per plank and shingle, moss in patches
    old = {SM_TIMBER: IL_OLD, SM_TIMBER_LIGHT: IL_OLD_LIGHT, SM_TIMBER_DARK: IL_OLD_DARK, IL_WHITE: IL_OLD_LIGHT, IL_RED: IL_RED_DARK, SM_BRASS: SM_COPPER, IB_NAVY_DARK: SM_COAL}
    for p, c in list(vox.items()):
        i, j, k = p
        vox[p] = old.get(c, c)
        if c == IL_RED_DARK:
            vox[p] = IL_OLD
        if k in (1, 8) or k > 36 or j == 12:
            if wave(i, j, 0, .5) < -1.7 and vox[p] != FI_PAPER:
                vox[p] = SM_MOSS if i // 3 % 3 else SM_MOSS_DARK
    box(vox, -18, -12, 2, 2, 3, 7, SM_COAL)
    # the chart is faded and torn, but you can still read it
    for i in range(4, 28):
        for k in range(10, 28):
            faded = FI_PAPER_DARK if wave(i, 1, k, .7) > .9 else FI_PAPER
            vox[(i, 7, k)] = faded if min(i - 4, 27 - i, k - 10, 27 - k) > 0 else FI_PAPER_DARK
    for i in range(22, 28):  # a corner is torn off
        box(vox, i, i, 7, 7, 27 - (i - 22), 27, IL_OLD_DARK)
    tube(vox, [(-20, -8, 2.5, .8), (-9, -5, 2.5, .8)], old_wood)
    tube(vox, [(12, -7, 2.5, .8), (20, -9, 2.5, .8)], old_wood)
    for n, (i, j) in enumerate(((-34, -13), (-22, -14), (8, -14), (30, -13), (34, 4))):
        for m in range(9):
            a, b = i + (m * 5) % 7 - 3, j + (m * 3) % 4 - 2
            box(vox, a, a, b, b, 0, 1 + (n + m * 2) % 5, (SM_MOSS, IL_DRY, SM_MOSS_DARK)[(n + m) % 3])
    lamp_vox = {p: (SM_IRON if c == SM_BRASS else c) for p, c in lamp().items()}
    return parts(Body=vox, Lamp=lamp_vox)


ROLES = [("FindsCornerOld", finds_corner_old, FINE), ("FindsCorner", finds_corner, FINE)]
