# The nine enemies of the polar location (block 3b). Same rules as theme_shapes_a.py and _a2.py.
import voxel_kit as kit
from theme_shapes_a import both, eye_boxes
from theme_shapes_a2 import CRACKS, angry_eyes, disc, green_cross, shield_cracks, six_legs
from voxel_kit import box, cracks, crystal, ellipsoid, front_of, hang, limb, mirror, ramp, speckle, tube

globals().update(kit.COLORS)

VOXEL = 0.125
BIG = 0.375


def snow(jitter=.2):
    return ramp([(8, SNOW_DARK), (20, SNOW_MID), (99, SNOW_LIGHT)], jitter)


def ice(i, j, k):
    """Slanted facets."""
    return (ICE_LIGHT, ICE_MID, ICE_MID, ICE_DARK)[((i * 2 + j + k) // 5) % 4]


def ice_zombie():
    """A frozen polar explorer: torn parka, fur hood, half its head inside a block of ice."""
    skin = ramp([(12, FROST_DARK), (28, FROST_MID), (99, FROST_LIGHT)])
    parts = {}
    leg = {}
    box(leg, 1, 6, -3, 2, 3, 13, NAVY)
    box(leg, 1, 6, -5, 3, 0, 3, WALRUS_DARK)
    box(leg, 1, 6, -5, 3, 4, 5, SNOW_LIGHT)
    speckle(leg, SNOW_MID, .12)
    both(parts, "Leg", leg, (3.5, 0, 14))
    torso = {}
    box(torso, -8, 7, -5, 4, 13, 29, lambda i, j, k: PARKA_DARK if k in (18, 19, 24) else PARKA)
    box(torso, -8, 7, -6, 5, 12, 14, SNOW_MID)  # fur edge
    box(torso, -1, 0, -6, -6, 15, 29, SNOW_LIGHT)
    for k in (16, 20, 25):
        box(torso, 1, 2, -6, -6, k, k, WOOD_LIGHT)
    for i in range(-7, -2):  # a hole: ribs of ice
        for k in range(20, 27):
            torso[(i, -5, k)] = FROST_DARK if k % 2 else ICE_LIGHT
    box(torso, -5, 4, 5, 9, 15, 27, WOOD_MID)  # backpack with a sleeping mat
    box(torso, -7, 6, 5, 8, 28, 31, WEED)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    box(head, -6, 5, -6, 4, 30, 40, skin)
    for k in range(29, 44):  # hood
        for i in range(-8, 8):
            for j in range(-6, 7):
                if abs(i + .5) > 5.6 or j > 4 or k > 41 or k < 30:
                    if abs(i + .5) + max(0, k - 37) < 11:
                        head[(i, j, k)] = PARKA if j > -5 else SNOW_LIGHT
    box(head, -5, 4, -7, -7, 31, 33, MOUTH)
    for i in (-4, -2, 1, 3):
        head[(i, -7, 33)] = BONE
    head[(0, -7, 31)] = head[(-3, -7, 31)] = BONE
    for i, n in ((-5, 4), (-2, 2), (0, 3), (3, 5)):  # frozen beard
        hang(head, i, -8, 30, n, ICE_LIGHT)
    box(head, 1, 8, -8, 1, 37, 45, ice)  # ice block
    crystal(head, (5, -2, 44), (8, -1, 50), 2.2, ice)
    crystal(head, (2, -4, 44), (1, -6, 48), 1.6, ice)
    eyes = eye_boxes((-5, -4, -3), -7, -7, 35, 36)
    box(eyes, 2, 4, -7, -7, 34, 35, EYE)
    parts["Head"] = (head, (0, 0, 30))
    parts["Eyes"] = (eyes, (0, 0, 30))
    for side in (1, -1):
        arm = {}
        box(arm, 8, 12, -8, 2, 23, 28, lambda i, j, k: PARKA_DARK if j == -4 else PARKA)
        box(arm, 7, 12, -10, -8, 23, 28, SNOW_LIGHT)
        box(arm, 8, 11, -16, -11, 24, 27, skin)
        for i in (8, 10, 11):
            box(arm, i, i, -19, -17, 25, 25, FROST_LIGHT)
        for n, j in enumerate(range(-15, 2, 3)):  # icicles
            hang(arm, 9 + n % 3, j, 22 if j > -11 else 23, 2 + (n * 2) % 5, ICE_LIGHT)
        if side < 0:
            ellipsoid(arm, (10, -15, 26), (4, 4.5, 4), ice)
            arm = mirror(arm)
        parts["LeftArm" if side > 0 else "RightArm"] = (arm, (9.5 * side, 0, 27))
    return parts


def polar_wolf():
    """A shaggy white wolf with ice crystals growing out of its back."""
    fur = ramp([(9, WOLF_MID), (13, WOLF_LIGHT), (99, SNOW_LIGHT)], .35)
    body = {}
    ellipsoid(body, (0, -5, 14), (5.5, 6.5, 6), fur)
    ellipsoid(body, (0, 4, 14), (4.4, 7, 4.6), fur)
    for n, j in enumerate(range(-9, 9, 2)):  # shaggy underside
        for i in (-3, -1, 1, 2):
            low = min((k for (a, b, k) in body if a == i and b == j), default=None)
            if low:
                hang(body, i, j, low - 1, 1 + (i * 3 + n) % 3, WOLF_MID)
    for j, h, w in ((-7, 7, 2), (-2, 9, 2.2), (3, 6, 1.8), (7, 4, 1.5)):
        crystal(body, (0, j, 18), (0, j + 4, 18 + h), w, lambda i, j, k, top=18 + h: ICE_GLOW if k > top - h * .45 else ICE_LIGHT)
    head = {}
    ellipsoid(head, (0, -12, 19), (5, 5, 5), fur)
    box(head, -3, 2, -21, -15, 17, 19, lambda i, j, k: SNOW_LIGHT if k > 17 else WOLF_LIGHT)
    box(head, -2, 1, -22, -21, 19, 20, PENGUIN)
    box(head, -2, 1, -20, -14, 14, 15, WOLF_MID)
    box(head, -2, 1, -19, -15, 16, 16, PARKA_DARK)
    for j in (-20, -18):
        for i in (-3, 2):
            head[(i, j, 16)] = head[(i, j, 15)] = ICE_LIGHT
    for s in (-1, 1):
        for a, k0, k1 in ((2, 23, 25), (3, 22, 28), (4, 22, 26)):
            i = a if s > 0 else -a - 1
            box(head, i, i, -12, -10, k0, k1, WOLF_MID if a != 3 else WOLF_DARK)
        for n in range(5):  # cheek fur
            box(head, 5 if s > 0 else -6, 5 if s > 0 else -6, -12 + n, -12 + n, 14 + n % 3, 20, SNOW_MID)
    eyes = {}
    for i in (-4, 2):
        box(eyes, i, i + 1, -17, -16, 21, 22, ICE_GLOW)
        box(head, i, i + 1, -16, -15, 20, 23, WOLF_DARK)
    parts = {"Body": (body, (0, 0, 14)), "Head": (head, (0, -9, 17)), "Eyes": (eyes, (0, -9, 17))}
    for name, j in (("FrontLeg", -7), ("BackLeg", 7)):
        leg = {}
        box(leg, 2, 5, j - 2, j + 2, 8, 14, fur)
        box(leg, 3, 5, j - 1 + (j > 0), j + 1 + (j > 0), 2, 8, WOLF_LIGHT)
        box(leg, 2, 5, j - 4, j + 1, 0, 1, SNOW_LIGHT)
        for i in (2, 4, 5):
            leg[(i, j - 5, 0)] = PENGUIN
        both(parts, name, leg, (4, j, 13))
    tail = {}
    tube(tail, [(0, 10, 15, 1.6), (0, 14, 14, 2.8), (0, 19, 16, 3.2), (0, 23, 20, 1.2)], lambda i, j, k: WOLF_LIGHT if j < 18 else SNOW_LIGHT)
    speckle(tail, WOLF_MID, .15)
    parts["Tail"] = (tail, (0, 10, 15))
    return parts


def snow_owl():
    """A big white owl with ice on its wing tips."""
    body = {}
    ellipsoid(body, (0, 0, 9), (6, 7, 7), snow())
    speckle(body, WOLF_DARK, .12, lambda i, j, k: j > -2)
    front = front_of(body)
    for k in range(4, 12, 2):  # chest marks
        for i in range(-4, 4, 2):
            if (i + k // 2 % 2, k) in front:
                body[(i + k // 2 % 2, front[(i + k // 2 % 2, k)], k)] = WOLF_MID
    for i in (-4, 2):
        box(body, i, i + 1, -4, -2, 1, 3, SNOW_MID)
        for a in (i - 1, i + 1):
            box(body, a, a, -6, -4, 0, 1, PENGUIN)
    head = {}
    ellipsoid(head, (0, -5, 18), (7, 6, 6), snow())
    front = front_of(head)
    for s in (-1, 1):  # round face discs
        for a in range(0, 7):
            i = a if s > 0 else -a - 1
            for k in range(13, 24):
                if (a - 3) ** 2 + (k - 18) ** 2 <= 13 and (i, k) in front:
                    head[(i, front[(i, k)], k)] = WOLF_LIGHT if (a - 3) ** 2 + (k - 18) ** 2 > 6 else WOLF_DARK
        for n in range(5):
            i = 4 + n // 2 if s > 0 else -5 - n // 2
            box(head, i, i, -6, -5, 22 + n, 23 + n, WOLF_DARK if n > 2 else SNOW_LIGHT)
    box(head, -1, 0, -14, -11, 15, 17, PUFFER_MID)
    box(head, -1, 0, -14, -13, 13, 14, PUFFER_DARK)
    eyes = {}
    for i in (-4, 2):
        for a in range(i - (i > 0), i + 2 + (i < 0)):
            for k in (17, 18, 19):
                eyes[(a, front[(a, k)] - 1, k)] = EYE
    parts = {"Body": (body, (0, 0, 9)), "Head": (head, (0, -3, 14)), "Eyes": (eyes, (0, -3, 14))}
    wing = {}
    for n in range(5, 24):
        front_j = -5 + n // 8 + max(0, n - 18)
        rear = 6 + (n * 3) % 4 - max(0, n - 15) // 2
        up = n // 5
        for j in range(front_j, rear + 1):
            c = SNOW_LIGHT if j < 1 else (SNOW_MID if (n + j) % 5 else WOLF_DARK)
            wing[(n, j, 11 + up)] = c
            if j <= front_j + 2:
                wing[(n, j, 12 + up)] = SNOW_LIGHT
        if n > 17:
            box(wing, n, n, rear + 1, rear + 3 - n % 2, 11 + up, 11 + up, ICE_LIGHT)
    both(parts, "Wing", wing, (5, 0, 12))
    tail = {}
    for i in range(-4, 4):
        box(tail, i, i, 5, 12 + (3 if i in (-1, 0) else i % 2), 7, 8, lambda a, j, k: SNOW_LIGHT if j % 4 else WOLF_DARK)
    parts["Tail"] = (tail, (0, 6, 8))
    return parts


def ice_spider():
    """A spider cut from ice, with a cluster of crystals as its abdomen."""
    body = {}
    ellipsoid(body, (0, -4, 8), (5.5, 5.5, 3.6), ice)
    ellipsoid(body, (0, 6, 10), (7, 7, 5), ice)
    for base, tip, w in (((0, 6, 13), (0, 9, 26), 3), ((4, 4, 12), (9, 5, 21), 2.2), ((-4, 5, 12), (-9, 8, 22), 2.4),
                         ((2, 10, 12), (4, 17, 19), 2), ((-2, 1, 12), (-3, -2, 20), 1.8), ((-3, 10, 11), (-6, 16, 15), 1.8)):
        crystal(body, base, tip, w, lambda i, j, k, top=tip[2]: SNOW_LIGHT if k > top - 2 else (ICE_LIGHT if k > top - 6 else ICE_MID))
    cracks(body, ICE_GLOW, 12, 8, lambda i, j, k: k < 14)
    for s in (-1, 1):  # fangs
        i = 2 if s > 0 else -3
        box(body, i, i, -11, -9, 3, 7, SNOW_LIGHT)
        box(body, i, i, -12, -11, 2, 3, ICE_LIGHT)
    front = front_of(body)
    eyes = {}
    for i, k in ((-4, 9), (-3, 9), (2, 9), (3, 9), (-4, 8), (-3, 8), (2, 8), (3, 8), (-2, 11), (1, 11)):
        eyes[(i, front[(i, k)] - 1, k)] = EYE
        body[(i, front[(i, k)], k)] = FROST_DARK
    parts = {"Body": (body, (0, 0, 8)), "Eyes": (eyes, (0, 0, 8))}
    shape = [(5, 7, 9), (6, 8, 12), (7, 11, 15), (8, 13, 17), (9, 14, 17), (10, 11, 16), (11, 7, 13), (12, 4, 9), (13, 1, 6), (14, 0, 2)]
    six_legs(parts, shape, (-7, -2, 4), 5, 8, lambda i, j, k: SNOW_LIGHT if i in (8, 9) else (ICE_LIGHT if i < 11 else ICE_DARK))
    return parts


def snowman_spitter():
    """An angry snowman with a top hat; it spits snowballs past its carrot nose."""
    parts = {}
    leg = {}
    ellipsoid(leg, (5, -1, 2), (4, 5, 3), snow(), lambda i, j, k: k >= 0)
    both(parts, "Leg", leg, (4.5, 0, 4))
    torso = {}
    ellipsoid(torso, (0, 0, 11), (10, 9.5, 8.5), snow())
    ellipsoid(torso, (0, 0, 22), (7.5, 7, 6), snow())
    front = front_of(torso)
    for k in (10, 15, 20):  # coal buttons
        for i in (-1, 0):
            for kk in (k, k + 1):
                torso[(i, front[(i, kk)] - 1, kk)] = PENGUIN
    disc(torso, 6.6, 26, 28, lambda i, j, k: PARKA if (i + j) % 6 < 4 else SNOW_LIGHT)  # scarf
    box(torso, 3, 6, -9, -7, 17, 27, lambda i, j, k: SNOW_LIGHT if k % 4 == 0 else PARKA)
    for i in (3, 5):
        torso[(i, -8, 16)] = PARKA
    speckle(torso, ICE_LIGHT, .05)
    parts["Torso"] = (torso, (0, 0, 5))
    head = {}
    ellipsoid(head, (0, 0, 34), (7.4, 7, 6.6), snow())
    front = front_of(head)
    for i in range(-5, 5):  # jagged mouth
        for k in (29, 30, 31):
            if (i, k) in front:
                head[(i, front[(i, k)], k)] = ICE_LIGHT if (k == 31 and i % 3 == 0) or (k == 29 and i % 3 == 1) else MOUTH
    for n in range(8):  # carrot
        r = 2 - n * .22
        ellipsoid(head, (0, -7 - n, 34 - n * .1), (max(.8, r), 1, max(.8, r)), lambda i, j, k: CLAY_MID if j % 3 == 0 else ORANGE)
    eyes = angry_eyes(head, (2, 3, 4), 35, 37, PENGUIN)
    for a in range(1, 6):  # brows
        for i in (a, -a - 1):
            k = 37 + a // 2
            if (i, k) in front:
                head[(i, front[(i, k)] - 1, k)] = WOOD_DARK
    disc(head, 8.5, 40, 40, PENGUIN)  # hat, a bit crooked
    disc(head, 5.5, 41, 48, PENGUIN, (1, 0))
    disc(head, 5.8, 41, 42, PARKA, (1, 0))
    box(head, 6, 6, -2, -1, 42, 47, WEED_LIGHT)
    ellipsoid(head, (1, 0, 49), (5, 5, 1.5), lambda i, j, k: SNOW_LIGHT)
    parts["Head"] = (head, (0, 0, 28))
    parts["Eyes"] = (eyes, (0, 0, 28))
    arm = {}
    tube(arm, [(7, 0, 23, 1.1), (12, -3, 20, 1.1), (14, -9, 22, 1)], lambda i, j, k: WOOD_MID if (i + k) % 3 else WOOD_DARK)
    for tip in ((17, -12, 23), (13, -14, 25), (12, -13, 20)):
        tube(arm, [(14, -9, 22, .8), (*tip, .8)], lambda i, j, k: WOOD_MID)
    both(parts, "Arm", arm, (7, 0, 23))
    return parts


def ice_penguin():
    """A frozen penguin with a bundle of dynamite on its head: the fuse burns on top."""
    body = {}
    ellipsoid(body, (0, 0, 14), (8, 7.5, 11.5), lambda i, j, k: PENGUIN)
    front = front_of(body)
    for (i, k), j in front.items():
        if k < 18 and abs(i + .5) < 6.2 - max(0, k - 14) * .6:
            body[(i, j, k)] = SNOW_LIGHT if (i + k) % 7 else SNOW_MID
        if 18 <= k <= 22 and 1 < abs(i + .5) < 6:
            body[(i, j, k)] = SNOW_LIGHT
    box(body, -2, 1, -12, -7, 17, 18, ORANGE)
    box(body, -1, 0, -13, -11, 16, 17, CLAY_MID)
    box(body, -4, 3, -8, -8, 12, 13, ICE_LIGHT)  # frozen bib
    for i, n in ((-4, 3), (-2, 5), (0, 3), (2, 6), (3, 2)):
        hang(body, i, -8, 11, n, ICE_LIGHT)
    for base, tip in (((4, 5, 20), (8, 11, 25)), ((-4, 5, 18), (-8, 12, 21)), ((0, 6, 14), (0, 14, 16)), ((5, 4, 10), (10, 9, 12))):
        crystal(body, base, tip, 2, ice)
    eyes = angry_eyes(body, (2, 3, 4), 19, 21, FROST_DARK)
    disc(body, 4.5, 25, 26, WALRUS_DARK)  # strap
    for i, j in ((-3, -2), (0, -2), (-3, 1), (0, 1)):  # dynamite
        box(body, i, i + 2, j, j + 2, 25, 32, lambda a, b, k: SNOW_LIGHT if k in (28, 29) else RED)
    disc(body, 3.6, 30, 30, PENGUIN)
    fuse = {}
    box(fuse, -1, 0, 0, 1, 33, 36, ORANGE_GLOW)
    fuse[(-2, 0, 35)] = fuse[(1, 1, 36)] = fuse[(0, 0, 37)] = ORANGE_GLOW
    parts = {"Body": (body, (0, 0, 4)), "Eyes": (eyes, (0, 0, 4)), "Fuse": (fuse, (0, 1, 33))}
    leg = {}
    box(leg, 2, 4, -1, 1, 1, 4, CLAY_MID)
    box(leg, 1, 6, -6, 1, 0, 1, ORANGE)
    for i in (2, 4):
        leg.pop((i, -6, 0)), leg.pop((i, -6, 1))
    both(parts, "Leg", leg, (3, 0, 4))
    arm = {}
    for n in range(13):  # flippers held away from the body
        i = 7 + n // 3
        box(arm, i, i + 1, -2 + n // 6, 2 - n // 6, 20 - n, 20 - n, PENGUIN if n < 11 else ICE_LIGHT)
    both(parts, "Arm", arm, (7.5, 0, 20))
    return parts


def walrus_guard():
    """A bulky walrus on its hind flippers, with a harpoon and a slab of ice as a shield."""
    skin = ramp([(8, WALRUS_DARK), (24, WALRUS_MID), (99, WALRUS_LIGHT)], .25)
    parts = {}
    leg = {}
    box(leg, 1, 7, -3, 3, 2, 11, skin)
    box(leg, 1, 8, -7, 3, 0, 2, WALRUS_DARK)
    for i in (2, 4, 6):
        box(leg, i, i, -8, -8, 0, 1, WALRUS_LIGHT)
    both(parts, "Leg", leg, (4, 0, 10))
    torso = {}
    ellipsoid(torso, (0, 1, 20), (11, 8.5, 12), skin)
    for k in (14, 19, 25):  # skin folds
        for (i, j, kk) in list(torso):
            if kk == k and (i * i / 110 + (j - 1) ** 2 / 60) > .72:
                torso[(i, j, kk)] = WALRUS_DARK
    speckle(torso, WALRUS_LIGHT, .08)
    for n, i in enumerate(range(-9, 9)):  # fur collar
        box(torso, i, i, -5, 6, 29, 31 + n % 2, SNOW_MID if n % 3 else SNOW_LIGHT)
    parts["Torso"] = (torso, (0, 0, 11))
    head = {}
    ellipsoid(head, (0, -1, 36), (7.5, 7, 6.6), skin)
    for s in (-1, 1):  # muzzle, whiskers and tusks
        ellipsoid(head, (2.6 * s, -8, 34), (3.2, 3, 2.8), lambda i, j, k: WALRUS_LIGHT)
        i = 3 if s > 0 else -4
        for a, k in ((3, 35), (4, 34), (3, 33)):
            p = a if s > 0 else -a - 1
            head[(p, -11, k)] = WALRUS_DARK
        box(head, i - (s < 0), i + (s > 0), -10, -9, 28, 32, BONE)
        box(head, i, i, -11, -9, 23, 28, BONE)
    box(head, -1, 0, -11, -10, 36, 37, WALRUS_DARK)
    disc(head, 7, 40, 42, WALRUS_DARK)  # leather helmet with horns
    disc(head, 5, 43, 44, IRON)
    for s in (-1, 1):
        tube(head, [(6 * s, 0, 41, 1.6), (10 * s, 0, 43, 1.4), (11 * s, -1, 48, .8)], lambda i, j, k: BONE)
    front = front_of(head)
    eyes = {}
    for i in (-5, -4, 3, 4):
        for k in (38, 39):
            eyes[(i, front[(i, k)] - 1, k)] = EYE
            head[(i, front[(i, k)], k)] = WALRUS_DARK
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    left = {}
    dj, _ = limb(left, 10, 13, -3, 2, 27, 11, skin, slope=.5)
    box(left, 9, 13, -5 + dj, 1 + dj, 13, 17, WALRUS_DARK)
    parts["LeftArm"] = (left, (11, 0, 26))
    right = {}
    box(right, -14, -11, -3, 2, 20, 28, skin)
    box(right, -14, -10, -6, 1, 13, 20, WALRUS_DARK)
    box(right, -13, -12, -20, 8, 16, 17, WOOD_MID)  # harpoon
    box(right, -13, -12, -26, -20, 16, 17, SUIT_MID)
    box(right, -15, -10, -22, -21, 16, 17, SUIT_DARK)
    box(right, -13, -12, 3, 5, 15, 18, ROPE)
    parts["RightArm"] = (right, (-12, 0, 26))
    shield = {}
    for k in range(1, 30):
        for i in range(-12, 12):
            edge = 29 - (i * 5) % 7 - abs(i + 2) // 3
            side = 12 - (k * 3) % 4 // 2
            if k <= edge and abs(i + .5) < side:
                for j in range(-14, -10):
                    shield[(i, j, k)] = SNOW_LIGHT if k > edge - 2 else ice(i, j, k)
    for i, k in ((-7, 10), (4, 22), (6, 8), (-3, 19)):  # things frozen in the ice
        ellipsoid(shield, (i, -14, k), (2, 1.2, 1.4), lambda a, b, c: FROST_DARK)
    parts["Shield"] = (shield, (0, -10, 16))
    parts["ShieldCracks"] = (shield_cracks(shield, CRACKS), (0, -10, 16))
    return parts


def ice_witch():
    """A floating witch with a crown of icicles and a snowflake staff."""
    robe = ramp([(7, SNOW_LIGHT), (12, ICE_LIGHT), (20, ICE_DARK), (99, WATER_DEEP)], .3)
    torso = {}
    for k in range(2, 30):
        r = 4.4 + max(0, 22 - k) * .27
        disc(torso, r, k, k, lambda i, j, kk, k=k: robe(i, j, k))
    for (i, j) in sorted({(i, j) for (i, j, k) in torso if k == 2}):  # icicles under the robe
        if (i * 3 + j * 5) % 4 == 0:
            hang(torso, i, j, 1, 1 + (i * i + j) % 4, ICE_LIGHT)
    disc(torso, 5.4, 21, 22, SNOW_LIGHT)
    for s in (-1, 1):
        crystal(torso, (6 * s, 0, 28), (12 * s, 1, 35), 2, ice)
    box(torso, -4, 3, -6, -5, 24, 29, WATER_DEEP)
    for i in range(-5, 5):  # white hair down the back
        box(torso, i, i, 5, 6, 14 + (i * 3) % 5, 30, SNOW_MID if i % 2 else SNOW_LIGHT)
    box(torso, -4, 3, -8, -5, 11, 20, WATER_DEEP)
    parts = {"Torso": (torso, (0, 0, 14)), "Cross": (green_cross(torso, -9, 15), (0, 0, 14))}
    head = {}
    box(head, -4, 3, -5, 4, 31, 39, FROST_LIGHT)
    box(head, -5, 4, -3, 5, 29, 41, lambda i, j, k: SNOW_MID if (i + j) % 3 == 0 else SNOW_LIGHT)
    box(head, -4, 3, -5, -5, 39, 40, SNOW_LIGHT)
    box(head, -1, 0, -8, -6, 34, 36, FROST_MID)  # long nose
    head[(-1, -9, 34)] = head[(0, -9, 34)] = FROST_MID
    box(head, -2, 1, -6, -6, 32, 32, NAVY)
    for s in (-1, 1):
        for a in (1, 2, 3):
            head[(a if s > 0 else -a - 1, -6, 37 + a // 2)] = FROST_DARK
    disc(head, 6, 41, 42, ICE_MID)
    for i, j, h in ((0, -5, 10), (-4, -3, 7), (4, -3, 7), (-5, 1, 5), (5, 1, 5), (0, 4, 6)):
        crystal(head, (i, j, 43), (i * 1.5, j, 43 + h), 1.5, lambda a, b, c: ICE_GLOW if c > 47 else ICE_LIGHT)
    eyes = {}
    for i in (-3, 1):
        box(eyes, i, i + 1, -6, -6, 35, 36, GREEN_GLOW)
    parts["Head"] = (head, (0, 0, 30))
    parts["Eyes"] = (eyes, (0, 0, 30))
    left = {}
    dj, _ = limb(left, 6, 9, -2, 2, 28, 10, lambda i, j, k: WATER_DEEP if k > 21 else ICE_DARK, slope=.7)
    box(left, 5, 10, -4 + dj, 3 + dj, 16, 18, SNOW_LIGHT)
    for i in (6, 8, 9):
        box(left, i, i, -8 + dj, -4 + dj, 17, 17, FROST_LIGHT)
    parts["LeftArm"] = (left, (7, 0, 27))
    right = {}
    dj, _ = limb(right, -10, -7, -2, 2, 28, 10, lambda i, j, k: WATER_DEEP if k > 21 else ICE_DARK, slope=.7)
    j = -3 + dj
    box(right, -11, -7, j - 1, j + 3, 17, 19, SNOW_LIGHT)
    box(right, -9, -8, j, j + 1, 0, 37, ICE_DARK)
    for n in range(-6, 7):  # snowflake
        for p in ((n, 0), (0, n), (round(n * .7), round(n * .7)), (round(n * .7), -round(n * .7))):
            box(right, -9 + p[0], -8 + p[0], j, j, 43 + p[1], 43 + p[1], ICE_GLOW)
    parts["RightArm"] = (right, (-8, 0, 27))
    return parts


def yeti_giant():
    """A huge white ape with a blue face, curled horns and an ice club (big voxels)."""
    fur = ramp([(5, SNOW_DARK), (16, SNOW_MID), (99, SNOW_LIGHT)], .35)
    parts = {}
    leg = {}
    box(leg, 1, 6, -3, 3, 2, 13, fur)
    box(leg, 1, 7, -6, 3, 0, 2, FROST_MID)
    for i in (1, 3, 5, 7):
        leg[(i, -7, 0)] = PENGUIN
    for i in range(1, 7):
        hang(leg, i, -4, 8 - i % 3, 4 + i % 2, SNOW_MID)
    both(parts, "Leg", leg, (3.5, 0, 13))
    torso = {}
    ellipsoid(torso, (0, 1, 23), (9.5, 7, 11.5), fur)
    front = front_of(torso)
    for (i, k), j in front.items():  # bare chest
        if 24 < k < 31 and 0 < abs(i + .5) < 5.5:
            torso[(i, j, k)] = FROST_MID if k > 25 else FROST_DARK
        if 18 <= k <= 23 and abs(i + .5) < 4:
            torso[(i, j, k)] = FROST_DARK if k in (18, 21) or i in (-1, 0) and k % 3 == 0 else FROST_MID
    for i in range(-8, 8):  # shaggy edge
        hang(torso, i, -4, 15, 2 + (i * 3) % 4, SNOW_MID)
        hang(torso, i, 5, 16, 3 + (i * 5) % 4, SNOW_DARK)
    for base, tip in (((-4, 6, 30), (-6, 11, 37)), ((2, 7, 28), (3, 13, 33)), ((6, 5, 30), (9, 9, 38))):
        crystal(torso, base, tip, 2, ice)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    ellipsoid(head, (0, -5, 35), (5.5, 5, 5.5), fur)
    box(head, -4, 3, -10, -8, 31, 37, FROST_MID)
    box(head, -4, 3, -11, -11, 31, 33, FROST_DARK)
    box(head, -3, 2, -12, -12, 31, 33, MOUTH)
    for i in (-3, 2):
        box(head, i, i, -12, -12, 32, 34, BONE)
    head[(-1, -12, 33)] = head[(0, -12, 31)] = BONE
    box(head, -1, 0, -11, -11, 34, 34, PENGUIN)
    box(head, -4, 3, -11, -10, 37, 38, SNOW_LIGHT)
    for s in (-1, 1):
        tube(head, [(5 * s, -4, 38, 1.5), (9 * s, -4, 39, 1.4), (10 * s, -6, 43, 1.1), (8 * s, -8, 45, .8)], lambda i, j, k: FROST_DARK if (i + k) % 4 == 0 else SHARK_DARK)
    for i in range(-3, 3):
        hang(head, i, -10, 30, 2 + (i * 5) % 3, SNOW_LIGHT)  # beard
    parts["Head"] = (head, (0, -3, 31))
    eyes = {}
    for i in (-3, 1):
        box(eyes, i, i + 1, -11, -11, 35, 36, EYE)
    parts["Eyes"] = (eyes, (0, -3, 31))
    for side in (1, -1):
        arm = {}
        ellipsoid(arm, (11, 0, 29), (4, 4.5, 4.5), fur)
        tube(arm, [(12, 0, 28, 3), (13, -1, 18, 2.8), (13, -3, 11, 3.4)], fur)
        for n, j in enumerate((-3, 0, 2)):
            hang(arm, 15, j, 17, 4 + n, SNOW_MID)
        box(arm, 10, 15, -7, 0, 5, 9, FROST_MID)
        if side > 0:
            for i in (10, 12, 14):
                box(arm, i, i + 0, -8, -7, 3, 6, PENGUIN)
        else:
            box(arm, 12, 13, -12, 3, 6, 7, FROST_DARK)
            for j, r in ((-12, 3), (-15, 4.4), (-18, 4.6), (-21, 3.4)):
                ellipsoid(arm, (13, j, 7), (r, 2.6, r), ice)
            for tip in ((13, -27, 8), (20, -18, 8), (13, -18, 14), (6, -16, 7)):
                crystal(arm, (13, -18, 7), tip, 1.8, lambda i, j, k: ICE_LIGHT)
            arm = mirror(arm)
        parts["LeftArm" if side > 0 else "RightArm"] = (arm, (11 * side, 0, 30))
    return parts


ROLES = [
    ("IceZombie", ice_zombie, VOXEL), ("PolarWolf", polar_wolf, VOXEL), ("SnowOwl", snow_owl, VOXEL),
    ("IceSpider", ice_spider, VOXEL), ("SnowmanSpitter", snowman_spitter, VOXEL), ("IcePenguin", ice_penguin, VOXEL),
    ("WalrusGuard", walrus_guard, VOXEL), ("IceWitch", ice_witch, VOXEL), ("YetiGiant", yeti_giant, BIG),
]
