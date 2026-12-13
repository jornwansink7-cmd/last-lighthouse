# The nine enemies of the abyss (block 3d). Same rules as theme_shapes_a.py and _a2.py.
# They are dark, so each one has its own light: VOID_GLOW (pink) or CURSE_GLOW (purple).
import math

import voxel_kit as kit
from theme_shapes_a import both
from theme_shapes_a2 import CRACKS, disc, green_cross, shield_cracks, six_legs
from voxel_kit import box, cracks, ellipsoid, front_of, hang, limb, mirror, ramp, tube

globals().update(kit.COLORS)

VOXEL = 0.125
BIG = 0.375


def shade(i, j, k):
    n = (i * 3 + j * 5 + k * 2) % 11
    return SHADE_LIGHT if n == 0 else (SHADE_DARK if n in (3, 7) else SHADE_MID)


def shadow_being():
    """A tall faceless figure of smoke with a hole where its heart was and arms that are far too long."""
    parts = {}
    leg = {}
    for k in range(0, 17):
        r = .9 + k * .11
        ellipsoid(leg, (3, math.sin(k * .5) * .6, k), (r, r, 1), shade)
    box(leg, 2, 3, -4, 0, 0, 0, SHADE_DARK)
    both(parts, "Leg", leg, (3, 0, 16))
    torso = {}
    tube(torso, [(0, 0, 16, 4), (0, 0, 22, 3.4), (0, -1, 29, 5.2)], shade)
    for s in (-1, 1):
        tube(torso, [(0, -1, 30, 3.5), (7 * s, 0, 32, 2.6)], shade)
        for n, h in ((5, 6), (8, 8), (10, 4)):  # smoke from its shoulders
            tube(torso, [(n * s, 1, 33, 1.3), ((n + 1) * s, 3, 33 + h, .7)], lambda i, j, k: SHADE_LIGHT if k > 36 else SHADE_MID)
    front = front_of(torso)
    for i in range(-3, 3):  # the hole: you look at a burning ring
        for k in range(24, 31):
            d = math.hypot(i + .5, k - 27)
            if d < 3.2:
                j = front[(i, k)]
                torso[(i, j, k)] = VOID_GLOW if d > 1.7 else SHADE_DARK
    for k, n in ((24, 5), (22, 3)):
        for i in (-2, 1):
            hang(torso, i, front[(i, k)], k, n, VOID_MID)
    for i in range(-5, 5):  # rags
        hang(torso, i, 3, 18, 6 + (i * 7) % 8, SHADE_DARK)
        if i % 2:
            hang(torso, i, -3, 17, 3 + (i * 5) % 5, SHADE_DARK)
    parts["Torso"] = (torso, (0, 0, 16))
    head = {}
    tube(head, [(0, -1, 33, 1.8), (0, -2, 36, 1.8)], shade)
    ellipsoid(head, (0, -3, 41), (4.6, 4.8, 6), shade)
    for s in (-1, 1):  # bent horns
        tube(head, [(3 * s, -2, 45, 1.4), (6 * s, -1, 48, 1.2), (5 * s, -1, 53, .8)], lambda i, j, k: ASH_MID if k < 50 else ASH_LIGHT)
    front = front_of(head)
    for n, k in enumerate(range(36, 39)):  # torn mouth
        for i in range(-3, 3):
            if (i, k) in front:
                head[(i, front[(i, k)], k)] = SHADE_DARK if (i + k) % 2 else VOID_DARK
    eyes = {}
    for s in (-1, 1):
        for a, k in ((1, 41), (2, 41), (2, 42), (3, 42), (3, 43)):
            i = a if s > 0 else -a - 1
            eyes[(i, front[(i, k)] - 1, k)] = VOID_GLOW
    parts["Head"] = (head, (0, -1, 33))
    parts["Eyes"] = (eyes, (0, -1, 33))
    arm = {}
    tube(arm, [(8, 0, 31, 1.8), (10, -6, 26, 1.5), (10, -15, 27, 1.4)], shade)
    for i, tip in ((8, 6), (10, 11), (12, 14)):
        tube(arm, [(10, -15, 27, 1), (i, -19, 27, .8), (tip, -24, 24, .7)], lambda a, b, c: SHADE_DARK if b > -22 else ASH_LIGHT)
    both(parts, "Arm", arm, (8, 0, 31))
    return parts


