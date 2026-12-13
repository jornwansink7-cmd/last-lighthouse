# The nine enemies of the underwater location (block 3b). Same rules as theme_shapes_a.py and _a2.py.
import math

import voxel_kit as kit
from theme_shapes_a import both, eye_boxes
from theme_shapes_a2 import CRACKS, angry_eyes, disc, green_cross, shield_cracks
from voxel_kit import box, crystal, ellipsoid, front_of, hang, limb, mirror, ramp, speckle, tube

globals().update(kit.COLORS)

VOXEL = 0.125
BIG = 0.375


def fish_zombie():
    """Half man, half fish: gaping mouth, bulging eyes, fins and webbed hands."""
    skin = ramp([(10, FISH_DARK), (26, FISH_MID), (99, FISH_LIGHT)])
    parts = {}
    leg = {}
    box(leg, 1, 6, -3, 2, 1, 13, skin)
    box(leg, 1, 6, -3, 2, 8, 13, WOOD_MID)
    for i in range(1, 7):
        hang(leg, i, -3, 8, i % 3, WOOD_MID)
    box(leg, 1, 7, -8, 2, 0, 1, FISH_LIGHT)  # webbed feet
    for i in (2, 5):
        leg.pop((i, -8, 0)), leg.pop((i, -8, 1))
    box(leg, 7, 8, 0, 3, 4, 8, CORAL_MID)
    both(parts, "Leg", leg, (3.5, 0, 14))
    torso = {}
    box(torso, -8, 7, -4, 3, 14, 29, skin)
    for k in range(15, 29):  # pale belly with scales
        for i in range(-5, 5):
            torso[(i, -5, k)] = BELLY if (i + (k // 2) % 2 * 2) % 4 else FISH_LIGHT
    for (i, j, k) in list(torso):
        if j > -5 and (i + j + k % 2 * 2) % 4 == 0 and k % 2:
            torso[(i, j, k)] = FISH_DARK
    for n, k in enumerate(range(16, 31)):  # fin on the back
        box(torso, -1, 0, 4, 5 + (n if n < 7 else 14 - n) // 1, k, k, CORAL_DARK if n % 3 == 0 else CORAL_MID)
    box(torso, -8, 7, -5, 3, 14, 15, ROPE)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    ellipsoid(head, (0, -1, 37), (7, 8, 7.5), skin)
    front = front_of(head)
    for i in range(-5, 5):  # wide mouth
        for k in range(31, 36):
            if (i, k) in front and abs(i + .5) / 5.5 + abs(k - 33) / 3.6 < 1.3:
                j = front[(i, k)]
                head[(i, j, k)] = MOUTH
                head[(i, j - 1, k)] = CORAL_LIGHT if k in (31, 35) or i in (-5, 4) else MOUTH
    for i in (-3, 0, 2):
        head[(i, front[(i, 34)] - 2, 34)] = BONE
        head[(i + (i < 2), front[(i, 32)] - 2, 32)] = BONE
    for n, j in enumerate(range(-5, 7)):  # crest
        box(head, -1, 0, j, j, 43, 46 + (n % 3) + (2 if 3 < n < 9 else 0), CORAL_DARK if n % 3 == 0 else CORAL_MID)
    for s in (-1, 1):  # ear fins and gills
        for a in range(4):
            i = 7 + a if s > 0 else -8 - a
            box(head, i, i, 0, 1 + a, 35 - a, 39 + a, CORAL_DARK if a % 2 else CORAL_MID)
        for k in (31, 33):
            box(head, 5 if s > 0 else -6, 5 if s > 0 else -6, 1, 4, k, k, FISH_DARK)
        ellipsoid(head, (5 * s, -6, 39), (2.8, 2.6, 2.8), lambda i, j, k: FISH_DARK)
    eyes = {}
    for i0 in (-7, 4):
        box(eyes, i0, i0 + 2, -10, -8, 38, 40, EYE)
    for p in eyes:
        head.pop(p, None)
    parts["Head"] = (head, (0, 0, 30))
    parts["Eyes"] = (eyes, (0, 0, 30))
    arm = {}
    box(arm, 8, 11, -13, 2, 24, 28, skin)
    for j in range(-8, 1):  # fin under the arm
        hang(arm, 10, j, 23, 2 + (j * 3) % 4, CORAL_MID)
    box(arm, 7, 12, -16, -14, 24, 26, FISH_LIGHT)
    for i in (7, 9, 12):
        box(arm, i, i, -20, -17, 25, 25, FISH_LIGHT)
    for i in (8, 10, 11):
        box(arm, i, i, -18, -17, 25, 25, CORAL_LIGHT)
    for k, n in ((23, 4),):
        hang(arm, 8, -11, k, n, WEED)
    both(parts, "Arm", arm, (9.5, 0, 27))
    return parts


def shark_runner():
    """A shark that learned to run: huge jaws on four stubby legs."""
    skin = ramp([(10, SUIT_LIGHT), (14, SHARK_LIGHT), (99, SHARK_MID)], .12)
    body = {}
    for j in range(-7, 14):
        r = 6.2 - max(0, j - 2) * .34 - max(0, -j - 4) * .2
        for i in range(-8, 8):
            for k in range(4, 24):
                if (i + .5) ** 2 + ((k + .5 - 13.5) * .95) ** 2 <= r * r:
                    body[(i, j, k)] = skin(i, j, k)
    for n in range(9):  # dorsal fin
        box(body, -1, 0, -3 + n, 4 + n // 3, 19 + n, 19 + n, SHARK_DARK)
    for s in (-1, 1):  # gills
        for j in (-6, -4, -2):
            for k in range(11, 17):
                i = max((a for (a, b, c) in body if b == j and c == k), default=0)
                body[(i if s > 0 else -i - 1, j, k)] = SHARK_DARK
    head = {}
    for j in range(-21, -6):
        t = (j + 21) / 14
        r = 2.2 + 4 * math.sqrt(max(0, t))
        for i in range(-8, 8):
            for k in range(13, 24):
                if (i + .5) ** 2 + ((k + .5 - 14) * .95) ** 2 <= r * r:
                    head[(i, j, k)] = skin(i, j, k)
    for j in range(-18, -6):  # lower jaw, wide open
        half = 3 + (j + 18) // 4
        k = 6 + (j + 18) // 4
        box(head, -half, half - 1, j, j, k, k + 1, SUIT_LIGHT)
        box(head, -half + 1, half - 2, j, j, k + 2, k + 2, PARKA_DARK)
        if j % 2 == 0:
            for i in (-half, half - 1):
                box(head, i, i, j, j, k + 2, k + 3, BONE)
    for i in range(-2, 2):
        head[(i, -18, 8 + i % 2)] = BONE
    box(head, -5, 4, -8, -7, 8, 13, PARKA_DARK)  # throat
    for j in range(-19, -8, 2):  # upper teeth
        half = max((a for (a, b, c) in head if b == j and c == 13), default=2)
        for i in (half, -half - 1):
            box(head, i, i, j, j, 11, 12, BONE)
    for i in (-2, 0, 1):
        box(head, i, i, -20, -20, 11, 12, BONE)
    for i in (-2, 1):
        head[(i, -21, 15)] = SHARK_DARK
    eyes = {}
    for s in (-1, 1):
        i = 4 if s > 0 else -5
        box(eyes, i - (s < 0), i + (s > 0), -14, -13, 16, 17, EYE)
        box(head, i - (s < 0), i + (s > 0), -15, -12, 18, 18, SHARK_DARK)
    for p in eyes:
        head.pop(p, None)
    parts = {"Body": (body, (0, 0, 13)), "Head": (head, (0, -7, 13)), "Eyes": (eyes, (0, -7, 13))}
    for name, j in (("FrontLeg", -4), ("BackLeg", 6)):
        leg = {}
        box(leg, 3, 6, j - 2, j + 2, 5, 11, SHARK_MID)
        box(leg, 4, 6, j - 1, j + 1, 1, 5, SHARK_LIGHT)
        box(leg, 3, 7, j - 4, j + 1, 0, 1, SHARK_DARK)
        for i in (3, 5, 7):
            leg[(i, j - 5, 0)] = BONE
        if j < 0:  # side fins
            for n in range(5):
                box(leg, 7 + n, 7 + n, j + n // 2, j + 3 + n // 2, 10 - n // 2, 10 - n // 2, SHARK_DARK)
        both(parts, name, leg, (4.5, j, 10))
    tail = {}
    tube(tail, [(0, 13, 13.5, 2.4), (0, 19, 14, 1.4)], skin)
    for n in range(9):
        box(tail, -1, 0, 18 + n // 2, 21 + n // 2, 14 + n, 14 + n, SHARK_DARK)
        if n < 6:
            box(tail, -1, 0, 18 + n // 2, 20 + n // 2, 13 - n, 13 - n, SHARK_DARK)
    parts["Tail"] = (tail, (0, 13, 14))
    return parts


def angler_fish():
    """A deep-sea fish with a glowing lure and far too many teeth."""
    skin = ramp([(6, DEEP_LIGHT), (12, DEEP_MID), (99, DEEP_DARK)], .2)
    body = {}
    ellipsoid(body, (0, 1, 10), (7, 9, 7.5), skin)
    front = front_of(body)
    for (i, k), j in front.items():  # mouth
        if 5 <= k <= 12 and abs(i + .5) < 6.4 - abs(k - 8) * .5:
            body[(i, j, k)] = MOUTH
    for i in range(-6, 6):
        for k, d in ((4, 1), (13, -1)):
            if (i, k) in front:
                box(body, i, i, front[(i, k)] - 1, front[(i, k)], k, k, DEEP_LIGHT)
                if i % 2 == 0:
                    length = 4 if i % 4 == 0 else 2
                    for n in range(length):
                        body[(i, front[(i, k)] - 1, k + d * (n + 1))] = BONE
    for j in range(-4, 8):  # ragged back fin
        box(body, -1, 0, j, j, 17, 18 + (j * 5) % 4, JELLY_DARK)
    speckle(body, SEA_GLOW, .02, lambda i, j, k: j > 0)
    tube(body, [(0, -4, 17, 1), (0, -7, 22, .9), (0, -12, 24, .9), (0, -15, 22, .9)], lambda i, j, k: DEEP_LIGHT)
    ellipsoid(body, (0, -16, 20), (2.4, 2.4, 2.4), lambda i, j, k: SEA_GLOW)
    eyes = {}
    for i in (-5, 3):
        for a in (i, i + 1):
            for k in (14, 15):
                if (a, k) in front:
                    eyes[(a, front[(a, k)] - 1, k)] = EYE
                    body[(a, front[(a, k)], k)] = DEEP_DARK
    parts = {"Body": (body, (0, 0, 9)), "Eyes": (eyes, (0, 0, 9))}
    wing = {}
    for n in range(6, 18):
        for j in range(-2 + (n - 6) // 3, 7 - (n * 2) % 4 + (n - 6) // 3):
            wing[(n, j, 9 + (n - 6) // 4)] = JELLY_DARK if (j - n // 3) % 3 else DEEP_LIGHT
    both(parts, "Wing", wing, (6, 1, 9))
    tail = {}
    tube(tail, [(0, 9, 10, 3), (0, 13, 10, 1.6)], skin)
    for n in range(8):
        box(tail, -1, 0, 14 + n // 2, 18 + n // 2 - n % 2, 10 + n, 10 + n, JELLY_DARK if n % 3 else DEEP_LIGHT)
        box(tail, -1, 0, 14 + n // 2, 18 + n // 2 - n % 2, 9 - n, 9 - n, JELLY_DARK if n % 3 else DEEP_LIGHT)
    parts["Tail"] = (tail, (0, 9, 10))
    return parts


def octopus():
    """A pink octopus; it pulls itself up the tower with eight arms."""
    skin = ramp([(9, OCTO_LIGHT), (15, OCTO_MID), (99, OCTO_DARK)], .3)
    body = {}
    ellipsoid(body, (0, 3, 17), (7.5, 8, 8.5), skin)
    ellipsoid(body, (0, 0, 8), (6, 6, 4), skin)
    speckle(body, OCTO_LIGHT, .06, lambda i, j, k: k > 14)
    for a, j, k, r in ((4, 8, 21, 1.8), (-5, 7, 18, 2), (1, 9, 15, 1.6), (-2, 4, 25, 1.7)):  # spots
        for (x, y, z) in list(body):
            if (x - a) ** 2 + (y - j) ** 2 + (z - k) ** 2 < r * r * 2.2:
                body[(x, y, z)] = OCTO_LIGHT
    eyes = angry_eyes(body, (2, 3, 4), 13, 15, OCTO_DARK)
    front = front_of(body)
    for a in range(1, 6):
        for i in (a, -a - 1):
            k = 16 + a // 3
            if (i, k) in front:
                body[(i, front[(i, k)] - 1, k)] = OCTO_DARK
    box(body, -1, 0, -8, -6, 8, 9, OCTO_DARK)  # beak
    box(body, -1, 0, -8, -7, 7, 7, MOUTH)
    parts = {"Body": (body, (0, 0, 8)), "Eyes": (eyes, (0, 0, 8))}

    def arm_color(i, j, k):
        return OCTO_LIGHT if k <= 1 or (i + j) % 5 == 0 else OCTO_MID

    for n, (j, dj) in enumerate(((-3, -5), (1, 1), (4, 7))):
        leg = {}
        tube(leg, [(5, j, 8, 2), (9, j + dj * .4, 10, 1.7), (13, j + dj * .8, 5, 1.4), (15, j + dj, 1.4, 1.2), (19, j + dj * 1.3, 1.2, 1), (20, j + dj * 1.2, 3, .8)], arm_color)
        parts[f"LeftLeg{n + 1}"] = (leg, (5, j, 8))
        parts[f"RightLeg{n + 1}"] = (mirror(leg), (-5, j, 8))
    claw = {}
    tube(claw, [(3, -5, 8, 1.8), (6, -11, 8, 1.6), (7, -15, 12, 1.4), (5, -17, 17, 1.2), (3, -15, 19, .9)], arm_color)
    for k in range(10, 18, 2):  # suckers
        j = min((b for (a, b, c) in claw if c == k), default=None)
        i = [a for (a, b, c) in claw if c == k and b == j][0]
        claw[(i, j - 1, k)] = BONE
    both(parts, "Claw", claw, (3, -5, 8))
    return parts


def sea_anemone():
    """A sea anemone on a walking lump of coral; it spits from the middle of its tentacles."""
    rocky = ramp([(6, BARNACLE), (12, CORAL_DARK), (99, CORAL_MID)], .35)
    parts = {}
    leg = {}
    box(leg, 2, 6, -2, 3, 2, 8, rocky)
    box(leg, 1, 7, -5, 3, 0, 2, BARNACLE)
    speckle(leg, WEED_LIGHT, .1)
    both(parts, "Leg", leg, (4, 0, 8))
    torso = {}
    for k in range(7, 27):
        r = 8.6 - abs(k - 12) * .16 + (k > 23) * .8
        for i in range(-11, 11):
            for j in range(-11, 11):
                d = math.hypot(i + .5, j + .5)
                a = math.atan2(j + .5, i + .5)
                if d <= r + .5 * math.cos(a * 9):  # ribbed column
                    torso[(i, j, k)] = CORAL_DARK if math.cos(a * 9) < -.4 else (CORAL_LIGHT if k > 23 else CORAL_MID)
    for (i, j, k) in list(torso):
        if k < 11:
            torso[(i, j, k)] = rocky(i, j, k)
    for i, j, k in ((7, -5, 10), (-8, -3, 13), (5, 7, 12)):  # barnacles
        ellipsoid(torso, (i, j, k), (2, 2, 2), lambda a, b, c: BARNACLE)
    front = front_of(torso)
    for i in range(-5, 5):  # grin
        for k in range(12, 16):
            if (i, k) in front and k >= 12 + (abs(i + .5) > 3.5):
                tooth = (k == 15 and i % 2) or (k == 12 and i % 3 == 0)
                torso[(i, front[(i, k)], k)] = BONE if tooth else MOUTH
    parts["Torso"] = (torso, (0, 0, 8))
    head = {}
    disc(head, 8, 27, 28, CORAL_LIGHT)
    disc(head, 4, 29, 29, SEA_GLOW)
    for ring, (count, r0, r1, height) in enumerate(((7, 4.5, 7, 41), (11, 7, 12, 37))):
        for n in range(count):
            a = 2 * math.pi * (n + ring * .5) / count
            x, y = math.cos(a), math.sin(a)
            h = height - (n * 5) % 4
            tube(head, [(x * r0, y * r0, 28, 1.3), (x * r1, y * r1, (28 + h) / 2, 1.2), (x * (r1 - 1), y * (r1 - 1), h, 1.1)],
                 lambda i, j, k, h=h: SEA_GLOW if k > h - 2 else (JELLY_LIGHT if k > h - 6 else JELLY_MID))
    eyes = angry_eyes(torso, (2, 3, 4), 18, 20, CORAL_DARK)
    parts["Head"] = (head, (0, 0, 27))
    parts["Eyes"] = (eyes, (0, 0, 27))
    arm = {}
    tube(arm, [(8, 0, 18, 1.8), (12, -2, 15, 1.6), (13, -7, 17, 1.3)], lambda i, j, k: CORAL_LIGHT if (i + j) % 4 == 0 else CORAL_MID)
    ellipsoid(arm, (13, -9, 18), (2.4, 2.4, 2.4), lambda i, j, k: CORAL_LIGHT)
    both(parts, "Arm", arm, (8, 0, 18))
    return parts


def puffer_fish():
    """An inflated pufferfish covered in spikes, with a naval mine's fuse on top."""
    skin = ramp([(11, PUFFER_LIGHT), (17, PUFFER_MID), (99, PUFFER_DARK)], .25)
    body = {}
    ellipsoid(body, (0, 0, 15), (9.5, 9.5, 9.5), skin)
    speckle(body, WOOD_MID, .12, lambda i, j, k: k > 17)
    for el in (-30, 5, 40):  # spikes all around
        for n in range(9):
            a = math.radians(n * 40 + (20 if el == 5 else 0))
            e = math.radians(el)
            x, y, z = math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e)
            if y < -.75 and el == 5:
                continue  # room for the face
            tube(body, [(x * 9, y * 9, 15 + z * 9, 1.1), (x * 12.5, y * 12.5, 15 + z * 12.5, .8)], lambda i, j, k: BONE)
    front = front_of(body)
    for i in range(-3, 3):  # pouting lips
        for k in (10, 11, 12, 13):
            j = front.get((i, k))
            if j is not None:
                edge = i in (-3, 2) or k in (10, 13)
                body[(i, j, k)] = MOUTH
                if edge:
                    body[(i, j - 1, k)] = CORAL_LIGHT
    body[(-1, front[(-1, 12)] - 1, 12)] = body[(0, front[(0, 12)] - 1, 12)] = BONE
    eyes = angry_eyes(body, (3, 4, 5), 15, 18, WOOD_DARK)
    for s in (-1, 1):  # side fins
        for n in range(5):
            i = 9 + n if s > 0 else -10 - n
            box(body, i, i, 0, 3 + n // 2, 13 - n // 2, 16 + n // 2, PUFFER_MID if n % 2 else PUFFER_DARK)
    for n in range(6):  # tail fin
        box(body, -1, 0, 9 + n, 9 + n, 15 - n // 2 - 1, 16 + n // 2, PUFFER_MID if n % 2 else PUFFER_DARK)
    disc(body, 3.5, 24, 25, IRON)
    disc(body, 2.2, 26, 27, IRON_DARK)
    fuse = {}
    box(fuse, -1, 0, -1, 0, 28, 31, ORANGE_GLOW)
    for p in ((-2, -1, 30), (1, 0, 31), (-1, 0, 32), (0, -1, 32), (0, -1, 33)):
        fuse[p] = ORANGE_GLOW
    parts = {"Body": (body, (0, 0, 6)), "Eyes": (eyes, (0, 0, 6)), "Fuse": (fuse, (0, 0, 28))}
    leg = {}
    box(leg, 2, 4, -1, 1, 1, 7, PUFFER_DARK)
    box(leg, 1, 6, -6, 2, 0, 1, PUFFER_MID)
    for i in (2, 4):
        leg.pop((i, -6, 0)), leg.pop((i, -6, 1))
    both(parts, "Leg", leg, (3, 0, 6))
    return parts


def turtle_guard():
    """An upright sea turtle that holds its own shell in front of it."""
    skin = ramp([(10, TURTLE_DARK), (26, TURTLE_MID), (99, TURTLE_LIGHT)], .25)
    parts = {}
    leg = {}
    box(leg, 1, 7, -3, 3, 2, 12, skin)
    box(leg, 1, 8, -7, 3, 0, 2, TURTLE_DARK)
    for i in (2, 4, 6):
        box(leg, i, i, -8, -8, 0, 1, BONE)
    both(parts, "Leg", leg, (4, 0, 12))
    torso = {}
    ellipsoid(torso, (0, 1, 21), (9.5, 7, 10.5), skin)
    for k in range(13, 30):  # plastron
        half = 7 if 16 < k < 27 else 5
        box(torso, -half, half - 1, -7, -6, k, k, lambda i, j, kk: SAND_MID if kk % 5 == 0 or i in (-1, 0) else SAND_LIGHT)
    box(torso, -9, 8, -5, 6, 14, 16, ROPE)
    parts["Torso"] = (torso, (0, 0, 12))
    head = {}
    tube(head, [(0, 0, 29, 3.2), (0, -3, 35, 3)], skin)
    ellipsoid(head, (0, -5, 39), (5.5, 6.5, 5), skin)
    box(head, -2, 1, -13, -10, 36, 39, SAND_MID)  # beak
    box(head, -1, 0, -14, -13, 35, 37, SAND_DARK)
    box(head, -3, 2, -11, -9, 35, 35, MOUTH)
    for i, j in ((-3, -4), (1, -6), (2, -2), (-2, -8), (-1, -1)):
        for k in (44, 43, 42):
            if (i, j, k) in head:
                head[(i, j, k)] = TURTLE_DARK
                break
    disc(head, 5.8, 40, 41, PARKA, (0, -5))  # pirate-like headband
    box(head, 4, 5, 0, 5, 37, 41, PARKA)
    eyes = {}
    for i in (-5, 3):
        box(eyes, i, i + 1, -11, -10, 38, 39, EYE)
        box(head, i, i + 1, -10, -8, 37, 39, TURTLE_DARK)
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    left = {}
    dj, _ = limb(left, 9, 12, -3, 2, 28, 11, skin, slope=.5)
    box(left, 8, 12, -4 + dj, 1 + dj, 14, 18, TURTLE_DARK)
    parts["LeftArm"] = (left, (10, 0, 27))
    right = {}
    box(right, -13, -10, -3, 2, 21, 28, skin)
    box(right, -13, -9, -6, 1, 14, 21, TURTLE_DARK)
    tube(right, [(-11, 4, 17, 1.2), (-11, -22, 17, 1.2)], lambda i, j, k: WOOD_MID)  # trident
    box(right, -16, -7, -23, -22, 16, 17, BRASS)
    for i in (-16, -12, -8):
        box(right, i, i + 1, -29, -23, 16, 17, BRASS)
    parts["RightArm"] = (right, (-11, 0, 27))
    shield = {}  # the shell: domed, with hexagonal plates
    for i in range(-12, 12):
        for k in range(1, 35):
            d = ((i + .5) / 12) ** 2 + ((k + .5 - 18) / 17) ** 2
            if d <= 1:
                bulge = int(round(5 * math.sqrt(1 - d)))
                row = (k - 2) // 8
                col = (i + 12 + (row % 2) * 4) % 8
                seam = (k - 2) % 8 == 0 or col == 0
                c = SHELL_DARK if seam else (SHELL_LIGHT if 2 < (k - 2) % 8 < 6 and 2 < col < 6 else SHELL_MID)
                if d > .86:
                    c = SAND_DARK
                box(shield, i, i, -11 - bulge, -10, k, k, c)
                if not seam and d < .8 and 2 < (k - 2) % 8 < 6 and 2 < col < 6:
                    shield[(i, -12 - bulge, k)] = SHELL_LIGHT
    parts["Shield"] = (shield, (0, -10, 18))
    parts["ShieldCracks"] = (shield_cracks(shield, CRACKS), (0, -10, 18))
    return parts


def jelly_healer():
    """A floating jellyfish that heals with its light."""
    torso = {}
    ellipsoid(torso, (0, 0, 24), (5.5, 5.5, 7), ramp([(22, JELLY_MID), (99, JELLY_LIGHT)]))
    for n in range(8):  # ruffled middle arms
        a = 2 * math.pi * n / 8
        x, y = math.cos(a), math.sin(a)
        low = 2 + (n * 5) % 8
        points = [(x * 3.5, y * 3.5, 20, 1.4)]
        for m, k in enumerate(range(16, low, -4)):
            sway = 1.2 if m % 2 else -.6
            points.append((x * (3.8 + sway), y * (3.8 + sway), k, 1.2))
        tube(torso, points, lambda i, j, k: JELLY_LIGHT if k % 5 == 0 else (CORAL_LIGHT if k > 13 else JELLY_MID))
    box(torso, -4, 3, -7, -5, 18, 27, JELLY_DARK)
    parts = {"Torso": (torso, (0, 0, 18)), "Cross": (green_cross(torso, -8, 22), (0, 0, 18))}
    head = {}
    for k in range(29, 44):  # bell
        r = 10.5 * math.sqrt(max(0, 1 - ((k - 30) / 14.5) ** 2))
        for i in range(-12, 12):
            for j in range(-12, 12):
                d = math.hypot(i + .5, j + .5)
                if d <= r and (k > 31 or d > r - 2.5):
                    a = math.atan2(j + .5, i + .5)
                    head[(i, j, k)] = JELLY_DARK if abs(math.cos(a * 4)) < .16 and k < 41 else (JELLY_LIGHT if k > 37 else JELLY_MID)
    for (i, j) in sorted({(i, j) for (i, j, k) in head if k == 29}):  # frilled edge
        if math.hypot(i + .5, j + .5) > 9.4:
            hang(head, i, j, 28, 1 + (i * 3 + j * 5) % 3, JELLY_LIGHT if (i + j) % 2 else CORAL_LIGHT)
    for i, j in ((-4, -2), (3, -3), (0, 3), (-3, 4), (5, 2)):  # lights on the bell
        top = max(k for (a, b, k) in head if a == i and b == j)
        box(head, i, i + 1, j, j + 1, top, top + 1, SEA_GLOW)
    front = front_of(head)
    eyes = {}
    for i in (-5, -4, -3, 2, 3, 4):
        for k in (33, 34, 35):
            eyes[(i, front[(i, k)] - 1, k)] = GREEN_GLOW
            head[(i, front[(i, k)], k)] = JELLY_DARK
    for i in range(-2, 2):
        head[(i, front[(i, 31)] - 0, 31)] = JELLY_DARK
    parts["Head"] = (head, (0, 0, 29))
    parts["Eyes"] = (eyes, (0, 0, 29))

    def tentacle(i, j, k):
        return JELLY_LIGHT if (j + k) % 4 == 0 else JELLY_MID

    left = {}
    tube(left, [(6, 0, 27, 1.5), (10, -3, 20, 1.4), (9, -8, 15, 1.2), (12, -12, 17, 1)], tentacle)
    parts["LeftArm"] = (left, (6, 0, 27))
    right = {}
    tube(right, [(-6, 0, 27, 1.5), (-11, -3, 21, 1.4), (-11, -9, 20, 1.2), (-11, -12, 25, 1)], tentacle)
    ellipsoid(right, (-11, -12, 29), (3, 3, 3), lambda i, j, k: SEA_GLOW)
    for n in range(4):
        a = math.pi / 2 * n
        tube(right, [(-11 + math.cos(a) * 2, -12 + math.sin(a) * 2, 25, .8), (-11 + math.cos(a) * 3.8, -12 + math.sin(a) * 3.8, 29, .8)], tentacle)
    parts["RightArm"] = (right, (-6, 0, 27))
    return parts


def crab_giant():
    """A crab the size of a house on two legs: coral and a wreck's mast on its shell (big voxels)."""
    shell = ramp([(16, CRAB_LIGHT), (24, CRAB_MID), (99, CRAB_DARK)], .25)
    parts = {}
    leg = {}
    tube(leg, [(4, 0, 14, 2.6), (7, -1, 9, 2.4), (5, 0, 3, 1.8)], shell)
    box(leg, 3, 7, -4, 2, 0, 3, CRAB_DARK)
    box(leg, 4, 6, -6, -5, 0, 1, BONE)
    both(parts, "Leg", leg, (4, 0, 14))
    torso = {}
    ellipsoid(torso, (0, 1, 23), (12, 8, 9.5), shell)
    front = front_of(torso)
    for (i, k), j in front.items():  # pale belly plates
        if 14 < k < 24 and abs(i + .5) < 7 - abs(k - 19) * .5:
            torso[(i, j, k)] = CRAB_DARK if k % 3 == 0 else BONE
    for s in (-1, 1):  # small legs at the sides
        for n, k in enumerate((16, 19)):
            tube(torso, [(9 * s, 2 + n * 2, k, 1.2), (14 * s, 3 + n * 2, k + 2, 1), (15 * s, 3 + n * 2, k - 5, .9)], lambda i, j, kk: CRAB_MID if kk > 14 else CRAB_DARK)
    for i, j, k in ((8, 2, 30), (-9, 3, 29), (4, 7, 28), (-4, 7, 31), (0, 8, 24), (10, 4, 25)):
        ellipsoid(torso, (i, j, k), (2, 2, 2), lambda a, b, c: BARNACLE)
    for base, tips in (((-7, 4, 30), ((-9, 5, 40), (-12, 5, 36), (-5, 6, 37))), ((7, 5, 30), ((9, 6, 37), (5, 7, 39)))):  # coral
        for tip in tips:
            tube(torso, [(*base, 1.4), (*tip, 1)], lambda i, j, k: CORAL_LIGHT if k > 35 else CORAL_MID)
    box(torso, -1, 1, 5, 7, 30, 43, lambda i, j, k: WOOD_DARK if k % 4 == 0 else WOOD_MID)  # broken mast
    box(torso, -6, 6, 6, 6, 38, 39, WOOD_LIGHT)
    for i in range(-5, 6):
        hang(torso, i, 6, 37, 3 + (i * i) % 5, FOAM)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    ellipsoid(head, (0, -6, 30), (6.5, 4.5, 4.5), shell)
    for s in (-1, 1):  # eye stalks and mouth parts
        tube(head, [(3 * s, -8, 33, 1), (4 * s, -9, 38, 1)], lambda i, j, k: CRAB_LIGHT)
        tube(head, [(1.8 * s, -10, 28, 1.3), (2 * s, -11, 24, 1)], lambda i, j, k: CRAB_LIGHT if k > 25 else BONE)
        ellipsoid(head, (4 * s, -9, 40), (2, 2, 2), lambda i, j, k: CRAB_DARK)
    box(head, -3, 2, -11, -9, 27, 29, MOUTH)
    eyes = {}
    for i in (-5, 3):
        box(eyes, i, i + 1, -12, -11, 39, 40, EYE)
        box(head, i, i + 1, -10, -10, 39, 40, CRAB_DARK)
    for p in eyes:
        head.pop(p, None)
    parts["Head"] = (head, (0, -4, 28))
    parts["Eyes"] = (eyes, (0, -4, 28))
    for side, big in ((1, 1.0), (-1, 1.35)):
        arm = {}
        tube(arm, [(11, -1, 27, 2.6), (16, -2, 23, 2.4), (16, -5, 16, 2.6)], shell)
        c = (16, -8, 11)
        ellipsoid(arm, c, (4 * big, 4.5 * big, 4 * big), shell)
        for di, length in ((-3, 9), (3, 9)):  # two pincers
            tube(arm, [(c[0] + di * big, c[1] - 3 * big, c[2] - 1, 1.7 * big), (c[0] + di * 1.5 * big, c[1] - 7 * big, c[2] - 2, 1.4 * big),
                       (c[0] + di * .3 * big, c[1] - 11 * big, c[2] - 3, 1)], lambda i, j, k, j0=c[1] - 8 * big: BONE if j < j0 else CRAB_LIGHT)
        for a, k in ((0, 4), (2, 3), (-2, 3)):
            ellipsoid(arm, (c[0] + a, c[1], c[2] + k * big), (1.2, 1.2, 1.2), lambda i, j, kk: BONE)
        if side < 0:
            arm = mirror(arm)
        parts["LeftArm" if side > 0 else "RightArm"] = (arm, (11 * side, 0, 27))
    return parts


ROLES = [
    ("FishZombie", fish_zombie, VOXEL), ("SharkRunner", shark_runner, VOXEL), ("AnglerFish", angler_fish, VOXEL),
    ("Octopus", octopus, VOXEL), ("SeaAnemone", sea_anemone, VOXEL), ("PufferFish", puffer_fish, VOXEL),
    ("TurtleGuard", turtle_guard, VOXEL), ("JellyHealer", jelly_healer, VOXEL), ("CrabGiant", crab_giant, BIG),
]
