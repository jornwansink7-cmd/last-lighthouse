# The other five enemies of Neon, Volcano and Moon: runner, climber, exploder, shield bearer, healer.
# The game needs these part names: Fuse (exploder), Shield and ShieldCracks (shield bearer), Eyes.
# Climbers have six legs (LeftLeg1..3, RightLeg1..3), four-legged runners Left/RightFrontLeg and
# Left/RightBackLeg.
import math

import voxel_kit as kit
from theme_shapes_a import both, eye_boxes, rock
from voxel_kit import box, cracks, ellipsoid, front_of, hang, limb, mirror, ramp, rng, speckle

globals().update(kit.COLORS)

VOXEL = 0.125


def disc(vox, radius, k0, k1, fn, center=(0, 0)):
    """An upright cylinder."""
    if not callable(fn):
        fn = kit.solid(fn)
    reach = math.ceil(radius) + 1
    for i in range(-reach, reach):
        for j in range(-reach, reach):
            if math.hypot(i + .5, j + .5) <= radius:
                for k in range(k0, k1 + 1):
                    vox[(i + center[0], j + center[1], k)] = fn(i, j, k)


def six_legs(parts, shape, rows, joint_i, joint_k, fn):
    """Six legs; shape = [(i, k0, k1), ...] from the body outwards, rows = the j of each pair."""
    for n, j in enumerate(rows):
        leg = {}
        for i, k0, k1 in shape:
            box(leg, i, i, j - 1, j, k0, k1, fn)
        parts[f"LeftLeg{n + 1}"] = (leg, (joint_i, j, joint_k))
        parts[f"RightLeg{n + 1}"] = (mirror(leg), (-joint_i, j, joint_k))


def shield_cracks(shield, paths):
    """Red cracks one voxel in front of the shield; every path is a list of (i, k)."""
    front, vox = front_of(shield), {}
    for path in paths:
        for (i0, k0), (i1, k1) in zip(path, path[1:]):
            steps = max(abs(i1 - i0), abs(k1 - k0), 1)
            for n in range(steps + 1):
                p = (round(i0 + (i1 - i0) * n / steps), round(k0 + (k1 - k0) * n / steps))
                if p in front:
                    vox[(p[0], front[p] - 1, p[1])] = RED
    return vox


CRACKS = [[(-9, 15), (-5, 11), (-3, 6)], [(-6, 12), (-8, 8)], [(5, 33), (6, 28), (9, 23)], [(6, 28), (2, 25)],
          [(1, 14), (4, 9), (6, 6)], [(-4, 24), (-7, 30), (-5, 34)]]


def green_cross(torso, j, k):
    """The healer's sign on a plate at depth j, centred at height k."""
    cross = {}
    box(cross, -1, 0, j, j, k - 3, k + 4, GREEN_GLOW)
    box(cross, -3, 2, j, j, k, k + 1, GREEN_GLOW)
    return cross


def angry_eyes(vox, columns, k0, k1, back):
    """Glowing eyes on a round body, with a dark rim and an angry slant. columns = the right eye."""
    front, eyes = front_of(vox), {}
    inner = min(columns)
    for i in [*columns, *(-c - 1 for c in columns)]:
        for k in range(k0, k1 + 1):
            if k == k1 and i in (inner, -inner - 1):
                continue
            vox[(i, front[(i, k)], k)] = back
            eyes[(i, front[(i, k)] - 1, k)] = EYE
    return eyes


