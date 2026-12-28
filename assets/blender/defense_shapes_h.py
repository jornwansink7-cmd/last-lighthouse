# Defense maps, set H: the land in front of the field, where the sea used to be (LAND_PROPS in
# tools/generate_defense_maps.py). Own palette voxel_kit.STORY_COLORS["DefenseH"]. Front is -Y
# (towards the field), Roblox x = -i, a model stands on its lowest voxel. They stand outside the
# walls: no collision.
import math

from defense_shapes_a import angle_of, disc, parts, polar
from defense_shapes_g import cone, cylinder_x
from island_shapes_a import wave
from voxel_kit import COLORS, box, ellipsoid, tube

globals().update(COLORS)

MID, BIG = 0.5, 0.75


def two(light, dark, size=1.0, edge=0.0):
    return lambda i, j, k: light if wave(i, j, k, size) > edge else dark


def carve(vox, test):
    for p in [p for p in vox if test(*p)]:
        del vox[p]


# --- 1 Neon: a raised metro track (24 studs, pieces join up) and its station -------------------------
def metro_track():
    vox, glow = {}, {}
    box(vox, -24, 23, -8, 7, 0, 1, two(DH_CONCRETE, DH_CONCRETE_DARK, .5))
    for i in range(-24, 24, 4):  # sleepers
        box(vox, i, i + 1, -7, 6, 2, 2, DH_STEEL_DARK)
    for j in (-5, 4):  # rails
        box(vox, -24, 23, j, j, 3, 3, DH_STEEL)
        box(vox, -24, 23, j, j, 4, 4, DH_STEEL_LIGHT)
    for i in range(-22, 23, 4):  # a lit strip along the edge
        box(glow, i, i + 1, -9, -9, 0, 0, DH_CYAN_GLOW)
    box(vox, -24, 23, -9, -9, 1, 1, DH_CONCRETE_DARK)
    vox.update(glow)
    return parts(Body=vox)


def metro_station():
    vox, glow = {}, {}
    box(vox, -40, 39, -8, 11, 0, 3, two(DH_CONCRETE, DH_CONCRETE_DARK, .4))
    box(vox, -40, 39, -8, -7, 3, 3, DH_YELLOW)  # the edge you may not cross
    box(vox, -40, 39, 10, 11, 4, 25, lambda i, j, k: DH_WALL_DARK if i % 10 == 0 or k in (4, 25) else DH_WALL)
    for i in (-38, -20, -2, 16, 34):  # pillars and roof beams
        box(vox, i, i + 2, 4, 6, 4, 23, DH_STEEL_DARK)
        box(vox, i, i + 2, -9, 9, 22, 23, DH_STEEL_DARK)
        box(vox, i - 1, i + 3, 3, 7, 4, 5, DH_STEEL)
    for j in range(-11, 13):  # a curved roof
        k = 26 - int((j / 6) ** 2 * .7)
        box(vox, -42, 41, j, j, k, k, lambda i, jj, kk: DH_WALL_DARK if i % 6 == 0 else DH_STEEL)
    box(glow, -40, 39, -10, -10, 22, 22, DH_CYAN_GLOW)
    box(vox, -15, 14, -11, -9, 26, 33, DH_WALL_DARK)  # the sign: a big M
    for n in range(6):
        box(glow, -4, -3, -12, -12, 27 + n, 27 + n, DH_PINK_GLOW)
        box(glow, 3, 4, -12, -12, 27 + n, 27 + n, DH_PINK_GLOW)
    for n in range(3):
        box(glow, -2 + n, -2 + n, -12, -12, 31 - n, 32 - n, DH_PINK_GLOW)
        box(glow, 2 - n, 2 - n, -12, -12, 31 - n, 32 - n, DH_PINK_GLOW)
    for i in (-32, -12, 8, 26):  # lit posters and benches
        box(vox, i - 1, i + 6, 9, 9, 8, 18, DH_STEEL_LIGHT)
        box(glow, i, i + 5, 8, 8, 9, 17, DH_WINDOW_GLOW if i % 8 else DH_PINK_GLOW)
        box(vox, i, i + 6, 5, 7, 6, 6, DH_RED)
        box(vox, i + 1, i + 1, 5, 7, 4, 5, DH_STEEL_DARK)
        box(vox, i + 5, i + 5, 5, 7, 4, 5, DH_STEEL_DARK)
    vox.update(glow)
    return parts(Body=vox)


