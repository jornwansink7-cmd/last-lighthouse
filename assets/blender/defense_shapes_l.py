# Set L: the ring round every Defense lighthouse, in pieces of a circle that together go all the way
# round (defense/client/MoatRing). Own palette voxel_kit.STORY_COLORS["DefenseL"].
# The middle of a piece is the origin and lies RADIUS studs from the lighthouse; +Y points away from it.
#   <Map>Shore / <Map>Bank   both edges of the moat (30 degrees), with and without tall things (a Bank lies
#                            under every bridge). Feet 2.3 below the field: k 0..4 stays under a bridge.
#   <Map>Flow / <Map>Drift   what is in the moat (30 degrees); both drift round, each at its own speed.
#   MoonRim(B), IceWall(B)   a wall of 18 degrees; ...End stands at both sides of an opening.
#   TrenchWall, TrenchSide   the trench of the desert (18 degrees); one side of an entrance.
#   GraveFence(B)            one panel of the iron fence, with and without a skull on its post.
import math

from defense_shapes_a import parts
from island_shapes_a import wave
from voxel_kit import COLORS, box, crystal, ellipsoid, rng

globals().update(COLORS)

V = 0.5
RADIUS = 46.0
INNER, OUTER = 40.0, 52.0
TURN = 2 * math.pi


def where(i, j, voxel=V):
    """(distance to the lighthouse in studs, angle in degrees) of column i, j."""
    x, y = (i + .5) * voxel, (j + .5) * voxel + RADIUS
    return math.hypot(x, y), math.degrees(math.atan2(x, y))


def at(r, a, voxel=V):
    a = math.radians(a)
    return round(math.sin(a) * r / voxel), round((math.cos(a) * r - RADIUS) / voxel)


def arc(v, r0, r1, half, top, fn, voxel=V, k0=0):
    """Fills columns from k0 up to top(r, a) (not included) between two radii."""
    reach = int(math.sin(math.radians(half)) * r1 / voxel) + 2
    low, high = int((r0 * math.cos(math.radians(half)) - RADIUS) / voxel) - 2, int((r1 - RADIUS) / voxel) + 2
    for i in range(-reach, reach):
        for j in range(low, high):
            r, a = where(i, j, voxel)
            if abs(a) <= half and r0 <= r < r1:
                for k in range(k0, int(top(r, a)) if callable(top) else top):
                    c = fn(i, j, k, r, a) if callable(fn) else fn
                    if c is not None:
                        v[(i, j, k)] = c


def swell(r, a, seed=0.0):
    """Waves from about -2 to 2 that go on without a seam from one piece of 30 degrees to the next."""
    u = a / 30 * TURN
    return math.sin(u * 2 + r * .9 + seed) + math.sin(u * 3 - r * 1.35 + seed * 2)


def jag(a, seed, reach=1.0):
    u = a / 30 * TURN
    return (math.sin(u * 3 + seed) + math.sin(u * 7 + seed * 3) * .6) * reach / 1.6


def flow(deep, mid, light, crest, high=1.25, seed=0.0, glow=None):
    v = {}

    def color(i, j, k, r, a):
        s = swell(r, a, seed)
        if k == 1:
            return crest
        if glow is not None and abs(s) < .3:
            return glow
        return light if s > .75 else (deep if s < -.6 else mid)

    arc(v, INNER + .2, OUTER - .2, 15, lambda r, a: 2 if swell(r, a, seed) > high and INNER + 1.5 < r < OUTER - 1.5 else 1, color)
    return parts(Body=v)


