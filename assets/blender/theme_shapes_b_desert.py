# The nine enemies of the desert location (block 3b). Same rules as theme_shapes_a.py and _a2.py.
import math

import voxel_kit as kit
from theme_shapes_a import both, eye_boxes
from theme_shapes_a2 import CRACKS, angry_eyes, disc, green_cross, shield_cracks, six_legs
from voxel_kit import box, cracks, ellipsoid, front_of, hang, limb, mirror, ramp, speckle, tube

globals().update(kit.COLORS)

VOXEL = 0.125
BIG = 0.375


def wraps(i, j, k):
    """Slanted strips of bandage."""
    n = k * 2 + i + (j // 3)
    return BANDAGE_DARK if n % 7 == 0 else (BANDAGE_LIGHT if (n // 7) % 2 else BANDAGE_MID)


def bricks(i, j, k):
    """Sandstone blocks."""
    row = k // 4
    if k % 4 == 0 or (i + j + (row % 2) * 3) % 6 == 0:
        return SAND_DARK
    return SAND_LIGHT if (row * 5 + (i + j + (row % 2) * 3) // 6 * 3) % 4 else SAND_MID


def mummy():
    """Loose bandages, one uncovered eye socket and a golden collar."""
    parts = {}
    for side in (1, -1):
        leg = {}
        box(leg, 1, 6, -3, 2, 0, 13, wraps)
        box(leg, 1, 6, -6, 2, 0, 2, wraps)
        if side > 0:  # bare shin
            box(leg, 2, 5, -3, -3, 5, 9, ZOMBIE_DARK)
            box(leg, 3, 4, -3, -3, 5, 9, BONE)
        for n in range(6):  # trailing strip
            leg[(6, 3 + n, max(0, 4 - n))] = BANDAGE_MID
        if side < 0:
            leg = mirror(leg)
        parts["LeftLeg" if side > 0 else "RightLeg"] = (leg, (3.5 * side, 0, 14))
    torso = {}
    box(torso, -8, 7, -4, 3, 14, 29, wraps)
    for i in range(-3, 3):  # hole with ribs
        for k in range(17, 24):
            if abs(i + .5) + abs(k - 20) < 5:
                torso[(i, -4, k)] = BONE if k % 2 else MOUTH
    for k in range(25, 30):  # collar
        half = 8 if k > 27 else 7 - (27 - k)
        box(torso, -half, half - 1, -5, 4, k, k, (GOLD, LAPIS, GOLD, LAPIS, GOLD)[k - 25])
    box(torso, -1, 0, -6, -6, 25, 28, SCARAB_LIGHT)
    for i, n in ((-7, 9), (4, 6), (6, 12)):
        hang(torso, i, 4, 20, n, BANDAGE_LIGHT)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    box(head, -6, 5, -6, 4, 30, 41, wraps)
    box(head, -5, 4, -5, 3, 42, 42, wraps)
    box(head, -5, 4, -7, -7, 35, 38, MOUTH)  # dark slit
    box(head, 1, 5, -6, -6, 31, 33, ZOMBIE_DARK)
    box(head, -3, 3, -7, -7, 31, 33, MOUTH)
    for i in (-3, -1, 1, 3):
        head[(i, -7, 33)] = BONE
    head[(-2, -7, 31)] = head[(2, -7, 31)] = BONE
    for n in range(9):  # loose end
        head[(6, 2 + n // 3, 38 - n)] = head[(6, 3 + n // 3, 38 - n)] = BANDAGE_LIGHT
    eyes = eye_boxes((-4, -3, 2, 3), -8, -8, 36, 37)
    parts["Head"] = (head, (0, 0, 30))
    parts["Eyes"] = (eyes, (0, 0, 30))
    for side in (1, -1):
        arm = {}
        box(arm, 8, 11, -13, 2, 24, 28, wraps)
        box(arm, 8, 11, -16, -14, 24, 27, ZOMBIE_DARK if side < 0 else wraps)
        for i in (8, 10, 11):
            box(arm, i, i, -18, -17, 25, 25, ZOMBIE_MID if side < 0 else BANDAGE_LIGHT)
        for j, n in ((-11, 7), (-10, 5), (-4, 9), (-3, 4)):
            hang(arm, 9, j, 23, n + (side < 0) * 2, BANDAGE_LIGHT if n % 2 else BANDAGE_MID)
        box(arm, 7, 12, -9, -7, 23, 29, GOLD)
        if side < 0:
            arm = mirror(arm)
        parts["LeftArm" if side > 0 else "RightArm"] = (arm, (9.5 * side, 0, 27))
    return parts


def jackal():
    """A lean black jackal with golden jewellery and huge ears."""
    fur = ramp([(11, JACKAL_LIGHT), (17, JACKAL_MID), (99, JACKAL_DARK)], .2)
    body = {}
    ellipsoid(body, (0, -5, 16), (4.2, 6, 5), fur)
    ellipsoid(body, (0, 5, 16.5), (3.2, 7, 3.4), fur)
    for j in (2, 5, 8):  # ribs
        for (i, b, k) in list(body):
            if b == j - 4 and abs(i + .5) > 2 and k < 18:
                body[(i, b, k)] = JACKAL_LIGHT
    box(body, -4, 3, 2, 4, 18, 20, LAPIS)  # saddle cloth
    box(body, -4, 3, 2, 2, 18, 20, GOLD)
    box(body, -4, 3, 4, 4, 18, 20, GOLD)
    head = {}
    tube(head, [(0, -8, 18, 2.8), (0, -11, 23, 2.4)], fur)
    disc(head, 3.6, 19, 21, lambda i, j, k: GOLD if k != 20 else LAPIS, (0, -9))
    ellipsoid(head, (0, -13, 25), (3.6, 4, 3.4), fur)
    box(head, -2, 1, -22, -15, 23, 25, JACKAL_MID)
    box(head, -1, 0, -23, -22, 24, 25, JACKAL_DARK)
    box(head, -2, 1, -20, -15, 21, 21, JACKAL_MID)
    for j in (-21, -19, -17):
        head[(-2, j, 22)] = head[(1, j, 22)] = BONE
    for s in (-1, 1):  # ears
        for a, k0, k1 in ((1, 27, 33), (2, 27, 36), (3, 27, 34), (4, 27, 31)):
            i = a if s > 0 else -a - 1
            box(head, i, i, -11, -10, k0, k1, JACKAL_DARK)
            if a in (2, 3):
                box(head, i, i, -12, -12, k0 + 1, k1 - 3, CLAY_MID)
    box(head, -1, 0, -17, -14, 28, 28, GOLD)
    eyes = {}
    for i in (-4, 2):
        box(eyes, i, i + 1, -17, -16, 25, 26, EYE)
        box(head, i, i + 1, -15, -13, 24, 27, GOLD_DARK)
    parts = {"Body": (body, (0, 0, 16)), "Head": (head, (0, -8, 18)), "Eyes": (eyes, (0, -8, 18))}
    for name, j in (("FrontLeg", -7), ("BackLeg", 8)):
        leg = {}
        back = int(j > 0)
        box(leg, 2, 4, j - 2, j + 1 + back, 10, 16, fur)
        box(leg, 2, 3, j - 1 + back, j + back, 1, 10, JACKAL_MID)
        box(leg, 1, 4, j - 2 + back, j + 1 + back, 4, 5, GOLD)
        box(leg, 2, 4, j - 4 + back, j + back, 0, 1, JACKAL_DARK)
        both(parts, name, leg, (3, j, 15))
    tail = {}
    tube(tail, [(0, 11, 17, 1.1), (0, 15, 14, 1.4), (0, 19, 12, 1.8), (0, 23, 13, 1)], lambda i, j, k: GOLD if j == 16 else (JACKAL_DARK if j < 20 else JACKAL_LIGHT))
    parts["Tail"] = (tail, (0, 11, 17))
    return parts


def vulture():
    """A bald vulture with a ruff and frayed wings."""
    plume = ramp([(6, VULTURE_LIGHT), (10, VULTURE_MID), (99, VULTURE_DARK)], .25)
    body = {}
    ellipsoid(body, (0, 1, 9), (5, 8, 5), plume)
    disc(body, 1, 9, 9, VULTURE_DARK)
    ellipsoid(body, (0, -6, 12), (4.6, 2.6, 4), lambda i, j, k: BONE if (i + k) % 3 else SNOW_DARK)  # ruff
    for i in (-3, 2):
        box(body, i, i, -2, 0, 1, 5, PUFFER_DARK)
        for a in (i - 1, i, i + 1):
            box(body, a, a, -4 + abs(a - i), -2, 0, 1, JACKAL_DARK)
    head = {}
    tube(head, [(0, -7, 13, 1.6), (0, -11, 16, 1.5), (0, -14, 14, 1.6)], lambda i, j, k: PINK if (j + k) % 4 else CORAL_DARK)
    ellipsoid(head, (0, -16, 15), (3, 3.4, 3), lambda i, j, k: PINK)
    box(head, -1, 0, -23, -18, 14, 16, PUFFER_MID)
    box(head, -1, 0, -24, -22, 11, 14, JACKAL_MID)
    for s in (-1, 1):
        i = 2 if s > 0 else -3
        box(head, i, i, -19, -16, 17, 18, CORAL_DARK)
    for j in (-17, -15, -13):
        box(head, -1, 0, j, j, 18 - (j == -13), 19, JACKAL_DARK)
    eyes = {}
    for i in (-4, 2):
        box(eyes, i, i + 1, -18, -17, 15, 16, EYE)
    for p in eyes:
        head.pop(p, None)
    parts = {"Body": (body, (0, 0, 9)), "Head": (head, (0, -7, 12)), "Eyes": (eyes, (0, -7, 12))}
    wing = {}
    for n in range(4, 27):
        front_j = -4 + n // 9 + max(0, n - 22)
        rear = 8 - max(0, n - 12) // 3 + (3 if n % 3 == 0 else 0)
        if n > 20 and n % 2 == 0:
            rear -= 4  # gaps between the fingers
        up = n // 5
        for j in range(front_j, rear + 1):
            c = VULTURE_LIGHT if j < 0 else (VULTURE_MID if j < 4 else VULTURE_DARK)
            wing[(n, j, 11 + up)] = c
            if j <= front_j + 2:
                wing[(n, j, 12 + up)] = VULTURE_MID
    both(parts, "Wing", wing, (4, 0, 12))
    tail = {}
    for i in range(-4, 4):
        box(tail, i, i, 8, 14 + (i * 3) % 4, 8, 9, lambda a, j, k: VULTURE_DARK if j > 11 else VULTURE_MID)
    parts["Tail"] = (tail, (0, 8, 9))
    return parts


def scarab():
    """A shining scarab beetle that carries a glowing sun disc."""
    body = {}
    ellipsoid(body, (0, 4, 8), (8.5, 10, 7), ramp([(8, SCARAB_DARK), (12, SCARAB_MID), (99, SCARAB_LIGHT)], .1), lambda i, j, k: k >= 4)
    for (i, j, k) in list(body):
        if i in (-1, 0) and j > -2 or j == -2 or (abs(i + .5) > 6 and k == 8):
            body[(i, j, k)] = GOLD
        elif k > 9 and abs(i + .5) in (3.5,) and j % 2:
            body[(i, j, k)] = SCARAB_DARK
    ellipsoid(body, (0, -6, 8), (6.5, 4.5, 4.5), lambda i, j, k: SCARAB_MID if k < 10 else SCARAB_LIGHT)
    box(body, -4, 3, -13, -9, 5, 9, SCARAB_DARK)  # head shield with teeth
    for n, i in enumerate(range(-5, 5)):
        box(body, i, i, -15 - (n % 3 == 1), -13, 5, 6, GOLD if n % 3 == 1 else SCARAB_MID)
    for s in (-1, 1):  # horns hold the disc
        tube(body, [(4 * s, -8, 11, 1.2), (6 * s, -9, 16, 1.1), (5 * s, -10, 21, .9)], lambda i, j, k: GOLD_DARK if k < 14 else GOLD)
    for i in range(-4, 4):
        for k in range(14, 22):
            if (i + .5) ** 2 + (k + .5 - 18) ** 2 <= 14.5:
                box(body, i, i, -10, -9, k, k, SAND_GLOW)
    eyes = {}
    for i in (-5, 3):
        box(eyes, i, i + 1, -13, -12, 8, 10, EYE)
    for p in eyes:
        body.pop(p, None)
    parts = {"Body": (body, (0, 0, 8)), "Eyes": (eyes, (0, 0, 8))}
    shape = [(7, 4, 6), (8, 5, 8), (9, 6, 9), (10, 6, 9), (11, 4, 8), (12, 1, 5), (13, 0, 2), (14, 0, 1)]
    six_legs(parts, shape, (-5, 2, 9), 7, 6, lambda i, j, k: GOLD if i == 10 else SCARAB_DARK)
    return parts


def cobra_spitter():
    """A giant cobra rising from its coils; it spits venom."""
    scales = lambda i, j, k: COBRA_DARK if (i + j + k * 2) % 6 == 0 else COBRA_MID
    torso = {}
    for ring, (r, k) in enumerate(((8.5, 3), (7, 7.5), (5, 11.5))):  # coils
        points = []
        for n in range(17):
            a = 2 * math.pi * n / 16 + ring
            points.append((math.cos(a) * r, math.sin(a) * r, k, 3 - ring * .3))
        tube(torso, points, lambda i, j, kk, k=k: COBRA_LIGHT if kk < k - 1 else scales(i, j, kk))
    tube(torso, [(0, 4, 12, 3), (0, 4, 18, 3), (0, 2, 25, 2.8)], scales)
    front = {}
    for (i, j, k) in torso:
        if k > 14 and abs(i + .5) < 2.6:
            front[(i, k)] = min(j, front.get((i, k), 99))
    for (i, k), j in front.items():
        torso[(i, j, k)] = COBRA_DARK if k % 3 == 0 else COBRA_LIGHT
    parts = {"Torso": (torso, (0, 0, 0))}
    head = {}
    for k in range(22, 41):  # hood
        half = 10 * math.sin(math.pi * min(1, (k - 20) / 21)) ** .7
        for i in range(-11, 11):
            if abs(i + .5) <= half:
                curve = int((abs(i + .5) / 10) ** 2 * 4)
                box(head, i, i, 1 - curve, 3 - curve, k, k, scales)
                ribs = COBRA_DARK if k % 3 == 0 else COBRA_LIGHT
                head[(i, 1 - curve, k)] = ribs if abs(i + .5) < 5 else (CLAY_MID if abs(i + .5) > half - 2 else COBRA_MID)
    for s in (-1, 1):  # eye marks on the back of the hood
        for i in range(-2, 2):
            for k in range(30, 34):
                p = (int(4.5 * s + i), 4 - int((abs(4.5 * s + i + .5) / 10) ** 2 * 4), k)
                head[p] = GOLD if i in (-2, 1) or k in (30, 33) else JACKAL_DARK
    ellipsoid(head, (0, -5, 38), (5, 7, 3.6), scales)
    box(head, -3, 2, -11, -3, 32, 33, COBRA_LIGHT)  # jaw, wide open
    box(head, -3, 2, -10, -3, 34, 34, PARKA_DARK)
    box(head, -3, 2, -4, -2, 34, 36, PARKA_DARK)
    for i in (-3, 2):
        box(head, i, i, -11, -11, 32, 36, BONE)
    for n, j in enumerate(range(-16, -10)):  # forked tongue
        for i in ((-1, 0) if n > 1 else (-2, 1)):
            head[(i, j, 34)] = RED
    eyes = {}
    for i in (-6, 3):
        box(eyes, i, i + 2, -9, -7, 38, 39, EYE)
    for p in eyes:
        head.pop(p, None)
    box(head, -5, -3, -9, -6, 40, 40, COBRA_DARK)
    box(head, 2, 4, -9, -6, 40, 40, COBRA_DARK)
    parts["Head"] = (head, (0, 2, 25))
    parts["Eyes"] = (eyes, (0, 2, 25))
    tail = {}
    tube(tail, [(7, 6, 2, 1.8), (12, 9, 2, 1.4), (14, 7, 6, 1.1), (13, 5, 10, .9)], lambda i, j, k: GOLD if k > 7 and k % 2 else scales(i, j, k))
    parts["Tail"] = (tail, (7, 6, 2))
    return parts


def cursed_vase():
    """A painted urn with a spirit inside; its lid lifts and the curse burns on top."""
    profile = {5: 4, 6: 5, 7: 6, 8: 7, 9: 8, 10: 8.6, 11: 9, 12: 9.3, 13: 9.5, 14: 9.5, 15: 9.5, 16: 9.4, 17: 9.2, 18: 8.8,
               19: 8.3, 20: 7.6, 21: 6.8, 22: 5.8, 23: 5, 24: 4.8, 25: 5.6, 26: 6.4}
    body = {}
    for k, r in profile.items():
        for i in range(-10, 10):
            for j in range(-10, 10):
                if math.hypot(i + .5, j + .5) <= r:
                    a = math.atan2(j + .5, i + .5)
                    step = int((a + math.pi) / (2 * math.pi) * 20)
                    if k in (9, 18, 23, 26):
                        c = GOLD
                    elif k in (7, 8):
                        c = LAPIS if step % 2 else CLAY_LIGHT
                    elif k in (19, 20):
                        c = LAPIS if (step + k) % 2 else GOLD
                    else:
                        c = CLAY_DARK if k < 7 else CLAY_MID
                    body[(i, j, k)] = c
    cracks(body, CURSE_GLOW, 9, 10, lambda i, j, k: 9 < k < 18 and j > -5)
    front = front_of(body)
    for i in range(-5, 5):  # crooked mouth
        for k in (10, 11, 12):
            j = front[(i, k)]
            if not (k == 10 and abs(i + .5) > 3.6):
                body[(i, j, k)] = MOUTH if (i + k) % 3 else BONE
    eyes = angry_eyes(body, (2, 3, 4), 14, 16, MOUTH)
    for s in (-1, 1):  # handles
        tube(body, [(8 * s, 0, 19, 1.2), (12 * s, 0, 20, 1.2), (11 * s, 0, 25, 1.2), (6 * s, 0, 25, 1.2)], lambda i, j, k: CLAY_LIGHT)
    disc(body, 4, 27, 28, CURSE_GLOW)  # light under the lid
    disc(body, 6, 29, 29, GOLD)
    disc(body, 5, 30, 31, CLAY_MID)
    disc(body, 3, 32, 32, LAPIS)
    fuse = {}
    disc(fuse, 1.5, 33, 34, ORANGE_GLOW)
    box(fuse, -1, 0, -1, 0, 35, 37, ORANGE_GLOW)
    fuse[(0, 0, 38)] = fuse[(-2, 0, 35)] = fuse[(1, -1, 36)] = ORANGE_GLOW
    parts = {"Body": (body, (0, 0, 6)), "Eyes": (eyes, (0, 0, 6)), "Fuse": (fuse, (0, 0, 33))}
    leg = {}
    box(leg, 1, 4, -1, 2, 1, 6, wraps)
    box(leg, 1, 5, -5, 2, 0, 1, GOLD_DARK)
    both(parts, "Leg", leg, (3, 0, 6))
    return parts


def scorpion_guard():
    """A giant scorpion; two armoured claws form a wall, the sting hangs over them."""
    shell = ramp([(8, SCORP_LIGHT), (13, SCORP_MID), (99, SCORP_DARK)], .15)
    body = {}
    for n, (j, rx, rz) in enumerate(((-5, 8, 5), (0, 8.5, 5.5), (5, 8, 5), (10, 6.5, 4.4))):  # plates
        ellipsoid(body, (0, j, 11), (rx, 3.6, rz), shell)
        for (a, b, k) in list(body):
            if b == j + 2 and k > 11:
                body[(a, b, k)] = SCORP_LIGHT
    ellipsoid(body, (0, -8, 13), (6, 4, 4.4), shell)
    box(body, -4, 3, -13, -11, 9, 11, SCORP_DARK)
    for s in (-1, 1):
        box(body, 1 if s > 0 else -3, 2 if s > 0 else -2, -15, -12, 8, 10, SCORP_LIGHT)
    eyes = {}
    for i in (-5, 2):  # raised so they look over the claws
        box(body, i, i + 2, -11, -8, 16, 25, SCORP_DARK)
        box(eyes, i, i + 2, -12, -12, 22, 24, EYE)
        box(body, i, i + 2, -12, -8, 26, 26, SCORP_LIGHT)
    parts = {"Body": (body, (0, 0, 11)), "Eyes": (eyes, (0, 0, 11))}
    shape = [(7, 8, 10), (8, 9, 12), (9, 11, 15), (10, 12, 16), (11, 12, 16), (12, 9, 14), (13, 5, 10), (14, 1, 6), (15, 0, 2)]
    six_legs(parts, shape, (-3, 3, 9), 7, 10, lambda i, j, k: SCORP_LIGHT if i in (10, 11) else (SCORP_MID if i < 12 else SCORP_DARK))
    tail = {}
    arc = [(0, 12, 12), (0, 19, 15), (0, 23, 22), (0, 22, 30), (0, 17, 36), (0, 9, 39), (0, 2, 37)]
    for n, p in enumerate(arc):  # segments
        ellipsoid(tail, p, (3.8 - n * .2, 4.2 - n * .15, 4.2 - n * .15), lambda i, j, k, n=n: SCORP_LIGHT if (j + k) % 5 == 0 else (SCORP_MID if n % 2 else SCORP_DARK))
    ellipsoid(tail, (0, -3, 34), (3.6, 4, 4), lambda i, j, k: CLAY_MID)
    tube(tail, [(0, -6, 33, 1.6), (0, -10, 30, 1.2), (0, -11, 26, .9)], lambda i, j, k: JACKAL_DARK)
    box(tail, -1, 0, -12, -11, 23, 25, ALIEN_GLOW)  # venom
    parts["Tail"] = (tail, (0, 12, 12))
    shield = {}
    for s in (-1, 1):  # two closed claws, side by side
        for i in range(0, 13):
            for k in range(1, 24):
                d = ((i - 6) / 6.6) ** 2 + ((k - 10) / (13.5 if k > 10 else 10)) ** 2
                if d <= 1 and abs(i - 5) > (k - 13) * .3:  # open pincers
                    bulge = int(round(3 * math.sqrt(1 - d)))
                    a = i if s > 0 else -i - 1
                    for j in range(-19 - bulge, -16):
                        ridge = (k + abs(i - 6)) % 6 == 0
                        shield[(a, j, k)] = SCORP_LIGHT if d > .8 else (SCORP_DARK if ridge else SCORP_MID)
                    if k > 12 and abs(i - 5) < (k - 13) * .3 + 1.2 and k % 3:  # teeth
                        box(shield, a, a, -19 - bulge, -17, k, k, BONE)
        tube(shield, [(8 * s, -8, 11, 1.8), (10 * s, -13, 11, 1.8), (8 * s, -16, 11, 2)], shell)
    box(shield, -2, 1, -19, -17, 5, 20, SCORP_DARK)
    parts["Shield"] = (shield, (0, -15, 12))
    parts["ShieldCracks"] = (shield_cracks(shield, [[(-10, 17), (-5, 11), (-7, 9), (-3, 5)], [(2, 17), (7, 12), (4, 11), (8, 6)], [(-5, 11), (-1, 13)]]), (0, -15, 12))
    return parts


def sand_priest():
    """A priest without legs, carried by a whirl of sand, with a golden mask and a sun staff."""
    torso = {}
    for k in range(1, 15):  # sand whirl
        r = 2 + k * .42
        c = (math.cos(k * .8) * 1.2, math.sin(k * .8) * 1.2)
        for i in range(-10, 10):
            for j in range(-10, 10):
                a = math.atan2(j + .5 - c[1], i + .5 - c[0])
                if math.hypot(i + .5 - c[0], j + .5 - c[1]) <= r + math.cos(a * 3 + k) * .6:
                    torso[(i, j, k)] = (SAND_LIGHT, SAND_MID, SAND_DARK)[int((a + k * .9) / 1.1) % 3]
    for k in range(14, 30):
        half = 6 + (k > 25) * 2
        box(torso, -half, half - 1, -4, 3, k, k, lambda i, j, kk: SNOW_MID if (i % 3 == 0 and kk < 26) else BANDAGE_LIGHT)
    box(torso, -7, 6, -5, 4, 14, 16, GOLD)
    for n, k in enumerate(range(26, 31)):
        box(torso, -8 + (n == 0), 7 - (n == 0), -5, 4, k, k, LAPIS if n % 2 else GOLD)
    box(torso, -3, 2, -6, -5, 2 + 4, 16, LAPIS)  # apron
    box(torso, -4, 3, -5, -5, 17, 25, CLAY_DARK)
    for i in range(-7, 7):  # cape
        hang(torso, i, 5, 29, 17 + (i * 5) % 4, LAPIS if i % 4 else GOLD)
    parts = {"Torso": (torso, (0, 0, 14)), "Cross": (green_cross(torso, -6, 20), (0, 0, 14))}
    head = {}
    box(head, -4, 3, -5, 4, 31, 40, CLAY_MID)
    box(head, -5, 4, -6, -6, 32, 41, GOLD)  # golden mask
    box(head, -4, 3, -7, -7, 33, 40, GOLD)
    box(head, -1, 0, -8, -8, 34, 37, GOLD_DARK)
    box(head, -2, 1, -8, -8, 33, 33, MOUTH)
    for i in (-4, 2):
        box(head, i, i + 1, -8, -8, 36, 38, MOUTH)
        box(head, i - (i < 0) * 1, i + 1 + (i > 0), -8, -8, 39, 39, LAPIS)
    box(head, -5, 4, -5, 5, 41, 42, LAPIS)
    for k in range(43, 51):  # tall mitre
        half = 5 - abs(k - 45) // 2
        box(head, -half, half - 1, -3, 2, k, k, BANDAGE_LIGHT if k % 3 else GOLD)
    for s in (-1, 1):  # cloth beside the face
        i = 5 if s > 0 else -7
        box(head, i, i + 1, -4, 4, 28, 41, lambda a, b, k: LAPIS if k % 3 == 0 else BANDAGE_LIGHT)
    eyes = {}
    for i in (-4, 2):
        box(eyes, i, i + 1, -9, -9, 36, 37, GREEN_GLOW)
    parts["Head"] = (head, (0, 0, 30))
    parts["Eyes"] = (eyes, (0, 0, 30))
    left = {}
    dj, _ = limb(left, 8, 10, -2, 1, 28, 11, lambda i, j, k: GOLD if k in (21, 22) else CLAY_MID, slope=.8)
    box(left, 8, 10, -5 + dj, -2 + dj, 18, 20, CLAY_LIGHT)
    ellipsoid(left, (9.5, -5 + dj, 24), (2.6, 2.6, 2.6), lambda i, j, k: SAND_LIGHT if (i + j + k) % 3 else SAND_MID)  # ball of sand
    parts["LeftArm"] = (left, (9, 0, 27))
    right = {}
    dj, _ = limb(right, -11, -9, -2, 1, 28, 10, lambda i, j, k: GOLD if k in (21, 22) else CLAY_MID, slope=.7)
    j = -3 + dj
    box(right, -11, -8, j - 1, j + 2, 18, 20, CLAY_LIGHT)
    box(right, -10, -9, j, j + 1, 1, 38, lambda a, b, k: LAPIS if k % 6 == 0 else GOLD_DARK)
    for a in range(-6, 6):  # sun
        for k in range(38, 50):
            d = math.hypot(a + .5, k + .5 - 44)
            ang = math.atan2(k + .5 - 44, a + .5)
            if d <= 3.6:
                box(right, a - 9, a - 9, j, j + 1, k, k, SAND_GLOW)
            elif d <= 4.6 or (d <= 6.4 and math.cos(ang * 8) > .5):
                box(right, a - 9, a - 9, j, j + 1, k, k, GOLD_DARK)
    parts["RightArm"] = (right, (-9.5, 0, 27))
    return parts


def sand_giant():
    """A walking ruin: sandstone blocks, a pyramid for a head and a column as a club (big voxels)."""
    parts = {}
    leg = {}
    box(leg, 1, 6, -3, 3, 0, 4, bricks)
    box(leg, 1, 6, -5, -4, 0, 2, SAND_DARK)
    box(leg, 2, 5, -2, 2, 5, 6, SAND_GLOW)
    box(leg, 1, 6, -3, 3, 7, 13, bricks)
    both(parts, "Leg", leg, (3.5, 0, 14))
    torso = {}
    box(torso, -6, 5, -3, 3, 14, 17, bricks)
    box(torso, -5, 4, -2, 2, 18, 18, SAND_GLOW)
    box(torso, -9, 8, -5, 4, 19, 32, bricks)
    box(torso, -9, 8, -6, 5, 31, 32, SAND_DARK)
    box(torso, -5, 4, -6, -6, 20, 29, SAND_DARK)  # gate in its chest
    box(torso, -4, 3, -7, -7, 20, 28, lambda i, j, k: LAPIS if k in (27, 28) else SAND_MID)
    box(torso, -2, 1, -8, -7, 20, 26, JACKAL_DARK)
    box(torso, -1, 0, -8, -8, 21, 25, SAND_GLOW)
    for i, k in ((-9, 30), (-8, 30), (-9, 29), (8, 20), (8, 19), (7, 19)):  # broken corners
        for j in (-5, -4):
            torso.pop((i, j, k), None)
    for i, j, h in ((-6, 2, 7), (-3, 4, 4)):  # cactus growing on the shoulder
        box(torso, i, i + 1, j - 1, j, 33, 33 + h, CACTUS)
    box(torso, -8, -7, 1, 2, 36, 38, CACTUS)
    torso[(-6, 1, 41)] = CORAL_MID
    for i in range(-8, 8):  # sand pouring down the back
        hang(torso, i, 5, 29, 4 + (i * 7) % 9, SAND_LIGHT)
    parts["Torso"] = (torso, (0, 0, 15))
    head = {}
    for n in range(9):  # pyramid in steps
        half = 7 - n * .75
        h = int(round(half))
        if h > 0:
            box(head, -h, h - 1, -h - 1, h - 2, 33 + n, 33 + n, lambda i, j, k: SAND_MID if k % 2 else SAND_LIGHT)
    box(head, -1, 0, -2, -1, 42, 43, GOLD)
    for k in range(34, 38):  # dark opening for the eyes
        j = -8 + int((k - 33) * .75)
        box(head, -4, 3, j, j + 1, k, k, JACKAL_DARK)
    for i in (-4, -2, 1, 3):
        head[(i, -8, 33)] = BONE
    parts["Head"] = (head, (0, -1, 33))
    eyes = {}
    for i in (-4, 1):
        box(eyes, i, i + 2, -8, -8, 35, 36, EYE)
    parts["Eyes"] = (eyes, (0, -1, 33))
    for side in (1, -1):
        arm = {}
        box(arm, 10, 14, -4, 4, 26, 33, bricks)
        box(arm, 9, 15, -5, 5, 33, 34, SAND_DARK)
        box(arm, 11, 13, -2, 1, 24, 25, SAND_GLOW)
        box(arm, 10, 14, -3, 2, 16, 23, bricks)
        box(arm, 11, 13, -2, 1, 14, 15, SAND_GLOW)
        box(arm, 9, 15, -5, 3, 7, 13, bricks)
        if side > 0:
            for i in (9, 11, 13, 15):
                box(arm, i, i, -6, -4, 4, 7, SAND_DARK)
        else:  # a broken column
            for j in range(-22, 8):
                r = 3.6 if j in (-22, -21, -20) else 2.6
                for i in range(7, 18):
                    for k in range(4, 15):
                        if math.hypot(i + .5 - 12.5, k + .5 - 9.5) <= r and not (-5 <= j <= 3 and r < 3):
                            arm[(i, j, k)] = LAPIS if j == -18 else (SAND_DARK if (i + k) % 3 == 0 else BANDAGE_LIGHT)
            arm = mirror(arm)
        parts["LeftArm" if side > 0 else "RightArm"] = (arm, (12 * side, 0, 30))
    return parts


ROLES = [
    ("Mummy", mummy, VOXEL), ("Jackal", jackal, VOXEL), ("Vulture", vulture, VOXEL), ("Scarab", scarab, VOXEL),
    ("CobraSpitter", cobra_spitter, VOXEL), ("CursedVase", cursed_vase, VOXEL), ("ScorpionGuard", scorpion_guard, VOXEL),
    ("SandPriest", sand_priest, VOXEL), ("SandGiant", sand_giant, BIG),
]
