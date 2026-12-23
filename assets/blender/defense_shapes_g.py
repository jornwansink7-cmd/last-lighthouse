# Defense maps, set G (block 3 of "Verdedigen groter en anders"): one big landmark per map, far behind
# the back border, so every map has its own silhouette. Voxels of 1 stud (LANDMARK). Own palette
# voxel_kit.STORY_COLORS["DefenseG"]. Front is -Y (towards the field), Roblox x = -i, a model stands on
# its lowest voxel. They do not collide (they stand outside the walls).
import math

import voxel_kit as kit
from defense_shapes_a import angle_of, disc, parts, polar
from island_shapes_a import wave
from voxel_kit import box, ellipsoid, tube

globals().update(kit.COLORS)

LANDMARK = 1.0


def cone(vox, k0, k1, r0, r1, fn, rough=0.0):
    for k in range(k0, k1 + 1):
        t = (k - k0) / max(1, k1 - k0)
        r = r0 + (r1 - r0) * t
        disc(vox, k, k, lambda kk, r=r: r + rough * wave(k, k * 3, k * 7), fn)


def cylinder_x(vox, i0, i1, j, k, r, fn):
    for i in range(i0, i1 + 1):
        for jj in range(math.floor(j - r), math.ceil(j + r)):
            for kk in range(math.floor(k - r), math.ceil(k + r)):
                if math.hypot(jj + .5 - j, kk + .5 - k) <= r:
                    vox[(i, jj, kk)] = fn(i, jj, kk)


# --- 1 Neon: a skyscraper with lit windows, a roof antenna and a sign ------------------------------
def neon_highrise():
    vox, glow = {}, {}
    box(vox, -9, 8, -9, 8, 0, 63, lambda i, j, k: DG_NEON_WALL if (i + k) % 7 else DG_NEON_WALL_DARK)
    box(vox, -7, 6, -7, 6, 64, 69, DG_NEON_WALL_DARK)
    for k in range(4, 62, 4):  # window rows on the front and the sides
        for i in range(-8, 8, 2):
            if wave(i, k, 1) > -.3:
                glow[(i, -10, k)] = DG_WINDOW_GLOW if (i + k) % 3 else DG_PINK_GLOW
        for j in range(-8, 8, 2):
            if wave(j, k, 2) > -.3:
                glow[(-10, j, k)] = DG_WINDOW_GLOW
                glow[(9, j, k)] = DG_CYAN_GLOW if (j + k) % 5 == 0 else DG_WINDOW_GLOW
    box(vox, -1, 0, -1, 0, 70, 86, DG_STEEL)  # antenna
    glow[(-1, -1, 87)] = DG_RED_GLOW
    box(glow, -7, 6, -11, -11, 48, 54, DG_CYAN_GLOW)  # sign frame
    box(vox, -6, 5, -11, -11, 49, 53, DG_NEON_WALL_DARK)
    for i in range(-5, 5, 3):
        box(glow, i, i + 1, -12, -12, 50, 52, DG_PINK_GLOW)
    vox.update(glow)
    return parts(Body=vox)