def banks(stone, dark, light, edge, inner=1.6, outer=1.8, seed=0.0, flat=False):
    """Both edges: a wall that goes down into the moat, with an uneven top."""
    v = {}

    def color(i, j, k, r, a):
        top = k == 4
        if top and (r < INNER + .5 or r > OUTER):
            return edge
        w = wave(i, j, k)
        return light if w > 1.2 else (dark if w < -1 or k == 0 else stone)

    def height(r, a, side):
        if flat:
            return 5
        near = r - INNER if side == 0 else OUTER - r
        return max(1, 5 - int(max(0, near + jag(a * 1.0, seed + side * 2, .8)) * 2.2))

    arc(v, INNER - .1, INNER + inner + (0 if flat else .8), 15, lambda r, a: height(r, a, 0), color)
    arc(v, OUTER - outer - (0 if flat else .8), OUTER + .7, 15, lambda r, a: height(r, a, 1) if r < OUTER + .3 + (0 if flat else jag(a, seed + 5, .4)) else 0, color)
    return v


def drift(places, make):
    v = {}
    for n, (r, a) in enumerate(places):
        i, j = at(r, a)
        make(v, i, j, n)
    return parts(Body=v)


def plate(v, i, j, w, d, fn, k0=0, k1=0):
    """A flat piece with its corners off."""
    for x in range(-w, w + 1):
        for y in range(-d, d + 1):
            if abs(x) == w and abs(y) == d:
                continue
            for k in range(k0, k1 + 1):
                v[(i + x, j + y, k)] = fn(x, y, k) if callable(fn) else fn


PLACES = [(43.0, -12), (48.6, -9), (45.2, -5), (50.0, -1), (42.4, 2), (47.4, 5), (44.4, 9), (49.4, 12)]


# --- 1 Neon: a quay of metal plates with a strip of light --------------------------------------------
def neon_banks():
    v = {}

    def color(i, j, k, r, a):
        seam = abs((a + 15) % 5) < .55
        if k == 4:
            return RG_NEON_YELLOW if (r > OUTER - .2 or r < INNER + .3) and int(a + 60) % 5 < 2 else (RG_METAL_DARK if seam else RG_METAL_LIGHT)
        if k == 3 and not seam:
            return RG_CYAN_GLOW if (INNER + 1.0 < r < INNER + 2 or OUTER - 2.1 < r < OUTER - 1.0) else RG_METAL
        return RG_METAL_DARK if seam or k == 0 else RG_METAL

    arc(v, INNER - .1, INNER + 1.6, 15, 5, color)
    arc(v, OUTER - 1.7, OUTER + .7, 15, 5, color)
    return v


def neon_bank():
    return parts(Body=neon_banks())


def neon_shore():
    v = neon_banks()
    for r, a in ((52.0, -11), (52.0, 0), (52.0, 11), (40.6, -7), (40.6, 7)):  # bollards
        i, j = at(r, a)
        box(v, i - 1, i, j - 1, j, 5, 7, RG_METAL_DARK)
        box(v, i - 2, i + 1, j - 2, j + 1, 8, 8, RG_NEON_YELLOW)
    for a in (-5.5, 5.5):  # ladders into the water
        i, j = at(50.0, a)
        for x in (-2, 2):
            box(v, i + x, i + x, j, j, 0, 7, RG_METAL_LIGHT)
        for k in (1, 3, 5, 7):
            box(v, i - 2, i + 2, j, j, k, k, RG_METAL_LIGHT)
    i, j = at(51.8, 6)  # a box with a screen
    box(v, i - 2, i + 1, j - 1, j + 1, 5, 10, RG_METAL_DARK)
    box(v, i - 1, i, j - 2, j - 2, 7, 9, RG_PINK_GLOW)
    return parts(Body=v)


def neon_drift():
    def make(v, i, j, n):
        if n in (2, 6):  # a drifting crate and a barrel
            box(v, i - 2, i + 1, j - 2, j + 1, 0, 1, lambda x, y, k: RG_METAL_DARK if x in (i - 2, i + 1) or y in (j - 2, j + 1) else RG_CRATE)
        else:
            plate(v, i, j, 2 + n % 3, 1, lambda x, y, k: RG_FOAM if (x + y) % 3 else RG_NEON_LIGHT)
    return drift(PLACES, make)


