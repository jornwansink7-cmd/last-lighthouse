# The little islands on the chart of the finds corner: your own island (IsleHome) and one per Story
# stage, with the flags for the difficulty and the mist over places you have not reached. Reliefs that
# lie against the chart: the back is j 2, the front -Y, the lowest point Z=0, the middle i = 0. Voxel 0.06, about 20 wide
# and 15 high, so they fit a place of 1.3 x 1 studs.
import math

import voxel_kit as kit
from island_shapes_a import wave
from island_shapes_l import ellipsoid, parts, tube
from voxel_kit import box

globals().update(kit.COLORS)

V = 0.06


def base(v, top, side, half=9, high=3):
    """Water with foam and a low hill."""
    for i in range(-half, half):
        edge = half - abs(i + .5)
        for j in range(-3, 3):
            if edge < 1 and j == -3:
                continue
            v[(i, j, 0)] = FI_FOAM if j <= -2 or edge < 2 else FI_WATER_LIGHT
            h = min(high, round(edge * .6 + wave(i, j, 0, .8) * .3)) - (j < -1)
            for k in range(1, h + 1):
                v[(i, j, k)] = top if k == h else side


def hill(v, ci, k0, k1, w0, w1, fn, j0=-2, j1=2):
    """A rock from half width w0 at the foot to w1 at the top."""
    for k in range(k0, k1 + 1):
        t = (k - k0) / max(1, k1 - k0)
        w = w0 + (w1 - w0) * t + wave(ci, 0, k * 2, .8) * .3
        for i in range(round(ci - w), round(ci + w)):
            for j in range(j0 + round(t), j1 + 1):
                v[(i, j, k)] = fn(i, j, k)


def rock(light, mid, dark):
    return lambda i, j, k: light if wave(i, j, k, .9) > 1 else (dark if wave(i, j, k, .9) < -1 else mid)