# --- 2 Volcano: a smoking peak with lava running down the front -------------------------------------
def volcano_peak():
    vox = {}
    rock = lambda i, j, k: DG_BASALT if wave(i // 5, j // 5, k // 4) > 0 else DG_BASALT_DARK
    for k in range(0, 46):
        r = 30 - (k // 3) * 1.65  # steps of three layers: fewer faces
        disc(vox, k, k, r, rock, r - 3 if k > 3 else None)
    disc(vox, 44, 45, 7.5, lambda i, j, k: DG_LAVA_GLOW)
    for n, a in enumerate((262, 285, 300)):  # lava streams down the front (-Y)
        for k in range(2, 45):
            r = 30 - k * .55 + .4
            x, y = polar(a + math.sin(k * .3 + n) * 4, r)
            vox[(math.floor(x), math.floor(y), k)] = DG_LAVA_GLOW
            vox[(math.floor(x) + 1, math.floor(y), k)] = DG_LAVA_CORE_GLOW if k % 3 else DG_LAVA_GLOW
    for n, (x, k, r) in enumerate(((0, 50, 4), (2, 56, 5), (-1, 63, 6))):  # three puffs of smoke
        ellipsoid(vox, (x, 2, k), (r, r, r * .8), lambda i, j, kk, n=n: DG_SMOKE if n % 2 else DG_SMOKE_DARK)
    return parts(Body=vox)


# --- 3 Moon: a rocket on its launch pad with a gantry ------------------------------------------------
def moon_rocket():
    vox, glow = {}, {}
    box(vox, -14, 13, -10, 9, 0, 2, lambda i, j, k: DG_CONCRETE if (i + j) % 6 else DG_CONCRETE_DARK)
    for k in range(3, 50):
        r = 5 if k < 42 else 5 - (k - 42) * .6
        disc(vox, k, k, r, lambda i, j, kk: DG_RED if kk in (18, 19, 32, 33) else DG_ROCKET)
    for a in (0, 90, 180, 270):  # fins
        for t in range(0, 6):
            x, y = polar(a, 5 + t)
            box(vox, math.floor(x), math.floor(x), math.floor(y), math.floor(y), 3, 10 - t, DG_RED)
    for k in (22, 26):
        x, y = polar(270, 5)
        glow[(math.floor(x), math.floor(y), k)] = DG_WINDOW_GLOW
    for (i, j) in ((9, -3), (9, 3), (13, -3), (13, 3)):  # gantry legs
        box(vox, i, i, j, j, 3, 46, DG_STEEL)
    for k in range(6, 46, 6):
        box(vox, 9, 13, -3, 3, k, k, DG_STEEL_DARK)
        box(vox, 5, 8, 0, 0, k, k, DG_STEEL_DARK)
    glow[(11, 0, 47)] = DG_RED_GLOW
    vox.update(glow)
    return parts(Body=vox)


# --- 4 Polar: a natural arch of blue ice -------------------------------------------------------------
def ice_arch():
    vox = {}
    ice = lambda i, j, k: DG_ICE_LIGHT if wave(i, j, k) > .3 else (DG_ICE if k % 5 else DG_ICE_DARK)
    pts = []
    for n in range(0, 41):
        a = math.pi * n / 40
        pts.append((-math.cos(a) * 20, 0, math.sin(a) * 26, 6 - math.sin(a) * 2.5))
    tube(vox, pts, ice)
    for s in (-1, 1):  # broad feet and snow on top
        ellipsoid(vox, (s * 20, 0, 1), (9, 8, 4), ice)
    for (i, j, k) in list(vox):
        if (i, j, k + 1) not in vox and k > 3:
            vox[(i, j, k + 1)] = DG_SNOW
    return parts(Body=vox)


# --- 5 Underwater: a broken shipwreck lying on its side, mast up -------------------------------------
def shipwreck():
    vox = {}
    wood = lambda i, j, k: DG_WOOD if (k + i // 3) % 4 else DG_WOOD_DARK
    for i in range(-22, 23):
        half = 9 * math.cos(i / 24 * math.pi / 2)
        for k in range(0, 14):
            w = half * (0.4 + 0.6 * k / 13)
            for j in (-math.floor(w), math.floor(w)):
                if not (i > 8 and k > 4 + (i - 8) * .6):  # broken stern
                    vox[(i, j, k + max(0, i) // 8)] = wood(i, j, k)
        box(vox, i, i, -1, 0, 0, 0, DG_WOOD_DARK)  # keel
    for i in range(-20, 8):
        box(vox, i, i, -6, 5, 12, 12, lambda a, b, c: DG_WOOD_LIGHT if b % 3 else DG_WOOD)  # deck
    tube(vox, [(-6, 0, 12, 1), (-9, 0, 40, .8)], lambda i, j, k: DG_WOOD_DARK)  # mast, a little tilted
    box(vox, -14, -3, 0, 0, 32, 32, DG_WOOD_DARK)
    for k in range(20, 32):  # torn sail
        for i in range(-13, -4):
            if wave(i, 0, k) > -.4:
                vox[(i, 1, k)] = DG_SAIL
    for (i, j, k) in [p for p in vox if p[2] < 4 and wave(*p) > .4]:
        vox[(i, j, k)] = DG_SEAWEED
    return parts(Body=vox)


# --- 6 Desert: a great temple gate with two sloping towers -------------------------------------------
def sand_gate():
    vox, glow = {}, {}
    stone = lambda i, j, k: DG_SANDSTONE_DARK if k % 6 == 0 else (DG_SANDSTONE if wave(i, j, k) > -.2 else DG_SANDSTONE_LIGHT)
    for s in (-1, 1):
        for k in range(0, 40):
            w = 9 - k * .1
            cx = s * 15
            box(vox, math.floor(cx - w), math.floor(cx + w), -5, 4, k, k, stone)
        box(vox, s * 15 - 9, s * 15 + 8, -6, 5, 40, 41, DG_SANDSTONE_DARK)
        for k in range(8, 34, 8):  # carved bands
            box(vox, s * 15 - 6, s * 15 + 5, -6, -6, k, k + 1, DG_TURQUOISE)
    box(vox, -7, 6, -4, 3, 24, 29, stone)  # the lintel over the doorway
    box(vox, -7, 6, -5, -5, 26, 27, DG_TURQUOISE)
    glow[(-1, -6, 27)] = DG_SUN_GLOW
    glow[(0, -6, 27)] = DG_SUN_GLOW
    for (i, j, k) in [p for p in vox if p[2] < 6 and wave(p[0], p[1], 3) > .5]:
        vox[(i, j, k)] = DG_SAND
    vox.update(glow)
    return parts(Body=vox)


# --- 7 Ghost: a ruined church with a crooked tower and a glowing window ------------------------------
def ruined_church():
    vox, glow = {}, {}
    stone = lambda i, j, k: DG_GRAVE_STONE if (i + j + k) % 5 else DG_GRAVE_STONE_DARK
    for k in range(0, 20):  # nave walls, broken at the top
        for i in range(-16, 6):
            for j in (-7, 7):
                if k < 14 + 5 * wave(i, j, 0):
                    vox[(i, j, k)] = stone(i, j, k)
        for j in range(-7, 8):
            if k < 22 - abs(j) * 1.2:
                vox[(-16, j, k)] = stone(-16, j, k)
    for k in range(14, 20):  # what is left of the roof
        for i in range(-16, -6):
            j = 7 - (k - 14)
            vox[(i, j, k)] = DG_ROOF
    for k in range(0, 44):  # the tower at the front, leaning a little
        off = k // 14
        box(vox, 6 + off, 13 + off, -4, 3, k, k, stone)
    for k in range(44, 52):
        w = (52 - k) / 2
        box(vox, math.floor(9.5 + 3 - w), math.floor(9.5 + 3 + w), math.floor(-w), math.floor(w), k, k, DG_ROOF)
    for k in range(6, 14):  # a tall window, lit from inside
        for i in range(-12, -8):
            glow[(i, -8, k)] = DG_GHOST_GLOW if (i + k) % 4 else DG_CANDLE_GLOW
    box(glow, 9, 10, -5, -5, 34, 37, DG_GHOST_GLOW)
    vox.update(glow)
    return parts(Body=vox)


# --- 8 Jungle: a cliff with a waterfall and a pool -----------------------------------------------------
def waterfall():
    vox, water = {}, {}
    rock = lambda i, j, k: DG_MOSS if wave(i, j, k) > .35 else (DG_CLIFF if k % 4 else DG_CLIFF_DARK)
    for i in range(-26, 26):
        top = 34 + 6 * wave(i, 2, 5)
        for k in range(0, math.floor(top)):
            depth = 6 + 3 * wave(i, k, 1)
            box(vox, i, i, -math.floor(depth / 2), 8, k, k, rock)
        box(vox, i, i, -3, 8, math.floor(top), math.floor(top) + 1, DG_LEAF if (i // 3) % 2 else DG_LEAF_DARK)
    for i in range(-4, 4):  # the fall itself, in front of a notch
        for k in range(1, 36):
            for j in range(-6, -3):
                vox.pop((i, j, k), None)
            water[(i, -6, k)] = DG_WATER_LIGHT if (k + i * 2) % 5 == 0 else DG_WATER
    pool = {}
    disc(pool, 0, 0, 9, lambda i, j, k: DG_WATER)
    for (i, j, k), col in pool.items():  # the pool in front of the cliff
        water[(i, j - 12, k)] = col
    for n in range(8):  # foam where it falls
        x, y = polar(n * 45, 3)
        water[(math.floor(x), math.floor(y) - 12, 1)] = DG_FOAM
    vox.update(water)
    return parts(Body=vox)


# --- 9 Clouds: a floating marble temple ------------------------------------------------------------------
def sky_temple():
    vox, glow = {}, {}
    for k in range(0, 10):  # the rock it floats on (pointed underneath)
        disc(vox, k, k, 4 + k * 1.6, lambda i, j, kk: DG_SKY_ROCK if wave(i, j, kk) > 0 else DG_SKY_ROCK_DARK)
    disc(vox, 10, 10, 20, lambda i, j, k: DG_GRASS)
    box(vox, -13, 12, -9, 8, 11, 12, DG_MARBLE)
    for i in range(-12, 13, 4):  # columns
        for j in (-8, 7):
            box(vox, i, i + 1, j, j, 13, 27, DG_MARBLE if i % 8 else DG_MARBLE_SHADE)
    box(vox, -14, 13, -10, 9, 28, 29, DG_MARBLE)
    for k in range(30, 37):  # gable roof
        w = 10 - (k - 30) * 1.5
        box(vox, -14, 13, math.floor(-w), math.floor(w), k, k, DG_GOLD if k == 36 else DG_MARBLE_SHADE)
    disc(glow, 13, 14, 2, lambda i, j, k: DG_SUN_GLOW)
    for n in range(6):  # little clouds round it
        x, y = polar(n * 60 + 20, 22)
        ellipsoid(vox, (x, y, 6 + n % 3 * 3), (5, 4, 2.5), lambda i, j, k: DG_CLOUD)
    vox.update(glow)
    return parts(Body=vox)


# --- 10 Abyss: a huge skull of black rock with glowing eye sockets ---------------------------------------
def skull_rock():
    vox, glow = {}, {}
    rock = lambda i, j, k: DG_VOID_ROCK if wave(i, j, k) > -.1 else DG_VOID_ROCK_DARK
    ellipsoid(vox, (0, 0, 28), (22, 20, 22), rock)
    ellipsoid(vox, (0, -6, 9), (14, 13, 10), rock)  # jaw
    for s in (-1, 1):  # eye sockets
        ellipsoid(vox, (s * 8, -20, 28), (5.5, 6, 5), lambda i, j, k: DG_VOID_ROCK_DARK)
        for (i, j, k) in [p for p in vox if math.hypot((p[0] - s * 8) / 5, (p[2] - 28) / 4.5) < 1 and p[1] < -12]:
            del vox[(i, j, k)]
        ellipsoid(glow, (s * 8, -15, 27), (2, 1.5, 2), lambda i, j, k: DG_RIFT_GLOW)
    for (i, j, k) in [p for p in vox if abs(p[0]) < 3 and p[1] < -16 and 17 < p[2] < 23]:  # nose
        del vox[(i, j, k)]
    for i in range(-10, 11, 3):  # teeth
        box(vox, i, i + 1, -19, -17, 12, 16, DG_BONE)
    for n in range(7):  # crystals growing out of the crown
        a = n * 51 + 20
        e = math.radians(35 + (n % 3) * 12)
        dx, dy = polar(a, math.cos(e))
        dz = math.sin(e)
        base = (dx * 20, dy * 18, 28 + dz * 20)
        tip = (dx * 28, dy * 26, 28 + dz * 29)
        tube(glow, [(*base, 1.6), (*tip, .7)], lambda i, j, k: DG_RIFT_GLOW)
    vox.update(glow)
    return parts(Body=vox)


ROLES = [
    ("NeonHighrise", neon_highrise, LANDMARK), ("VolcanoPeak", volcano_peak, LANDMARK), ("MoonRocket", moon_rocket, LANDMARK),
    ("IceArch", ice_arch, LANDMARK), ("Shipwreck", shipwreck, LANDMARK), ("SandGate", sand_gate, LANDMARK),
    ("RuinedChurch", ruined_church, LANDMARK), ("Waterfall", waterfall, LANDMARK), ("SkyTemple", sky_temple, LANDMARK),
    ("SkullRock", skull_rock, LANDMARK),
]