# --- 2 Vulkaan ---------------------------------------------------------------------------------------
def volcano_banks():
    v = banks(RG_BASALT, RG_BASALT_DARK, RG_BASALT_LIGHT, RG_BASALT_LIGHT, seed=1.0)
    for (i, j, k) in list(v):  # the rock glows where it touches the lava
        r, a = where(i, j)
        if k == 1 and wave(i, j, 2) > .2 and INNER + 1 < r < OUTER - 1:
            v[(i, j, k)] = RG_LAVA_GLOW
    return v


def volcano_shore():
    v = volcano_banks()
    for r, a, h, lean in ((51.8, -12, 8, 1), (51.6, -10, 5, -1), (51.9, 3, 10, -1), (51.4, 5, 6, 1), (40.4, -4, 7, 1), (40.5, 10, 9, 0), (52, 13, 5, 0)):
        i, j = at(r, a)
        crystal(v, (i, j, 3), (i + lean * 2, j, 4 + h), 2.0, lambda x, y, k: RG_BASALT_LIGHT if k > 2 + h else (RG_BASALT if wave(x, y, k) > -.8 else RG_BASALT_DARK))
    return parts(Body=v)


def volcano_drift():
    def make(v, i, j, n):
        w, d = ((3, 2), (4, 2), (2, 2), (3, 3))[n % 4]
        plate(v, i, j, w, d, lambda x, y, k: RG_EMBER_GLOW if (x * 2 + y * 3 + n) % 11 == 0 else (RG_BASALT_LIGHT if wave(x + n, y, 0) > 1 else RG_BASALT_DARK))
        plate(v, i, j, max(1, w - 2), max(1, d - 1), RG_BASALT, 1, 1)
    return drift(PLACES, make)


# --- 5 Onderwater ------------------------------------------------------------------------------------
def coral(v, i, j, k, h, c, tip):
    box(v, i, i, j, j, k, k + h, c)
    for n, (x, y) in enumerate(((1, 0), (-1, 0), (0, 1), (0, -1))):
        up = k + 1 + (n * 2) % max(2, h - 1)
        box(v, min(i, i + x * 2), max(i, i + x * 2), min(j, j + y * 2), max(j, j + y * 2), up, up, c)
        box(v, i + x * 2, i + x * 2, j + y * 2, j + y * 2, up, up + 2, tip)
    v[(i, j, k + h)] = tip


def sea_banks():
    return banks(RG_REEF, RG_REEF_DARK, RG_REEF_LIGHT, RG_SAND, seed=2.0)


def sea_shore():
    v = sea_banks()
    for r, a, h, c, tip in ((51.7, -12, 6, RG_CORAL, RG_CORAL_LIGHT), (51.6, -4, 4, RG_ORANGE, RG_YELLOW), (51.8, 6, 7, RG_PURPLE, RG_CORAL_LIGHT),
                            (40.5, -8, 5, RG_ORANGE, RG_YELLOW), (40.5, 4, 6, RG_CORAL, RG_CORAL_LIGHT)):
        i, j = at(r, a)
        coral(v, i, j, 4, h, c, tip)
    for r, a in ((51.9, -8), (51.7, 1), (40.4, -2), (51.8, 11), (40.4, 11)):  # weed
        i, j = at(r, a)
        for n in range(3):
            for k in range(4, 9 + (n * 3) % 5):
                v[(i + n + (1 if k % 4 > 1 else 0), j + n % 2, k)] = RG_WEED if k % 3 else RG_WEED_LIGHT
    i, j = at(51.6, 13)
    ellipsoid(v, (i, j, 5), (3, 2, 1.6), lambda x, y, k: RG_SHELL if x % 2 else RG_CORAL_LIGHT)
    return parts(Body=v)


