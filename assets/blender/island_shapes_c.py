# The lobby island, block 3: the radio tower (mast and hut), the arsenal (you can walk in; the weapons on
# the racks are the real weapon models, see LobbyModels), the campfire plaza and the cliff cannon, each
# abandoned and restored. Front is -Y, Roblox x = -i. A model stands on its lowest voxel. The invisible
# blocks you walk against: tools/generate_lobby.py. Uses only colours of IslandB (plus glowing ones), so
# no new texture is needed.
import math

import voxel_kit as kit
from island_shapes_a import bark, old_wood, rope, tube, wave, weeds
from island_shapes_b import crate, hanging_lantern, make_old, parts, ring, stone
from smithy_shapes import barrel, flagstones, floor_planks, slates, timber
from voxel_kit import box, ellipsoid, hang

globals().update(kit.COLORS)

WOOD = 0.4
MAST = 0.5


def moved(vox, di, dj, dk=0):
    return {(i + di, j + dj, k + dk): c for (i, j, k), c in vox.items()}


def rust(i, j, k):
    return SM_MOSS if wave(i, j, k) > 1.9 else (SM_RUST_LIGHT if wave(i, j, k) > .5 else SM_RUST)


def rubble(vox, count, wide, deep, k0=1, colors=None):
    colors = colors or (SM_STONE, SM_STONE_LIGHT, SM_STONE_DARK, SM_MOSS)
    for n in range(count):
        i, j = round(wide * math.sin(n * 2.4 + .5)), round(deep * math.cos(n * 1.7))
        box(vox, i, i + 1 + n % 2, j, j + 1, k0, k0 + n % 2, colors[n % len(colors)])


def polar(angle, r):
    a = math.radians(angle)
    return math.cos(a) * r, math.sin(a) * r


# --- Radio tower: the mast, 7 studs wide at its foot, 40 high -------------------------------------------
JOINTS = (0, 12, 23, 33, 42, 50, 57, 63, 68)


def mast_width(k):
    return 7 - 5.6 * k / 68


def lattice(vox, sections, color, place=lambda a, b, k: (a, b, k)):
    """Four legs with crosses between them; `place` turns it (the fallen mast lies down)."""
    def line(p, q, c):
        tube(vox, [(*place(*p), .6), (*place(*q), .6)], c if callable(c) else lambda i, j, k: c)
    for n in sections:
        k0, k1 = JOINTS[n], JOINTS[n + 1]
        w0, w1 = mast_width(k0), mast_width(k1)
        c = color(n)
        corners = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
        for m, (a, b) in enumerate(corners):
            e, f = corners[(m + 1) % 4]
            line((a * w0, b * w0, k0), (a * w1, b * w1, k1), c)
            if n < 4:
                line((a * (w0 - 1), b * w0, k0), (a * (w1 - 1), b * w1, k1), c)
            line((a * w1, b * w1, k1), (e * w1, f * w1, k1), c)
            if n < 6:
                line((a * w0, b * w0, k0), (e * w1, f * w1, k1), c)
                line((e * w0, f * w0, k0), (a * w1, b * w1, k1), c)


def dish(vox, ci, ck, r, back):
    for i in range(-r, r + 1):
        for k in range(-r, r + 1):
            d = math.hypot(i, k)
            if d <= r + .3:
                j = back - round(3 * (d / r) ** 2)
                vox[(ci + i, j, ck + k)] = IL_RED if d > r - .8 else IL_WHITE
                if d > r * .5:
                    vox[(ci + i, j + 1, ck + k)] = SM_IRON
    box(vox, ci, ci, back - 7, back - 1, ck, ck, SM_IRON_DARK)
    box(vox, ci - 1, ci + 1, back - 8, back - 7, ck - 1, ck + 1, SM_BRASS)
    box(vox, ci - 1, ci + 1, back + 1, 0, ck, ck + 1, SM_IRON_DARK)


