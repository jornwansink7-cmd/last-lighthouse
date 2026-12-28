# Story, set H: what was still built from blocks in the Story maps. Own palette
# voxel_kit.STORY_COLORS["StoryMapH"]. Two kinds:
#   Block*  laid over a part by BlockModelsController (Config/BlockModels: `fit` is the part size it was
#           drawn for). +Y = +Z of the part, Roblox x = -i. Parts named Tint, TintLight, TintDark take
#           the colour of the part.
#   the rest is laid down by StoryMapModelsController (dress() in tools/generate_story_maps.py), feet at
#           the lowest voxel, front -Y; some are stretched by the map (scaled()).
import math
import random

from defense_shapes_a import parts
from island_shapes_a import wave
from voxel_kit import COLORS, box, ellipsoid

globals().update(COLORS)

TURN = 2 * math.pi


def ball(v, at, r, fn, keep=None):
    ellipsoid(v, at, r if isinstance(r, tuple) else (r, r, r), fn if callable(fn) else (lambda *_: fn), keep)


def split(v, pick):
    """The voxels of v in Tint parts: pick(i, j, k) gives the name of the part."""
    out = {}
    for p in v:
        out.setdefault(pick(*p), {})[p] = SH_STONE
    return out


def wood(i, j, k, long=0):
    """Planks of wood; `long` = the axis of the grain."""
    a = (i, j, k)[long]
    b = (i * 5 + j * 3 + k * 7) - (5, 3, 7)[long] * a
    n = math.sin(a * .31 + b * 1.7) + math.sin(a * .13 + b * 2.9)
    return SH_WOOD_LIGHT if n > 1.35 else (SH_WOOD_DARK if n < -1.3 else SH_WOOD)


# --- Over a part ------------------------------------------------------------------------------------------------
def mound():  # part 3 x 0.6 x 3, voxel 0.1
    v = {}
    r = random.Random(4)
    for n in range(22):
        a = n / 22 * TURN
        d = 11.5 + r.uniform(-1.2, 1.2)
        s = r.uniform(2.6, 4.4)
        ball(v, (math.cos(a) * d, math.sin(a) * d, 0), (s, s, s * r.uniform(.9, 1.5)), lambda i, j, k: SH_EARTH_LIGHT if wave(i, j, k) > .9 else (SH_EARTH_DARK if k < 2 else SH_EARTH), lambda i, j, k: k >= 0)
    for i in range(-10, 10):
        for j in range(-10, 10):
            if math.hypot(i + .5, j + .5) < 9.5:
                v[(i, j, 0)] = SH_HOLE
    for n in range(7):
        a = n * 2.4
        ball(v, (math.cos(a) * 14, math.sin(a) * 14, 0), 1.6, SH_STONE if n % 2 else SH_STONE_DARK, lambda i, j, k: k >= 0)
    box(v, -14, -10, 2, 2, 2, 9, lambda i, j, k: SH_IRON_LIGHT if k < 4 else SH_IRON)  # the spade
    box(v, -13, -11, 1, 3, 9, 10, SH_IRON_DARK)
    box(v, -12, -12, 2, 2, 10, 24, SH_WOOD_LIGHT)
    box(v, -14, -10, 2, 2, 25, 25, SH_WOOD_DARK)
    return parts(Body=v)


