# Story maps, set StoryMapC: the models of stages 11-15 (tools/story_stages_c.py). Like
# story_map_shapes_a.py: each model lies over the collision blocks of a marker in Map.Props with the
# same name, so the sizes here follow the blocks in the generator. Own palette
# voxel_kit.STORY_COLORS["StoryMapC"]. Frame: x = right, y = up, z = towards the front (studs).
import math

import voxel_kit as kit
from defense_shapes_a import FINE, parts
from island_shapes_a import wave
from story_map_shapes_a import SMALL, Grid, planks_x, planks_z
from voxel_kit import ellipsoid

globals().update(kit.COLORS)

PLANK_X = planks_x(MR_WOOD_LIGHT, MR_WOOD, MR_WOOD_DARK)
PLANK_Z = planks_z(MR_WOOD_LIGHT, MR_WOOD, MR_WOOD_DARK)


def mix(light, mid, dark, hi=1.2, lo=-1.2):
    return lambda i, j, k: light if wave(i, j, k) > hi else (dark if wave(i + 5, j, k) < lo else mid)


def brick(light, mid, dark):
    return lambda i, j, k: dark if k % 3 == 2 else (light if wave(i // 2, j // 2, k // 3) > 1.4 else mid)


def cobble(light, mid, dark):
    def fn(i, j, k):
        row = k // 2
        if k % 4 == 0 or (i + (row % 2) * 2) % 5 == 0 and (j + row) % 5 == 0:
            return dark
        return light if wave(i // 2, j // 2, row) > 1.2 else mid
    return fn


WOOD = mix(MR_WOOD_LIGHT, MR_WOOD, MR_WOOD_DARK)
STONE = mix(MR_STONE_LIGHT, MR_STONE, MR_STONE_DARK)
FORT = cobble(MR_FORT_LIGHT, MR_FORT, MR_FORT_DARK)
METAL = mix(MR_METAL_LIGHT, MR_METAL, MR_METAL_DARK, 1.6, -1.6)
RUSTY = lambda i, j, k: MR_RUST if wave(i, j, k) > 1.0 else MR_METAL


def disc(g, vox, r, y0, y1, fn, inner=0.0, cx=0.0, cz=0.0):
    n = math.ceil(r / g.v) + 1
    for i in range(-n, n):
        for j in range(-n, n):
            x, z = (i + .5) * g.v, (j + .5) * g.v
            if inner <= math.hypot(x, z) <= r:
                g.box(vox, cx + i * g.v, cx + (i + 1) * g.v, y0, y1, cz + j * g.v, cz + (j + 1) * g.v, fn)


def shell(g, vox, w, d, h, wall_x, wall_z, floor, t=1.0, gap=5.0, door=7.5, trim=None, windows=None):
    """Floor and walls you can walk into, the door gap in the front (like house() in the generator)."""
    g.box(vox, -w / 2, w / 2, 0, .5, -d / 2, d / 2, floor)
    g.box(vox, -w / 2, w / 2, 0, h, -d / 2, -d / 2 + t, wall_x)
    for s in (-1, 1):
        x0 = -w / 2 if s < 0 else w / 2 - t
        g.box(vox, x0, x0 + t, 0, h, -d / 2, d / 2, wall_z)
        xs = -w / 2 if s < 0 else gap / 2
        g.box(vox, xs, xs + (w - gap) / 2, 0, h, d / 2 - t, d / 2, wall_x)
        if windows is not None:
            g.box(vox, x0, x0 + t, h * .5 - 1, h * .5 + 1, -d / 6 - 1, -d / 6 + 1, windows)
        if trim is not None:
            p = s * gap / 2
            g.box(vox, p - (0 if s > 0 else .5), p + (.5 if s > 0 else 0), 0, door + .5, d / 2, d / 2 + .5, trim)
    g.box(vox, -gap / 2, gap / 2, door, h, d / 2 - t, d / 2, wall_x)
    if trim is not None:
        g.box(vox, -gap / 2 - .5, gap / 2 + .5, door, door + .5, d / 2, d / 2 + .5, trim)


def gable(g, vox, w, d, h, slope, over, tiles, wall, t=1.0):
    run, tan = w / 2 + over, math.tan(math.radians(slope))
    x = -run
    while x < run - 1e-6:
        top = round((h + tan * (run - abs(x + .25))) * 2) / 2
        g.box(vox, x, x + .5, top - 1, top, -d / 2 - 1, d / 2 + 1, tiles)
        if abs(x + .25) < w / 2 and top - 1 > h:
            for z0 in (-d / 2, d / 2 - t):
                g.box(vox, x, x + .5, h, top - 1, z0, z0 + t, wall)
        x += .5


# --- Stage 11: the mushroom forest ------------------------------------------------------------------
def mushroom(stem_r, stem_h, cap_r, cap_h, cap, spots, gills):
    def build():
        g, vox = Grid(FINE), {}
        stem = lambda i, j, k: MR_STEM_DARK if wave(i * 2, j * 2, k // 3) > 1.3 else MR_STEM
        for k in range(int(stem_h * 2)):
            y = k / 2
            r = stem_r * (1.35 - .35 * min(1, y / 3)) if y < 3 else stem_r * (.86 + .14 * abs(math.sin(y / stem_h * math.pi)))
            disc(g, vox, r, y, y + .5, stem)
        disc(g, vox, stem_r * 1.5, stem_h * .74, stem_h * .74 + .5, MR_STEM_DARK, inner=stem_r * .6)  # the skirt
        light, mid, dark = cap
        for k in range(int(cap_h * 2)):
            f = k / (cap_h * 2)
            r = cap_r * math.sqrt(max(0, 1 - f ** 1.7))
            def color(i, j, kk, f=f):
                spot = math.sin(i * .62 + 1) * math.sin(j * .57 + f * 5) > .62
                return spots if spot and f > .12 else (light if wave(i, j, kk) > 1.5 else (dark if f < .12 else mid))
            disc(g, vox, r, stem_h + k / 2, stem_h + k / 2 + .5, color, inner=0 if k > cap_h * 2 - 4 else max(0, r - 3))
        disc(g, vox, cap_r - 1, stem_h, stem_h + .5, MR_GILL)  # gills: dark rays, glowing ones between them
        for i, j, k in [p for p in vox if p[2] == int(stem_h * 2)]:
            a = math.degrees(math.atan2(j + .5, i + .5)) % 24
            if a < 5 and stem_r + 1 < math.hypot(i, j) / 2 < cap_r - 1.5:
                vox[(i, j, k)] = gills
        return parts(Body=vox)
    return build


def mushroom_glow():
    g, vox = Grid(SMALL), {}
    for x, h, z, r in ((0, 2.4, 0, 1.1), (1.3, 1.6, .6, .8), (-1, 1.2, -.8, .7), (-.7, .7, 1.1, .5)):
        disc(g, vox, .3, 0, h, MR_STEM, cx=x, cz=z)
        for k in range(4):
            disc(g, vox, r * math.sqrt(1 - (k / 4) ** 2), h + k * .25, h + k * .25 + .25, MR_TEAL_CORE_GLOW if k == 3 else MR_TEAL_GLOW, cx=x, cz=z)
    return parts(Body=vox)


def rotten_log():
    g, vox = Grid(FINE), {}
    for i in range(-4, 4):
        for k in range(0, 7):
            r = math.hypot(i / 2 + .25, k / 2 + .25 - 1.75)
            if .95 < r < 1.9:
                g.box(vox, i / 2, i / 2 + .5, k / 2, k / 2 + .5, -9 + (k % 3) * .5, 9 - (k % 2), lambda a, b, c: MR_MOSS if c > 4 and wave(a, b, 0) > .2 else (MR_BARK_DARK if wave(a, b // 3, c) > 1 else MR_BARK))
    for n, (z, y) in enumerate(((3, 1.5), (4.5, 2.5), (-4, 1.5), (-5, 2.5))):  # shelves of fungus
        s = 1 if n < 2 else -1
        g.box(vox, 1.5 if s > 0 else -3, 3 if s > 0 else -1.5, y, y + .5, z - 1, z + 1, MR_FUNGUS)
    return parts(Body=vox)


def mushroom_hut():
    """Over house(13 x 12, h 9): round-topped walls of stem under a big red cap."""
    g, vox = Grid(FINE), {}
    wall = lambda i, j, k: MR_STEM_DARK if (i + j) % 6 == 0 else MR_STEM
    shell(g, vox, 13, 12, 9, wall, wall, MR_WOOD_DARK, trim=MR_WOOD, windows=MR_LAMP_GLOW)
    for k in range(13):
        f = k / 13
        r = 10.5 * math.sqrt(1 - f ** 1.8)
        def color(i, j, kk, f=f):
            return MR_CAP_SPOT if math.sin(i * .55 + 1) * math.sin(j * .5 + f * 4) > .66 and f > .1 else (MR_RED_CAP_DARK if f < .1 else MR_RED_CAP)
        disc(g, vox, r, 8.5 + k / 2, 9 + k / 2, color, inner=0 if k > 8 or k == 0 else max(0, r - 3))
    for i, j, k in [p for p in vox if p[2] == 17 and abs(p[0]) < 12 and abs(p[1]) < 11]:
        vox[(i, j, k)] = MR_GILL
    disc(g, vox, .8, 13, 18, MR_METAL_DARK, cx=4, cz=-3)  # a stove pipe
    return parts(Body=vox)


def signal_mast():
    g, vox = Grid(SMALL), {}
    g.box(vox, -1.5, 1.5, 0, 3.5, -1, 1, lambda i, j, k: MR_ARMY_DARK if k % 7 == 0 else MR_ARMY)
    g.box(vox, -1, 1, 2, 3, 1, 1.25, MR_BLACK)  # dials
    for x in (-.75, 0, .75):
        g.box(vox, x - .25, x + .25, 1, 1.5, 1, 1.25, MR_BRASS)
    for k in range(48):  # a lattice mast
        y, w = 3.5 + k * .25, .75 - k * .01
        for sx in (-1, 1):
            for sz in (-1, 1):
                g.box(vox, sx * w - .12, sx * w + .12, y, y + .25, -.4 + sz * w - .12, -.4 + sz * w + .12, MR_METAL)
        if k % 6 < 1:
            g.box(vox, -w, w, y, y + .25, -.4 - w, -.4 + w, MR_METAL_DARK)
    g.box(vox, -2, 2, 13, 13.25, -.5, -.25, MR_METAL_LIGHT)
    for x in (-2, -1, 1, 1.75):
        g.box(vox, x, x + .25, 12.25, 14, -.5, -.25, MR_METAL_LIGHT)
    g.box(vox, -.5, .5, 15.5, 16.5, -.9, .1, MR_RED_GLOW)
    return parts(Body=vox)


# --- Stage 12: the storm cliff ----------------------------------------------------------------------
def storm_generator():
    g, vox = Grid(SMALL), {}
    g.box(vox, -2.25, 2.25, 0, .5, -1.5, 1.5, MR_BLACK)
    g.box(vox, -2.25, 2.25, .5, 3.25, -1.25, 1.25, lambda i, j, k: MR_ARMY_DARK if i % 6 == 0 and i < 0 else (MR_RUST if wave(i, j, k) > 2 else MR_ARMY))
    g.box(vox, 0, 1.75, 1.25, 3, 1.25, 1.5, MR_METAL_DARK)  # the panel behind the switch
    g.box(vox, -2, -.5, 1, 2.75, 1.25, 1.5, lambda i, j, k: MR_BLACK if k % 2 else MR_METAL)  # the grille
    disc(g, vox, .5, 3.25, 6.25, MR_METAL_DARK, inner=.2, cx=-1.5)
    g.box(vox, -2.25, 2.25, 3.25, 3.5, -1.25, 1.25, MR_METAL)
    g.box(vox, .5, 1.75, 3.5, 4.25, -.75, .5, MR_BRASS)
    return parts(Body=vox)


def lightning_rod():
    g, vox = Grid(SMALL), {}
    g.box(vox, -1.25, 1.25, 0, 1, -1.25, 1.25, STONE)
    disc(g, vox, .3, 1, 17.25, MR_METAL)
    for y in (4, 8, 12):
        disc(g, vox, .7, y, y + .5, MR_COPPER)
    for y in (14, 15):  # insulators
        disc(g, vox, 1, y, y + .25, MR_STONE_LIGHT)
    disc(g, vox, .55, 17.25, 18.25, MR_SPARK_GLOW)
    return parts(Body=vox)


def standing_stone(w, h, d, light, mid, dark, moss):
    def build():
        g, vox = Grid(FINE), {}
        for k in range(int(h * 2)):
            y = k / 2
            t = max(0, y - h * .6) / (h * .4)
            x0, x1 = -w / 2 + t * t * 1.0, w / 2 - t * t * .6
            g.box(vox, round(x0 * 2) / 2, round(x1 * 2) / 2, y, y + .5, -d / 2, d / 2, lambda i, j, kk: moss if wave(i, j, kk) > 1.9 else (dark if (kk + i // 3) % 7 == 0 else (light if wave(i + 3, j, kk) > 1 else mid)))
        g.box(vox, -w / 2 - .5, w / 2 + .5, 0, 1, -1.5, 1.5, mix(mid, dark, dark))
        return parts(Body=vox)
    return build


def weather_station():
    """Over house(18 x 15, h 10): grey boards, a tin roof, a wind meter on top."""
    g, vox = Grid(FINE), {}
    board = lambda i, j, k: MR_GREY_DARK if k % 4 == 0 else (MR_GREY_LIGHT if wave(i // 6, j // 6, k // 2) > .8 else MR_GREY)
    shell(g, vox, 18, 15, 10, board, board, MR_WOOD_DARK, trim=MR_WHITE, windows=MR_LAMP_GLOW)
    gable(g, vox, 18, 15, 10, 28, 1.0, lambda i, j, k: MR_SLATE_DARK if j % 3 == 0 else MR_SLATE, board)
    for x in (-6, 6):  # shutters beside lit windows in the front
        g.box(vox, x - 1, x + 1, 4, 6.5, 7, 7.5, MR_LAMP_GLOW)
        for s in (-1, 1):
            g.box(vox, x + s * 1.5 - .5, x + s * 1.5 + .5, 3.5, 7, 7.5, 8, MR_RED_PAINT)
    g.box(vox, -.5, .5, 14.5, 19, -.5, .5, MR_METAL)
    for x0, x1, z0, z1 in ((-2.5, 2.5, -.25, .25), (-.25, .25, -2.5, 2.5)):
        g.box(vox, x0, x1, 19, 19.5, z0, z1, MR_METAL_LIGHT)
    for x, z in ((-3, 0), (2.5, 0), (0, -3), (0, 2.5)):
        g.box(vox, x, x + .5, 18.5, 20, z - .5, z + .5, MR_RED_PAINT)
    return parts(Body=vox)


def weather_vane():
    g, vox = Grid(SMALL), {}
    disc(g, vox, 2.5, 0, .75, STONE)
    disc(g, vox, 1.75, .75, 1.5, STONE)
    disc(g, vox, .4, 1.5, 17, MR_METAL)
    for y in (5, 10):
        disc(g, vox, .75, y, y + .25, MR_METAL_DARK)
    g.box(vox, -4.5, 4.5, 14.5, 14.75, -.12, .12, MR_METAL_LIGHT)
    g.box(vox, -.12, .12, 14.5, 14.75, -4.5, 4.5, MR_METAL_LIGHT)
    for x in (-4.5, 4):
        g.box(vox, x, x + .5, 14.25, 15.25, -.25, .25, MR_BRASS)
    for k in range(9):  # a fish that turns with the wind
        h = 1.2 * math.sin((k + 1) / 10 * math.pi)
        g.box(vox, -.12, .12, 17.6 - h, 17.6 + h, -2 + k * .4, -1.6 + k * .4, MR_RED_PAINT)
    g.box(vox, -.12, .12, 16.8, 18.4, -2.6, -2, MR_RED_PAINT)
    return parts(Body=vox)


# --- Stage 13: the lava coast -----------------------------------------------------------------------
def measure_post():
    g, vox = Grid(SMALL), {}
    g.box(vox, -2.5, 2.5, 2.5, 3, -1.25, 1.25, MR_METAL_LIGHT)
    for x in (-2.5, 2):
        for z in (-1.25, .75):
            g.box(vox, x, x + .5, 0, 2.5, z, z + .5, MR_METAL_DARK)
    g.box(vox, -2, 2, 1, 1.25, -1, 1, MR_METAL_DARK)
    for i in range(-3, 3):  # the drum with paper
        for k in range(6):
            if math.hypot(i + .5, k - 2.5) < 3.2:
                g.box(vox, -2, -.5, 3 + k * .25, 3.25 + k * .25, i * .25, i * .25 + .25, lambda a, b, c: MR_PAPER if a % 3 else MR_RED_PAINT)
    g.box(vox, 2, 2.5, 0, 11, -2, -1.5, MR_METAL)
    for y in (3, 6, 9):
        g.box(vox, 1.75, 2.75, y, y + .25, -2.25, -1.25, MR_RED_PAINT)
    g.box(vox, 1.75, 2.75, 11, 11.75, -2.25, -1.25, MR_RED_GLOW)
    return parts(Body=vox)


def observatory():
    g, vox = Grid(FINE), {}
    wall = brick(MR_BRICK_LIGHT, MR_BRICK, MR_BRICK_DARK)
    shell(g, vox, 20, 16, 11, wall, wall, STONE, gap=8, door=8.5, trim=MR_BRASS, windows=MR_LAMP_GLOW)
    g.box(vox, -10.5, 10.5, 11, 12, -8.5, 8.5, lambda i, j, k: MR_STONE_DARK if (i + j) % 8 == 0 else MR_STONE)
    copper = lambda i, j, k: MR_COPPER_LIGHT if (math.degrees(math.atan2(j + .5, i + .5)) % 30) < 4 else (MR_COPPER_GREEN if wave(i, j, k) > 1.2 else MR_COPPER)
    for k in range(14):
        y = k / 2
        r = 6.5 * math.sqrt(max(0, 1 - (y / 7.2) ** 2))
        disc(g, vox, r, 12 + y, 12.5 + y, copper, inner=max(0, r - 1.5) if k < 12 else 0)
    for p in [p for p in vox if p[2] >= 24 and abs(p[0]) < 3 and p[1] < 0]:  # the slit for the telescope
        vox.pop(p)
    for n in range(14):  # the telescope, looking up to the front
        z, y = -1 + n * .75, 14 + n * .5
        w = 1.5 if n > 9 else 1
        g.box(vox, -w, w, y - w, y + w, z, z + .75, MR_BRASS if n in (4, 9, 13) else MR_METAL_DARK)
    g.box(vox, -1, 1, 20, 21, 9.25, 9.75, MR_GLASS)
    return parts(Body=vox)


def basalt_columns():
    g, vox = Grid(FINE), {}
    for n, (x, h, z) in enumerate(((0, 9, 0), (2.3, 6.4, .6), (-2.1, 7.4, -.8), (.5, 4, 2.4), (-1.6, 3, 1.9), (2.4, 3, 2.6), (.4, 6, -2.2))):
        side = lambda i, j, k, n=n: MR_BASALT_DARK if (i + j + n) % 3 == 0 else (MR_BASALT_LIGHT if n % 3 == 0 else MR_BASALT)
        disc(g, vox, 1.35, 0, h, side, cx=round(x * 2) / 2, cz=round(z * 2) / 2)
        disc(g, vox, 1.35, h - .5, h, MR_BASALT_LIGHT, cx=round(x * 2) / 2, cz=round(z * 2) / 2)
    return parts(Body=vox)


def lava_vent():
    g, vox = Grid(FINE), {}
    crust = lambda i, j, k: MR_LAVA_GLOW if (i * 5 + j * 3 + k) % 17 == 0 else (MR_BASALT_DARK if wave(i, j, k) > .5 else MR_BASALT)
    for k in range(8):
        r = 3.4 - k * .2
        disc(g, vox, r, k / 2, k / 2 + .5, crust, inner=0 if k < 7 else 1.3)
    disc(g, vox, 1.4, 3.5, 4, MR_LAVA_GLOW)
    disc(g, vox, .8, 3.5, 4, MR_LAVA_CORE_GLOW)
    return parts(Body=vox)


def burnt_tree():
    g, vox = Grid(FINE), {}
    bark = lambda i, j, k: MR_EMBER_GLOW if wave(i, j, k) > 2.6 else (MR_CHAR if wave(i, j, k // 2) > .4 else MR_BLACK)
    g.tube(vox, [(*g.ij(0, 0, 0), 1.2), (*g.ij(.2, 5, 0), .7), (*g.ij(-.2, 10, 0), .4)], bark)
    for x, y, z, y0 in ((3.5, 10, 0, 6.5), (-3, 9, .8, 5.5), (.5, 11.5, -2.5, 8), (1.6, 0, 1.4, 1), (-1.6, 0, -1, 1)):
        g.tube(vox, [(*g.ij(0, y0, 0), .45), (*g.ij(x, y, z), .3)], bark)
    return parts(Body=vox)


# --- Stage 14: the mist archipelago -----------------------------------------------------------------
def lantern_house():
    """White walls, a red gallery and roof; the lantern itself (Glow) is part of the search step."""
    g, vox = Grid(FINE), {}
    wall = brick(MR_WHITE, MR_WHITE, MR_WHITE_DARK)
    shell(g, vox, 12, 12, 11, wall, wall, STONE, trim=MR_BLUE)
    for s in (-1, 1):
        g.box(vox, s * 5.5 - .5, s * 5.5 + .5, 4.5, 7, -1, 1, MR_GLASS)
    g.box(vox, -6.5, 6.5, 11, 12, -6.5, 6.5, MR_RED_PAINT)
    for s in (-1, 1):  # a rail round the gallery
        for n in range(-6, 7, 3):
            g.box(vox, n - .25, n + .25, 12, 13.5, s * 6 - .25, s * 6 + .25, MR_WHITE)
            g.box(vox, s * 6 - .25, s * 6 + .25, 12, 13.5, n - .25, n + .25, MR_WHITE)
        g.box(vox, -6.5, 6.5, 13.5, 14, s * 6 - .25, s * 6 + .25, MR_RED_DARK)
        g.box(vox, s * 6 - .25, s * 6 + .25, 13.5, 14, -6.5, 6.5, MR_RED_DARK)
        for t in (-1, 1):
            g.box(vox, s * 4 - .5, s * 4 + .5, 12, 18, t * 4 - .5, t * 4 + .5, MR_WOOD_DARK)
    for n in range(7):
        r = 5.5 - n * .8
        g.box(vox, -round(r * 2) / 2, round(r * 2) / 2, 18 + n / 2, 18.5 + n / 2, -round(r * 2) / 2, round(r * 2) / 2, MR_RED_DARK if n % 3 == 0 else MR_RED_PAINT)
    g.box(vox, -.5, .5, 21.5, 23, -.5, .5, MR_BRASS)
    return parts(Body=vox)


def outlook():
    g, vox = Grid(FINE), {}
    g.box(vox, -6, 6, .5, 1, -4.5, 4.5, lambda i, j, k: MR_WOOD_DARK if i % 4 == 0 else (MR_WOOD_LIGHT if wave(i // 4, j // 6, 0) > 1 else MR_WOOD))
    for x in (-5.5, 0, 5.5):
        for z in (-4, 4):
            g.box(vox, x - .5, x + .5, 0, .5, z - .5, z + .5, MR_WOOD_DARK)
        g.box(vox, x - .5, x + .5, 1, 4.5, -4.5, -4, WOOD)
    g.box(vox, -6, 6, 4, 4.5, -4.5, -4, WOOD)
    g.box(vox, -6, 6, 2.5, 3, -4.5, -4, WOOD)
    g.box(vox, -3, 3, 0, .5, 4.5, 6.5, WOOD)
    return parts(Body=vox)


def mist_willow():
    g, vox = Grid(FINE), {}
    bark = mix(MR_DRIFT_LIGHT, MR_DRIFT, MR_DRIFT_DARK)
    g.tube(vox, [(*g.ij(0, 0, 0), 1.3), (*g.ij(.5, 4, .2), .9), (*g.ij(0, 9, 0), .8)], bark)
    leaf = mix(MR_WILLOW_LIGHT, MR_WILLOW, MR_WILLOW_DARK)
    ellipsoid(vox, g.ij(0, 10.4, 0), (10, 10, 3.4), leaf)
    for n in range(22):
        a = n * 2.399
        r = 2.6 + (n % 4) * .6
        x, z = round(math.cos(a) * r * 2) / 2, round(math.sin(a) * r * 2) / 2
        g.box(vox, x, x + .5, 4 + (n * 7 % 5) * .5, 10, z, z + .5, leaf)
    return parts(Body=vox)


def mist_reeds():
    g, vox = Grid(SMALL), {}
    for n, (x, h, z) in enumerate(((0, 4, 0), (.9, 3, .5), (-.8, 3.4, .6), (.3, 2.6, -.9), (-.5, 3.8, -.6), (1.2, 2.2, -.4), (-1.3, 2.4, -.1))):
        g.box(vox, x, x + .25, 0, h, z, z + .25, MR_REED_DARK if n % 2 else MR_REED)
        if n % 2 == 0:
            g.box(vox, x - .12, x + .37, h - .25, h + .75, z - .12, z + .37, MR_BARK)
    return parts(Body=vox)


def old_rowboat():
    g, vox = Grid(FINE), {}
    for n in range(-9, 9):
        z = n / 2
        w = 2 * math.sqrt(max(0, 1 - ((abs(z + .25) / 4.8) ** 3)))
        w = max(.5, round(w * 2) / 2)
        g.box(vox, -w, w, 0, .5, z, z + .5, MR_DRIFT_DARK)
        for s in (-1, 1):
            x = s * w
            if (n, s) in ((2, 1), (3, 1), (4, 1)):  # a hole in the side
                continue
            g.box(vox, x - (.5 if s > 0 else 0), x + (0 if s > 0 else .5), .5, 1.5 + (.5 if abs(n) > 6 else 0), z, z + .5, MR_DRIFT_LIGHT if n % 5 == 0 else MR_DRIFT)
    g.box(vox, -1.5, 1.5, 1, 1.5, -.5, .5, MR_DRIFT_LIGHT)
    return parts(Body=vox)


# --- Stage 15: the last harbour ---------------------------------------------------------------------
def warehouse():
    g, vox = Grid(FINE), {}
    wall = brick(MR_BRICK_LIGHT, MR_BRICK, MR_BRICK_DARK)
    for box in ((-12, 12, -9, -8), (-12, 12, 8, 9), (-12, -11, -9, 9), (11, 12, -9, 9)):
        g.box(vox, box[0], box[1], 0, 13, box[2], box[3], wall)
    for x in (-12, -6, 5, 11):  # piers in the wall
        g.box(vox, x, x + 1, 0, 13, 9, 9.5, MR_BRICK_DARK)
    g.box(vox, -4.5, 4.5, 0, 9, 9, 9.5, lambda i, j, k: MR_WOOD_DARK if i % 4 == 0 or k in (3, 12) else MR_WOOD)
    g.box(vox, -5, 5, 9, 9.5, 9, 10, MR_METAL_DARK)
    for s in (-1, 1):
        g.box(vox, s * 8.5 - 1.5, s * 8.5 + 1.5, 7.5, 9.5, 9, 9.5, MR_LAMP_GLOW)
        g.box(vox, s * 8.5 - 2, s * 8.5 + 2, 7, 7.5, 9, 10, MR_STONE)
    tiles = lambda i, j, k: MR_SLATE_DARK if i % 4 == 0 else MR_SLATE
    z = -10
    while z < 10:
        top = 13 + round((10 - abs(z + .25)) * .42 * 2) / 2
        g.box(vox, -13, 13, top - .5, top + .5, z, z + .5, tiles)
        if abs(z + .25) < 9 and top - .5 > 13:
            for x0 in (-12, 11):
                g.box(vox, x0, x0 + 1, 13, top - .5, z, z + .5, wall)
        z += .5
    return parts(Body=vox)


def harbor_crane():
    g, vox = Grid(FINE), {}
    paint = lambda i, j, k: MR_RUST if wave(i, j, k) > 1.1 else MR_CRANE
    for x in (-5, 5):
        for z in (-4, 4):
            g.box(vox, x - 1, x + 1, 0, 1, z - 1, z + 1, MR_METAL_DARK)
            g.box(vox, x - .5, x + .5, 1, 18, z - .5, z + .5, paint)
        for n in range(16):  # cross braces
            y, w = 3 + n * .9, -4 + n * .5
            g.box(vox, x - .25, x + .25, y, y + 1, w, w + .5, MR_CRANE_DARK)
            g.box(vox, x - .25, x + .25, y, y + 1, -w - .5, -w, MR_CRANE_DARK)
    g.box(vox, -6, 6, 18, 20, -5, 5, paint)
    g.box(vox, -2.5, 2.5, 20, 25, -2.5, 2.5, lambda i, j, k: MR_GLASS if 44 <= k < 48 and j < 0 else MR_GREY)
    g.box(vox, -3, 3, 25, 25.5, -3, 3, MR_GREY_DARK)
    for n in range(60):  # the boom: a lattice
        z = -2 + n * .5
        for x in (-1, .5):
            g.box(vox, x, x + .5, 25.5, 26, z, z + .5, paint)
        if n % 4 < 2:
            g.box(vox, -1, 1, 25.5 + (n % 4) * .5, 26 + (n % 4) * .5, z, z + .5, MR_CRANE_DARK)
        g.box(vox, -.25, .25, 26.5, 27, z, z + .5, paint)
    g.box(vox, -.25, .25, 13, 25.5, 25, 25.5, MR_BLACK)
    g.box(vox, -1, 1, 12, 13, 24.5, 26, MR_METAL_DARK)
    g.box(vox, -.5, .5, 11, 12, 25, 25.5, MR_METAL)
    g.box(vox, -.5, .5, 25.5, 26.5, -3, -2, MR_RED_GLOW)
    return parts(Body=vox)


def crate_stack():
    g, vox = Grid(FINE), {}
    for n, (cx, y, cz) in enumerate(((-2.25, 0, 0), (2.25, 0, .5), (0, 4, 0))):
        def fn(i, j, k, cx=cx, y=y, cz=cz):
            a, b, c = (i + .5) / 2 - cx, -(j + .5) / 2 - cz, (k + .5) / 2 - y - 2
            edge = sum(abs(v) > 1.5 for v in (a, b, c))
            return MR_WOOD_DARK if edge >= 2 else (MR_WOOD_LIGHT if (i + j + k) % 5 == 0 else MR_WOOD)
        g.box(vox, cx - 2, cx + 2, y, y + 4, cz - 2, cz + 2, fn)
    return parts(Body=vox)


def bollard():
    g, vox = Grid(SMALL), {}
    disc(g, vox, 1.4, 0, .25, MR_METAL_DARK)
    disc(g, vox, .9, .25, 2.5, MR_BLACK)
    disc(g, vox, 1.4, 2.5, 3.25, MR_METAL_DARK)
    for y in (.75, 1.25, 1.75):  # a rope round it
        disc(g, vox, 1.15, y, y + .25, MR_ROPE, inner=.8)
    return parts(Body=vox)


def fort_wall():
    """24 studs of wall; the front (+z) is the harbour side, the battlements stand there too."""
    g, vox = Grid(FINE), {}
    for y0, y1, z0, z1 in ((0, 18, 2, 2.5), (0, 18, -2.5, -2)):
        g.box(vox, -12, 12, y0, y1, z0, z1, FORT)
    g.box(vox, -12, 12, 0, 1.5, 2.5, 3, MR_FORT_DARK)
    g.box(vox, -12, 12, 18, 19, -3.5, 3.5, lambda i, j, k: MR_FORT_LIGHT if (i + j) % 9 == 0 else MR_FORT)
    for k in range(4):
        x = k * 6 - 9
        g.box(vox, x - 1.5, x + 1.5, 19, 22, -3.5, -2, FORT)
        g.box(vox, x + 2.5, x + 3.5, 8, 11, 2.5, 3, MR_BLACK)  # arrow slits
    return parts(Body=vox)


def haven_tower():
    g, vox = Grid(FINE), {}
    for b in ((-6, 6, 5, 6), (-6, 6, -6, -5), (-6, -5, -6, 6), (5, 6, -6, 6)):
        g.box(vox, b[0], b[1], 0, 26, b[2], b[3], FORT)
    for sx in (-1, 1):
        for sz in (-1, 1):
            g.box(vox, sx * 6 - .5, sx * 6 + .5, 0, 26, sz * 6 - .5, sz * 6 + .5, MR_FORT_LIGHT)
    g.box(vox, -7, 7, 26, 28, -7, 7, FORT)
    for n in range(-6, 7, 4):
        for s in (-1, 1):
            g.box(vox, n - 1, n + 1, 28, 30, s * 6.5 - .5, s * 6.5 + .5, FORT)
            g.box(vox, s * 6.5 - .5, s * 6.5 + .5, 28, 30, n - 1, n + 1, FORT)
    for n in range(11):
        r = 5 - n * .5
        g.box(vox, -r, r, 28 + n, 29 + n, -r, r, MR_PURPLE_DARK if n % 3 == 0 else MR_PURPLE) if r > 0 else None
    g.box(vox, -1, 1, 14, 18, 6, 6.5, MR_LAMP_GLOW)
    g.box(vox, -1.5, 1.5, 13.5, 14, 6, 7, MR_FORT_LIGHT)
    g.box(vox, -2, 2, 4.5, 13, 6, 6.5, lambda i, j, k: MR_BRASS if abs(i + .5) < 2 and 14 <= k < 20 else (MR_PURPLE_DARK if abs(i + .5) > 3 else MR_PURPLE))
    return parts(Body=vox)


def fort_cell():
    g, vox = Grid(FINE), {}
    shell(g, vox, 14, 12, 10, FORT, FORT, MR_FORT_DARK, trim=MR_WOOD_DARK)
    for s in (-1, 1):  # barred windows
        g.box(vox, s * 6.5 - .5, s * 6.5 + .5, 5, 7, -2, 1, lambda i, j, k: MR_METAL_DARK if j % 2 else MR_BLACK)
    for n in range(7):
        w, d = 7.5 - n * .5, 6.5 - n * .75
        g.box(vox, -w, w, 10 + n / 2, 10.5 + n / 2, -round(d * 2) / 2, round(d * 2) / 2, MR_SLATE_DARK if n % 2 else MR_SLATE)
    return parts(Body=vox)


def fort_well():
    g, vox = Grid(FINE), {}
    disc(g, vox, 3.6, 0, 2.5, FORT, inner=2.4)
    disc(g, vox, 2.4, 0, 1.5, MR_WATER)
    for s in (-1, 1):
        g.box(vox, s * 3 - .5, s * 3 + .5, 2.5, 7, -.5, .5, WOOD)
    g.box(vox, -3, 3, 5.5, 6, -.25, .25, MR_WOOD_DARK)
    g.box(vox, -.25, .25, 4, 5.5, -.25, .25, MR_ROPE)
    g.box(vox, -.5, .5, 3, 4, -.5, .5, MR_WOOD_LIGHT)
    for n in range(6):
        g.box(vox, -4.5, 4.5, 6.5 + n / 2, 7 + n / 2, -3 + n / 2, 3 - n / 2, MR_PURPLE_DARK if n % 2 else MR_PURPLE)
    return parts(Body=vox)


def fort_cannon():
    g, vox = Grid(SMALL), {}
    g.box(vox, -1.25, -.75, .5, 2.25, -2.5, 2.5, WOOD)
    g.box(vox, .75, 1.25, .5, 2.25, -2.5, 2.5, WOOD)
    g.box(vox, -1, 1, .75, 1.25, -2, 2, MR_WOOD_DARK)
    for s in (-1, 1):
        for z in (-1.75, 1.75):
            for a in range(-3, 3):
                for k in range(6):
                    if math.hypot(a + .5, k - 2.5) < 3:
                        x = 1.25 if s > 0 else -1.75
                        g.box(vox, x, x + .5, k * .25, k * .25 + .25, z + a * .25, z + a * .25 + .25, MR_METAL_DARK if k in (2, 3) and a in (-1, 0) else MR_WOOD_DARK)
    for n in range(28):  # the barrel
        z = -2.5 + n * .25
        r = 1.0 if n < 3 or n in (12, 13) or n > 25 else .85 - n * .006
        for a in range(-4, 4):
            for k in range(-4, 4):
                q = math.hypot(a + .5, k + .5) * .25
                if q <= r and not (n > 23 and q < .4):
                    y = 2.75 + n * .035
                    g.box(vox, a * .25, a * .25 + .25, y + k * .25, y + k * .25 + .25, z, z + .25, MR_BLACK if n > 2 else MR_METAL_DARK)
    return parts(Body=vox)


ROLES = [
    ("MushroomTall", mushroom(1.9, 19.5, 10, 6.5, (MR_RED_CAP_LIGHT, MR_RED_CAP, MR_RED_CAP_DARK), MR_CAP_SPOT, MR_TEAL_GLOW), FINE),
    ("MushroomMid", mushroom(1.2, 9.5, 5.5, 4.5, (MR_BLUE_CAP_LIGHT, MR_BLUE_CAP, MR_BLUE_CAP_DARK), MR_BLUE_SPOT, MR_BLUE_CAP_DARK), FINE),
    ("MushroomGlow", mushroom_glow, SMALL), ("RottenLog", rotten_log, FINE), ("MushroomHut", mushroom_hut, FINE), ("SignalMast", signal_mast, SMALL),
    ("StormGenerator", storm_generator, SMALL), ("LightningRod", lightning_rod, SMALL),
    ("StormStone", standing_stone(3.5, 6.5, 1.5, MR_STONE_LIGHT, MR_STONE, MR_STONE_DARK, MR_STONE_DARK), FINE),
    ("WeatherStation", weather_station, FINE), ("WeatherVane", weather_vane, SMALL),
    ("MeasurePost", measure_post, SMALL), ("Observatory", observatory, FINE), ("BasaltColumns", basalt_columns, FINE), ("LavaVent", lava_vent, FINE), ("BurntTree", burnt_tree, FINE),
    ("LanternHouse", lantern_house, FINE), ("MistStone", standing_stone(3.5, 7, 1.5, MR_DRIFT_LIGHT, MR_DRIFT, MR_DRIFT_DARK, MR_MOSS), FINE),
    ("Outlook", outlook, FINE), ("MistWillow", mist_willow, FINE), ("MistReeds", mist_reeds, SMALL), ("OldRowboat", old_rowboat, FINE),
    ("Warehouse", warehouse, FINE), ("HarborCrane", harbor_crane, FINE), ("CrateStack", crate_stack, FINE), ("Bollard", bollard, SMALL),
    ("FortWall", fort_wall, FINE), ("HavenTower", haven_tower, FINE), ("FortCell", fort_cell, FINE), ("FortWell", fort_well, FINE), ("FortCannon", fort_cannon, SMALL),
]
