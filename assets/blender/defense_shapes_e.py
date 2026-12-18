# Defense maps, set E: extra decoration for all ten maps (scaffolds, jetties, huts, carts, ...) and the
# zombie boat enemies come rowing in on (match/server/EnemyArrival). Own palette
# voxel_kit.STORY_COLORS["DefenseE"]. Front is -Y, Roblox x = -i, a model stands on its lowest voxel;
# the footprints of the collision blocks are in tools/generate_defense_maps.py (DECOR).
import math

import voxel_kit as kit
from defense_shapes_a import FINE, angle_of, disc, parts, polar
from island_shapes_a import wave
from voxel_kit import box, ellipsoid

globals().update(kit.COLORS)

BIG = 1.0


def post(vox, i, j, k0, k1, c, w=2):
    box(vox, i, i + w - 1, j, j + w - 1, k0, k1, c)


def line(vox, a, b, c, w=1):
    """A straight beam of voxels from a to b (i, j, k)."""
    n = max(abs(b[0] - a[0]), abs(b[1] - a[1]), abs(b[2] - a[2]), 1)
    for s in range(n + 1):
        t = s / n
        p = tuple(round(a[x] + (b[x] - a[x]) * t) for x in range(3))
        box(vox, p[0], p[0] + w - 1, p[1], p[1] + w - 1, p[2], p[2] + w - 1, c)