# --- Neon ----------------------------------------------------------------------------------------
def robo_dog():
    """A steel guard dog with a glowing spine."""
    body = {}
    box(body, -4, 3, -9, -1, 10, 17, STEEL_MID)  # chest
    box(body, -3, 2, 0, 8, 11, 16, STEEL_DARK)
    box(body, -4, 3, 5, 9, 10, 16, STEEL_MID)  # hips
    box(body, -1, 0, -8, 8, 17, 18, NEON_PINK)
    for j in (-6, -3):
        box(body, -5, 4, j, j, 11, 15, STEEL_LIGHT)
    for j in (1, 3):
        box(body, -4, 3, j, j, 12, 14, STEEL_DEEP)
    box(body, -2, 1, -12, -9, 14, 18, STEEL_DEEP)  # neck
    head = {}
    box(head, -4, 3, -17, -10, 17, 23, STEEL_LIGHT)
    box(head, -3, 2, -22, -18, 18, 20, STEEL_MID)  # snout
    box(head, -3, 2, -22, -22, 20, 20, STEEL_DEEP)
    box(head, -3, 2, -21, -15, 15, 16, STEEL_DARK)  # jaw
    for i in (-3, -1, 0, 2):
        head[(i, -21, 17)] = head[(i, -19, 17)] = BONE
    for i in (-4, 3):
        box(head, i, i, -12, -11, 24, 28, STEEL_DARK)
        head[(i, -12, 28)] = head[(i, -11, 28)] = NEON_PINK
    box(head, -4, 3, -18, -18, 21, 22, STEEL_DEEP)
    eyes = eye_boxes((-4, -3, 2, 3), -19, -19, 21, 22)
    parts = {"Body": (body, (0, 0, 13)), "Head": (head, (0, -10, 17)), "Eyes": (eyes, (0, -10, 17))}
    for name, j in (("FrontLeg", -6), ("BackLeg", 7)):
        leg = {}
        back = j > 0
        box(leg, 3, 5, j - 2, j + 1, 8, 13, STEEL_LIGHT)
        box(leg, 3, 5, j - 1 + back, j + 1 + back, 4, 7, STEEL_DARK)
        box(leg, 3, 5, j - 2, j, 1, 4, STEEL_MID)
        box(leg, 3, 5, j - 4, j, 0, 0, STEEL_DEEP)
        box(leg, 6, 6, j - 1, j, 9, 11, NEON_CYAN)
        both(parts, name, leg, (4, j, 12))
    tail = {}
    for n in range(8):
        box(tail, -1, 0, 10 + n // 2, 10 + n // 2, 15 + n, 15 + n, STEEL_DARK)
    box(tail, -1, 0, 13, 14, 23, 24, NEON_PINK)
    parts["Tail"] = (tail, (0, 9, 15))
    return parts


def magnet_spider():
    """A spider that carries a huge horseshoe magnet: that is how it sticks to the tower."""
    body = {}
    ellipsoid(body, (0, 1, 8), (7, 8, 4), ramp([(7, STEEL_DEEP), (10, STEEL_DARK), (99, STEEL_MID)], .05))
    box(body, -4, 3, -10, -5, 6, 11, STEEL_MID)
    box(body, -5, 4, -9, -6, 8, 9, STEEL_LIGHT)
    for k, half in ((12, 5), (13, 6), (14, 7)):
        box(body, -half, half - 1, 1, 4, k, k, RED)
    for i0 in (-7, 4):
        box(body, i0, i0 + 2, 1, 4, 14, 20, RED)
        box(body, i0, i0 + 2, 1, 4, 21, 23, SUIT_LIGHT)
    for n, i in enumerate(range(-4, 4)):  # a spark jumps between the poles
        box(body, i, i, 2, 3, 21 + (n * 2) % 3, 21 + (n * 2) % 3, NEON_CYAN)
    for i in (-3, 2):  # fangs
        box(body, i, i, -11, -10, 3, 6, STEEL_LIGHT)
    eyes = {}
    for i in (-4, 2):
        box(eyes, i, i + 1, -11, -11, 9, 10, EYE)
    for i in (-2, 1):
        eyes[(i, -11, 11)] = EYE
        body[(i, -10, 11)] = STEEL_DEEP
    parts = {"Body": (body, (0, 0, 7)), "Eyes": (eyes, (0, 0, 7))}
    shape = [(6, 7, 9), (7, 8, 11), (8, 10, 13), (9, 11, 13), (10, 9, 13), (11, 5, 10), (12, 2, 6), (13, 0, 3)]
    six_legs(parts, shape, (-4, 1, 6), 6.5, 8, lambda i, j, k: NEON_PINK if i == 9 else (STEEL_LIGHT if i < 9 else STEEL_DARK))
    return parts


def broken_battery():
    """A leaking battery on two legs; the pole on top is the fuse."""
    body = {}
    disc(body, 8, 6, 14, STEEL_DEEP)
    disc(body, 8, 15, 27, BRASS)
    disc(body, 8.5, 14, 15, STEEL_LIGHT)
    disc(body, 8.5, 27, 28, STEEL_LIGHT)
    disc(body, 8.5, 5, 6, STEEL_MID)
    disc(body, 4, 29, 30, STEEL_MID)
    front = front_of(body)
    for i, k in [(6, 25), (5, 24), (6, 23), (5, 22), (6, 21), (4, 24), (5, 20), (6, 19)]:  # leak
        if (i, k) in front:
            body[(i, front[(i, k)], k)] = NEON_CYAN
    cracks(body, NEON_CYAN, 6, 11, lambda i, j, k: j > -3 and 8 < k < 26)
    eyes = angry_eyes(body, (2, 3, 4), 19, 21, STEEL_DEEP)
    for i in range(-5, 5):  # grin
        for k in (10, 11, 12):
            j = front[(i, k)]
            tooth = (k == 12 and i % 2 == 0) or (k == 10 and i % 2)
            body[(i, j, k)] = BONE if tooth else MOUTH
    back = {}
    for (i, j, k) in body:
        back[(i, k)] = max(j, back.get((i, k), -99))
    for i, k in [(a, 21) for a in range(-3, 3)] + [(b, c) for b in (-1, 0) for c in range(19, 24)]:  # plus sign
        body[(i, back[(i, k)] + 1, k)] = STEEL_DEEP
    fuse = {}
    disc(fuse, 2, 31, 34, ORANGE_GLOW)
    parts = {"Body": (body, (0, 0, 6)), "Eyes": (eyes, (0, 0, 6)), "Fuse": (fuse, (0, 0, 31))}
    leg = {}
    box(leg, 2, 4, -1, 1, 1, 5, STEEL_MID)
    box(leg, 1, 5, -4, 2, 0, 1, NEON_SHIRT)
    both(parts, "Leg", leg, (3, 0, 5))
    arm = {}
    limb(arm, 9, 10, -1, 0, 18, 8, STEEL_DARK, side=.25)
    box(arm, 10, 13, -2, 1, 8, 11, NEON_SHIRT)
    both(parts, "Arm", arm, (9, 0, 18))
    return parts


def police_robot():
    """Riot robot with a siren on its head, a baton and a lit-up shield."""
    parts = {}
    leg = {}
    box(leg, 2, 6, -2, 2, 3, 13, STEEL_DARK)
    box(leg, 1, 7, -5, 3, 0, 3, STEEL_DEEP)
    box(leg, 1, 7, -4, 3, 7, 10, POLICE)
    both(parts, "Leg", leg, (4, 0, 14))
    torso = {}
    box(torso, -7, 6, -4, 3, 14, 17, STEEL_DEEP)
    box(torso, -9, 8, -5, 4, 18, 30, POLICE)
    box(torso, -9, 8, -5, 4, 22, 23, SUIT_LIGHT)
    box(torso, -6, 5, 5, 7, 18, 29, STEEL_DARK)
    for k in (20, 23, 26):
        box(torso, -4, 3, 8, 8, k, k, NEON_CYAN)
    for i0 in (-11, 6):
        box(torso, i0, i0 + 4, -4, 3, 29, 31, STEEL_LIGHT)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    box(head, -5, 4, -5, 4, 31, 40, STEEL_MID)
    box(head, -6, 5, -6, 5, 38, 40, POLICE)  # cap
    box(head, -6, 5, -8, -6, 38, 38, STEEL_DEEP)
    box(head, -5, 4, -6, -6, 34, 37, STEEL_DEEP)
    box(head, -2, 1, -6, -6, 31, 32, STEEL_LIGHT)
    box(head, -5, 4, -1, 2, 41, 41, STEEL_DEEP)
    box(head, -5, -1, -1, 2, 42, 44, NEON_PINK)  # siren
    box(head, 0, 4, -1, 2, 42, 44, NEON_CYAN)
    eyes = {}
    box(eyes, -4, 3, -7, -7, 35, 36, EYE)
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    left = {}
    dj, _ = limb(left, 9, 12, -3, 2, 29, 12, STEEL_DARK, slope=.5)
    box(left, 9, 12, -4 + dj, 1 + dj, 14, 18, POLICE)
    parts["LeftArm"] = (left, (11, 0, 28))
    right = {}
    box(right, -13, -10, -3, 2, 22, 29, STEEL_DARK)
    box(right, -13, -10, -5, 1, 14, 21, POLICE)
    box(right, -12, -11, -5, -4, 12, 13, STEEL_DEEP)
    box(right, -12, -11, -17, -2, 15, 16, STEEL_DEEP)  # baton
    box(right, -12, -11, -22, -18, 15, 16, NEON_CYAN)
    parts["RightArm"] = (right, (-11, 0, 28))
    shield = {}
    box(shield, -11, 10, -12, -10, 2, 37, STEEL_DARK)
    box(shield, -9, 8, -13, -13, 4, 35, STEEL_MID)
    box(shield, -9, 8, -13, -13, 17, 23, POLICE)
    for i0 in (-8, -3, 2):  # chevrons
        for n in range(4):
            box(shield, i0 + n, i0 + n + 1, -13, -13, 17 + n, 17 + n, SUIT_LIGHT)
            box(shield, i0 + n, i0 + n + 1, -13, -13, 23 - n, 23 - n, SUIT_LIGHT)
    for i in range(-7, 7):  # slit to look through (the hitbox stays whole)
        for k in range(32, 36):
            for j in range(-13, -9):
                shield.pop((i, j, k), None)
    for i in (-11, 10):
        box(shield, i, i, -13, -13, 4, 35, NEON_CYAN)
    for k in (2, 37):
        box(shield, -9, 8, -13, -13, k, k, NEON_CYAN)
    parts["Shield"] = (shield, (0, -9, 20))
    parts["ShieldCracks"] = (shield_cracks(shield, CRACKS), (0, -9, 20))
    return parts


def repair_robot():
    """A hovering repair robot: round head, wrench and welding torch."""
    torso = {}
    for k in range(6, 30):
        r = 3 + (k - 6) * .28 if k < 22 else 7.5
        disc(torso, r, k, k, STEEL_DARK if k < 12 else (VISOR if k < 26 else STEEL_LIGHT))
    disc(torso, 8, 25, 26, STEEL_DEEP)
    disc(torso, 8, 13, 14, STEEL_DEEP, (0, 0))
    disc(torso, 2.5, 2, 5, NEON_CYAN)  # hover flame
    box(torso, -4, 3, -8, -5, 15, 24, STEEL_DEEP)
    box(torso, -4, 3, 5, 9, 15, 25, STEEL_MID)  # toolbox on its back
    box(torso, -4, 3, 10, 10, 20, 21, RED)
    parts = {"Torso": (torso, (0, 0, 14)), "Cross": (green_cross(torso, -9, 19), (0, 0, 14))}
    head = {}
    disc(head, 2, 30, 31, STEEL_DEEP)
    ellipsoid(head, (0, 0, 37), (7, 7, 6), ramp([(35, STEEL_MID), (99, STEEL_LIGHT)], 0))
    box(head, -5, 4, -8, -5, 35, 39, STEEL_DEEP)
    box(head, -1, 0, -1, 0, 43, 46, STEEL_DARK)
    box(head, -2, 1, -2, 1, 47, 49, NEON_PINK)
    for i in (-8, 7):
        box(head, i, i, -2, 1, 35, 39, VISOR)
    eyes = {}
    for i in (-4, 1):
        box(eyes, i, i + 2, -9, -9, 36, 38, GREEN_GLOW)
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    left = {}  # wrench
    box(left, 8, 10, -2, 1, 23, 27, STEEL_LIGHT)
    dj, _ = limb(left, 8, 9, -2, -1, 22, 9, STEEL_DARK, slope=.7)
    j = -2 + dj
    box(left, 7, 10, j - 1, j + 1, 12, 14, VISOR)
    box(left, 8, 9, j, j, 4, 20, STEEL_LIGHT)
    for k0 in (19, 2):
        box(left, 6, 11, j, j, k0, k0 + 2, STEEL_LIGHT)
    for k in (21, 22, 23):
        for i in (6, 7, 10, 11):
            left[(i, j, k)] = STEEL_LIGHT
    parts["LeftArm"] = (left, (8.5, 0, 25))
    right = {}  # torch
    box(right, -11, -9, -2, 1, 23, 27, STEEL_LIGHT)
    dj, _ = limb(right, -10, -9, -2, -1, 22, 7, STEEL_DARK, slope=.5)
    box(right, -11, -8, -8 + dj, dj, 14, 16, VISOR)
    box(right, -10, -9, -12 + dj, -9 + dj, 15, 15, STEEL_DEEP)
    box(right, -10, -9, -16 + dj, -13 + dj, 14, 15, NEON_CYAN)
    parts["RightArm"] = (right, (-9.5, 0, 25))
    return parts


# --- Volcano -------------------------------------------------------------------------------------
def fire_lizard():
    """A low, fast lizard with flames down its back."""
    skin = ramp([(7, ORANGE), (10, RED), (99, EMBER)], .15)
    body = {}
    ellipsoid(body, (0, 0, 9), (5, 11, 4), skin)
    for n, j in enumerate(range(-8, 9, 3)):
        h = (2, 4, 5, 5, 4, 2)[n]
        top = max(k for (i, b, k) in body if b == j and i == 0)
        box(body, -1, 0, j, j + 1, top + 1, top + h, LAVA_GLOW)
        box(body, -1, 0, j + 2, j + 2, top + 1, top + max(1, h - 2), LAVA_GLOW)
    speckle(body, EMBER_CLOTH, .1, lambda i, j, k: k > 9)
    head = {}
    box(head, -4, 3, -19, -10, 10, 14, skin)
    box(head, -3, 2, -24, -20, 10, 12, skin)
    box(head, -3, 2, -23, -11, 7, 8, ORANGE)  # open jaw
    box(head, -2, 1, -21, -12, 9, 9, MOUTH)
    for j in (-23, -21, -19):
        head[(-3, j, 9)] = head[(2, j, 9)] = BONE
    head[(-2, -24, 12)] = head[(1, -24, 12)] = EMBER_CLOTH
    for i in (-4, 3):  # horns
        box(head, i, i, -12, -9, 15, 16, EMBER_CLOTH)
        box(head, i, i, -9, -7, 16, 18, EMBER_CLOTH)
    eyes = {}
    for i in (-5, 3):
        box(eyes, i, i + 1, -18, -16, 13, 15, EYE)
    for p in eyes:
        head.pop(p, None)
    parts = {"Body": (body, (0, 0, 9)), "Head": (head, (0, -10, 10)), "Eyes": (eyes, (0, -10, 10))}
    for name, j in (("FrontLeg", -6), ("BackLeg", 6)):
        leg = {}
        box(leg, 4, 7, j - 1, j + 1, 7, 10, EMBER)
        box(leg, 7, 9, j - 1, j + 1, 2, 8, RED)
        box(leg, 6, 10, j - 4, j + 1, 0, 1, ORANGE)
        for i in (6, 8, 10):
            leg[(i, j - 5, 0)] = EMBER_CLOTH
        both(parts, name, leg, (5, j, 9))
    tail = {}
    for j in range(9, 28):
        w = max(1, 4 - (j - 9) // 5)
        k = 8 - (j - 9) // 6 + max(0, j - 22)
        box(tail, -w, w - 1, j, j, k - min(2, w - 1), k + min(1, w - 1), skin if j < 24 else LAVA_GLOW)
    box(tail, -2, 1, 26, 27, 8, 12, LAVA_GLOW)
    parts["Tail"] = (tail, (0, 9, 8))
    return parts


def lava_centipede():
    """Rock plates with lava between them, crawling on many legs."""
    parts = {}

    def plate(j0, j1, half, top):
        vox = {}
        box(vox, -half, half - 1, j0, j1, 4, top, rock(.1))
        box(vox, -half + 1, half - 2, j0, j1, top + 1, top + 1, ROCK_LIGHT)
        box(vox, -1, 0, j0 + 1, j1 - 1, top + 2, top + 3, ROCK_DARK)  # spike
        for i in (-half, half - 1):
            box(vox, i, i, j0, j1, 6, 6, LAVA_GLOW)
        box(vox, -half + 2, half - 3, j1 + 1, j1 + 1, 5, top - 1, LAVA_GLOW)  # joint to the next plate
        for j in (j0 + 1, j1 - 1):  # small legs between the six big ones
            for s in (-1, 1):
                i = half if s > 0 else -half - 1
                box(vox, i, i, j, j, 2, 5, ROCK_DARK)
        return vox

    body = plate(-7, -2, 7, 10)
    box(body, -5, 4, -14, -8, 4, 10, rock(.1))  # head
    box(body, -6, 5, -13, -9, 9, 11, ROCK_LIGHT)
    for s in (-1, 1):  # jaws
        for a, j in ((4, -15), (5, -16), (5, -17), (4, -18), (3, -19)):
            i = a if s > 0 else -a - 1
            box(body, i, i, j, j + 1, 4, 6, EMBER)
        for n in range(6):  # feelers
            i = 3 + n // 3 if s > 0 else -4 - n // 3
            body[(i, -13 - n // 2, 12 + n)] = ROCK_DARK
    box(body, -3, 2, -15, -15, 5, 6, LAVA_GLOW)
    eyes = {}
    for i in (-5, 2):
        box(eyes, i, i + 2, -15, -15, 8, 9, EYE)
    parts["Body"] = (body, (0, -2, 7))
    parts["Eyes"] = (eyes, (0, -2, 7))
    parts["Segment1"] = (plate(0, 5, 6, 9), (0, -1, 7))
    parts["Segment2"] = (plate(7, 12, 5, 8), (0, 6, 7))
    end = plate(14, 17, 4, 7)
    for s in (-1, 1):
        for n in range(5):
            i = 2 + n // 2 if s > 0 else -3 - n // 2
            end[(i, 18 + n, 6)] = ROCK_DARK if n < 3 else LAVA_GLOW
    parts["Segment3"] = (end, (0, 13, 7))
    for n, (j, half) in enumerate(((-4, 7), (3, 6), (10, 5))):
        leg = {}
        for a, k0, k1 in ((0, 5, 7), (1, 6, 9), (2, 7, 9), (3, 4, 9), (4, 1, 6), (5, 0, 2)):
            box(leg, half + a, half + a, j - 1, j, k0, k1, EMBER if a < 4 else ROCK_DARK)
        parts[f"LeftLeg{n + 1}"] = (leg, (half, j, 6))
        parts[f"RightLeg{n + 1}"] = (mirror(leg), (-half, j, 6))
    return parts


def lava_bomb():
    """A molten boulder that is about to burst; the flame on top is the fuse."""
    body = {}
    ellipsoid(body, (0, 0, 14), (9.5, 9.5, 9), rock())
    for a, b, k, r in ((-6, 3, 20, 3), (6, 4, 18, 3.4), (7, -3, 9, 3), (-7, -2, 8, 3), (2, 7, 10, 3.6)):  # lumps
        ellipsoid(body, (a, b, k), (r, r, r), rock())
    cracks(body, LAVA_GLOW, 20, 12, lambda i, j, k: k > 6 and j > -4)
    front = front_of(body)
    for i in range(-5, 5):
        for k in range(8, 13):
            if abs(i + .5) / 5.2 + abs(k - 10) / 3.4 < 1.15 and (i, k) in front:
                body[(i, front[(i, k)], k)] = ROCK_DARK if (i + k) % 3 == 0 and k in (8, 12) else LAVA_GLOW
    eyes = angry_eyes(body, (2, 3, 4), 15, 17, ROCK_DARK)
    for i in range(1, 6):
        for s in (i, -i - 1):
            k = 18 + (i > 2) + (i > 4)
            if (s, k) in front:
                body[(s, front[(s, k)] - 1, k)] = ROCK_DARK
    disc(body, 4, 22, 24, ROCK_DARK)
    fuse = {}
    for i, j, h in ((-2, -1, 3), (-1, -1, 6), (0, -1, 5), (1, -1, 3), (-2, 0, 4), (-1, 0, 7), (0, 0, 8), (1, 0, 4), (-1, 1, 4), (0, 1, 3), (-1, -2, 3), (0, -2, 4)):
        box(fuse, i, i, j, j, 25, 24 + h, ORANGE_GLOW)
    parts = {"Body": (body, (0, 0, 6)), "Eyes": (eyes, (0, 0, 6)), "Fuse": (fuse, (0, 0, 25))}
    leg = {}
    box(leg, 1, 5, -2, 2, 2, 6, ROCK_MID)
    box(leg, 1, 6, -5, 2, 0, 2, ROCK_DARK)
    both(parts, "Leg", leg, (3, 0, 6))
    return parts


def obsidian_knight():
    """A knight of black volcanic glass with a lava sword and a jagged shield."""
    glass = ramp([(10, OBSIDIAN_DARK), (28, OBSIDIAN_MID), (99, OBSIDIAN_LIGHT)], .3)
    parts = {}
    leg = {}
    box(leg, 1, 6, -3, 2, 0, 13, glass)
    box(leg, 1, 6, -6, 2, 0, 2, OBSIDIAN_DARK)
    box(leg, 2, 5, -5, -4, 6, 10, OBSIDIAN_LIGHT)
    box(leg, 3, 4, -6, -5, 9, 12, OBSIDIAN_LIGHT)
    both(parts, "Leg", leg, (3.5, 0, 14))
    torso = {}
    box(torso, -8, 7, -4, 3, 14, 30, glass)
    box(torso, -6, 5, -5, -5, 18, 29, OBSIDIAN_LIGHT)
    box(torso, -8, 7, -5, 4, 14, 16, OBSIDIAN_DARK)
    cracks(torso, LAVA_GLOW, 7, 9)
    for s in (-1, 1):  # spiked shoulders
        for a, h in ((7, 1), (8, 3), (9, 5), (10, 3)):
            i = a if s > 0 else -a - 1
            box(torso, i, i, -3, 2, 29, 29 + h, OBSIDIAN_LIGHT if a % 2 else OBSIDIAN_MID)
    for i in range(-7, 7):  # torn cape
        hang(torso, i, 4, 30, 18 + (i * 5) % 6, EMBER if i % 3 else EMBER_CLOTH)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    box(head, -5, 4, -5, 4, 31, 41, glass)
    box(head, -5, 4, -6, -6, 31, 34, OBSIDIAN_LIGHT)
    box(head, -5, 4, -6, -6, 38, 41, OBSIDIAN_LIGHT)
    box(head, -5, 4, -6, -6, 35, 37, OBSIDIAN_DARK)
    box(head, -1, 0, -7, -7, 31, 41, OBSIDIAN_MID)
    for k in (32, 34):
        head[(-3, -7, k)] = head[(2, -7, k)] = LAVA_GLOW
    for s in (-1, 1):  # horns
        for a, k in ((5, 39), (6, 39), (7, 40), (8, 41), (8, 42), (8, 43), (7, 44), (7, 45)):
            i = a if s > 0 else -a - 1
            box(head, i, i, -2, 0, k, k + 1, OBSIDIAN_DARK)
    for j in range(-5, 5):  # plume
        box(head, -1, 0, j, j, 42, 43 + (j * 3) % 3 + (j > 0), LAVA_GLOW)
    eyes = eye_boxes((-4, -3, -2, 1, 2, 3), -7, -7, 35, 36)
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    left = {}
    dj, _ = limb(left, 9, 12, -3, 2, 28, 11, glass, slope=.5)
    box(left, 9, 12, -4 + dj, 1 + dj, 14, 18, OBSIDIAN_DARK)
    parts["LeftArm"] = (left, (10.5, 0, 28))
    right = {}
    box(right, -13, -10, -3, 2, 22, 28, glass)
    box(right, -13, -10, -4, 1, 13, 21, OBSIDIAN_DARK)
    box(right, -12, -11, -7, 0, 14, 15, EMBER_CLOTH)  # grip
    box(right, -12, -11, -8, -8, 11, 18, OBSIDIAN_LIGHT)
    box(right, -12, -11, -25, -9, 13, 16, OBSIDIAN_DARK)  # blade with a burning core
    box(right, -13, -10, -24, -9, 14, 15, LAVA_GLOW)
    box(right, -12, -11, -28, -26, 14, 15, OBSIDIAN_DARK)
    parts["RightArm"] = (right, (-11, 0, 28))
    shield = {}
    for k in range(1, 39):
        half = min(11, 3 + (k - 1)) if k < 10 else 11
        jag = 2 * ((k // 4) % 2)
        box(shield, -half + jag * (k > 10), half - 1 - jag * (k > 10), -12, -10, k, k, lambda i, j, kk: (OBSIDIAN_LIGHT, OBSIDIAN_MID, OBSIDIAN_DARK)[((i * 2 + kk) // 7) % 3])
    for i in range(-11, 11):  # splintered top
        for k in range(36 + (i * 7) % 5 - 2, 39):
            for j in (-12, -11, -10):
                shield.pop((i, j, k), None)
    box(shield, -3, 2, -13, -13, 16, 25, OBSIDIAN_DARK)
    box(shield, -1, 0, -14, -13, 12, 29, LAVA_GLOW)
    box(shield, -6, 5, -14, -13, 21, 22, LAVA_GLOW)
    parts["Shield"] = (shield, (0, -9, 20))
    parts["ShieldCracks"] = (shield_cracks(shield, CRACKS), (0, -9, 20))
    return parts


def fire_shaman():
    """A hunched figure with a big bone mask, a ragged robe and a burning staff."""
    robe = ramp([(8, ROCK_DARK), (20, EMBER_CLOTH), (99, EMBER)], .25)
    torso = {}
    for k in range(3, 30):
        half, deep = 5 + (30 - k) // 7, 4 + (30 - k) // 9
        for i in range(-half, half):
            for j in range(-deep, deep):
                if not (i in (-half, half - 1) and j in (-deep, deep - 1)):
                    torso[(i, j, k)] = robe(i, j, k)
    for (i, j) in {(i, j) for (i, j, k) in torso if k == 3}:
        if abs(i + .5) > 6 or abs(j + .5) > 5:
            hang(torso, i, j, 2, (i * 5 + j * 3) % 4, LAVA_GLOW if (i + j) % 4 == 0 else ROCK_DARK)
    box(torso, -5, 4, -6, -5, 15, 25, EMBER_CLOTH)
    for n, i in enumerate(range(-6, 6, 2)):  # necklace of teeth
        box(torso, i, i, -7, -7, 26 - (n in (2, 3)), 27, BONE)
    parts = {"Torso": (torso, (0, 0, 14)), "Cross": (green_cross(torso, -7, 19), (0, 0, 14))}
    head = {}
    box(head, -5, 4, -5, 4, 30, 40, EMBER_CLOTH)
    for k in range(28, 43):  # mask
        half = 6 if 32 < k < 41 else (5 if k > 29 else 3)
        box(head, -half, half - 1, -7, -6, k, k, BONE)
    for s in (2, -4):
        box(head, s - 1 + (s < 0), s + 2 - (s > 0) + (s < 0), -8, -7, 35, 37, ROCK_DARK)
    for i in range(-3, 3):
        box(head, i, i, -8, -8, 30, 31, ROCK_DARK if i % 2 else BONE)
    box(head, -1, 0, -8, -8, 33, 40, RED)
    for i in (-6, -5, 4, 5):
        box(head, i, i, -8, -8, 32, 33, RED)
    for n, i in enumerate(range(-6, 6, 2)):  # burning feathers
        h = (5, 8, 10, 10, 8, 5)[n]
        box(head, i, i + 1, -5, -4, 43, 42 + h // 2, RED)
        box(head, i, i + 1, -5, -4, 43 + h // 2, 42 + h, LAVA_GLOW)
    eyes = {}
    for i in (-4, 2):
        box(eyes, i, i + 1, -9, -9, 35, 36, GREEN_GLOW)
    parts["Head"] = (head, (0, 0, 30))
    parts["Eyes"] = (eyes, (0, 0, 30))
    left = {}
    dj, _ = limb(left, 6, 9, -2, 1, 28, 12, robe, slope=.5)
    box(left, 6, 8, -4 + dj, -2 + dj, 16, 18, ROCK_LIGHT)
    parts["LeftArm"] = (left, (7, 0, 27))
    right = {}
    dj, _ = limb(right, -10, -7, -2, 1, 28, 11, robe, slope=.7)
    j = -3 + dj
    box(right, -10, -8, j - 1, j + 1, 17, 20, ROCK_LIGHT)
    box(right, -9, -8, j, j + 1, 1, 37, WOOD_DARK)
    for i, k in ((-11, 38), (-10, 37), (-7, 37), (-6, 38), (-11, 39), (-6, 39), (-11, 40), (-6, 40)):
        box(right, i, i, j, j + 1, k, k, WOOD_DARK)
    ellipsoid(right, (-8, j + 1, 42), (3, 3, 4), lambda a, b, c: LAVA_GLOW)
    box(right, -9, -8, j, j + 1, 46, 48, LAVA_GLOW)
    parts["RightArm"] = (right, (-8, 0, 27))
    return parts


# --- Moon ----------------------------------------------------------------------------------------
def six_legged_alien():
    """A sleek purple hunter on six long legs."""
    skin = ramp([(13, XENO_LIGHT), (17, XENO_MID), (99, XENO_DARK)], .15)
    body = {}
    ellipsoid(body, (0, -4, 16), (4.5, 7, 4), skin)
    ellipsoid(body, (0, 7, 16), (4, 6, 3.4), skin)
    for j in range(-9, 12, 3):
        top = max((k for (i, b, k) in body if b == j and i == 0), default=None)
        if top:
            box(body, -1, 0, j, j, top, top + 1, ALIEN_GLOW)
    head = {}
    for n in range(6):  # neck
        box(head, -2, 1, -11 - n // 2, -8 - n // 2, 17 + n, 17 + n, XENO_MID)
    ellipsoid(head, (0, -15, 26), (4.5, 8, 4), ramp([(24, XENO_LIGHT), (28, XENO_MID), (99, XENO_DARK)], .1))
    box(head, -2, 1, -24, -19, 23, 24, XENO_LIGHT)
    box(head, -3, 2, -23, -17, 21, 21, XENO_DARK)  # jaw
    for i in (-3, -1, 0, 2):
        head[(i, -23, 22)] = BONE
    for s in (-1, 1):  # long ears
        for n in range(7):
            i = 3 + n // 3 if s > 0 else -4 - n // 3
            box(head, i, i, -10 + n, -9 + n, 28 + n // 2, 29 + n // 2, XENO_DARK if n < 6 else ALIEN_GLOW)
    eyes = {}
    for i in (-5, 3):
        box(eyes, i, i + 1, -20, -17, 26, 28, EYE)
    for p in eyes:
        head.pop(p, None)
    parts = {"Body": (body, (0, 0, 16)), "Head": (head, (0, -9, 18)), "Eyes": (eyes, (0, -9, 18))}
    for n, j in enumerate((-7, 0, 7)):
        leg = {}
        box(leg, 3, 5, j - 1, j + 1, 14, 18, XENO_DARK)
        for a, k0, k1 in ((5, 15, 20), (6, 17, 22), (7, 12, 21), (8, 5, 13), (9, 1, 6)):
            box(leg, a, a + 1, j - 1, j, k0, k1, XENO_MID if a < 8 else XENO_DARK)
        box(leg, 8, 10, j - 3, j, 0, 0, XENO_LIGHT)
        parts[f"LeftLeg{n + 1}"] = (leg, (4, j, 16))
        parts[f"RightLeg{n + 1}"] = (mirror(leg), (-4, j, 16))
    return parts


def alien_squid():
    """A glassy squid in half a space helmet that climbs with its suckers."""
    skin = ramp([(7, ALIEN_DARK), (12, ALIEN_MID), (99, ALIEN_LIGHT)], .15)
    body = {}
    ellipsoid(body, (0, 0, 11), (7, 7, 7), skin, lambda i, j, k: k >= 5)
    for i, j, k, r in ((-3, 3, 16, 2.5), (3, 2, 17, 2.2), (0, 5, 13, 2.8)):  # brain lumps
        ellipsoid(body, (i, j, k), (r, r, r), lambda a, b, c: XENO_LIGHT)
    disc(body, 8.5, 5, 6, SUIT_MID)  # helmet ring
    disc(body, 8.5, 7, 7, ORANGE)
    box(body, 5, 6, 2, 3, 14, 20, STEEL_DARK)  # bent antenna
    box(body, 5, 8, 2, 3, 21, 21, STEEL_DARK)
    box(body, 8, 9, 2, 3, 20, 22, RED)
    front = front_of(body)
    for i in range(-2, 2):
        body[(i, front[(i, 9)], 9)] = MOUTH
        body[(i, front[(i, 10)], 10)] = BONE if i % 2 else MOUTH
    eyes = {}
    for i, k0, k1 in ((-5, 12, 14), (-4, 12, 15), (-3, 12, 14), (2, 12, 14), (3, 12, 15), (4, 12, 14), (-1, 15, 17), (0, 15, 17)):
        for k in range(k0, k1 + 1):
            if (i, k) in front:
                eyes[(i, front[(i, k)] - 1, k)] = EYE
    parts = {"Body": (body, (0, 0, 7)), "Eyes": (eyes, (0, 0, 7))}
    claw = {}  # two long front tentacles
    for n in range(11):
        i, k = 4 + n // 3, 5 + (n if n < 5 else 8 - n) // 2
        box(claw, i, i + 1, -8 - n, -7 - n, max(0, k), max(1, k + 1), ALIEN_MID if n % 3 else ALIEN_LIGHT)
    box(claw, 6, 9, -21, -18, 0, 2, XENO_LIGHT)
    box(claw, 7, 8, -20, -19, 3, 3, ALIEN_GLOW)
    both(parts, "Claw", claw, (4, -6, 5))
    shape = [(6, 3, 5), (7, 3, 6), (8, 4, 7), (9, 4, 7), (10, 2, 6), (11, 0, 4), (12, 0, 1), (13, 0, 1), (14, 1, 2)]
    six_legs(parts, shape, (-4, 1, 6), 6.5, 5, lambda i, j, k: XENO_LIGHT if i % 3 == 2 and k < 5 else (ALIEN_MID if i < 11 else ALIEN_LIGHT))
    return parts


def oxygen_tank():
    """A leaking gas bottle that came to life; the valve on top is the fuse."""
    body = {}
    disc(body, 7, 6, 24, ramp([(9, SUIT_DARK), (99, SUIT_LIGHT)], 0))
    for k, r in ((5, 6), (25, 6.4), (26, 5.4), (27, 4)):
        disc(body, r, k, k, SUIT_MID)
    disc(body, 7.5, 21, 22, ORANGE)
    disc(body, 7.5, 7, 8, ORANGE)
    disc(body, 2, 28, 30, STEEL_DARK)  # valve
    box(body, -5, 4, -1, 0, 29, 30, RED)
    front = front_of(body)
    for i in range(-5, 5):  # gauge as a mouth
        for k in range(9, 15):
            d = math.hypot((i + .5) / 4.6, (k - 11.5) / 2.9)
            if d < 1.1:
                body[(i, front[(i, k)], k)] = SUIT_DARK if d > .8 else (BONE if (i % 2 == 0) == (k > 11) and k in (10, 13) else MOUTH)
    eyes = angry_eyes(body, (2, 3, 4), 16, 18, STEEL_DEEP)
    for n in range(10):  # loose hose
        box(body, 6 + n // 2, 7 + n // 2, 2, 3, 27 - abs(n - 4), 28 - abs(n - 4), STEEL_DARK)
    box(body, 10, 13, 1, 4, 18, 21, ALIEN_GLOW)  # escaping gas
    box(body, 12, 14, 2, 4, 15, 17, ALIEN_GLOW)
    cracks(body, ALIEN_GLOW, 5, 10, lambda i, j, k: j > -2 and 9 < k < 20 and i < 5)
    box(body, -6, 5, 7, 8, 12, 14, SUIT_DARK)  # torn straps
    fuse = {}
    box(fuse, -2, 1, -2, 1, 31, 34, ORANGE_GLOW)
    parts = {"Body": (body, (0, 0, 6)), "Eyes": (eyes, (0, 0, 6)), "Fuse": (fuse, (0, 0, 31))}
    leg = {}
    box(leg, 1, 4, -2, 1, 2, 6, SUIT_DARK)
    box(leg, 1, 5, -5, 2, 0, 2, SUIT_LIGHT)
    box(leg, 1, 5, -5, 2, 0, 0, ORANGE)
    both(parts, "Leg", leg, (3, 0, 6))
    arm = {}
    box(arm, 8, 10, -2, 1, 13, 18, SUIT_LIGHT)
    box(arm, 8, 11, -5, 1, 9, 12, SUIT_DARK)
    both(parts, "Arm", arm, (8, 0, 17))
    return parts


def hatch_astronaut():
    """An armoured astronaut who hides behind the door of a crashed rocket."""
    suit = ramp([(4, STEEL_DARK), (99, STEEL_LIGHT)], 0)
    parts = {}
    leg = {}
    box(leg, 1, 7, -3, 3, 0, 13, suit)
    box(leg, 1, 7, -5, 3, 0, 2, STEEL_DEEP)
    box(leg, 1, 7, -4, 3, 7, 9, ORANGE)
    both(parts, "Leg", leg, (4, 0, 14))
    torso = {}
    box(torso, -9, 8, -5, 4, 14, 30, suit)
    box(torso, -9, 8, -5, 4, 14, 16, STEEL_DEEP)
    box(torso, -9, 8, -5, 4, 26, 27, ORANGE)
    for i0 in (-7, 2):  # two tanks
        disc(torso, 2.9, 15, 30, SUIT_LIGHT, (i0 + 2, 8))
        disc(torso, 2.9, 24, 25, RED, (i0 + 2, 8))
        disc(torso, 1.5, 31, 32, STEEL_DEEP, (i0 + 2, 8))
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    box(head, -6, 5, -6, 5, 31, 32, STEEL_DEEP)
    ellipsoid(head, (0, 0, 38), (7.5, 7.5, 7), lambda i, j, k: STEEL_LIGHT, lambda i, j, k: k >= 33)
    front = front_of(head)
    for i in range(-5, 5):
        for k in range(34, 42):
            if (i, k) in front and not (i in (-5, 4) and k in (34, 41)):
                head[(i, front[(i, k)], k)] = VISOR_LIGHT if i - k in (-39, -40) else VISOR
    for i in (-9, 7):  # helmet lamps
        box(head, i, i + 1, -4, 0, 38, 40, STEEL_DEEP)
        box(head, i, i + 1, -5, -5, 38, 40, ALIEN_GLOW)
    eyes = {}
    for i in (-4, -3, -2, 1, 2, 3):
        for k in (39, 40):
            eyes[(i, front[(i, k)] - 1, k)] = EYE
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    left = {}
    dj, _ = limb(left, 9, 12, -3, 2, 29, 12, suit, slope=.5)
    box(left, 9, 12, -4 + dj, 1 + dj, 14, 18, ORANGE)
    parts["LeftArm"] = (left, (11, 0, 28))
    right = {}
    box(right, -13, -10, -3, 2, 20, 29, suit)
    box(right, -13, -10, -5, 1, 13, 19, ORANGE)
    box(right, -12, -11, -14, -2, 14, 15, STEEL_DEEP)  # space hammer
    box(right, -14, -9, -18, -14, 11, 18, STEEL_MID)
    box(right, -14, -9, -16, -16, 11, 18, RED)
    parts["RightArm"] = (right, (-11, 0, 28))
    shield = {}
    for k in range(1, 39):
        half = 11 - max(0, 3 - k) - max(0, k - 36)
        box(shield, -half, half - 1, -12, -10, k, k, SUIT_LIGHT)
        if 3 < k < 36:
            box(shield, -9, 8, -13, -13, k, k, SUIT_MID)
    for k in (5, 6, 7, 8):  # warning stripes
        for i in range(-9, 9):
            shield[(i, -13, k)] = VISOR if (i + k) // 3 % 2 else STEEL_DEEP
    for i in range(-7, 7):  # round window
        for k in range(19, 34):
            d = math.hypot(i + .5, k - 26)
            if d < 6.6:
                shield[(i, -13, k)] = STEEL_DARK if d >= 4.8 else (DRIP if (i - k) % 11 < 2 else WATER_DEEP)
                if d >= 4.8 and (i + k) % 4 == 0:
                    shield[(i, -14, k)] = STEEL_LIGHT
    box(shield, -6, 5, -14, -14, 14, 15, RED)  # handle
    for i in (-6, 5):
        box(shield, i, i, -15, -14, 13, 16, STEEL_DARK)
    for i, k in ((-9, 35), (8, 35), (-9, 17), (8, 17), (-9, 10), (8, 10)):
        shield[(i, -14, k)] = STEEL_DARK
    for i, k in ((10, 37), (10, 36), (9, 37), (9, 36), (10, 35), (-11, 4), (-11, 5), (-10, 4)):  # burnt corners
        for j in (-12, -11, -10):
            shield.pop((i, j, k), None)
    parts["Shield"] = (shield, (0, -9, 20))
    parts["ShieldCracks"] = (shield_cracks(shield, CRACKS), (0, -9, 20))
    return parts


def alien_doctor():
    """A thin alien with a huge head, a lab coat and a glowing syringe."""
    torso = {}
    for k in range(4, 30):  # coat, open at the front
        half, deep = 5 + (30 - k) // 10, 3 + (30 - k) // 10
        for i in range(-half, half):
            for j in range(-deep, deep):
                opening = j == -deep and abs(i + .5) < 1 + (30 - k) // 12
                torso[(i, j, k)] = XENO_MID if opening else (SUIT_MID if k < 6 or (i in (-half, half - 1) and k % 5 == 0) else SUIT_LIGHT)
    box(torso, -3, 2, -2, 1, 0, 3, XENO_DARK)
    box(torso, -4, 3, -5, 1, 0, 0, XENO_LIGHT)
    for i in (-5, -4, 3, 4):  # collar
        box(torso, i, i, -5, -4, 25, 29, SUIT_MID)
    box(torso, -4, 3, -6, -4, 14, 24, SUIT_LIGHT)
    for i, c in ((3, RED), (5, ORANGE)):  # pens
        box(torso, i, i, -6, -5, 12, 14, c)
    parts = {"Torso": (torso, (0, 0, 14)), "Cross": (green_cross(torso, -7, 18), (0, 0, 14))}
    head = {}
    box(head, -2, 1, -2, 1, 30, 32, XENO_MID)
    ellipsoid(head, (0, 0, 40), (9, 8, 8), ramp([(36, XENO_LIGHT), (43, XENO_MID), (99, XENO_LIGHT)], .2))
    box(head, -3, 2, -6, -3, 31, 33, XENO_LIGHT)  # narrow chin
    box(head, -1, 0, -7, -7, 32, 32, MOUTH)
    for (i, j, k) in [p for p in head if p[2] == 43]:  # band with a doctor's mirror
        head[(i, j, k)] = STEEL_DARK
    for i in range(-3, 3):
        for k in range(42, 48):
            if math.hypot(i + .5, k - 44.5) < 3.1:
                box(head, i, i, -10, -8, k, k, STEEL_LIGHT if math.hypot(i + .5, k - 44.5) < 2 else STEEL_DARK)
    front = front_of(head)
    eyes = {}
    for i, k0, k1 in ((-7, 37, 39), (-6, 36, 39), (-5, 35, 39), (-4, 35, 38), (-3, 35, 37)):
        for a in (i, -i - 1):
            for k in range(k0, k1 + 1):
                if (a, k) in front:
                    eyes[(a, front[(a, k)] - 1, k)] = GREEN_GLOW
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    left = {}
    dj, _ = limb(left, 6, 8, -2, 1, 28, 11, SUIT_LIGHT, slope=.6)
    box(left, 6, 8, -3 + dj, -1 + dj, 15, 17, XENO_LIGHT)
    box(left, 4, 10, -5 + dj, -4 + dj, 13, 22, WOOD_MID)  # clipboard
    box(left, 5, 9, -6 + dj, -6 + dj, 14, 20, SUIT_LIGHT)
    for k in (15, 17, 19):
        box(left, 6, 8, -7 + dj, -7 + dj, k, k, STEEL_MID)
    parts["LeftArm"] = (left, (6.5, 0, 27))
    right = {}
    dj, _ = limb(right, -9, -7, -2, 1, 28, 11, SUIT_LIGHT, slope=.6)
    j = -2 + dj
    box(right, -9, -7, j - 2, j, 15, 18, XENO_LIGHT)
    box(right, -9, -7, j - 3, j - 1, 19, 20, STEEL_LIGHT)  # syringe, pointing up
    box(right, -9, -7, j - 3, j - 1, 21, 28, ALIEN_GLOW)
    for i in (-10, -6):
        box(right, i, i, j - 2, j - 2, 20, 29, STEEL_LIGHT)
    box(right, -10, -6, j - 4, j, 29, 30, STEEL_LIGHT)
    box(right, -8, -8, j - 2, j - 2, 31, 37, STEEL_MID)
    box(right, -8, -8, j - 2, j - 2, 10, 14, STEEL_MID)
    box(right, -10, -6, j - 4, j, 9, 9, STEEL_LIGHT)
    parts["RightArm"] = (right, (-7.5, 0, 27))
    return parts


ROLES = [
    ("RoboDog", robo_dog, VOXEL), ("MagnetSpider", magnet_spider, VOXEL), ("BrokenBattery", broken_battery, VOXEL),
    ("PoliceRobot", police_robot, VOXEL), ("RepairRobot", repair_robot, VOXEL),
    ("FireLizard", fire_lizard, VOXEL), ("LavaCentipede", lava_centipede, VOXEL), ("LavaBomb", lava_bomb, VOXEL),
    ("ObsidianKnight", obsidian_knight, VOXEL), ("FireShaman", fire_shaman, VOXEL),
    ("SixLeggedAlien", six_legged_alien, VOXEL), ("AlienSquid", alien_squid, VOXEL), ("OxygenTank", oxygen_tank, VOXEL),
    ("HatchAstronaut", hatch_astronaut, VOXEL), ("AlienDoctor", alien_doctor, VOXEL),
]