def plank():  # 5.6 x 0.9 x 0.5, voxel 0.1
    v, nails = {}, {}
    r = random.Random(2)
    ends = [(r.randint(0, 5), r.randint(0, 5)) for _ in range(9)]
    for k in range(9):
        box(v, -28 + ends[k][0], 27 - ends[k][1], -2, 2, k, k, SH_WOOD)
    for i in range(-22, 22):  # a crack
        if wave(i, 0, 3) > .6:
            v.pop((i, -2, 4 + (i // 9) % 2), None)
    for i in (-21, 20):
        for k in (2, 6):
            box(nails, i, i + 1, -3, -3, k, k + 1, SH_IRON)
            box(nails, i, i + 1, 3, 3, k, k + 1, SH_IRON)
    return parts(Body=nails, **split(v, lambda i, j, k: "TintDark" if (k in (0, 8) and wave(i, j, k) > -.4) or (k == 5 and i % 11 < 6) else ("TintLight" if math.sin(i * .25 + k * 2.1) > .75 else "Tint")))


def plank_z():  # 0.8 x 3 x 13, voxel 0.2
    v, nails = {}, {}
    r = random.Random(3)
    for k in range(15):
        if k == 7:
            continue
        side = 1 if k > 7 else 0
        box(v, -2 + side, side, -32 + r.randint(0, 3), 32 - r.randint(0, 3), k, k, SH_WOOD)
    for j in (-26, 25):
        box(nails, -3, 2, j, j + 1, 1, 13, lambda i, j, k: SH_IRON_DARK if i in (-3, 2) or k == 7 else SH_WOOD_DARK)
        for k in (3, 11):
            box(nails, -4, 3, j, j + 1, k, k, SH_IRON_LIGHT)
    return parts(Body=nails, **split(v, lambda i, j, k: "TintDark" if k in (0, 6, 8, 14) or (k == 3 and j % 13 < 7) else ("TintLight" if math.sin(j * .3 + k * 1.9) > .7 else "Tint")))


def chunk(w, d, h, seed, cut):
    """A lump of rock w x d x h voxels with its corners knocked off."""
    r = random.Random(seed)
    planes = []
    for _ in range(16):
        a, b = r.uniform(0, TURN), r.uniform(-1, 1)
        c = math.sqrt(1 - b * b)
        planes.append((math.cos(a) * c, math.sin(a) * c, b, r.uniform(*cut)))
    v = {}
    for i in range(-(w // 2), w - w // 2):
        for j in range(-(d // 2), d - d // 2):
            for k in range(h):
                x, y, z = (i + .5 - (w % 2) / 2) / w * 2, (j + .5 - (d % 2) / 2) / d * 2, (k + .5) / h * 2 - 1
                if all(x * a + y * b + z * c < q for a, b, c, q in planes):
                    v[(i, j, k)] = SH_STONE
    return v


def tint_rock(i, j, k):
    n = wave(i, j, k, .7)
    return "TintLight" if n > 1.2 else ("TintDark" if n < -.9 else "Tint")


def stone():  # 3 x 3 x 3, voxel 0.2
    return parts(**split(chunk(16, 16, 15, 5, (.86, 1.2)), tint_rock))


def wall_stone():  # 3.9 x 2.4 x 1.6, voxel 0.2: four stones with joints
    v = {}
    box(v, -10, 9, -3, 3, 0, 11, SH_STONE)
    keep = {}
    for (i, j, k), c in v.items():
        row = k // 6
        seam = k % 6 == 5 or (i + (4 if row else 0)) % 11 == 0
        if not (seam and j in (-3, 3)):
            keep[(i, j, k)] = c
    return parts(**split(keep, lambda i, j, k: "TintDark" if abs(j) < 3 or wave(i, j, k) < -1.1 else ("TintLight" if (i + (4 if k // 6 else 0)) // 11 % 2 or wave(i, j, k) > 1.3 else "Tint")))


def door_boards(name_of):
    """5 x 7.4 x 0.6, voxel 0.2: 25 x 37 x 3."""
    v = {}
    for n in range(5):
        i = -12 + n * 5
        box(v, i, i + 4, -1, 1, 0, 36 - (n % 2), SH_WOOD)
        for k in range(37):
            for j in (-1, 1):
                v.pop((i + 4, j, k), None)
    return split(v, name_of)


def door_iron(v):
    for k in (5, 30):
        box(v, -12, 12, -2, 2, k, k + 2, lambda i, j, k: SH_IRON_LIGHT if i % 5 == 2 and abs(j) == 2 and k in (6, 31) else SH_IRON_DARK)
    for j in (-3, 3):  # a ring
        for i, k in ((8, 17), (10, 17), (8, 16), (10, 16), (9, 15), (9, 18)):
            v[(i, j, k)] = SH_BRASS
    box(v, 8, 10, -2, 2, 18, 20, SH_IRON)


def door():
    b = {}
    door_iron(b)
    return parts(Body=b, **door_boards(lambda i, j, k: "TintDark" if (k + i * 3) % 17 < 2 or k == 0 else ("TintLight" if math.sin(k * .3 + (i + 12) // 5 * 2.4) > .55 else "Tint")))


def ship_door():  # 4.8 x 6.4 x 0.4 (stretched a little), its own colours
    b = {}
    for n in range(5):
        i = -12 + n * 5
        box(b, i, i + 4, -1, 1, 0, 36 - (n % 2), lambda i, j, k: SH_SHIP_DARK if (i + 12) % 5 == 4 or math.sin(k * .4 + i // 5 * 2) < -.8 else (SH_SHIP_MOSS if k < 9 and wave(i, j, k) > 1 else SH_SHIP))
    door_iron(b)
    for i in range(-6, 7):  # a round window with green light
        for k in range(-6, 7):
            d = math.hypot(i, k)
            if d < 6.4:
                box(b, i, i, -2, 2, 24 + k, 24 + k, SH_BRASS_DARK if d > 4.6 or i == 0 or k == 0 else SH_GHOST_GLOW)
    for n in range(4):
        box(b, -10 + n * 6, -10 + n * 6, 2, 2, 8 + n % 2, 12, SH_SHIP_MOSS)
    return parts(Body=b)


def frame():  # 7 x 3.6 x 0.4 with text on -Z: only the edge, voxel 0.1
    v = {}
    for k0, k1 in ((0, 3), (40, 43)):
        box(v, -39, 38, -4, 3, k0, k1, lambda i, j, k: wood(i, j, k))
    for i0 in (-39, 35):
        box(v, i0, i0 + 3, -4, 3, 0, 43, lambda i, j, k: wood(i, j, k, 2))
    for i0 in (-40, 34):
        for k0 in (-1, 39):
            box(v, i0, i0 + 5, -5, 3, k0, k0 + 5, lambda i, j, k: SH_IRON_LIGHT if (i - i0, k - k0) == (2, 2) else SH_IRON_DARK)
    for i0 in (-22, 20):  # two chains it hangs from
        for k in range(44, 54):
            box(v, i0 + (k % 2), i0 + 1 - (k % 2) + (k % 2), 0, 0, k, k, SH_IRON)
    return parts(Body=v)


def note():  # 2.4 x 1.8 x 0.2, text on -Z, voxel 0.1: pins, curled corners, a strip of leather
    v = {}
    box(v, -13, 12, 0, 1, -1, 18, lambda i, j, k: SH_PAPER_DARK if i in (-13, 12) or k in (-1, 18) else SH_PAPER)
    for i0 in (-12, 10):
        box(v, i0, i0 + 1, -2, -1, 16, 17, SH_RED)
    for n in range(4):  # a corner that comes loose
        box(v, 12 - n, 12 - n, -2, -1, -1, 2 - n, SH_PAPER)
    box(v, -13, -12, -1, -1, 2, 6, SH_PAPER_DARK)
    return parts(Body=v)


def cloud():  # 8 x 4 x 8, voxel 0.5: lumps that float apart
    def lump(at, r):
        v = {}
        ball(v, at, (r, r, r * .75), SH_STONE)
        return v
    return parts(Tint=lump((0, 0, 4), 4), TintLight=lump((-4, 2, 5), 2.6), TintDark=lump((4, -2, 3), 3), Tint2=lump((1, 5, 3), 2.7), TintLight2=lump((1, -4, 6), 2.2), TintDark2=lump((-5, -3, 2.5), 2.2),
                 TintLight3=lump((6, 4, 7), 1.2), TintLight4=lump((-6, 5, 1.5), 1.1))


def mark():  # 2 x 2 x 0.2, voxel 0.1: an anchor in a broken ring
    v = {}
    for i in range(-10, 10):
        for k in range(20):
            x, y = i + .5, k - 9.5
            d, a = math.hypot(x, y), math.degrees(math.atan2(y, x)) % 90
            if 8.4 < d < 10 and 14 < a < 80:
                box(v, i, i, -1, 0, k, k, SH_STONE)
    box(v, -1, 0, -1, 0, 4, 13, SH_STONE)
    box(v, -4, 3, -1, 0, 11, 12, SH_STONE)
    for i, k in ((-2, 14), (1, 14), (-2, 15), (1, 15), (-1, 16), (0, 16)):
        box(v, i, i, -1, 0, k, k, SH_STONE)
    for s in (-1, 1):
        for n, k in ((1, 3), (2, 3), (3, 4), (4, 5), (5, 6), (5, 7), (4, 7)):
            i = s * n + (s < 0) * -0 - (1 if s < 0 else 0)
            box(v, i, i, -1, 0, k, k, SH_STONE)
    return parts(Tint=v)


def big_lamp():  # 3.4 x 3.8 x 3.4, voxel 0.2
    v, pane = {}, {}
    n = 8
    for i in range(-n, n):
        for j in range(-n, n):
            d = max(abs(i + .5), abs(j + .5), (abs(i + .5) + abs(j + .5)) * .72)
            if d < 7:
                box(pane, i, i, j, j, 3, 15, SH_STONE)
            if d < 8.2:
                box(v, i, i, j, j, 0, 2, SH_IRON_DARK if d > 7 else SH_IRON)
                box(v, i, i, j, j, 16, 17, SH_BRASS if d > 7 else SH_IRON)
            if 7 <= d < 8.2 and (abs(abs(i + .5) - 7.5) < .1 and j in (-1, 0) or abs(abs(j + .5) - 7.5) < .1 and i in (-1, 0) or abs(abs(i + .5) - abs(j + .5)) < 1):
                box(v, i, i, j, j, 3, 15, SH_BRASS_DARK)
            if d < 4:
                box(v, i, i, j, j, 18, 18, SH_BRASS)
    return parts(Body=v, Tint=pane)


def gate_bar():  # 0.8 x 14 x 0.8, voxel 0.2: an iron bar with a point
    v = {}
    box(v, -1, 0, -1, 0, 0, 65, lambda i, j, k: SH_IRON_LIGHT if (k + i + j * 2) % 8 == 0 else (SH_RUST if wave(i, j, k) > 1.5 else SH_IRON))
    for k0 in (12, 38, 60):
        box(v, -2, 1, -2, 1, k0, k0 + 2, lambda i, j, k: SH_IRON_DARK)
    box(v, -2, 1, -2, 1, 63, 66, SH_IRON)
    box(v, -1, 0, -1, 0, 67, 69, SH_IRON_LIGHT)
    return parts(Body=v)


def gate_beam():  # 15 x 1 x 1, voxel 0.2, along X
    v = {}
    box(v, -37, 37, -1, 1, 1, 3, lambda i, j, k: SH_RUST if wave(i, j, k) > 1.4 else SH_IRON)
    for i0 in range(-37, 37, 10):
        box(v, i0, i0 + 3, -2, 2, 0, 4, lambda i, j, k: SH_IRON_LIGHT if abs(j) == 2 and k == 2 and i in (i0 + 1, i0 + 2) else SH_IRON_DARK)
    return parts(Body=v)


def lift_floor():  # 12 x 1 x 12, voxel 0.25
    v = {}
    box(v, -24, 23, -24, 23, 1, 3, lambda i, j, k: SH_WOOD_DARK if (i + 24) % 6 == 5 else wood((i + 24) // 6 * 3, j, k, 1))
    for a in (-24, 21):
        box(v, a, a + 2, -24, 23, 0, 3, lambda i, j, k: SH_YELLOW if k == 3 and (j // 4) % 2 else SH_IRON_DARK)
        box(v, -24, 23, a, a + 2, 0, 3, lambda i, j, k: SH_YELLOW if k == 3 and (i // 4) % 2 else SH_IRON_DARK)
    for i in (-20, 17):
        for j in (-20, 17):
            box(v, i, i + 2, j, j + 2, 3, 3, SH_IRON_LIGHT)
    return parts(Body=v)


# --- Laid down by the map --------------------------------------------------------------------------------------
def walk(piles, seed):
    """4 studs of boardwalk, 5 wide, voxel 0.2: the top of the boards 0.6-0.8 above the lowest beam."""
    v = {}
    r = random.Random(seed)
    for i0 in (-10, 7):
        box(v, i0, i0 + 2, -10, 9, 0, 1, SH_WOOD_DARK)
    j = -10
    while j < 10:
        a, b, up, dark = r.randint(0, 2), r.randint(0, 2), r.randint(0, 1), r.random()
        box(v, -13 + a, 12 - b, j, j + 2, 2, 2 + up, lambda i, jj, k: SH_WOOD_MOSS if wave(i, jj, seed) > 1.7 else (SH_WOOD_DARK if dark < .25 else wood(i, j, k)))
        for i in (-9, 8):
            v[(i, j + 1, 2 + up)] = SH_IRON_DARK
        j += 4 if r.random() < .3 and j < 5 else 3
    if piles:
        for i0 in (-14, 11):
            box(v, i0, i0 + 2, -2, 0, -20, 10, lambda i, j, k: SH_WEED if k < -6 and wave(i, j, k) > .2 else (SH_WOOD_LIGHT if k == 10 else SH_WOOD_DARK))
            box(v, i0 - 1, i0 + 3, -3, 1, 5, 6, SH_ROPE)
        box(v, -11, 10, -2, 0, -3, -2, SH_WOOD_DARK)
    return {n: (vx, jt) for n, (vx, jt) in parts(Body={(i, j, k + (20 if piles else 0)): c for (i, j, k), c in v.items()}).items()}


def walk_deck():
    """A square of 9 x 9 studs, voxel 0.25, 0.75 thick."""
    v = {}
    for i0 in (-17, 0, 14):
        box(v, i0, i0 + 2, -18, 17, 0, 0, SH_WOOD_DARK)
    for n in range(9):
        a, b = (n * 7) % 3, (n * 5) % 3
        box(v, -19 + a, 18 - b, -18 + n * 4, -15 + n * 4 - (n % 3 == 1), 1, 2, lambda i, j, k: SH_WOOD_MOSS if wave(i, j, 2) > 1.7 else wood(i, n * 3, k))
        for i in (-16, 15):
            v[(i, -17 + n * 4, 2)] = SH_IRON_DARK
    return parts(Body=v)


def hang_plank():  # 6 x 0.5 x 1.8, voxel 0.1
    v = {}
    box(v, -30, 29, -8, 8, 0, 4, lambda i, j, k: SH_WOOD_MOSS if k == 4 and wave(i * .5, j * .5, 0) > 1.8 else wood(i, j // 4, 0))
    for i in range(-30, -26):
        for j in (-8, -7, 6, 7, 8):
            if wave(i, j, 1) > 0:
                for k in range(5):
                    v.pop((i, j, k), None)
    for i0 in (-26, 23):  # tied with rope
        box(v, i0, i0 + 2, -9, 9, 5, 5, SH_ROPE)
        for j in (-9, 9):
            box(v, i0, i0 + 2, j, j, -1, 5, SH_ROPE_DARK)
    return parts(Body=v)


def pile(high):
    """A pile of 0.7, `high` studs under the deck and 1.6 above it, voxel 0.2."""
    v = {}
    n = round(high / .2)
    box(v, -2, 1, -2, 1, 0, n + 7, lambda i, j, k: SH_WEED if k < n * .55 and wave(i, j, k) > .3 else (SH_WOOD_LIGHT if k > n + 5 else (SH_WOOD_DARK if (i + j) % 2 or k % 7 == 0 else SH_WOOD)))
    box(v, -3, 2, -3, 2, n + 2, n + 4, lambda i, j, k: SH_ROPE_DARK if k == n + 3 else SH_ROPE)
    return parts(Body=v)


def rope_post():  # 3 high, voxel 0.1
    v = {}
    box(v, -2, 2, -2, 2, 0, 29, lambda i, j, k: wood(i, j, k, 2) if k < 27 else SH_WOOD_LIGHT)
    box(v, -4, 4, -4, 4, 0, 1, SH_STONE_DARK)
    for i, j in ((-5, 1), (3, -5), (4, 3)):
        ball(v, (i, j, 0), 2.4, SH_STONE, lambda i, j, k: k >= 0)
    box(v, -3, 3, -3, 3, 23, 25, lambda i, j, k: SH_ROPE_DARK if k == 24 else SH_ROPE)
    return parts(Body=v)


def rope_span():
    """A rope of 4 studs along X that sags 0.5, voxel 0.1; its ends are at the top."""
    v = {}
    for i in range(-20, 20):
        k = round(((i + .5) / 20) ** 2 * 5)
        box(v, i, i, -1, 0, k, k + 1, SH_ROPE_DARK if i % 3 == 0 else SH_ROPE)
    for i in (-8, 5):  # a rag
        k = round(((i + .5) / 20) ** 2 * 5)
        box(v, i, i + 1, 0, 0, k - 3, k, SH_RED if i > 0 else SH_CLOTH)
    return parts(Body=v)


def rope_sag():
    """4 studs of rope along X, highest in the middle (a post) and lowest at its ends, voxel 0.1."""
    v = {}
    for i in range(-20, 20):
        k = round((1 - abs(i + .5) / 20) ** 2 * 5)
        box(v, i, i, -1, 0, k, k + 1, SH_ROPE_DARK if i % 3 == 0 else SH_ROPE)
    return parts(Body=v)


def plain_table():
    return map_table(False)


def map_table(chart=True):  # 5 x 2.4 x 2.8 high, voxel 0.1
    v = {}
    box(v, -25, 24, -12, 11, 25, 27, lambda i, j, k: SH_WOOD_DARK if (j + 12) % 8 == 7 else wood(i, (j + 12) // 8 * 2, k))
    box(v, -22, 21, -10, 9, 22, 24, lambda i, j, k: SH_WOOD_DARK)
    for i in (-23, 20):
        for j in (-11, 8):
            box(v, i, i + 2, j, j + 2, 0, 24, lambda i, j, k: wood(i, j, k, 2))
    box(v, -20, 19, -1, 0, 5, 7, SH_WOOD_DARK)
    if not chart:
        return parts(Body=v)
    box(v, -18, 5, -9, 8, 28, 28, lambda i, j, k: SH_SEA if wave(i, j, 0, .6) > .2 and -17 < i < 4 and -8 < j < 7 else (SH_PAPER_DARK if i in (-18, 5) else SH_PAPER))  # a chart
    for n in range(9):
        v[(-14 + n * 2, round(math.sin(n) * 3), 29)] = SH_RED
    for i in (-19, 6):  # its rolled ends
        box(v, i, i, -9, 8, 28, 29, SH_PAPER_DARK)
    box(v, 12, 15, -4, -1, 28, 32, SH_RED)  # a mug
    box(v, 13, 14, -3, -2, 32, 32, SH_HOLE)
    box(v, 16, 16, -3, -2, 29, 31, SH_RED)
    box(v, 11, 14, 5, 8, 28, 28, SH_BRASS)  # a compass and a candle
    box(v, 12, 13, 6, 7, 29, 29, SH_PAPER)
    box(v, 19, 20, 4, 5, 28, 33, SH_PAPER)
    v[(19, 4, 34)] = SH_LAMP_GLOW
    return parts(Body=v)


def bench():  # 4 x 1.6 x 1.2 high, voxel 0.1
    v = {}
    for j in (-8, 0):
        box(v, -20, 19, j, j + 6, 10, 11, lambda i, jj, k: wood(i, j, k))
    for i in (-17, 14):
        box(v, i, i + 2, -7, 6, 0, 9, lambda i, j, k: SH_WOOD_DARK if abs(j) > 2 or k > 6 else SH_WOOD)
    box(v, -14, 13, -1, 0, 4, 5, SH_WOOD_DARK)
    box(v, -15, -4, -6, 4, 12, 12, SH_CLOTH)
    return parts(Body=v)


def campfire():  # ring radius 2, voxel 0.2; the glow comes from the map (a cube of 1.2 at 1.2)
    v = {}
    r = random.Random(6)
    for i in range(-9, 9):
        for j in range(-9, 9):
            if math.hypot(i + .5, j + .5) < 8.5:
                v[(i, j, 0)] = SH_ASH if wave(i, j, 0) > .3 else SH_HOLE
    for n in range(11):
        a = n / 11 * TURN
        s = r.uniform(1.6, 2.6)
        ball(v, (math.cos(a) * 10, math.sin(a) * 10, 1), (s, s, s * .85), lambda i, j, k: SH_STONE_LIGHT if wave(i, j, k) > 1 else (SH_STONE_DARK if n % 3 == 0 else SH_STONE), lambda i, j, k: k >= 0)
    for n in range(6):  # logs against each other
        a = n / 6 * TURN + .3
        for t in range(9):
            d = 8 - t * .85
            x, y = math.floor(math.cos(a) * d), math.floor(math.sin(a) * d)
            box(v, x, x + 1, y, y + 1, 1 + t // 2, 2 + t // 2, SH_EMBER_GLOW if t > 6 else (SH_BURNT if t > 4 else (SH_WOOD_LIGHT if t == 0 else SH_WOOD_DARK)))
    return parts(Body=v)


def bedroll(cloth, light):
    def make():  # 2.6 x 5, pillow at -Z of the Frame = the back of the model (+Y), voxel 0.1
        v = {}
        box(v, -12, 11, -24, 25, 0, 2, lambda i, j, k: SH_CANVAS if (i + j) % 9 else SH_CANVAS_DARK)
        box(v, -13, 12, -25, 5, 1, 4, lambda i, j, k: light if (j + 25) % 10 < 2 or i in (-13, 12) and k == 4 else cloth)
        for n in range(3):  # folds
            box(v, -9 + n * 4, 8 - n * 2, -18 + n * 7, -17 + n * 7, 5, 5, cloth)
        box(v, -13, 12, 6, 9, 2, 6, light)
        box(v, -9, 8, 14, 22, 3, 6, lambda i, j, k: SH_PAPER_DARK if i in (-9, 8) or j in (14, 22) else SH_PAPER)
        box(v, 14, 18, 8, 13, 0, 6, SH_CANVAS_DARK)  # a boot
        box(v, 14, 18, 4, 8, 0, 2, SH_CANVAS_DARK)
        return parts(Body=v)
    return make


def standing_stone():  # 3 x 1.8 x 5, flat front 0.6 before the middle, voxel 0.2
    v = {}
    for k in range(25):
        w = 6 if k < 20 else 6 - (k - 19)
        lean = -1 if k > 17 else 0
        box(v, -w + lean, w - 1 + lean - (k > 21), -3, 2, k, k, lambda i, j, k: SH_STONE_DARK if wave(i, j, k) < -1.1 else (SH_STONE_LIGHT if wave(i, j, k) > 1.4 else SH_STONE))
    for i, k in ((-6, 9), (-6, 10), (5, 15), (5, 16), (5, 4)):
        for j in range(-3, 3):
            v.pop((i, j, k), None)
    for n, (i, j, s) in enumerate(((-6, 2, 2.4), (5, -2, 2), (0, 4, 2.6), (6, 2, 2.2), (-5, -4, 1.7))):
        ball(v, (i, j, 0), s, SH_STONE_DARK if n % 2 else SH_STONE, lambda i, j, k: k >= 0)
    for i in range(-6, 5):  # moss that hangs over the top
        for j in range(-3, 3):
            top = [k for k in range(24, 15, -1) if (i, j, k) in v]
            if top and wave(i, j, 0) > -.4:
                v[(i, j, top[0] + 1)] = SH_MOSS
                if j == 2 and i % 2:
                    box(v, i, i, 3, 3, top[0] - 2, top[0], SH_MOSS_DARK)
    for i, k in ((3, 21), (4, 18), (-5, 3), (4, 2), (3, 1)):
        v[(i, -4, k)] = SH_MOSS
    return parts(Body=v)


def lever_stand():  # 2 x 2 x 1.1, voxel 0.1
    v = {}
    box(v, -10, 9, -10, 9, 0, 2, lambda i, j, k: SH_IRON_LIGHT if abs(i + .5) > 7 and abs(j + .5) > 7 and k == 2 and (i + j) % 2 else SH_IRON_DARK)
    box(v, -8, 7, -8, 7, 3, 9, lambda i, j, k: SH_YELLOW if k in (4, 5, 6) and abs(i + .5) > 7 and (j + k) // 3 % 2 else SH_IRON)
    box(v, -9, 8, -9, 8, 10, 10, SH_IRON_DARK)
    box(v, -4, 3, -6, 5, 11, 11, lambda i, j, k: SH_HOLE if abs(i + .5) < 2 else SH_BRASS)
    for i in (-9, 8):  # gears at the sides
        for j in range(-5, 5):
            for k in range(2, 9):
                d = math.hypot(j + .5, k - 5)
                if d < 3 or d < 4.2 and (j + k) % 2:
                    v[(i, j, k)] = SH_BRASS if d > 1.2 else SH_IRON_DARK
    return parts(Body=v)


def track():  # 3 studs of narrow rails, flat, voxel 0.1
    v = {}
    box(v, -21, 20, -4, 3, 0, 1, lambda i, j, k: wood(i, j // 3, k))
    for i0 in (-15, 13):
        box(v, i0, i0 + 1, -16, 15, 2, 2, lambda i, j, k: SH_IRON_LIGHT if j % 9 else SH_RUST)
        for j in (-3, 2):
            v[(i0 - 1, j, 2)] = SH_IRON_DARK
            v[(i0 + 2, j, 2)] = SH_IRON_DARK
    for i, j in ((-18, 9), (-4, -11), (6, 10), (17, -10), (0, 12), (-9, 7)):
        box(v, i, i + 2, j, j + 1, 0, 0, SH_STONE_DARK)
    return parts(Body=v)


def call_post():  # 4.3 high, voxel 0.1; the glowing button (0.5 x 1.4 x 1) sticks out on both sides (X)
    v = {}
    box(v, -8, 7, -8, 7, 0, 3, lambda i, j, k: SH_STONE if (i + k) % 5 else SH_STONE_DARK)
    box(v, -4, 3, -4, 3, 4, 20, lambda i, j, k: SH_YELLOW if 8 < k < 16 and (k + i) // 3 % 2 else SH_IRON)
    box(v, -2, 1, -8, 7, 20, 40, SH_IRON_DARK)
    for j in (-8, 7):
        box(v, -5, 4, j, j, 20, 40, SH_BRASS)
    for k in (20, 40):
        box(v, -5, 4, -8, 7, k, k + 1, SH_BRASS)
    box(v, -2, 1, -2, 1, 42, 44, SH_IRON)
    box(v, 0, 0, 8, 9, 4, 30, SH_IRON_DARK)  # a cable
    return parts(Body=v)


def cook_pot():  # 1.9 wide, hangs from a tripod over the fire, voxel 0.1; the pot 0.9-2.1 above its feet
    v = {}
    for i in range(-10, 10):
        for j in range(-10, 10):
            d = math.hypot(i + .5, j + .5)
            for k in range(9, 22):
                r = 8.5 if k > 10 else 6.5
                if d < r and (d > r - 1.6 or k < 11):
                    v[(i, j, k)] = SH_IRON_DARK if wave(i, j, k) < .8 else SH_IRON
            if d < 7.4:
                v[(i, j, 19)] = SH_SOUP if wave(i, j, 0) < 1 else SH_RED
            if 8 < d < 9.8:
                v[(i, j, 21)] = SH_IRON_LIGHT
    for n in range(3):
        a = n / 3 * TURN + .5
        for k in range(48):
            d = 21 - k * .43
            x, y = math.floor(math.cos(a) * d), math.floor(math.sin(a) * d)
            box(v, x, x + 1, y, y + 1, k, k, SH_WOOD_DARK if k % 9 else SH_WOOD)
    box(v, -1, 0, -1, 0, 24, 47, lambda i, j, k: SH_IRON_LIGHT if k % 3 else SH_IRON)
    box(v, -3, 2, -3, 2, 44, 46, SH_ROPE)
    for i in (-9, 8):
        box(v, i, i, 0, 0, 21, 24, SH_IRON)
    box(v, -9, 8, 0, 0, 25, 25, SH_IRON)
    box(v, 4, 5, 2, 3, 19, 28, SH_WOOD_LIGHT)
    return parts(Body=v)


def fishing_rod():
    """6 studs, leans 28 degrees over the water (the front, -Y), voxel 0.1; feet at its lower end."""
    v = {}
    for n in range(60):
        j, k = -round(n * .88) + 26, round(n * .47)
        w = 1 if n < 14 else 0
        box(v, -w, 0, j, j, k, k + 1, SH_LEATHER if n < 12 else (SH_BRASS if n % 12 == 0 else SH_WOOD_LIGHT))
    box(v, -3, 2, 14, 17, 4, 7, lambda i, j, k: SH_BRASS if i in (-3, 2) else SH_PAPER)  # the reel
    box(v, 3, 4, 15, 15, 5, 5, SH_IRON_DARK)
    for k in range(3, 28):
        v[(0, -27, k)] = SH_PAPER
    box(v, -1, 1, -28, -26, 0, 3, lambda i, j, k: SH_RED if k > 1 else SH_PAPER)
    return parts(Body=v)


def tripod():  # 3.4 high, voxel 0.1
    v = {}
    for n in range(3):
        a = n / 3 * TURN + TURN / 12
        for k in range(30):
            d = 14 - k * .42
            x, y = math.floor(math.cos(a) * d), math.floor(math.sin(a) * d)
            box(v, x, x + 1, y, y + 1, k, k, SH_BRASS if k in (0, 14, 15) else wood(x, y, k, 2))
    box(v, -4, 3, -4, 3, 28, 30, SH_BRASS)
    box(v, -2, 1, -2, 1, 31, 33, SH_BRASS_DARK)
    box(v, -3, 2, -7, 6, 33, 33, SH_BRASS)
    return parts(Body=v)


def ceiling_lamp():
    """Hangs round a glowing cube of 0.8 that starts 0.4 above its feet, voxel 0.1."""
    v = {}
    box(v, -6, 5, -6, 5, 0, 1, lambda i, j, k: SH_IRON_DARK if max(abs(i + .5), abs(j + .5)) > 4 or k == 0 else SH_BRASS)
    for i in (-6, 5):
        for j in (-6, 5):
            box(v, i, i, j, j, 2, 14, SH_IRON_DARK)
    for k, w in ((14, 8), (15, 7), (16, 5), (17, 3)):
        box(v, -w, w - 1, -w, w - 1, k, k, SH_BRASS if k == 14 else SH_IRON)
    for k in range(18, 27):
        box(v, -1 + k % 2, 0, -1, -k % 2 * 1 - 0 if k % 2 else 0, k, k, SH_IRON_LIGHT if k % 2 else SH_IRON_DARK)
    return parts(Body=v)


def jetty_lamp():  # a post of 3 with a cage round a cube of 0.8 at 3.3-4.1, voxel 0.1
    v = {}
    box(v, -3, 2, -3, 2, 0, 28, lambda i, j, k: wood(i, j, k, 2))
    box(v, -4, 3, -4, 3, 10, 12, SH_ROPE)
    box(v, -6, 5, -6, 5, 29, 30, SH_IRON_DARK)
    for i in (-6, 5):
        for j in (-6, 5):
            box(v, i, i, j, j, 31, 43, SH_IRON)
    for k, w in ((44, 7), (45, 5), (46, 2)):
        box(v, -w, w - 1, -w, w - 1, k, k, SH_IRON_DARK)
    return parts(Body=v)


def boulder(seed):
    """6 studs wide, 4 high, voxel 0.25; the map scales it."""
    v = chunk(22, 20, 13, seed, (.82, 1.15))
    r = random.Random(seed)
    for _ in range(4):
        a = r.uniform(0, TURN)
        s = r.uniform(2.5, 4.5)
        ball(v, (math.cos(a) * 10, math.sin(a) * 9, 1), (s, s, s * .8), SH_STONE, lambda i, j, k: k >= 0)
    top = {}
    for i, j, k in v:
        top[(i, j)] = max(top.get((i, j), -1), k)
    for (i, j, k) in list(v):
        n = wave(i, j, k, .6)
        v[(i, j, k)] = SH_MOSS if k == top[(i, j)] and wave(i, j, seed, .5) > .5 else (SH_STONE_LIGHT if n > 1.2 else (SH_STONE_DARK if n < -1 or k == 0 else SH_STONE))
    return parts(Body=v)


def gate_arch():
    """16 x 4.6 x 8, voxel 0.5: the beam over the gate of the harbour fort."""
    v = {}
    box(v, -16, 15, -4, 4, 0, 15, lambda i, j, k: SH_MORTAR if k % 4 == 3 or (i + (k // 4 % 2) * 3) % 7 == 0 else (SH_BRICK_DARK if wave(i // 7, j, k // 4, 2) > .6 else SH_BRICK))
    for n in range(-7, 7, 2):  # keystones
        box(v, n, n + 1, -5, 5, 0, 3 + (n in (-1, 1)), SH_STONE_LIGHT if n % 4 == 1 else SH_STONE)
    box(v, -17, 16, -5, 5, 14, 15, SH_STONE)
    for i in range(-16, 14, 6):
        box(v, i, i + 2, -5, 5, 16, 18, SH_STONE_DARK)
    for i, k in ((-3, 8), (-2, 8), (-1, 8), (0, 8), (1, 8), (2, 8), (-1, 5), (0, 5), (-1, 6), (0, 6), (-1, 7), (0, 7), (-1, 9), (0, 9), (-1, 10), (0, 10), (-3, 6), (2, 6), (-4, 7), (3, 7)):  # an anchor
        v[(i, -5, k)] = SH_BRASS
    return parts(Body=v)


ROLES = [
    ("BlockMound", mound, .1), ("BlockPlank", plank, .1), ("BlockPlankZ", plank_z, .2), ("BlockStone", stone, .2), ("BlockWallStone", wall_stone, .2),
    ("BlockDoor", door, .2), ("BlockShipDoor", ship_door, .2), ("BlockFrame", frame, .1), ("BlockNote", note, .1), ("BlockCloud", cloud, .5), ("BlockMark", mark, .1),
    ("BlockLamp", big_lamp, .2), ("BlockGateBar", gate_bar, .2), ("BlockGateBeam", gate_beam, .2), ("BlockLiftFloor", lift_floor, .25),
    ("WalkPlain", lambda: walk(False, 3), .2), ("WalkPiles", lambda: walk(True, 8), .2), ("WalkDeck", walk_deck, .25), ("HangPlank", hang_plank, .1),
    ("BridgePile", lambda: pile(3.6), .2), ("RopePost", rope_post, .1), ("RopeSpan", rope_span, .1), ("RopeSag", rope_sag, .1), ("MapTable", map_table, .1), ("PlainTable", plain_table, .1), ("WoodBench", bench, .1),
    ("Campfire", campfire, .2), ("BedrollRed", bedroll(SH_CLOTH, SH_CLOTH_LIGHT), .1), ("BedrollGreen", bedroll(SH_CLOTH_B, SH_CLOTH_B_LIGHT), .1), ("StandingStone", standing_stone, .2),
    ("LeverStand", lever_stand, .1), ("MineTrack", track, .1), ("CallPost", call_post, .1), ("CookPot", cook_pot, .1), ("FishingRod", fishing_rod, .1), ("Tripod", tripod, .1),
    ("CeilingLamp", ceiling_lamp, .1), ("JettyLamp", jetty_lamp, .1), ("BoulderA", lambda: boulder(3), .25), ("BoulderB", lambda: boulder(11), .25), ("GateArch", gate_arch, .5),
]