def sea_drift():
    def make(v, i, j, n):
        if n % 3 == 1:  # bubbles
            for x, y, r in ((0, 0, 1.6), (3, 1, 1.1), (1, 3, .9)):
                ellipsoid(v, (i + x, j + y, .8), (r, r, 1.2), lambda *_: RG_BUBBLE)
        else:
            plate(v, i, j, 3, 1, lambda x, y, k: RG_FOAM if (x + y + n) % 3 else RG_SEA_LIGHT)
    return drift(PLACES, make)


# --- 8 Jungle ----------------------------------------------------------------------------------------
def jungle_banks():
    return banks(RG_MUD, RG_MUD_DARK, RG_MOSS_STONE, RG_GRASS, seed=3.0)


def jungle_shore():
    v = jungle_banks()
    for r0, a0, r1, a1 in ((52.2, -13, 49.6, -8), (52.4, 2, 49.4, 5), (39.9, 9, 42.2, 5)):  # roots that go down into it
        for n in range(17):
            t = n / 16
            i, j = at(r0 + (r1 - r0) * t, a0 + (a1 - a0) * t)
            k = round(5 + math.sin(t * math.pi) * 3 - t * 5)
            box(v, i - 1, i, j - 1, j, max(0, k), max(1, k + 1), RG_ROOT if n % 3 else RG_ROOT_DARK)
    for r, a in ((51.9, -4), (40.4, -8), (51.8, 11), (40.5, 1)):  # ferns
        i, j = at(r, a)
        for n in range(8):
            t = n / 8 * TURN
            for s in range(1, 5):
                v[(i + round(math.cos(t) * s), j + round(math.sin(t) * s), 4 + (2 if s in (2, 3) else 1))] = RG_LEAF_LIGHT if n % 2 else RG_LEAF
    for r, a in ((51.7, -1), (40.4, 12)):  # mushrooms that glow
        i, j = at(r, a)
        for x, h in ((0, 4), (3, 2)):
            box(v, i + x, i + x, j, j, 5, 4 + h, RG_BONE)
            plate(v, i + x, j, 1, 1, RG_TOXIC_GLOW, 5 + h, 5 + h)
    return parts(Body=v)


def jungle_drift():
    def make(v, i, j, n):
        if n % 3 == 0:  # poison bubbles
            for x, y, r in ((0, 0, 2.0), (3, -1, 1.2)):
                ellipsoid(v, (i + x, j + y, .4), (r, r, 1.4), lambda *_: RG_TOXIC_GLOW, lambda x, y, k: k >= 0)
        else:  # a water lily
            plate(v, i, j, 2, 2, lambda x, y, k: None if False else (RG_LEAF_LIGHT if x == 0 or y == 0 else RG_LEAF))
            v.pop((i + 2, j, 0), None)
            if n % 2:
                plate(v, i, j, 1, 1, RG_FLOWER, 1, 1)
    return drift(PLACES, make)


# --- 9 Wolken ----------------------------------------------------------------------------------------
def cloud_banks():
    v = {}

    def color(i, j, k, r, a):
        if k == 3:
            return RG_GOLD
        if (k == 4 and int(a + 60) % 6 == 0) or k == 0:
            return RG_MARBLE_DARK
        return RG_MARBLE_LIGHT if wave(i, j, k) > 1 else RG_MARBLE

    arc(v, INNER - .1, INNER + 1.3, 15, lambda r, a: 5 if r < INNER + 1 else 4, color)
    arc(v, OUTER - 1.3, OUTER + .7, 15, lambda r, a: 5 if r > OUTER - 1 else 4, color)
    return v


def cloud_shore():
    v = cloud_banks()
    for r, a, w in ((50.4, -11, 3.2), (49.8, -8, 2.2), (50.4, 4, 3.0), (49.9, 7.5, 2.4), (41.4, -3, 2.8), (41.8, 11, 2.4)):  # wisps against the edge
        i, j = at(r, a)
        ellipsoid(v, (i, j, 3), (w * 1.4, w, w * .9), lambda x, y, k: RG_CLOUD_SHADE if k < 3 else RG_CLOUD, lambda x, y, k: k >= 0)
    for a in (-15 + 3.8, 0, 15 - 3.8):  # little pillars with golden balls
        i, j = at(52.1, a)
        box(v, i - 1, i, j - 1, j, 5, 9, RG_MARBLE)
        box(v, i - 2, i + 1, j - 2, j + 1, 10, 10, RG_MARBLE_LIGHT)
        box(v, i - 1, i, j - 1, j, 11, 12, RG_GOLD)
    return parts(Body=v)