def radio_mast():
    frame, gear = {}, {}
    lattice(frame, range(8), lambda n: IL_WHITE if n % 2 else IL_RED)
    for a in (-7, 6):  # stone feet
        for b in (-7, 6):
            box(frame, a - 1, a + 1, b - 1, b + 1, 0, 2, SM_STONE)
    for k in range(2, 34):  # ladder up to the platform
        w = round(mast_width(k))
        for i in (-2, 1):
            gear[(i, -w - 1, k)] = SM_IRON_LIGHT
        if k % 3 == 0:
            box(gear, -1, 0, -w - 1, -w - 1, k, k, SM_IRON_LIGHT)
    box(gear, -7, 6, -7, 6, 34, 34, lambda i, j, k: SM_TIMBER_DARK if i % 4 == 0 else SM_TIMBER_LIGHT)
    box(gear, -2, 1, -7, -5, 34, 34, SM_TIMBER_DARK)
    for i in range(-7, 7):
        for j in range(-7, 7):
            if i in (-7, 6) or j in (-7, 6):
                if (i in (-7, 6) and j in (-7, -1, 6)) or (j in (-7, 6) and i in (-7, -3, 2, 6)):
                    box(gear, i, i, j, j, 35, 37, SM_IRON)
                if not (j == -7 and -3 < i < 2):
                    gear[(i, j, 38)] = SM_BRASS
    dish(gear, 0, 48, 7, -6)  # looks out over the island and the sea
    dish(gear, 4, 60, 4, -4)
    box(gear, -1, 0, -1, 0, 68, 74, SM_IRON_LIGHT)
    for k, r in ((70, 5), (73, 3)):
        box(gear, -r, r - 1, 0, 0, k, k, SM_IRON_LIGHT)
    box(gear, -2, 1, -2, 1, 75, 75, SM_IRON_DARK)
    box(gear, -2, 1, -2, 1, 76, 79, IC_BEACON_GLOW)
    box(gear, -2, 1, -2, 1, 80, 80, SM_IRON_DARK)
    for i, j in ((-8, -8), (7, 7)):  # red lamps on the platform
        box(gear, i, i, j, j, 34, 37, SM_IRON_DARK)
        box(gear, i, i, j, j, 38, 39, IC_BEACON_GLOW)
    # the generator under it
    box(gear, -4, 3, -2, 3, 0, 0, SM_STONE_DARK)
    box(gear, -4, 3, -2, 3, 1, 5, lambda i, j, k: SM_IRON_DARK if i in (-4, 3) or k == 5 else (SM_COPPER if k % 2 else SM_BRASS))
    box(gear, -2, -1, 0, 1, 6, 9, SM_IRON)
    return parts(Frame=frame, Gear=gear)


def radio_mast_ruin():
    frame, gear = {}, {}
    lattice(frame, (0, 1), lambda n: rust)
    for p in [p for p in frame if p[2] > 15 + 4 * math.sin(p[0] * .6 + 1) + (5 if p[0] < 0 else -3)]:
        del frame[p]
    for a in (-7, 6):
        for b in (-7, 6):
            box(frame, a - 1, a + 1, b - 1, b + 1, 0, 2, lambda i, j, k: SM_MOSS if wave(i, j, k) > .8 else SM_STONE_DARK)
    fallen = {}  # the upper half fell over, behind the hut
    lattice(fallen, (3, 4, 5, 6), lambda n: rust, lambda a, b, k: (k - 24, 7 + a * .9, 3.4 + b * .9))
    frame.update({p: c for p, c in fallen.items() if p[2] >= 0})
    for i in range(-5, 6):  # the dish, fallen on its edge
        for k in range(-5, 6):
            if math.hypot(i, k) <= 5.3 and not (i > 1 and k > 1):
                gear[(i - 3, -10 - round(i * i / 14), k + 4)] = IL_SHADE if wave(i, 0, k) < .3 else SM_RUST
    tube(gear, [(0, -2, 1, 1), (10, 3, 1, 1)], rust)
    for n, i in enumerate((-7, 6, -7, 6, -3, 2, 5)):
        hang(gear, i, -8, 8 + n % 5, 4 + n % 4, SM_MOSS if n % 2 else SM_MOSS_DARK)
    rubble(gear, 8, 9, 8, 0, (SM_RUST, SM_STONE_DARK, SM_MOSS))
    weeds(gear, 22, 11, 10, 0)
    return parts(Frame=frame, Gear=gear)


# --- Radio hut: 7.2 wide, 6.4 deep, open door ---------------------------------------------------------
def hut_roof(i):
    return 20 + round((11 - abs(i + .5)) * .5)


def hut_shell():
    floor, walls = {}, {}
    box(floor, -9, 8, -8, 7, 0, 0, floor_planks)
    st = stone()

    def skin(i, j, k):
        if k <= 3:
            return st(i, j, k)
        return IB_NAVY_DARK if k % 4 == 0 else IB_NAVY
    for i in range(-9, 9):
        for j in range(-8, 8):
            if -8 <= i <= 7 and -7 <= j <= 6:
                continue
            for k in range(1, hut_roof(i)):
                if not (j == -8 and -3 <= i <= 2 and k <= 16):
                    walls[(i, j, k)] = skin(i, j, k)
    for i in (-9, 8):
        for j in (-8, 7):
            box(walls, i, i, j, j, 4, 19, IL_WHITE)
    for i in (-4, 3):
        box(walls, i, i, -9, -8, 1, 17, IL_WHITE)
    box(walls, -4, 3, -9, -8, 17, 17, IL_WHITE)
    return floor, walls


