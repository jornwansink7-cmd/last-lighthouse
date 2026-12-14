# The enemies of Story stages 9-10: the jellyfish lagoon and the ruined harbour town. See story_shapes_b1.py.
import math

import voxel_kit as kit
from story_shapes_a1 import ring_y
from theme_shapes_a import both, eye_boxes
from theme_shapes_a2 import angry_eyes, disc
from voxel_kit import box, ellipsoid, front_of, hang, ramp, speckle, tube

globals().update(kit.COLORS)

VOXEL = 0.125


# --- Stage 9: Kwallenlagune ----------------------------------------------------------------------
def fire_jelly():
    """A burning jellyfish with a furious face and stinging threads."""
    bell = ramp([(16, FIRE_DEEP), (19, FIRE_DARK), (24, FIRE_MID), (99, FIRE_LIGHT)], .25)
    body = {}
    ellipsoid(body, (0, 0, 17), (10, 9.5, 11), bell, lambda i, j, k: k >= 14)
    for n in range(36):  # frilled rim
        a = n * math.tau / 36
        ellipsoid(body, (math.cos(a) * 9.6, math.sin(a) * 9.1, 14 - (n % 3 == 0)), (1.7, 1.7, 1.8), lambda i, j, k, c=(FIRE_LIGHT if n % 3 else FIRE_DARK): c)
    for n in range(7):  # flames on top
        a = n * math.tau / 7
        r = 3.4 if n else 0
        x, y = math.cos(a) * r, math.sin(a) * r
        top = 30 + (n * 5) % 3 + (4 if n == 0 else 0)
        tube(body, [(x, y, 26, 1.4), (x * 1.2, y * 1.2 + 1, 28, 1.2), (x * 1.1, y + 3, top, .8)], lambda i, j, k: FLAME_GLOW)
    for a, z in ((1.2, 20), (2.4, 22), (3.4, 19), (4.0, 23), (5.3, 20), (.2, 23)):  # glowing spots at the sides and back
        if math.sin(a) > -.5:
            r = 10 * math.sqrt(max(0, 1 - ((z - 17) / 11) ** 2))
            ellipsoid(body, (math.cos(a) * r, math.sin(a) * r * .95, z), (1.6, 1.6, 1.6), lambda i, j, k: FLAME_GLOW, lambda i, j, k: (i, j, k) in body)
    front = front_of(body)
    for i in range(-5, 5):  # jagged mouth
        for k in range(15, 18):
            if (i, k) in front and k <= 17 - (i % 2):
                body[(i, front[(i, k)], k)] = MOUTH
    eyes = angry_eyes(body, (2, 3, 4, 5), 19, 22, FIRE_DEEP)
    parts = {"Body": (body, (0, 0, 16)), "Eyes": (eyes, (0, 0, 16))}
    side = {}
    for n, (x, y) in enumerate(((3, -5), (7, -3), (8, 2), (5, 6), (3, 1))):
        low = (2, 4, 0, 3, 6)[n]
        tube(side, [(x, y, 14, 1.3), (x + 1.5, y + 1, 10, 1.1), (x - .5, y + 2, 6, 1), (x + 1, y + 3, low, .9)],
             lambda i, j, k: FIRE_LIGHT if k % 4 == 0 else (FIRE_DARK if k < 6 else FIRE_MID))
    both(parts, "Tentacles", side, (5, 0, 14))
    return parts


