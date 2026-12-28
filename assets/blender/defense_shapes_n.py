# Set N: the lanterns of every Defense map and what stands far away or in the sky. Own palette
# voxel_kit.STORY_COLORS["DefenseN"]. Front is -Y, Roblox x = -i.
#   Lantern<Map>   a post with an open cage at 6.5-8.5 studs: the glowing cube of the map stays visible in it.
#   LightConsole   the post of the light keeper on the hill; its lamp (a cube at 4.6 studs) stays.
#   CityBlock*     48 x 48 studs of city behind Neon, low at the front.   VolcanoFront, SkyRift
#   CloudBank*     80 studs wide, scaled by the map.   DropCloud: enemies fall out of it.
#   Whale, Earth, PaleMoon, Crater* (radius 10, scaled), DomeRib (an arch of the glass dome),
#   GraveRail      12 studs of the fence round the graveyard.
import math
import random

from defense_shapes_a import parts
from island_shapes_a import wave
from voxel_kit import COLORS, box, ellipsoid, rng, tube

globals().update(COLORS)

POST = 0.25
TURN = 2 * math.pi


def body(v):
    low = min(k for _, _, k in v)
    return parts(Body={(i, j, k - low): c for (i, j, k), c in v.items()})


def ball(v, at, r, fn, keep=None):
    ellipsoid(v, at, r if isinstance(r, tuple) else (r, r, r), fn if callable(fn) else (lambda *_: fn), keep)


# --- Lanterns: voxel 0.25; the cube fills i, j -4..3 (well inside), k 27..32 --------------------------------
def cage(v, bar, cap, k0=25, k1=34, w=5):
    """Floor, four corner bars and a lid round the light."""
    box(v, -w, w - 1, -w, w - 1, k0, k0, cap)
    for i in (-w, w - 1):
        for j in (-w, w - 1):
            box(v, i, i, j, j, k0, k1, bar)
    box(v, -w, w - 1, -w, w - 1, k1, k1, cap)


def lantern_neon():
    v = {}
    box(v, -4, 3, -4, 3, 0, 1, LN_STEEL_DARK)
    box(v, -2, 1, -2, 1, 2, 24, lambda i, j, k: LN_CYAN_GLOW if j == -2 and i in (-1, 0) and 5 < k < 22 else (LN_STEEL_DARK if k % 6 == 0 else LN_STEEL))
    cage(v, LN_STEEL, LN_STEEL_DARK)
    box(v, -6, 5, -6, 5, 35, 35, LN_STEEL)
    box(v, -4, 3, -4, 3, 36, 36, LN_STEEL_DARK)
    box(v, 2, 2, -1, 0, 9, 13, LN_YELLOW)  # a switch box
    box(v, 0, 0, 0, 0, 37, 42, LN_STEEL_LIGHT)
    v[(0, 0, 43)] = LN_PINK_GLOW
    return body(v)