def radio_hut():
    floor, walls = hut_shell()
    for i in (-9, 8):
        for j in range(-4, 4):
            for k in range(8, 15):
                walls[(i, j, k)] = IL_WHITE if j in (-4, 0, 3) or k in (8, 14) else SM_WINDOW_GLOW
    roof = {}
    for i in range(-11, 11):
        box(roof, i, i, -10, 9, hut_roof(i), hut_roof(i), lambda i, j, k: slates(j, i, k))
        box(roof, i, i, -10, 9, hut_roof(i) - 1, hut_roof(i) - 1, SM_TIMBER_DARK)
        for j in (-10, 9):
            roof[(i, j, hut_roof(i) + 1)] = IL_WHITE
    box(roof, -1, 0, -10, 9, 26, 26, SM_SLATE_LIGHT)
    box(roof, 5, 5, 4, 4, 23, 34, SM_IRON_LIGHT)  # a small aerial
    for k in (29, 32):
        box(roof, 2, 8, 4, 4, k, k, SM_IRON_LIGHT)
    gear = {}
    for i in range(-3, 3):  # a round sign above the door
        for k in range(18, 24):
            d = math.hypot(i + .5, k - 20.5)
            if d < 3.1:
                gear[(i, -9, k)] = SM_BRASS if d > 2.2 else (IL_WHITE if d > 1 else IL_RED)
    box(gear, -7, 6, 2, 6, 7, 7, SM_TIMBER_LIGHT)  # table with the radio
    for i in (-7, 6):
        box(gear, i, i, 2, 2, 1, 6, SM_TIMBER_DARK)
    box(gear, -4, 3, 4, 6, 8, 14, lambda i, j, k: SM_BRASS if i in (-4, 3) or k in (8, 14) else SM_TIMBER_DARK)
    box(gear, -3, -1, 3, 3, 10, 12, IC_DIAL_GLOW)
    for k in (9, 11, 13):
        gear[(1, 3, k)] = IL_RED if k == 11 else SM_BRASS
        gear[(2, 3, k)] = IL_WHITE
    box(gear, 5, 6, 3, 5, 8, 8, IB_SAIL)  # notes and a lamp
    box(gear, -6, -6, 4, 4, 8, 9, SM_BRASS)
    box(gear, -7, -5, 3, 5, 10, 11, IL_LEAF_DARK)
    box(gear, -5, 4, 6, 6, 15, 18, lambda i, j, k: IB_SAIL if i in (-5, 4) or k in (15, 18) else (IB_LAND if math.sin(i * 1.1 + k) > .4 else IB_SEA))
    box(gear, -2, 1, -2, 0, 4, 4, IL_RED)  # stool
    for i in (-2, 1):
        for j in (-2, 0):
            box(gear, i, i, j, j, 1, 3, SM_TIMBER_DARK)
    hanging_lantern(gear, 0, -4, 24)
    hanging_lantern(gear, -7, -10, 18)
    box(gear, -7, -7, -10, -8, 19, 19, SM_IRON_DARK)
    crate(gear, 5, -13, 0, 4)
    return parts(Floor=floor, Walls=walls, Roof=roof, Gear=gear)


def radio_hut_ruin():
    floor, walls = hut_shell()
    for p in list(walls):
        i, j, k = p
        if k > 13 + 5 * math.sin(i * .5 + j * .4) - (6 if i > 2 else 0) + (3 if j > 5 else 0):
            del walls[p]
        elif walls[p] in (IB_NAVY, IB_NAVY_DARK):
            walls[p] = IB_NAVY_DARK if wave(*p) > .5 else old_wood(*p)
    make_old(floor, .8)
    make_old(walls, 1.3)
    gear = {}
    for n in range(14):  # the roof slid down at one side
        i = 2 + n
        for j in range(-9, 8):
            if wave(i, j, 3, .7) > -1.2:
                gear[(i, j, max(1, 15 - n))] = SM_MOSS if wave(i, j, 0) > .8 else slates(j, i, 0)
    tube(gear, [(-8, 4, 16, 1.1), (6, -2, 2, 1.1)], old_wood)
    box(gear, -5, 1, 4, 6, 1, 1, old_wood)
    box(gear, -5, -1, 3, 5, 2, 6, lambda i, j, k: SM_RUST if i in (-5, -1) or k in (2, 6) else SM_COAL_LIGHT)
    tube(gear, [(-8, -9.5, 5, .8), (5, -9.5, 11, .8)], old_wood)
    tube(gear, [(-7, -9.5, 12, .8), (5, -9.5, 5, .8)], old_wood)
    for n, j in enumerate(range(-7, 8, 2)):
        hang(gear, -10, j, 9 + n * 3 % 7, 5 + n % 4, SM_MOSS if n % 3 else SM_MOSS_LIGHT)
    rubble(gear, 8, 7, 6, 1, (SM_SLATE, SM_STONE_DARK, IL_OLD))
    weeds(gear, 14, 7, 6)
    return parts(Floor=floor, Walls=walls, Gear=gear)


# --- Arsenal: a small stone fort, 13.6 wide, 12 deep; inside 28 x 24 voxels -------------------------------
A_I, A_J = (-17, 16), (-15, 14)


def arsenal_shell():
    floor, walls = {}, {}
    box(floor, *A_I, *A_J, 0, 0, flagstones)
    box(floor, -6, 5, -18, -16, 0, 0, SM_STONE)
    st = stone()
    for i in range(A_I[0], A_I[1] + 1):
        for j in range(A_J[0], A_J[1] + 1):
            if -14 <= i <= 13 and -12 <= j <= 11:
                continue
            edge = i in A_I or j in A_J
            for k in range(1, 30 if edge else 27):
                if j < -12 and (abs(i + .5) < 5 and k <= 14 or math.hypot(i + .5, k - 14) < 5):  # arched door
                    continue
                walls[(i, j, k)] = SM_STONE_DARK if k in (25, 26) and edge else st(i, j, k)
            if edge and (i + j) % 8 < 4:  # battlements
                box(walls, i, i, j, j, 30, 32, SM_STONE)
                walls[(i, j, 33)] = SM_STONE_LIGHT
    for i0 in (-18, 14):  # corner towers
        for j0 in (-16, 12):
            box(walls, i0, i0 + 3, j0, j0 + 3, 1, 34, st)
            box(walls, i0 - 1, i0 + 4, j0 - 1, j0 + 4, 1, 3, SM_STONE_DARK)
            box(walls, i0 - 1, i0 + 4, j0 - 1, j0 + 4, 33, 34, SM_STONE_DARK)
    for p in [p for p in walls if -14 <= p[0] <= 13 and -12 <= p[1] <= 11]:
        del walls[p]  # the feet of the towers do not come inside
    for p in [p for p in walls if p[1] == -15 and 5 <= math.hypot(p[0] + .5, max(p[2] - 14, 0)) < 6.6]:
        walls[p] = SM_STONE_LIGHT
        walls[(p[0], -16, p[2])] = SM_STONE_LIGHT
    return floor, walls