def planks(c_light, c_dark, along_i=True):
    return lambda i, j, k: c_light if ((i if along_i else j) // 3) % 2 else c_dark


def ladder(vox, i, j, k0, k1, c):
    box(vox, i, i, j, j, k0, k1, c)
    box(vox, i + 3, i + 3, j, j, k0, k1, c)
    for k in range(k0 + 1, k1, 3):
        box(vox, i + 1, i + 2, j, j, k, k, c)


def lantern(vox, glow, i, j, k, frame):
    box(vox, i, i + 1, j, j + 1, k, k + 2, glow)
    box(vox, i, i + 1, j, j + 1, k + 3, k + 3, frame)


def jetty(deck_fn, pile_c, length, width, height, gaps=(), crooked=0.0, extra=None):
    """A jetty along -Y: deck `width` wide and `length` long on piles, its top `height` voxels up."""
    vox = {}
    hw = width // 2
    for j in range(-length // 2, length // 2):
        if j in gaps:
            continue
        drop = int(max(0, j - length // 4) * crooked)
        box(vox, -hw, hw - 1, j, j, height - 1 - drop, height - drop, deck_fn)
    for j in range(-length // 2 + 1, length // 2, 8):
        for i in (-hw, hw - 2):
            post(vox, i, j, 0, height + 2, pile_c)
    if extra:
        extra(vox, hw, length)
    return vox


# --- The zombie boat -------------------------------------------------------------------------------
def zombie_boat():
    hull, lamp = {}, {}
    for j in range(-11, 11):
        t = (j + .5) / 11.2
        hw = 4.6 * math.sqrt(max(0, 1 - t ** 4)) if j > 0 else 4.6 * math.sqrt(max(0, 1 - t * t))
        for i in range(-5, 5):
            if abs(i + .5) > hw:
                continue
            side = abs(i + .5) > hw - 1.2 or abs(j + .5) > 9.8
            for k in range(0, 5 if side else 1):
                hull[(i, j, k)] = DE_WOOD_DARK if k in (0, 4) else (DE_WOOD if (k + j // 5) % 2 else DE_WOOD_LIGHT)
    for j in (-6, 0, 6):  # benches
        box(hull, -3, 2, j, j + 1, 2, 2, DE_WOOD_LIGHT)
    for (i, j) in ((-5, 2), (4, 2)):  # oars
        line(hull, (i, j, 3), (i * 2, j + 3, -1), DE_WOOD_LIGHT)
    box(hull, -1, 0, -10, -9, 5, 10, DE_WOOD_DARK)  # lantern pole at the bow
    lantern(lamp, DE_CANDLE_GLOW, -1, -11, 9, DE_STEEL_DARK)
    hull = {p: c for p, c in hull.items() if p[2] >= 0}
    lamp.update({p: c for p, c in lamp.items()})
    return parts(Body=hull, Lantern=lamp)


# --- Neon ------------------------------------------------------------------------------------------
def neon_scaffold():
    vox = {}
    w, d = 36, 8
    for i in range(-w // 2, w // 2 + 1, 12):
        for j in (-d // 2, d // 2 - 1):
            post(vox, i, j, 0, 31, DE_STEEL_LIGHT, 1)
    for lvl, k in enumerate((10, 20, 30)):
        box(vox, -w // 2, w // 2, -d // 2, d // 2 - 1, k, k, planks(DE_WOOD_LIGHT, DE_WOOD))
        box(vox, -w // 2, w // 2, -d // 2 - 1, -d // 2 - 1, k + 1, k + 1, DE_YELLOW if lvl != 1 else DE_CYAN_GLOW)
        box(vox, -w // 2, w // 2, -d // 2, -d // 2, k + 5, k + 5, DE_STEEL_LIGHT)  # rail
    for n, i in enumerate(range(-w // 2, w // 2, 12)):  # cross braces
        line(vox, (i, -d // 2, 0 if n % 2 else 10), (i + 12, -d // 2, 10 if n % 2 else 0), DE_STEEL)
        line(vox, (i, -d // 2, 10 + (0 if n % 2 else 10)), (i + 12, -d // 2, 20 - (0 if n % 2 else 10)), DE_STEEL)
    ladder(vox, w // 2 - 5, d // 2, 0, 30, DE_STEEL_DARK)
    box(vox, -w // 2 + 1, -w // 2 + 11, d // 2, d // 2, 12, 28, lambda i, j, k: DE_CLOTH_BLUE if (i + k) % 7 else DE_STEEL_DARK)  # tarp
    box(vox, -4, 3, -2, 3, 11, 15, DE_STEEL_DARK)  # a crate of tools
    return parts(Body=vox)


def neon_jetty():
    def extra(vox, hw, length):
        for j in range(-length // 2, length // 2):
            vox[(-hw, j, 7)] = DE_PINK_GLOW if j % 6 < 3 else DE_STEEL_DARK
        for j in (-length // 2 + 2, length // 2 - 4):
            post(vox, hw - 3, j, 7, 9, DE_YELLOW)
        lantern(vox, DE_CYAN_GLOW, -hw + 1, -length // 2, 8, DE_STEEL_DARK)
    return parts(Body=jetty(planks(DE_STEEL, DE_STEEL_DARK, False), DE_STEEL_DARK, 48, 12, 6, extra=extra))


def neon_vending():
    vox = {}
    box(vox, -3, 2, -2, 1, 0, 12, DE_STEEL_DARK)
    box(vox, -2, 1, -3, -3, 3, 10, lambda i, j, k: DE_CYAN_GLOW if k > 4 else DE_BLACK)
    box(vox, -3, 2, -3, -3, 11, 12, DE_PINK_GLOW)
    box(vox, 2, 3, -3, 1, 0, 6, DE_RED)  # a bin beside it
    return parts(Body=vox)


def neon_barrier():
    vox = {}
    for i0 in (-11, 2):
        for i in (i0, i0 + 8):
            post(vox, i, 0, 0, 5, DE_STEEL_DARK, 1)
        box(vox, i0, i0 + 8, 0, 0, 4, 5, lambda i, j, k: DE_RED if (i + k) // 2 % 2 else DE_WHITE)
        box(vox, i0 + 4, i0 + 4, 0, 0, 6, 6, DE_SIGNAL_GLOW)
    cone = {}
    for k in range(0, 5):  # traffic cone
        disc(cone, k, k, 2.2 - k * .4, lambda i, j, kk: DE_WHITE if kk == 2 else DE_RED)
    vox.update({(i + 15, j - 4, k): c for (i, j, k), c in cone.items()})
    return parts(Body=vox)


# --- Vulkaan ---------------------------------------------------------------------------------------
def mine_scaffold():
    vox, wheel = {}, {}
    s = 16
    for i in (-s // 2, s // 2 - 2):
        for j in (-s // 2, s // 2 - 2):
            post(vox, i, j, 0, 32, DE_WOOD_DARK)
    for k in (10, 21):
        for j in (-s // 2, s // 2 - 2):
            line(vox, (-s // 2, j, k - 10), (s // 2 - 1, j, k), DE_WOOD)
    box(vox, -s // 2 - 1, s // 2, -s // 2 - 1, s // 2, 32, 33, planks(DE_WOOD_LIGHT, DE_WOOD))
    box(vox, -s // 2 - 1, s // 2, -s // 2 - 1, -s // 2 - 1, 34, 37, DE_WOOD_DARK)
    ladder(vox, -2, -s // 2 - 1, 0, 33, DE_WOOD_LIGHT)
    for a in range(0, 360, 12):  # pulley wheel on top
        x, z = polar(a, 4)
        wheel[(round(x), 0, round(z) + 42)] = DE_STEEL_DARK
    box(wheel, -1, 0, 0, 0, 38, 46, DE_STEEL)
    box(vox, 4, 4, 0, 0, 12, 41, DE_ROPE)
    box(vox, 2, 6, -2, 2, 8, 11, lambda i, j, k: DE_LAVA_GLOW if k == 11 and (i + j) % 2 else DE_STEEL_DARK)  # bucket of glowing ore
    return parts(Body=vox, Wheel=wheel)


def mine_cart():
    vox = {}
    for j in range(-14, 14):  # rails and sleepers
        for i in (-4, 3):
            vox[(i, j, 1)] = DE_STEEL_LIGHT
        if j % 4 == 0:
            box(vox, -6, 5, j, j + 1, 0, 0, DE_WOOD_DARK)
    box(vox, -5, 4, -6, 5, 3, 9, lambda i, j, k: DE_RUST if (i in (-5, 4) or j in (-6, 5)) else DE_COAL)
    for (i, j) in ((-5, -5), (3, -5), (-5, 3), (3, 3)):
        box(vox, i, i + 1, j, j + 1, 1, 3, DE_STEEL_DARK)
    for i in range(-4, 4):
        for j in range(-5, 5):
            if (i * 3 + j * 5) % 7 < 3:
                vox[(i, j, 10)] = DE_LAVA_GLOW
            elif (i + j) % 3 == 0:
                vox[(i, j, 10)] = DE_COAL
    return parts(Body=vox)


def lava_vent():
    vox = {}
    for k in range(0, 14):
        r = 9 - k * .5
        disc(vox, k, k, r, lambda i, j, kk: DE_BASALT_LIGHT if wave(i, j, kk) > 1 else DE_BASALT, inner=(3 if k > 9 else None))
    disc(vox, 9, 10, 3, lambda i, j, k: DE_LAVA_GLOW)
    for n in range(5):  # glowing cracks down the side
        a = n * 72 + 20
        for k in range(1, 12):
            x, y = polar(a + k * 3, 9 - k * .5)
            vox[(math.floor(x), math.floor(y), k)] = DE_LAVA_GLOW
    return parts(Body=vox)


# --- Maan ------------------------------------------------------------------------------------------
def moon_antenna():
    vox, dish = {}, {}
    for k in range(0, 40):
        r = 4 - k * .07
        for (sx, sy) in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
            vox[(math.floor(sx * r), math.floor(sy * r), k)] = DE_STEEL_LIGHT
        if k % 6 == 0:
            box(vox, math.floor(-r), math.floor(r), math.floor(-r), math.floor(-r), k, k, DE_STEEL)
            box(vox, math.floor(-r), math.floor(r), math.floor(r), math.floor(r), k, k, DE_STEEL)
    box(vox, -5, 4, -5, 4, 0, 0, DE_MOON_DARK)
    box(vox, -1, 0, -1, 0, 40, 43, DE_STEEL)
    box(vox, -1, 0, -1, 0, 44, 44, DE_SIGNAL_GLOW)
    for i in range(-6, 6):
        for k in range(-6, 6):
            d = math.hypot(i + .5, k + .5)
            if d < 6:
                dish[(i, -2 - round((6 - d) * .5), k + 34)] = DE_WHITE if d < 5 else DE_STEEL
    return parts(Body=vox, Dish=dish)


def moon_container():
    vox = {}
    def container(i0, j0, k0, color):
        box(vox, i0, i0 + 23, j0, j0 + 9, k0, k0 + 9, lambda i, j, k: DE_STEEL_DARK if (i - i0) % 3 == 0 else color)
        box(vox, i0, i0, j0, j0 + 9, k0, k0 + 9, DE_STEEL_DARK)
        box(vox, i0 + 23, i0 + 23, j0, j0 + 9, k0, k0 + 9, DE_STEEL_DARK)
    container(-12, -5, 0, DE_WHITE)
    container(-8, -5, 10, DE_SOLAR)
    box(vox, -10, -6, -6, -6, 3, 5, DE_PANEL_GLOW)
    return parts(Body=vox)


def moon_lander():
    vox = {}
    for (sx, sy) in ((-1, -1), (1, -1), (-1, 1), (1, 1)):  # legs with round feet
        line(vox, (sx * 5, sy * 5, 8), (sx * 10, sy * 10, 1), DE_STEEL_LIGHT)
        disc(vox, 0, 0, 1.6, lambda i, j, k: DE_STEEL, None)
        box(vox, sx * 10 - 1, sx * 10 + 1, sy * 10 - 1, sy * 10 + 1, 0, 0, DE_STEEL)
    box(vox, -6, 5, -6, 5, 8, 15, lambda i, j, k: DE_GOLD if (i + j + k) % 5 else DE_BRASS_DARK)  # gold foil
    for k in range(16, 24):
        r = 6 - (k - 16) * .5
        disc(vox, k, k, r, lambda i, j, kk: DE_WHITE)
    box(vox, -2, 1, -7, -7, 18, 20, DE_PANEL_GLOW)  # window
    ladder(vox, -2, -7, 1, 8, DE_STEEL_LIGHT)
    box(vox, -1, 0, -1, 0, 24, 29, DE_STEEL)
    box(vox, 1, 8, 0, 0, 25, 29, DE_SOLAR)  # a small flag of solar cells
    return parts(Body=vox)


# --- Pool ------------------------------------------------------------------------------------------
def polar_jetty():
    def extra(vox, hw, length):
        for j in range(-length // 2, length // 2):
            for i in range(-hw, hw):
                if (i * 7 + j * 3) % 5 < 2:
                    vox[(i, j, 7)] = DE_SNOW
        disc(vox, 7, 8, 2.2, lambda i, j, k: DE_ROPE)
        for p in [p for p in vox if p[2] in (7, 8) and math.hypot(p[0] + .5, p[1] + .5) <= 2.2]:
            vox[(p[0] + hw - 3, p[1] - length // 2 + 4, p[2])] = vox.pop(p)
    return parts(Body=jetty(planks(DE_WOOD, DE_WOOD_DARK, False), DE_WOOD_DARK, 40, 10, 6, gaps=(11,), extra=extra))


def fishing_hut():
    vox = {}
    box(vox, -8, 7, -6, 5, 0, 13, planks(DE_WOOD, DE_WOOD_DARK))
    box(vox, -2, 1, -6, -6, 0, 9, DE_WOOD_DARK)  # door
    box(vox, 3, 5, -6, -6, 6, 8, DE_CANDLE_GLOW)  # window
    for n in range(0, 9):  # roof with snow
        box(vox, -9, 8, -7 + n, -7 + n, 14 + n, 14 + n, DE_SNOW if n > 0 else DE_WOOD_DARK)
        box(vox, -9, 8, 6 - n, 6 - n, 14 + n, 14 + n, DE_SNOW if n > 0 else DE_WOOD_DARK)
    box(vox, 5, 6, -2, -1, 18, 24, DE_STONE_DARK)  # chimney
    # a fish rack beside it
    for i in (-14, -10):
        post(vox, i, -10, 0, 7, DE_WOOD_DARK, 1)
    box(vox, -14, -10, -10, -10, 7, 7, DE_WOOD)
    for i in (-13, -12, -11):
        box(vox, i, i, -10, -10, 3, 6, DE_FISH)
    return parts(Body=vox)


def sled():
    vox = {}
    for i in (-4, 3):
        box(vox, i, i, -12, 9, 0, 0, DE_STEEL_LIGHT)
        box(vox, i, i, -13, -13, 1, 3, DE_STEEL_LIGHT)
        for j in range(-10, 10, 5):
            box(vox, i, i, j, j, 1, 2, DE_WOOD_DARK)
    box(vox, -4, 3, -11, 9, 3, 3, planks(DE_WOOD_LIGHT, DE_WOOD, False))
    box(vox, -3, 2, -8, -1, 4, 9, DE_WOOD)
    box(vox, -3, 2, 1, 7, 4, 7, DE_CLOTH_RED)
    box(vox, -3, 2, 1, 7, 8, 8, DE_SNOW)
    box(vox, -3, 2, -8, -1, 10, 10, DE_SNOW)
    line(vox, (-4, -13, 3), (-4, -20, 5), DE_ROPE)
    return parts(Body=vox)


# --- Onderwater ------------------------------------------------------------------------------------
def diving_bell():
    vox, glow = {}, {}
    for k in range(0, 18):
        r = 7 - max(0, k - 10) * .7
        disc(vox, k, k, r, lambda i, j, kk: DE_BRASS_DARK if kk % 6 == 0 else DE_BRASS, inner=(r - 1.5 if k < 16 else None))
    for a in (0, 90, 180, 270):  # portholes
        x, y = polar(a + 45, 6.6)
        box(glow, math.floor(x) - 1, math.floor(x), math.floor(y) - 1, math.floor(y), 7, 9, DE_PORTHOLE_GLOW)
    for k in range(18, 40):  # the chain up
        box(vox, 0 if k % 2 else -1, 0, 0, 0 if k % 2 else 1, k, k, DE_CHAIN)
    vox.update(glow)
    return parts(Body=vox)


def sea_pipes():
    vox = {}
    def pipe(a, b, r=2.2):
        n = math.ceil(max(abs(b[0] - a[0]), abs(b[1] - a[1]), abs(b[2] - a[2]), 1))
        for s in range(n + 1):
            t = s / n
            cx, cy, cz = (a[x] + (b[x] - a[x]) * t for x in range(3))
            ellipsoid(vox, (cx, cy, cz), (r, r, r), lambda i, j, k: DE_PIPE_DARK if s % 8 == 0 else DE_PIPE)
    pipe((-20, 0, 2.2), (6, 0, 2.2))
    pipe((6, 0, 2.2), (6, 0, 16))
    pipe((6, 0, 16), (16, 0, 16))
    pipe((-6, -1, 2.2), (-6, -10, 2.2), 1.6)
    for x in (-14, 0):
        box(vox, x, x + 1, -2, 2, 0, 5, DE_STEEL_DARK)
    box(vox, 4, 8, -3, -3, 8, 10, DE_RED)  # a valve wheel
    for n, (i, j) in enumerate(((-18, 4), (-9, -6), (10, 5))):  # coral on the pipes
        box(vox, i, i, j, j, 0, 3 + n, DE_CORAL)
        box(vox, i - 1, i + 1, j, j, 3 + n, 3 + n, DE_CORAL)
    return parts(Body=vox)


def anchor():
    vox = {}
    box(vox, -1, 0, -1, 0, 0, 22, DE_STEEL_DARK)  # shank, stuck slanting in the sand
    box(vox, -5, 4, -1, 0, 20, 21, DE_STEEL_DARK)
    disc(vox, 23, 24, 2, lambda i, j, k: DE_STEEL_DARK, 1)
    for s in (-1, 1):  # flukes
        line(vox, (0, 0, 2), (s * 9, 0, 7), DE_STEEL_DARK, 2)
    for n in range(0, 18):  # chain on the ground
        i = -2 - n
        box(vox, i, i, (n % 2) - 1, (n % 2), 0, 0 if n % 2 else 1, DE_CHAIN)
    disc(vox, 0, 0, 6, lambda i, j, k: DE_SAND)
    out = {}
    for (i, j, k), c in vox.items():  # tilt 20 degrees
        out[(i + round(k * .35), j, k)] = c
    return parts(Body=out)


# --- Woestijn --------------------------------------------------------------------------------------
def market_stall():
    vox = {}
    for i in (-10, 9):
        for j in (-6, 5):
            post(vox, i, j, 0, 16 + (2 if j > 0 else 0), DE_WOOD_DARK, 1)
    for j in range(-8, 8):  # striped awning sloping to the front
        k = 17 + (j + 8) // 4
        box(vox, -11, 10, j, j, k, k, lambda i, jj, kk: DE_CLOTH_RED if (i // 3) % 2 else DE_CLOTH_LIGHT)
    box(vox, -10, 9, -6, -3, 0, 6, planks(DE_WOOD_LIGHT, DE_WOOD))  # counter
    for n, i in enumerate(range(-8, 9, 4)):  # pots and fruit on it
        ellipsoid(vox, (i + .5, -4.5, 8.5), (1.6, 1.6, 2), lambda a, b, c: (DE_CLAY, DE_CLAY_DARK, DE_YELLOW, DE_LEAF)[n % 4])
    for i in (-11, 10):
        ellipsoid(vox, (i + .5, 3, 2), (2, 2, 2.5), lambda a, b, c: DE_CLAY)
    return parts(Body=vox)


def desert_tent():
    vox = {}
    for i in range(-14, 14):
        for j in range(-9, 9):
            h = round(14 - abs(i + .5) * .55 - max(0, abs(j + .5) - 6) * 1.5)
            if h >= 1:
                vox[(i, j, h)] = DE_CLOTH_LIGHT if (i // 4) % 2 else DE_CLOTH_BLUE
                if abs(j + .5) > 8:
                    box(vox, i, i, j, j, 0, h, DE_CLOTH_LIGHT if (i // 4) % 2 else DE_CLOTH_BLUE)
    for p in [p for p in vox if p[1] == -9 and -3 <= p[0] <= 2 and p[2] < 9]:  # the open front
        del vox[p]
    box(vox, -3, 2, -8, 8, 0, 0, DE_CLOTH_RED)  # a rug
    for i in (-14, 13):
        line(vox, (i, 0, 6), (i + (-4 if i < 0 else 4), 0, 0), DE_ROPE)
    lantern(vox, DE_CANDLE_GLOW, -1, -10, 10, DE_BRASS_DARK)
    return parts(Body=vox)


def pot_cart():
    vox = {}
    box(vox, -5, 4, -8, 6, 4, 5, planks(DE_WOOD_LIGHT, DE_WOOD, False))
    box(vox, -5, 4, -8, -8, 6, 8, DE_WOOD)
    box(vox, -5, 4, 6, 6, 6, 8, DE_WOOD)
    for s in (-6, 5):  # wheels
        for a in range(0, 360, 15):
            x, z = polar(a, 3.5)
            vox[(s, round(x), round(z) + 4)] = DE_WOOD_DARK
    for i in (-4, 3):
        line(vox, (i, -8, 5), (i, -18, 3), DE_WOOD_DARK)
    for n, (i, j) in enumerate(((-2.5, -4.5), (2, -4), (-2, 1.5), (2.5, 2), (0, -1))):
        ellipsoid(vox, (i, j, 8 + (n == 4) * 3), (2, 2, 2.6), lambda a, b, c: DE_CLAY if (c + n) % 3 else DE_CLAY_DARK)
    return parts(Body=vox)


# --- Spook -----------------------------------------------------------------------------------------
def ghost_well():
    vox, water = {}, {}
    disc(vox, 0, 7, 6, lambda i, j, k: DE_STONE if wave(i, j, k) > -.5 else DE_MOSS, 4)
    disc(water, 5, 5, 4, lambda i, j, k: DE_SPIRIT_GLOW)
    for i in (-6, 5):
        post(vox, i, -1, 8, 20, DE_DEAD_DARK)
    for n in range(0, 7):
        box(vox, -8, 7, -5 + n, -5 + n, 21 + min(n, 6 - n), 21 + min(n, 6 - n), DE_DEAD)
    box(vox, -5, 4, 0, 0, 16, 16, DE_DEAD_DARK)
    box(vox, 0, 0, 0, 0, 10, 15, DE_ROPE)
    box(vox, -1, 1, -1, 1, 8, 10, DE_WOOD_DARK)  # the bucket
    vox.update(water)
    return parts(Body=vox)


def ghost_jetty():
    def extra(vox, hw, length):
        post(vox, -hw, -length // 2, 6, 16, DE_DEAD_DARK)
        lantern(vox, DE_SPIRIT_GLOW, -hw, -length // 2 - 2, 13, DE_STEEL_DARK)
        box(vox, -hw, -hw, -length // 2 - 1, -length // 2 - 1, 16, 16, DE_DEAD_DARK)
    deck = lambda i, j, k: DE_DEAD if (j // 2) % 3 else DE_DEAD_DARK
    vox = jetty(deck, DE_DEAD_DARK, 40, 10, 6, gaps=(-3, 6, 7, 13), crooked=.25, extra=extra)
    out = {}
    for (i, j, k), c in vox.items():  # leans to one side
        out[(i, j, k + (i + 5) // 4 if k > 3 else k)] = c
    return parts(Body=out)


def coffins():
    vox, glow = {}, {}
    def coffin(i0, j0, k0, lid_open, turn):
        for j in range(0, 16):
            hw = 3 if 3 <= j <= 6 else 2
            for i in range(-hw, hw):
                for k in range(0, 4):
                    p = (i0 + (i if not turn else j - 8), j0 + (j - 8 if not turn else i), k0 + k)
                    edge = abs(i + .5) > hw - 1.2 or j in (0, 15) or k == 0
                    if edge or (k == 3 and not lid_open):
                        vox[p] = DE_WOOD_DARK if k == 3 else DE_DEAD
    coffin(-6, 0, 0, False, False)
    coffin(6, 2, 0, True, False)
    coffin(0, -3, 4, False, True)
    box(vox, 6, 11, -12, -12, 0, 6, DE_DEAD)  # the lid of the open one leaning on it
    lantern(glow, DE_CANDLE_GLOW, 10, 8, 0, DE_DEAD_DARK)
    return parts(Body=vox, Candle=glow)


# --- Jungle ----------------------------------------------------------------------------------------
def bamboo_scaffold():
    vox = {}
    bamboo = lambda i, j, k: DE_BAMBOO_DARK if k % 5 == 0 else DE_BAMBOO
    for i in range(-14, 15, 7):
        for j in (-4, 3):
            box(vox, i, i, j, j, 0, 28 - abs(i) // 3, bamboo)
    for k in (9, 18):
        box(vox, -15, 15, -5, 4, k, k, lambda i, j, kk: DE_WOOD if (i // 2) % 2 else DE_WOOD_LIGHT)
        for i in range(-14, 15, 7):  # rope lashings
            for j in (-4, 3):
                vox[(i, j, k + 1)] = DE_ROPE
    for i in range(-14, 8, 7):
        line(vox, (i, -5, 0), (i + 7, -5, 9), bamboo)
    box(vox, -12, 12, 5, 5, 12, 24, lambda i, j, k: DE_LEAF if (i * 3 + k) % 5 < 3 else DE_THATCH)  # leaf screen
    return parts(Body=vox)


def stilt_hut():
    vox = {}
    for i in (-8, 7):
        for j in (-7, 6):
            post(vox, i, j, 0, 14, DE_WOOD_DARK)
    box(vox, -10, 9, -9, 8, 14, 15, planks(DE_BAMBOO, DE_BAMBOO_DARK))
    box(vox, -8, 7, -7, 6, 16, 25, lambda i, j, k: DE_BAMBOO if i % 3 else DE_BAMBOO_DARK)
    box(vox, -2, 1, -7, -7, 16, 22, DE_WOOD_DARK)  # doorway
    for p in [p for p in vox if -1 <= p[0] <= 0 and p[1] == -7 and 16 <= p[2] <= 22]:
        del vox[p]
    for n in range(0, 11):
        box(vox, -11 + n, 10 - n, -10 + n, 9 - n, 26 + n, 26 + n, DE_THATCH if n % 2 else DE_THATCH_DARK)
    ladder(vox, -2, -10, 0, 15, DE_BAMBOO_DARK)
    lantern(vox, DE_CANDLE_GLOW, 6, -10, 18, DE_WOOD_DARK)
    return parts(Body=vox)


def canoe():
    vox = {}
    for j in range(-15, 15):
        hw = 3.2 * math.sqrt(max(0, 1 - ((j + .5) / 15) ** 2))
        for i in range(-4, 4):
            if abs(i + .5) <= hw:
                side = abs(i + .5) > hw - 1.1 or abs(j + .5) > 13
                for k in range(0, 4 if side else 1):
                    vox[(i, j, k)] = DE_WOOD_DARK if k == 3 else DE_WOOD
    line(vox, (-2, -5, 1), (6, 6, 3), DE_WOOD_LIGHT)  # paddle
    box(vox, 5, 7, 5, 8, 3, 3, DE_WOOD_LIGHT)
    return parts(Body=vox)


# --- Wolken ----------------------------------------------------------------------------------------
def balloon():
    env, basket = {}, {}
    for k in range(10, 34):
        z = (k - 22) / 12
        r = 11 * math.sqrt(max(0, 1 - z * z)) if k > 16 else 11 * math.sqrt(max(0, 1 - ((22 - 16) / 12) ** 2)) * (k - 8) / 8
        disc(env, k, k, max(r, 1.5), lambda i, j, kk: DE_BALLOON_A if (int(angle_of(i, j)) // 30) % 2 else DE_BALLOON_B, max(r - 1.2, 0))
    disc(env, 34, 34, 4, lambda i, j, k: DE_BALLOON_A)
    box(basket, -3, 2, -3, 2, 0, 4, lambda i, j, k: DE_WOOD_DARK if k in (0, 4) else DE_WOOD)
    for (i, j) in ((-3, -3), (2, -3), (-3, 2), (2, 2)):
        line(basket, (i, j, 5), (i * 2, j * 2, 10), DE_ROPE)
    disc(basket, 7, 8, 1.2, lambda i, j, k: DE_CANDLE_GLOW)  # the burner
    return parts(Body=env, Basket=basket)


def windmill():
    vox, sails = {}, {}
    for k in range(0, 34):
        r = 6 - k * .08
        disc(vox, k, k, r, lambda i, j, kk: DE_MARBLE_SHADE if kk % 8 == 0 else DE_MARBLE, r - 1.4)
    for n in range(0, 7):
        disc(vox, 34 + n, 34 + n, 5.5 - n * .8, lambda i, j, k: DE_GOLD)
    box(vox, -1, 0, -6, -6, 0, 6, DE_WOOD_DARK)  # door
    box(vox, -1, 0, -7, -6, 28, 29, DE_STEEL_DARK)  # axle
    for a in (45, 135, 225, 315):
        for n in range(2, 18):
            x, z = polar(a, n)
            for w in range(0, 3 if n > 5 else 1):
                xx, zz = polar(a + 90, w)
                sails[(round(x + xx), -8, round(z + zz) + 28)] = DE_CLOTH_LIGHT if w else DE_WOOD
    return parts(Body=vox, Sails=sails)


def fountain():
    vox, water = {}, {}
    disc(vox, 0, 3, 10, lambda i, j, k: DE_MARBLE if k < 3 else DE_GOLD, 8.6)
    disc(vox, 0, 0, 8.6, lambda i, j, k: DE_MARBLE_SHADE)
    disc(water, 1, 2, 8.6, lambda i, j, k: DE_SKY_GLOW)
    disc(vox, 1, 10, 1.5, lambda i, j, k: DE_MARBLE)
    disc(vox, 11, 12, 4, lambda i, j, k: DE_MARBLE if k == 11 else DE_GOLD, 2.6)
    disc(water, 12, 12, 2.6, lambda i, j, k: DE_SKY_GLOW)
    box(water, -1, 0, -1, 0, 13, 15, DE_SKY_GLOW)
    vox.update(water)
    return parts(Body=vox)


# --- Afgrond ---------------------------------------------------------------------------------------
def void_stone(i, j, k):
    w = wave(i, j, k)
    return DE_VOID_LIGHT if w > 1.4 else (DE_VOID_DARK if w < -1 else DE_VOID)


def chain_pillar():
    vox, glow = {}, {}
    for k in range(0, 34):
        disc(vox, k, k, 4.5 - (k % 8 == 0) * -.7, void_stone)
    disc(vox, 34, 35, 6, lambda i, j, k: DE_VOID_DARK)
    for n, a in enumerate((20, 140, 260)):  # chains from the top, down to rings in the ground
        x, y = polar(a, 6)
        x2, y2 = polar(a, 14)
        for s in range(0, 34):
            t = s / 33
            px, py = x + (x2 - x) * t, y + (y2 - y) * t
            pz = 34 - 34 * t + math.sin(t * math.pi) * -4
            vox[(round(px), round(py), max(0, round(pz)))] = DE_CHAIN if s % 2 else DE_STEEL_DARK
        glow[(round(x2), round(y2), 0)] = DE_RIFT_GLOW
    for k in range(4, 30, 7):  # runes
        x, y = polar(k * 40, 4.6)
        glow[(math.floor(x), math.floor(y), k)] = DE_RIFT_GLOW
    vox.update(glow)
    return parts(Body=vox)


def broken_scaffold():
    vox, glow = {}, {}
    for i in (-10, 9):
        for j in (-4, 3):
            box(vox, i, i, j, j, 0, 26 if i < 0 else 14, DE_STEEL_DARK)
    for k in (8, 16):
        box(vox, -10, 9 if k == 8 else -1, -4, 3, k, k, lambda i, j, kk: DE_WOOD_DARK if (i // 3) % 2 else DE_DEAD_DARK)
    for p in [p for p in vox if p[2] == 16 and p[0] > -4]:  # broken planks hanging down
        del vox[p]
    for n in range(0, 8):
        box(vox, -3 + n, -3 + n, -4, 3, 16 - n * 2, 16 - n * 2, DE_DEAD_DARK)
    line(vox, (-10, -4, 0), (9, -4, 14), DE_STEEL)
    lantern(glow, DE_RIFT_GLOW, -9, -6, 20, DE_STEEL_DARK)
    return parts(Body=vox, Lamp=glow)


def cage_post():
    vox, cage, glow = {}, {}, {}
    post(vox, -1, -1, 0, 34, DE_VOID_DARK)
    box(vox, -1, 14, -1, 0, 33, 34, DE_VOID_DARK)
    line(vox, (0, 0, 26), (8, 0, 33), DE_VOID)
    box(vox, -4, 3, -4, 3, 0, 1, void_stone)
    for k in range(25, 33):
        cage[(10, 0, k)] = DE_CHAIN
    for k in range(10, 25):
        for a in range(0, 360, 30):
            x, y = polar(a, 4)
            cage[(round(x) + 10, round(y), k)] = DE_STEEL_DARK
    rings = {}
    disc(rings, 10, 10, 4, lambda i, j, k: DE_STEEL_DARK)
    disc(rings, 24, 24, 4, lambda i, j, k: DE_STEEL_DARK)
    cage.update({(i + 10, j, k): c for (i, j, k), c in rings.items()})
    glow[(10, 0, 13)] = DE_RIFT_GLOW
    glow[(11, 0, 13)] = DE_RIFT_GLOW
    cage.update(glow)
    return parts(Body=vox, Cage=cage)


ROLES = [
    ("ZombieBoat", zombie_boat, FINE),
    ("NeonScaffold", neon_scaffold, FINE), ("NeonJetty", neon_jetty, FINE), ("NeonVending", neon_vending, FINE), ("NeonBarrier", neon_barrier, FINE),
    ("MineScaffold", mine_scaffold, FINE), ("MineCart", mine_cart, FINE), ("LavaVent", lava_vent, FINE),
    ("MoonAntenna", moon_antenna, FINE), ("MoonContainer", moon_container, FINE), ("MoonLander", moon_lander, FINE),
    ("PolarJetty", polar_jetty, FINE), ("FishingHut", fishing_hut, FINE), ("Sled", sled, FINE),
    ("DivingBell", diving_bell, FINE), ("SeaPipes", sea_pipes, FINE), ("Anchor", anchor, FINE),
    ("MarketStall", market_stall, FINE), ("DesertTent", desert_tent, FINE), ("PotCart", pot_cart, FINE),
    ("GhostWell", ghost_well, FINE), ("GhostJetty", ghost_jetty, FINE), ("Coffins", coffins, FINE),
    ("BambooScaffold", bamboo_scaffold, FINE), ("StiltHut", stilt_hut, FINE), ("Canoe", canoe, FINE),
    ("Balloon", balloon, BIG), ("Windmill", windmill, FINE), ("Fountain", fountain, FINE),
    ("ChainPillar", chain_pillar, FINE), ("BrokenScaffold", broken_scaffold, FINE), ("CagePost", cage_post, FINE),
]