# --- 2 Volcano: a small smoking cone, basalt columns, a burnt tree ------------------------------------
def lava_cone():
    vox, glow = {}, {}
    for k in range(0, 24):
        r = 17 - (k // 2) * 1.05
        disc(vox, k, k, lambda kk, r=r: r + .4 * wave(k, 3, k * 2), two(DH_BASALT, DH_BASALT_DARK, .5), r - 4 if k > 2 else None)
    disc(glow, 21, 21, 4, lambda i, j, k: DH_LAVA_GLOW)
    for n, a in enumerate((250, 292, 40)):
        for k in range(1, 23):
            x, y = polar(a + math.sin(k * .5 + n) * 7, 17 - (k // 2) * 1.05 + .3)
            for d in (0, 1):
                glow[(math.floor(x) + d, math.floor(y), k)] = DH_LAVA_GLOW
    for n in range(9):  # rocks round the foot
        x, y = polar(n * 41, 18 + n % 3)
        ellipsoid(vox, (x, y, 1), (2.2 + n % 2, 2, 2), two(DH_BASALT_LIGHT, DH_BASALT))
    for x, y, k, r in ((0, 0, 28, 3.2), (2, 1, 33, 4), (0, 2, 39, 4.6)):
        ellipsoid(vox, (x, y, k), (r, r, r * .8), two(DH_SMOKE, DH_SMOKE_DARK, .6))
    vox.update(glow)
    return parts(Body=vox)


def basalt_columns():
    vox = {}
    for n, (x, y, h) in enumerate(((0, 0, 30), (6, 1, 24), (-6, 1, 26), (3, -5, 18), (-3, -5, 21), (3, 6, 27), (-3, 6, 22), (9, -4, 11), (-9, -4, 14), (12, 3, 16),
                                   (-12, 3, 9), (0, -10, 8), (6, -10, 5), (-7, -10, 11), (9, 7, 12), (-9, 7, 17))):
        for i in range(-3, 3):
            for j in range(-3, 3):
                if abs(i + .5) + abs(j + .5) < 4.6:
                    for k in range(h):
                        vox[(x + i, y + j, k)] = DH_BASALT_LIGHT if k == h - 1 else (DH_BASALT_DARK if k % 7 == 6 or (n + k // 7) % 5 == 0 else DH_BASALT)
    return parts(Body=vox)


def bare_tree(bark, dark, height, glow_c=None, spread=1.0, seed=0):
    vox, glow = {}, {}
    fn = two(bark, dark, .8)
    bend = [(0, 0, 0, 2.6), (1.5, 0, height * .3, 2.1), (-1, 1, height * .55, 1.7), (1, 0, height * .8, 1.2)]
    tube(vox, bend, fn)
    for n in range(6):  # roots
        x, y = polar(n * 60 + seed, 5)
        tube(vox, [(0, 0, 2, 1.6), (x, y, .3, .8)], fn)
    for n in range(8):
        a = n * 137 + seed
        k = height * (.38 + n * .055)
        l = (11 - n * .7) * spread
        x1, y1 = polar(a, l * .55)
        x2, y2 = polar(a + 25, l)
        x3, y3 = polar(a - 20, l * .95)
        tube(vox, [(0, 0, k, 1.2), (x1, y1, k + 3, .95), (x2, y2, k + 8, .6)], fn)
        tube(vox, [(x1, y1, k + 3, .8), (x3, y3, k + 4, .6)], fn)
    if glow_c is not None:
        for (i, j, k) in list(vox):
            if (i, j - 1, k) not in vox and wave(i, j, k, .9) > 1.9:
                glow[(i, j, k)] = glow_c
    vox.update(glow)
    return parts(Body=vox)


def charred_tree():
    return bare_tree(DH_CHAR, DH_CHAR_DARK, 30, DH_EMBER_GLOW, .9)


# --- 3 Moon: a crashed satellite and a stone arch ------------------------------------------------------
def satellite_wreck():
    vox, glow = {}, {}
    ellipsoid(vox, (0, 0, -1), (20, 13, 3), two(DH_MOON, DH_MOON_DARK, .4))
    for k in range(18):  # the body, tilted
        s = k // 3
        box(vox, -6 + s, 5 + s, -5, 5, k + 1, k + 1, lambda i, j, kk: DH_GOLD_DARK if (i + kk * 2) % 5 == 0 or kk % 6 == 0 else DH_GOLD)
    for i in range(8, 27):  # one panel still on, one lying loose
        k = 15 - (i - 8) // 3
        for j in range(-5, 6):
            vox[(i, j, k)] = DH_STEEL_LIGHT if i % 5 == 0 or j == 0 else (DH_PANEL if (i + j) % 7 else DH_PANEL_LIGHT)
    for i in range(-27, -10):
        for j in range(-6, 5):
            if i + j > -29:
                vox[(i, j + (i % 6 == 0), 2 + (i + 27) // 6)] = DH_STEEL_LIGHT if i % 5 == 0 or j == 0 else DH_PANEL
    for i in range(-9, 10):  # the dish on top
        for j in range(-9, 10):
            d = math.hypot(i + .5, j + .5)
            if d < 9:
                vox[(i + 6, j, 20 + int(d * d / 16))] = DH_WHITE if d < 8 else DH_STEEL
    box(vox, 6, 6, 0, 0, 20, 29, DH_STEEL_DARK)
    glow[(6, 0, 30)] = DH_RED_GLOW
    box(glow, -3, 0, -6, -6, 6, 8, DH_CYAN_GLOW)
    vox.update(glow)
    return parts(Body=vox)


def moon_arch():
    vox = {}
    fn = two(DH_MOON, DH_MOON_DARK, .35)
    tube(vox, [(-23, 0, 0, 7), (-20, 1, 13, 5.5), (-11, 0, 24, 4.6), (2, -1, 27, 4.2), (13, 0, 21, 5), (19, 1, 10, 6), (21, 0, 0, 7.5)], fn)
    for x, y, r in ((-31, -3, 4), (30, 2, 4.5), (8, -7, 2.5), (-13, -6, 3)):
        ellipsoid(vox, (x, y, r * .4), (r, r, r), fn)
    return parts(Body=vox)


# --- 4 Polar: a ship stuck in the ice and a tooth of glacier -------------------------------------------
def frozen_ship():
    vox = {}
    hull = lambda i, j, k: DH_RED if k < 5 else (DH_WHITE if k == 11 else (DH_HULL_DARK if (i + k * 3) % 11 == 0 else DH_HULL))
    for i in range(-32, 33):
        t = abs(i) / 32
        w = 9 * (1 - t ** 2.6) if i > 0 else 9 * (1 - t ** 5)
        low = int(6 * max(0, i / 32) ** 3)
        for k in range(low, 13 + (2 if i > 24 else 0)):
            ww = w * min(1, .55 + k * .05)
            for j in range(-math.ceil(ww), math.ceil(ww)):
                if abs(j + .5) <= ww and (abs(j + .5) > ww - 1.6 or k in (low, 10)):
                    vox[(i, j, k)] = hull(i, j, k) if k != 10 or abs(j + .5) > ww - 1.6 else DH_WOOD
    box(vox, -24, -8, -5, 4, 11, 19, lambda i, j, k: DH_GLASS if k in (15, 16, 17) and i % 4 and j in (-5, 4) else DH_WHITE)
    box(vox, -25, -7, -6, 5, 20, 20, DH_SNOW)
    box(vox, -21, -12, -4, 3, 21, 24, DH_WHITE)
    box(vox, -18, -14, -2, 1, 25, 31, lambda i, j, k: DH_RED if k in (27, 28, 29) else DH_HULL_DARK)
    box(vox, 12, 12, -1, 0, 11, 33, DH_WOOD_DARK)  # mast with a boom
    box(vox, 4, 20, -1, -1, 27, 27, DH_WOOD_DARK)
    for i in range(-30, 30, 1):  # snow on the rails, icicles
        if wave(i, 0, 0) > -.5:
            for j in range(-10, 10):
                if (i, j, 12) in vox and (i, j, 13) not in vox:
                    vox[(i, j, 13)] = DH_SNOW
        if i % 3 == 0:
            for n in range(1 + (i * 7) % 4):
                j = min((p for p in range(-10, 1) if (i, p, 10) in vox), default=None)
                if j is not None:
                    vox[(i, j - 1, 10 - n)] = DH_ICE_LIGHT
    for n in range(26):  # the ice that holds it
        a = n * 14
        x, y = math.cos(math.radians(a)) * 33, math.sin(math.radians(a)) * 12
        r = 3 + (n * 5) % 4
        ellipsoid(vox, (x, y, 0), (r, r, r * (.8 + (n % 3) * .3)), two(DH_ICE, DH_ICE_LIGHT, .5))
    return parts(Body=vox)


def glacier_tooth():
    vox = {}
    fn = lambda i, j, k: DH_ICE_DARK if wave(i, j, k * .4, .5) < -1 else (DH_ICE_LIGHT if k % 9 < 2 else DH_ICE)
    for x, y, h, r, lean in ((0, 0, 38, 8, .14), (10, 2, 25, 6, .2), (-10, 1, 29, 6.5, -.16), (4, -7, 15, 4.5, .1), (-6, -7, 12, 4, -.1)):
        for k in range(h):
            q = max(1, r * (1 - (k // 3) * 3 / h) ** .7)
            box(vox, round(x + k * lean - q), round(x + k * lean + q) - 1, round(y - q * .8), round(y + q * .8) - 1, k, k, fn)
    for (i, j, k) in list(vox):
        if (i, j, k + 1) not in vox:
            vox[(i, j, k)] = DH_SNOW
    return parts(Body=vox)


# --- 5 Underwater: a wrecked submarine, a brain coral, sponges --------------------------------------------
def submarine_wreck():
    vox, glow = {}, {}
    steel = lambda i, j, k: DH_RUST if wave(i, j, k, .5) > 1 else (DH_BRASS_DARK if i % 9 == 0 else DH_BRASS)
    for i in range(-32, 27):
        r = 9 * math.sqrt(max(0, 1 - (max(0, abs(i + 3) - 15) / 16) ** 2))
        for j in range(-9, 9):
            for k in range(-9, 9):
                d = math.hypot(j + .5, k + .5)
                if r - 1.8 < d <= r:
                    vox[(i, j, k + 8)] = steel(i, j, k)
    carve(vox, lambda i, j, k: math.hypot(i - 12, (k - 9) * 1.2) < 6 + wave(i, k, 0) and j < 0)  # the hole
    for i in range(7, 18, 3):  # ribs in the hole
        for k in range(3, 15):
            j = -math.sqrt(max(0, 72 - (k - 8) ** 2))
            vox[(i, math.floor(j), k)] = DH_STEEL_DARK
    box(vox, -10, 1, -4, 3, 16, 23, steel)
    box(vox, -11, 2, -5, 4, 24, 24, DH_BRASS_DARK)
    box(vox, -5, -4, -1, 0, 25, 32, DH_STEEL_DARK)
    box(vox, -5, -4, -3, 0, 33, 34, DH_STEEL)
    for x in (-24, -14, -4):  # portholes
        for i in range(-3, 3):
            for k in range(-3, 3):
                d = math.hypot(i + .5, k + .5)
                if d < 3:
                    (glow if d < 1.8 else vox)[(x + i, -10, k + 8)] = DH_SEA_GLOW if d < 1.8 else DH_STEEL
    for n in range(4):  # the screw
        x, y = polar(n * 90 + 30, 6)
        tube(vox, [(28, 0, 8, 1.2), (28, x, 8 + y, 1.6)], lambda i, j, k: DH_BRASS_DARK)
    ellipsoid(vox, (0, 0, -1), (34, 13, 4), two(DH_SAND, DH_SAND_DARK, .4))
    for n in range(7):  # coral that grew on it
        ellipsoid(vox, (-28 + n * 8, -2 + n % 3 * 2, 16 + n % 2), (2.2, 2, 1.8), two(DH_CORAL_PINK, DH_CORAL_ORANGE) if n % 2 else two(DH_CORAL_PURPLE, DH_CORAL_PINK))
    vox.update(glow)
    return parts(Body=vox)


def giant_coral():
    vox, glow = {}, {}
    fn = two(DH_CORAL_PINK, DH_CORAL_PINK_DARK, .7)
    tube(vox, [(0, 0, 0, 4), (0, 0, 8, 3)], fn)
    for n in range(7):
        a = n * 51
        x1, y1 = polar(a, 7)
        x2, y2 = polar(a + 15, 12)
        h = 20 + (n * 7) % 12
        tube(vox, [(0, 0, 6, 2.6), (x1, y1, 13, 2.2), (x2, y2, h, 1.6)], fn)
        x3, y3 = polar(a - 25, 13)
        tube(vox, [(x1, y1, 13, 1.7), (x3, y3, h - 5, 1.4)], fn)
        for x, y, k in ((x2, y2, h + 1), (x3, y3, h - 4)):
            glow[(math.floor(x), math.floor(y), k + 1)] = DH_CORAL_GLOW
            ellipsoid(vox, (x, y, k - .5), (2.1, 2.1, 1.4), lambda i, j, kk: DH_CORAL_ORANGE)
    ellipsoid(vox, (6, -7, 2), (7, 6, 6), lambda i, j, k: DH_CORAL_PURPLE if (i + int(2 * math.sin(k + j * .7))) % 3 else DH_CORAL_PURPLE_DARK)  # brain coral
    ellipsoid(vox, (-8, -6, 1), (5, 5, 4.5), lambda i, j, k: DH_CORAL_ORANGE if (j + int(2 * math.sin(k + i * .7))) % 3 else DH_CORAL_ORANGE_DARK)
    vox.update(glow)
    return parts(Body=vox)


def tube_sponge():
    vox, glow = {}, {}
    for n, (x, y, h, r) in enumerate(((0, 0, 24, 3.4), (6, 1, 17, 2.8), (-6, 1, 19, 3), (2, -6, 11, 2.6), (-4, -5, 8, 2.4), (3, 6, 14, 2.6))):
        light, dark = (DH_SPONGE, DH_SPONGE_DARK) if n % 2 else (DH_CORAL_PURPLE, DH_CORAL_PURPLE_DARK)
        for k in range(h):
            rr = r * (.75 + .3 * k / h)
            for i in range(-5, 5):
                for j in range(-5, 5):
                    d = math.hypot(i + .5, j + .5)
                    if d <= rr and (d > rr - 1.5 or k < h - 3):
                        if k == h - 4 and d <= rr - 1.5:
                            glow[(x + i, y + j, k)] = DH_SEA_GLOW
                        else:
                            vox[(x + i, y + j, k)] = dark if k % 5 == 0 else light
    vox.update(glow)
    return parts(Body=vox)


# --- 6 Desert: the head of a buried pharaoh and broken walls -------------------------------------------------
def buried_pharaoh():
    vox = {}
    stone = two(DH_SANDSTONE, DH_SANDSTONE_DARK, .35, -1.2)
    cloth = lambda i, j, k: DH_TURQUOISE if k % 6 < 2 else DH_GOLD
    for k in range(0, 34):  # headdress, wide at the shoulders
        w = 19 - max(0, k - 18) * .8 - max(0, 10 - k) * .15
        box(vox, -round(w), round(w) - 1, -2, 9, k, k, cloth)
    ellipsoid(vox, (0, 2, 33), (13, 8, 6), cloth)
    box(vox, -9, 8, -9, 0, 3, 29, stone)
    carve(vox, lambda i, j, k: j < -6 and abs(i + .5) > 7.5)
    box(vox, -10, 9, -10, -3, 29, 31, DH_GOLD)  # brow band
    box(vox, -1, 0, -12, -10, 29, 36, DH_GOLD)  # cobra
    box(vox, -2, 1, -13, -12, 34, 37, DH_TURQUOISE)
    for s in (-1, 1):
        c = lambda n: (n if s > 0 else -n - 1)
        for n in range(2, 7):
            for k in range(21, 24):
                vox[(c(n), -10, k)] = DH_DARK if n in (3, 4, 5) and k < 24 else DH_WHITE
            vox[(c(n), -10, 26)] = DH_DARK
        vox[(c(7), -10, 21)] = DH_DARK
        for k in range(17, 24):
            for j in range(-6, -2):
                vox[(c(10), j, k)] = stone(c(10), j, k)
    box(vox, -1, 0, -12, -10, 15, 22, stone)  # nose, chipped
    box(vox, -2, 1, -12, -10, 14, 16, stone)
    vox.pop((0, -12, 15), None)
    box(vox, -4, 3, -10, -10, 10, 11, DH_SANDSTONE_DARK)
    box(vox, -2, 1, -13, -9, -2, 7, lambda i, j, k: DH_TURQUOISE if k % 3 else DH_GOLD)  # beard
    for n, (x, y, r) in enumerate(((-17, -6, 9), (15, -8, 10), (0, -15, 7), (22, 3, 8), (-23, 4, 8), (0, 12, 13))):  # sand against it
        ellipsoid(vox, (x, y, -1), (r * 1.5, r, r * .55), two(DH_SAND, DH_SAND_DARK, .4))
    return parts(Body=vox)


def ruin_wall():
    vox = {}
    def brick(i, j, k):
        if k % 4 == 3 or (i + (k // 4 % 2) * 4) % 8 == 7:
            return DH_SANDSTONE_DARK
        return DH_SANDSTONE_LIGHT if (i // 8 + k // 4) % 4 == 0 else DH_SANDSTONE
    for i in range(-26, 26):
        top = int(17 + 6 * math.sin(i * .17 + 1) + 2 * wave(i, 0, 0, .7))
        if i > 14:
            top = max(3, top - (i - 14) * 2)
        box(vox, i, i, -3, 2, 0, top // 2 * 2, brick)
    carve(vox, lambda i, j, k: abs(i + 6.5) < 5 and k < 11 + math.sqrt(max(0, 25 - (i + 6.5) ** 2)) and k >= 0)  # a doorway
    for i in (-14, 1):
        box(vox, i, i + 1, -4, 3, 0, 14, DH_SANDSTONE_LIGHT)
    for i in range(-24, 24, 6):  # painted signs
        if (i, -3, 8) in vox and abs(i + 6) > 7:
            box(vox, i, i + 1, -4, -4, 7, 10, DH_TURQUOISE if i % 4 else DH_RED)
    for n in range(8):  # fallen blocks
        x = 12 + (n * 5) % 16
        box(vox, x, x + 3, -10 + n % 5, -8 + n % 5, 0, 1 + n % 2, DH_SANDSTONE_LIGHT if n % 2 else DH_SANDSTONE)
    ellipsoid(vox, (-14, -4, -1), (13, 5, 4), two(DH_SAND, DH_SAND_DARK, .4))
    return parts(Body=vox)


# --- 7 Ghost: a mausoleum, a stone angel, a twisted tree --------------------------------------------------------
def mausoleum():
    vox, glow = {}, {}
    stone = two(DH_GRAVE, DH_GRAVE_DARK, .45, -.6)
    box(vox, -17, 16, -14, 13, 0, 1, DH_GRAVE_DARK)
    box(vox, -15, 14, -12, 11, 2, 3, DH_GRAVE_LIGHT)
    box(vox, -12, 11, -8, 9, 4, 22, stone)
    for i in (-14, -6, 4, 12):  # columns
        box(vox, i, i + 1, -12, -11, 4, 22, DH_GRAVE_LIGHT)
        box(vox, i - 1, i + 2, -13, -10, 4, 4, DH_GRAVE_LIGHT)
        box(vox, i - 1, i + 2, -13, -10, 22, 22, DH_GRAVE_LIGHT)
    box(vox, -16, 15, -14, 11, 23, 24, DH_GRAVE_DARK)
    for n in range(8):  # gable roof
        box(vox, -15 + n * 2, 14 - n * 2, -13, 10, 25 + n, 25 + n, two(DH_SLATE, DH_SLATE_DARK, .6))
    box(vox, -4, 3, -9, -8, 4, 17, DH_DARK)
    for i in (-4, -2, 0, 2):  # iron bars
        box(vox, i, i, -10, -10, 4, 17, DH_IRON)
    box(vox, -5, 4, -10, -10, 18, 19, DH_GRAVE_LIGHT)
    box(glow, -3, -3, -9, -9, 6, 13, DH_GHOST_GLOW)
    box(glow, 1, 1, -9, -9, 6, 13, DH_GHOST_GLOW)
    box(glow, -1, -1, -9, -9, 8, 11, DH_GHOST_GLOW)
    box(vox, -1, 0, -13, -12, 33, 41, DH_GRAVE_LIGHT)  # cross
    box(vox, -3, 2, -13, -12, 37, 38, DH_GRAVE_LIGHT)
    for (i, j, k) in list(vox):  # moss and ivy
        if (i, j, k + 1) not in vox and wave(i, j, k, .5) > 1.3:
            vox[(i, j, k)] = DH_MOSS
        elif i < -6 and j <= -8 and (i, j - 1, k) not in vox and wave(i, 0, k, .6) > .7:
            vox[(i, j, k)] = DH_MOSS_DARK
    vox.update(glow)
    return parts(Body=vox)


def angel_statue():
    vox = {}
    stone = two(DH_GRAVE_LIGHT, DH_GRAVE, .7, -1)
    box(vox, -8, 7, -7, 6, 0, 2, DH_GRAVE_DARK)
    box(vox, -6, 5, -5, 4, 3, 9, two(DH_GRAVE, DH_GRAVE_DARK, .5))
    box(vox, -7, 6, -6, 5, 10, 10, DH_GRAVE_LIGHT)
    for k in range(11, 27):  # robe with folds
        r = 5 - (k - 11) * .13
        for i in range(-6, 6):
            for j in range(-5, 5):
                if math.hypot(i + .5, (j + .5) * 1.2) <= r:
                    vox[(i, j, k)] = DH_GRAVE if i % 3 == 0 and k < 22 else DH_GRAVE_LIGHT
    ellipsoid(vox, (0, -1, 30), (3, 3, 3.6), stone)
    box(vox, -2, 1, -4, -4, 29, 30, DH_GRAVE)  # face in the hands
    for s in (-1, 1):
        tube(vox, [(s * 4, 0, 25, 1.4), (s * 4.5, -4, 23, 1.2), (s * 1.3, -5, 28, 1.2)], stone)
        for n in range(9):  # wings: rows of feathers
            x = s * (3 + n * 1.35)
            top, low = 27 + n * 1.3 - (max(0, n - 5) ** 2) * .8, 13 + n * 1.1
            for k in range(int(low), int(top)):
                for d in (0, 1):
                    vox[(math.floor(x) + d, 4 + n // 3, k)] = DH_GRAVE if (k + n) % 5 == 0 else DH_GRAVE_LIGHT
    for (i, j, k) in list(vox):
        if k < 12 and (i, j, k + 1) not in vox and wave(i, j, k, .6) > .9:
            vox[(i, j, k)] = DH_MOSS
    return parts(Body=vox)


def twisted_tree():
    return bare_tree(DH_BARK, DH_BARK_DARK, 40, None, 1.35, 40)


# --- 8 Jungle: a giant tree with roots, a crown and vines -----------------------------------------------------------
def giant_tree():
    vox = {}
    bark = lambda i, j, k: DH_JUNGLE_BARK_DARK if (int(angle_of(i, j) / 14) + k // 9) % 3 == 0 else DH_JUNGLE_BARK
    for k in range(0, 48):
        r = 4.2 + max(0, 9 - k) * .35
        disc(vox, k, k, r, bark)
    for n in range(7):  # buttress roots
        a = n * 51 + 10
        for s in range(12):
            x, y = polar(a + s, 3 + s)
            box(vox, math.floor(x), math.floor(x) + 1, math.floor(y), math.floor(y) + 1, 0, max(1, 13 - s), DH_JUNGLE_BARK)
    leaf = lambda i, j, k: DH_LEAF_LIGHT if wave(i, j, k, .5) > 1.1 else (DH_LEAF if wave(i, j, k, .5) > -1 else DH_LEAF_DARK)
    for n in range(5):  # boughs
        x, y = polar(n * 72 + 20, 15)
        tube(vox, [(0, 0, 34 + n, 2.4), (x * .5, y * .5, 40 + n, 2), (x, y, 46, 1.6)], lambda i, j, k: DH_JUNGLE_BARK)
        ellipsoid(vox, (x, y, 50), (11, 10, 5), leaf)
    ellipsoid(vox, (0, 0, 56), (14, 13, 7), leaf)
    vines = {}
    for n in range(13):
        a = n * 28 + 5
        x, y = polar(a, 14 + n * 5 % 9)
        i, j = math.floor(x), math.floor(y)
        k = min((q for q in range(40, 60) if (i, j, q) in vox), default=None)
        if k is None:
            continue
        for q in range(12 + (n * 7) % 14):
            vines[(i, j, k - 1 - q)] = DH_LEAF_LIGHT if q % 6 == 5 else DH_VINE
    vox.update(vines)
    for (i, j, k) in list(vox):
        if k < 20 and (i, j, k + 1) not in vox:
            vox[(i, j, k)] = DH_MOSS_BRIGHT
    return parts(Body=vox)


ROLES = [
    ("MetroTrack", metro_track, MID), ("MetroStation", metro_station, MID), ("LavaCone", lava_cone, MID), ("BasaltColumns", basalt_columns, 0.6),
    ("CharredTree", charred_tree, MID), ("SatelliteWreck", satellite_wreck, MID), ("MoonArch", moon_arch, BIG), ("FrozenShip", frozen_ship, BIG),
    ("GlacierTooth", glacier_tooth, BIG), ("SubmarineWreck", submarine_wreck, BIG), ("GiantCoral", giant_coral, MID), ("TubeSponge", tube_sponge, MID),
    ("BuriedPharaoh", buried_pharaoh, BIG), ("RuinWall", ruin_wall, MID), ("Mausoleum", mausoleum, MID), ("AngelStatue", angel_statue, MID),
    ("TwistedTree", twisted_tree, 0.6), ("GiantTree", giant_tree, BIG),
]