def house(v, i, k, w, h, wall, roof, window=IL_YELLOW):
    box(v, i, i + w - 1, -1, 1, k, k + h - 1, wall)
    for n in range((w + 2) // 2):
        box(v, i - 1 + n, i + w - n, -2, 1, k + h + n, k + h + n, roof)
    v[(i + w // 2, -2, k + h // 2)] = window


def palm(v, i, k, h):
    for n in range(h):
        v[(i + n // 3, 0, k + n)] = FI_COAT_LIGHT if n % 2 else FI_COAT
    x, z = i + (h - 1) // 3, k + h
    for a, b in ((0, 0), (-1, 0), (1, 0), (-2, -1), (2, -1), (-3, -2), (3, -2), (0, 1), (-1, 1), (1, 1)):
        box(v, x + a, x + a, -1, 1, z + b, z + b, IL_LEAF_LIGHT if b > 0 else IL_LEAF)


def home():
    v = {}
    base(v, IL_LEAF, FI_SAND, 10, 3)
    for k in range(4, 14):
        box(v, -2, 1, -1, 1, k, k, IL_RED if k // 3 % 2 else IL_WHITE)
    box(v, -3, 2, -2, 1, 14, 14, SM_IRON_DARK)
    box(v, -1, 0, -1, 1, 15, 16, FI_LAMP_GLOW)
    box(v, -2, 1, -2, 1, 17, 17, IL_RED)
    box(v, -1, 0, -1, 0, 18, 18, IL_RED_DARK)
    house(v, 4, 4, 3, 2, IL_WHITE, IL_RED)
    box(v, -7, -5, -1, 1, 4, 6, IL_LEAF_DARK)
    return parts(Body=v)


def crab_isle():  # 1
    v = {}
    base(v, FI_SAND, FI_SAND_DARK)
    house(v, -7, 3, 4, 3, IB_NAVY, SM_TIMBER_DARK)
    box(v, 0, 5, -3, 0, 4, 7, lambda i, j, k: IL_RED if (i + k) % 4 else FI_ORANGE)
    for i in (-1, 6):
        box(v, i, i, -3, -1, 3, 4, IL_RED_DARK)
    for i in (-2, 6):
        box(v, i, i + 1, -3, -1, 7, 9, FI_ORANGE)
    for i in (1, 4):
        box(v, i, i, -3, -3, 8, 9, IL_WHITE)
        v[(i, -4, 9)] = FI_BLACK
    return parts(Body=v)


def gull_rock():  # 2
    v = {}
    base(v, FI_ROCK, FI_ROCK_DARK)
    hill(v, -1, 1, 10, 7, 4, lambda i, j, k: IL_LEAF if k == 10 else rock(FI_ROCK_LIGHT, FI_ROCK, FI_ROCK_DARK)(i, j, k))
    for n in range(6):  # the path up
        box(v, -5 + n, -4 + n, -3, -3, 3 + n, 3 + n, FI_SAND)
    box(v, -2, 1, -2, 0, 12, 14, IL_WHITE)  # the gull
    box(v, 1, 3, -2, 0, 14, 16, IL_WHITE)
    box(v, 4, 5, -1, -1, 14, 14, FI_ORANGE)
    v[(3, -3, 15)] = FI_BLACK
    box(v, -5, -2, -1, 0, 13, 14, FI_CLOUD_SHADE)
    box(v, -6, -5, -1, 0, 13, 13, FI_BLACK)
    box(v, 0, 0, -1, -1, 11, 11, FI_ORANGE)
    return parts(Body=v)


def mangrove():  # 3
    v = {}
    base(v, SM_MOSS, SM_MOSS_DARK, 9, 2)
    for ci, top in ((-4, 9), (4, 7)):
        for s in (-3, -1, 1, 3):  # roots
            tube(v, [(ci + s, 0, 2, .7), (ci + s * .4, 0, 5, .7)], FI_COAT_DARK)
        box(v, ci - 1, ci, -1, 1, 5, top, FI_COAT)
        ellipsoid(v, (ci, 0, top + 3), (5, 3, 3.2), lambda i, j, k: IL_LEAF_DARK if wave(i, j, k) < -.6 else (IL_LEAF_LIGHT if wave(i, j, k) > 1.4 else IL_LEAF), lambda i, j, k: j < 3)
    box(v, -9, 8, -3, -3, 3, 3, SM_TIMBER_LIGHT)  # boardwalk
    for i in (-8, -2, 4):
        box(v, i, i, -3, -3, 0, 2, SM_TIMBER_DARK)
    return parts(Body=v)


def wreck_bay():  # 4
    v = {}
    base(v, FI_SAND, FI_SAND_DARK)
    for i in range(-7, 7):  # the hull lies on its side
        low = 3 + round((i + .5) ** 2 * .04) + i // 6
        box(v, i, i, -2, 1, low, 8 + i // 5, lambda a, j, k: SM_TIMBER_DARK if k % 3 == 0 else FI_COAT)
        if i % 4 == 0:
            box(v, i, i, -3, -3, low, 8 + i // 5, SM_TIMBER_DARK)
    for i, k in ((-2, 6), (-1, 6), (-2, 5), (3, 6)):
        box(v, i, i, -2, -2, k, k, FI_BLACK)
    tube(v, [(0, 0, 8, .8), (4, 0, 16, .8)], SM_TIMBER)
    tube(v, [(-1, 0, 14, .7), (7, 0, 11, .7)], SM_TIMBER_DARK)
    box(v, -1, 2, -1, -1, 10, 13, IB_SAIL_DARK)
    v.pop((-1, -1, 10), None), v.pop((0, -1, 10), None)
    return parts(Body=v)


def ghost_ship():  # 5
    v = {}
    base(v, FI_ROCK_DARK, FI_BASALT, 9, 2)
    for i in range(-8, 9):
        low = 3 + (abs(i) > 5) * (abs(i) - 5)
        box(v, i, i, -2, 1, low, 7 + (i < -5) * 2 + (i > 6), lambda a, j, k: FI_GHOST_DARK if k % 2 else FI_BASALT)
    for i in (-5, -1, 3):
        v[(i, -3, 5)] = FI_SOUL_GLOW
        v[(i + 1, -3, 5)] = FI_SOUL_GLOW
    for i, top in ((-4, 15), (3, 17)):
        box(v, i, i, 0, 0, 8, top, FI_BASALT)
        for k in range(10, top):
            half = 3 - (k > top - 3)
            for a in range(i - half, i + half + 1):
                if wave(a, 1, k, .9) < 1.5:
                    v[(a, -1, k)] = FI_GHOST
    return parts(Body=v)


def mine_isle():  # 6
    v = {}
    base(v, IL_LEAF_DARK, FI_ROCK_DARK)
    hill(v, 0, 1, 15, 9, 1.5, rock(FI_ROCK_LIGHT, FI_ROCK, FI_ROCK_DARK))
    box(v, -3, 2, -3, -2, 3, 8, FI_BLACK)
    for i in (-4, 3):
        box(v, i, i, -4, -3, 3, 8, SM_TIMBER_LIGHT)
    box(v, -5, 4, -4, -3, 9, 9, SM_TIMBER)
    v[(0, -4, 8)] = FI_LAMP_GLOW
    v[(-1, -4, 8)] = FI_LAMP_GLOW
    box(v, -2, 1, -4, -4, 4, 5, SM_IRON)  # mine cart
    box(v, -2, 1, -4, -4, 6, 6, FI_GOLD)
    box(v, -2, -2, -4, -4, 3, 3, SM_IRON_DARK)
    box(v, 1, 1, -4, -4, 3, 3, SM_IRON_DARK)
    return parts(Body=v)


def ice_floe():  # 7
    v = {}
    for i in range(-10, 10):
        for j in range(-3, 3):
            v[(i, j, 0)] = FI_WATER_DARK if (i + j) % 7 else FI_FOAM
    for i0, i1 in ((-10, -5), (-3, 4), (6, 9)):
        box(v, i0, i1, -2, 2, 1, 2, lambda i, j, k: FI_SNOW if k == 2 else FI_ICE)
    for ci, top, w in ((-1, 15, 3.4), (3, 9, 2.4), (-7, 7, 2)):
        hill(v, ci, 3, top, w, .8, lambda i, j, k: FI_SNOW if k > top - 2 else (FI_ICE_LIGHT if (i + k) % 5 < 2 else FI_ICE_DARK if i > ci + 1 else FI_ICE))
    return parts(Body=v)


def pirate_isle():  # 8
    v = {}
    base(v, FI_SAND, FI_SAND_DARK)
    palm(v, -7, 3, 8)
    box(v, -1, 7, -1, 1, 3, 8, rock(FI_ROCK_LIGHT, FI_ROCK, FI_ROCK_DARK))  # the fort
    for i in (-1, 1, 3, 5, 7):
        box(v, i, i, -1, 1, 9, 9, FI_ROCK)
    box(v, 2, 4, -2, -2, 3, 6, SM_TIMBER_DARK)
    box(v, 3, 3, 0, 0, 10, 18, SM_TIMBER)
    box(v, 4, 10, 0, 0, 12, 17, FI_BLACK)
    for i, k in ((5, 16), (6, 16), (7, 16), (8, 16), (9, 16), (5, 15), (7, 15), (9, 15), (6, 14), (7, 14), (8, 14)):
        v[(i, -1, k)] = IL_WHITE
    return parts(Body=v)


def jelly_lagoon():  # 9
    v = {}
    base(v, FI_SAND, FI_SAND_DARK, 10, 2)
    for i in range(-4, 4):  # the lagoon in the middle
        for j in range(-3, 2):
            v.pop((i, j, 1), None), v.pop((i, j, 2), None)
            v[(i, j, 0)] = FI_ICE
    palm(v, -8, 2, 5)
    ellipsoid(v, (1, 0, 11), (5.4, 3, 5), lambda i, j, k: FI_CAP_SPOT if (i * 2 + k * 3 + j) % 9 == 0 else FI_JELLY, lambda i, j, k: k >= 10 and j < 3)
    for i in (-3, -1, 1, 3, 5):
        for k in range(4 + i % 3, 10):
            v[(i + (k // 2 % 2) - 1, -1, k)] = FI_JELLY_DARK if k % 2 else FI_JELLY
    for i in (-1, 2):
        v[(i, -3, 12)] = FI_BLACK
    return parts(Body=v)


def harbour_town():  # 10
    v = {}
    base(v, FI_ROCK, FI_ROCK_DARK, 10, 2)
    house(v, -9, 3, 4, 5, IL_RED_DARK, SM_TIMBER_DARK)
    house(v, -4, 3, 4, 8, IB_SAIL_DARK, IB_NAVY)
    house(v, 1, 3, 3, 4, IB_NAVY, IL_RED_DARK)
    v[(-2, -2, 5)] = IL_YELLOW
    box(v, 6, 7, -1, 0, 3, 15, FI_ORANGE_DARK)  # a crane
    box(v, 1, 9, -1, 0, 16, 16, FI_ORANGE)
    box(v, 2, 2, -1, -1, 12, 15, SM_IRON_DARK)
    box(v, 1, 3, -1, -1, 11, 11, SM_BRASS)
    box(v, 3, 7, -3, -3, 1, 1, FI_GLASS_DARK)
    return parts(Body=v)


def mushrooms():  # 11
    v = {}
    base(v, SM_MOSS, SM_MOSS_DARK)
    for ci, top, r in ((-4, 9, 5.2), (4, 12, 4.6), (7, 5, 2.6)):
        box(v, ci - 1, ci, -1, 1, 3, top, IB_SAIL)
        ellipsoid(v, (ci, 0, top), (r, 3, r * .8), lambda i, j, k: FI_CAP_DARK if k == top else (FI_CAP_SPOT if (i * 3 + k * 2) % 8 < 2 and j < 0 else FI_CAP), lambda i, j, k: k >= top and j < 3)
        box(v, ci - 1, ci, -2, -2, top - 1, top - 1, FI_SOUL_GLOW)
    return parts(Body=v)


def storm_cliff():  # 12
    v = {}
    base(v, FI_ROCK, FI_ROCK_DARK)
    hill(v, -3, 1, 8, 6, 4, lambda i, j, k: IL_LEAF_DARK if k == 8 else rock(FI_ROCK, FI_ROCK_DARK, FI_BASALT)(i, j, k))
    for c, r in (((-4, 0, 15), (5, 3, 3)), ((2, 0, 16), (5, 3, 3.6)), ((6, 0, 14.5), (4, 3, 2.6))):
        ellipsoid(v, c, r, lambda i, j, k: FI_STORM if k < 15 else (FI_CLOUD_SHADE if k < 17 else FI_CLOUD), lambda i, j, k: j < 3)
    for i, k in ((4, 12), (5, 12), (4, 11), (3, 10), (4, 10), (5, 9), (4, 9), (4, 8), (3, 7), (3, 6), (2, 5)):
        box(v, i, i, -2, -1, k, k, FI_BOLT_GLOW)
    return parts(Body=v)


def lava_coast():  # 13
    v = {}
    base(v, FI_BASALT, FI_BASALT_DARK, 10, 2)
    hill(v, 0, 1, 12, 9, 3, rock(FI_ROCK_DARK, FI_BASALT, FI_BASALT_DARK))
    box(v, -2, 1, -1, 1, 13, 13, FI_LAVA_GLOW)
    for path in (((0, 12), (0, 11), (1, 10), (1, 9), (1, 8), (2, 7), (2, 6), (3, 5), (3, 4), (3, 3), (3, 2)), ((-2, 12), (-2, 11), (-3, 10), (-3, 9), (-4, 8), (-4, 7))):
        for i, k in path:
            box(v, i, i + (k < 9), -3, -2, k, k, FI_LAVA_GLOW)
    for c, r in (((0, 0, 16), (3, 2, 2)), ((3, 0, 18), (3.4, 2, 2))):
        ellipsoid(v, c, r, lambda i, j, k: FI_ROCK if (i + k) % 3 else FI_ROCK_DARK)
    return parts(Body=v)


def mist_isles():  # 14
    v = {}
    base(v, FI_GHOST_DARK, FI_ROCK_DARK, 10, 2)
    hill(v, -5, 2, 8, 4, 2, rock(FI_GHOST_DARK, FI_STORM, FI_ROCK_DARK))
    house(v, 1, 3, 4, 6, FI_STORM, FI_BASALT)
    box(v, 2, 3, -2, -2, 5, 7, FI_LAMP_GLOW)
    for i0, i1, k in ((-10, 1, 4), (-4, 9, 7), (-9, -1, 10), (0, 8, 13)):  # bands of mist
        box(v, i0, i1, -3, -2, k, k, FI_CLOUD)
        box(v, i0 + 2, i1 - 2, -3, -2, k + 1, k + 1, FI_CLOUD_SHADE)
    return parts(Body=v)


def last_haven():  # 15
    v = {}
    base(v, FI_ROCK, FI_ROCK_DARK, 10, 2)
    house(v, -9, 3, 4, 4, IL_WHITE, IL_RED)
    box(v, -4, 3, -3, -1, 3, 3, SM_TIMBER_LIGHT)  # the quay
    for i in (-3, 0, 3):
        box(v, i, i, -3, -3, 1, 2, SM_TIMBER_DARK)
    tube(v, [(6, 0, 1, 2.2), (7, 0, 7, 2.1), (4, 0, 12, 2), (0, 0, 14, 1.8)], lambda i, j, k: FI_GLASS if (i + k) % 4 == 0 else FI_GLASS_DARK)  # De Leviathan
    box(v, -4, 0, -2, 1, 12, 15, FI_GLASS_DARK)
    box(v, -5, -3, -2, 1, 12, 12, IL_RED_DARK)
    for i in (-4, -2):
        v[(i, -3, 12)] = IL_WHITE
    v[(-2, -3, 14)] = FI_BOLT_GLOW
    for i, k in ((1, 16), (4, 14), (8, 10), (9, 7)):
        box(v, i, i, 0, 0, k, k + 1, FI_CAP)
    return parts(Body=v)


def mist():
    v = {}
    for c, r in (((-6, 0, 5), (5, 3, 4)), ((0, 0, 7), (6, 3, 5.6)), ((6, 0, 5), (5, 3, 4)), ((-2, -1, 3.5), (5, 3, 3)), ((4, -1, 3), (4, 3, 2.8))):
        ellipsoid(v, c, r, lambda i, j, k: FI_CLOUD if k > 6 or wave(i, j, k, .8) > .6 else FI_CLOUD_SHADE, lambda i, j, k: j < 3)
    return parts(Body=v)


def flag(light, dark):
    def make():
        v = {}
        box(v, 0, 0, 0, 0, 0, 11, SM_TIMBER_DARK)
        v[(0, 0, 12)] = light
        for i in range(1, 8):
            drop = (i + 1) // 3 % 2
            cut = 1 if i == 7 else 0
            box(v, i, i, 0, 0, 6 + drop, 11 + drop - cut, lambda a, j, k: dark if k == 6 + drop or a == 7 else light)
        return parts(Body=v)
    return make


ROLES = [(name, make, V) for name, make in (
    ("IsleHome", home), ("Isle1", crab_isle), ("Isle2", gull_rock), ("Isle3", mangrove), ("Isle4", wreck_bay), ("Isle5", ghost_ship),
    ("Isle6", mine_isle), ("Isle7", ice_floe), ("Isle8", pirate_isle), ("Isle9", jelly_lagoon), ("Isle10", harbour_town),
    ("Isle11", mushrooms), ("Isle12", storm_cliff), ("Isle13", lava_coast), ("Isle14", mist_isles), ("Isle15", last_haven),
    ("IsleMist", mist), ("IsleFlagNormal", flag(FI_BRONZE, FI_BRONZE_DARK)), ("IsleFlagHard", flag(FI_SILVER, FI_SILVER_DARK)), ("IsleFlagNightmare", flag(FI_GOLD_LIGHT, FI_GOLD_DARK)),
)]
