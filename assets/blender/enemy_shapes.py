# The voxel shapes of the eight enemies of block 2 (the Walker is in build_verdronkene.py).
# Every builder returns {part name: (voxels, joint)}; the joint is the point the part turns around,
# in voxels. Parts named in GLOW become Neon in Roblox. Built and exported by build_enemies.py.
import math

import voxel_kit as kit
from voxel_kit import box, ellipsoid, hang, limb, paint, planks, ramp, rng, speckle

globals().update(kit.COLORS)  # WATER_LIGHT, FOAM, ... as names

VOXEL = 0.125
GIANT_VOXEL = 0.375
GLOW = {"Eyes", "Fuse", "Lantern", "Cross", "Drips", "ShieldCracks"}


def front_of(vox):
    """(i, k) -> the front-most j."""
    front = {}
    for (i, j, k) in vox:
        front[(i, k)] = min(j, front.get((i, k), 999))
    return front


def runner():
    """Skinny drowned swimmer, leaning forwards, with a red cap and goggles."""
    skin = ramp([(4, WATER_DARK), (10, ICE_DARK), (18, ICE_MID), (99, ICE_LIGHT)])
    parts = {}
    for name, i0 in (("LeftLeg", 1), ("RightLeg", -4)):
        leg = {}
        box(leg, i0, i0 + 2, -1, 1, 1, 11, skin)
        box(leg, i0, i0 + 2, -1, 2, 8, 11, RED)
        box(leg, i0, i0 + 2, -5, 1, 0, 0, WATER_DARK)  # flippers
        box(leg, i0, i0 + 2, -4, 1, 1, 1, WATER_DARK)
        paint(leg, [(i0, -5, 0), (i0 + 2, -5, 0)], FOAM)
        parts[name] = (leg, (i0 + 1.5, .5, 12))
    torso = {}
    for k in range(12, 23):
        dj = -((k - 12) // 2)
        wide = 4 if k > 17 else 3
        for i in range(-wide, wide):
            for j in range(-1 + dj, 3 + dj):
                torso[(i, j, k)] = RED if k < 15 else skin(i, j, k)
        if k in (16, 18, 20):  # ribs
            for i in (-3, -2, 1, 2):
                torso[(i, -1 + dj, k)] = ICE_DARK
        if k >= 15:  # straps of the swimsuit
            for i in (-3, 2):
                torso[(i, -1 + dj, k)] = torso[(i, 2 + dj, k)] = RED
    parts["Torso"] = (torso, (0, 0, 12))
    head = {}
    box(head, -4, 3, -11, -4, 23, 31, skin)
    box(head, -4, 3, -11, -4, 29, 31, RED)
    box(head, -3, 2, -10, -5, 32, 32, RED)
    box(head, -5, 4, -12, -8, 26, 28, IRON_DARK)  # goggles
    box(head, -5, 4, -7, -4, 27, 27, IRON_DARK)
    box(head, -2, 1, -11, -11, 24, 24, MOUTH)
    paint(head, [(-3, -11, 23), (2, -11, 23), (-2, -11, 25), (0, -11, 25)], WATER_DARK)
    paint(head, [(-4, -11, 31), (3, -6, 31), (0, -5, 32)], FOAM)
    eyes = {}
    for i in (-4, -3, -2, 1, 2, 3):
        for k in (26, 27, 28):
            if k < 28 or i not in (-2, 1):
                del head[(i, -12, k)]
                eyes[(i, -12, k)] = EYE
    parts["Head"] = (head, (0, -6, 23))
    parts["Eyes"] = (eyes, (0, -6, 23))
    for name, i0 in (("LeftArm", 4), ("RightArm", -6)):
        arm = {}
        dj, _ = limb(arm, i0, i0 + 1, -5, -3, 21, 12, skin, slope=.35)
        box(arm, i0 - (i0 < 0), i0 + 1 + (i0 > 0), -6 + dj, -3 + dj, 7, 10, ICE_LIGHT)
        speckle(arm, FOAM, .35, lambda i, j, k: k < 9)
        hang(arm, i0, -4, 15, 5, WEED)
        parts[name] = (arm, (i0 + 1, -3.5, 20.5))
    return parts


def flyer():
    """A ghostly ray: flat body, wide fins and a long tail."""
    back = ramp([(6, BELLY), (8, RAY_MID), (99, RAY_DARK)], .05)
    body = {}
    ellipsoid(body, (0, 0, 8), (6, 9, 4), back)
    for j in range(-5, 7):  # spine
        top = max((k for (a, b, k) in body if a == 0 and b == j), default=None)
        for i in (-1, 0):
            if top is not None:
                body[(i, j, top)] = RAY_LIGHT
                if j % 3 == 0:
                    body[(i, j, top + 1)] = FOAM
    speckle(body, RAY_LIGHT, .08, lambda i, j, k: k > 8)
    paint(body, [(i, j, 4) for i in (-3, -2, 1, 2) for j in (-2, 0, 2)], RAY_MID)  # gills
    head = {}
    ellipsoid(head, (0, -9, 8), (5, 4, 3.4), back)
    box(head, -3, 2, -13, -12, 6, 6, MOUTH)
    for i in (-3, -1, 1):
        head[(i, -13, 7)] = BONE
    for i in (-5, 4):  # horns beside the mouth
        box(head, i, i, -15, -9, 7, 8, RAY_MID)
        head[(i, -16, 6)] = head[(i, -16, 7)] = RAY_LIGHT
    eyes = {}
    for i in (-4, 2):
        box(eyes, i, i + 1, -13, -11, 9, 10, EYE)
    for p in eyes:
        head.pop(p, None)
    parts = {"Body": (body, (0, 0, 8)), "Head": (head, (0, -6, 8)), "Eyes": (eyes, (0, -6, 8))}
    for name, s in (("LeftWing", 1), ("RightWing", -1)):
        wing = {}
        for n in range(4, 17):
            front = -6 + int(round((n - 4) * .55))
            rear = 5 - int(round(max(0, n - 7) * .45)) if n < 15 else 2
            lift = (n - 4) // 5
            i = n if s > 0 else -n - 1
            for j in range(front, rear + 1):
                edge = j == front or n == 16
                wing[(i, j, 7 + lift)] = BELLY
                wing[(i, j, 8 + lift)] = RAY_LIGHT if edge else (RAY_MID if n % 4 == 0 else RAY_DARK)
                if rng.random() < .05 and not edge:
                    wing[(i, j, 8 + lift)] = FOAM
        for n, length in ((8, 4), (12, 3)):  # weed under the fins
            hang(wing, n if s > 0 else -n - 1, 2, 7, length, WEED)
        parts[name] = (wing, (5 * s, 0, 8))
    tail = {}
    for j in range(8, 25):
        drop = (j - 8) // 8
        box(tail, -1, 0, j, j, 8 - drop, (9 if j < 14 else 8) - drop, RAY_MID if j % 4 else RAY_LIGHT)
    box(tail, -1, 0, 24, 26, 4, 8, RAY_DARK)
    tail[(-1, 26, 8)] = tail[(0, 26, 8)] = FOAM
    parts["Tail"] = (tail, (0, 8, 8))
    return parts


def climber():
    """A flat crab: broad shell, two claws and six legs."""
    shell = ramp([(6, BONE), (8, CRAB_DARK), (11, CRAB_MID), (99, CRAB_LIGHT)], .12)
    body = {}
    ellipsoid(body, (0, 0, 8), (9, 7, 5), shell, lambda i, j, k: k >= 4)
    for a, b in [(-5, -2), (4, 1), (-2, 3), (1, -3), (5, -3), (-6, 2)]:  # barnacles on the shell
        top = max(k for (i, j, k) in body if i == a and j == b)
        body[(a, b, top)] = BARNACLE
        body[(a, b, top + 1)] = FOAM if a % 2 else BARNACLE
    hang(body, 8, 3, 9, 4, WEED)
    hang(body, -9, 1, 8, 5, WEED)
    hang(body, 2, 6, 10, 6, WEED)
    for i in (-3, -2, 1, 2):  # eye stalks
        box(body, i, i, -7, -6, 10, 13, CRAB_LIGHT)
    box(body, -3, 2, -7, -6, 6, 7, CRAB_DARK)
    for i in (-2, 1):
        body[(i, -7, 5)] = BONE
    eyes = {}
    for i in (-4, 1):
        box(eyes, i, i + 2, -8, -6, 14, 15, EYE)
    parts = {"Body": (body, (0, 0, 7)), "Eyes": (eyes, (0, 0, 7))}
    for name, s in (("LeftClaw", 1), ("RightClaw", -1)):
        claw = {}

        def put(a, b, j0, j1, k0, k1, c):
            lo, hi = (a, b) if s > 0 else (-b - 1, -a - 1)
            box(claw, lo, hi, j0, j1, k0, k1, c)
        big = 1 if s > 0 else 0  # the left claw is bigger
        put(6, 8, -9, -4, 6, 8, CRAB_MID)
        put(5, 9 + big, -12 - big, -9, 5, 9 + big, CRAB_LIGHT)
        put(8, 9 + big, -16 - big, -13 - big, 6, 8 + big, CRAB_LIGHT)
        put(5, 6, -15 - big, -13 - big, 6, 8, CRAB_MID)
        put(8, 9 + big, -16 - big, -16 - big, 6, 8 + big, FOAM)
        put(5, 6, -15 - big, -15 - big, 6, 8, FOAM)
        parts[name] = (claw, (7 * s, -5, 7))
    for side, s in (("Left", 1), ("Right", -1)):
        for n, j in enumerate((-4, 0, 4)):
            leg = {}
            for a, k0, k1 in ((7, 6, 8), (8, 7, 9), (9, 8, 9), (10, 7, 9), (11, 5, 8), (12, 2, 6), (13, 0, 3)):
                i = a if s > 0 else -a - 1
                box(leg, i, i, j - 2 + n, j - 1 + n, k0, k1, CRAB_DARK if a > 11 else CRAB_MID)
            parts[f"{side}Leg{n + 1}"] = (leg, (7.5 * s, j, 7))
    return parts


def spitter():
    """A fat jellyfish man: glassy bell for a head, swollen throat, tentacle arms."""
    skin = ramp([(5, SLIME_DEEP), (12, SLIME_DARK), (22, SLIME_MID), (99, SLIME_LIGHT)], .14)
    parts = {}
    for name, i0 in (("LeftLeg", 1), ("RightLeg", -6)):
        leg = {}
        box(leg, i0, i0 + 4, -3, 2, 0, 9, skin)
        box(leg, i0, i0 + 4, -5, -4, 0, 1, SLIME_DEEP)
        for i in (i0, i0 + 2, i0 + 4):
            leg[(i, -5, 0)] = SLIME_LIGHT
        parts[name] = (leg, (i0 + 2.5, 0, 9))
    torso = {}
    ellipsoid(torso, (0, 0, 16), (9, 7, 9), skin, lambda i, j, k: 8 <= k <= 23)
    front = front_of(torso)
    for i, k in [(-4, 13), (3, 11), (5, 17), (-6, 18), (0, 15)]:  # warts
        for di in (0, 1):
            for dk in (0, 1):
                if (i + di, k + dk) in front:
                    torso[(i + di, front[(i + di, k + dk)], k + dk)] = SLIME_LIGHT
    parts["Torso"] = (torso, (0, 0, 9))
    throat = {}
    ellipsoid(throat, (0, -5, 22), (5, 4, 4), ramp([(20, SLIME_LIGHT), (23, EYE), (99, SLIME_LIGHT)], .2))
    parts["Throat"] = (throat, (0, -3, 22))
    head = {}
    bell = ramp([(27, SLIME_DARK), (30, SLIME_MID), (36, SLIME_LIGHT), (99, FOAM)], .15)
    ellipsoid(head, (0, 0, 27), (10, 9, 13), bell, lambda i, j, k: k >= 26)
    for i in range(-9, 9, 2):  # fringe
        for j in (-7, 6):
            if (i, j, 26) in head and not (j < 0 and -6 < i < 5):
                hang(head, i, j, 25, 3 + (i % 3), PINK if i % 4 == 1 else SLIME_LIGHT)
    for j in range(-6, 7, 3):
        for i in (-9, 8):
            if (i, j, 26) in head:
                hang(head, i, j, 25, 4 + abs(j) % 4, PINK if j % 2 else SLIME_LIGHT)
    front = front_of(head)
    eyes = {}
    for i in (-6, -5, -4, 3, 4, 5):
        for k in (31, 32, 33):
            if k == 33 and i in (-4, 3):
                continue  # angry slant
            head[(i, front[(i, k)], k)] = SLIME_DEEP
            eyes[(i, front[(i, k)] - 1, k)] = EYE
    for i in range(-3, 3):
        for k in (27, 28, 29):
            j = front[(i, k)]
            head[(i, j, k)] = MOUTH
            if abs(i + .5) > 2 or k == 29:
                head[(i, j - 1, k)] = SLIME_DARK
    for i in (-2, 1):
        head[(i, front[(i, 27)] - 1, 26)] = SLIME_LIGHT
        head[(i, front[(i, 27)], 26)] = SLIME_LIGHT
    parts["Head"] = (head, (0, 0, 26))
    parts["Eyes"] = (eyes, (0, 0, 26))
    for name, i0 in (("LeftArm", 8), ("RightArm", -11)):
        arm = {}
        s = 1 if i0 > 0 else -1
        dj, di = limb(arm, i0, i0 + 2, -2, 0, 21, 14, skin, slope=.35, side=.12 * s)
        for n, i in enumerate((i0 + di, i0 + di + 2)):  # split end
            hang(arm, i, -2 + dj, 7, 4 - n, PINK)
            hang(arm, i, dj, 7, 2 + n, SLIME_LIGHT)
        front = front_of(arm)
        for k in range(9, 20, 3):  # suckers
            if (i0 + 1, k) in front:
                arm[(i0 + 1, front[(i0 + 1, k)], k)] = PINK
        parts[name] = (arm, (i0 + 1.5, -.5, 20.5))
    return parts


def exploder():
    """A round sea mine on short legs."""
    shell = ramp([(9, RUST), (12, IRON_DARK), (99, IRON)], .12)
    body = {}
    ellipsoid(body, (0, 0, 14), (9.5, 9.5, 9.5), shell)
    paint(body, [p for p in body if p[2] == 13], RUST)  # weld seam
    speckle(body, RUST, .04)

    def spike(d):
        axes = sorted(range(3), key=lambda x: -abs(d[x]))
        for n in range(8, 13):
            p = [round(d[x] * n) for x in range(3)]
            p[2] += 14
            for a in (-1, 0):
                for b in (-1, 0):
                    q = list(p)
                    q[axes[1]] += a
                    q[axes[2]] += b
                    body[tuple(q)] = RED if n >= 11 else IRON_DARK
    s = math.sqrt(.5)
    for d in [(1, 0, 0), (-1, 0, 0), (0, 1, 0), (s, 0, s), (-s, 0, s), (0, s, s), (s, s, 0), (-s, s, 0)]:
        spike(d)
    front = front_of(body)
    eyes = {}
    for i in (-5, -4, -3, 2, 3, 4):
        for k in (15, 16, 17):
            if k == 17 and i in (-3, 2):
                continue
            body[(i, front[(i, k)], k)] = IRON_DARK
            eyes[(i, front[(i, k)] - 1, k)] = EYE
    for i in range(-5, 5):  # jagged grin
        for k in (9, 10, 11):
            if (i, k) in front:
                tooth = (k == 11 and i % 2 == 0) or (k == 9 and i % 2 == 1)
                body[(i, front[(i, k)], k)] = BONE if tooth else MOUTH
    box(body, -3, 2, -3, 2, 23, 24, IRON_DARK)
    box(body, -2, 1, -2, 1, 25, 25, BRASS)
    hang(body, 7, -6, 12, 6, WEED)
    hang(body, -8, 4, 11, 5, WEED)
    fuse = {}
    box(fuse, -1, 0, -1, 0, 26, 29, ORANGE_GLOW)
    parts = {"Body": (body, (0, 0, 6)), "Eyes": (eyes, (0, 0, 6)), "Fuse": (fuse, (0, 0, 26))}
    for name, i0 in (("LeftLeg", 1), ("RightLeg", -5)):
        leg = {}
        box(leg, i0, i0 + 3, -2, 1, 1, 6, WATER_DARK)
        box(leg, i0, i0 + 3, -5, 1, 0, 1, LEATHER)
        box(leg, i0, i0 + 3, -2, 1, 2, 2, BRASS)
        parts[name] = (leg, (i0 + 2, 0, 6))
    return parts


def shield_bearer():
    """A broad boatswain with a captain's hat, a seaweed beard and a ship's hatch as shield."""
    parts = {}
    for name, i0 in (("LeftLeg", 1), ("RightLeg", -7)):
        leg = {}
        box(leg, i0, i0 + 5, -3, 3, 0, 13, NAVY)
        box(leg, i0, i0 + 5, -4, 3, 0, 4, LEATHER)
        box(leg, i0, i0 + 5, -5, 3, 0, 1, IRON_DARK)
        box(leg, i0, i0 + 5, -4, 3, 5, 5, STRIPE)
        parts[name] = (leg, (i0 + 3, 0, 14))
    torso = {}
    box(torso, -9, 8, -5, 4, 14, 30, NAVY)
    speckle(torso, WATER_DARK, .06)
    box(torso, -2, 1, -5, -5, 18, 30, STRIPE)
    for k in range(19, 30, 3):
        box(torso, -4, -4, -6, -6, k, k, BRASS)
        box(torso, 3, 3, -6, -6, k, k, BRASS)
    box(torso, -9, 8, -5, 4, 15, 17, LEATHER)
    box(torso, -2, 1, -6, -6, 15, 17, BRASS)
    for i0 in (-10, 6):  # epaulettes
        box(torso, i0, i0 + 3, -4, 3, 31, 31, BRASS)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    box(head, -6, 5, -6, 4, 31, 40, WATER_LIGHT)
    speckle(head, WATER_MID, .08)
    box(head, -6, 5, -7, -6, 31, 33, WEED)  # beard
    for n, i in enumerate(range(-6, 6)):
        hang(head, i, -7, 30, (2, 4, 3, 5, 6, 4, 6, 5, 3, 4, 2, 3)[n], WEED if n % 3 else WEED_LIGHT)
    box(head, -2, 1, -7, -7, 33, 33, MOUTH)
    for i in (-5, -4, -3, -2, 1, 2, 3, 4):
        head[(i, -7, 38)] = WATER_DEEP
    box(head, -7, 6, -8, 5, 40, 41, NAVY)  # hat
    box(head, -5, 4, -6, 4, 42, 43, NAVY)
    box(head, -7, 6, -8, -8, 40, 40, BRASS)
    box(head, -1, 0, -8, -7, 41, 43, BRASS)
    eyes = {}
    for i in (-5, -4, -3, 2, 3, 4):
        box(eyes, i, i, -7, -7, 36, 37, EYE)
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    for name, i0 in (("LeftArm", 9), ("RightArm", -13)):
        arm = {}
        left = i0 > 0
        length, slope = (12, .5) if left else (15, .15)
        dj, _ = limb(arm, i0, i0 + 3, -3, 2, 29, length, NAVY, slope=slope)
        low = 30 - length
        box(arm, i0, i0 + 3, -3 + dj, 2 + dj, low - 1, low, BRASS)
        box(arm, i0 - (not left), i0 + 3 + left, -4 + dj, 2 + dj, low - 5, low - 2, WATER_LIGHT)
        speckle(arm, FOAM, .3, lambda i, j, k: k < low - 1)
        parts[name] = (arm, (i0 + 2, 0, 28))
    shield = {}
    box(shield, -11, 10, -12, -10, 1, 38, planks(4, [WOOD_LIGHT, WOOD_MID]))
    for k in (5, 6, 33, 34):
        box(shield, -11, 10, -13, -13, k, k, IRON)
        for i in (-10, -4, 3, 9):
            shield[(i, -13, k)] = BRASS
    for i, k in [(-11, 1), (10, 1), (-11, 38), (10, 38), (-11, 2), (10, 37)]:  # broken corners
        for j in range(-12, -9):
            shield.pop((i, j, k), None)
    for i in range(-7, 7):  # broken planks at the top: his eyes look over them (the hitbox stays whole)
        for k in range(35 + (i * 3) % 2 - (abs(i + .5) < 5), 39):
            for j in range(-12, -9):
                shield.pop((i, j, k), None)
    for i in range(-5, 5):  # porthole
        for k in range(14, 24):
            d = math.hypot(i + .5, k - 18.5)
            if d < 5.2:
                for j in (-12, -11, -10):
                    shield[(i, j, k)] = WATER_DEEP
                if d >= 3.6:
                    shield[(i, -13, k)] = BRASS
    paint(shield, [(-2, -12, 20), (-1, -12, 20), (-2, -12, 19)], DRIP)
    for i, k in [(7, 11), (8, 11), (8, 10), (-9, 27), (-8, 28), (-9, 28)]:
        shield[(i, -13, k)] = BARNACLE
    hang(shield, -7, -13, 32, 8, WEED)
    hang(shield, 6, -13, 4, 4, WEED)
    parts["Shield"] = (shield, (0, -9, 20))
    cracks = {}
    for points in ([(-10, 14), (-9, 14), (-8, 13), (-7, 13), (-6, 12), (-5, 11), (-5, 10), (-4, 9), (-3, 9), (-6, 11), (-7, 12)],
                   [(5, 30), (5, 29), (6, 28), (6, 27), (7, 26), (8, 26), (8, 25), (9, 24), (7, 27), (4, 30), (3, 31)],
                   [(1, 13), (2, 12), (2, 11), (3, 10), (4, 9), (4, 8), (5, 7)],
                   [(-4, 25), (-5, 26), (-5, 27), (-6, 28), (-6, 29), (-3, 25)]):
        for (i, k) in points:
            if (i, -13, k) not in shield:
                cracks[(i, -13, k)] = RED
    parts["ShieldCracks"] = (cracks, (0, -9, 20))
    return parts


def healer():
    """A tall floating figure in a seaweed robe with a green lantern."""
    robe = ramp([(8, WEED_DARK), (22, WEED), (99, WEED_LIGHT)], .2)
    torso = {}
    for k in range(3, 31):
        half, deep = 5 + (30 - k) // 9, 4 + (30 - k) // 12
        for i in range(-half, half):
            for j in range(-deep, deep):
                if not (i in (-half, half - 1) and j in (-deep, deep - 1)):
                    torso[(i, j, k)] = robe(i, j, k)
    for (i, j) in {(i, j) for (i, j, k) in torso if k == 3}:  # ragged hem
        if i in (-8, -7, 6, 7) or j in (-6, -5, 4, 5):
            hang(torso, i, j, 2, (i * 7 + j * 3) % 4, WEED_DARK)
    speckle(torso, FOAM, .012)
    for i in (-5, 4):  # strands over the shoulders
        hang(torso, i, -5, 28, 9 + i % 4, WEED_DARK)
    box(torso, -7, 6, -6, 5, 14, 15, ROPE)
    parts = {"Torso": (torso, (0, 0, 14))}
    cross = {}
    box(cross, -1, 0, -6, -6, 19, 26, GREEN_GLOW)
    box(cross, -3, 2, -6, -6, 22, 23, GREEN_GLOW)
    box(torso, -4, 3, -5, -5, 18, 27, WEED_DARK)  # plate behind the cross
    parts["Cross"] = (cross, (0, 0, 14))
    head = {}
    box(head, -5, 4, -5, 4, 31, 41, robe)
    box(head, -4, 3, -4, 4, 42, 42, WEED)
    box(head, -3, 2, -1, 4, 43, 43, WEED)
    box(head, -6, 5, -6, 5, 31, 32, WEED_DARK)
    for i in range(-3, 3):  # dark face in the hood
        for k in range(33, 40):
            head.pop((i, -5, k), None)
            head[(i, -4, k)] = MOUTH
    for i in (-4, 3):
        box(head, i, i, -6, -6, 33, 40, WEED_LIGHT)
    box(head, -4, 3, -6, -6, 40, 40, WEED_LIGHT)
    eyes = {}
    for i in (-3, 1):
        box(eyes, i, i + 1, -5, -5, 36, 37, GREEN_GLOW)
    for i, n in ((-5, 9), (4, 11), (-2, 12), (2, 8)):
        hang(head, i, 5, 38, n, WEED_LIGHT)
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    right = {}
    dj, _ = limb(right, -8, -6, -2, 1, 29, 14, robe, slope=.3)
    box(right, -8, -6, -2 + dj, dj, 12, 15, WATER_LIGHT)
    parts["RightArm"] = (right, (-6.5, 0, 28))
    left = {}
    dj, _ = limb(left, 5, 7, -2, 1, 29, 9, robe, slope=.9)
    hand = -2 + dj
    box(left, 5, 7, hand - 2, hand, 20, 22, WATER_LIGHT)
    parts["LeftArm"] = (left, (6.5, 0, 28))
    frame, light = {}, {}
    jc = hand - 1
    box(frame, 6, 6, jc, jc, 17, 19, ROPE)
    box(frame, 4, 8, jc - 2, jc + 2, 16, 16, BRASS)
    box(frame, 5, 7, jc - 1, jc + 1, 17, 17, BRASS)
    box(frame, 4, 8, jc - 2, jc + 2, 9, 9, BRASS)
    for i in (4, 8):
        for j in (jc - 2, jc + 2):
            box(frame, i, i, j, j, 10, 15, BRASS)
    box(light, 5, 7, jc - 1, jc + 1, 10, 15, GREEN_GLOW)
    parts["LanternFrame"] = (frame, (6.5, jc + .5, 20))
    parts["Lantern"] = (light, (6.5, jc + .5, 20))
    return parts


def giant():
    """A hulk of water and wreckage with a ship's anchor (big voxels)."""
    water = ramp([(6, WATER_DEEP), (14, WATER_DARK), (27, WATER_MID), (99, WATER_LIGHT)], .25)
    wood = [WOOD_LIGHT, WOOD_MID]
    parts = {}
    for name, i0 in (("LeftLeg", 1), ("RightLeg", -6)):
        leg = {}
        box(leg, i0, i0 + 4, -3, 2, 0, 13, water)
        box(leg, i0, i0 + 4, -4, 2, 0, 1, WATER_DEEP)
        speckle(leg, FOAM, .35, lambda i, j, k: k == 0)
        side = i0 + 5 if i0 > 0 else i0 - 1
        box(leg, side, side, -2, 1, 3, 10, planks(4, wood, 2))
        box(leg, i0, i0 + 4, -4, -4, 5, 6, ROPE)
        parts[name] = (leg, (i0 + 2.5, 0, 14))
    torso = {}
    box(torso, -7, 6, -5, 4, 14, 33, water)
    box(torso, -8, 7, -6, 5, 25, 31, water)
    for k0, i0, i1 in ((16, -8, 3), (20, -4, 7), (24, -8, 5)):  # wreck planks over the chest
        box(torso, i0, i1, -7, -7, k0, k0 + 1, WOOD_MID if k0 == 20 else WOOD_LIGHT)
        torso[(i0 + 1, -8, k0)] = torso[(i1 - 1, -8, k0 + 1)] = IRON_DARK
        box(torso, i0, i1, -6, -6, k0, k0 + 1, WOOD_DARK)
    box(torso, -8, 7, 5, 6, 18, 30, planks(4, wood))  # piece of deck on the back
    box(torso, 2, 3, 7, 8, 24, 38, WOOD_DARK)  # broken mast
    box(torso, 1, 4, 7, 8, 34, 34, ROPE)
    speckle(torso, FOAM, .25, lambda i, j, k: k == 33 and abs(i) > 3)
    for i, j in [(-7, -5), (-6, -5), (-7, -4), (6, 2), (6, 3), (5, 2)]:
        torso[(i, j, 34)] = BARNACLE
    for i, n in ((-5, 5), (4, 7), (0, 3), (6, 4)):
        hang(torso, i, -7, 15, n, WEED)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    box(head, -5, 4, -7, 2, 34, 43, water)
    box(head, -5, 4, -8, -8, 40, 41, WATER_DARK)  # brow
    for i in range(-4, 4):
        for k in (35, 36, 37):
            tooth = (k == 37 and i % 2 == 0) or (k == 35 and i % 3 == 1)
            head[(i, -7, k)] = BONE if tooth else MOUTH
    box(head, -5, 4, -7, 2, 43, 43, WOOD_DARK)
    box(head, -6, 5, -8, 3, 42, 42, WOOD_MID)  # a broken barrel as a crown
    for i in range(-6, 6):
        for j in (-8, 3):
            box(head, i, i, j, j, 43, 43 + (i * 5 + j) % 3, WOOD_LIGHT if i % 2 else WOOD_MID)
    for j in range(-7, 3):
        for i in (-6, 5):
            box(head, i, i, j, j, 43, 43 + (j * 5 + i) % 3, WOOD_LIGHT if j % 2 else WOOD_MID)
    box(head, -6, 5, -9, -9, 42, 42, IRON)
    hang(head, -6, -2, 41, 7, WEED)
    hang(head, 5, 0, 41, 9, WEED)
    eyes = {}
    for i in (-4, 1):
        box(eyes, i, i + 2, -8, -8, 38, 39, EYE)
    parts["Head"] = (head, (0, -2, 34))
    parts["Eyes"] = (eyes, (0, -2, 34))
    for name, i0 in (("LeftArm", 8), ("RightArm", -12)):
        arm = {}
        right = i0 < 0
        box(arm, i0, i0 + 3, -4, 2, 27, 33, water)
        dj, _ = limb(arm, i0, i0 + 3, -3, 1, 27, 14, water, slope=.3)
        out0, out1 = i0 - right, i0 + 3 + (not right)  # one voxel wider on the outside
        box(arm, out0, out1, -5 + dj, 2 + dj, 8, 14, water)
        speckle(arm, FOAM, .3, lambda i, j, k: k < 11)
        box(arm, out0, out1, -5, 3, 31, 33, planks(3, wood, 1))
        box(arm, i0, i0 + 3, -3 + dj, -3 + dj, 19, 20, ROPE)
        hang(arm, i0 + 1, -5, 30, 8, WEED)
        if right:  # the anchor sticks forwards from the right fist
            ci, cj = i0 + 1, -2 + dj
            box(arm, ci, ci + 1, cj - 13, cj + 6, 10, 11, IRON)  # shaft
            box(arm, ci - 3, ci + 4, cj + 5, cj + 6, 10, 11, WOOD_DARK)  # stock
            box(arm, ci - 5, ci + 6, cj - 14, cj - 13, 10, 11, IRON)  # arms
            for a in (ci - 6, ci + 6):
                box(arm, a, a + 1, cj - 13, cj - 9, 10, 11, RUST)
            speckle(arm, RUST, .25, lambda i, j, k: j < cj - 4 and k in (10, 11))
        parts[name] = (arm, (i0 + 2, 0, 31))
    return parts


ROLES = [
    ("Runner", runner, VOXEL), ("Flyer", flyer, VOXEL), ("Climber", climber, VOXEL), ("Spitter", spitter, VOXEL),
    ("Exploder", exploder, VOXEL), ("ShieldBearer", shield_bearer, VOXEL), ("Healer", healer, VOXEL),
    ("Giant", giant, GIANT_VOXEL),
]