def cloud_drift():
    def make(v, i, j, n):
        ellipsoid(v, (i, j, 0), (4 + n % 3, 2.6 + n % 2, 2), lambda x, y, k: RG_CLOUD if k else RG_CLOUD_SHADE, lambda x, y, k: k >= 0)
    return drift(PLACES, make)


# --- 10 Afgrond --------------------------------------------------------------------------------------
def abyss_banks():
    v = banks(RG_VOID_STONE, RG_VOID_DARK, RG_VOID_LIGHT, RG_VOID_LIGHT, seed=4.0)
    for (i, j, k) in list(v):
        if 0 < k < 4 and abs(math.sin(i * .55 + math.sin(j * .7 + k) * 1.4)) < .09:
            v[(i, j, k)] = RG_VOID_GLOW
    return v


def abyss_shore():
    v = abyss_banks()
    for r, a, h, lean in ((51.8, -11, 9, 1), (51.5, -8.5, 5, -1), (51.8, 5, 7, 1), (40.4, -5, 6, -1), (40.4, 9, 9, 1)):
        i, j = at(r, a)
        crystal(v, (i, j, 3), (i + lean * 2, j, 4 + h), 1.7, lambda x, y, k: RG_VOID_GLOW if (x + k) % 6 == 0 else (RG_CRYSTAL if x % 2 else RG_CRYSTAL_DARK))
    for r, a in ((52, 0), (52, 12)):  # claws of stone that bend over the edge
        i, j = at(r, a)
        for n in range(9):
            box(v, i - 1, i, j - round(n * n / 14) - 1, j - round(n * n / 14), 4 + n, 4 + n, RG_VOID_STONE if n < 6 else RG_VOID_LIGHT)
    return parts(Body=v)


def abyss_drift():
    def make(v, i, j, n):
        if n % 4 == 2:
            plate(v, i, j, 1, 1, RG_VOID_GLOW, 0, 1)
        else:  # lumps of torn rock
            ellipsoid(v, (i, j, .6), (2.4 + n % 2, 2, 1.5), lambda x, y, k: RG_VOID_LIGHT if k > 0 else RG_VOID_DARK, lambda x, y, k: k >= 0)
    return drift(PLACES, make)


# --- 3 Maan: the crater rim (y 0 = the field) ---------------------------------------------------------
def moon_rim(seed):
    v = {}

    def top(r, a):
        t = abs(r - 46) / 6.2
        return max(1, (1 - t * t) * 11 + jag(a, seed, 1.6) + wave(int(r * 2), int(a * 2), seed) * .5)

    def color(i, j, k, r, a):
        w = wave(i, j, k * 2)
        if w > 1.7:
            return RG_MOON_LIGHT
        return RG_MOON_DARK if w < -1.3 or (k + int(jag(a, seed) * 2)) % 6 == 0 else RG_MOON

    arc(v, 39.9, 52.2, 9, top, color)
    for n in range(7):  # boulders
        i, j = at(rng.uniform(41, 51), rng.uniform(-8, 8))
        ellipsoid(v, (i, j, 1), (rng.uniform(1.5, 3), rng.uniform(1.5, 2.5), rng.uniform(1.5, 2.6)), lambda x, y, k: RG_MOON_LIGHT if k > 1 else RG_MOON, lambda x, y, k: k >= 0)
    for n in range(2):  # small craters in the slope
        i, j = at(42.6 if n else 49.6, -4 + n * 8)
        for (x, y, k) in list(v):
            d = math.hypot(x - i, y - j)
            if d < 1.8 and (x, y, k + 1) not in v:
                v[(x, y, k)] = RG_MOON_DARK
    return parts(Body=v)


