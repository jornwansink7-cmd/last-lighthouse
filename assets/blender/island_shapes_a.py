# The lobby island, block 1: nature (withered and in bloom), lanterns, the harbour, the workbench and
# the paths, each abandoned and restored. Front is -Y, Roblox x = -i. A model stands on its lowest voxel.
import math

import voxel_kit as kit
import smithy_shapes as smithy
from smithy_shapes import barrel, flagstones, masonry, slates, timber
from voxel_kit import box, ellipsoid, hang

globals().update(kit.COLORS)

WOOD = 0.4  # studs per voxel: buildings
TREE = 0.6
FINE = 0.3
ORIGIN = (0, 0, 0)


def one(vox):
    return {"Body": (vox, ORIGIN)}


def tube(vox, points, fn):
    """Like kit.tube, but thin branches, ropes and planks (radius under .95) stay in one piece."""
    if max(p[3] for p in points) >= .95 and min(p[3] for p in points) >= .95:
        return kit.tube(vox, points, fn)
    for a, b in zip(points, points[1:]):
        thick = max(a[3], b[3]) >= .95
        if thick:
            kit.tube(vox, [a, b], fn)
        steps = max(1, math.ceil(max(abs(a[n] - b[n]) for n in range(3)) * 2))
        last = None
        for s in range(steps + 1):
            p = tuple(math.floor(a[n] + (b[n] - a[n]) * s / steps) for n in range(3))
            if last and sum(abs(p[n] - last[n]) for n in range(3)) > 1:  # no loose corners
                q = last
                for n in (2, 0):
                    q = tuple(p[m] if m == n else q[m] for m in range(3))
                    vox[q] = fn(*q)
            vox[p] = fn(*p)
            last = p


def wave(i, j, k, size=1.0):
    """Smooth noise from -3 to 3: patches of colour instead of loose dots (fewer triangles)."""
    i, j, k = i // 2 * size, j // 2 * size, k // 2 * size
    return math.sin(i * 1.3 + k * .7) + math.sin(j * 1.1 - k * .9 + 1) + math.sin((i + j) * .8 + 2)


def patches(light, mid, dark, size=1.0):
    return lambda i, j, k: light if wave(i, j, k, size) > 1.1 else (dark if wave(i, j, k, size) < -1.1 else mid)