def volt_eel():
    """An electric eel that rears up like a cobra; lightning runs along its sides."""
    def skin(i, j, k):
        return VOLT_LIGHT if (i * 5 + j * 3 + k * 7) % 12 == 0 else (VOLT_DARK if (i + j * 2 + k) % 5 < 2 else VOLT_MID)

    def stripe(vox, axis):
        """A zigzag of light on both sides."""
        outer = {}
        for (i, j, k) in vox:
            key = (j, k)
            outer[key] = max(outer.get(key, -99), i)
        for (j, k), i in outer.items():
            t = (j if axis == "j" else k)
            mid = centre(j, k, axis)
            if mid is not None and abs((k if axis == "j" else j) - mid - (abs(t % 6 - 3) - 1)) < 1:
                vox[(i, j, k)] = VOLT_GLOW
                low = min(a for (a, b, c) in vox if b == j and c == k)
                vox[(low, j, k)] = VOLT_GLOW

    def centre(j, k, axis):
        return 5 if axis == "j" else -4 - (k - 8) * .25

    body = {}
    tube(body, [(0, 8, 5, 5), (0, 0, 5.5, 5.4), (0, -4, 8, 5)], lambda i, j, k: VOLT_BELLY if k < 2 else skin(i, j, k))
    stripe(body, "j")
    neck = {}
    tube(neck, [(0, -3, 8, 5), (0, -6, 14, 4.6), (0, -5, 21, 4.4), (0, -6, 26, 4.4)], lambda i, j, k: VOLT_BELLY if j < -8 else skin(i, j, k))
    for k in range(10, 26, 3):
        for i in range(-3, 3):
            p = min(((j) for (a, j, c) in neck if a == i and c == k), default=None)
            if p is not None:
                neck[(i, p, k)] = FUR_DARK
    stripe(neck, "k")
    for k in range(10, 29):  # back fin
        back = max((j for (i, j, c) in neck if i == 0 and c == k), default=None)
        if back is not None:
            box(neck, -1, 0, back + 1, back + 2 + (k % 4 == 0) * 2, k, k, VOLT_LIGHT)
    head = {}
    ellipsoid(head, (0, -9, 29), (6.5, 7, 5), skin)
    box(head, -5, 4, -18, -10, 29, 31, skin)  # broad, blunt snout
    box(head, -5, 4, -17, -9, 23, 24, VOLT_BELLY)
    box(head, -4, 3, -16, -9, 25, 25, CORAL_DARK)
    box(head, -4, 3, -11, -9, 25, 28, MOUTH)
    for i in (-5, -3, -1, 0, 2, 4):
        box(head, i, i, -18, -18, 27 + (i % 2 == 0), 28, BONE)
        box(head, i, i, -17, -17, 25, 26, BONE)
    for j in (-15, -12):
        for i in (-5, 4):
            box(head, i, i, j, j, 27, 28, BONE)
    for s in (-1, 1):  # electric frill
        for n, (z, l) in enumerate(((25, 5), (28, 7), (31, 8), (34, 6))):
            tube(head, [(5 * s, -6, 28 + (z - 28) * .4, 1), ((6 + l) * s, -4, z, .8)], lambda i, j, k: VOLT_LIGHT)
            ellipsoid(head, ((6 + l) * s, -4, z), (1.2, 1.2, 1.2), lambda i, j, k: VOLT_GLOW)
    eyes = {}
    for s in (-1, 1):
        x = 3 if s > 0 else -6
        box(eyes, x, x + 2, -15, -13, 32, 33, EYE)
        box(head, x, x + 2, -14, -11, 34, 34, VOLT_DARK)
    for p in eyes:
        head.pop(p, None)
    tail = {}
    tube(tail, [(0, 8, 5, 4.8), (4, 14, 4.4, 4.2), (3, 20, 4, 3.6)], lambda i, j, k: VOLT_BELLY if k < 2 else skin(i, j, k))
    tip = {}
    tube(tip, [(3, 20, 4, 3.4), (-2, 26, 3, 2.6), (-3, 32, 3, 1.6)], lambda i, j, k: VOLT_BELLY if k < 1 else skin(i, j, k))
    ellipsoid(tip, (-3, 34, 3), (2, 2, 2), lambda i, j, k: VOLT_GLOW)
    return {"Body": (body, (0, 0, 6)), "Neck": (neck, (0, -3, 8)), "Head": (head, (0, -6, 26)), "Eyes": (eyes, (0, -6, 26)),
            "Tail": (tail, (0, 8, 5)), "TailTip": (tip, (3, 20, 4))}