def rifle(vox, i, j, k, metal, wood):
    """An old rifle on the rack of the ruin."""
    box(vox, i, i + 4, j, j, k, k, metal)
    box(vox, i + 5, i + 7, j, j, k - 1, k, wood)


def racks_for(color, dark):
    vox = {}
    box(vox, -13, 12, 11, 11, 3, 20, lambda i, j, k: dark if i % 5 == 0 else color)
    for k in (2, 21):
        box(vox, -14, 13, 10, 11, k, k, dark)
    for i0, i1 in ((-14, -13), (13, 12)):
        box(vox, i0, i0, -7, 8, 3, 20, lambda i, j, k: dark if j % 5 == 0 else color)
        for k in (2, 21):
            box(vox, min(i0, i1), max(i0, i1), -8, 9, k, k, dark)
    return vox


def arsenal():
    floor, walls = arsenal_shell()
    roof, gear = {}, {}
    box(roof, -14, 13, -12, 11, 26, 26, SM_STONE_DARK)
    box(roof, -14, 13, -12, 11, 25, 25, lambda i, j, k: SM_TIMBER_DARK if i % 4 == 0 else SM_TIMBER)
    for j in (-6, 4):
        box(roof, -14, 13, j, j + 1, 23, 24, timber)
    for i in (-11, 10):  # slits with light
        box(walls, i - 1, i + 1, -16, -15, 8, 17, SM_STONE_DARK)
        box(walls, i, i, -16, -12, 9, 16, SM_WINDOW_GLOW)
    for j in (-10, 10):
        for i in (A_I[0], A_I[1] - 2):
            box(walls, i, i + 2, j, j, 9, 16, SM_WINDOW_GLOW)
    for i0 in (-12, 6):  # the doors, open against the wall
        box(gear, i0, i0 + 5, -17, -17, 1, 6, lambda i, j, k: SM_IRON if k == 4 else (SM_TIMBER_DARK if i % 3 == 0 else SM_TIMBER))
        box(gear, i0, i0 + 5, -18, -18, 4, 4, SM_IRON_LIGHT)
    for s in (-1, 1):  # crossed sabres behind a shield with a brass anchor
        tube(gear, [(s * 8, -16.5, 21, .8), (-s * 7, -16.5, 33, .8)], lambda i, j, k: SM_IRON_LIGHT if k > 23 else SM_BRASS)
    for i in range(-5, 5):
        low = 21 + max(0, abs(i + .5) - 1) * .9
        for k in range(21, 33):
            if k >= low:
                gear[(i, -18, k)] = SM_BRASS if i in (-5, 4) or k == 32 or k < low + 1 else IL_RED
                gear[(i, -17, k)] = SM_TIMBER_DARK
    box(gear, -1, 0, -19, -19, 24, 30, SM_BRASS)
    for k in (24, 29):
        box(gear, -3, 2, -19, -19, k, k, SM_BRASS)
    for i in (-3, 2):
        gear[(i, -19, 25)] = SM_BRASS
    for i0 in (-18, 15):  # banners on the corner towers
        box(gear, i0 - 1, i0 + 3, -18, -18, 29, 29, SM_BRASS)
        for i in range(i0, i0 + 3):
            box(gear, i, i, -18, -18, 14 + (i != i0 + 1), 28, lambda i, j, k: IL_WHITE if k % 7 == 0 else (IL_RED if i == i0 + 1 else IL_RED_DARK))
    racks = racks_for(SM_TIMBER, SM_TIMBER_DARK)
    box(racks, -13, 12, 8, 10, 5, 5, SM_TIMBER_LIGHT)  # a shelf for the short weapons
    box(racks, -13, -11, -7, 7, 5, 5, SM_TIMBER_LIGHT)
    box(racks, 10, 12, -7, 7, 5, 5, SM_TIMBER_LIGHT)
    for k in (10, 15):  # two brass hooks under every long weapon
        for i in (-9, -4, 3, 8):
            box(racks, i, i, 8, 10, k, k, SM_BRASS)
            racks[(i, 8, k + 1)] = SM_BRASS
        for j in (-2, 3):
            for a, b, tip in ((-13, -11, -11), (10, 12, 10)):
                box(racks, a, b, j, j, k, k, SM_BRASS)
                racks[(tip, j, k + 1)] = SM_BRASS
    for i in range(-7, 7):  # rug
        for j in range(-9, 5):
            d = max(abs(i + .5), abs(j + 2.5)) / 7
            gear[(i, j, 1)] = SM_BRASS if .75 < d < .9 else (IL_RED_DARK if d >= .9 else IL_RED)
    crate(gear, -13, -12, 1, 4, SM_TIMBER_LIGHT, SM_IRON)  # ammunition and a keg
    crate(gear, -12, -11, 6, 2, IB_NAVY, SM_IRON)
    keg = {}
    barrel(keg, 0, 0, 2.6, 7, False)
    gear.update(moved(keg, 10, -9))
    box(gear, 8, 11, -11, -8, 7, 7, SM_BRASS)
    hanging_lantern(gear, 0, -2, 24)
    for i in (-8, 7):  # lanterns beside the door
        box(gear, i, i, -19, -16, 19, 19, SM_IRON_DARK)
        hanging_lantern(gear, i, -19, 18)
    return parts(Floor=floor, Walls=walls, Roof=roof, Racks=racks, Gear=gear)


