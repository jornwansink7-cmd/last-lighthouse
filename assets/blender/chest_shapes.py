# The 15 weapon chests, one per story stage, each in the theme of its stage. They stand on the anvil of
# the smithy: front to -Y, floor on Z=0. `Body` is hollow; `Lid` turns around its joint, the back edge.
import math

import voxel_kit as kit
from boss_shapes_b1 import loft
from voxel_kit import box, crystal, cracks, ellipsoid, hang, speckle, tube

globals().update(kit.COLORS)

VOXEL = 0.1


def boards(light, mid, dark, seam, height=4, length=11):
    """Lying boards with seams, on the front as well as on the sides."""
    def fn(i, j, k):
        row = (k + 40) // height
        x = i + j + row * 7 + 100
        if (k + 40) % height == 0 or x % length == 0:
            return seam
        return (light, mid, mid, dark)[(x // length * 5 + row * 3) % 4]
    return fn


def blotches(light, mid, dark, size=2.6):
    """Soft patches of three tints."""
    def fn(i, j, k):
        v = math.sin(i / size + k / size * .7) + math.sin(j / size - k / size * .9 + 2) + math.sin((i + j) / size * .6 + 4)
        return light if v > .9 else (dark if v < -.9 else mid)
    return fn


def hollow(fn, inside, w=12, d=8, h=11, wall=2, bottom=2):
    """An open box of 2w x 2d x h."""
    vox = {}
    box(vox, -w, w - 1, -d, d - 1, 0, h - 1, fn)
    for i in range(-w + 1, w - 1):
        for j in range(-d + 1, d - 1):
            for k in range(bottom, h):
                if -w + wall <= i < w - wall and -d + wall <= j < d - wall:
                    del vox[(i, j, k)]
                elif k < h - 1:
                    vox[(i, j, k)] = inside
    return vox


def arch(fn, inside, w=12, d=8, base=11, rise=6, low=2):
    """A lid with a round back, flat at the bottom."""
    vox = {}
    for j in range(-d, d):
        top = low + round((rise - low) * math.sqrt(max(0, 1 - ((j + .5) / d) ** 2)))
        for k in range(base, base + top):
            for i in range(-w, w):
                vox[(i, j, k)] = inside if k == base and -w < i < w - 1 and -d < j < d - 1 else fn(i, j, k)
    return vox


def shell(vox, test, fn):
    """A strap: one extra layer over the surface where `test` is true (not under the floor)."""
    new = {}
    for (i, j, k) in vox:
        if test(i, j, k):
            for a, b, c in [(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1)]:
                p = (i + a, j + b, k + c)
                if p not in vox and test(*p):
                    new[p] = fn(*p)
    vox.update(new)


def outside(w, d):
    """True outside a box: keeps straps out of the hollow."""
    return lambda i, j: i < -w + 2 or i >= w - 2 or j < -d + 2 or j >= d - 2


def lump(vox, center, radii, fn):
    """A round lump that grows out of what is already there."""
    extra = {}
    ellipsoid(extra, center, radii, fn)
    for p, c in extra.items():
        if p[2] >= 0:
            vox.setdefault(p, c)


def finish(body, lid, hinge):
    for p in lid:
        body.pop(p, None)
    for p in [p for p in body if p[2] < 0]:
        del body[p]
    return {"Body": (body, (0, 0, 0)), "Lid": (lid, hinge)}


def stamp(vox, rows, i0, j, top, colors, depth=1):
    """Draws a picture (rows of letters, top first) in front of plane j."""
    for r, row in enumerate(rows):
        for c, letter in enumerate(row):
            if letter in colors:
                for n in range(depth):
                    vox[(i0 + c, j + n, top - r)] = colors[letter]


SKULL = (".wwwwww.", "wwwwwwww", "wkkwwkkw", "wkkwwkkw", "wwwkkwww", ".wwwwww.", ".wkwwkw.")
CLAW = ("...oo...o.", "..ooo..oo.", ".oooo..ooo", ".rrrr..rrr", ".rrrrr.rrr", ".rrrrrrrrr", "..rrrrrrr.", "...ddddd..", "....ddd...", "....ddd...")


# --- 1. Krabbeneiland: driftwood, shells and the claws of a crab -----------------------------------
def driftwood():
    body = hollow(boards(CH_DRIFT_LIGHT, CH_DRIFT, CH_DRIFT_DARK, CH_DRIFT_SEAM), CH_DRIFT_SEAM)
    lid = {}
    box(lid, -13, 12, -9, 8, 11, 12, boards(CH_DRIFT_LIGHT, CH_DRIFT_LIGHT, CH_DRIFT, CH_DRIFT_SEAM, 9, 13))
    box(lid, -11, 11, -7, 6, 13, 13, boards(CH_DRIFT, CH_DRIFT_LIGHT, CH_DRIFT, CH_DRIFT_SEAM, 9, 9))
    for i in (-13, 11):  # crooked posts
        for n, j in enumerate((-9, 7)):
            box(body, i, i + 1, j, j + 1, 0, 10 - n, CH_DRIFT_DARK)
    shell(body, lambda i, j, k: 4 <= k <= 5 and outside(12, 8)(i, j), lambda i, j, k: CH_ROPE if (i + j + k) % 3 else CH_ROPE_DARK)
    for k in range(6):  # a scallop as lock
        w = (2, 4, 5, 5, 4, 2)[k]
        for i in range(-w, w):
            lid[(i, -10, 9 + k)] = CH_SHELL if i % 2 else CH_SHELL_PINK
    box(lid, -1, 0, -11, -10, 8, 9, CH_SHELL_PINK)
    for s in (-1, 1):  # a claw on either side of the lid
        for r, row in enumerate(CLAW):
            for c, letter in enumerate(row):
                if letter != ".":
                    i = 3 + c if s > 0 else -4 - c
                    for j in range(-4 + (r < 3), 1 - (r < 3)):
                        lid[(i, j, 23 - r)] = {"o": CH_CRAB_LIGHT, "r": CH_CRAB, "d": CH_CRAB_DARK}[letter]
    star = {}  # a starfish on the front
    for n in range(5):
        a = math.radians(90 + n * 72)
        tube(star, [(7.5, -8.6, 6, 1.2), (7.5 + 3 * math.cos(a), -8.6, 6 + 3 * math.sin(a), .8)], lambda i, j, k: CH_STAR)
    body.update({p: c for p, c in star.items() if p[1] < -8})
    lump(body, (-9, -9, 1.5), (2.4, 1.8, 1.8), lambda i, j, k: CH_SHELL if (i + k) % 3 else CH_SHELL_PINK)
    lump(body, (-13.5, -3, 1.5), (1.8, 2.4, 1.8), lambda i, j, k: CH_CRAB_LIGHT if (j + k) % 3 else CH_SHELL)
    for i, l in ((-8, 4), (-7, 7), (-6, 5)):
        hang(body, i, -9, 10, l, CH_WEED)
    return finish(body, lid, (0, 9, 11))


# --- 2. Meeuwenrots: a nest of twigs with feathers -------------------------------------------------
def nest():
    body, lid = {}, {}
    loft(body, [(0, 0, 0, 9, 7), (4, 0, 0, 12.5, 9), (10, 0, 0, 13.5, 10)], lambda i, j, k: CH_TWIG_DARK)
    for (i, j, k) in list(body):
        if k > 3 and ((i + .5) / 10) ** 2 + ((j + .5) / 6.6) ** 2 < 1:
            del body[(i, j, k)]
    shades = (CH_TWIG, CH_TWIG_LIGHT, CH_TWIG, CH_TWIG_GREY)
    for n in range(60):  # twigs wound around it
        a, k = kit.rng.uniform(0, 6.28), kit.rng.uniform(0, 10)
        span, rise, c = kit.rng.uniform(.5, 1), kit.rng.uniform(-2.5, 2.5), shades[n % 4]
        for s in range(25):
            b, kk = a + span * s / 24, min(11, max(0, k + rise * s / 24))
            r = (9.4 + kk * .87 if kk < 4 else 12.9 + (kk - 4) * .17) + (1.4 if s in (0, 24) else .5)
            body[(math.floor(r * math.cos(b)), math.floor(r * .74 * math.sin(b)), round(kk))] = c
    loft(lid, [(12, 0, 0, 13, 9.6), (14, 0, 0, 11.6, 8.6), (16, 0, 0, 8, 6), (17, 0, 0, 5, 4)], lambda i, j, k: CH_TWIG_DARK)
    for n in range(90):
        a, b0 = kit.rng.uniform(0, 6.28), kit.rng.uniform(.25, 1)
        turn, c = kit.rng.uniform(-.9, .9), shades[n % 4]
        for s in range(21):
            r, b = b0 * (1 - s / 36), a + turn * s / 20
            lid[(math.floor(13.4 * r * math.cos(b)), math.floor(9.8 * r * math.sin(b)), 12 + round(6 * math.sqrt(1 - min(1, r) ** 2)))] = c
    for x, y, z in ((-3, -1.5, 19), (3, -2, 19), (0, 2.5, 19.4)):  # eggs on top
        ellipsoid(lid, (x, y, z), (2.3, 2.1, 2.9), lambda i, j, k: CH_EGG_SPOT if (i * 7 + j * 5 + k * 3) % 11 == 0 else CH_EGG)
    for s, j, lean in ((-1, 2, 4), (1, 3, 5), (1, -5, 3), (-1, -5, 2)):  # feathers
        for n in range(11):
            i = round(s * (9 + lean * n / 10))
            w = 1 if 2 < n < 9 else 0
            for jj in range(j - w, j + w + 1):
                lid[(i, jj, 13 + n)] = CH_FEATHER_DARK if n > 8 else (CH_FEATHER_GREY if jj == j else CH_FEATHER)
    box(lid, -2, 1, -12, -10, 9, 13, CH_BRASS)
    box(lid, -1, 0, -12, -12, 10, 11, CH_BLACK)
    return finish(body, lid, (0, 9, 12))


# --- 3. Mangrovemoeras: roots and moss -------------------------------------------------------------
def roots():
    bark = lambda i, j, k: CH_ROOT_DARK if (i + j + k // 4) % 4 == 0 else (CH_ROOT_LIGHT if (i + j) % 7 == 0 else CH_ROOT)
    body = hollow(bark, CH_ROOT_DARK, 11, 7)
    root = lambda i, j, k: CH_ROOT_LIGHT if (i * 3 + k) % 5 == 0 else CH_ROOT
    for i, j, di, dj in ((-11, -7, -3, -3), (10, -7, 4, -2), (-11, 6, -3, 2), (10, 6, 3, 3), (-4, -8, -2, -3), (5, -8, 1, -3)):
        tube(body, [(i, j, 11, 1.2), (i + di * .4, j + dj * .4, 5, 1.5), (i + di, j + dj, 1, 1.5)], root)
    lid = arch(bark, CH_ROOT_DARK, 12, 8, 11, 6, 3)
    shell(lid, lambda i, j, k: k > 12 + round(math.sin(i * .9) + math.sin(j * 1.3 + i)), blotches(CH_MOSS_LIGHT, CH_MOSS, CH_MOSS_DARK, 2))
    for i, l in ((-11, 5), (-9, 3), (-7, 6), (-5, 3), (4, 4), (6, 2), (8, 5), (10, 3)):  # moss hangs down
        hang(lid, i, -9, 13, l, CH_MOSS)
        hang(lid, i + 1, -9, 13, l - 1, CH_MOSS_DARK)
    for i, j, h, r in ((-7, -2, 4, 2.8), (-10, 1, 2, 2), (6, 1, 3, 2.4)):  # toadstools
        box(lid, i, i, j, j, 16, 17 + h, CH_BONE)
        ellipsoid(lid, (i + .5, j + .5, 17 + h), (r, r, r * .7), lambda a, b, c: CH_BONE if (a * 3 + b * 5) % 7 == 0 else CH_TOAD)
    tube(lid, [(-12, -9.5, 11, 1.3), (-4, -10, 12.5, 1.3), (3, -10, 10.5, 1.3), (12, -9.5, 12, 1.3)], root)
    ellipsoid(lid, (0, -10.5, 11), (2.6, 1.8, 2.6), lambda i, j, k: CH_SWAMP_GLOW)  # a glowing knot as lock
    return finish(body, lid, (0, 8, 11))


# --- 4. Scheepswrakbaai: a ship's chest with an anchor -----------------------------------------------
def ship():
    wood = boards(CH_OAK_LIGHT, CH_OAK, CH_OAK_DARK, CH_OAK_SEAM)
    iron = lambda i, j, k: CH_RUST if (i * 5 + j * 3 + k * 7) % 11 == 0 else CH_IRON
    body, lid = hollow(wood, CH_OAK_SEAM), arch(wood, CH_OAK_SEAM)
    near = outside(12, 8)
    strap = lambda i, j, k: abs(i + .5) in (7.5, 8.5) or i < -11 or i > 10
    shell(body, lambda i, j, k: strap(i, j, k) and near(i, j) and k < 11, iron)
    shell(lid, strap, iron)
    shell(body, lambda i, j, k: k < 2 and near(i, j), lambda i, j, k: CH_IRON_DARK)
    rope = lambda i, j, k: CH_ROPE if (i + j + k) % 3 else CH_ROPE_DARK
    for s in (-1, 1):  # rope handles
        tube(body, [(13 * s, -4, 8, .9), (15 * s, -2, 5, .9), (15 * s, 2, 5, .9), (13 * s, 4, 8, .9)], rope)
    anchor, steel = {}, lambda i, j, k: CH_IRON_LIGHT
    tube(anchor, [(0, -10.4, 2, 1), (0, -10.4, 12, 1)], steel)
    tube(anchor, [(-5, -10.4, 5, .9), (-3, -10.4, 2, 1), (0, -10.4, 1, 1), (3, -10.4, 2, 1), (5, -10.4, 5, .9)], steel)
    tube(anchor, [(-3, -10.4, 10, .9), (3, -10.4, 10, .9)], steel)
    for n in range(12):
        a = n * math.pi / 6
        anchor[(math.floor(1.9 * math.cos(a)), -11, math.floor(14 + 1.9 * math.sin(a)))] = CH_IRON_LIGHT
    lid.update(anchor)
    for x in (-3, 2):  # rope over the lid
        for p in [p for p in lid if p[0] == x and (p[0], p[1], p[2] + 1) not in lid and p[1] > -8]:
            for q in (0, 1):
                lid[(x + q, p[1], p[2] + 1)] = rope(x, p[1], p[2])
    lump(lid, (-9, 1, 17), (2.2, 2.2, 1.6), lambda i, j, k: CH_SHELL)
    lump(body, (11, -9, 1.6), (2, 1.6, 1.8), lambda i, j, k: CH_SHELL if (i + k) % 2 else CH_IRON_LIGHT)
    return finish(body, lid, (0, 8, 11))


# --- 5. Spookschipkust: a coffin with ghost light ----------------------------------------------------
def coffin():
    def half(i):  # the outline: widest at the shoulders
        return round(5 + (i + 14) * 4 / 18 if i < 4 else 9 - (i - 4) * 3 / 11)
    wood = lambda i, j, k: CH_COFFIN_SEAM if k in (3, 7) or (j + 30) % 5 == 0 and k > 10 else (CH_COFFIN_LIGHT if (i + 40) // 9 % 3 == 0 else CH_COFFIN)
    body, lid = {}, {}
    for i in range(-14, 15):
        h = half(i)
        for j in range(-h, h):
            rim = j in (-h, h - 1) or i in (-14, 14)
            for k in range(0, 11):
                if k < 2 or j < -h + 2 or j >= h - 2 or abs(i) > 12:
                    body[(i, j, k)] = CH_SOUL_GLOW if rim and k == 10 else (wood(i, j, k) if rim or k < 2 else CH_COFFIN_SEAM)
        for j in range(-h - 1, h + 1):
            lid[(i, j, 11)] = CH_COFFIN_SEAM if -h < j < h - 1 else CH_SILVER_DARK
            lid[(i, j, 12)] = CH_SILVER_DARK if j in (-h - 1, h) or i in (-14, 14) else wood(i, j, 12)
        for j in range(-h + 2, h - 2):
            if abs(i) < 13:
                lid[(i, j, 13)] = wood(i, j, 12)
    box(lid, -9, 10, -1, 0, 14, 14, CH_SILVER)  # a cross on the lid
    box(lid, 3, 4, -5, 4, 14, 14, CH_SILVER)
    front = -half(0) - 2
    stamp(lid, SKULL, -4, front, 12, {"w": CH_BONE, "k": CH_BLACK}, 2)
    for i in (-3, -2, 1, 2):
        for k in (9, 10):
            lid[(i, front, k)] = CH_SOUL_GLOW
    for s in (-1, 1):  # feet
        for j in (-5, 5):
            box(body, 10 * s - 1, 10 * s, j - 1, j, 0, 1, CH_SILVER_DARK)
    for i, j in ((-11, 0), (12, 0)):  # candles
        box(lid, i - 1, i, j - 1, j, 14, 17, CH_BONE)
        box(lid, i - 1, i, j - 1, j, 18, 19, CH_SOUL_GLOW)
        lid[(i, j, 20)] = CH_SOUL_GLOW
    return finish(body, lid, (0, 9, 11))


# --- 6. Mijneneiland: a mine cart full of crystals ----------------------------------------------------
def minecart():
    iron = lambda i, j, k: CH_RUST if math.sin(i * .8) + math.sin(k * .9 + j) > 1.2 else (CH_IRON_DARK if i % 8 == 0 else CH_IRON)
    body = {}
    for k in range(4, 14):
        w, d = 9 + (k - 4) // 3, 6 + (k - 4) // 4
        for i in range(-w, w):
            for j in range(-d, d):
                if k < 6 or i < -w + 2 or i >= w - 2 or j < -d + 2 or j >= d - 2:
                    body[(i, j, k)] = CH_IRON_LIGHT if k > 11 else iron(i, j, k)
    shell(body, lambda i, j, k: k in (12, 13) and (abs(i + .5) > 10 or abs(j + .5) > 6), lambda i, j, k: CH_IRON_LIGHT)
    box(body, -10, 9, -5, 4, 3, 3, CH_OAK_DARK)
    for i0 in (-6, 5):  # wheels
        for j0 in (-8, 6):
            for i in range(-4, 4):
                for k in range(-4, 4):
                    r = math.hypot(i + .5, k + .5)
                    if r < 4:
                        box(body, i0 + i, i0 + i, j0, j0 + 1, 4 + k, 4 + k, CH_IRON_LIGHT if r < 1.3 else (CH_IRON_DARK if r > 2.9 else CH_RUST))
    for i in (-9, 8):  # rivets
        for k in (7, 10):
            body[(i, -7 - (k - 4) // 4, k)] = CH_BRASS
    stamp(body, ("..yy..", ".ykky.", "yyyyyy", "yykkyy", "yyyyyy"), -3, -9, 12, {"y": CH_BRASS, "k": CH_BLACK})
    lid = {}  # the load: ore and crystals
    loft(lid, [(14, 0, 0, 11, 7), (16, 0, 0, 9, 5.6), (18, -1, 0, 4, 3)], blotches(CH_ORE_LIGHT, CH_ORE, CH_ORE_DARK, 1.8), 3)
    speckle(lid, CH_BRASS, .03)
    for base, tip, w in (((0, 0, 15), (1, -1, 27), 2.2), ((-5, -1, 15), (-8, -3, 23), 1.8), ((5, 0, 15), (9, -2, 22), 1.8),
                         ((3, -4, 15), (4, -7, 20), 1.3), ((-2, -4, 15), (-3, -7, 19), 1.2), ((-3, 3, 15), (-5, 5, 22), 1.5)):
        crystal(lid, base, tip, w, lambda i, j, k: CH_GEM_GLOW)
    for base, tip in (((-8, 2, 15), (-11, 3, 19)), ((8, 3, 15), (10, 4, 20)), ((-6, -5, 14), (-8, -8, 18))):
        crystal(lid, base, tip, 1.3, lambda i, j, k: CH_AMETHYST)
    return finish(body, lid, (0, 8, 14))


# --- 7. IJsschots: ice under a layer of snow ------------------------------------------------------------
def ice():
    def block(i, j, k):
        if k % 6 == 5 or (i + k // 6 * 4 + 40) % 8 == 0:
            return CH_ICE_LIGHT
        return CH_ICE_DARK if (i + j + k * 2 + 60) % 13 < 3 else CH_ICE
    body, lid = hollow(block, CH_ICE_DEEP), arch(block, CH_ICE_DEEP, 12, 8, 11, 6, 3)
    snow = lambda i, j, k: CH_SNOW_SHADE if (i * 3 + j * 5) % 9 == 0 else CH_SNOW
    shell(lid, lambda i, j, k: k > 13 + round(.8 * math.sin(i * .7) + .6 * math.sin(i * 1.9)), snow)
    lump(lid, (-4, 0, 17), (7, 5, 2.4), snow)
    lump(lid, (6, 1, 17), (5, 4, 1.8), snow)
    for i, l in ((-12, 5), (-10, 3), (-8, 6), (-6, 2), (5, 3), (7, 6), (9, 4), (11, 5)):  # icicles
        box(lid, i, i, -9, -9, 14 - l, 14, CH_ICE_LIGHT)
        box(lid, i + 1, i + 1, -9, -9, 14 - l // 2, 14, CH_ICE_LIGHT)
    for s in range(-4, 5):  # a snowflake as lock
        for x, z in ((s, 0), (0, s), (s, s), (s, -s)):
            if abs(s) < 4 or x == 0 or z == 0:
                lid[(x, -10, 11 + z)] = CH_FROST_GLOW
    for a, b in ((3, 1), (1, 3)):
        for s, t in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
            lid[(a * s, -10, 11 + b * t)] = CH_SNOW
    for i, j, h in ((-12, -7, 7), (12, -6, 9), (-13, 4, 9), (12, 6, 6)):  # crystals at the corners
        crystal(body, (i, j, 0), (i * 1.2, j * 1.15, h), 1.8, lambda a, b, c: CH_ICE_LIGHT if a % 2 else CH_ICE)
    for i, r in ((-7, 2.4), (3, 3), (10, 2)):
        lump(body, (i, -9, 0), (r * 1.4, 1.6, r * .7), snow)
    return finish(body, lid, (0, 8, 11))


# --- 8. Pirateneiland: red and gold, with a skull ------------------------------------------------------
def pirate():
    wood = boards(CH_RED_LIGHT, CH_RED, CH_RED, CH_RED_DARK)
    gold = lambda i, j, k: CH_GOLD_DARK if (i * 5 + j * 3 + k * 7) % 17 == 0 else CH_GOLD
    body, lid = hollow(wood, CH_OAK_SEAM), arch(wood, CH_OAK_SEAM, 12, 8, 11, 8, 3)
    near = outside(12, 8)
    strap = lambda i: abs(i + .5) in (6.5, 7.5) or i < -10 or i > 9
    shell(body, lambda i, j, k: (strap(i) or k < 2 or k > 9) and near(i, j) and k < 11, gold)
    shell(lid, lambda i, j, k: strap(i) or k < 12, gold)
    stamp(lid, SKULL, -4, -11, 16, {"w": CH_BONE, "k": CH_BLACK}, 2)
    bones = {}
    for s in (-1, 1):
        tube(bones, [(-4.5 * s, -9.6, 3, 1), (4.5 * s, -9.6, 7, 1)], lambda i, j, k: CH_BONE)
        for e in (-1, 1):
            ellipsoid(bones, (5 * s * e, -9.6, 5 + 2.5 * e), (1.5, 1.2, 1.5), lambda i, j, k: CH_BONE)
    body.update({p: c for p, c in bones.items() if p[1] < -8})
    for i in (-12, 10):
        box(body, i, i + 1, -10, -10, 5, 6, CH_RUBY)
        box(lid, i, i + 1, -10, -10, 12, 13, CH_RUBY)
    for i, j, n in ((-15, -6, 3), (-11, -11, 2), (9, -12, 2), (15, -7, 4), (16, -3, 2), (-16, -2, 2), (5, -12, 1)):  # coins
        for k in range(n):
            for a in range(-2, 2):
                for b in range(-2, 2):
                    if (a, b) not in ((-2, -2), (-2, 1), (1, -2), (1, 1)):
                        body.setdefault((i + a, j + b, k), CH_GOLD_LIGHT if k % 2 == 0 else CH_GOLD_DARK)
    return finish(body, lid, (0, 8, 11))


# --- 9. Kwallenlagune: a glowing jellyfish around a glass box -------------------------------------------
def jellyfish():
    body = {}
    box(body, -11, 10, -7, 6, 0, 2, boards(CH_BRASS, CH_BRASS, CH_BRASS_DARK, CH_BRASS_DARK, 9, 8))
    box(body, -10, 9, -6, 5, 3, 11, lambda i, j, k: CH_GLASS_LIGHT if (i - k + 60) % 14 in (0, 1, 2) else CH_GLASS)
    for p in [p for p in body if -9 < p[0] < 8 and -5 < p[1] < 4 and p[2] > 3]:
        del body[p]
    for i in (-11, 10):
        for j in (-7, 6):
            box(body, i, i, j, j, 3, 11, CH_BRASS)
    for i, h, c in ((-7, 5, CH_CORAL), (-5, 3, CH_CORAL), (5, 6, CH_CORAL), (7, 3, CH_CORAL), (2, 3, CH_WEED), (-2, 5, CH_WEED)):  # a little reef
        box(body, i, i, -7, -7, 3, 3 + h, c)
        box(body, i - 1, i - 1, -7, -7, 3, 1 + h, c)
    lid = {}
    bell = lambda i, j, k: CH_JELLY_LIGHT if k > 21 or (i + j * 2 + 60) % 7 == 0 else (CH_JELLY_DARK if k < 14 else CH_JELLY)
    loft(lid, [(12, 0, 0, 14, 10.4), (14, 0, 0, 13.4, 10), (18, 0, 0, 11, 8.4), (21, 0, 0, 7.6, 6), (23, 0, 0, 4, 3.4)], bell)
    for n in range(120):  # the glowing hem
        a = n * math.pi / 60
        box(lid, round(13.4 * math.cos(a)), round(13.4 * math.cos(a)), round(9.8 * math.sin(a)), round(9.8 * math.sin(a)), 11, 12, CH_JELLY_GLOW)
    for spot in ((-7, -6, 18), (-2, -8, 17), (4, -7, 18), (8, -4, 18), (0, -5, 21), (-9, 0, 19), (9, 2, 19), (1, 5, 21)):
        for p in [p for p in lid if math.dist(p, spot) < 1.8]:
            lid[p] = CH_JELLY_GLOW
    lengths = (8, 11, 6, 9, 11, 7, 10, 8, 9, 10, 9, 8, 10)
    for n, (x, y) in enumerate(((-12, -5), (-9, -8), (-4, -10), (1, -10), (6, -9), (10, -7), (13, -3), (13, 3), (-13, 1), (-11, 6), (9, 8), (0, 10), (-6, 9))):
        for s in range(lengths[n]):  # tentacles
            i = math.floor(x + math.sin(s * .8 + n) * .9)
            box(lid, i, i + 1, y, y, 10 - s, 10 - s, CH_JELLY_GLOW if s % 4 == 3 else CH_JELLY_LIGHT)
    return finish(body, lid, (0, 9, 12))


# --- 10. Vervallen havenstad: a rusty safe from the sewer ------------------------------------------------
def safe():
    steel = blotches(CH_STEEL_LIGHT, CH_STEEL, CH_RUST, 2.4)
    body = hollow(steel, CH_IRON_DARK, 11, 8, 15)
    near = outside(11, 8)
    shell(body, lambda i, j, k: near(i, j) and k < 15 and (abs(i + .5) > 9 or k < 2 or k > 12), lambda i, j, k: CH_IRON_DARK)
    box(body, -8, 7, -9, -9, 3, 11, lambda i, j, k: CH_RUST_LIGHT if i in (-8, 7) or k in (3, 11) else steel(i, j, k))
    for i in (-11, 10):
        for k in (1, 7, 13):
            body[(i, -10, k)] = CH_BRASS
    for n in range(60):  # the wheel on the door
        a = n * math.pi / 30
        body[(math.floor(3.6 * math.cos(a)), -11, math.floor(7.5 + 3.6 * math.sin(a)))] = CH_BRASS
    for r in range(-5, 5):
        for x, z in ((r, 0), (r, -1), (0, r), (-1, r)):
            body.setdefault((x, -11, 7 + z + (1 if r == z else 0)), CH_BRASS_DARK)
    box(body, -1, 0, -12, -10, 7, 8, CH_BRASS)
    lid = {}
    box(lid, -12, 11, -9, 8, 15, 17, steel)
    box(lid, -10, 9, -7, 6, 18, 18, CH_IRON)
    shell(lid, lambda i, j, k: k == 16 and (abs(i + .5) > 11 or abs(j + .5) > 8), lambda i, j, k: CH_RUST_LIGHT)
    slime = lambda i, j, k: CH_SLIME_LIGHT if (i * 3 + j * 5 + k) % 8 == 0 else CH_SLIME
    ellipsoid(lid, (4, -3, 18.5), (7, 5.5, 2), slime, lambda i, j, k: k > 17)
    ellipsoid(lid, (-7, 2, 18.5), (4, 4, 1.6), slime, lambda i, j, k: k > 17)
    for i, l in ((-2, 4), (0, 7), (2, 5), (4, 9), (6, 6), (8, 12), (-9, 5), (-11, 9)):  # slime runs down
        box(lid, i, i + 1, -11, -3, 18, 18, slime)
        for n in range(l):
            box(lid, i, i + 1, -11, -11, 17 - n, 17 - n, CH_SLIME_GLOW if n > l - 3 else slime(i, 0, n))
    tube(lid, [(-6, 4, 18, 1.6), (-6, 4, 23, 1.6), (-10, 2, 23.5, 1.6)], lambda i, j, k: CH_RUST if (i + k) % 5 == 0 else CH_STEEL)  # a pipe
    return finish(body, lid, (0, 8, 15))


# --- 11. Paddenstoelenwoud: a purple mushroom ----------------------------------------------------------------
def mushroom():
    flesh = lambda i, j, k: CH_STEM_DARK if (i * 2 + j * 3) % 9 == 0 else (CH_STEM_LIGHT if (i + j) % 5 == 0 else CH_STEM)
    body = {}
    loft(body, [(0, 0, 0, 11, 8.4), (3, 0, 0, 9.4, 7.4), (11, 0, 0, 8.4, 6.6)], flesh, 2.6)
    for p in [p for p in body if p[2] > 2 and ((p[0] + .5) / 6.4) ** 2 + ((p[1] + .5) / 4.8) ** 2 < 1]:
        del body[p]
    for n in range(90):  # a torn ring around the stalk
        a = n * math.pi / 45
        for r in (0, 1):
            body[(math.floor((9 + r) * math.cos(a)), math.floor((7 + r) * math.sin(a)), 9 - r - (n // 3 % 4 == 0))] = CH_STEM_LIGHT
    cap = lambda i, j, k: CH_CAP_LIGHT if k > 20 else (CH_CAP_DARK if k < 14 else CH_CAP)
    lid = {}
    loft(lid, [(12, 0, 0, 15, 11.4), (13, 0, 0, 15.6, 12), (17, 0, 0, 13.6, 10.4), (21, 0, 0, 9.4, 7.4), (23, 0, 0, 5, 4)], cap)
    for p in [p for p in lid if p[2] == 12]:
        lid[p] = CH_GILL if round(math.atan2(p[1], p[0]) * 9) % 2 else CH_STEM_DARK
    for *spot, r in ((-8, -8, 17, 2.6), (0, -11, 15, 2), (7, -8, 18, 2.4), (-1, -5, 22, 2.6), (12, -3, 16, 2), (-13, 0, 16, 2.2), (6, 5, 21, 2.4), (-7, 6, 20, 2.4), (0, 10, 17, 2.4)):
        for p in [p for p in lid if math.dist(p, spot) < r]:
            lid[p] = CH_SPORE_GLOW
    for i, j, h, r in ((-11, -8, 5, 3), (-14, -4, 3, 2.4), (11, -8, 4, 2.8)):  # small ones at its foot
        box(body, i - 1, i, j - 1, j, 0, h, CH_STEM)
        ellipsoid(body, (i, j, h + .5), (r, r, r * .75), lambda a, b, c: CH_CAP_LIGHT if c > h + 1 else CH_CAP, lambda a, b, c: c >= h)
    box(body, -2, 1, -9, -8, 3, 7, CH_BRASS)  # the lock
    box(body, -1, 0, -10, -10, 5, 6, CH_BLACK)
    body[(-1, -10, 4)] = body[(0, -10, 4)] = CH_BLACK
    return finish(body, lid, (0, 9, 12))


# --- 12. Stormklif: copper with lightning rods ------------------------------------------------------------------
def copper():
    def plate(i, j, k):
        if (i + 60) % 8 == 0 or (k + 1) % 6 == 0:
            return CH_COPPER_DARK
        if math.sin(i * .7 + k * .5) + math.sin(j * .9 + 1) > 1.35:
            return CH_PATINA
        return CH_COPPER_LIGHT if (i - k + 60) % 8 in (2, 3) else CH_COPPER
    body, lid = hollow(plate, CH_COPPER_DARK), arch(plate, CH_COPPER_DARK, 12, 8, 11, 5, 3)
    near = outside(12, 8)
    shell(body, lambda i, j, k: near(i, j) and (k < 2 or k > 8) and k < 11, lambda i, j, k: CH_IRON_DARK if (i + j) % 4 else CH_BRASS)
    for s in (-1, 1):  # rods: a coil with a ball
        x = 8 * s
        for k in range(14, 21):
            r = 2.6 if k % 2 else 1.6
            ellipsoid(lid, (x, 0, k + .5), (r, r, .6), lambda i, j, k: CH_COPPER_LIGHT if k % 2 else CH_IRON_DARK)
        box(lid, x - 1, x, -1, 0, 21, 25, CH_IRON_LIGHT)
        ellipsoid(lid, (x, 0, 26.5), (2, 2, 2), lambda i, j, k: CH_VOLT_GLOW)
        tube(body, [(13 * s, -4, 3, 1), (14.5 * s, -1, 7, 1), (13.5 * s, 3, 9, 1)], lambda i, j, k: CH_IRON_DARK)
        box(body, 13 * s - 1, 13 * s, -6, -3, 2, 4, CH_BRASS)
    spark = [(-7, 26), (-5, 28), (-3, 25), (-1, 28), (1, 25), (3, 28), (5, 25), (7, 26)]
    for (a, ka), (b, kb) in zip(spark, spark[1:]):  # lightning between the balls
        for n in range(7):
            lid[(math.floor(a + (b - a) * n / 6), -1, math.floor(ka + (kb - ka) * n / 6))] = CH_VOLT_GLOW
    box(lid, -4, 3, -11, -9, 8, 14, CH_IRON)  # the lock: a fuse box with a bolt
    stamp(lid, ("...yy.", "..yy..", ".yyyy.", "...yy.", "..yy.."), -3, -12, 13, {"y": CH_VOLT_GLOW})
    return finish(body, lid, (0, 8, 11))


# --- 13. Lavakust: black stone with lava in the cracks --------------------------------------------------------------
def lava():
    stone = blotches(CH_BASALT_LIGHT, CH_BASALT, CH_BASALT_DARK, 2.2)
    body, lid = hollow(stone, CH_BASALT_DARK), arch(stone, CH_BASALT_DARK, 12, 8, 11, 7, 4)
    near = outside(12, 8)
    shell(body, lambda i, j, k: near(i, j) and (k < 3 or abs(i + .5) > 9) and k < 11, stone)
    shell(lid, lambda i, j, k: abs(i + .5) > 9 or k < 12, stone)
    cracks(body, CH_MAGMA_GLOW, 13, 11, lambda i, j, k: (j < -7 or abs(i + .5) > 11 or j > 6) and k > 1)
    cracks(lid, CH_MAGMA_GLOW, 14, 11, lambda i, j, k: k > 11)
    for base, tip in (((-11, 0, 14), (-14, 1, 24)), ((10, 0, 14), (13, 1, 24)), ((-7, 5, 14), (-8, 8, 22)), ((6, 5, 14), (7, 8, 22))):  # spikes
        crystal(lid, base, tip, 2, lambda i, j, k: CH_MAGMA_GLOW if k > tip[2] - 3 else CH_BASALT_DARK)
    stamp(lid, ("...oo...", "..oooo..", ".ooyyoo.", ".oyyyyo.", ".oyyyyo.", "..oyyo.."), -4, -11, 14, {"o": CH_MAGMA_GLOW, "y": CH_FLAME_GLOW}, 2)
    for i, j, r in ((-9, -10, 2), (9, -10, 2.4), (14, -2, 2), (-14, 2, 2.2)):
        lump(body, (i, j, .6), (r * 1.2, r, r), stone)
    return finish(body, lid, (0, 8, 11))


# --- 14. Mistarchipel: silver in a cloud of mist ------------------------------------------------------------------------
def silver():
    def plate(i, j, k):
        v = math.sin(i * .55 + math.sin(k * .7) * 1.4)
        return CH_SILVER_DARK if v > .86 else (CH_SILVER_LIGHT if (i - k + 60) % 11 < 2 else CH_SILVER)
    body, lid = hollow(plate, CH_NIGHT), arch(plate, CH_NIGHT, 12, 8, 11, 7, 3)
    near = outside(12, 8)
    trim = lambda i, j, k: CH_NIGHT_LIGHT if (i + j + k) % 5 else CH_SILVER_LIGHT
    shell(body, lambda i, j, k: near(i, j) and (k > 8 or abs(i + .5) > 10) and k < 11, trim)
    shell(lid, lambda i, j, k: abs(i + .5) > 10 or k < 12 or abs(i + .5) < 1, trim)
    for i in range(-5, 5):  # a moon as lock
        for k in range(-5, 5):
            if math.hypot(i + .5, k + .5) < 5:
                lid[(i, -10, 12 + k)] = CH_NIGHT
                if math.hypot(i + .5, k + .5) < 4.3 and math.hypot(i - 1.4, k - .6) > 3.2:
                    lid[(i, -11, 12 + k)] = CH_MOON_GLOW
    mist = lambda i, j, k: CH_MIST if (i * 2 + j * 3 + k * 5) % 7 else CH_MIST_LIGHT
    for x, y, r in ((-13, -7, 3), (-8, -10, 2.8), (-2, -10.5, 2.2), (4, -10, 2.8), (10, -9.5, 3.2), (15, -5, 2.6), (15, 2, 3), (12, 8, 2.8), (-15, 0, 2.8), (-13, 7, 2.8), (-4, 9.5, 2.6), (4, 9.5, 2.8)):
        lump(body, (x, y, .8), (r * 1.35, r, r * .9), mist)
    tube(body, [(-13, -8, 3, 1.4), (-15, -7, 7, 1.2), (-13, -8, 11, 1), (-15, -7, 14, .9)], mist)
    tube(body, [(13, -8, 3, 1.3), (15, -7, 6, 1.1), (14, -8, 10, .9)], mist)
    return finish(body, lid, (0, 8, 11))


# --- 15. De Laatste Haven: gold, with a lighthouse on it -------------------------------------------------------------------
def lighthouse():
    gold = lambda i, j, k: CH_GOLD_DARK if (k + 1) % 6 == 0 or (i + 60 + k // 6 * 4) % 8 == 0 else (CH_GOLD_LIGHT if (i - k + 60) % 8 in (3, 4) else CH_GOLD)
    white = lambda i, j, k: CH_WHITE_SHADE if (i + j) % 6 == 0 else CH_WHITE
    plain = lambda i, j, k: CH_GOLD
    body, lid = hollow(gold, CH_GOLD_DARK), {}
    near = outside(12, 8)
    shell(body, lambda i, j, k: near(i, j) and (k < 2 or abs(i + .5) > 10) and k < 11, white)
    for k, (w, d, fn) in enumerate(((13, 9, lambda i, j, k: CH_GOLD_DARK), (13, 9, white), (11, 7, plain), (9, 6, plain))):
        box(lid, -w, w - 1, -d, d - 1, 11 + k, 11 + k, fn)
    loft(lid, [(15, 0, 0, 4.8, 4.8), (25, 0, 0, 3.4, 3.4)], lambda i, j, k: CH_RED_LIGHT if (k - 15) // 3 % 2 else white(i, j, k))
    loft(lid, [(26, 0, 0, 4.8, 4.8), (26, 0, 0, 4.8, 4.8)], plain)
    loft(lid, [(27, 0, 0, 2.9, 2.9), (29, 0, 0, 2.9, 2.9)], lambda i, j, k: CH_LAMP_GLOW)
    loft(lid, [(30, 0, 0, 4, 4), (31, 0, 0, 3, 3), (32, 0, 0, 1.6, 1.6)], plain)
    box(lid, -1, 0, -5, -5, 15, 18, CH_NIGHT)  # its door and window
    box(lid, -1, 0, -4, -4, 22, 23, CH_NIGHT)
    for a in range(8):  # rays around the lock
        for r in range(2, 8):
            x, z = math.floor(r * math.cos(a * math.pi / 4)), math.floor(6 + r * .8 * math.sin(a * math.pi / 4))
            if 1 < z < 11:
                body[(x, -9, z)] = CH_WHITE
    for i in range(-3, 3):
        for k in range(-3, 3):
            r = math.hypot(i + .5, k + .5)
            if r < 3:
                body[(i, -10, 6 + k)] = CH_GOLD_LIGHT if r > 2 else CH_LAMP_GLOW
    sea = lambda i, j, k: CH_FOAM if k > 1 and (i + j) % 3 == 0 else CH_SEA
    for n in range(80):  # waves at its foot
        a = n * math.pi / 40
        lump(body, (15 * math.cos(a), 11 * math.sin(a), 0), (2, 2, 1.8 + math.sin(n * .9)), sea)
    return finish(body, lid, (0, 9, 11))


ROLES = [("ChestDriftwood", driftwood, VOXEL), ("ChestNest", nest, VOXEL), ("ChestRoots", roots, VOXEL), ("ChestShip", ship, VOXEL),
         ("ChestCoffin", coffin, VOXEL), ("ChestMinecart", minecart, VOXEL), ("ChestIce", ice, VOXEL), ("ChestPirate", pirate, VOXEL),
         ("ChestJellyfish", jellyfish, VOXEL), ("ChestSafe", safe, VOXEL), ("ChestMushroom", mushroom, VOXEL), ("ChestCopper", copper, VOXEL),
         ("ChestLava", lava, VOXEL), ("ChestSilver", silver, VOXEL), ("ChestLighthouse", lighthouse, VOXEL)]