def rift_hound():
    """An eyeless-looking hound whose head splits open in four jaws; light burns in the cracks of its back."""
    body = {}
    ellipsoid(body, (0, -5, 15), (4.8, 6, 5.4), shade)
    ellipsoid(body, (0, 4, 14), (3.2, 6.5, 3.8), shade)
    tops = {j: max((k for (i, b, k) in body if b == j and i == 0), default=16) for j in range(-9, 10, 3)}
    for n, (j, top) in enumerate(tops.items()):  # spikes
        h = (4, 6, 6, 5, 4, 3, 2)[n]
        for t in range(h):
            box(body, -1, 0, j + t // 2, j + 1 + t // 2, top + 1 + t, top + 1 + t, ASH_MID if t < h - 2 else ASH_LIGHT)
    for s in (-1, 1):  # glowing ribs
        for j in (-7, -4, -1):
            for k in range(12, 18):
                i = next((a for a in range(6, 0, -1) if (a if s > 0 else -a - 1, j, k) in body), None)
                if i is not None:
                    body[(i if s > 0 else -i - 1, j, k)] = VOID_GLOW
    head = {}
    tube(head, [(0, -8, 17, 3.2), (0, -12, 20, 3.4)], shade)
    for sx, sz in ((-1, 1), (1, 1), (-1, -1), (1, -1)):  # four petals of jaw
        for n in range(9):
            x, z = sx * (1.5 + n * .55), 20.5 + sz * (1.5 + n * .55)
            r = 2.3 - n * .17
            ellipsoid(head, (x, -13 - n, z), (r, 1, r), lambda i, j, k: SHADE_LIGHT if n == 8 else SHADE_MID)
            ellipsoid(head, (x - sx * .9, -13 - n, z - sz * .9), (r * .7, 1, r * .7), lambda i, j, k: VOID_MID)
            if n in (3, 5, 7):
                head[(math.floor(x - sx * 2), -13 - n, math.floor(z - sz * 2))] = BONE
                head[(math.floor(x - sx * 2), -14 - n, math.floor(z - sz * 2))] = BONE
    ellipsoid(head, (0, -13, 20.5), (2.2, 1.6, 2.2), lambda i, j, k: VOID_GLOW)
    for s in (-1, 1):
        tube(head, [(3 * s, -10, 23, 1.3), (5 * s, -6, 27, .8)], shade)
    eyes = {}
    for s in (-1, 1):  # a row of small eyes on both sides
        for j, k in ((-10, 21), (-12, 22), (-14, 24)):
            i = next((a for a in range(9, 0, -1) if (a if s > 0 else -a - 1, j, k) in head), 3)
            i = i + 1 if s > 0 else -i - 2
            box(eyes, i, i, j - 1, j, k, k + 1, EYE)
    parts = {"Body": (body, (0, 0, 15)), "Head": (head, (0, -8, 17)), "Eyes": (eyes, (0, -8, 17))}
    for name, j in (("FrontLeg", -7), ("BackLeg", 7)):
        leg = {}
        back = int(j > 0)
        tube(leg, [(3, j, 14, 2), (3.5, j + 2 * back, 9, 1.5), (3, j + 1 - 2 * back, 5, 1.1), (3, j, 1, 1.1)], shade)
        for i in (1, 3, 5):
            box(leg, i, i, j - 4, j - 1, 0, 0, ASH_LIGHT)
        both(parts, name, leg, (3, j, 14))
    tail = {}
    tube(tail, [(0, 10, 15, 1.5), (0, 16, 17, 1.2), (0, 21, 15, 1), (0, 25, 18, .9)], shade)
    for p in ((-2, 26, 20), (1, 26, 20), (0, 27, 21)):
        tail[p] = ASH_LIGHT
    ellipsoid(tail, (0, 26, 19), (1.5, 1.5, 1.5), lambda i, j, k: ASH_MID)
    parts["Tail"] = (tail, (0, 10, 15))
    return parts


def shadow_wraith():
    """A flying reaper's skull with ragged wings and a tail of smoke."""
    body = {}
    tube(body, [(0, -2, 11, 4.4), (0, 4, 10, 3.6), (0, 8, 9, 2.6)], shade)
    for j in (-4, -1, 2):  # spine and ribs of violet light
        for i in range(-4, 4):
            top = max((k for (a, b, k) in body if a == i and b == j), default=None)
            if top:
                body[(i, j, top)] = VIOLET_LIGHT
    for i, j in ((-3, -3), (2, -2), (-1, 2), (1, 5), (-2, 5)):
        low = min((k for (a, b, k) in body if a == i and b == j), default=8)
        hang(body, i, j, low - 1, 3 + (i + j) % 3, SHADE_DARK)
    head = {}
    ellipsoid(head, (0, -8, 14), (4.8, 5, 4.6), lambda i, j, k: BONE if (i * 3 + k * 5 + j) % 9 else BONE_MID)
    for n, j in enumerate(range(-19, -11)):  # long beaked skull
        half = 1 + n // 3
        box(head, -half, half - 1, j, j, 11 + (n < 3) * -1, 12 + n // 2, BONE)
        if n > 1:
            box(head, -half, half - 1, j, j, 8, 8, BONE_MID)
            head[(-half, j, 10)] = head[(half - 1, j, 10)] = BONE if n % 2 else VOID_DARK
    box(head, -3, 2, -12, -9, 8, 10, VOID_DARK)
    for s in (-1, 1):
        tube(head, [(4 * s, -7, 17, 1.6), (8 * s, -4, 20, 1.3), (9 * s, 1, 23, 1), (7 * s, 4, 25, .7)], lambda i, j, k: SHADE_LIGHT if k % 3 else SHADE_DARK)
    eyes = {}
    front = front_of(head)
    for i in (-4, -3, 2, 3):
        for k in (14, 15, 16):
            j = front[(i, k)]
            head[(i, j, k)] = SHADE_DARK
            if k < 16:
                eyes[(i, j - 1, k)] = VOID_GLOW
    parts = {"Body": (body, (0, 0, 10)), "Head": (head, (0, -4, 13)), "Eyes": (eyes, (0, -4, 13))}
    wing = {}
    for n in range(3, 27):
        up = 12 + n // 3 if n < 12 else 16 - (n - 12) // 4
        j0 = -6 + abs(n - 12) // 2
        length = 14 - n // 3 - (n * 5) % 4 * (1 if n > 5 else 0)
        for j in range(j0, j0 + max(2, length)):
            hole = (n * 7 + j * 3) % 17 == 0 and j > j0 + 2
            if not hole:
                wing[(n, j, up)] = SHADE_LIGHT if j == j0 else (VIOLET_LIGHT if n % 6 == 0 else (VIOLET_MID if j < j0 + 5 else (VIOLET_DARK if j < j0 + max(2, length) - 1 else VOID_GLOW)))
        box(wing, n, n, j0, j0 + 1, up, up + 1, SHADE_LIGHT)
    for k in (17, 18, 19):
        box(wing, 12, 12, -7, -6, k, k, ASH_LIGHT)
    both(parts, "Wing", wing, (3, 0, 12))
    tail = {}
    for x, n in ((0, 0), (-3, 2), (3, 1)):
        tube(tail, [(x * .4, 9, 9, 2 - abs(x) * .2), (x, 15, 8 + n, 1.6), (x * 1.6, 21, 7 + n, 1), (x * 1.4, 26, 9 + n, .7)], lambda i, j, k: SHADE_MID if j < 18 else SHADE_LIGHT)
    parts["Tail"] = (tail, (0, 8, 9))
    return parts


def void_spider():
    """A spider with knees far above its body, a glowing hourglass and far too many eyes."""
    body = {}
    ellipsoid(body, (0, 6, 11), (6, 7, 5.6), shade)  # abdomen
    ellipsoid(body, (0, -4, 9), (4.4, 4.6, 3.8), shade)
    for n in range(9):  # hourglass on top
        half = abs(n - 4) * .8 + .6
        for i in range(-4, 4):
            if abs(i + .5) <= half:
                top = max((k for (a, b, k) in body if a == i and b == 2 + n), default=None)
                if top:
                    body[(i, 2 + n, top)] = VOID_GLOW
    for i, j, k in ((-5, 9, 14), (4, 9, 14), (-3, 12, 13), (2, 12, 13), (0, 13, 10)):
        tube(body, [(i, j, k, 1), (i * 1.4, j + 2, k + 4, .7)], lambda a, b, c: ASH_MID)
    for s in (-1, 1):  # fangs
        tube(body, [(2 * s, -8, 8, 1.3), (2.6 * s, -10, 5, 1), (1.6 * s, -10, 2, .7)], lambda i, j, k: SHADE_LIGHT if k > 4 else BONE)
    front = front_of(body)
    eyes = {}
    for i, k, big in ((-3, 10, 1), (1, 10, 1), (-4, 8, 0), (3, 8, 0), (-1, 8, 0), (0, 8, 0), (-2, 12, 0), (1, 12, 0)):
        for a in range(i, i + 1 + big):
            for b in range(k, k + 1 + big):
                if (a, b) in front:
                    eyes[(a, front[(a, b)] - 1, b)] = VOID_GLOW
    parts = {"Body": (body, (0, 0, 10)), "Eyes": (eyes, (0, 0, 10))}
    shape = [(4, 8, 10), (5, 9, 12), (6, 11, 15), (7, 14, 18), (8, 17, 20), (9, 17, 20), (10, 13, 18), (11, 9, 14), (12, 5, 10), (13, 2, 6), (14, 0, 3)]
    six_legs(parts, shape, (-6, -1, 4), 4, 9, lambda i, j, k: ASH_LIGHT if k < 2 else (VIOLET_MID if k in (17, 18) else shade(i, j, k)))
    return parts


def eye_monster():
    """One enormous eye on a nest of tentacles; small eyes look around on stalks."""
    flesh = lambda i, j, k: VIOLET_LIGHT if (i * 5 + j * 3 + k * 7) % 13 == 0 else (VIOLET_DARK if (i + k) % 5 == 0 else VIOLET_MID)
    torso = {}
    ellipsoid(torso, (0, 0, 13), (5.5, 5.5, 6), flesh)
    for n in range(8):
        a = n * math.tau / 8 + .3
        c, s = math.cos(a), math.sin(a)
        tube(torso, [(c * 4, s * 4, 9, 2), (c * 8, s * 8, 5, 1.7), (c * 10, s * 10, 1.5, 1.4), (math.cos(a + .4) * 13, math.sin(a + .4) * 13, 1 + n % 3, .9)],
             lambda i, j, k: OCTO_LIGHT if k < 1 else flesh(i, j, k))
    parts = {"Torso": (torso, (0, 0, 10))}
    head = {}
    for i in range(-11, 11):  # eyeball with veins
        for j in range(-11, 11):
            for k in range(16, 40):
                d = math.sqrt((i + .5) ** 2 + (j + .5) ** 2 + (k - 27.5) ** 2)
                if d <= 10:
                    vein = math.sin(math.atan2(k - 27.5, i + .5) * 9 + j * .5) > .86 and j > -8
                    head[(i, j, k)] = VOID_MID if vein else (EYEBALL if (i + j + k) % 9 else EYEBALL_DARK)
    for (i, j, k) in list(head):  # lids and a fleshy back
        z = k - 27.5
        if j > 3 or z > 5.5 - (j + 10) * .12 or z < -6:
            d = math.sqrt((i + .5) ** 2 + (j + .5) ** 2 + z ** 2)
            if d > 8.6:
                head[(i, j, k)] = flesh(i, j, k)
    for (i, j, k) in [p for p in head if p[1] < 2]:  # thick upper lid
        z = k - 27.5
        if 4.5 < z < 7.5 and (i, j - 1, k) not in head:
            head[(i, j - 1, k)] = VIOLET_DARK
    front = front_of(head)
    eyes = {}
    for i in range(-5, 5):
        for k in range(22, 33):
            d = math.hypot(i + .5, k - 27)
            if d < 4.6 and (i, k) in front:
                slit = abs(i + .5) < 1 and abs(k - 27) < 4
                if slit:
                    head[(i, front[(i, k)] - 1, k)] = SHADE_DARK
                else:
                    eyes[(i, front[(i, k)] - 1, k)] = VOID_GLOW if d > 3.2 else EYE
    for x, y, z in ((-9, 3, 43), (-3, 5, 47), (4, 4, 45), (9, 2, 41)):  # stalks
        tube(head, [(x * .5, 3, 35, 1.3), (x, y, z - 3, 1.1)], flesh)
        ellipsoid(head, (x, y, z), (2.3, 2.3, 2.3), lambda i, j, k: EYEBALL)
        box(eyes, math.floor(x), math.floor(x) + 1, y - 4, y - 3, z - 1, z, VOID_GLOW)
        for p in eyes:
            head.pop(p, None)
    parts["Head"] = (head, (0, 0, 18))
    parts["Eyes"] = (eyes, (0, 0, 18))
    return parts


def curse_orb():
    """A cracked orb of black glass with burning runes, dragging its broken chains; the purple flame is the fuse."""
    body = {}
    ellipsoid(body, (0, 0, 15), (8.6, 8.6, 8.6), lambda i, j, k: OBSIDIAN_MID if (i + j + k) % 7 else OBSIDIAN_LIGHT)
    cracks(body, CURSE_GLOW, 9, 8, lambda i, j, k: j > -5)
    front = front_of(body)
    for i in range(-5, 5):  # skull grin burnt into the glass
        for k in range(9, 13):
            if (i, k) in front and abs(i + .5) < 5 - abs(k - 10.5):
                body[(i, front[(i, k)], k)] = CURSE_GLOW if (i % 2 == 0 or k == 11) else OBSIDIAN_DARK
    eyes = {}
    for s in (-1, 1):
        for a in range(1, 6):
            for k in range(15, 20):
                i = a if s > 0 else -a - 1
                if math.hypot(a - 3, k - 16.8) < 2.5 and k < 17.5 + a * .6 and (i, k) in front:
                    body[(i, front[(i, k)], k)] = OBSIDIAN_DARK
                    eyes[(i, front[(i, k)] - 1, k)] = VOID_GLOW
    for k in (14, 15):  # iron band with spikes
        for n in range(0, 360, 5):
            a = math.radians(n)
            x, y = math.cos(a) * 9.2, math.sin(a) * 9.2
            if y > -4:
                body[(math.floor(x), math.floor(y), k)] = IRON
    for n in (0, 45, 90, 135, 180):
        a = math.radians(n)
        tube(body, [(math.cos(a) * 9, math.sin(a) * 9, 14.5, 1.4), (math.cos(a) * 13, math.sin(a) * 13, 15, .7)], lambda i, j, k: IRON)
    disc(body, 4, 22, 24, IRON_DARK)
    for x, y, n in ((-4, -3, 3), (4, -2, 3), (0, 5, 3)):  # hanging chains
        for t in range(n):
            z = 6 - t * 2
            if t % 2:
                box(body, x - 1, x, y, y, z - 1, z + 1, IRON)
            else:
                box(body, x - 1, x - 1, y - 1, y + 1, z - 1, z + 1, IRON_DARK)
    fuse = {}
    for i, j, h in ((-2, 0, 4), (-1, -2, 3), (-1, -1, 7), (0, -1, 6), (-1, 0, 9), (0, 0, 8), (1, 0, 5), (0, 1, 5), (-1, 1, 4), (1, -1, 3), (-2, -1, 3)):
        box(fuse, i, i, j, j, 25, 24 + h, XENO_LIGHT)
    parts = {"Body": (body, (0, 0, 15)), "Eyes": (eyes, (0, 0, 15)), "Fuse": (fuse, (0, 0, 25))}
    arm = {}  # ghostly hands that hold the orb
    tube(arm, [(9, 4, 12, 1.4), (13, 0, 9, 1.4), (12, -6, 9, 1.6)], shade)
    for z in (6, 9, 12):
        tube(arm, [(12, -6, 9, 1), (9, -9, z, .8), (7, -9, z, .6)], lambda i, j, k: SHADE_LIGHT)
    both(parts, "Arm", arm, (9, 4, 12))
    return parts


def black_knight():
    """A knight in spiked black plate; his tower shield is a screaming demon's face."""
    plate = lambda i, j, k: OBSIDIAN_LIGHT if (i + k) % 8 == 0 else (SHADE_DARK if k % 5 == 0 else OBSIDIAN_DARK)
    parts = {}
    leg = {}
    box(leg, 1, 6, -3, 2, 0, 13, plate)
    box(leg, 1, 6, -6, -4, 0, 2, OBSIDIAN_MID)
    box(leg, 2, 5, -5, -4, 7, 10, OBSIDIAN_LIGHT)
    tube(leg, [(3.5, -5, 9, 1.2), (3.5, -8, 11, .7)], lambda i, j, k: ASH_MID)
    both(parts, "Leg", leg, (3.5, 0, 14))
    torso = {}
    box(torso, -7, 6, -4, 3, 14, 18, SHADE_MID)
    box(torso, -8, 7, -5, 4, 19, 30, plate)
    box(torso, -8, 7, -5, 4, 18, 19, VOID_DARK)
    for s in (-1, 1):
        ellipsoid(torso, (10 * s, 0, 30), (4, 5, 3.6), lambda i, j, k: OBSIDIAN_MID)
        for n, (x, z) in enumerate(((10, 39), (13, 37), (7, 37))):
            tube(torso, [(9.5 * s, 0, 32, 1.5), (x * s, 0, z, .7)], lambda i, j, k: ASH_MID if k < 36 else ASH_LIGHT)
    for i in range(-8, 8):  # torn red cape
        hang(torso, i, 5, 30, 20 + (i * 7) % 8, VOID_DARK if i % 3 else VOID_MID)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    for k in range(31, 44):
        r = 6 if k < 40 else 6 - (k - 39) * 1.1
        disc(head, max(r, 1), k, k, plate)
    for n in range(5):  # pointed visor
        box(head, -4 + n, 3 - n, -7 - n // 2, -6, 31 + n // 2, 36 + n // 2, OBSIDIAN_MID)
    box(head, -5, 4, -7, -6, 37, 39, SHADE_DARK)
    for s in (-1, 1):  # bull horns
        tube(head, [(5 * s, 0, 40, 1.8), (9 * s, -1, 41, 1.6), (12 * s, -2, 45, 1.2), (11 * s, -3, 50, .8)], lambda i, j, k: ASH_LIGHT if k > 45 else ASH_MID)
    eyes = {}
    for s in (-1, 1):
        for a, k in ((1, 37), (2, 37), (2, 38), (3, 38), (4, 38), (4, 39)):
            eyes[(a if s > 0 else -a - 1, -8, k)] = VOID_GLOW
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    left = {}
    dj, _ = limb(left, 9, 12, -3, 2, 28, 11, plate, slope=.5)
    box(left, 9, 12, -4 + dj, 1 + dj, 14, 18, OBSIDIAN_MID)
    parts["LeftArm"] = (left, (10.5, 0, 28))
    right = {}
    box(right, -13, -10, -3, 2, 15, 28, plate)
    box(right, -13, -10, -5, 1, 12, 16, OBSIDIAN_MID)
    box(right, -12, -11, -7, 4, 13, 14, VOID_DARK)
    box(right, -12, -11, -8, -8, 8, 19, ASH_MID)
    for j in range(-32, -8):  # sword with a burning core
        half = 2 if j > -29 else (j + 32) // 2
        box(right, -12, -11, j, j, 13 - half, 14 + half, ASH_MID if j % 5 else ASH_LIGHT)
        if j > -30:
            box(right, -13, -10, j, j, 13, 14, VOID_GLOW if j % 4 else ASH_MID)
    parts["RightArm"] = (right, (-11, 0, 28))
    shield = {}
    for k in range(1, 35):  # tower shield with a pointed foot and horns
        half = 10 if k > 10 else 3 + k * .7
        for i in range(-10, 10):
            if abs(i + .5) <= half:
                bend = int(abs(i + .5) // 5)
                box(shield, i, i, -14 + bend, -10, k, k, OBSIDIAN_MID)
                if abs(i + .5) > half - 1.4 or k > 32:
                    shield[(i, -15 + bend, k)] = ASH_MID
    for s in (-1, 1):
        tube(shield, [(8 * s, -12, 34, 1.8), (10 * s, -13, 38, 1.3), (8 * s, -14, 42, .8)], lambda i, j, k: ASH_LIGHT if k > 38 else ASH_MID)
        for a in range(2, 8):  # slanted eyes of the face
            for k in range(22 + a // 2, 25 + a // 2):
                i = a if s > 0 else -a - 1
                shield[(i, -15 + int((a + .5) // 5), k)] = VOID_MID if k == 22 + a // 2 else VIOLET_LIGHT
    for i in range(-7, 7):  # its mouth
        for k in range(9, 19):
            if abs(i + .5) < 7 - abs(k - 14) * .8:
                bend = int(abs(i + .5) // 5)
                tooth = (k > 15 and i % 3 == 0) or (k < 12 and i % 3 == 1)
                shield[(i, -15 + bend, k)] = BONE if tooth else VOID_DARK
    box(shield, -1, 0, -16, -15, 19, 23, OBSIDIAN_LIGHT)
    parts["Shield"] = (shield, (0, -10, 18))
    parts["ShieldCracks"] = (shield_cracks(shield, CRACKS), (0, -10, 18))
    return parts


def shadow_priest():
    """A hooded priest without a face, with a floating book and a staff that holds a dying moon."""
    cloth = lambda i, j, k: VIOLET_DARK if (math.atan2(j + .5, i + .5) * 5) % 2 < 1 else SHADE_MID
    torso = {}
    for k in range(3, 31):
        r = 4.8 + max(0, 18 - k) * .22
        for i in range(-9, 9):
            for j in range(-9, 9):
                d = math.hypot(i + .5, j + .5)
                if d <= r and (k > 7 or (i * 5 + j * 3) % 6 < k - 2):
                    torso[(i, j, k)] = cloth(i, j, k)
    for k in range(8, 30):  # stole
        front = front_of({p: c for p, c in torso.items() if p[2] == k})
        for i in (-4, -3, 2, 3):
            if (i, k) in front:
                torso[(i, front[(i, k)] - 1, k)] = GOLD if k % 6 == 0 else VOID_DARK
    disc(torso, 5.4, 18, 19, GOLD_DARK)
    for s in (-1, 1):
        tube(torso, [(0, 0, 30, 3.4), (6 * s, 0, 30, 2.6)], lambda i, j, k: SHADE_MID)
        for n in range(4):  # collar
            box(torso, (4 + n) if s > 0 else (-5 - n), (4 + n) if s > 0 else (-5 - n), 1, 4, 30, 34 + n, VIOLET_MID)
    front = front_of(torso)
    parts = {"Torso": (torso, (0, 0, 14)), "Cross": (green_cross(torso, front[(0, 24)] - 1, 24), (0, 0, 14))}
    head = {}
    for k in range(31, 47):  # pointed hood
        r = 6 if k < 40 else 6 - (k - 39) * .75
        for i in range(-7, 7):
            for j in range(-8, 8):
                d = math.hypot(i + .5, j + .5 - max(0, k - 40) * .5)
                if d <= r:
                    hollow = j < -1 and math.hypot(i + .5, (k - 36) * .8) < 4
                    if not hollow:
                        head[(i, j, k)] = VIOLET_DARK if (i + k) % 5 else SHADE_MID
    for i in range(-4, 4):  # nothing but darkness inside
        for k in range(31, 41):
            head.setdefault((i, -1, k), SHADE_DARK)
            if math.hypot(i + .5, (k - 36) * .8) < 4:
                head[(i, -2, k)] = SHADE_DARK
    for n in range(0, 360, 6):  # gold edge of the hood
        a = math.radians(n)
        i, k = math.floor(math.cos(a) * 4.5), round(36 + math.sin(a) * 5.4)
        j = front_of(head).get((i, k))
        if j is not None and j < -2:
            head[(i, j - 1, k)] = GOLD
    eyes = {}
    for i in (-3, -2, 1, 2):
        box(eyes, i, i, -4, -3, 35, 36, GREEN_GLOW)
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    left = {}
    tube(left, [(6, 0, 29, 2.2), (9, -4, 23, 2.6)], cloth)
    for i in (8, 9, 10):
        box(left, i, i, -10, -6, 22, 22, ASH_LIGHT)
    box(left, 4, 14, -16, -9, 24, 24, WOOD_DARK)  # open book floating above its hand
    for s in (-1, 1):
        for n in range(5):
            i = 9 + s * n
            box(left, i, i, -15, -10, 25, 25 + (n < 3) + (n in (1, 2)), BONE)
    for j in (-14, -12):
        for i in (5, 6, 7, 11, 12, 13):
            top = max(k for (a, b, k) in left if a == i and b == j)
            left[(i, j, top)] = VIOLET_MID
    parts["LeftArm"] = (left, (6, 0, 29))
    right = {}
    tube(right, [(-6, 0, 29, 2.2), (-10, -4, 23, 2.6)], cloth)
    box(right, -11, -9, -8, -6, 21, 23, ASH_LIGHT)
    box(right, -10, -10, -7, -7, 1, 42, SHADE_LIGHT)
    for i in range(-18, -2):  # crescent
        for k in range(40, 56):
            if math.hypot(i + 10, k - 48) < 6.6 and math.hypot(i + 10, k - 50.5) > 5.2:
                box(right, i, i, -8, -7, k, k, GOLD)
    ellipsoid(right, (-9.5, -7, 49.5), (2.8, 2.4, 2.8), lambda i, j, k: ALIEN_GLOW)
    parts["RightArm"] = (right, (-6, 0, 29))
    return parts


def shadow_giant():
    """A giant of darkness with antlers and an open ribcage in which stolen souls burn (big voxels)."""
    dark = ramp([(8, SHADE_DARK), (28, SHADE_MID), (99, SHADE_MID)], .5)
    parts = {}
    leg = {}
    tube(leg, [(4, 1, 12, 3.4), (4.5, -1, 7, 2.6), (4, 1, 3, 2.6)], dark)
    box(leg, 1, 7, -4, 3, 0, 2, SHADE_DARK)
    for i in (1, 4, 7):
        box(leg, i, i, -7, -4, 0, 1, ASH_LIGHT)
    cracks(leg, VIOLET_MID, 2, 5)
    both(parts, "Leg", leg, (4, 1, 13))
    torso = {}
    tube(torso, [(0, 1, 13, 5), (0, 2, 18, 4.4), (0, 1, 27, 8)], dark)
    for s in (-1, 1):
        ellipsoid(torso, (7 * s, 1, 30), (6, 6, 5.5), dark)
    for (i, j, k) in [p for p in torso if abs(p[0] + .5) < 5.5 and 18 < p[2] < 31 and p[1] < 0]:
        del torso[(i, j, k)]  # open chest
    for i in range(-5, 5):
        for k in range(19, 31):
            if (i, 0, k) in torso:
                torso[(i, 0, k)] = VOID_DARK
    for x, y, z, r in ((-2, -2, 22, 1.8), (2.5, -3, 25, 2), (-1.5, -2, 28, 1.5)):  # souls
        ellipsoid(torso, (x, y, z), (r, r, r * 1.2), lambda i, j, k: VOID_GLOW)
    for k in (20, 23, 26, 29):  # ribs
        for n in range(13):
            a = math.pi * n / 12
            x, y = math.cos(a) * 6.2, -1 - math.sin(a) * (5.4 + (k - 20) * .12)
            if abs(x) > .9:
                box(torso, math.floor(x), math.floor(x), math.floor(y), math.floor(y) + 1, k, k, ASH_LIGHT if n % 4 else ASH_MID)
    for n, (x, z) in enumerate(((-9, 41), (-5, 44), (5, 44), (9, 41))):  # spikes on its back
        tube(torso, [(x * .8, 5, 32, 2), (x, 8, z, .8)], lambda i, j, k: VIOLET_MID if k > 39 else SHADE_LIGHT)
    for i in range(-7, 7):
        hang(torso, i, 6, 20, 6 + (i * 7) % 7, SHADE_DARK)
    parts["Torso"] = (torso, (0, 1, 14))
    head = {}
    tube(head, [(0, -2, 33, 3), (0, -6, 35, 3.4)], dark)
    ellipsoid(head, (0, -8, 37), (4.8, 4.6, 5), dark)
    for n, j in enumerate(range(-17, -10)):  # deer skull mask
        half = 2 + n // 3
        box(head, -half, half - 1, j, j, 32 + (n > 4), 34 + n // 2, ASH_LIGHT if (n * 3) % 4 else BONE)
    box(head, -4, 3, -13, -11, 35, 41, BONE)
    box(head, -1, 0, -18, -17, 33, 34, SHADE_DARK)
    for i in (-2, 0, 1):
        head[(i, -16, 31)] = BONE
        head[(i, -14, 31)] = BONE
    for s in (-1, 1):  # antlers
        tube(head, [(3 * s, -8, 41, 1.4), (8 * s, -6, 44, 1.2), (11 * s, -6, 50, 1)], lambda i, j, k: ASH_MID)
        for a, b in (((5, 42), (5, 47)), ((8, 44), (13, 45)), ((10, 47), (7, 51))):
            tube(head, [(a[0] * s, -7, a[1], 1), (b[0] * s, -9, b[1], .8)], lambda i, j, k: ASH_LIGHT)
    eyes = {}
    for i in (-4, 2):
        box(head, i, i + 1, -14, -13, 37, 39, SHADE_DARK)
        box(eyes, i, i + 1, -15, -15, 37, 38, VOID_GLOW)
    parts["Head"] = (head, (0, -2, 32))
    parts["Eyes"] = (eyes, (0, -2, 32))
    arm = {}
    tube(arm, [(12, 0, 30, 4), (15, 0, 21, 2.8), (14, -3, 12, 3)], dark)
    for p, q in (((11, -5, 9), (9, -8, 2)), ((14, -6, 9), (14, -9, 1)), ((17, -5, 9), (18, -8, 2))):
        tube(arm, [(14, -3, 11, 2), (*p, 1.5), (*q, .9)], lambda i, j, k: ASH_LIGHT if k < 4 else SHADE_LIGHT)
    cracks(arm, VIOLET_MID, 4, 7)
    tube(arm, [(16, 2, 22, 1.4), (19, 5, 26, .8)], lambda i, j, k: VIOLET_MID)
    both(parts, "Arm", arm, (12, 0, 31))
    return parts


ROLES = [
    ("ShadowBeing", shadow_being, VOXEL), ("RiftHound", rift_hound, VOXEL), ("ShadowWraith", shadow_wraith, VOXEL),
    ("VoidSpider", void_spider, VOXEL), ("EyeMonster", eye_monster, VOXEL), ("CurseOrb", curse_orb, VOXEL),
    ("BlackKnight", black_knight, VOXEL), ("ShadowPriest", shadow_priest, VOXEL), ("ShadowGiant", shadow_giant, BIG),
]
