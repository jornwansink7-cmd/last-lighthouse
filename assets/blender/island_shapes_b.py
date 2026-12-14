# The lobby island, block 2: the keeper's house and the boathouse (both furnished, you can walk in) and
# the garden with its greenhouse, each abandoned and restored. Front is -Y, Roblox x = -i. A model
# stands on its lowest voxel. The invisible blocks you walk against: tools/generate_lobby.py.
import math

import voxel_kit as kit
from island_shapes_a import bark, deck_planks, hull, old_wood, patches, rope, tube, wave, weeds
from smithy_shapes import barrel, floor_planks, masonry, slates, timber
from voxel_kit import box, ellipsoid, hang

globals().update(kit.COLORS)

WOOD = 0.4
FINE = 0.3
ORIGIN = (0, 0, 0)


def parts(**named):
    return {name: ({p: c for p, c in vox.items() if p[2] >= 0}, ORIGIN) for name, vox in named.items()}


def stone():
    return masonry(SM_STONE_LIGHT, SM_STONE, SM_STONE_DARK, SM_SEAM)


def crate(vox, i, j, k, s, light=None, dark=None):
    light, dark = light or SM_TIMBER_LIGHT, dark or SM_TIMBER_DARK
    box(vox, i, i + s, j, j + s, k, k + s, lambda a, b, c: dark if sum((a in (i, i + s), b in (j, j + s), c in (k, k + s))) > 1 else light)


def hanging_lantern(vox, i, j, k):
    """Hangs on a chain with its top at k."""
    box(vox, i, i, j, j, k - 2, k, SM_IRON_DARK)
    box(vox, i - 1, i + 1, j - 1, j + 1, k - 3, k - 3, SM_COPPER)
    box(vox, i - 1, i + 1, j - 1, j + 1, k - 6, k - 4, IL_LANTERN_GLOW)
    box(vox, i - 1, i + 1, j - 1, j + 1, k - 7, k - 7, SM_IRON_DARK)


def ring(vox, i, j, k, r, fn, axis="j"):
    """A hoop: upright (axis j or i) or lying down (axis k)."""
    for n in range(24):
        a = n * math.tau / 24
        x, y = round(math.cos(a) * r), round(math.sin(a) * r)
        p = {"j": (i + x, j, k + y), "i": (i, j + x, k + y), "k": (i + x, j + y, k)}[axis]
        vox[p] = fn(n)


def buoy(n):
    return IL_RED if n // 3 % 2 else IL_WHITE


def make_old(vox, moss=1.2):
    """Grey wood and moss on everything that was painted or sawn."""
    wood = {SM_TIMBER, SM_TIMBER_LIGHT, SM_TIMBER_DARK}
    paint = {IL_RED, IL_RED_DARK, IL_WHITE}
    for p, c in list(vox.items()):
        if c in wood:
            vox[p] = old_wood(*p)
        elif c in paint:
            vox[p] = IL_RED_DARK if c != IL_WHITE and wave(*p) > .4 else old_wood(*p)
        elif c == SM_PLASTER:
            vox[p] = IB_SAIL_DARK if wave(*p) < .6 else IL_DRY
        if wave(*p) > moss and c not in (SM_WINDOW_GLOW,):
            vox[p] = SM_MOSS if (p[0] + p[2]) // 3 % 3 else SM_MOSS_DARK


# --- Keeper's house: 17.6 wide, 15.2 deep; ridge along X ----------------------------------------------
H_I, H_J = (-22, 21), (-19, 18)


def house_roof(j):
    return 25 + (21 - abs(j + .5)) * .7


def house_window(vox, along, a0, j0, k0, across, glass=True):
    """`along`: the axis it runs in; 9 wide, 9 high, as thick as the wall (across = two values)."""
    for a in range(a0, a0 + 9):
        for k in range(k0, k0 + 9):
            edge = a in (a0, a0 + 8) or k in (k0, k0 + 8)
            bar = a == a0 + 4 or k == k0 + 4
            for c in range(across[0], across[1] + 1):
                p = (a, c, k) if along == "i" else (c, a, k)
                if edge:
                    vox[p] = SM_TIMBER_DARK
                elif glass:
                    vox[p] = SM_TIMBER if bar else SM_WINDOW_GLOW
                else:
                    vox.pop(p, None)
                    if bar and (a + k) % 5:
                        vox[p] = SM_TIMBER


def house_walls(glass):
    walls, floor = {}, {}
    box(floor, *H_I, *H_J, 0, 0, floor_planks)
    for (i, j, k) in list(floor):
        if i < -19 or i > 18 or j < -16 or j > 15:
            floor[(i, j, k)] = SM_STONE_DARK
    box(floor, -7, 6, -23, -20, 0, 0, SM_STONE)  # doorstep
    st = stone()

    def skin(i, j, k):
        if k <= 7:
            return st(i, j, k)
        if k in (8, 16, 24):
            return SM_TIMBER_DARK if k == 8 else SM_TIMBER
        if (i if j in (-19, -18, -17, 16, 17, 18) else j + 3) % 11 == 0:
            return SM_TIMBER
        return SM_PLASTER
    for i in range(H_I[0], H_I[1] + 1):
        for j in range(H_J[0], H_J[1] + 1):
            if -19 <= i <= 18 and -16 <= j <= 15:
                continue
            side = i < -19 or i > 18
            for k in range(1, round(house_roof(j)) if side else 25):
                walls[(i, j, k)] = skin(i, j, k) if k < 25 else (SM_TIMBER if (j + 3) % 6 == 0 else SM_PLASTER)
    for i in (H_I[0], H_I[1] - 2):  # corner posts
        for j in (H_J[0], H_J[1] - 2):
            box(walls, i, i + 2, j, j + 2, 8, 24, timber)
    for p in [p for p in walls if p[1] < -16 and -6 <= p[0] <= 5 and p[2] <= 18]:  # the door
        del walls[p]
    for i in (-7, 6):
        box(walls, i, i, -20, -17, 1, 19, SM_TIMBER_DARK)
    box(walls, -7, 6, -20, -17, 19, 20, SM_TIMBER_DARK)
    for a in (-18, 9):
        house_window(walls, "i", a, 0, 9, (-19, -17), glass)
    house_window(walls, "i", -6, 0, 10, (16, 18), glass)
    house_window(walls, "j", -14, 0, 9, (19, 21), glass)
    house_window(walls, "j", -3, 0, 9, (-22, -20), glass)
    return walls, floor


def house_beams(vox):
    for i in (-12, 10):
        box(vox, i, i + 1, -16, 15, 23, 24, timber)