def old_wood(i, j, k):
    return IL_OLD_DARK if (i * 5 + j * 3 + k // 4) % 7 == 0 else (IL_OLD_LIGHT if (i + j * 2 + k // 5) % 5 == 0 else IL_OLD)


bark = lambda i, j, k: SM_TIMBER_DARK if (i * 3 + j * 5 + k // 4) % 4 == 0 else SM_TIMBER
dead_bark = lambda i, j, k: IL_OLD_DARK if (i * 3 + j * 5 + k // 4) % 4 == 0 else IL_OLD
rope = lambda i, j, k: IL_ROPE_DARK if (i + j + k) % 3 == 0 else IL_ROPE


# --- Nature --------------------------------------------------------------------------------------
def trunk(vox, fn):
    tube(vox, [(0, 0, 0, 1.9), (0, 0, 2, 1.4), (.6, .4, 7, 1.2), (0, 0, 12, 1.1)], fn)
    for a in (0, 2.1, 4.2):  # roots
        tube(vox, [(0, 0, 1, 1.1), (math.cos(a) * 3, math.sin(a) * 3, .4, .7)], fn)


BRANCHES = [(5.5, 1.5, 14), (-5, 2.5, 15), (1, -5, 14), (-1.5, 4.5, 17), (1, 0, 19)]


def tree_dead():
    vox = {}
    trunk(vox, dead_bark)
    for n, (i, j, k) in enumerate(BRANCHES):
        tube(vox, [(0, 0, 8 + n, 1), (i * .6, j * .6, k - 2, .75), (i, j, k, .6)], dead_bark)
        tube(vox, [(i * .6, j * .6, k - 2, .6), (i * .5 - j * .4, j * .5 + i * .4, k + 1, .55)], dead_bark)
    for i, j, k in ((5, 1, 13), (-5, 2, 14), (0, -5, 13)):  # a last bit of moss
        hang(vox, i, j, k, 3, SM_MOSS_DARK)
    return one({p: c for p, c in vox.items() if p[2] >= 0})


def tree():
    vox = {}
    trunk(vox, bark)
    leaf = patches(IL_LEAF_LIGHT, IL_LEAF, IL_LEAF_DARK, .8)
    for n, (i, j, k) in enumerate(BRANCHES):
        tube(vox, [(0, 0, 8 + n, 1), (i * .7, j * .7, k - 1, .8)], bark)
    for n, (i, j, k) in enumerate(BRANCHES):
        r = (4.4, 4.2, 4.2, 4.4, 4.6)[n]
        ellipsoid(vox, (i, j, k + 1), (r, r, r * .78), leaf)
    return one({p: c for p, c in vox.items() if p[2] >= 0})


def pine(dead):
    vox = {}
    tube(vox, [(0, 0, 0, 1.4), (0, 0, 10, 1.1), (0, 0, 17, 1), (0, 0, 24, .6)], dead_bark if dead else bark)
    green = patches(IL_PINE_LIGHT, IL_PINE, IL_PINE_DARK, 1.2)
    for n in range(5):
        k = 5 + n * 4
        r = 6 - n
        if dead:  # bare, drooping branches
            for a in range(4):
                t = a * math.tau / 4 + n * .8
                tube(vox, [(0, 0, k + 1, .6), (math.cos(t) * r * .9, math.sin(t) * r * .9, k - 1, .55)], dead_bark)
        else:
            for m in range(5):
                s = r * (1 - m * .17)
                for i in range(-8, 8):
                    for j in range(-8, 8):
                        d = abs(i + .5) + abs(j + .5) if n % 2 else max(abs(i + .5), abs(j + .5)) * 1.25
                        if math.hypot(i + .5, j + .5) <= s and d <= s * 1.35:
                            vox[(i, j, k + m)] = green(i, j, k + m)
    if not dead:
        box(vox, -1, 0, -1, 0, 24, 27, IL_PINE_LIGHT)
    return one({p: c for p, c in vox.items() if p[2] >= 0})


def bush(dead):
    vox = {}
    if dead:
        for n in range(11):
            a = n * 2.4
            tube(vox, [(0, 0, 0, .7), (math.cos(a) * 3, math.sin(a) * 3, 3 + n % 3, .6), (math.cos(a) * 4.4, math.sin(a) * 4.4, 4 + n % 4, .55)], dead_bark)
    else:
        leaf = patches(IL_LEAF_LIGHT, IL_LEAF, IL_LEAF_DARK)
        for i, j, k, r in ((0, 0, 3, 4.4), (4, 1, 2, 3.2), (-4, 1, 2, 3.4), (0, -3, 2, 3)):
            ellipsoid(vox, (i, j, k), (r, r, r * .9), leaf)
        top = {}
        for (i, j, k) in vox:
            top[(i, j)] = max(k, top.get((i, j), 0))
        for n, (i, j) in enumerate(sorted(top)):  # roses
            if (i * 7 + j * 11) % 13 == 0 and top[(i, j)] > 1:
                vox[(i, j, top[(i, j)] + 1)] = (IL_PINK, IL_WHITE, IL_PINK)[n % 3]
    return one({p: c for p, c in vox.items() if p[2] >= 0})


def grass(dry):
    vox = {}
    colours = (IL_DRY, IL_DRY_LIGHT, IL_OLD) if dry else (IL_LEAF, IL_LEAF_LIGHT, IL_LEAF_DARK)
    for n in range(22):
        a, r = n * 2.4, 1 + n * .3
        i, j = round(math.cos(a) * r), round(math.sin(a) * r)
        h = 2 + (n * 5) % 4
        c = colours[n % 3]
        for k in range(h):
            vox[(i + (1 if k > 2 and n % 2 else 0), j, k)] = c
    return one(vox)


def flowers(colours):
    vox = {}
    for n in range(17):
        a, r = n * 2.4, .6 + n ** .5 * 1.9
        i, j = round(math.cos(a) * r), round(math.sin(a) * r)
        h = 2 + (n * 3) % 3
        for k in range(h):
            vox[(i, j, k)] = IL_LEAF if n % 2 else IL_LEAF_DARK
        c = colours[n % len(colours)]
        for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            vox[(i + di, j + dj, h)] = c
        vox[(i, j, h)] = SM_BRASS
        vox[(i + 1, j, 0)] = IL_LEAF_LIGHT
    return one(vox)


def rock(points, moss):
    vox = {}
    stone = patches(SM_STONE_LIGHT, SM_STONE, SM_STONE_DARK, .5)
    for i, j, k, a, b, c in points:
        for x in range(round(i - a), round(i + a)):
            for y in range(round(j - b), round(j + b)):
                for z in range(0, round(k + c)):
                    # a box with its corners cut off: sharp stones
                    if abs(x + .5 - i) / a + abs(y + .5 - j) / b + max(0, z + .5 - k) / c * .8 < 1.45:
                        vox[(x, y, z)] = stone(x, y, z)
    top = {}
    for (x, y, z) in vox:
        top[(x, y)] = max(z, top.get((x, y), 0))
    for (x, y), z in top.items():
        if moss and wave(x, y, 0) > .2:
            vox[(x, y, z)] = SM_MOSS if wave(x, y, 5) > 0 else SM_MOSS_LIGHT
    return one(vox)


def driftwood():
    vox = {}
    tube(vox, [(-11, 0, 1.4, 1.5), (0, 1, 1.8, 1.7), (10, -1, 2.6, 1.2)], old_wood)
    tube(vox, [(3, 1, 2.5, .9), (6, 4, 6, .6)], old_wood)
    tube(vox, [(-5, 0, 2, .9), (-8, -4, 4, .6)], old_wood)
    for i in range(-9, 8, 4):
        box(vox, i, i + 1, 0, 1, 3, 3, SM_MOSS)
    return one({p: c for p, c in vox.items() if p[2] >= 0})


def wreckage():
    """A broken crate, half a barrel, planks and rope."""
    vox = {}
    for n in range(5):
        box(vox, -9, -2, -4 + n * 2, -4 + n * 2, 0, 5 - (n * 3) % 4, old_wood)
    box(vox, -9, -9, -4, 4, 0, 6, old_wood)
    box(vox, -10, -1, -5, -5, 2, 2, SM_RUST)
    for n in range(14):
        a = n * math.tau / 14
        i, j = round(6 + math.cos(a) * 3.6), round(2 + math.sin(a) * 3.6)
        box(vox, i, i, j, j, 0, 2 + (n * 5) % 6, IL_OLD if n % 2 else IL_OLD_DARK)
        vox[(i, j, 1)] = SM_RUST
    box(vox, 0, 10, -7, -6, 0, 0, old_wood)
    box(vox, -3, 3, -10, -9, 0, 0, old_wood)
    for n in range(12):
        a = n * math.tau / 12
        vox[(round(1 + math.cos(a) * 2.4), round(6 + math.sin(a) * 2.4), 0)] = rope(n, 0, 0)
    return one(vox)


def lantern(old):
    vox = {}
    metal, dark = (SM_RUST, SM_RUST_LIGHT) if old else (SM_IRON, SM_IRON_DARK)
    wood = old_wood if old else timber
    box(vox, -2, 1, -2, 1, 0, 1, SM_STONE_DARK)
    box(vox, -1, 0, -1, 0, 2, 18, wood)
    for k in (5, 16):
        box(vox, -2, 1, -2, 1, k, k, dark)
    box(vox, -2, 1, -2, 1, 19, 19, metal)
    box(vox, -2, 1, -2, 1, 20, 23, IL_LANTERN_GLOW)
    for i in (-3, 2):
        for j in (-3, 2):
            box(vox, i, i, j, j, 19, 24, metal)
    box(vox, -3, 2, -3, 2, 19, 19, metal)
    roof = metal if old else SM_COPPER
    box(vox, -3, 2, -3, 2, 24, 24, roof)
    box(vox, -2, 1, -2, 1, 25, 25, roof)
    box(vox, -1, 0, -1, 0, 26, 26, dark)
    if old:
        for i, j, k, h in ((-2, -2, 12, 9), (1, 0, 9, 8), (-2, 1, 18, 7)):
            hang(vox, i, j, k, h, SM_MOSS)
        vox[(2, -3, 22)] = SM_MOSS_LIGHT
    return one(vox)


# --- Boats ---------------------------------------------------------------------------------------
def hull(length, width, depth, fn, sheer=3):
    """An open hull, bow at -Y; hollow, with its floor at k=1. fn(i, j, k, edge)."""
    vox = {}
    half = length / 2
    for j in range(-math.ceil(half), math.ceil(half)):
        t = (j + .5) / half
        taper = 1 if t > -.1 else max(0, 1 - ((-t - .1) / .9) ** 2.2)
        rise = round(max(0, -t - .2) * sheer)
        for k in range(0, depth + rise + 1):
            w = width / 2 * taper * min(1, .62 + .38 * k / depth) - .01
            for i in range(-math.ceil(w), math.ceil(w)):
                x = abs(i + .5)
                if x > w:
                    continue
                wall = x > w - 1.1 or k <= 1 or j == math.ceil(half) - 1 or (taper < .35)
                if wall:
                    vox[(i, j, k)] = fn(i, j, k, k == depth + rise)
    return vox


def rowboat():
    """The keeper's own boat: old and patched, but it floats."""
    def wood(i, j, k, edge):
        if edge:
            return SM_TIMBER_DARK
        if k == 3 and -6 < j < 1:
            return SM_COPPER  # a patch
        return SM_TIMBER_LIGHT if k % 3 == 2 else (IL_OLD_LIGHT if (j // 5 + k // 3) % 4 == 0 else SM_TIMBER)
    vox = hull(30, 13, 6, wood)
    for j in (-5, 6):
        box(vox, -5, 4, j, j + 2, 4, 4, SM_TIMBER_LIGHT)
    for s in (-1, 1):  # oars
        tube(vox, [(4 * s, 9, 6, .6), (6 * s, 0, 7.4, .6), (8.5 * s, -9, 7, .6)], lambda i, j, k: SM_TIMBER_LIGHT)
        tube(vox, [(8.4 * s, -9, 7, 1), (9 * s, -13, 7, 1)], lambda i, j, k: SM_TIMBER_LIGHT)
    box(vox, -1, 0, -13, -13, 6, 12, SM_IRON_DARK)  # a lantern on the bow
    box(vox, -2, 1, -15, -13, 13, 13, SM_IRON_DARK)
    box(vox, -1, 0, -15, -14, 10, 12, IL_LANTERN_GLOW)
    for n in range(10):  # coil of rope
        a = n * math.tau / 10
        box(vox, round(math.cos(a) * 2), round(math.cos(a) * 2), round(10 + math.sin(a) * 2), round(10 + math.sin(a) * 2), 2, 3, rope)
    return one(vox)


def motorboat():
    def paint(i, j, k, edge):
        if edge:
            return SM_TIMBER_LIGHT
        return IL_RED_DARK if k < 2 else (IL_WHITE if k > 4 else IL_RED)
    body = hull(46, 20, 8, paint, 4)
    for j in range(-19, 22):  # deck
        for i in range(-9, 9):
            if (i, j, 4) not in body and (i, j, 2) not in body and ((i, j, 1) in body):
                body[(i, j, 3)] = SM_TIMBER_DARK if i % 4 == 0 else SM_TIMBER_LIGHT
    for j in range(-19, -8):  # closed foredeck
        k = 8 + round(max(0, -(j + .5) / 23 - .2) * 4)
        row = [i for (i, b, c) in body if b == j and c == k]
        if row:
            box(body, min(row) + 1, max(row) - 1, j, j, k - 1, k - 1, lambda i, j, k: SM_TIMBER if i % 4 else SM_TIMBER_DARK)
    box(body, -6, 5, 13, 16, 4, 6, SM_LEATHER)  # back seat
    box(body, -6, 5, 17, 17, 4, 10, SM_LEATHER_DARK)
    cabin = {}
    box(cabin, -7, 6, -8, 5, 4, 10, IL_WHITE)
    box(cabin, -6, 5, -7, 5, 4, 10, IL_SHADE)
    for p in [p for p in cabin if -5 <= p[0] <= 4 and -6 <= p[1]]:  # open at the back
        del cabin[p]
    box(cabin, -7, 6, -8, 5, 11, 11, SM_TIMBER)
    for i in (-7, 6):
        for j in (-8, -2, 5):
            box(cabin, i, i, j, j, 11, 17, SM_TIMBER)
    box(cabin, -6, 5, -8, -8, 12, 17, lambda i, j, k: SM_TIMBER if i in (-1, 0) else SM_WINDOW_GLOW)
    for i in (-7, 6):
        box(cabin, i, i, -7, -3, 12, 17, SM_WINDOW_GLOW)
    box(cabin, -9, 8, -10, 7, 18, 18, SM_TIMBER_LIGHT)
    box(cabin, -8, 7, -9, 6, 19, 19, IL_RED)
    box(cabin, -2, 1, -8, -6, 20, 22, SM_IRON_DARK)  # searchlight
    box(cabin, -2, 1, -9, -9, 20, 22, IL_LANTERN_GLOW)
    box(cabin, 5, 5, 4, 4, 20, 32, SM_IRON_LIGHT)  # flag pole
    for j in range(5, 13):
        box(cabin, 5, 5, j, j, 27 + (j // 3) % 2, 31 + (j // 3) % 2, IL_RED if j < 9 else IL_WHITE)
    box(cabin, -2, 1, -5, -4, 8, 10, SM_BRASS)  # wheel
    engine = {}
    box(engine, -4, 3, 23, 26, 6, 13, SM_IRON_DARK)
    box(engine, -4, 3, 23, 26, 11, 11, SM_COPPER)
    box(engine, -3, 2, 24, 25, 14, 14, SM_IRON)
    box(engine, -1, 0, 24, 25, -2, 5, SM_IRON)
    box(engine, -3, 2, 26, 26, -1, 0, SM_BRASS)
    return {"Body": (body, ORIGIN), "Cabin": (cabin, ORIGIN), "Engine": (engine, ORIGIN)}


# --- Harbour: water level is at k=5 (2 studs above the bottom), deck on k=10..11 -----------------------
PILES = [(s, j) for j in (-40, -24, -8, 8, 24, 38) for s in (-10, 9)]


def deck_planks(i, j, k):
    if j % 4 == 0:
        return SM_TIMBER_DARK
    return (SM_TIMBER, SM_TIMBER_LIGHT, SM_TIMBER, SM_TIMBER)[(j // 4 * 7 + (1 if i > (j // 4 * 5) % 9 - 4 else 0)) % 4]


def harbor():
    posts = {}
    for i, j in PILES:
        box(posts, i - 1, i + 1, j - 1, j + 1, 0, 15, timber)
        box(posts, i - 1, i + 1, j - 1, j + 1, 16, 16, SM_COPPER)
        box(posts, i - 1, i + 1, j - 1, j + 1, 5, 6, SM_MOSS_DARK)
    for j in (-40, -24, -8, 8, 24, 38):
        box(posts, -9, 8, j, j + 1, 8, 9, SM_TIMBER_DARK)
    for i, j in ((28, -40), (28, -27)):  # the head of the pier, to the west (+i)
        box(posts, i - 1, i + 1, j - 1, j + 1, 0, 15, timber)
        box(posts, i - 1, i + 1, j - 1, j + 1, 16, 16, SM_COPPER)
    near, far, head = {}, {}, {}
    box(near, -9, 8, 0, 39, 10, 11, deck_planks)
    box(far, -9, 8, -42, -1, 10, 11, deck_planks)
    box(head, 9, 29, -42, -26, 10, 11, lambda i, j, k: SM_TIMBER_DARK if i % 4 == 0 else (SM_TIMBER, SM_TIMBER_LIGHT, SM_TIMBER)[(i // 4 * 2 + (j > -34)) % 3])
    for vox in (near, far, head):
        for i, j in PILES + [(28, -40), (28, -27)]:
            for p in [p for p in vox if abs(p[0] - i) < 2 and abs(p[1] - j) < 2]:
                del vox[p]
    ropes = {}

    def sag(a, b):
        for n in range(17):
            t = n / 16
            k = 14 - 2.2 * math.sin(t * math.pi)
            p = [a[x] + (b[x] - a[x]) * t for x in (0, 1)]
            tube(ropes, [(p[0] + .5, p[1] + .5, k, .55), (p[0] + .5, p[1] + .5, k, .55)], rope)
    for a, b in ((38, 24), (24, 8), (8, -8), (-8, -24)):  # west side; east is open for the boat
        sag((9, a), (9, b))
    sag((-10, 38), (-10, 24))
    sag((28, -40), (28, -27))
    props = {}
    for i, j in ((-10, 24), (9, -8), (28, -40), (-10, -40)):  # lanterns on high posts
        box(props, i, i, j, j, 17, 26, SM_TIMBER_DARK)
        box(props, i - 1, i + 1, j - 1, j + 1, 22, 22, SM_IRON_DARK)
        box(props, i - 1, i + 1, j - 1, j + 1, 23, 25, IL_LANTERN_GLOW)
        box(props, i - 1, i + 1, j - 1, j + 1, 26, 26, SM_COPPER)
        box(props, i, i, j, j, 27, 27, SM_IRON_DARK)
    moved = {}
    barrel(moved, 0, 0, 3, 8)
    for n, (i, j) in enumerate(((24, -31), (17, -30))):
        for (a, b, c), v in moved.items():
            props[(a + i, b + j, c + 11)] = v

    def crate(i, j, k, s):
        box(props, i, i + s, j, j + s, k, k + s, lambda a, b, c: SM_TIMBER_DARK if sum((a in (i, i + s), b in (j, j + s), c in (k, k + s))) > 1 else SM_TIMBER_LIGHT)
    crate(12, -41, 12, 6)
    crate(19, -41, 12, 5)
    crate(13, -40, 19, 4)
    for n in range(20):  # coil of rope and a life buoy against the crates
        a = n * math.tau / 20
        box(props, round(5 + math.cos(a) * 2.2), round(5 + math.cos(a) * 2.2), round(-33 + math.sin(a) * 2.2), round(-33 + math.sin(a) * 2.2), 12, 13, rope)
        props[(round(15 + math.cos(a) * 2.2), -42, round(15 + math.sin(a) * 2.2))] = IL_RED if n // 3 % 2 else IL_WHITE
    for s in (-5, 4):  # the arch at the start of the pier, with a board and an anchor
        box(props, s * 2 + (0 if s < 0 else 1), s * 2 + (1 if s < 0 else 2), 39, 40, 10, 37, timber)
    box(props, -12, 11, 39, 40, 36, 38, timber)
    box(props, -7, 6, 38, 41, 28, 35, lambda i, j, k: SM_TIMBER_DARK if i in (-7, 6) or k in (28, 35) else SM_TIMBER_LIGHT)
    for j in (37, 42):
        box(props, -1, 0, j, j, 29, 34, SM_BRASS)
        box(props, -3, 2, j, j, 33, 33, SM_BRASS)
        for i in (-4, 3):
            box(props, i, i, j, j, 30, 31, SM_BRASS)
        box(props, -3, 2, j, j, 29, 29, SM_BRASS)
    joint = ORIGIN
    return {"Posts": (posts, joint), "DeckNear": (near, joint), "DeckFar": (far, joint), "DeckHead": (head, joint), "Ropes": (ropes, joint), "Props": (props, joint)}


def harbor_ruin():
    posts, deck, wreck = {}, {}, {}
    for n, (i, j) in enumerate(PILES + [(28, -40), (28, -27)]):
        h = (9, 14, 6, 11, 7, 15, 10, 5, 13, 8, 12, 6, 9, 7)[n]
        lean = ((n * 5) % 5 - 2) * .35
        tube(posts, [(i + .5, j + .5, 0, 1.5), (i + .5 + lean * 3, j + .5 + lean * 2, h, 1.3)], old_wood)
        box(posts, i, i + 1, j, j, 5, 6, SM_MOSS)
    for j in range(22, 40):  # what is left near the shore
        if j % 4 == 0:
            continue
        a, b = -9 + (j // 4 * 5) % 7, 8 - (j // 4 * 11) % 9
        box(deck, a, b, j, j, 10 - (40 - j) // 9, 10 - (40 - j) // 9, SM_MOSS if j // 4 % 3 == 0 else old_wood)
    for n, (i, j, long) in enumerate(((-2, 10, 14), (16, 2, 10), (4, -18, 12), (-14, -14, 9), (20, -30, 13))):  # floating planks
        for m in range(long):
            box(deck, i + m * (1 if n % 2 else 0) , i + 2 + m * (1 if n % 2 else 0), j + m, j + m, 5, 5, old_wood)
    boat = hull(34, 14, 6, lambda i, j, k, edge: SM_MOSS if wave(i, j, k) > 1 else (IL_OLD_DARK if edge or k % 3 == 2 else IL_OLD))
    c, s = math.cos(math.radians(52)), math.sin(math.radians(52))
    for (i, j, k), v in boat.items():  # the bow sticks out of the water
        if (j, k) == (4, 1) or (i > 2 and 2 < j < 9):
            continue  # a hole
        for d in (0, .5):
            y = (j + d) * c + (k - 3) * s
            z = -(j + d) * s + (k - 3) * c + 5
            if z >= 0:
                wreck[(i - 27, round(y) - 6, round(z))] = v
    return {"Posts": (posts, ORIGIN), "Deck": (deck, ORIGIN), "Wreck": (wreck, ORIGIN)}


# --- Workbench: an open shed, 14 wide and 11 deep, in the style of the smithy ------------------------
def shed_height(j):  # one slope, high in front
    return 27 - (j + 16) * .22


def tool_wall(vox, j, rusty):
    metal, light = (SM_RUST, SM_RUST_LIGHT) if rusty else (SM_IRON, SM_IRON_LIGHT)
    grip = IL_OLD if rusty else SM_TIMBER_LIGHT
    spots = [-14, -10, -6, -1, 4, 8, 12]
    for n, i in enumerate(spots):
        if rusty and n % 2:
            continue
        if n == 0:  # saw
            box(vox, i - 1, i + 1, j, j, 18, 20, grip)
            for k in range(9, 18):
                box(vox, i - 1 + (17 - k) // 5, i + 1, j, j, k, k, light)
        elif n == 1:  # hammer
            box(vox, i, i, j, j, 10, 19, grip)
            box(vox, i - 2, i + 2, j - 1, j, 18, 20, metal)
        elif n == 2:  # wrench
            box(vox, i, i, j, j, 11, 18, light)
            for d in (-1, 1):
                box(vox, i + d, i + d, j, j, 19, 20, light)
                box(vox, i + d, i + d, j, j, 9, 10, light)
        elif n == 3:  # a round scope in parts
            for a in range(16):
                t = a * math.tau / 16
                vox[(round(i + math.cos(t) * 3), j, round(15 + math.sin(t) * 3))] = SM_BRASS
            box(vox, i, i, j, j, 12, 18, metal)
            box(vox, i - 3, i + 3, j, j, 15, 15, metal)
        elif n == 4:  # drill
            box(vox, i, i, j, j, 9, 14, light)
            box(vox, i - 1, i + 1, j - 1, j, 15, 19, metal)
            box(vox, i + 1, i + 2, j, j, 16, 17, grip)
        elif n == 5:  # screwdrivers
            for d in (-1, 1):
                box(vox, i + d, i + d, j, j, 10, 15, light)
                box(vox, i + d, i + d, j, j, 16, 19, IL_RED if d < 0 else SM_COPPER)
        else:  # axe
            box(vox, i, i, j, j, 9, 20, grip)
            box(vox, i - 3, i - 1, j, j, 17, 20, metal)


def shed_frame():
    stone = masonry(SM_STONE_LIGHT, SM_STONE, SM_STONE_DARK, SM_SEAM)
    floor, walls = {}, {}
    box(floor, -17, 17, -14, 13, 0, 0, flagstones)
    box(walls, -17, 17, 11, 13, 1, 8, stone)
    for k in range(9, 24):
        box(walls, -17, 17, 12, 12, k, k, lambda i, j, k: SM_TIMBER_DARK if k % 4 == 0 else (SM_TIMBER if (i // 9 + k // 4) % 3 else SM_TIMBER_LIGHT))
    for i in (-17, 15):
        box(walls, i, i + 2, 0, 10, 1, 8, stone)
        for j in range(0, 13):
            box(walls, i + 1, i + 1, j, j, 9, round(shed_height(j)) - 3, lambda i, j, k: SM_TIMBER_DARK if j % 4 == 0 else SM_TIMBER)
        box(walls, i, i + 2, -14, -12, 1, round(shed_height(-13)) - 2, timber)
        box(walls, i - 1, i + 3, -15, -11, 1, 2, SM_STONE_DARK)
        box(walls, i, i + 2, 11, 13, 9, round(shed_height(12)) - 2, timber)
        for j in range(-14, 14):
            box(walls, i, i + 2, j, j, round(shed_height(j)) - 3, round(shed_height(j)) - 2, timber)
    box(walls, -17, 17, -14, -12, 23, 24, timber)
    for s in (-1, 1):
        tube(walls, [(15 * s, -12.5, 16, 1.2), (9 * s, -12.5, 23, 1.2)], timber)
    return floor, walls


def workbench():
    floor, walls = shed_frame()
    roof = {}
    for j in range(-18, 16):
        k = round(shed_height(j))
        box(roof, -20, 20, j, j, k, k, slates)
        box(roof, -20, 20, j, j, k - 1, k - 1, lambda i, j, k: SM_TIMBER if i % 6 in (0, 1) else SM_TIMBER_DARK)
        for i in (-20, 19):
            box(roof, i, i + 1, j, j, k, k + 1, SM_TIMBER_LIGHT)
    box(roof, -20, 20, -19, -19, round(shed_height(-18)) - 1, round(shed_height(-18)), SM_TIMBER_LIGHT)
    bench = {}
    box(bench, -13, 12, -5, 2, 8, 9, lambda i, j, k: SM_TIMBER_DARK if j % 4 == 0 else SM_TIMBER_LIGHT)
    for i in (-12, 10):
        for j in (-4, 0):
            box(bench, i, i + 1, j, j + 1, 1, 7, SM_TIMBER_DARK)
    box(bench, -12, 11, -3, 0, 3, 3, SM_TIMBER)
    box(bench, -5, 4, -4, 1, 5, 7, SM_TIMBER)  # drawers
    for i in (-3, 2):
        box(bench, i, i, -5, -5, 6, 6, SM_BRASS)
    box(bench, 8, 12, -8, -5, 8, 11, SM_IRON)  # vice
    box(bench, 8, 12, -9, -9, 9, 11, SM_IRON_LIGHT)
    box(bench, 10, 10, -11, -10, 10, 10, SM_BRASS)
    for i, h in ((-9, 2), (-7, 3), (-11, 4)):  # pots with screws
        box(bench, i, i + 1, 0, 1, 10, 9 + h, SM_COPPER if i % 4 else SM_IRON)
    tools = {}
    box(tools, -16, 15, 11, 11, 21, 21, SM_TIMBER_LIGHT)
    tool_wall(tools, 11, False)
    # the weapon being worked on: a barrel with a scope, in a stand
    box(tools, -4, 5, -2, -1, 12, 13, SM_IRON)
    box(tools, 5, 8, -2, -1, 11, 13, SM_TIMBER)
    box(tools, 1, 2, -2, -1, 10, 11, SM_TIMBER_DARK)
    box(tools, -2, -1, -2, -1, 10, 11, SM_IRON_DARK)
    box(tools, 0, 3, -2, -1, 15, 16, SM_BRASS)
    box(tools, 1, 1, -2, -1, 14, 14, SM_IRON_DARK)
    for s in (-1, 1):  # lamps above the bench
        i = 7 * s
        box(tools, i, i, -8, -8, 21, 22, SM_IRON_DARK)
        box(tools, i - 2, i + 2, -10, -6, 20, 20, SM_COPPER)
        box(tools, i - 1, i + 1, -9, -7, 18, 19, SM_WINDOW_GLOW)
    barrel(tools, -13, -9, 2.8, 7, False)
    for i, j, h in ((-14, -10, 15), (-12, -9, 13), (-13, -8, 17)):
        box(tools, i, i, j, j, 5, h, SM_TIMBER_LIGHT if i % 2 else SM_IRON_LIGHT)
    box(tools, 10, 14, 5, 9, 1, 5, lambda i, j, k: SM_TIMBER_DARK if sum((i in (10, 14), j in (5, 9), k in (1, 5))) > 1 else SM_TIMBER_LIGHT)
    # a sign with a cog on the right post
    box(tools, -16, -16, -22, -15, 20, 20, SM_IRON_DARK)
    box(tools, -16, -16, -21, -16, 12, 18, SM_TIMBER)
    for j in (-20, -17):
        box(tools, -16, -16, j, j, 19, 19, SM_IRON_DARK)
    for i in (-17, -15):
        for a in range(12):
            t = a * math.tau / 12
            tools[(i, round(-18.5 + math.cos(t) * 2), round(15 + math.sin(t) * 2))] = SM_BRASS
    return {"Floor": (floor, ORIGIN), "Walls": (walls, ORIGIN), "Roof": (roof, ORIGIN), "Bench": (bench, ORIGIN), "Tools": (tools, ORIGIN)}


def weeds(vox, count, wide, deep, k0=1):
    for n in range(count):
        i, j = round(-wide + (n * 37) % (2 * wide)), round(-deep + (n * 23) % (2 * deep))
        for m in range(3):
            h = 2 + (n + m * 2) % 4
            hang(vox, i + m % 2, j + m // 2, k0 + h - 1, h, (SM_MOSS, IL_DRY, SM_MOSS_DARK)[(n + m) % 3])


def workbench_ruin():
    floor, walls = shed_frame()
    for p in [p for p in floor if wave(*p) > 1.2]:
        floor[p] = SM_MOSS
    for p in list(walls):
        i, j, k = p
        limit = 11 + 6 * math.sin(i * .35 + 1) + 3 * math.sin(i * .9) if j > 10 else 8 + 4 * math.sin(j * .6)
        if j < -10:
            limit = 23 if i > 0 else 9
        if k > limit or (j < -11 and k > 21):
            del walls[p]
        elif walls[p] in (SM_TIMBER, SM_TIMBER_LIGHT, SM_TIMBER_DARK):
            walls[p] = old_wood(i, j, k)
        elif wave(i, j, k) > 1.3:
            walls[p] = SM_MOSS
    roof = {}  # the roof came down: one side still leans on the left post
    for i in range(-16, 18):
        for j in range(-12, 10):
            k = 2 + (i + 16) * .58 + (j + 12) * .12
            if (i * 5 + j * 3) % 29 == 0 or wave(i, j, 3) < -1.9 or i < -14 + (j % 5):
                continue
            roof[(i, j, round(k) + 1)] = SM_MOSS if wave(i, j, 0) > 1 else slates(i, j, 0)
            roof[(i, j, round(k))] = IL_OLD_DARK
    tube(roof, [(17, -13, 21, 1.3), (-14, -14, 2, 1.3)], old_wood)
    props = {}
    for n in range(9):  # the bench, broken in two
        box(props, -15 + n, -15 + n, -13, -8, 8 - n * 3 // 4, 8 - n * 3 // 4, old_wood)
    box(props, -14, -13, -12, -9, 1, 7, IL_OLD_DARK)
    tool_wall(props, 11, True)
    for p in [p for p in props if p[1] == 11 and p[2] > 15 and p not in walls and (p[0], 12, p[2]) not in walls]:
        del props[p]
    box(props, 0, 6, -19, -18, 0, 0, SM_RUST)
    box(props, 5, 7, -20, -17, 0, 1, SM_RUST_LIGHT)
    weeds(props, 20, 16, 13)
    return {"Floor": (floor, ORIGIN), "Walls": (walls, ORIGIN), "Roof": (roof, ORIGIN), "Props": (props, ORIGIN)}


# --- Paths -----------------------------------------------------------------------------------------
def path_strip(old):
    """8 studs of path along Y, 5 wide; strips fit on each other."""
    vox = {}
    for j in range(-10, 10):
        edge = 6 + round(.9 * math.sin(j * math.pi / 5) + .5 * math.sin(j * math.pi * .7))
        for i in range(-edge, edge):
            row = (j + 10) // 5
            x = i + row % 2 * 3 + 60
            seam = (j + 10) % 5 == 0 or x % 6 == 0
            n = x // 6 * 5 + row * 3
            if old:
                if seam or n % 4 == 0:
                    if wave(i, j, 0) > 0:
                        vox[(i, j, 0)] = SM_MOSS_DARK
                    continue
                vox[(i, j, 0)] = SM_MOSS if n % 3 == 0 else SM_STONE_DARK
            else:
                vox[(i, j, 0)] = SM_STONE_DARK if seam else (SM_STONE, SM_STONE_LIGHT, SM_STONE)[n % 3]
    if old:
        weeds(vox, 7, 6, 9, 0)
    return one(vox)


def stairs(old):
    """6 wide, climbs 4 studs in 6 (10 steps of one voxel high would be a ramp: 5 steps of 2)."""
    stone = masonry(SM_STONE_LIGHT, SM_STONE, SM_STONE_DARK, SM_SEAM, 6, 2)
    vox = {}
    for n in range(5):
        j = -7 + n * 3
        box(vox, -7, 6, j, 7, n * 2, n * 2 + 1, lambda a, b, c: SM_STONE_LIGHT if b == j and c % 2 else stone(a, b, c))
    for i in (-10, 7):  # sides
        for j in range(-8, 8):
            box(vox, i, i + 2, j, j, 0, min(11, 3 + (j + 8) * 2 // 3), stone)
        box(vox, i, i + 2, -9, -7, 0, 6, stone)
        box(vox, i - 1, i + 3, -10, -6, 7, 7, SM_STONE_DARK)
    if old:
        for p in [p for p in vox if p[2] > 1 and wave(p[0], p[1], p[2], .7) > .9 - p[2] * .05]:
            del vox[p]
        top = {}
        for (i, j, k) in vox:
            top[(i, j)] = max(k, top.get((i, j), 0))
        for (i, j), k in top.items():
            if wave(i, j, 1) > .1:
                vox[(i, j, k)] = SM_MOSS
        for n in range(9):
            i, j = (n * 5) % 17 - 8, -13 + (n * 3) % 5
            box(vox, i, i + 2, j, j + 1, 0, n % 2, SM_STONE if n % 2 else SM_STONE_LIGHT)
        extra = {}
        weeds(extra, 12, 9, 12, 0)
        vox.update({p: c for p, c in extra.items() if p not in vox and p[1] < 8})
    else:
        for i in (-9, 8):  # lamps at the foot
            box(vox, i, i, -8, -8, 8, 9, SM_IRON_DARK)
            box(vox, i - 1, i + 1, -9, -7, 10, 10, SM_IRON_DARK)
            box(vox, i - 1, i + 1, -9, -7, 11, 13, IL_LANTERN_GLOW)
            box(vox, i - 1, i + 1, -9, -7, 14, 14, SM_COPPER)
    return one(vox)


def fence(old):
    """8 studs along X."""
    vox = {}
    wood = old_wood if old else timber
    for n, i in enumerate((-10, 0, 9)):
        if old and n == 1:
            tube(vox, [(i, 0, 0, 1), (i + 2, -4, 5, .8)], wood)
            continue
        box(vox, i - 1, i, -1, 0, 0, 7, wood)
        if not old:
            box(vox, i - 1, i, -1, 0, 8, 8, SM_COPPER)
    if old:
        tube(vox, [(-10, 0, 6, .7), (1, -3, 1, .7)], wood)
        tube(vox, [(9, 0, 3, .7), (0, 3, .6, .7)], wood)
        hang(vox, -11, -2, 6, 6, SM_MOSS)
        hang(vox, 9, -2, 5, 5, SM_MOSS)
    else:
        for k in (3, 6):
            box(vox, -9, 8, -1, -1, k, k, SM_TIMBER_LIGHT)
    return one({p: c for p, c in vox.items() if p[2] >= 0})


def thicket():
    """Brambles that block a path: 6 wide, 3 high."""
    vox = {}
    green = patches(SM_MOSS, SM_MOSS_DARK, IL_PINE_DARK)
    for i, j, k, r in ((0, 0, 2, 5.4), (5, 2, 1.5, 4), (-5, 1, 2, 4.6), (1, -4, 1, 4), (-2, 5, 1, 3.6)):
        ellipsoid(vox, (i, j, k), (r, r, r * .95), green)
    for n in range(8):
        a = n * 2.4
        tube(vox, [(math.cos(a) * 3, math.sin(a) * 3, 4, .6), (math.cos(a) * 6, math.sin(a) * 6, 7, .55), (math.cos(a) * 8.5, math.sin(a) * 8.5, 3, .55)], lambda i, j, k: IL_OLD_DARK)
    return one({p: c for p, c in vox.items() if p[2] >= 0})


ROLES = [
    ("TreeDead", tree_dead, TREE), ("Tree", tree, TREE), ("PineDead", lambda: pine(True), TREE), ("Pine", lambda: pine(False), TREE),
    ("BushDead", lambda: bush(True), WOOD), ("Bush", lambda: bush(False), WOOD), ("GrassDry", lambda: grass(True), FINE), ("GrassGreen", lambda: grass(False), FINE),
    ("FlowersWarm", lambda: flowers((IL_PINK, IL_YELLOW, IL_WHITE)), FINE), ("FlowersCool", lambda: flowers((IL_BLUE, IL_PURPLE, IL_WHITE)), FINE),
    ("RockFlat", lambda: rock([(0, 0, 1, 6, 5, 4), (5, 2, 0, 4, 4, 3)], True), WOOD), ("RockTall", lambda: rock([(0, 0, 5, 5, 5, 6), (-5, 1, 1, 4, 5, 4), (4, -3, 0, 4, 3, 3)], True), WOOD),
    ("Driftwood", driftwood, WOOD), ("Wreckage", wreckage, WOOD), ("LanternOld", lambda: lantern(True), FINE), ("LanternNew", lambda: lantern(False), FINE),
    ("Rowboat", rowboat, FINE), ("Motorboat", motorboat, FINE), ("HarborRuin", harbor_ruin, WOOD), ("Harbor", harbor, WOOD),
    ("WorkbenchRuin", workbench_ruin, WOOD), ("Workbench", workbench, WOOD), ("PathOld", lambda: path_strip(True), WOOD), ("PathNew", lambda: path_strip(False), WOOD),
    ("StairsRuin", lambda: stairs(True), WOOD), ("Stairs", lambda: stairs(False), WOOD), ("FenceOld", lambda: fence(True), WOOD), ("FenceNew", lambda: fence(False), WOOD),
    ("Thicket", thicket, WOOD),
]