def lantern_volcano():
    v = {}
    for k in range(25):  # a crooked pillar of basalt
        w = 3 if k < 4 else 2
        s = (k // 9) % 2
        box(v, -w + s, w - 1 + s, -w, w - 1, k, k, lambda i, j, k: LN_LAVA_GLOW if wave(i * 2, j, k) > 2 else (LN_BASALT if (i + k) % 5 else LN_BASALT_DARK))
    cage(v, LN_IRON, LN_IRON_DARK)
    for i, j in ((-6, -1), (5, 0), (0, -6), (-1, 5)):  # iron claws round the cage
        box(v, i, i, j, j, 24, 32, LN_IRON)
        v[(int(i * .8), int(j * .8), 33)] = LN_IRON
    box(v, -3, 2, -3, 2, 35, 36, LN_IRON_DARK)
    return body(v)


def lantern_moon():
    v = {}
    for n in range(3):  # a tripod
        a = n / 3 * TURN + TURN / 4
        for k in range(12):
            r = 6 - k * .45
            box(v, round(math.cos(a) * r) - 1, round(math.cos(a) * r), round(math.sin(a) * r) - 1, round(math.sin(a) * r), k, k, LN_WHITE if k % 5 else LN_ORANGE)
    box(v, -1, 0, -1, 0, 8, 24, LN_STEEL_LIGHT)
    box(v, -2, 1, -2, 1, 14, 17, LN_STEEL)
    v[(-2, -2, 16)] = LN_GREEN_GLOW
    cage(v, LN_STEEL_LIGHT, LN_WHITE)
    box(v, -4, 3, -4, 3, 35, 35, LN_WHITE)
    box(v, -9, -6, -3, 2, 29, 29, lambda i, j, k: LN_BLUE if j % 2 else LN_STEEL_DARK)  # little solar panels
    box(v, 5, 8, -3, 2, 29, 29, lambda i, j, k: LN_BLUE if j % 2 else LN_STEEL_DARK)
    return body(v)


def lantern_polar():
    v = {}
    box(v, -2, 1, -2, 1, 0, 24, lambda i, j, k: LN_RED if (k // 4) % 2 else LN_WHITE)
    ball(v, (0, 0, 0), (6, 6, 3), LN_SNOW, lambda i, j, k: k >= 0)
    cage(v, LN_IRON, LN_IRON_DARK)
    for k, w in ((35, 6), (36, 5), (37, 3)):
        box(v, -w, w - 1, -w, w - 1, k, k, LN_SNOW if k > 35 else LN_SNOW_DARK)
    for i, n in ((-6, 3), (-3, 2), (2, 4), (5, 2)):
        box(v, i, i, -6, -6, 35 - n, 34, LN_ICE)
    return body(v)


def lantern_sea():
    v = {}
    box(v, -4, 3, -4, 3, 0, 1, LN_BRASS_DARK)
    box(v, -2, 1, -2, 1, 2, 24, lambda i, j, k: LN_BRASS if k % 8 < 2 else LN_TEAL)
    cage(v, LN_BRASS, LN_BRASS_DARK)
    for k in (28, 31):  # rings of a diving helmet
        for i in range(-6, 6):
            for j in range(-6, 6):
                if 5.6 < math.hypot(i + .5, j + .5) < 6.6:
                    v[(i, j, k)] = LN_BRASS
    box(v, -3, 2, -3, 2, 35, 36, LN_BRASS)
    box(v, -1, 0, -1, 0, 37, 37, LN_BRASS_DARK)
    for k in range(2, 17):  # weed that climbs up
        a = k * .5
        v[(round(math.cos(a) * 3 - .5), round(math.sin(a) * 3 - .5), k)] = LN_WEED
    return body(v)


def lantern_desert():
    v = {}
    for k in range(25):
        w = 5 if k < 2 else (4 if k < 4 or k > 22 else 3)
        box(v, -w, w - 1, -w, w - 1, k, k, LN_SAND_DARK if k in (3, 22) else (LN_TURQUOISE if k in (12, 13) else LN_SAND))
    cage(v, LN_GOLD, LN_SAND_DARK)
    for k, w in ((35, 5), (36, 4), (37, 3), (38, 2), (39, 1)):  # a little pyramid
        box(v, -w, w - 1, -w, w - 1, k, k, LN_GOLD if k > 37 else LN_SAND)
    for k in (7, 9, 17, 19):  # signs
        box(v, -1 + k % 2, k % 2, -4, -4, k, k, LN_SAND_DARK)
    return body(v)


def lantern_ghost():
    v = {}
    box(v, -4, 3, -4, 3, 0, 2, LN_GRAVE)
    box(v, -1, 0, -1, 0, 3, 24, LN_IRON)
    for s in (-1, 1):  # curls of iron
        for n in range(9):
            a = n / 8 * math.pi * 1.4
            v[(round(s * (2 + math.sin(a) * 2)), 0, 17 + round(math.cos(a) * -3) + n // 3)] = LN_IRON
    cage(v, LN_IRON, LN_IRON_DARK)
    for k, w in ((35, 5), (36, 4), (37, 2), (38, 1)):
        box(v, -w, w - 1, -w, w - 1, k, k, LN_IRON_DARK)
    box(v, 0, 0, 0, 0, 39, 43, LN_IRON)
    box(v, -1, 1, 0, 0, 41, 41, LN_IRON)
    box(v, 3, 5, 4, 5, 36, 38, LN_BLACK)  # a crow
    box(v, 4, 5, 4, 5, 39, 40, LN_BLACK)
    v[(6, 4, 39)] = LN_YELLOW
    return body(v)


def lantern_jungle():
    v = {}
    box(v, -3, 2, -3, 2, 0, 24, lambda i, j, k: LN_STONE_DARK if k % 7 == 6 else (LN_MOSS if wave(i, j, k) > 1.2 else LN_STONE))
    for k0 in (7, 14):  # faces of a totem
        for i in (-2, 1):
            v[(i, -4, k0 + 4)] = LN_JADE_GLOW
        box(v, -2, 1, -4, -4, k0 + 1, k0 + 1, LN_STONE_DARK)
        box(v, -1, 0, -4, -4, k0 + 2, k0 + 3, LN_STONE)
    cage(v, LN_WOOD, LN_STONE_DARK)
    box(v, -6, 5, -6, 5, 35, 35, LN_LEAF)
    box(v, -4, 3, -4, 3, 36, 36, LN_LEAF_LIGHT)
    for i, j, n in ((-6, -6, 6), (5, -4, 9), (-3, 5, 7), (-6, 3, 4)):
        box(v, i, i, j, j, 35 - n, 35, LN_LEAF)
    return body(v)


def lantern_cloud():
    v = {}
    for k in range(25):  # a marble column
        w = 5 if k < 2 else (4 if k in (2, 23) else (5 if k == 24 else 3))
        box(v, -w, w - 1, -w, w - 1, k, k, lambda i, j, k: LN_MARBLE_DARK if w == 3 and (i % 3 == 0 and abs(j + .5) > 2) else LN_MARBLE)
    cage(v, LN_GOLD, LN_GOLD)
    for k, w in ((35, 4), (36, 3), (37, 1)):
        box(v, -w, w - 1, -w, w - 1, k, k, LN_GOLD)
    for s in (-1, 1):  # wings
        for n in range(5):
            i = s * (6 + n) - (s < 0)
            box(v, i, i, 0, 0, 28 + n, 32 + n - (n > 3), LN_WHITE)
    return body(v)


def lantern_abyss():
    v = {}
    for k in range(25):  # twisted stone with a vein of light
        a = k * .22
        ball(v, (math.cos(a) * 1.4, math.sin(a) * 1.4, k), (2.8, 2.8, 1), LN_VOID if k % 6 else LN_VOID_DARK)
        v[(round(math.cos(a) * 1.4), round(math.sin(a) * 1.4 - 3), k)] = LN_VOID_GLOW
    cage(v, LN_VOID_LIGHT, LN_VOID_DARK)
    for i, j in ((-6, -6), (5, -6), (-6, 5), (5, 5)):  # horns
        for n in range(9):
            s = 1 if i > 0 else -1
            t = 1 if j > 0 else -1
            v[(i + s * (n < 5) * (n // 2) + s * 2 * (n >= 5) - s * (n > 6), j + t * (n // 4), 33 + n)] = LN_VOID_LIGHT if n > 6 else LN_VOID
    return body(v)


def light_console():
    """What the light keeper stands at: a desk with a wheel, facing the field; k 0..15 = 4 studs."""
    v = {}
    box(v, -5, 4, -4, 3, 0, 1, LN_STEEL_DARK)
    box(v, -4, 3, -3, 2, 2, 12, lambda i, j, k: LN_BRASS if k in (2, 12) else (LN_WOOD_DARK if i % 4 == 0 else LN_WOOD))
    box(v, -5, 4, -4, 3, 13, 15, lambda i, j, k: LN_STEEL_DARK if k == 13 else LN_STEEL)
    for i in range(-4, 5):  # the wheel at the side of the keeper (+Y)
        for k in range(3, 12):
            d = math.hypot(i, k - 7)
            if 3.2 < d < 4.4 or (d < 3.4 and (i == 0 or k == 7)):
                v[(i, 4, k)] = LN_BRASS if d > 1 else LN_RED
    for i, c in ((-4, LN_RED), (-3, LN_YELLOW), (3, LN_GREEN_GLOW)):
        v[(i, 2, 16)] = c
    for i in (-4, 3):  # a guard round the lamp
        box(v, i, i, 0, 0, 16, 22, LN_BRASS)
    box(v, -4, 3, 0, 0, 23, 23, LN_BRASS)
    return body(v)


# --- Neon: 24 x 24 voxels of 2 studs -----------------------------------------------------------------------
def city(seed, low=False):
    """`low`: a flat block of 20 studs that carries the big tower of Neon (LANDMARKS)."""
    r = random.Random(seed)
    v = {}
    walls = ((CT_A, CT_A_DARK), (CT_B, CT_B_DARK), (CT_C, CT_C_DARK), (CT_D, CT_D_DARK))
    glows = (CT_CYAN_GLOW, CT_PINK_GLOW, CT_AMBER_GLOW)
    for row in range(3):
        for col in range(3):
            w, d = r.choice((6, 7, 7)), r.choice((6, 7))
            i0, j0 = -12 + col * 8 + r.randint(0, 1), -12 + row * 8 + r.randint(0, 1)
            h = (r.randint(6, 13), r.randint(11, 21), r.randint(17, 31))[row]
            if low:
                w, d, h = 7, 7, 10 if row else r.randint(6, 8)
            wall, dark = r.choice(walls)
            glow = r.choice(glows)
            floors = r.choice((3, 4))
            style = r.randint(0, 2)

            def color(i, j, k):
                if k == h - 1 or k == 0:
                    return dark
                x, y = i - i0, j - j0
                side = x if y in (0, d - 1) else y
                if x in (0, w - 1) and y in (0, d - 1):
                    return dark
                if style == 0:  # bands of windows
                    if k % floors == 1:
                        return glow if noise_of(seed, row, col, k, side // 2) > .62 else CT_GLASS
                elif style == 1:  # single windows
                    if k % 3 == 1 and side % 2 == 1:
                        return glow if noise_of(seed, row, col, k, side) > .55 else CT_GLASS
                elif side % 3 == 1 and k % 7:  # tall strips of glass
                    return glow if noise_of(seed, row, col, k // 7, side) > .7 else CT_GLASS
                return wall

            for k in range(h):
                for i in range(i0, i0 + w):
                    for j in range(j0, j0 + d):
                        if k == h - 1 or i in (i0, i0 + w - 1) or j in (j0, j0 + d - 1):
                            v[(i, j, k)] = color(i, j, k)
            top = r.randint(0, 3)  # something on the roof
            if low and row:
                continue
            mi, mj = i0 + w // 2, j0 + d // 2
            if top == 0:
                box(v, mi, mi, mj, mj, h, h + 5, CT_METAL)
                v[(mi, mj, h + 6)] = CT_PINK_GLOW
            elif top == 1:
                box(v, mi - 1, mi + 1, mj - 1, mj + 1, h, h + 2, dark)
                box(v, mi - 2, mi + 2, mj, mj, h + 3, h + 3, CT_METAL)
            elif top == 2:
                box(v, i0 + 1, i0 + 2, j0 + 1, j0 + 3, h, h, CT_METAL)
                box(v, i0 + 4, i0 + 4, j0 + 2, j0 + 4, h, h + 1, CT_METAL)
            else:
                box(v, i0, i0 + w - 1, j0, j0, h, h, glow)
            if row == 0 or r.random() < .3:  # a sign on the front
                k0 = max(2, h - 5)
                c = r.choice(glows)
                i = i0 + r.choice((0, w - 1))
                box(v, i, i, j0 - 1, j0 - 1, k0 - 1, k0 + 3, lambda i, j, k: c if k % 2 else CT_METAL)
    return body(v)


def noise_of(*n):
    return random.Random(repr(n)).random()


# --- Volcano: 5 studs a voxel -------------------------------------------------------------------------------
def volcano_front():
    v = {}
    streams = {0.0: 1.2, 0.42: .8, -0.5: .9, 1.3: .7, -1.5: .7}

    def edge(a, k):
        t = k / 22
        r = 24 * (1 - t) ** 1.25 + 7.5
        return r + math.sin(a * 5 + k * .4) * (1.3 - t) + math.sin(a * 11) * .6

    for k in range(23):
        for i in range(-34, 34):
            for j in range(-26, 26):
                a = math.atan2(i + .5, -(j + .5) * 1.25)  # 0 = the front
                d = math.hypot(i + .5, (j + .5) * 1.25)
                r = edge(a, k)
                if d > r or d < r - 3.2 - (4 if k == 0 else 0):
                    continue
                if k > 20 and math.sin(a * 6) > .5 - (k - 21) * .4:
                    continue  # a broken rim
                c = VC_ROCK_LIGHT if wave(i, j, k, .8) > 1.3 else (VC_ROCK_DARK if wave(i, j, k, .8) < -1.2 else VC_ROCK)
                if k % 6 == 5 and wave(i, 3, j) > 0:
                    c = VC_ASH
                for s, w in streams.items():  # lava that runs down, wider towards the foot
                    if abs(a - s - math.sin(k * .5 + s * 7) * .07) * d < w * (1.6 - k / 40) and d > r - 1.6:
                        c = VC_LAVA_GLOW if (i + k) % 4 else VC_HOT_GLOW
                v[(i, j, k)] = c
    for i in range(-9, 9):  # the lake in the crater
        for j in range(-8, 8):
            if math.hypot(i + .5, (j + .5) * 1.25) < 8:
                v[(i, j, 20)] = VC_HOT_GLOW if wave(i, j, 0) > .8 else VC_LAVA_GLOW
    for at, r in (((0, 0, 27), 5), ((4, 1, 31), 6), ((9, 2, 36), 7), ((-3, 2, 32), 4.5), ((15, 2, 39), 6)):  # smoke
        ball(v, at, (r, r * .8, r * .7), lambda i, j, k: VC_SMOKE_LIGHT if k > 34 and wave(i, j, k) > 0 else (VC_SMOKE if k > 28 else VC_SMOKE_DARK))
    return body(v)


# --- Clouds ---------------------------------------------------------------------------------------------------
def cloud_bank(seed):
    """16 voxels of 5 studs wide, flat underneath."""
    r = random.Random(seed)
    v = {}
    for n in range(8):
        i, j = r.uniform(-9, 9) * .7, r.uniform(-5, 5) * .7
        s = r.uniform(2.6, 4.4) * (1.25 - abs(i) / 12)
        ball(v, (i, j, 2 + s * .3), (s * 1.25, s, s * .9), lambda i, j, k: CL_SHADE if k < 2 else (CL_LIGHT if k > 4 else CL_MID), lambda i, j, k: k >= 0)
    ball(v, (0, 0, 1), (8, 5, 1.8), lambda i, j, k: CL_SHADE if k < 1 else CL_MID, lambda i, j, k: k >= 0)
    return parts(Body=v)


def drop_cloud():
    """20 studs wide, voxel 1; dark underneath, with a hole that enemies fall out of."""
    v = {}
    for i, j, k, r in ((0, 0, 4, 5), (-6, 1, 3, 3.6), (6, -1, 3, 3.8), (-3, -3, 3, 3.4), (3, 3, 3.5, 3.6), (1, -4, 3, 3)):
        ball(v, (i, j, k), (r * 1.1, r, r * .9), lambda i, j, k: CL_STORM if k < 2 else (CL_SHADE if k < 4 else (CL_LIGHT if k > 6 else CL_MID)), lambda i, j, k: k >= 0 and (math.hypot(i + .5, j + .5) > 2.4 or k > 2))
    for i, j in ((-2, -2), (1, 1), (-1, 2)):
        v[(i, j, 3)] = CL_BOLT_GLOW
    return parts(Body=v)


# --- The sky -----------------------------------------------------------------------------------------------------
def whale():
    """About 110 studs long, voxel 2, head at -Y."""
    v = {}

    def skin(i, j, k):
        if k < -4 + abs(i) * .15:
            return WH_BELLY if i % 2 else WH_BELLY_DARK
        return WH_LIGHT if wave(i, j, k, .7) > 1.4 else (WH_DARK if k > 5 or wave(i, j, k, .7) < -1.4 else WH_BODY)

    for j in range(-26, 24):
        t = (j + 26) / 50
        w = 8 * math.sin(min(1, t * 2.4 + .25) * math.pi / 2) * (1 if t < .4 else max(.16, 1 - ((t - .4) / .6) ** 1.4 * .88))
        ball(v, (0, j, t * t * 4), (w, 1, w * .82), skin)
    for s in (-1, 1):  # flippers and flukes
        for n in range(11):
            i = s * (6 + n) - (s < 0)
            box(v, i, i, -12 + n // 2, -7 + n // 2 - n // 4, -4 - n // 2, -4 - n // 2, WH_BODY if n % 3 else WH_DARK)
        for n in range(12):
            i = s * n - (s < 0)
            box(v, i, i, 21 + n // 3, 27 - n // 3 + n // 4, 4 + n // 5, 5 + n // 5 - (n > 7), WH_BODY if n % 4 else WH_LIGHT)
        i = s * 8 - (s < 0)
        box(v, i, i, -16, -16, -1, 0, WH_EYE)
        for j in range(-26, -13):  # the mouth
            hit = [p for p in ((i, j, -2) for i in (range(9, -1, -1) if s > 0 else range(-10, 0))) if p in v]
            if hit:
                v[hit[0]] = WH_DARK
    box(v, -1, 0, 4, 8, 6, 8, WH_DARK)
    for i, j in ((-4, -20), (3, -18), (1, -22), (-2, -14)):  # barnacles
        top = [k for k in range(9, 0, -1) if (i, j, k) in v]
        if top:
            v[(i, j, top[0] + 1)] = WH_BELLY
    return body(v)


def sphere(r, fn):
    """Only the shell, and only the half that looks at the field, plus a few plain voxels behind it."""
    v = {}
    n = math.ceil(r)
    for i in range(-n, n):
        for k in range(-n, n):
            for j in range(-n, 1):
                d = math.sqrt((i + .5) ** 2 + (j + .5) ** 2 + (k + .5) ** 2)
                if r - 1.8 < d <= r:
                    v[(i, j, k)] = fn(i, j, k)
    box(v, -2, 1, 1, 1, -2, 1, SK_BACK)
    return body(v)


def earth():
    def color(i, j, k):
        lat = abs(k + .5) / 15.5
        if lat > .87:
            return SK_ICE_GLOW
        x = math.degrees(math.atan2(i + .5, -(j + .5)))
        cloud = math.sin(k * .8 + x * .05) + math.sin(x * .13 + k * .35 + 2)
        if cloud > 1.55:
            return SK_CLOUD_GLOW
        land = math.sin(x * .055 + 1.2) + math.sin(k * .33 + x * .04) + math.sin(k * .7 - x * .09) * .6
        if land > .95:
            return SK_DRY_GLOW if land > 1.75 else SK_LAND_GLOW
        return SK_SEA_GLOW if land > -.4 else SK_DEEP_GLOW
    return sphere(15.5, color)


def pale_moon():
    r = random.Random(4)
    spots = [(r.uniform(-14, 14), r.uniform(-14, 14), r.uniform(1.6, 4.2)) for _ in range(13)]

    def color(i, j, k):
        for x, z, s in spots:
            d = math.hypot(i + .5 - x, k + .5 - z)
            if d < s:
                return SK_CRATER_GLOW if d < s - 1 else SK_RIM_GLOW
        return SK_MOON_GLOW if wave(i, 0, k, .6) > -.9 else SK_MOON_DARK_GLOW
    return sphere(18, color)


def sky_rift():
    """A crack in the sky: 150 studs high, voxel 3."""
    v = {}
    x = 0.0
    r = random.Random(8)
    for k in range(50):
        t = k / 49
        x += r.uniform(-1.1, 1.1)
        w = 1 + math.sin(t * math.pi) * 4.2
        for i in range(round(x - w - 2), round(x + w + 2)):
            d = abs(i + .5 - x)
            v[(i, 0, k)] = RF_CORE_GLOW if d < w * .45 else (RF_GLOW if d < w else RF_ROCK)
            if d >= w:
                v[(i, -1, k)] = RF_ROCK if (i + k) % 3 else RF_ROCK_LIGHT
        if k % 9 == 4:  # side cracks
            s = 1 if k % 2 else -1
            for n in range(9):
                v[(round(x + s * (w + n)), 0, k + n // 2)] = RF_GLOW
    for n in range(14):  # torn pieces that float round it
        i, k = r.choice((-1, 1)) * r.randint(9, 15), r.randint(4, 46)
        ball(v, (i, -2, k), (r.uniform(1, 2.4), 1.2, r.uniform(1, 2)), lambda i, j, k: RF_ROCK_LIGHT if k % 2 else RF_ROCK)
    return body(v)


# --- On the ground -------------------------------------------------------------------------------------------------
def crater(seed):
    """Radius 20 voxels of 0.5 (10 studs), scaled by the map."""
    r = random.Random(seed)
    v = {}
    bump = [r.uniform(-1, 1) for _ in range(12)]
    for i in range(-23, 23):
        for j in range(-23, 23):
            d = math.hypot(i + .5, j + .5)
            a = (math.atan2(j + .5, i + .5) / TURN * 12) % 12
            b = bump[int(a)] * (1 - a % 1) + bump[(int(a) + 1) % 12] * (a % 1)
            if d < 17:
                v[(i, j, 0)] = CR_FLOOR_DARK if d < 9 + b * 2 else CR_FLOOR
            elif d < 22 + b:
                h = max(1, round((3 + b * 1.2) * (1 - abs(d - 19) / 3.6) + 1))
                for k in range(h):
                    v[(i, j, k)] = CR_RIM_LIGHT if k == h - 1 and wave(i, j, k) > 0 else (CR_RIM_DARK if wave(i, j, k) < -1.2 else CR_RIM)
    for n in range(9):  # stones thrown out of it
        a, d = r.uniform(0, TURN), r.uniform(4, 21)
        ball(v, (math.cos(a) * d, math.sin(a) * d, 1), (r.uniform(1, 2.2), r.uniform(1, 2), r.uniform(1, 2)), CR_RIM if n % 2 else CR_RIM_LIGHT, lambda i, j, k: k >= 0)
    return parts(Body=v)


def dome_rib():
    """The stepped arch of tools/generate_defense_maps.py roll_dome: radius 177, steps of 14; voxel 2."""
    radius, cell = 177, 14
    v = {}

    def top(x):
        return math.floor(math.sqrt(max(0, radius ** 2 - x * x)) / cell) * cell

    n = int(radius // cell)

    def beam(x0, x1, y0, y1):
        i0, i1, k0, k1 = (math.floor(min(x0, x1) / 2), math.ceil(max(x0, x1) / 2), math.floor(min(y0, y1) / 2), math.ceil(max(y0, y1) / 2))
        horizontal = i1 - i0 > k1 - k0
        for i in range(i0 - 1, i1 + 1):
            for k in range(max(0, k0 - 1), k1 + 1):
                for j in range(-1, 1):
                    along = i if horizontal else k
                    v[(i, j, k)] = DM_BOLT if along % 7 == 0 and j == -1 else (DM_DARK if along % 7 in (3, 4) else DM_METAL)

    heights = [top(max(abs(i * cell), abs((i + 1) * cell))) for i in range(-n, n)]
    for m, i in enumerate(range(-n, n)):
        beam(i * cell, (i + 1) * cell, heights[m], heights[m])
        if m and heights[m] != heights[m - 1]:
            beam(i * cell, i * cell, heights[m - 1], heights[m])
            for s in range(1, 5):  # a plate in the corner
                low = min(heights[m], heights[m - 1])
                k = math.floor(max(heights[m], heights[m - 1]) / 2) - s
                if k > low / 2:
                    side = 1 if heights[m] > heights[m - 1] else -1
                    for q in range(5 - s):
                        v[(i * cell // 2 + side * (q + 1), 0, k)] = DM_DARK
    for i in (-n * cell, n * cell):
        beam(i, i, 0, heights[0])
        ball(v, (i / 2, 0, 0), (5, 4, 3), DM_DARK, lambda i, j, k: k >= 0)
    return parts(Body=v)


def grave_rail():
    v = {}
    for k in (4, 14):
        box(v, -24, 23, -1, 0, k, k, LN_IRON)
    for n, i in enumerate(range(-22, 24, 4)):
        t = 19 if n % 2 else 17
        box(v, i, i, -1, 0, 0, t, LN_IRON)
        box(v, i - 1, i + 1, -1, 0, t - 1, t - 1, LN_IRON_LIGHT)
        box(v, i, i, -1, 0, t + 1, t + 1, LN_IRON_LIGHT)
    box(v, -24, -21, -2, 1, 0, 20, lambda i, j, k: LN_GRAVE_DARK if k % 6 == 5 else LN_GRAVE)
    box(v, -25, -20, -3, 2, 21, 22, LN_GRAVE_LIGHT)
    for i in range(-18, 20, 3):  # weeds at its foot
        box(v, i, i, -2, -2, 0, 1 + i % 4, LN_MOSS)
    return parts(Body=v)


ROLES = [
    ("LanternNeon", lantern_neon, POST), ("LanternVolcano", lantern_volcano, POST), ("LanternMoon", lantern_moon, POST), ("LanternPolar", lantern_polar, POST),
    ("LanternSea", lantern_sea, POST), ("LanternDesert", lantern_desert, POST), ("LanternGhost", lantern_ghost, POST), ("LanternJungle", lantern_jungle, POST),
    ("LanternCloud", lantern_cloud, POST), ("LanternAbyss", lantern_abyss, POST), ("LightConsole", light_console, POST), ("GraveRail", grave_rail, POST),
    ("CityBlockA", lambda: city(1), 2.0), ("CityBlockB", lambda: city(2), 2.0), ("CityBlockC", lambda: city(3), 2.0), ("CityBlockD", lambda: city(7), 2.0), ("CityBlockLow", lambda: city(4, True), 2.0),
    ("VolcanoFront", volcano_front, 5.0), ("CloudBankA", lambda: cloud_bank(1), 5.0), ("CloudBankB", lambda: cloud_bank(5), 5.0), ("CloudBankC", lambda: cloud_bank(9), 5.0),
    ("DropCloud", drop_cloud, 1.0), ("Whale", whale, 2.0), ("Earth", earth, 2.0), ("PaleMoon", pale_moon, 2.5),
    ("CraterA", lambda: crater(3), .5), ("CraterB", lambda: crater(6), .5), ("DomeRib", dome_rib, 2.0), ("SkyRift", sky_rift, 3.0),
]