def arsenal_ruin():
    floor, walls = arsenal_shell()
    for p in list(walls):
        i, j, k = p
        top = 15 + 5 * math.sin(i * .35 + 2) + 4 * math.sin(j * .5 + i * .2)
        if i < -12 and j > 8:
            top += 16
        if i > 8 and j < 4:
            top -= 8
        if k > max(2, top):
            del walls[p]
    make_old(walls, 1.0)
    make_old(floor, .7)
    gear = {}
    racks = racks_for(SM_TIMBER, SM_TIMBER_DARK)
    for p in [p for p in racks if p[2] > 11 + 4 * math.sin(p[0] * .7 + p[1] * .5) or wave(*p, .6) < -1.7]:
        del racks[p]
    make_old(racks, 1.3)
    rifle(racks, -11, 10, 9, SM_RUST, IL_OLD_DARK)
    rifle(racks, 1, 10, 5, SM_RUST_LIGHT, IL_OLD_DARK)
    tube(gear, [(-13, 2, 20, 1.2), (8, -3, 2, 1.2)], old_wood)  # beams that came down
    tube(gear, [(-2, 10, 18, 1.1), (3, -8, 2, 1.1)], old_wood)
    box(gear, -5, 4, -27, -19, 0, 0, lambda i, j, k: SM_RUST if j in (-25, -21) else old_wood(i, j, k))  # the door
    crate(gear, 4, 2, 1, 5, IL_OLD, IL_OLD_DARK)
    for p in [p for p in gear if p[0] > 6 and p[2] > 4 and 2 <= p[1] <= 7]:
        del gear[p]
    for k in range(1, 4):  # a pile of rusty balls
        box(gear, -11 + k, -5 - k, -9 + k, -3 - k, k, k, rust)
    tops = {}
    for (i, j, k) in walls:
        tops[(i, j)] = max(k, tops.get((i, j), 0))
    for n, i in enumerate(range(-13, 14, 2)):  # ivy
        k = tops.get((i, -15), 0)
        if k > 6 and not -7 < i < 6:
            hang(gear, i, -16, k, 3 + (n * 5) % (k - 3), SM_MOSS if n % 3 else SM_MOSS_DARK)
    for n, j in enumerate(range(-11, 12, 2)):
        for i, side in ((-17, -18), (16, 17)):
            k = tops.get((i, j), 0)
            if k > 6 and (n + (i > 0)) % 3:
                hang(gear, side, j, k, 3 + (n * 7) % (k - 3), SM_MOSS if n % 2 else SM_MOSS_LIGHT)
    rubble(gear, 18, 11, 10)
    weeds(gear, 24, 12, 10)
    front = {}
    weeds(front, 12, 15, 3, 0)
    gear.update(moved(front, 0, -21))
    return parts(Floor=floor, Walls=walls, Racks=racks, Gear=gear)


# --- Campfire plaza: round, 17.6 across ------------------------------------------------------------------
PLAZA = 22