def sea_chart(vox, i0, i1, j0, j1, k):
    """The chart on the table: sea, islands, a red route."""
    for i in range(i0, i1 + 1):
        for j in range(j0, j1 + 1):
            edge = i in (i0, i1) or j in (j0, j1)
            vox[(i, j, k)] = IB_SAIL if edge else (IB_LAND if math.sin(i * .9) + math.cos(j * 1.3 + i * .4) > 1.05 else IB_SEA)
    for n in range(i1 - i0 - 2):
        if n % 3 != 2:
            vox[(i0 + 1 + n, round((j0 + j1) / 2 + math.sin(n * .7) * 1.4), k)] = IL_RED


def keeper_house():
    walls, floor = house_walls(True)
    house_beams(walls)
    box(walls, 7, 7, -32, -20, 1, 18, lambda i, j, k: SM_IRON_DARK if k in (4, 15) else (IB_NAVY_DARK if j % 4 == 0 else IB_NAVY))  # the door, open
    box(walls, 6, 8, -31, -30, 9, 10, SM_BRASS)
    box(walls, -9, 8, -24, -20, 21, 21, slates)  # little roof above it
    box(walls, -9, 8, -25, -24, 20, 20, SM_TIMBER_LIGHT)
    for i in (-8, 7):
        tube(walls, [(i + .5, -20, 16, 1), (i + .5, -23, 20, 1)], timber)
    hanging_lantern(walls, -11, -23, 20)
    box(walls, -11, -11, -23, -20, 21, 21, SM_IRON_DARK)
    for a in (-18, 9):  # flower boxes
        box(walls, a, a + 8, -22, -20, 6, 8, SM_TIMBER_LIGHT)
        for n in range(8):
            box(walls, a + n, a + n, -22 + n % 2, -21 + n % 2, 9, 9 + n % 2, (IL_LEAF, IL_LEAF_LIGHT)[n % 2])
            walls[(a + n, -22 + n % 2, 10 + n % 2)] = (IL_PINK, IL_YELLOW, IL_WHITE, IL_RED)[n % 4]
    roof = {}
    for j in range(-22, 22):
        k = round(house_roof(j))
        box(roof, -25, 24, j, j, k, k, slates)
        box(roof, -25, 24, j, j, k - 1, k - 1, lambda i, j, k: SM_TIMBER if i % 6 in (0, 1) else SM_TIMBER_DARK)
        for i in (-25, 23):
            box(roof, i, i + 1, j, j, k, k + 1, IL_WHITE)
    box(roof, -25, 24, -1, 0, 40, 40, lambda i, j, k: IL_RED_DARK if i % 5 == 0 else IL_RED)
    # the hearth on the +i side, its chimney through the roof
    hearth = {}
    st = stone()
    box(hearth, 12, 18, -5, 8, 1, 14, st)
    box(hearth, 11, 18, -6, 9, 13, 14, SM_TIMBER_DARK)
    for k in range(15, 25):
        n = (k - 15) // 3
        box(hearth, 13 + n, 18, -4 + n, 7 - n, k, k, st)
    box(hearth, 15, 20, -2, 5, 25, 46, st)
    box(hearth, 14, 21, -3, 6, 45, 46, SM_STONE_DARK)
    box(hearth, 17, 18, 0, 3, 46, 46, SM_COAL)
    for p in [p for p in hearth if p[0] < 17 and -2 <= p[1] <= 5 and 2 <= p[2] <= 9]:
        del hearth[p]
    box(hearth, 17, 17, -2, 5, 2, 9, SM_COAL)
    for n, j in enumerate((-1, 2, 4)):
        box(hearth, 13, 16, j, j, 2, 3, SM_TIMBER if n % 2 else bark)
    for j, h in ((-1, 2), (0, 4), (1, 3), (2, 5), (3, 3), (4, 2)):
        for k in range(h):
            hearth[(15, j, 4 + k)] = SM_EMBER_GLOW if k < h - 1 else SM_FORGE_GLOW
    box(hearth, 14, 16, 0, 2, 15, 17, SM_BRASS)  # ship's clock
    box(hearth, 13, 13, 0, 2, 15, 17, IL_WHITE)
    hearth[(13, 1, 16)] = SM_COAL
    for j, c in ((-4, SM_COPPER), (6, IB_NAVY)):
        box(hearth, 14, 15, j, j + 1, 15, 17, c)
    for p in [p for p in roof if 14 <= p[0] <= 21 and -3 <= p[1] <= 6]:
        del roof[p]
    for p in [p for p in walls if p[0] >= 19 and -3 <= p[1] <= 6 and p[2] >= 25]:
        del walls[p]
    home = {}
    # bed in the back corner
    box(home, -19, -9, -1, 15, 2, 3, timber)
    box(home, -19, -9, 14, 15, 1, 9, SM_TIMBER_DARK)
    box(home, -19, -9, -2, -1, 1, 6, SM_TIMBER_DARK)
    box(home, -18, -10, 0, 13, 4, 5, IB_SAIL)
    box(home, -19, -9, -1, 8, 5, 6, lambda i, j, k: IL_WHITE if j % 5 == 0 else (IB_NAVY if (i // 3 + j // 5) % 2 else IB_NAVY_DARK))
    box(home, -17, -11, 10, 13, 6, 7, IL_WHITE)
    crate(home, -7, 11, 1, 4)  # night stand with a lantern
    box(home, -6, -4, 12, 14, 6, 6, SM_IRON_DARK)
    box(home, -6, -4, 12, 14, 7, 9, IL_LANTERN_GLOW)
    box(home, -6, -4, 12, 14, 10, 10, SM_COPPER)
    # table with the sea chart
    box(home, 1, 14, 8, 15, 7, 7, SM_TIMBER_LIGHT)
    for i in (1, 13):
        for j in (8, 14):
            box(home, i, i + 1, j, j + 1, 1, 6, SM_TIMBER_DARK)
    sea_chart(home, 2, 11, 9, 14, 8)
    box(home, 12, 13, 9, 10, 8, 10, SM_BRASS)  # compass
    home[(12, 8, 8)] = IL_RED
    box(home, 12, 13, 13, 13, 8, 11, SM_WINDOW_GLOW)
    box(home, 4, 7, 3, 6, 4, 4, SM_TIMBER_LIGHT)  # stool
    for i in (4, 7):
        for j in (3, 6):
            box(home, i, i, j, j, 1, 3, SM_TIMBER_DARK)
    # book case on the -i wall, near the door
    box(home, -19, -17, -15, -6, 1, 19, SM_TIMBER_DARK)
    for shelf in range(4):
        k = 2 + shelf * 4 + shelf // 2
        box(home, -18, -17, -14, -7, k, k + 2, SM_COAL)
        for n, j in enumerate(range(-14, -6)):
            if (n + shelf * 3) % 6 != 5:
                box(home, -18, -17, j, j, k, k + 1 + (n * 5 + shelf) % 2, (IL_RED, IB_NAVY, SM_BRASS, IL_LEAF_DARK, SM_LEATHER, IL_SHADE)[(n * 5 + shelf * 2) % 6])
    box(home, -18, -17, -12, -9, 20, 22, SM_COPPER)  # a ship model on top
    box(home, -18, -18, -11, -11, 23, 27, SM_TIMBER_LIGHT)
    box(home, -18, -18, -10, -9, 23, 26, IL_WHITE)
    # rug
    for i in range(-7, 9):
        for j in range(-9, 2):
            d = math.hypot((i - .5) / 8, (j + 4) / 5.5)
            if d <= 1:
                home[(i, j, 1)] = IL_WHITE if .62 < d < .78 else (IL_RED_DARK if d > .78 else IL_RED)
    # arm chair by the fire
    box(home, 6, 11, -14, -8, 2, 4, SM_LEATHER)
    box(home, 6, 11, -15, -14, 2, 10, SM_LEATHER_DARK)
    for i in (5, 12):
        box(home, i, i, -15, -8, 1, 6, SM_LEATHER_DARK)
    # coat and cap beside the door
    box(home, -15, -9, -16, -16, 18, 18, SM_TIMBER_LIGHT)
    box(home, -14, -11, -15, -14, 8, 17, lambda i, j, k: SM_BRASS if i == -13 and k % 3 == 0 and j == -14 else IB_NAVY_DARK)
    box(home, -10, -8, -15, -14, 17, 18, IL_WHITE)
    box(home, -10, -8, -15, -13, 16, 16, SM_COAL)
    # fire wood, and a picture of the lighthouse
    for n in range(3):
        for m in range(3 - n):
            box(home, 14, 18, 10 + m * 2 + n, 11 + m * 2 + n, 1 + n * 2, 2 + n * 2, lambda i, j, k: SM_PLASTER if i == 14 else SM_TIMBER)
    box(home, -19, -19, 5, 12, 11, 20, SM_BRASS)
    box(home, -18, -18, 6, 11, 12, 19, IB_SEA)
    box(home, -18, -18, 8, 9, 13, 18, lambda i, j, k: IL_RED if k % 3 == 0 else IL_WHITE)
    hanging_lantern(home, 0, 0, 22)
    box(home, -12, 11, 0, 0, 23, 24, timber)
    return parts(Floor=floor, Walls=walls, Roof=roof, Hearth=hearth, Home=home)


def keeper_house_ruin():
    walls, floor = house_walls(False)
    for p in list(walls):
        i, j, k = p
        top = 18 + 6 * math.sin(i * .28 + 1) + 4 * math.sin(i * .8 + j * .5)
        if i > 6:
            top -= 7
        if i > 18:
            top = 12 + 5 * math.sin(j * .45) + (6 if j > 8 else 0)
        if i < -19:
            top = 33 - abs(j) * .4 + 3 * math.sin(j * .9)
        if k > max(3, top):
            del walls[p]
    make_old(walls)
    make_old(floor, .9)
    tops = {}
    for (i, j, k) in walls:
        tops[(i, j)] = max(k, tops.get((i, j), 0))
    for n, i in enumerate(range(-21, 21, 2)):  # ivy on the front
        k = tops.get((i, -19), 0)
        if k > 8 and not -8 <= i <= 7:
            hang(walls, i, -20, k, 3 + (n * 5) % (k - 3), SM_MOSS if n % 3 else SM_MOSS_DARK)
    for n, j in enumerate(range(-16, 17, 2)):
        k = tops.get((-22, j), 0)
        if k > 8 and n % 3:
            hang(walls, -23, j, k, 4 + (n * 7) % (k - 4), SM_MOSS if n % 2 else SM_MOSS_LIGHT)
    for n, (a, b) in enumerate(((5, 9), (12, 10), (15, 19))):  # planks nailed across the door
        tube(walls, [(-9, -20.5, a, 1.1), (8, -20.5, b, 1.1)], old_wood)
    roof = {}
    for i in range(-25, -2):  # half of the roof still hangs there
        for j in range(-22, 22):
            if i > -8 + 5 * math.sin(j * .6) + 2 * math.sin(j * 1.7) or wave(i, j, 5) < -1.9:
                continue
            k = round(house_roof(j) - max(0, i + 16) * .25)
            roof[(i, j, k)] = SM_MOSS if wave(i, j, 0) > .9 else slates(i, j, k)
            roof[(i, j, k - 1)] = IL_OLD_DARK
    tube(roof, [(-20, 0, 37, 1.3), (-4, 0, 33, 1.3), (14, 2, 3, 1.4)], old_wood)
    tube(roof, [(-18, -10, 30, 1.2), (4, -12, 3, 1.3)], old_wood)
    hearth = {}
    st = stone()
    box(hearth, 12, 18, -5, 8, 1, 14, st)
    box(hearth, 15, 20, -2, 5, 15, 40, st)
    for p in [p for p in hearth if p[0] < 17 and -2 <= p[1] <= 5 and 2 <= p[2] <= 9 or p[2] > 33 + 4 * math.sin(p[0]) + 3 * math.sin(p[1] * .9)]:
        del hearth[p]
    box(hearth, 12, 16, -2, 5, 2, 2, SM_ASH)
    make_old(hearth, 1.0)
    home = {}
    for n in range(12):  # the bed, its legs broken
        box(home, -18, -10, 2 + n, 2 + n, 1 + n // 3, 2 + n // 3, IL_SHADE if n % 5 else IL_OLD)
    box(home, -19, -9, 14, 15, 1, 8, old_wood)
    box(home, 0, 9, 6, 11, 1, 1, old_wood)  # the table on its side
    box(home, 0, 9, 12, 12, 1, 8, old_wood)
    for n in range(18):  # slates and stones
        i, j = round(13 * math.sin(n * 2.4) + 3), round(12 * math.cos(n * 1.7))
        box(home, i, i + 2, j, j + 2, 1, 1 + n % 2, (SM_SLATE, SM_STONE, SM_SLATE_DARK)[n % 3])
    weeds(home, 26, 18, 15)
    front = {}
    weeds(front, 10, 20, 3, 0)
    home.update({(i, j - 23, k): c for (i, j, k), c in front.items()})
    return parts(Floor=floor, Walls=walls, Roof=roof, Hearth=hearth, Home=home)


# --- Boathouse: 19.2 wide, 16 deep, open to the sea (-Y); ridge along Y ----------------------------------
def boat_roof(i):
    return 24 + (27 - abs(i + .5)) * .55


def boathouse_shell():
    floor, walls = {}, {}
    box(floor, -24, 23, -20, 19, 0, 0, deck_planks)
    st = stone()

    def skin(i, j, k):
        if k <= 4:
            return st(i, j, k)
        a = i if abs(j - .5) > 17 else j
        return IL_RED_DARK if a % 4 == 0 else IL_RED
    for i in range(-24, 24):
        for j in range(-20, 20):
            if -22 <= i <= 21 and -18 <= j <= 17:
                continue
            front = j < -18
            for k in range(1, round(boat_roof(i)) if front or j > 17 else round(boat_roof(i)) - 1):
                if front and -17 <= i <= 16 and k <= 21:
                    continue
                walls[(i, j, k)] = skin(i, j, k)
    for i in (-24, 22):  # white corners and frame
        for j in (-20, 18):
            box(walls, i, i + 1, j, j + 1, 5, 25, IL_WHITE)
    for i in (-18, 17):
        box(walls, i, i, -21, -18, 1, 23, IL_WHITE)
    box(walls, -18, 17, -21, -18, 22, 23, IL_WHITE)
    return floor, walls


def boathouse():
    floor, walls = boathouse_shell()
    for j in (-12, 2):  # windows
        for i in (-24, 22):
            for a in range(j, j + 9):
                for k in range(11, 19):
                    edge = a in (j, j + 8) or k in (11, 18)
                    for c in (i, i + 1):
                        walls[(c, a, k)] = IL_WHITE if edge or a == j + 4 else SM_WINDOW_GLOW
    for j in (-6, 8):  # cross beams
        box(walls, -22, 21, j, j + 1, 23, 24, timber)
    # in the gable: a board with a brass anchor, two life buoys beside it
    box(walls, -6, 5, -22, -21, 25, 34, lambda i, j, k: SM_TIMBER_DARK if i in (-6, 5) or k in (25, 34) else SM_TIMBER_LIGHT)
    box(walls, -1, 0, -23, -23, 26, 32, SM_BRASS)
    box(walls, -3, 2, -23, -23, 31, 31, SM_BRASS)
    box(walls, -4, 3, -23, -23, 26, 26, SM_BRASS)
    for i in (-4, 3):
        box(walls, i, i, -23, -23, 27, 28, SM_BRASS)
    for i in (-12, 11):
        ring(walls, i, -21, 27, 3, buoy)
    for i in (-21, 20):
        box(walls, i, i, -24, -21, 21, 21, SM_IRON_DARK)
        hanging_lantern(walls, i, -24, 20)
    roof = {}
    for i in range(-27, 27):
        k = round(boat_roof(i))
        box(roof, i, i, -23, 21, k, k, lambda i, j, k: slates(j, i, k))
        box(roof, i, i, -23, 21, k - 1, k - 1, lambda i, j, k: SM_TIMBER if j % 6 in (0, 1) else SM_TIMBER_DARK)
        for j in (-23, 20):
            box(roof, i, i, j, j + 1, k, k + 1, IL_WHITE)
    box(roof, -1, 0, -23, 21, 39, 39, SM_SLATE_LIGHT)
    # the little boat he is working on, upright in two cradles
    boat = {}
    small = hull(30, 12, 6, lambda i, j, k, edge: SM_TIMBER_DARK if edge else (IB_NAVY if k < 4 and j > 2 else SM_TIMBER_LIGHT if k % 2 else SM_TIMBER))
    for j in (-4, 6):
        box(small, -5, 4, j, j + 1, 4, 4, SM_TIMBER_LIGHT)
    for (i, j, k), c in small.items():
        boat[(i - 10, j + 1, k + 4)] = c
    for j in (-7, 8):
        box(boat, -17, -4, j, j + 1, 1, 3, SM_TIMBER_DARK)
        for i in (-17, -4):
            box(boat, i, i, j, j + 1, 4, 7, SM_TIMBER_DARK)
    box(boat, -19, -18, 12, 13, 1, 3, IB_NAVY)  # paint
    gear = {}
    # fishing net on the +i wall
    for j in range(-15, 15):
        low = 6 + round(2 * math.sin(j * .4))
        for k in range(low, 22):
            if (j + k) % 4 == 0 or (j - k) % 4 == 0:
                gear[(21, j, k)] = IL_ROPE if (j + k) % 8 else IL_ROPE_DARK
        if j % 5 == 0:
            box(gear, 20, 21, j, j + 1, 21, 22, IB_ORANGE)
        if j % 7 == 0:
            box(gear, 20, 21, j, j + 1, low - 1, low, IL_RED)
    # paddles, ropes and an anchor on the back wall
    box(gear, -20, 20, 17, 17, 20, 20, SM_TIMBER_LIGHT)
    for n, i in enumerate((-17, -14, -11)):
        box(gear, i, i, 16, 16, 6, 19, SM_TIMBER_LIGHT)
        box(gear, i - 1, i + 1, 16, 16, 5, 9, IL_RED if n % 2 else IL_WHITE)
    for i in (-5, 1):
        for r in (2, 3):
            ring(gear, i, 16, 16, r, lambda n: IL_ROPE_DARK if n % 3 == 0 else IL_ROPE)
    ring(gear, 7, 16, 16, 2.6, buoy)
    box(gear, 12, 13, 16, 16, 7, 18, SM_IRON)
    box(gear, 10, 15, 16, 16, 16, 16, SM_IRON_LIGHT)
    box(gear, 9, 16, 16, 16, 7, 7, SM_IRON)
    for i in (9, 16):
        box(gear, i, i, 16, 16, 8, 9, SM_IRON_LIGHT)
    # a bench with tins of paint under the net
    box(gear, 14, 19, -2, 13, 7, 8, lambda i, j, k: SM_TIMBER_DARK if i % 3 == 0 else SM_TIMBER_LIGHT)
    for j in (-1, 11):
        for i in (14, 18):
            box(gear, i, i + 1, j, j + 1, 1, 6, SM_TIMBER_DARK)
    for j, c in ((0, IL_RED), (3, IB_NAVY), (6, IL_WHITE)):
        box(gear, 16, 17, j, j + 1, 9, 10, SM_IRON_LIGHT)
        box(gear, 16, 17, j, j + 1, 11, 11, c)
    box(gear, 15, 18, 9, 11, 9, 9, SM_IRON)
    crate(gear, 14, -15, 1, 5)
    crate(gear, 15, -14, 7, 3)
    moved = {}
    barrel(moved, 0, 0, 2.6, 7)
    gear.update({(i - 18, j - 14, k): c for (i, j, k), c in moved.items()})
    for r in (1, 2, 3):  # rope on the floor
        ring(gear, 8, 12, 1 + r % 2, r, lambda n: IL_ROPE_DARK if n % 3 == 0 else IL_ROPE, "k")
    for j in (-6, 8):
        hanging_lantern(gear, 3, j, 22)
    return parts(Floor=floor, Walls=walls, Roof=roof, Boat=boat, Gear=gear)


def boathouse_ruin():
    floor, walls = boathouse_shell()
    roof = {}
    for i in range(-27, 27):
        k = round(boat_roof(i))
        for j in range(-23, 22):
            if wave(i, j, 2, .6) < -.7 or i > 4 + 6 * math.sin(j * .4) or (j < -14 and i > -14):
                continue
            roof[(i, j, k)] = SM_MOSS if wave(i, j, 0) > .8 else slates(j, i, k)
            roof[(i, j, k - 1)] = IL_OLD_DARK
    for p in list(walls):
        i, j, k = p
        if i > 20 and k > 13 + 6 * math.sin(j * .4 + 2) or j > 17 and k > 24 + 8 * math.sin(i * .3) or j < -17 and i > 6 and k > 20 - i * .5:
            del walls[p]
        elif k > 4 and wave(i, j, k, .55) < -1.5:
            del walls[p]  # planks are missing
    make_old(walls)
    make_old(floor, .9)

    def lean(vox):
        return {(i + round(k * .2), j, k): c for (i, j, k), c in vox.items()}
    walls, roof = lean(walls), lean(roof)
    tube(roof, [(8, -19, 22, 1.3), (-6, -22, 1.5, 1.4)], old_wood)
    tube(roof, [(26, -18, 1.4, 1.4), (4, -2, 25, 1.4)], old_wood)
    tube(roof, [(26, 12, 1.4, 1.4), (6, 8, 27, 1.4)], old_wood)
    gear = {}
    for n in range(14):  # rubbish inside and in front
        i, j = round(17 * math.sin(n * 2.4)), round(2 + 15 * math.cos(n * 1.9))
        tube(gear, [(i, j, 1.5, 1), (i + 7 * math.cos(n), j + 7 * math.sin(n), 1.5 + n % 3, 1)], old_wood)
    crate(gear, 8, 6, 1, 6, IL_OLD, IL_OLD_DARK)
    for j in range(-8, 6):  # a torn net over the crates
        for i in range(6, 18):
            if (i + j) % 4 == 0 or (i - j) % 4 == 0:
                gear[(i, j, 2 + round(1.5 * math.sin(i * .5) * math.cos(j * .4) + 1))] = IL_ROPE_DARK
    ring(gear, -10, -10, 1, 3, lambda n: IL_RED_DARK if n // 3 % 2 else IL_SHADE, "k")
    weeds(gear, 24, 22, 18)
    for p in [p for p in gear if p[2] < 1]:
        del gear[p]
    return parts(Floor=floor, Walls=walls, Roof=roof, Gear=gear)


def boat_jetty():
    """Beside the sailing boat: deck on k=10..11, water at k=6. Rails lead from the house into the sea."""
    posts, deck = {}, {}
    for j in (-42, -24, -6, 12):
        for i in (6, 17):
            box(posts, i - 1, i + 1, j - 1, j + 1, 0, 15, timber)
            box(posts, i - 1, i + 1, j - 1, j + 1, 16, 16, SM_COPPER)
            box(posts, i - 1, i + 1, j - 1, j + 1, 5, 6, SM_MOSS_DARK)
        box(posts, 7, 16, j, j + 1, 8, 9, SM_TIMBER_DARK)
    box(deck, 7, 16, -44, 31, 10, 11, deck_planks)
    for p in [p for p in deck if p in posts]:
        del deck[p]
    for j in (-42, 12):
        box(posts, 17, 17, j, j, 17, 26, SM_TIMBER_DARK)
        box(posts, 16, 18, j - 1, j + 1, 22, 22, SM_IRON_DARK)
        box(posts, 16, 18, j - 1, j + 1, 23, 25, IL_LANTERN_GLOW)
        box(posts, 16, 18, j - 1, j + 1, 26, 26, SM_COPPER)
    for a, b in ((-42, -24), (-24, -6), (-6, 12)):
        for n in range(19):
            t = n / 18
            tube(deck, [(17.5, a + (b - a) * t + .5, 14 - 2 * math.sin(t * math.pi), .55)] * 2, rope)
    rails = {}
    for i in (-12, -1):  # on the sand, then down into the water
        box(rails, i, i + 1, 10, 31, 11, 12, SM_IRON)
        for n in range(16):
            box(rails, i, i + 1, 9 - n, 9 - n, 11 - n // 2, 12 - n // 2, SM_IRON)
    for j in range(11, 31, 5):
        box(rails, -14, 2, j, j + 1, 10, 10, SM_TIMBER_DARK)
    return parts(Posts=posts, Deck=deck, Rails=rails)


def sailboat():
    """21 studs long; the water comes to about k=5."""
    def paint(i, j, k, edge):
        if edge:
            return SM_TIMBER_LIGHT
        return SM_COPPER if k < 4 else (IL_WHITE if k == 8 else (IB_NAVY_DARK if k < 6 else IB_NAVY))
    body = hull(54, 20, 10, paint, 5)
    for j in range(-22, 26):
        for i in range(-9, 9):
            if (i, j, 4) not in body and (i, j, 1) in body:
                body[(i, j, 5)] = SM_TIMBER_DARK if i % 4 == 0 else SM_TIMBER_LIGHT
    for j in range(-23, -9):  # fore deck
        k = 10 + round(max(0, -(j + .5) / 27 - .2) * 5)
        row = [i for (i, b, c) in body if b == j and c == k]
        if row:
            box(body, min(row) + 1, max(row) - 1, j, j, k - 1, k - 1, lambda i, j, k: SM_TIMBER if i % 4 else SM_TIMBER_DARK)
    tube(body, [(-.5, -24, 15, 1.1), (-.5, -34, 18, .95)], timber)  # bowsprit
    box(body, -7, 6, 20, 23, 6, 8, SM_TIMBER)
    box(body, -1, 0, 26, 28, -1, 10, SM_TIMBER_DARK)  # rudder
    tube(body, [(-.5, 26, 11, .9), (-.5, 17, 12, .9)], timber)
    cabin = {}
    box(cabin, -6, 5, -9, 3, 6, 14, lambda i, j, k: SM_TIMBER_DARK if i in (-6, 5) and j in (-9, 3) else IL_WHITE)
    box(cabin, -7, 6, -10, 4, 15, 15, SM_TIMBER_LIGHT)
    for i in (-6, 5):
        for j in (-7, -1):
            box(cabin, i, i, j, j + 2, 10, 12, SM_WINDOW_GLOW)
    box(cabin, -2, 1, 3, 3, 6, 13, SM_TIMBER_DARK)
    hanging = {}
    hanging_lantern(hanging, 0, 24, 22)
    box(hanging, 0, 0, 25, 25, 9, 22, SM_IRON_DARK)
    cabin.update(hanging)
    mast, sails = {}, {}
    box(mast, -1, 0, -13, -12, 6, 66, timber)
    box(mast, -1, 0, -13, -12, 67, 67, SM_BRASS)
    tube(mast, [(-.5, -11, 20, 1), (-.5, 22, 22, 1)], timber)  # boom
    for j in range(-12, -4):
        box(mast, 0, 0, j, j, 62 + (j // 3) % 2, 65 + (j // 3) % 2, IL_RED)
    for s in (-1, 1):  # shrouds
        tube(mast, [(8.5 * s, -10, 11, .5), (0, -12, 60, .5)], rope)
    for k in range(23, 61):  # main sail, with a red lighthouse on it
        wide = 31 * (1 - (k - 23) / 42) ** .85
        for n in range(round(wide)):
            i = round(2.6 * math.sin(n / max(wide, 1) * math.pi) * math.sin((k - 20) / 44 * math.pi))
            c = IB_SAIL_DARK if k % 9 == 0 else IB_SAIL
            if 6 <= n <= 11 - (k - 28) // 8 and 28 <= k <= 46:
                c = IL_RED if (k - 28) // 4 % 2 == 0 else IL_WHITE
            sails[(i, -11 + n, k)] = c
            sails[(i - 1, -11 + n, k)] = c
    for k in range(19, 55):  # jib
        t = (k - 19) / 36
        a, b = -33 + t * 19, -15 - t * 0
        for j in range(round(a), round(b) + 1):
            i = round(1.8 * math.sin((j - a) / max(b - a, 1) * math.pi))
            sails[(i, j, k)] = sails[(i - 1, j, k)] = IL_RED if k < 23 else IB_SAIL
    return parts_low(Body=body, Cabin=cabin, Mast=mast, Sails=sails)


def parts_low(**named):
    """Like parts, but the rudder may hang below the keel."""
    return {name: (vox, ORIGIN) for name, vox in named.items()}


def sunken_wreck():
    """What is left of the keeper's big boat: half under water (k=6)."""
    body = hull(50, 20, 9, lambda i, j, k, edge: SM_MOSS if wave(i, j, k) > 1 else (IL_OLD_DARK if edge or k % 3 == 2 else IL_OLD), 5)
    c, s = math.cos(math.radians(17)), math.sin(math.radians(17))
    c2, s2 = math.cos(math.radians(22)), math.sin(math.radians(22))
    wreck = {}
    for (i, j, k), v in body.items():
        if (-3 < j < 8 and i > 3) or wave(i, j, k, .6) < -1.7 or (j > 14 and k > 5 and i < 0):
            continue
        for d in (0, .5):
            for e in (0, .5):
                x, z = (i + e) * c2 - (k - 3) * s2, (i + e) * s2 + (k - 3) * c2
                y, z = (j + d) * c + z * s, -(j + d) * s + z * c + 5
                if z >= 0:
                    wreck[(round(x), round(y), round(z))] = v
    for n in range(5):  # ribs
        j = -2 + n * 2
        tube(wreck, [(7, j, 5, 1), (11, j, 9, 1), (12, j, 14 - n % 2 * 3, 1)], old_wood)
    mast = {}
    tube(mast, [(-2, -8, 4, 1.4), (-17, -4, 36, 1.2)], old_wood)
    tube(mast, [(-20, -14, 27, 1), (-8, 6, 27, 1)], old_wood)
    for n in range(19):  # rags of the sail
        j = -13 + n
        i = round(-19.5 + n * .6)
        for k in range(26 - round(5 + 4 * math.sin(n * .9) + 3 * math.sin(n * 2.3)), 27):
            mast[(i, j, k)] = IB_SAIL_DARK if (n + k // 3) % 4 else IL_OLD_LIGHT
    for n in range(6):
        tube(wreck, [(-15 + n * 6, 22 + (n * 5) % 7, 6, 1), (-9 + n * 6, 25 + (n * 3) % 9, 6, 1)], old_wood)
    return parts(Wreck=wreck, Mast=mast)


# --- Garden: 15 x 15 studs in fine voxels; paths in the middle lead through to the greenhouse -----------
BEDS = [(i, j) for j in (-21, -6, 9) for i in (7, -23)]  # 17 wide, 12 deep


def garden_fence(old):
    fence = {}
    wood = old_wood if old else timber
    spots = [(i, j) for j in (-25, 24) for i in (-25, -16, -8, 7, 15, 24)] + [(i, j) for i in (-25, 24) for j in (-15, -5, 5, 15)]
    for n, (i, j) in enumerate(spots):
        if old and n % 5 == 2:
            continue
        h = 9 if not old else 5 + (n * 7) % 5
        box(fence, i - 1 if i > 0 else i, i if i > 0 else i + 1, j - 1 if j > 0 else j, j if j > 0 else j + 1, 0, h, wood)
        if not old:
            box(fence, i - 1 if i > 0 else i, i if i > 0 else i + 1, j - 1 if j > 0 else j, j if j > 0 else j + 1, 10, 10, IL_WHITE)
    for j in (-25, 23):
        for a, b in ((-25, -8), (7, 24)):
            for n, k in enumerate((4, 7)):
                if old and (a > 0) == (j > 0):
                    if n:
                        tube(fence, [(a + 1, j + .5, 5, 1), (b - 4, j - 3, 1, 1)], old_wood)
                else:
                    box(fence, a, b, j, j + (0 if old else 1), k, k, wood if old else IL_WHITE)
    for i in (-25, 24):
        for k in (4, 7):
            box(fence, i, i, -24 if not old or i > 0 else -2, 23 if not old or i < 0 else 6, k, k, wood if old else IL_WHITE)
    return fence


def cabbage(vox, i, j, k, r=2.3):
    ellipsoid(vox, (i, j, k + r * .7), (r, r, r * .9), patches(IL_LEAF_LIGHT, IL_LEAF, IL_LEAF_LIGHT, 1.5))
    for a in range(5):
        x, y = round(i + math.cos(a * 1.26) * (r + .4)), round(j + math.sin(a * 1.26) * (r + .4))
        box(vox, x, x, y, y, k, k + 1, IL_LEAF_DARK)


def pumpkin(vox, i, j, k, r):
    ellipsoid(vox, (i, j, k + r * .75), (r, r, r * .8), lambda a, b, c: IB_ORANGE_DARK if (a + b) % 3 == 0 else IB_ORANGE)
    top = k + math.ceil(r * 1.5)
    box(vox, round(i) - 1, round(i) - 1, round(j) - 1, round(j) - 1, top - 1, top + 1, IL_LEAF_DARK)


def garden():
    ground, crops = {}, {}
    box(ground, -5, 4, -25, 24, 0, 0, lambda i, j, k: SM_STONE_DARK if (j + i // 5 * 3) % 7 == 0 or i == 0 else (SM_STONE_LIGHT if (i // 5 + j // 7) % 3 == 0 else SM_STONE))
    for i0, j0 in BEDS:
        box(ground, i0, i0 + 16, j0, j0 + 11, 0, 2, SM_TIMBER_LIGHT)
        box(ground, i0 + 1, i0 + 15, j0 + 1, j0 + 10, 2, 2, lambda i, j, k: IB_SOIL if j % 4 < 2 else IB_SOIL_LIGHT)
    for n in range(8):  # cabbages
        cabbage(crops, 10 + n % 4 * 3.7, -18 + n // 4 * 6, 3, 1.9)
    for n in range(21):  # carrots: orange shoulders and green plumes
        i, j = -21 + n % 7 * 2, -19 + n // 7 * 4
        box(crops, i, i, j, j, 3, 3, IB_ORANGE)
        hang(crops, i, j, 6 + n % 2, 3 + n % 2, IL_LEAF_LIGHT if n % 3 else IL_LEAF)
        crops[(i + 1, j, 5 + n % 2)] = crops[(i - 1, j, 4 + n % 2)] = IL_LEAF
    for n in range(8):  # tomatoes on sticks
        i, j = 9 + n % 4 * 4, -3 + n // 4 * 5
        box(crops, i, i, j, j, 3, 14, SM_TIMBER_LIGHT)
        for m in range(9):
            a = m * 2.4 + n
            x, y = i + round(math.cos(a)), j + round(math.sin(a))
            box(crops, x, x, y, y, 4 + m, 5 + m, IL_LEAF if m % 2 else IL_LEAF_DARK)
            if m % 3 == 1:
                box(crops, i + round(math.cos(a) * 1.6), i + round(math.cos(a) * 1.6), j - 1, j - 1, 4 + m, 5 + m, IL_RED)
    for i, j, r in ((-20, 12, 2.4), (-13, 17, 2.9), (-19, 18, 1.8), (-11, 11.5, 2)):  # pumpkins
        pumpkin(crops, i, j, 3, r)
    tube(crops, [(-20, 14, 3.5, .5), (-16, 14, 3.5, .5), (-13, 13, 3.5, .5), (-8, 15, 3.5, .5)], lambda i, j, k: IL_LEAF)
    for n in range(6):
        box(crops, -20 + n * 2, -19 + n * 2, 14 + n % 2 * 2, 15 + n % 2 * 2, 4, 4, IL_LEAF_LIGHT if n % 2 else IL_LEAF)
    for n in range(8):  # sunflowers at the back
        i, j = 9 + n % 4 * 4, 12 + n // 4 * 5
        h = 12 + (n * 5) % 4 + n // 4 * 4
        box(crops, i, i, j, j, 3, h, IL_LEAF)
        box(crops, i - 1, i, j, j, 7, 7, IL_LEAF_LIGHT)
        box(crops, i, i + 1, j, j, 10, 10, IL_LEAF_LIGHT)
        box(crops, i - 1, i + 1, j - 1, j - 1, h - 1, h + 1, IL_YELLOW)
        crops[(i, j - 2, h)] = SM_LEATHER_DARK
    # the scarecrow stands between the pumpkins and the carrots
    man = {}
    box(man, -15, -14, 0, 1, 2, 18, SM_TIMBER)
    box(man, -23, -6, 0, 1, 13, 14, SM_TIMBER)
    box(man, -18, -11, -1, 2, 7, 15, lambda i, j, k: SM_CLOTH_DARK if i % 4 == 0 or k % 4 == 0 else SM_CLOTH)
    for i0, i1 in ((-22, -19), (-10, -7)):
        box(man, i0, i1, -1, 2, 12, 15, SM_CLOTH)
    for i in (-24, -23, -6, -5):
        box(man, i, i, 0, 1, 12 + i % 2, 15 - i % 2, IB_STRAW)
    for i in range(-18, -10, 2):
        box(man, i, i, -1, 2, 5 + i // 2 % 2, 6, IB_STRAW)
    box(man, -17, -12, -2, 3, 16, 21, IB_SAIL)
    for i in (-16, -13):
        man[(i, -3, 19)] = SM_COAL
    box(man, -15, -14, -3, -3, 17, 17, IL_RED_DARK)
    box(man, -19, -10, -4, 5, 22, 22, IB_STRAW)
    box(man, -17, -12, -2, 3, 23, 25, IB_STRAW)
    box(man, -17, -12, -2, 3, 23, 23, IL_RED)
    fence = garden_fence(False)
    return parts(Ground=ground, Crops=crops, Scarecrow=man, Fence=fence)


def garden_ruin():
    ground, crops = {}, {}
    for n, (i0, j0) in enumerate(BEDS):
        box(ground, i0, i0 + 16, j0, j0 + 11, 0, 1, old_wood)
        box(ground, i0 + 1, i0 + 15, j0 + 1, j0 + 10, 1, 1, lambda i, j, k: SM_MOSS if wave(i, j, 0, .7) > .2 else (IB_SOIL if j % 4 < 2 else SM_MOSS_DARK))
        for p in [p for p in ground if i0 <= p[0] <= i0 + 16 and j0 <= p[1] <= j0 + 11 and wave(p[0], p[1], n, .5) < -1.5]:
            del ground[p]
    for p in [(i, j, 0) for i in range(-5, 5) for j in range(-25, 25) if wave(i, j, 0, .6) < 0]:
        ground[p] = SM_MOSS if wave(*p) > 0 else SM_STONE_DARK
    for n in range(44):  # tall weeds and thistles
        i, j = -23 + (n * 37) % 47, -22 + (n * 29) % 45
        if -6 <= i <= 5 and n % 3:
            continue
        h = 4 + (n * 7) % 8
        for m in range(3):
            a = h - m * 2
            if a > 0:
                hang(crops, i + m % 2, j + m // 2, a + 1, a, (SM_MOSS, IL_DRY, SM_MOSS_DARK, IL_DRY_LIGHT)[(n + m) % 4])
        if n % 6 == 0:
            box(crops, i, i, j, j, h + 2, h + 2, IL_PURPLE)
    for n in range(5):  # dead sticks
        i, j = 9 + n * 3, 12 + n % 2 * 5
        tube(crops, [(i, j, 1, .5), (i + 1, j, 9 + n % 3, .5)], old_wood)
        box(crops, i, i + 2, j - 1, j - 1, 9 + n % 3, 10 + n % 3, IL_OLD_DARK)
    pumpkin(crops, -13, 16, 1, 2.6)
    for p in [p for p in crops if crops[p] in (IB_ORANGE, IB_ORANGE_DARK)]:
        crops[p] = IL_OLD if wave(*p) > 0 else IB_ORANGE_DARK
    man = {}  # the scarecrow hangs askew
    tube(man, [(-14, 0, 1, 1), (-18, -1, 17, 1)], old_wood)
    tube(man, [(-25, -1, 15, .9), (-9, -1, 9, .9)], old_wood)
    for k in range(6, 14):
        x = round(-14.5 - k * .25)
        for i in range(x - 3, x + 4):
            if wave(i, 0, k) > -1.4 and not (k < 8 and i % 3 == 0):
                box(man, i, i, -2, 1, k, k, SM_CLOTH_DARK)
    box(man, -21, -16, -4, 1, 15, 19, IB_SAIL_DARK)
    for i in (-20, -17):
        man[(i, -5, 17)] = SM_COAL
    box(man, -13, -4, -14, -6, 2, 2, IL_DRY)  # his hat blew off
    box(man, -11, -6, -12, -8, 3, 4, IL_DRY)
    fence = garden_fence(True)
    make_old(fence, 1.7)
    return parts(Ground=ground, Crops=crops, Scarecrow=man, Fence=fence)


# --- Greenhouse: 11.2 wide, 8.8 deep; ridge along Y, door in front --------------------------------------
def glass_roof(i):
    return 17 + (15 - abs(i + .5)) * .6


def greenhouse_shell(frame_color):
    base, frame, glass = {}, {}, {}
    brick = masonry(SM_BRICK_LIGHT, SM_BRICK, SM_BRICK_DARK, SM_SEAM, 5, 3)
    box(base, -14, 13, -11, 10, 0, 0, lambda i, j, k: SM_STONE_DARK if (i + j // 5 * 3) % 7 == 0 or j % 5 == 0 else SM_STONE)
    for i in range(-14, 14):
        for j in range(-11, 11):
            if i in (-14, 13) or j in (-11, 10):
                door = j == -11 and -6 <= i <= 5
                if not door:
                    for k in range(1, 5):
                        base[(i, j, k)] = brick(i, j, k)
                for k in range(5 if not door else 17, round(glass_roof(i)) if j in (-11, 10) else 17):
                    a = i if j in (-11, 10) else j
                    post = i in (-14, 13) and j in (-11, 10) or (a + 1) % 7 == 0 or k in (5, 16)
                    (frame if post else glass)[(i, j, k)] = frame_color if post else IB_GLASS
    for i in (-7, 6):
        box(frame, i, i, -12, -11, 1, 17, frame_color)
    box(frame, -7, 6, -12, -11, 17, 17, frame_color)
    for i in range(-15, 15):
        k = round(glass_roof(i))
        for j in range(-12, 12):
            bar = (j + 5) % 7 == 0 or j in (-12, 11) or i in (-15, 14, -1, 0)
            (frame if bar else glass)[(i, j, k)] = frame_color if bar else IB_GLASS
            if i in (-8, 7):  # close the steps
                (frame)[(i, j, k)] = frame_color
    return base, frame, glass


def plant_pot(vox, i, j, k, n):
    box(vox, i, i + 1, j, j + 1, k, k + 1, SM_COPPER if n % 2 else SM_BRICK)
    h = 2 + n % 3
    box(vox, i, i + 1, j, j + 1, k + 2, k + 1 + h, (IL_LEAF, IL_LEAF_LIGHT, IL_PINE_LIGHT)[n % 3])
    vox[(i + n % 2, j, k + 2 + h)] = (IL_PINK, IL_YELLOW, IL_PURPLE, IL_RED)[n % 4]
    vox[(i - 1, j + 1, k + 2 + n % 2)] = IL_LEAF


def greenhouse():
    base, frame, glass = greenhouse_shell(IL_WHITE)
    plants = {}
    for s in (-12, 8):  # shelves on both sides
        for j in (-9, 8):
            box(plants, s, s, j, j, 1, 6, SM_TIMBER_DARK)
            box(plants, s + 3, s + 3, j, j, 1, 6, SM_TIMBER_DARK)
        box(plants, s, s + 3, -9, 8, 7, 7, SM_TIMBER_LIGHT)
        box(plants, s, s + 3, -9, 8, 3, 3, SM_TIMBER)
        for n, j in enumerate(range(-8, 8, 4)):
            plant_pot(plants, s + 1 + n % 2, j, 8, n + (s > 0) * 5)
            plant_pot(plants, s + 1, j + 1, 4, n + 2) if n % 2 else cabbage(plants, s + 2, j + 2, 4, 1.5)
    box(plants, -5, 4, 7, 8, 1, 5, SM_TIMBER_LIGHT)  # a lemon tree at the back
    box(plants, -1, 0, 7, 8, 6, 11, bark)
    ellipsoid(plants, (0, 6, 14), (5, 3.4, 3.6), patches(IL_LEAF_LIGHT, IL_LEAF, IL_LEAF_DARK, .8))
    for i, j, k in ((-4, 4, 13), (1, 3, 12), (3, 4, 15), (-1, 2, 15)):
        box(plants, i, i + 1, j, j, k, k + 1, IL_YELLOW)
    for n, j in enumerate((-6, 1)):
        hanging_lantern(plants, -1, j, 25)
    return parts(Base=base, Frame=frame, Glass=glass, Plants=plants)


def greenhouse_ruin():
    base, frame, glass = greenhouse_shell(SM_RUST)
    make_old(base, .8)
    for p in list(base):
        if p[2] > 2 + 2 * math.sin(p[0] * .5 + p[1] * .7):
            del base[p]
    for p in list(frame):
        i, j, k = p
        if (i > 3 and k > 12 + 4 * math.sin(j * .5)) or (k > 17 and wave(i, j, k, .6) < -.9):
            del frame[p]
        elif wave(i, j, k) > .9:
            frame[p] = SM_MOSS
        elif (i + j + k) % 5 == 0:
            frame[p] = SM_RUST_LIGHT
    for p in list(glass):
        i, j, k = p
        if i > 0 or wave(i // 4, j // 4, k // 4, 2) < .9 or (i + j + k) % 9 == 0:
            del glass[p]
    plants = {}
    for n in range(9):  # climbers took over
        i = -13 + (n * 7) % 20
        hang(plants, i, -12 if n % 2 else 11, 15 - n % 4, 8 + (n * 3) % 7, SM_MOSS if n % 3 else SM_MOSS_DARK)
    ellipsoid(plants, (-6, 3, 3), (5, 5, 5), patches(SM_MOSS, SM_MOSS_DARK, IL_PINE_DARK))
    for n in range(8):
        i, j = 2 + (n * 5) % 11, -8 + (n * 7) % 16
        box(plants, i, i + 2, j, j, 1, 1, SM_RUST if n % 2 else IB_GLASS)
    tube(plants, [(12, -6, 1.5, 1), (4, 0, 12, 1)], lambda i, j, k: SM_RUST)
    weeds(plants, 18, 12, 9)
    return parts(Base=base, Frame=frame, Glass=glass, Plants=plants)


ROLES = [
    ("KeeperHouseRuin", keeper_house_ruin, WOOD), ("KeeperHouse", keeper_house, WOOD),
    ("BoathouseRuin", boathouse_ruin, WOOD), ("Boathouse", boathouse, WOOD),
    ("SunkenWreck", sunken_wreck, WOOD), ("Sailboat", sailboat, WOOD), ("BoatJetty", boat_jetty, WOOD),
    ("GardenRuin", garden_ruin, FINE), ("Garden", garden, FINE), ("GreenhouseRuin", greenhouse_ruin, WOOD), ("Greenhouse", greenhouse, WOOD),
]