def lagoon_zombie():
    """A drowned tourist: flowered shirt, diving mask, flippers and a jellyfish on the head."""
    skin = lambda i, j, k: LAGOON_SKIN if (i * 3 + j * 5 + k * 2) % 8 else LAGOON_DARK

    def shirt(i, j, k):
        a, b = (i + (k // 6) * 3) % 7, k % 6
        if (a, b) in ((3, 3),):
            return FIRE_LIGHT
        if (a, b) in ((2, 3), (4, 3), (3, 2), (3, 4)):
            return FOAM
        return SHIRT_DARK if (i + j + k) % 11 == 0 else SHIRT_PINK

    parts = {}
    leg = {}
    box(leg, 1, 5, -2, 2, 2, 8, skin)
    box(leg, 1, 6, -3, 2, 7, 13, lambda i, j, k: KHAKI_DARK if k == 7 or (i + k) % 9 == 0 else KHAKI)
    box(leg, 6, 6, -2, 1, 8, 11, KHAKI_DARK)
    for n in range(9):  # flippers
        half = 2 + n // 3
        box(leg, 3 - half, 3 + half, -2 - n, -2 - n, 0, 1 if n < 5 else 0, FIRE_MID if (n + half) % 3 else FIRE_LIGHT)
    box(leg, 1, 5, -2, 2, 0, 2, FIRE_MID)
    for i, j, k in ((5, -3, 5), (1, -3, 4), (5, 2, 4)):  # coral on the shin
        ellipsoid(leg, (i, j, k), (1.3, 1.3, 1.6), lambda a, b, c: CORAL_LIGHT if c > 4 else CORAL_MID)
    both(parts, "Leg", leg, (3.5, 0, 14))
    torso = {}
    box(torso, -7, 6, -4, 3, 13, 30, shirt)
    for k in range(20, 31):  # open collar
        half = (k - 20) // 4
        box(torso, -half - 1, half, -4, -4, k, k, skin)
    for i in range(-7, 7, 2):
        hang(torso, i, -4, 12, 1 + (i * i) % 3, SHIRT_DARK)
    for s in (-1, 1):  # camera strap
        for n in range(9):
            torso[((1 + n // 2) if s > 0 else (-2 - n // 2), -5, 22 + n)] = LEATHER
    box(torso, -4, 3, -7, -5, 18, 22, HAT_BLACK)
    ring_y(torso, (0, 20), 0, 2, -9, -8, STEEL_MID)
    ring_y(torso, (0, 20), 0, 1.2, -10, -10, WATER_DARK)
    torso[(2, -7, 23)] = RED
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    box(head, -5, 4, -6, 4, 31, 41, skin)
    box(head, -3, 2, -7, -7, 31, 33, MOUTH)
    for i in (-3, 0, 2):
        head[(i, -7, 33)] = BONE
    box(head, -6, 5, -7, 5, 37, 38, HAT_BLACK)  # diving mask
    box(head, -6, 5, -9, -7, 34, 40, FIRE_MID)
    for i in (-5, 1):
        box(head, i, i + 3, -9, -9, 35, 39, WATER_DEEP)
    tube(head, [(-4, -8, 32, .9), (-8, -7, 32, .9), (-8, -2, 36, .9), (-8, -1, 46, .9)], lambda i, j, k: FIRE_MID if k % 6 else FOAM)  # snorkel
    ellipsoid(head, (1, 0, 43), (7, 6.5, 5), lambda i, j, k: JELLY_GLOW, lambda i, j, k: k >= 42)  # jellyfish
    for n in range(18):
        a = n * math.tau / 18
        x, y = 1 + math.cos(a) * 6.6, math.sin(a) * 6.1
        ellipsoid(head, (x, y, 42), (1.4, 1.4, 1.4), lambda i, j, k: OCTO_LIGHT)
        if math.sin(a) > -.3:
            hang(head, round(x), round(y), 41, 8 + (n * 5) % 8, OCTO_MID if n % 2 else OCTO_LIGHT)
    eyes = eye_boxes((-4, -3, 2, 3), -10, -10, 36, 38)
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    arm = {}
    box(arm, 7, 11, -5, 2, 25, 30, shirt)
    box(arm, 8, 11, -16, -5, 25, 28, skin)
    for j, k in ((-8, 28), (-11, 26), (-13, 28)):  # stings
        box(arm, 11, 12, j, j + 1, k - 1, k, CORAL_MID)
    for i in (7, 9, 11):
        box(arm, i, i, -20, -17, 25, 25, skin)
    both(parts, "Arm", arm, (9, 0, 28))
    return parts


# --- Stage 10: Vervallen havenstad ---------------------------------------------------------------
def city_zombie():
    """An office clerk who never got home: torn suit, bowler hat and a briefcase full of papers."""
    skin = lambda i, j, k: CITY_LIGHT if (i * 3 + j * 5 + k * 2) % 7 else CITY_MID
    suit = lambda i, j, k: TWEED_LIGHT if i % 4 == 0 else (TWEED_DARK if (i + j + k) % 13 == 0 else TWEED)
    parts = {}
    leg = {}
    box(leg, 1, 6, -3, 2, 2, 13, suit)
    box(leg, 1, 6, -3, 2, 0, 2, HAT_BLACK)
    box(leg, 1, 6, -6, -4, 0, 1, HAT_BLACK)
    parts["RightLeg"] = ({(-i - 1, j, k): c for (i, j, k), c in leg.items()}, (-3.5, 0, 14))
    torn = dict(leg)
    box(torn, 1, 6, -3, 2, 2, 7, skin)  # a torn trouser leg
    for i in range(1, 7):
        hang(torn, i, -3, 7, (i * 5) % 4, TWEED)
    box(torn, 1, 6, -3, 2, 2, 3, STRIPE)
    parts["LeftLeg"] = (torn, (3.5, 0, 14))
    torso = {}
    box(torso, -7, 6, -4, 3, 13, 30, suit)
    for k in range(18, 31):  # shirt and tie
        half = (k - 16) // 4
        box(torso, -half - 1, half, -4, -4, k, k, LINEN)
        box(torso, -half - 2, -half - 1, -5, -5, k, k, TWEED_DARK)
        box(torso, half, half + 1, -5, -5, k, k, TWEED_DARK)
    for k in range(17, 29):
        box(torso, -1 + (k < 21), 0 + (k < 21), -6, -5, k, k, RED if k % 3 else PARKA_DARK)
    box(torso, -2, 1, -6, -5, 28, 30, RED)
    for k in (14, 16):
        torso[(0, -5, k)] = BRASS
    box(torso, -6, -3, -5, -5, 24, 26, FOAM)  # handkerchief
    for i, j, k in ((4, -4, 20), (5, -4, 20), (4, -4, 21), (5, -4, 19), (3, -4, 18), (-5, 3, 22), (-4, 3, 22), (-4, 3, 21)):  # holes
        torso[(i, j, k)] = CITY_DARK
    for i in range(-7, 7):
        hang(torso, i, 3, 12, 2 + (i * 3) % 4, TWEED)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    box(head, -5, 4, -6, 4, 31, 41, skin)
    box(head, -4, 3, -7, -7, 31, 34, MOUTH)  # gaping mouth
    for i in (-4, -2, 1, 3):
        head[(i, -7, 34)] = BONE
        head[(i - (i > 0), -7, 31)] = BONE
    box(head, -1, 0, -7, -7, 36, 37, CITY_MID)
    for i in (-5, 1):  # round glasses, one lens broken
        for a in range(4):
            for b in range(4):
                edge = a in (0, 3) or b in (0, 3)
                if edge and not (a in (0, 3) and b in (0, 3)):
                    head[(i + a, -8, 36 + b)] = BRASS
        box(head, i + 1, i + 2, -7, -7, 37, 38, CITY_DARK)
    head[(-1, -8, 38)] = head[(0, -8, 38)] = BRASS
    for s in (-1, 1):  # hair at the sides
        box(head, 5 if s > 0 else -6, 5 if s > 0 else -6, -2, 4, 35, 41, RAT_DARK)
    for k, r in ((41, 8.4), (42, 6.4), (43, 6.4), (44, 6.2), (45, 5.8), (46, 5), (47, 3.6)):  # bowler
        disc(head, r, k, k, RED if k == 42 else HAT_BLACK, (0, -1))
    for p in [p for p in head if p[0] > 1 and p[1] < -2 and p[2] > 43 and (p[0] + p[2]) % 4]:  # dented
        head.pop(p)
    ellipsoid(head, (3, -4, 44), (2.4, 2.4, 1.6), lambda i, j, k: RAT_PINK if (i + j) % 2 else RAT_PINK_DARK)  # what is under the hat
    eyes = eye_boxes((-4, -3, 2, 3), -9, -9, 37, 38)
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    left = {}
    box(left, 7, 11, -12, 2, 25, 30, suit)
    box(left, 7, 11, -13, -13, 25, 30, LINEN)
    box(left, 8, 10, -16, -14, 26, 28, skin)
    for i in (7, 9, 11):
        box(left, i, i, -20, -16, 26, 26, skin)
    parts["LeftArm"] = (left, (9, 0, 28))
    right = {}
    for k in range(13, 31):
        box(right, -12, -8, -3, 2, k, k, suit)
    box(right, -12, -8, -3, 2, 12, 12, LINEN)
    box(right, -12, -9, -2, 1, 9, 11, skin)
    box(right, -12, -9, -7, 6, 0, 8, lambda i, j, k: LEATHER if k % 8 and j not in (-7, 6) else WOOD_DARK)  # briefcase
    box(right, -11, -10, -2, 1, 9, 9, BRASS)
    for j, n in ((-6, 3), (-4, 5), (3, 4), (5, 2)):  # papers
        box(right, -11 + (j > 0), -11 + (j > 0), j, j + 1, 9, 8 + n, FOAM)
    box(right, -13, -13, -3, -1, 5, 7, BRASS), box(right, -13, -13, 2, 4, 5, 7, BRASS)
    parts["RightArm"] = (right, (-10, 0, 28))
    return parts


def sewer_rat():
    """A mangy rat with a tin can as armour and green slime in its fur."""
    def fur(i, j, k):
        n = (i * 5 + j * 3 + k * 7) % 13
        if (i // 3 * 5 + j // 3 * 3 + k // 3) % 13 == 0:
            return RAT_PINK_DARK  # bald patches
        return RAT_LIGHT if n < 6 or k < 8 else (RAT_DARK if n < 7 else RAT_MID)

    body = {}
    ellipsoid(body, (0, 5, 12), (6, 8, 7), fur)
    ellipsoid(body, (0, -3, 11), (5.2, 7, 5.4), fur)
    for j in range(0, 12):  # the can around its back
        for i in range(-9, 9):
            for k in range(8, 23):
                d = math.hypot(i + .5, (k + .5 - 12) * .95)
                if 6.6 < d < 7.9:
                    body[(i, j, k)] = TIN if j in (0, 1, 10, 11) else (RED if j in (3, 8) else (FOAM if (math.atan2(k - 12, i) * 5) % 2 < 1 and 4 < j < 7 else CRIMSON))
    for i in range(-5, 6):  # bent lid
        for k in range(0, 10):
            if math.hypot(i, k - 5) < 5.2:
                body[(i, 12 + k // 3, 17 + k)] = TIN if math.hypot(i, k - 5) > 3.4 else STEEL_LIGHT
    for i, j, n in ((-5, -5, 5), (4, -2, 6), (2, -8, 4), (-2, 2, 4)):
        low = min((k for (a, b, k) in body if a == i and b == j), default=8)
        hang(body, i, j, low + 1, n, SLIME_LIGHT if n % 2 else SLIME_MID)
    head = {}
    ellipsoid(head, (0, -12, 14), (4.8, 5, 4.6), fur)
    for n in range(8):  # snout
        half = 3 - n // 3
        box(head, -half, half - 1, -17 - n, -17 - n, 12, 15 - n // 3, RAT_LIGHT if n > 3 else RAT_MID)
        if n < 6:
            box(head, -half + (half > 1), half - 1 - (half > 1), -16 - n, -16 - n, 8, 9, RAT_PINK_DARK)
    box(head, -2, 1, -17, -15, 9, 12, MOUTH)
    box(head, -1, 0, -26, -25, 13, 14, RAT_PINK)
    box(head, -1, 0, -24, -23, 8, 11, PUFFER_LIGHT)  # long yellow teeth
    box(head, -1, 0, -21, -21, 10, 11, PUFFER_LIGHT)
    for s in (-1, 1):
        for i in range(-3, 4):  # ears
            for k in range(0, 7):
                if math.hypot(i, k - 3) < 3.6 and not (s < 0 and i < -1 and k > 3):
                    x = round(5 * s + i)
                    head[(x, -9, 18 + k)] = RAT_MID
                    if math.hypot(i, k - 3) < 2.3:
                        head[(x, -10, 18 + k)] = RAT_PINK
        for n in range(5):  # whiskers
            head[((2 + n) if s > 0 else (-3 - n), -22, 13 + n // 2)] = FOAM
            head[((2 + n) if s > 0 else (-3 - n), -21, 12 - n // 2)] = FOAM
    eyes = {}
    for i in (-4, -3, 2, 3):
        for k in (15, 16):
            eyes[(i, -18, k)] = EYE
            box(head, i, i, -17, -14, k, k, RAT_DARK)
    parts = {"Body": (body, (0, 0, 10)), "Head": (head, (0, -9, 13)), "Eyes": (eyes, (0, -9, 13))}
    fore = {}
    tube(fore, [(4, -6, 9, 2), (5, -7, 5, 1.6), (5, -8, 1.5, 1.4)], fur)
    box(fore, 3, 6, -11, -7, 0, 1, RAT_PINK)
    for i in (3, 5, 6):
        fore[(i, -12, 0)] = BONE
    both(parts, "FrontLeg", fore, (4, -6, 9))
    hind = {}
    ellipsoid(hind, (6, 7, 8), (2.8, 4.4, 4.6), fur)
    tube(hind, [(6, 8, 5, 1.8), (6, 8, 1.5, 1.4)], fur)
    box(hind, 4, 7, 2, 9, 0, 1, RAT_PINK)
    for i in (4, 6, 7):
        hind[(i, 1, 0)] = BONE
    both(parts, "BackLeg", hind, (5, 7, 10))
    tail = {}
    tube(tail, [(0, 12, 8, 1.8), (0, 18, 5, 1.5), (3, 24, 4, 1.2), (6, 29, 7, 1), (4, 33, 11, .8)], lambda i, j, k: RAT_PINK if (j + k) % 3 else RAT_PINK_DARK)
    parts["Tail"] = (tail, (0, 12, 8))
    return parts


def gas_zombie():
    """A bloated zombie with a gas mask, about to burst; the burning valve on its tank is the fuse."""
    skin = lambda i, j, k: GAS_DARK if (i * 5 + j * 3 + k * 7) % 12 == 0 else (GAS_LIGHT if (i + j * 2 + k) % 5 < 2 else GAS_MID)
    body = {}
    ellipsoid(body, (0, 0, 17), (10.5, 9.5, 10), skin)
    for (i, j, k) in list(body):  # a shirt that no longer fits
        if k > 19 + (i * i + j) % 3:
            body[(i, j, k)] = TWEED if (i + j) % 5 else TWEED_DARK
        elif k < 10:
            body[(i, j, k)] = DENIM_DARK if (i + k) % 4 else NAVY
    front = front_of(body)
    for x, z, r in ((-4, 15, 1.8), (3, 13, 2.2), (6, 17, 1.5), (-7, 18, 1.5), (0, 18, 1.2)):  # glowing boils
        j = front[(round(x), z)]
        ellipsoid(body, (x, j, z), (r, 1.4, r), lambda a, b, c: GAS_GLOW)
    ellipsoid(body, (0, -2, 29), (6, 6, 5.6), skin)  # head
    for k, r in ((24, 7), (25, 6.6)):
        disc(body, r, k, k, TWEED_DARK, (0, -1))
    ellipsoid(body, (0, -5, 28), (5.6, 4.4, 5), lambda i, j, k: RUBBER_LIGHT if k > 30 else RUBBER)  # gas mask
    box(body, -7, 6, -3, -2, 29, 30, RUBBER)
    box(body, -1, 0, -6, 4, 33, 35, RUBBER)
    ring_y(body, (0, 26), 0, 2.6, -12, -9, RUBBER_LIGHT)
    ring_y(body, (0, 26), 0, 1.8, -13, -13, STEEL_LIGHT)
    for s in (-1, 1):  # filters
        ring_y(body, (4 * s, 25), 0, 2, -11, -8, STEEL_MID)
        ring_y(body, (4 * s, 25), 0, 1.2, -12, -12, RED)
    eyes = {}
    for s in (-1, 1):  # lenses
        ring_y(body, (3 * s, 30), 0, 2.7, -10, -9, BRASS)
        ring_y(eyes, (3 * s, 30), 0, 1.7, -11, -11, EYE)
    for k in range(10, 31):  # tank on the back
        disc(body, 4.4 if 11 < k < 29 else 3.4, k, k, HELMET_LIGHT if k in (14, 15, 24, 25) else (STEEL_LIGHT if k % 9 else STEEL_MID), (0, 11))
    disc(body, 1.6, 31, 34, BRASS, (0, 11))
    box(body, -4, 3, 10, 11, 33, 34, RED)
    tube(body, [(3, 10, 31, 1), (7, 6, 33, 1), (8, -2, 30, 1), (5, -8, 26, 1)], lambda i, j, k: RUBBER if (j + k) % 3 else RUBBER_LIGHT)  # hose
    for s in (-1, 1):
        for k in range(12, 26):  # straps
            i = 6 if s > 0 else -7
            j = front.get((i, k))
            if j is not None:
                body[(i, j - 1, k)] = LEATHER
    fuse = {}
    tube(fuse, [(0, 11, 36, 2.2), (0, 11, 39, 2), (1, 11, 43, .9)], lambda i, j, k: ORANGE_GLOW)
    parts = {"Body": (body, (0, 0, 8)), "Eyes": (eyes, (0, 0, 8)), "Fuse": (fuse, (0, 11, 35))}
    leg = {}
    box(leg, 2, 6, -2, 2, 2, 8, lambda i, j, k: DENIM_DARK if (i + k) % 4 else NAVY)
    box(leg, 1, 7, -5, 2, 0, 2, RUBBER)
    both(parts, "Leg", leg, (4, 0, 8))
    arm = {}
    tube(arm, [(10, 0, 21, 2.6), (14, -3, 16, 2.4), (14, -8, 14, 2.2)], lambda i, j, k: TWEED if k > 18 else skin(i, j, k))
    box(arm, 12, 16, -13, -9, 12, 16, skin)
    for i in (12, 14, 16):
        box(arm, i, i, -16, -14, 12, 13, skin)
    both(parts, "Arm", arm, (10, 0, 21))
    return parts


ROLES = [
    ("FireJelly", fire_jelly, VOXEL), ("VoltEel", volt_eel, VOXEL), ("LagoonZombie", lagoon_zombie, VOXEL),
    ("CityZombie", city_zombie, VOXEL), ("SewerRat", sewer_rat, VOXEL), ("GasZombie", gas_zombie, VOXEL),
]