def moon_end():
    v = {}
    ellipsoid(v, (0, 0, 2), (6, 7, 6), lambda i, j, k: RG_MOON_LIGHT if wave(i, j, k) > 1.2 else (RG_MOON_DARK if wave(i, j, k) < -1.2 else RG_MOON), lambda i, j, k: k >= 0)
    box(v, -2, 1, -2, 1, 6, 9, RG_METAL)  # a beacon on the rock
    box(v, -1, 0, -1, 0, 10, 20, RG_METAL_LIGHT)
    box(v, -2, 1, -2, 1, 21, 23, RG_ALIEN_GLOW)
    box(v, -2, 1, -2, 1, 24, 24, RG_METAL)
    for k in (12, 16):
        box(v, -1, 0, -1, 0, k, k, RG_NEON_YELLOW)
    return parts(Body=v)


# --- 4 Pool: the ice wall -----------------------------------------------------------------------------
def ice_wall(seed):
    v, blocks = {}, {}

    def block(a, k):
        return int((a + 30 + (k // 5 % 2) * 1.5) // 3), k // 5

    def top(r, a):
        n = int((a + 30) // 3)
        crown = 15 + (n * 7 + seed * 3) % 5
        return crown - (3 if r < 43.6 or r > 48.4 else 0) + (3 if n % 4 == 0 and 44.5 < r < 47.5 else 0)

    def color(i, j, k, r, a):
        n, m = block(a, k)
        edge = k % 5 == 0 or (a + 30 + (k // 5 % 2) * 1.5) % 3 < .45
        if k >= top(r, a) - 2:
            return RG_SNOW if (n + m) % 3 or k >= top(r, a) - 1 else RG_SNOW_DARK
        if edge:
            return RG_ICE_DARK
        return (RG_ICE, RG_ICE_LIGHT, RG_ICE)[(n * 5 + m * 3 + seed) % 3]

    arc(v, 43, 49, 9, top, color)
    for r0, r1, face in ((42.2, 43, -1), (49, 49.8, 1)):  # drifts of snow against the foot, icicles under the crown
        arc(v, r0, r1, 9, lambda r, a: 2 + int(jag(a, seed + face, 1.5) + 1.5), lambda i, j, k, r, a: RG_SNOW if k else RG_SNOW_DARK)
    for n in range(9):
        a = -8 + n * 2
        for r in (42.8, 49.3):
            i, j = at(r, a + (n % 3) * .4)
            for k in range(3 + n * 5 % 6):
                v[(i, j, 13 - k)] = RG_ICE_LIGHT
    return parts(Body=v)


def ice_end():
    v = {}
    for k in range(24):
        w = 6 if k < 3 else (5 if k < 20 else 6)
        for i in range(-w, w):
            for j in range(-w - 1, w + 1):
                if abs(i + .5) + abs(j + .5) < w * 1.55:
                    v[(i, j, k)] = RG_SNOW if k > 21 else (RG_ICE_DARK if k % 5 == 0 else (RG_ICE_LIGHT if (i // 3 + j // 3 + k // 5) % 3 == 0 else RG_ICE))
    box(v, -2, 1, -2, 1, 24, 24, RG_WOOD_DARK)  # a lantern on top
    box(v, -2, 1, -2, 1, 25, 27, RG_LAMP_GLOW)
    box(v, -3, 2, -3, 2, 28, 28, RG_WOOD_DARK)
    box(v, -1, 0, -1, 0, 29, 29, RG_SNOW)
    return parts(Body=v)


# --- 6 Woestijn: the trench (feet on its floor, 3.2 below the field; the hill side is a cliff of 4) -----
FIELD, CLIFF = 6, 14


def bags(v, r, k0, half, rows):
    for row in range(rows):
        for (rr, w) in ((r, 1.1),):
            step = 3.0
            count = int(2 * half / step)
            for n in range(count + 1):
                a = -half + (n + (.5 if row % 2 else 0)) * step
                if abs(a) > half - .4:
                    continue
                i, j = at(rr, a)
                c = (RG_BAG, RG_BAG_LIGHT, RG_BAG_DARK)[(n * 2 + row) % 3]
                k = k0 + row * 2
                for x in range(-2, 2):
                    for y in range(-1, 2):
                        v[(i + x, j + y, k)] = c
                        if x in (-1, 0) or y == 0:
                            v[(i + x, j + y, k + 1)] = c


def trench_wall():
    v = {}

    def planks_of(i, j, k, r, a):
        if k % 3 == 2:
            return RG_WOOD_DARK
        return (RG_WOOD, RG_WOOD_LIGHT)[(k // 3 + int((a + 40) // 6)) % 2]

    arc(v, 51.4, 52.0, 9, FIELD, planks_of)
    arc(v, 40.0, 40.6, 9, FIELD, planks_of)
    arc(v, 39.6, 40.3, 9, CLIFF, lambda i, j, k, r, a: RG_SANDSTONE_DARK if k % 4 == 0 or (a + 40 + (k // 4 % 2) * 2) % 4 < .5 else (RG_SANDSTONE_LIGHT if wave(i, j, k) > 1.2 else RG_SANDSTONE), k0=FIELD)
    for a in (-7.5, 0, 7.5):  # posts against the planks
        for r in (51.1, 40.9):
            i, j = at(r, a)
            box(v, i - 1, i, j - 1, j, 0, FIELD, RG_WOOD_DARK)
    arc(v, 44.4, 47.6, 9, 1, lambda i, j, k, r, a: None if int((a + 40) * 1.6) % 3 == 0 else (RG_WOOD_PALE if r > 44.9 and r < 47.1 else RG_WOOD_DARK))  # duckboards
    bags(v, 52.8, FIELD, 9, 2)
    bags(v, 39.3, CLIFF, 9, 2)
    i, j = at(50.2, 4)  # a box and a jar on the floor
    box(v, i - 3, i + 1, j - 1, j + 1, 0, 2, lambda x, y, k: RG_WOOD_DARK if x in (i - 3, i + 1) else RG_WOOD_LIGHT)
    i, j = at(41.8, -4)
    ellipsoid(v, (i, j, 1.6), (1.7, 1.7, 2), lambda x, y, k: RG_CLAY, lambda x, y, k: k >= 0)
    return parts(Body=v)


def trench_side():
    """Along an entrance: 12 studs long (Y), the trench at the side of -X."""
    v = {}
    box(v, -1, 0, -12, 11, 0, FIELD - 1, lambda i, j, k: RG_WOOD_DARK if k % 3 == 2 else (RG_WOOD, RG_WOOD_LIGHT)[(k // 3 + (j + 12) // 7) % 2])
    for j in (-11, -4, 3, 10):
        box(v, -2, 0, j, j + 1, 0, FIELD + 3, RG_WOOD_DARK)
    box(v, -1, 0, -12, 11, FIELD + 2, FIELD + 2, RG_WOOD_PALE)  # a rail
    return parts(Body=v)


# --- 7 Spook: one panel of the fence --------------------------------------------------------------------
def grave_fence(skull=True):
    """7.6 studs wide (X), a stone post at one end; voxel 0.25."""
    v = {}
    box(v, -15, 15, -2, 1, 0, 2, lambda i, j, k: RG_GRAVE_LIGHT if wave(i, j, k) > 1 else (RG_MOSS if wave(i, j, k) < -1.6 else RG_GRAVE))
    for k in (5, 18):
        box(v, -15, 15, -1, 0, k, k, RG_IRON)
    for n, i in enumerate(range(-8, 15, 3)):
        tall = 23 if n % 2 else 21
        box(v, i, i, -1, 0, 3, tall, RG_IRON)
        box(v, i - 1, i + 1, -1, 0, tall + 1, tall + 1, RG_IRON_LIGHT)
        box(v, i, i, -1, 0, tall + 2, tall + 3, RG_IRON_LIGHT)
        if n % 2 == 0:  # curls between the bars
            for x, k in ((1, 14), (2, 13), (2, 12), (1, 11), (1, 9), (2, 10)):
                v[(i + x, 0, k)] = RG_IRON
    box(v, -15, -11, -3, 2, 0, 24, lambda i, j, k: RG_GRAVE_DARK if k % 6 == 5 else (RG_GRAVE_LIGHT if wave(i, j, k) > 1.1 else RG_GRAVE))
    box(v, -16, -10, -4, 3, 25, 26, RG_GRAVE_LIGHT)
    if not skull:
        box(v, -14, -12, -2, 1, 27, 28, RG_GRAVE)
        return parts(Body=v)
    box(v, -15, -11, -3, 2, 27, 31, RG_BONE)  # a skull on the post
    box(v, -14, -12, -3, 1, 32, 32, RG_BONE)
    for i in (-14, -12):
        for j in (-3, 2):
            box(v, i, i, j, j, 29, 30, RG_GHOST_GLOW)
    box(v, -13, -13, -3, 2, 27, 27, RG_IRON)
    return parts(Body=v)


ROLES = [
    ("NeonShore", neon_shore, V), ("NeonBank", neon_bank, V), ("NeonFlow", lambda: flow(RG_NEON_DEEP, RG_NEON, RG_NEON_LIGHT, RG_FOAM), V), ("NeonDrift", neon_drift, V),
    ("VolcanoShore", volcano_shore, V), ("VolcanoBank", lambda: parts(Body=volcano_banks()), V),
    ("VolcanoFlow", lambda: flow(RG_LAVA_DEEP, RG_LAVA, RG_LAVA_GLOW, RG_EMBER_GLOW, high=1.7, seed=1), V), ("VolcanoDrift", volcano_drift, V),
    ("SeaShore", sea_shore, V), ("SeaBank", lambda: parts(Body=sea_banks()), V), ("SeaFlow", lambda: flow(RG_SEA_DEEP, RG_SEA, RG_SEA_LIGHT, RG_FOAM, seed=2), V), ("SeaDrift", sea_drift, V),
    ("JungleShore", jungle_shore, V), ("JungleBank", lambda: parts(Body=jungle_banks()), V),
    ("JungleFlow", lambda: flow(RG_POISON_DEEP, RG_POISON, RG_POISON_LIGHT, RG_POISON_LIGHT, seed=3, glow=RG_TOXIC_GLOW), V), ("JungleDrift", jungle_drift, V),
    ("CloudShore", cloud_shore, V), ("CloudBank", lambda: parts(Body=cloud_banks()), V), ("CloudFlow", lambda: flow(RG_CLOUD_DARK, RG_CLOUD_SHADE, RG_CLOUD, RG_CLOUD, high=.9, seed=4), V), ("CloudDrift", cloud_drift, V),
    ("AbyssShore", abyss_shore, V), ("AbyssBank", lambda: parts(Body=abyss_banks()), V),
    ("AbyssFlow", lambda: flow(RG_RIFT_DEEP, RG_RIFT, RG_RIFT_LIGHT, RG_RIFT_LIGHT, high=1.5, seed=5, glow=RG_VOID_GLOW), V), ("AbyssDrift", abyss_drift, V),
    ("MoonRim", lambda: moon_rim(1), V), ("MoonRimB", lambda: moon_rim(4), V), ("MoonRimEnd", moon_end, V),
    ("IceWall", lambda: ice_wall(0), V), ("IceWallB", lambda: ice_wall(2), V), ("IceWallEnd", ice_end, V),
    ("TrenchWall", trench_wall, V), ("TrenchSide", trench_side, V), ("GraveFence", grave_fence, .25), ("GraveFenceB", lambda: grave_fence(False), .25),
]
