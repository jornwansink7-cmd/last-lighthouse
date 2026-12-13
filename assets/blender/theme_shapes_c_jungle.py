# The nine enemies of the jungle temple (block 3c). Same rules as theme_shapes_a.py and _a2.py.
import math

import voxel_kit as kit
from theme_shapes_a import both, eye_boxes
from theme_shapes_a2 import CRACKS, disc, green_cross, shield_cracks
from voxel_kit import box, cracks, ellipsoid, front_of, hang, limb, mirror, ramp, speckle, tube

globals().update(kit.COLORS)

VOXEL = 0.125
BIG = 0.375


def brick(i, j, k):
    """Temple stone in courses of four voxels."""
    if k % 4 == 0 or (i + (k // 4 % 2) * 3) % 6 == 0:
        return TEMPLE_DARK
    return TEMPLE_LIGHT if (i // 6 + k // 4) % 3 == 0 else TEMPLE_MID


def bark(i, j, k):
    return BARK_DARK if (i * 2 + j * 3) % 5 == 0 else (BARK_LIGHT if (i * 3 + j + k // 5) % 7 == 0 else BARK_MID)


def leaf(i, j, k):
    return LEAF_LIGHT if (i + j + k) % 5 == 0 else (LEAF_DARK if (i * 3 + k) % 4 == 0 else LEAF_MID)


def ape_zombie():
    """A rotting ape in a torn explorer's vest, with arms down to its knees."""
    fur = ramp([(8, APE_DARK), (26, APE_MID), (99, APE_MID)], .5)
    parts = {}
    leg = {}
    box(leg, 1, 6, -2, 2, 2, 11, fur)
    box(leg, 1, 6, -6, 2, 0, 2, APE_LIGHT)
    for i in (1, 3, 5):
        leg[(i, -7, 0)] = APE_LIGHT
    both(parts, "Leg", leg, (3.5, 0, 11))
    torso = {}
    ellipsoid(torso, (0, 0, 20), (8.5, 6, 11), fur)
    front = front_of(torso)
    for (i, k), j in front.items():  # bare belly with a wound
        if abs(i + .5) < 4.5 and 13 < k < 27:
            torso[(i, j, k)] = APE_LIGHT
    for k in (17, 19, 21):
        for i in range(0, 4):
            torso[(i, front[(i, k)], k)] = BONE
            torso[(i, front[(i, k + 1)], k + 1)] = PETAL_DARK
    for (i, j, k) in list(torso):  # vest
        if k > 15 and (abs(i + .5) > 4.5 or j > 0) and (i + 1, j, k) not in torso or (j > 0 and (i, j + 1, k) not in torso and k > 14):
            torso[(i, j, k)] = LEAF_DARK if (i + k) % 6 else SOIL_LIGHT
    parts["Torso"] = (torso, (0, 0, 12))
    head = {}
    ellipsoid(head, (0, -3, 35), (6, 5.5, 6), fur)
    ellipsoid(head, (0, -7, 32), (4.6, 3.6, 3.4), lambda i, j, k: APE_LIGHT)  # muzzle
    for s in (-1, 1):
        ellipsoid(head, (6.5 * s, -2, 35), (1.8, 1.4, 2.4), lambda i, j, k: APE_LIGHT)
    box(head, -5, 4, -9, -7, 35, 38, APE_LIGHT)
    box(head, -5, 4, -10, -7, 38, 39, APE_DARK)  # brow
    front = front_of(head)
    for i in range(-4, 4):
        for k in (30, 31):
            head[(i, front[(i, k)], k)] = MOUTH if k == 30 or i % 2 else BONE
    for i in (-3, 2):
        head[(i, front[(i, 32)], 32)] = BONE
        head[(i, front[(i, 31)], 31)] = BONE
    for i in (-2, 1):
        head[(i, front[(i, 34)], 34)] = MOUTH
    for i in range(-2, 2):  # tuft
        hang(head, i, -1, 43 - abs(i), 3, APE_DARK)
    tube(head, [(-6, -4, 40, 1), (0, -7, 41, 1), (6, -3, 39, 1)], leaf)  # vine round its head
    eyes = eye_boxes((-4, -3, 2, 3), -10, -10, 36, 37)
    parts["Head"] = (head, (0, -2, 30))
    parts["Eyes"] = (eyes, (0, -2, 30))
    arm = {}
    ellipsoid(arm, (10, 0, 27), (3, 3.6, 4), fur)
    tube(arm, [(11, 0, 26, 2.4), (12, -4, 19, 2.2), (12, -9, 13, 2.4)], fur)
    ellipsoid(arm, (12, -11, 11), (2.8, 3, 2.6), lambda i, j, k: APE_LIGHT)
    for i in (9, 11, 13):
        box(arm, i, i, -16, -12, 9, 10, APE_LIGHT)
        arm[(i, -17, 9)] = BONE_DARK
    both(parts, "Arm", arm, (10, 0, 28))
    return parts


def jaguar():
    """A long low jaguar with rosettes, huge fangs and a swinging tail."""
    def coat(i, j, k):
        if k < 11:
            return JAGUAR_LIGHT
        a, b = j % 5, (k + (j // 5 % 2) * 2 + abs(i) // 2) % 5
        return JAGUAR_SPOT if (a in (0, 2) and b == 1) or (a == 1 and b in (0, 2)) else JAGUAR_MID
    body = {}
    ellipsoid(body, (0, -5, 14), (4.8, 6.5, 5), coat)
    ellipsoid(body, (0, 5, 14), (4.2, 7, 4.4), coat)
    tube(body, [(-5, -7, 12, 1), (0, -7, 19, 1), (5, -7, 12, 1)], lambda i, j, k: JADE_MID)  # temple collar
    head = {}
    tube(head, [(0, -8, 16, 3.4), (0, -11, 19, 3.4)], coat)
    ellipsoid(head, (0, -13, 20), (5, 4.6, 4.4), coat)
    box(head, -3, 2, -20, -15, 18, 20, JAGUAR_LIGHT)
    box(head, -1, 0, -21, -20, 20, 20, PINK)
    box(head, -3, 2, -19, -14, 14, 15, JAGUAR_LIGHT)  # open jaw
    box(head, -2, 1, -18, -13, 16, 17, MOUTH)
    for i in (-3, 2):
        box(head, i, i, -20, -20, 15, 18, BONE)
        box(head, i, i, -18, -18, 16, 16, BONE)
    for i in (-5, -4, 3, 4):
        box(head, i, i, -13, -12, 23, 26 - (i in (-5, 4)), JAGUAR_SPOT)
    for i in (-4, 3):
        head[(i, -14, 24)] = PINK
    eyes = {}
    for i in (-4, 2):
        box(eyes, i, i + 1, -18, -17, 21, 22, ALIEN_GLOW)
        box(head, i, i + 1, -16, -15, 20, 23, JAGUAR_SPOT)
    parts = {"Body": (body, (0, 0, 14)), "Head": (head, (0, -8, 16)), "Eyes": (eyes, (0, -8, 16))}
    for name, j in (("FrontLeg", -7), ("BackLeg", 7)):
        leg = {}
        back = int(j > 0)
        box(leg, 2, 5, j - 2 - back, j + 1 + back, 8, 14, coat)
        box(leg, 2, 4, j - 1 + back, j + 1 + back, 2, 8, lambda i, b, k: JAGUAR_SPOT if k in (4, 7) else JAGUAR_MID)
        box(leg, 2, 5, j - 3, j + 1 + back, 0, 1, JAGUAR_LIGHT)
        for i in (2, 4):
            leg[(i, j - 4, 0)] = BONE
        both(parts, name, leg, (3, j, 13))
    tail = {}
    tube(tail, [(0, 11, 15, 1.6), (0, 17, 14, 1.5), (0, 22, 17, 1.4), (0, 24, 22, 1.5)],
         lambda i, j, k: JAGUAR_SPOT if (j + k) % 5 < 2 or k > 21 else JAGUAR_MID)
    parts["Tail"] = (tail, (0, 11, 15))
    return parts


def parrot():
    """A scarlet macaw gone mad: big hooked beak, three-coloured wings and a long tail."""
    def feathers(i, j, k):
        return PETAL_DARK if (i * 3 + j + k * 2) % 9 == 0 else PARROT_RED
    body = {}
    ellipsoid(body, (0, 0, 9), (4.6, 5.5, 6), feathers)
    for i in (-3, 2):
        box(body, i, i, -2, 0, 1, 3, GRAVE_DARK)
        for a in (i - 1, i, i + 1):
            box(body, a, a, -4, -2, 1, 1, GRAVE_DARK)
    head = {}
    ellipsoid(head, (0, -5, 17), (5, 5, 5), feathers)
    for s in (-1, 1):  # white cheeks with stripes
        for j in range(-9, -4):
            for k in range(14, 20):
                i = next((a for a in range(6, 0, -1) if (a if s > 0 else -a - 1, j, k) in head), None)
                if i:
                    head[(i if s > 0 else -i - 1, j, k)] = PARROT_RED if k == 15 else SUIT_LIGHT
    tube(head, [(0, -10, 17, 2.4), (0, -13, 16, 2), (0, -15, 13, 1.4), (0, -15, 11, .8)], lambda i, j, k: BONE if k > 15 else GRAVE_DARK)
    tube(head, [(0, -9, 13, 1.8), (0, -12, 12, 1.2)], lambda i, j, k: MOUTH)
    for n, h in enumerate((4, 6, 5, 3)):  # crest
        box(head, -1, 0, -6 + n * 2, -5 + n * 2, 21, 21 + h, PARROT_YELLOW if h > 4 else PARROT_RED)
    front = front_of(head)
    eyes = {}
    for i in (-4, 2):
        for a in (i, i + 1):
            for k in (18, 19):
                eyes[(a, min(front.get((a, k), -9), -8) - 1, k)] = EYE
    parts = {"Body": (body, (0, 0, 9)), "Head": (head, (0, -3, 13)), "Eyes": (eyes, (0, -3, 13))}
    wing = {}
    for n in range(4, 25):
        up = 11 + n // 4 if n < 13 else 14 - (n - 13) // 5
        rear = 9 - n // 5 + n % 2 * 2
        for j in range(-4 + max(0, n - 18) // 2, rear + 1):
            depth = j + 4
            wing[(n, j, up)] = (PARROT_RED if n < 20 else PARROT_BLUE) if depth < 4 else (PARROT_YELLOW if depth < 7 else PARROT_BLUE)
        box(wing, n, n, -4 + max(0, n - 18) // 2, -2, up, up + 1, PARROT_RED if n < 20 else PARROT_BLUE)
    both(parts, "Wing", wing, (4, 0, 11))
    tail = {}
    for i in range(-3, 3):
        length = (12, 16, 20, 20, 16, 12)[i + 3]
        for j in range(5, 5 + length):
            box(tail, i, i, j, j, 8 - j // 7, 8 - j // 7, PARROT_RED if j < 10 else (PARROT_YELLOW if j < 13 else PARROT_BLUE))
    parts["Tail"] = (tail, (0, 4, 8))
    return parts


def tree_frog():
    """A poisonous tree frog with bulging eyes, suckers for hands and folded back legs."""
    def skin(i, j, k):
        if k < 5:
            return JAGUAR_LIGHT
        return PARROT_BLUE if abs(abs(i + .5) - 6) < 1 and (j + k) % 4 < 3 else (FROG_LIGHT if (i * 5 + j * 3) % 11 == 0 else FROG_MID)
    body = {}
    ellipsoid(body, (0, 1, 8), (7.5, 9, 5), skin)
    ellipsoid(body, (0, -6, 10), (7, 6, 4.6), skin)
    front = front_of(body)
    for (i, k), j in front.items():  # wide mouth
        if k in (8, 9) and abs(i + .5) < 6.5:
            body[(i, j, k)] = MOUTH
    for i in (-1, 0):  # tongue
        hang(body, i, front[(i, 8)] - 1, 8, 3, PETAL_MID)
    for s in (-1, 1):
        ellipsoid(body, (4.5 * s, -7, 15), (3, 3, 3), lambda i, j, k: FROG_DARK)
    for i, j in ((-3, 3), (2, 5), (0, 0), (-5, 6), (4, 1)):
        top = max(k for (a, b, k) in body if a == i and b == j)
        box(body, i, i + 1, j, j + 1, top, top + 1, PARROT_YELLOW)
    eyes = {}
    for s in (-1, 1):
        ellipsoid(eyes, (4.5 * s, -9, 15), (2.2, 1.8, 2.2), lambda i, j, k: EYE)
    for p in list(eyes):
        body.pop(p, None)
        if p[0] in (-5, 4) and p[1] < -9:  # slit pupil
            body[p] = MOUTH
            eyes.pop(p)
    parts = {"Body": (body, (0, 0, 8)), "Eyes": (eyes, (0, 0, 8))}
    suckers = lambda leg, x, y: [ellipsoid(leg, (x + a, y + b, 1), (1.5, 1.5, 1.3), lambda i, j, k: PETAL_MID) for a, b in ((-2.5, -2), (0, -3.5), (2.5, -2))]
    claw = {}
    tube(claw, [(6, -6, 7, 1.8), (10, -7, 8, 1.6), (11, -11, 2, 1.5)], lambda i, j, k: FROG_MID if (j + k) % 4 else FROG_DARK)
    suckers(claw, 11, -12)
    both(parts, "Claw", claw, (6, -6, 7))
    leg = {}
    tube(leg, [(5, 6, 7, 2.6), (12, 2, 11, 2.4), (9, 10, 3, 1.8), (12, 6, 1, 1.6)], lambda i, j, k: FROG_DARK if (i + j + k) % 5 == 0 else FROG_MID)
    suckers(leg, 13, 4)
    both(parts, "Leg", leg, (5, 6, 7))
    return parts


def jungle_viper():
    """A green viper, coiled round a broken temple pillar, with venom dripping from its fangs."""
    def scales(i, j, k):
        return VIPER_DARK if (i + j + k) % 6 < 2 and (k * 3 + i) % 4 else (VIPER_LIGHT if (i * 3 + j * 5 + k) % 13 == 0 else VIPER_MID)
    torso = {}
    for k in range(0, 20):  # pillar
        r = 6.4 if k < 3 else 4.6
        if k > 16:
            r -= (k % 2) * .6
        disc(torso, r, k, k, lambda i, j, kk: brick(i + j, j, kk), (0, 1))
    points = []
    for n in range(0, 19):  # two and a half turns
        a = n * math.pi * 5 / 18 - math.pi / 2
        points.append((math.cos(a) * (8.4 - n * .12), 1 + math.sin(a) * (8 - n * .12), 2.5 + n * .95, 2.6 - n * .03))
    tube(torso, points, scales)
    x, y, z, _ = points[-1]
    tube(torso, [(x, y, z, 2.4), (x * .6, 3, 24, 2.4), (0, 1, 29, 2.4)], scales)
    parts = {"Torso": (torso, (0, 0, 4))}
    tail = {}
    tube(tail, [(3, -8, 2, 2), (9, -9, 2, 1.6), (13, -6, 3, 1.2), (15, -2, 5, .8)], lambda i, j, k: scales(i, j, k) if i < 13 else PARROT_YELLOW)
    parts["Tail"] = (tail, (3, -8, 2))
    head = {}
    tube(head, [(0, 1, 28, 2.5), (0, -2, 33, 2.6)], scales)
    for j in range(-13, 0):  # flat arrow head
        half = 2.5 + (j + 13) * .55 if j < -4 else 7 - (j + 4) * .9
        for i in range(-8, 8):
            if abs(i + .5) <= half:
                box(head, i, i, j, j, 34, 37 - (j < -9) - (abs(i + .5) > half - 1.2), scales)
                if j > -12 and abs(i + .5) <= half - 1:
                    head[(i, j, 33)] = MOUTH
                    head[(i, j + 1, 29)] = VIPER_LIGHT
                    head[(i, j + 1, 30)] = PETAL_MID
    box(head, -3, 2, -2, 0, 29, 33, MOUTH)
    for i in (-3, 2):  # fangs with venom
        box(head, i, i, -11, -11, 31, 33, BONE)
        head[(i, -11, 30)] = ALIEN_GLOW
        head[(i, -11, 28)] = ALIEN_GLOW
    box(head, 0, 0, -16, -8, 31, 31, PETAL_MID)  # forked tongue
    head[(-1, -17, 31)] = head[(1, -17, 31)] = PETAL_MID
    for s in (-1, 1):
        box(head, 3 if s > 0 else -5, 4 if s > 0 else -4, -9, -5, 37, 38, VIPER_DARK)
    eyes = {}
    for i in (-5, 3):
        box(eyes, i, i + 1, -10, -9, 36, 37, EYE)
    for p in eyes:
        head.pop(p, None)
    parts["Head"] = (head, (0, 0, 30))
    parts["Eyes"] = (eyes, (0, 0, 30))
    return parts


def stink_flower():
    """A huge rotten flower on root legs: five spotted petals round a toothed mouth full of gas."""
    body = {}
    ellipsoid(body, (0, 0, 10), (5.5, 5.5, 6), leaf)
    for n in range(5):  # petals stand up like a collar
        a = math.pi / 2 + n * math.tau / 5
        for t in range(0, 22):
            f = t / 21
            r = 4 + f * 9
            half = 5 * math.sin(math.pi * (.18 + f * .74))
            for w in range(-6, 7):
                if abs(w) <= half:
                    x = math.cos(a) * r - math.sin(a) * w
                    z = 19 + math.sin(a) * r + math.cos(a) * w
                    y = -4 + f * f * 4
                    spot = (t // 3 * 5 + w // 2 * 3) % 7 == 0
                    c = PETAL_DARK if abs(w) > half - 1 or t > 19 else (PETAL_LIGHT if spot else PETAL_MID)
                    for d in (0, 1):
                        body.setdefault((math.floor(x), round(y) + d, math.floor(z)), c if d == 0 else PETAL_DARK)
    for i in range(-7, 7):  # mouth ring
        for k in range(12, 26):
            d = math.hypot(i + .5, k + .5 - 19)
            if d < 6.6:
                box(body, i, i, -2, -1, k, k, LEAF_DARK if (i + k) % 4 else LEAF_MID)  # closed back
                if d > 4.6:
                    box(body, i, i, -7, -3, k, k, PETAL_LIGHT if (i + k) % 3 else PETAL_MID)
                else:
                    box(body, i, i, -4, -3, k, k, CURSE_GLOW if d < 2.6 else MOUTH)
    for n in range(8):  # teeth point inwards
        a = n * math.tau / 8 + .39
        i, k = math.floor(math.cos(a) * 4.4), math.floor(19 + math.sin(a) * 4.4)
        body[(i, -6, k)] = body[(i, -5, k)] = BONE
        i, k = math.floor(math.cos(a) * 3.4), math.floor(19 + math.sin(a) * 3.4)
        body[(i, -6, k)] = BONE
    for s in (-1, 1):  # eyes on stalks
        tube(body, [(4 * s, 1, 24, 1), (7 * s, -4, 31, 1)], lambda i, j, k: LEAF_MID)
    eyes = {}
    for s in (-1, 1):
        ellipsoid(eyes, (7 * s, -5, 33), (2.2, 2.2, 2.2), lambda i, j, k: EYE)
        for i in (6, 7):
            p = (i if s > 0 else -i - 1, -8, 33)
            eyes.pop(p, None)
            body[p] = MOUTH
    fuse = {}  # swollen stamens that are about to burst
    for i, j, h in ((-2, 0, 6), (1, 1, 8), (0, -2, 4)):
        box(fuse, i, i, j, j, 33, 33 + h, PARROT_YELLOW)
        box(fuse, i - 1, i + 1, j - 1, j + 1, 33 + h, 35 + h, ALIEN_GLOW)
    parts = {"Body": (body, (0, 0, 6)), "Eyes": (eyes, (0, 0, 6)), "Fuse": (fuse, (0, 0, 33))}
    leg = {}
    tube(leg, [(3, 0, 8, 1.8), (5, 0, 4, 1.6), (5, 0, 1, 1.6)], bark)
    for x, y in ((3, -5), (6, -5), (8, 0), (4, 4)):
        tube(leg, [(5, 0, 1, 1.1), (x, y, .6, .8)], bark)
    both(parts, "Leg", leg, (3, 0, 8))
    arm = {}
    tube(arm, [(5, 1, 11, 1.1), (10, 0, 9, 1.1), (13, -3, 12, 1)], leaf)
    for n in range(8):
        half = (1, 2, 3, 3, 3, 2, 1, 0)[n]
        box(arm, 13 - half, 13 + half, -4 - n // 2, -4 - n // 2, 12 + n, 12 + n, lambda i, j, k: LEAF_LIGHT if i == 13 else LEAF_MID)
    both(parts, "Arm", arm, (5, 1, 11))
    return parts


def temple_guard():
    """A stone statue come alive, with a feathered mask and a carved sun stone as its shield."""
    parts = {}
    leg = {}
    box(leg, 1, 6, -3, 2, 0, 13, brick)
    box(leg, 1, 6, -5, 2, 0, 3, TEMPLE_MID)
    box(leg, 1, 6, -4, 3, 8, 9, JADE_MID)
    both(parts, "Leg", leg, (3.5, 0, 14))
    torso = {}
    box(torso, -7, 6, -4, 3, 14, 18, TEMPLE_DARK)
    box(torso, -8, 7, -5, 4, 19, 30, brick)
    box(torso, -2, 1, -6, -5, 8, 18, PETAL_MID)  # loincloth
    box(torso, -2, 1, -6, -5, 10, 11, BRASS)
    for s in (-1, 1):
        box(torso, 7 if s > 0 else -11, 10 if s > 0 else -8, -5, 4, 27, 32, TEMPLE_LIGHT)
        box(torso, 8 if s > 0 else -10, 9 if s > 0 else -9, -6, -6, 28, 30, JADE_MID)
    for i, j, n in ((-8, -6, 9), (-6, -6, 5), (5, -6, 12), (7, -6, 6), (-4, 5, 14), (3, 5, 10)):  # vines
        hang(torso, i, j, 30, n, LEAF_MID if n % 2 else LEAF_DARK)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    box(head, -6, 5, -6, 4, 31, 42, brick)
    box(head, -5, 4, -8, -6, 32, 42, JADE_MID)  # jade mask
    box(head, -5, 4, -8, -8, 40, 40, JADE_DARK)
    box(head, -1, 0, -10, -8, 35, 39, JADE_LIGHT)
    box(head, -4, 3, -9, -8, 32, 34, MOUTH)
    for i in (-4, -2, 1, 3):
        head[(i, -9, 34)] = head[(i, -9, 32)] = BONE
    for s in (-1, 1):
        box(head, 6 if s > 0 else -8, 7 if s > 0 else -7, -5, -2, 33, 37, BRASS)
        box(head, 2 if s > 0 else -5, 4 if s > 0 else -3, -8, -8, 36, 39, JADE_DARK)
    for n, i in enumerate(range(-7, 8, 2)):  # feather crown
        h = 12 - abs(i) // 1 * .8
        lean = i // 3
        for t in range(int(h)):
            x = i + lean * t // 5
            box(head, x - 1, x, -4, -3, 43 + t, 43 + t, (PARROT_BLUE if t > h - 4 else (PARROT_RED, LEAF_MID, PARROT_YELLOW)[n % 3]))
    box(head, -7, 6, -7, 4, 42, 44, BRASS)
    eyes = {}
    for i in (-4, 2):
        box(eyes, i, i + 1, -9, -9, 37, 38, ALIEN_GLOW)
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    left = {}
    dj, _ = limb(left, 8, 11, -3, 2, 28, 11, brick, slope=.5)
    box(left, 8, 11, -4 + dj, 1 + dj, 14, 18, TEMPLE_DARK)
    parts["LeftArm"] = (left, (9.5, 0, 28))
    right = {}
    box(right, -12, -9, -3, 2, 15, 28, brick)
    box(right, -12, -9, -5, 1, 12, 16, TEMPLE_DARK)
    box(right, -11, -10, -17, 2, 13, 15, WOOD_DARK)  # club with obsidian teeth
    box(right, -13, -8, -29, -15, 13, 15, WOOD_MID)
    for j in range(-29, -15, 3):
        for i in (-15, -14, -7, -6):
            box(right, i, i, j, j + 1, 14, 14, GRAVE_DARK)
    parts["RightArm"] = (right, (-10, 0, 28))
    shield = {}
    for i in range(-13, 13):  # sun stone
        for k in range(1, 28):
            x, z = i + .5, k - 14
            d = math.hypot(x, z)
            if d > 13.2:
                continue
            a = math.atan2(z, x)
            box(shield, i, i, -13, -10, k, k, TEMPLE_MID)
            if d > 11.4:
                shield[(i, -14, k)] = BRASS if math.cos(a * 8) > 0 else TEMPLE_LIGHT
            elif d > 10:
                shield[(i, -13, k)] = TEMPLE_DARK
            elif d > 6.5:
                shield[(i, -13, k)] = JADE_LIGHT if math.cos(a * 8) > .2 else JADE_DARK
            elif d > 5.4:
                shield[(i, -14, k)] = TEMPLE_LIGHT
            else:
                shield[(i, -14, k)] = TEMPLE_MID
    for s in (-1, 1):  # a face in the middle
        box(shield, 1 if s > 0 else -4, 3 if s > 0 else -2, -15, -15, 15, 16, BRASS)
    box(shield, -1, 0, -16, -15, 12, 15, TEMPLE_LIGHT)
    box(shield, -3, 2, -15, -15, 9, 11, MOUTH)
    for i in (-3, -1, 0, 2):
        shield[(i, -15, 11)] = BONE
    for i in range(-12, 12):  # moss along the top
        top = max((k for (a, b, k) in shield if a == i and b == -14), default=None)
        if top and i % 5 < 3:
            hang(shield, i, -15, top, 1 + (i * 7) % 5, LEAF_MID if i % 2 else LEAF_DARK)
    parts["Shield"] = (shield, (0, -10, 14))
    parts["ShieldCracks"] = (shield_cracks(shield, CRACKS), (0, -10, 14))
    return parts


def tree_spirit():
    """An old tree stump that floats on its roots, with a leafy crown and a lantern of healing sap."""
    torso = {}
    for k in range(5, 31):
        r = 5.6 + max(0, 12 - k) * .35 + (k > 27) * .6
        for i in range(-10, 10):
            for j in range(-10, 10):
                a = math.atan2(j + .5, i + .5)
                if math.hypot(i + .5, j + .5) <= r + math.cos(a * 7) * .7:
                    torso[(i, j, k)] = bark(i, j, k)
    for n in range(6):  # loose roots
        a = n * math.tau / 6 + .4
        tube(torso, [(math.cos(a) * 5, math.sin(a) * 5, 7, 1.8), (math.cos(a) * 7, math.sin(a) * 7, 4, 1.3), (math.cos(a + .5) * 6, math.sin(a + .5) * 6, 0.5 + n % 3, .8)], bark)
    for i, n in ((-5, 6), (4, 9), (2, 4)):
        hang(torso, i, -7 + (abs(i) > 3), 30, n, LEAF_MID)
    parts = {"Torso": (torso, (0, 0, 14)), "Cross": (green_cross(torso, min(j for (i, j, k) in torso if i == 0 and k == 21) - 1, 21), (0, 0, 14))}
    head = {}
    for k in range(30, 42):
        disc(head, 5.6 + (k % 5 == 0) * .4, k, k, bark)
    front = front_of(head)
    for i in (-4, -3, -2, 1, 2, 3):  # hollow eyes
        for k in (35, 36, 37, 38):
            head[(i, front[(i, k)], k)] = MOUTH
    for i in range(-3, 3):  # mouth
        for k in (31, 32, 33):
            if k < 33 or abs(i + .5) < 2:
                head[(i, front[(i, k)], k)] = MOUTH
    tube(head, [(0, -6, 35, 1.2), (0, -9, 34, 1), (1, -11, 35, .7)], bark)  # twig nose
    head[(2, -12, 36)] = LEAF_LIGHT
    for i in range(-4, 4):  # moss beard
        hang(head, i, front[(i, 31)] - 1, 31, 3 + (i * 5) % 4, LEAF_DARK if i % 2 else LEAF_MID)
    for x, y, z, r in ((0, 0, 45, 6), (-6, 1, 43, 4.4), (6, 0, 44, 4.6), (2, 5, 43, 4.5), (-2, -4, 46, 4)):  # crown
        ellipsoid(head, (x, y, z), (r, r, r * .75), leaf)
    for i, j, k in ((-8, -2, 45), (4, -4, 48), (0, -8, 47), (8, -3, 45)):  # blossoms
        ellipsoid(head, (i, j, k), (1.4, 1.4, 1.4), lambda a, b, c: PINK)
    for s in (-1, 1):
        tube(head, [(4 * s, 1, 41, 1.4), (10 * s, 1, 47, 1), (10 * s, 0, 52, .8)], bark)
    front = front_of(head)
    eyes = {}
    for i in (-3, 2):
        for a in (i, i - 1 if i > 0 else i + 1):
            for k in (36, 37):
                eyes[(a, -7, k)] = GREEN_GLOW
    parts["Head"] = (head, (0, 0, 30))
    parts["Eyes"] = (eyes, (0, 0, 30))
    left = {}
    tube(left, [(6, 0, 26, 2), (10, -3, 21, 1.6), (9, -9, 20, 1.4)], bark)
    for tip in ((6, -13, 21), (9, -14, 19), (12, -13, 22)):
        tube(left, [(9, -9, 20, 1), (*tip, .7)], bark)
    ellipsoid(left, (9, 0, 28), (2.6, 2.6, 2), leaf)
    parts["LeftArm"] = (left, (6, 0, 26))
    right = {}
    tube(right, [(-6, 0, 26, 2), (-10, -3, 21, 1.6), (-10, -8, 21, 1.6)], bark)
    tube(right, [(-10, -8, 3, 1), (-10, -8, 24, 1.1), (-10, -8, 36, 1), (-11, -8, 42, 1), (-14, -8, 44, .9), (-16, -8, 42, .8)], lambda i, j, k: BARK_LIGHT)  # crook
    box(right, -16, -16, -8, -8, 39, 41, LEAF_DARK)
    ellipsoid(right, (-15.5, -7.5, 37), (2.6, 2.6, 2.8), lambda i, j, k: ALIEN_GLOW)
    box(right, -17, -15, -9, -7, 39, 40, BRASS)
    parts["RightArm"] = (right, (-6, 0, 26))
    return parts


def gorilla_giant():
    """A silverback as tall as the temple, walking on its fists with ruins on its back (big voxels)."""
    fur = ramp([(8, GORILLA_DARK), (26, GORILLA_MID), (99, GORILLA_MID)], .45)
    parts = {}
    leg = {}
    ellipsoid(leg, (4, 2, 9), (3.8, 4.4, 5.5), fur)
    box(leg, 1, 6, -2, 4, 0, 6, fur)
    box(leg, 1, 7, -5, 4, 0, 1, GORILLA_DARK)
    for i in (1, 3, 5):
        box(leg, i, i, -6, -5, 0, 1, GORILLA_LIGHT)
    both(parts, "Leg", leg, (3.5, 2, 12))
    torso = {}
    ellipsoid(torso, (0, 2, 16), (7.5, 6.5, 7), fur)
    ellipsoid(torso, (0, 0, 25), (10.5, 7.5, 9), fur)
    for (i, j, k) in list(torso):  # silver back
        if j > 1 and (i, j + 1, k) not in torso and 14 < k < 31:
            torso[(i, j, k)] = GORILLA_LIGHT
    front = front_of(torso)
    for (i, k), j in front.items():  # bare chest
        if 21 < k < 31 and abs(i + .5) < 7 and (k > 23 or abs(i + .5) < 5):
            torso[(i, j, k)] = GORILLA_DARK if k == 22 or i in (-1, 0) and k < 29 else GORILLA_LIGHT
    for s in (-1, 1):  # war paint
        for n in range(4):
            i = (2 + n) if s > 0 else -3 - n
            k = 25 + n
            torso[(i, front[(i, k)], k)] = PARROT_RED
    box(torso, -8, 7, 4, 9, 29, 31, TEMPLE_DARK)  # ruin on its shoulders
    box(torso, -8, 7, 5, 9, 32, 33, brick)
    for i0, h in ((-8, 9), (-3, 5), (5, 11)):
        box(torso, i0, i0 + 2, 6, 8, 34, 34 + h, brick)
        box(torso, i0 - 1, i0 + 3, 5, 9, 34 + h, 35 + h, TEMPLE_LIGHT)
    for i, n in ((-7, 6), (-2, 9), (3, 5), (7, 8)):
        hang(torso, i, 10, 33, n, LEAF_MID)
    tube(torso, [(-9, -2, 31, 1), (-2, -7, 25, 1), (6, -6, 19, 1), (9, 1, 16, 1)], leaf)  # vine sash
    parts["Torso"] = (torso, (0, 0, 13))
    head = {}
    ellipsoid(head, (0, -7, 33), (5.6, 5.6, 6.2), fur)
    ellipsoid(head, (0, -5, 39), (3.4, 4, 3), fur)  # crest
    box(head, -4, 3, -13, -9, 33, 36, GORILLA_LIGHT)
    box(head, -5, 4, -14, -9, 36, 37, GORILLA_DARK)
    ellipsoid(head, (0, -11, 30), (4.4, 3.6, 3.2), lambda i, j, k: GORILLA_LIGHT)
    for i in (-2, 1):
        head[(i, min(j for (a, j, k) in head if a == i and k == 32), 32)] = MOUTH
    front = front_of(head)
    for i in range(-3, 3):
        for k in (28, 29, 30):
            head[(i, front[(i, k)], k)] = MOUTH
        if i % 2:
            head[(i, front[(i, 30)], 30)] = BONE
    for i in (-3, 2):
        box(head, i, i, front[(i, 29)] - 1, front[(i, 29)] - 1, 28, 30, BONE)
    for s in (-1, 1):
        ellipsoid(head, (5.8 * s, -6, 34), (1.4, 1.4, 1.9), lambda i, j, k: GORILLA_LIGHT)
    parts["Head"] = (head, (0, -4, 31))
    eyes = {}
    for i in (-4, 2):
        box(eyes, i, i + 1, -14, -14, 34, 35, EYE)
    parts["Eyes"] = (eyes, (0, -4, 31))
    arm = {}
    ellipsoid(arm, (11, -1, 27), (4.6, 5, 5.4), fur)
    tube(arm, [(13, -2, 24, 3.6), (14, -4, 15, 3.4), (14, -5, 7, 3.8)], fur)
    box(arm, 10, 17, -10, -2, 0, 6, GORILLA_DARK)
    for i in (10, 12, 14, 16):
        box(arm, i, i, -11, -10, 1, 5, GORILLA_LIGHT)
    box(arm, 10, 17, -9, -1, 10, 12, BRASS)  # temple bracelet
    box(arm, 12, 15, -10, -10, 10, 12, JADE_LIGHT)
    both(parts, "Arm", arm, (11, -1, 28))
    return parts


ROLES = [
    ("ApeZombie", ape_zombie, VOXEL), ("Jaguar", jaguar, VOXEL), ("MadParrot", parrot, VOXEL),
    ("TreeFrog", tree_frog, VOXEL), ("JungleViper", jungle_viper, VOXEL), ("StinkFlower", stink_flower, VOXEL),
    ("TempleGuard", temple_guard, VOXEL), ("TreeSpirit", tree_spirit, VOXEL), ("GorillaGiant", gorilla_giant, BIG),
]