def plaza_floor(i, j):
    """Rings of stones around a compass rose."""
    x, y = i + .5, j + .5
    r, a = math.hypot(x, y), math.degrees(math.atan2(y, x)) % 360
    for length, shift, colors in ((17, 0, (IL_RED, IL_WHITE)), (12.5, 45, (SM_SLATE, SM_SLATE_LIGHT))):
        b = (a + shift) % 90
        # a point of the star: straight edges from (length, 0) to the corner between two points
        p = abs(math.cos(math.radians(b))), abs(math.sin(math.radians(b)))
        far, near = max(p) * r, min(p) * r
        if far / length + near / (length * .3) * .7 < 1:
            return colors[0 if b < 45 else 1]
    row = int(r // 4)
    if r % 4 < 1:
        return SM_STONE_DARK
    n = max(6, row * 7)
    if (a * n / 360) % 1 * 2 * math.pi * r / n < 1:
        return SM_STONE_DARK
    return (SM_STONE, SM_STONE_LIGHT, SM_STONE)[(int(a * n / 360) * 5 + row) % 3]


def fire_pit(vox, cold):
    for n in range(12):
        x, y = polar(n * 30, 5)
        if cold and n % 4 == 1:
            x, y = x * 1.7, y * 1.7
        c = (SM_STONE, SM_STONE_LIGHT, SM_STONE_DARK)[n % 3]
        ellipsoid(vox, (x, y, 2), (1.6, 1.6, 1.9), lambda i, j, k: SM_MOSS if cold and wave(i, j, k) > .6 else c)
    for i in range(-4, 4):
        for j in range(-4, 4):
            if math.hypot(i + .5, j + .5) < 4.2:
                vox[(i, j, 1)] = SM_ASH if cold and (i + j) % 3 else SM_COAL


def campfire():
    floor, fire, benches, lights = {}, {}, {}, {}
    for i in range(-PLAZA, PLAZA):
        for j in range(-PLAZA, PLAZA):
            r = math.hypot(i + .5, j + .5)
            if r <= PLAZA:
                floor[(i, j, 0)] = SM_SLATE_DARK if r > PLAZA - 1.5 else plaza_floor(i, j)
    fire_pit(fire, False)
    for n in range(6):  # logs
        x, y = polar(n * 60 + 15, 3.4)
        tube(fire, [(x, y, 1.6, 1), (x * .2, y * .2, 6, 1)], bark)
    for x, y, h in ((-1, -1, 8), (0, 0, 10), (1, -1, 7), (-1, 1, 9), (1, 1, 6), (-2, 0, 5), (0, -2, 5), (2, 0, 5), (0, 2, 6)):
        for k in range(2, h):
            fire[(x, y, k)] = SM_EMBER_GLOW if k < h * .6 else SM_FORGE_GLOW
    for angle in (90, 210, 330):  # tripod with a kettle
        x, y = polar(angle, 7.5)
        tube(fire, [(x, y, 1, .8), (0, 0, 19, .8)], lambda i, j, k: SM_IRON_DARK)
    box(fire, 0, 0, 0, 0, 15, 18, SM_IRON)
    ellipsoid(fire, (.5, .5, 13), (2.6, 2.6, 2.2), lambda i, j, k: SM_BRASS if k == 14 else SM_COPPER)
    for angle in (45, 135, 225, 315):  # half logs to sit on
        cx, cy = polar(angle, 13.5)
        dx, dy = polar(angle + 90, 5)
        log = {}
        tube(log, [(cx - dx, cy - dy, 4, 1.9), (cx + dx, cy + dy, 4, 1.9)], bark)
        benches.update({p: SM_TIMBER_LIGHT if p[2] == 4 else c for p, c in log.items() if p[2] <= 4})
        for s in (-.6, .6):
            x, y = round(cx + dx * s), round(cy + dy * s)
            box(benches, x - 1, x, y - 1, y, 1, 2, SM_TIMBER_DARK)
    x, y = polar(315, 13.5)  # a blanket on one of them, a mug on another
    for (i, j, k) in [p for p in benches if math.hypot(p[0] - x, p[1] - y) < 2.4 and p[2] >= 2]:
        benches[(i, j, k)] = IL_WHITE if (i - j) % 4 == 0 else IL_RED
    x, y = polar(45, 13.5)
    box(benches, round(x), round(x) + 1, round(y), round(y) + 1, 5, 6, IB_NAVY)
    posts = [polar(a, 20) for a in (45, 135, 225, 315)]
    for x, y in posts:  # strings of lamps
        i, j = round(x), round(y)
        box(lights, i - 1, i, j - 1, j, 1, 20, timber)
        box(lights, i - 2, i + 1, j - 2, j + 1, 1, 2, SM_STONE_DARK)
        box(lights, i - 2, i + 1, j - 2, j + 1, 21, 21, SM_COPPER)
    for n in range(4):
        (x0, y0), (x1, y1) = posts[n], posts[(n + 1) % 4]
        for s in range(57):
            t = s / 56
            i, j = math.floor(x0 + (x1 - x0) * t), math.floor(y0 + (y1 - y0) * t)
            k = round(20 - 4.6 * (1 - (2 * t - 1) ** 2))
            lights[(i, j, k)] = IL_ROPE_DARK
            if s % 8 == 4:
                box(lights, i, i, j, j, k - 2, k - 1, IL_LANTERN_GLOW)
    return parts(Floor=floor, Fire=fire, Benches=benches, Lights=lights)


def campfire_ruin():
    floor, gear = {}, {}
    for i in range(-PLAZA, PLAZA):
        for j in range(-PLAZA, PLAZA):
            r = math.hypot(i + .5, j + .5)
            if r <= PLAZA and wave(i, j, 0, .8) > -.9 + r * .06:
                c = plaza_floor(i, j)
                if c in (IL_RED, IL_WHITE, SM_SLATE, SM_SLATE_LIGHT):
                    c = IL_RED_DARK if c == IL_RED and wave(i, j, 3) > 0 else SM_STONE_DARK
                floor[(i, j, 0)] = SM_MOSS if wave(i, j, 0) > 1.5 else (SM_STONE_DARK if c == SM_STONE else c)
    fire_pit(gear, True)
    tube(gear, [(-3, 1, 2, 1), (4, -1, 3, 1)], lambda i, j, k: SM_COAL_LIGHT if (i + k) % 3 else SM_COAL)
    tube(gear, [(-15, -10, 2, 1.9), (-8, -14, 2, 1.9)], lambda i, j, k: SM_MOSS if k > 2 and wave(i, j, k) > -.4 else old_wood(i, j, k))
    tube(gear, [(9, 11, 2, 1.8), (13, 7, 1, 1.8)], lambda i, j, k: SM_MOSS if wave(i, j, k) > .5 else old_wood(i, j, k))
    x, y = polar(45, 20)
    box(gear, round(x) - 1, round(x), round(y) - 1, round(y), 0, 12, old_wood)
    tube(gear, [(-14, 14, 1, 1), (-3, 17, 1, 1)], old_wood)
    tube(gear, [(13, 14, 11, .6), (4, 16, 1, .6), (-6, 16, 1, .6)], rope)
    for n in range(4):
        box(gear, 10 - n * 4, 10 - n * 4, 15, 15, 0, 1, IL_SHADE)
    rubble(gear, 12, 17, 16, 0)
    weeds(gear, 46, 19, 19, 0)
    return parts(Floor=floor, Gear=gear)


# --- Cliff cannon: a round battery with a copper gun, aimed at the sea (-Y) --------------------------------
def battery(ruined):
    base = {}
    st = stone()
    for i in range(-21, 21):
        for j in range(-21, 21):
            r = math.hypot(i + .5, j + .5)
            if r > 20.5:
                continue
            box(base, i, i, j, j, 0, 1, SM_STONE_DARK if r > 18.6 else flagstones)
            if r > 17.2 and j < 4:
                if abs(i + .5) < 6:  # the opening for the gun
                    box(base, i, i, j, j, 2, 4, st)
                    continue
                box(base, i, i, j, j, 2, 6, st)
                if int((math.degrees(math.atan2(j + .5, i + .5)) + 360) // 12) % 2 == 0:
                    box(base, i, i, j, j, 7, 9, st)
                    base[(i, j, 10)] = SM_STONE_LIGHT
                else:
                    base[(i, j, 7)] = SM_STONE_LIGHT
    if ruined:
        for p in [p for p in base if p[2] > 1 and p[2] > 4 + 4 * math.sin(p[0] * .35 + 1) + 2 * math.sin(p[1] * .8)]:
            del base[p]
        for p in [p for p in base if p[2] == 1 and wave(p[0], p[1], 0) < -1.3]:
            del base[p]
        make_old(base, 1.0)
    return base


def gun_barrel(vox, rear, muzzle, color, band):
    """From `rear` to `muzzle` (i, j, k); thicker at the back, with rings and a black bore."""
    way = [muzzle[n] - rear[n] for n in range(3)]
    length = math.hypot(*way)
    way = [w / length for w in way]
    lo = [math.floor(min(rear[n], muzzle[n]) - 6) for n in range(3)]
    hi = [math.ceil(max(rear[n], muzzle[n]) + 6) for n in range(3)]
    for i in range(lo[0], hi[0]):
        for j in range(lo[1], hi[1]):
            for k in range(lo[2], hi[2]):
                q = (i + .5 - rear[0], j + .5 - rear[1], k + .5 - rear[2])
                along = sum(q[n] * way[n] for n in range(3))
                t = along / length
                if not 0 <= t <= 1:
                    continue
                d = math.sqrt(max(0, sum(c * c for c in q) - along * along))
                r, c = 4.7 - 1.5 * t, color
                if t < .05 or .22 < t < .28 or .52 < t < .58 or .79 < t < .84:
                    r, c = r + .7, band
                if t > .93:
                    r, c = 4.3, band
                if d > r or (t > .9 and d < 2.2):
                    continue
                vox[(i, j, k)] = SM_COAL if t > .86 and d < 2.2 else (c(i, j, k) if callable(c) else c)


def wheel(vox, i0, i1, j, k, r, wood, iron):
    for a in range(-r - 1, r + 2):
        for b in range(-r - 1, r + 2):
            d = math.hypot(a, b)
            if d <= r + .3 and (d > r - 2 or d < 1.5 or a == 0 or b == 0 or abs(a) == abs(b)):
                box(vox, i0, i1, j + a, j + a, k + b, k + b, iron if d > r - .8 else wood)


def cliff_cannon():
    base = battery(False)
    carriage, gun, gear = {}, {}, {}
    for i in range(-11, 11):  # iron turntable with a brass rim
        for j in range(-11, 11):
            r = math.hypot(i + .5, j + .5)
            if r <= 10.6:
                carriage[(i, j, 2)] = SM_BRASS if r > 9.3 else (SM_IRON_DARK if (i // 3 + j // 3) % 2 else SM_IRON)
    for i in (-7, 5):  # the cheeks, in steps
        for j in range(-8, 11):
            box(carriage, i, i + 1, j, j, 5, 13 if j < 1 else 12 - j // 2, timber)
        box(carriage, i, i + 1, -8, 10, 5, 5, SM_IRON)
    for j in (-5, 6):
        box(carriage, -9, 8, j, j + 1, 5, 6, SM_TIMBER_DARK)
        wheel(carriage, -10, -9, j, 6, 3, SM_TIMBER_LIGHT, SM_IRON)
        wheel(carriage, 8, 9, j, 6, 3, SM_TIMBER_LIGHT, SM_IRON)

    def copper(i, j, k):
        high = k - (15 - j * .22)  # from the middle of the barrel
        return IB_ORANGE_DARK if high > 3 else (SM_COPPER if high > -2 else SM_RUST)
    gun_barrel(gun, (0, 11, 12.5), (0, -23, 20), copper, SM_BRASS)
    ellipsoid(gun, (0, 13.5, 12), (2, 2.4, 2), lambda i, j, k: SM_BRASS)
    for i0, i1 in ((-9, -4), (3, 8)):  # trunnions
        box(gun, i0, i1, -3, -1, 14, 16, SM_IRON)
    ring(gun, 0, 15, 12, 3, lambda n: IL_ROPE_DARK if n % 3 == 0 else IL_ROPE)
    for layer in range(3):  # cannon balls in a pyramid
        for a in range(3 - layer):
            for b in range(3 - layer):
                ellipsoid(gear, (11 + a * 3 + layer * 1.5 - 1, 3 + b * 3 + layer * 1.5, 3.5 + layer * 2.4), (1.6, 1.6, 1.6), lambda i, j, k: SM_IRON if (i + j) % 3 == 0 else SM_IRON_DARK)
    for n, (i, j) in enumerate(((-14, 8), (-14, 1))):  # powder kegs
        keg = {}
        barrel(keg, 0, 0, 2.6, 6, False)
        gear.update(moved(keg, i, j, 1))
        box(gear, i - 2, i + 1, j - 2, j + 1, 7, 7, SM_TIMBER_LIGHT if n else IL_RED)
    tube(gear, [(-8, 16, 2, .8), (-8, 12, 17, .8)], lambda i, j, k: SM_TIMBER_LIGHT)  # rammer
    box(gear, -9, -7, 11, 13, 17, 19, IL_SHADE)
    box(gear, 11, 12, 13, 14, 2, 42, lambda i, j, k: IL_WHITE if k % 8 else SM_BRASS)  # the flag
    box(gear, 10, 13, 12, 15, 2, 4, SM_STONE_DARK)
    box(gear, 10, 13, 12, 15, 43, 43, SM_BRASS)
    for a in range(15):
        for k in range(30, 41):
            x = abs(a - 7)  # a white anchor on blue
            anchor = (x == 0 and 32 <= k <= 39) or (k == 37 and x < 3) or (k == 32 and x < 4) or (k == 33 and x in (3, 4))
            gear[(10 - a, 13 + round(1.4 * math.sin(a * .55)), k)] = IL_WHITE if anchor or k in (30, 40) else IB_NAVY
    for i in (-12, 11):  # lanterns on the wall
        box(gear, i - 1, i + 1, -15, -13, 10, 11, SM_IRON_DARK)
        box(gear, i - 1, i + 1, -15, -13, 12, 14, IL_LANTERN_GLOW)
        box(gear, i - 1, i + 1, -15, -13, 15, 15, SM_COPPER)
    return parts(Base=base, Carriage=carriage, Gun=gun, Gear=gear)


def cliff_cannon_ruin():
    base = battery(True)
    gun, gear = {}, {}
    gun_barrel(gun, (7, 7, 4.8), (-13, -15, 5.5), lambda i, j, k: SM_MOSS if k > 6 and wave(i, j, k) > .2 else rust(i, j, k), SM_RUST)
    for p in [p for p in gun if p[2] < 2]:
        del gun[p]
    broken = {}
    wheel(broken, 0, 1, 0, 5, 4, SM_TIMBER, SM_RUST)
    for p in [p for p in broken if p[1] > 1 and p[2] > 6]:
        del broken[p]
    make_old(broken, 1.6)
    gear.update(moved(broken, 10, -4))
    for n in range(40):  # a wheel lies flat
        x, y = polar(n * 9, 4)
        gear[(round(x) - 8, round(y) + 8, 2)] = SM_RUST
    box(gear, -11, -5, 8, 8, 2, 2, old_wood)
    box(gear, -8, -8, 5, 11, 2, 2, old_wood)
    tube(gear, [(1, 12, 3, 1.2), (12, 9, 3, 1.2)], old_wood)
    tube(gear, [(4, 4, 9, 1), (14, 12, 3, 1)], old_wood)
    for i, j in ((-3, 13), (0, 15), (-14, 0), (-1, 11)):
        ellipsoid(gear, (i, j, 3), (1.6, 1.6, 1.6), rust)
    box(gear, 13, 14, 13, 14, 2, 13, old_wood)
    rubble(gear, 14, 14, 13, 2)
    weeds(gear, 30, 14, 13, 2)
    return parts(Base=base, Gun=gun, Gear=gear)


ROLES = [
    ("RadioMastRuin", radio_mast_ruin, MAST), ("RadioMast", radio_mast, MAST), ("RadioHutRuin", radio_hut_ruin, WOOD), ("RadioHut", radio_hut, WOOD),
    ("ArsenalRuin", arsenal_ruin, WOOD), ("Arsenal", arsenal, WOOD), ("CampfireRuin", campfire_ruin, WOOD), ("Campfire", campfire, WOOD),
    ("CliffCannonRuin", cliff_cannon_ruin, WOOD), ("CliffCannon", cliff_cannon, WOOD),
]
