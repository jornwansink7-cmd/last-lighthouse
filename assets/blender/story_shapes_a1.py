# The enemies of Story stages 1-3: crabs, the gull rock and the mangrove swamp. Same rules as
# theme_shapes_a.py and _a2.py; the colours come from voxel_kit.STORY_COLORS["StoryA"].
import math

import voxel_kit as kit
from theme_shapes_a import both, eye_boxes
from theme_shapes_a2 import CRACKS, disc, shield_cracks
from voxel_kit import box, ellipsoid, front_of, hang, mirror, ramp, speckle, tube

globals().update(kit.COLORS)

VOXEL = 0.125
BIG = 0.375


def ring_y(vox, center, r0, r1, j0, j1, fn):
    """A ring (or disc when r0 = 0) that faces forwards: center = (i, k)."""
    if not callable(fn):
        fn = kit.solid(fn)
    reach = math.ceil(r1) + 1
    for i in range(-reach, reach):
        for k in range(-reach, reach):
            if r0 <= math.hypot(i + .5, k + .5) <= r1:
                for j in range(j0, j1 + 1):
                    p = (i + center[0], j, k + center[1])
                    vox[p] = fn(*p)


def crab_legs(parts, base, knee, foot, rows, fn, thick=1.7):
    """Three bent legs on each side: rows = the depth of every leg; base, knee and foot = (i, k)."""
    for n, j in enumerate(rows):
        leg = {}
        tube(leg, [(base[0], j, base[1], thick), (knee[0], j * 1.4, knee[1], thick), (foot[0] - 1, j * 1.7, (knee[1] + foot[1]) / 2, thick * .8),
                   (foot[0], j * 1.8, foot[1], thick * .6)], fn)
        parts[f"LeftLeg{n + 1}"] = (leg, (base[0], j, base[1]))
        parts[f"RightLeg{n + 1}"] = (mirror(leg), (-base[0], j, base[1]))


# --- Stage 1: Krabbeneiland ----------------------------------------------------------------------
def beach_crab():
    """A blue fiddler crab with one enormous orange claw."""
    shell = ramp([(11, SAND_LIGHT), (15, FIDDLER_LIGHT), (20, FIDDLER_MID), (99, FIDDLER_DARK)], .2)
    body = {}
    for k in range(8, 24):  # broad at the top, narrow below
        wide = 7 + min(5, (k - 8) * .7) - max(0, k - 20) * 1.4
        deep = 5.5 + min(2, (k - 8) * .4) - max(0, k - 20) * .8
        for i in range(-13, 13):
            for j in range(-9, 9):
                if (abs(i + .5) / wide) ** 3 + (abs(j + .5) / deep) ** 3 <= 1:
                    body[(i, j, k)] = shell(i, j, k)
    for i, j in ((-6, 2), (5, -1), (1, 4), (-2, -3), (7, 3)):  # pale spots
        box(body, i, i + 1, j, j + 1, 23, 23, FIDDLER_LIGHT)
    front = front_of(body)
    for i in range(-4, 4):  # mouth plates and a grin
        for k in range(10, 15):
            if (i, k) in front:
                body[(i, front[(i, k)], k)] = MOUTH if k in (12, 13) else SAND_MID
        if i % 2 == 0 and (i, 13) in front:
            body[(i, front[(i, 13)], 13)] = BONE
    for s in (-1, 1):  # long eye stalks
        tube(body, [(4 * s, -5, 22, 1.3), (5 * s, -6, 31, 1.1)], lambda i, j, k: FIDDLER_LIGHT)
        ellipsoid(body, (5 * s, -6, 33), (2.6, 2.6, 2.8), lambda i, j, k: SAND_LIGHT if k < 34 else FIDDLER_MID)
    eyes = eye_boxes((-6, -5, 4, 5), -9, -8, 32, 34)
    for p in eyes:
        body.pop(p, None)
    parts = {"Body": (body, (0, 0, 14)), "Eyes": (eyes, (0, 0, 14))}
    crab_legs(parts, (9, 13), (15, 18), (18, 1), (-3, 1, 5), lambda i, j, k: CLAW_MID if k < 5 else (FIDDLER_LIGHT if k > 16 else FIDDLER_MID))
    claw = {}
    tube(claw, [(9, -5, 14, 2), (14, -9, 13, 2.2), (15, -12, 17, 2.4)], lambda i, j, k: CLAW_DARK)
    orange = ramp([(18, CLAW_DARK), (23, CLAW_MID), (99, CLAW_LIGHT)], .2)
    ellipsoid(claw, (14, -13, 21), (5.2, 4, 6), orange)
    tube(claw, [(10.5, -13, 24, 2.6), (8, -13, 31, 2.2), (11, -13, 38, 1.1)], orange)
    tube(claw, [(17.5, -13, 24, 2.6), (19, -13, 31, 2), (14, -13, 37, 1.1)], orange)
    for i, k in ((11, 29), (10, 32), (16, 29), (17, 32)):  # teeth inside
        box(claw, i, i, -14, -13, k, k + 1, BONE)
    parts["LeftClaw"] = (claw, (9, -5, 14))
    small = {}
    tube(small, [(-9, -5, 14, 1.8), (-12, -10, 12, 1.6), (-9, -14, 12, 2.2)], lambda i, j, k: FIDDLER_LIGHT)
    for k, up in ((13, 1), (11, -1)):
        tube(small, [(-9, -15, k, 1.1), (-7, -19, k + up, .8)], lambda i, j, k: CLAW_LIGHT)
    parts["RightClaw"] = (small, (-9, -5, 14))
    return parts


def scallop_crab():
    """A hermit crab in a tall spiral shell that hides behind a scallop."""
    flesh = ramp([(11, HERMIT_LIGHT), (17, HERMIT_MID), (99, HERMIT_DARK)], .2)
    body = {}
    ellipsoid(body, (0, -3, 13), (7, 8, 6), flesh)
    for cx, cy, cz, r in ((0, 6, 21, 10.5), (3, 8, 32, 7.5), (-1, 9, 39, 5), (1, 10, 44, 3), (0, 10, 47, 1.6)):  # whorls
        ellipsoid(body, (cx, cy, cz), (r, r * .95, r * .8), lambda i, j, k, z=cz, rr=r: SPIRAL_DARK if abs(k - z + (i - cx) * .25) < .7
                  else (SPIRAL_MID if (i + j * 2 + k) % 6 < 2 or k < z - rr * .4 else SPIRAL_LIGHT))
    for s in (-1, 1):
        tube(body, [(2.5 * s, -8, 16, 1.3), (4 * s, -10, 34, 1.2)], flesh)
        ellipsoid(body, (4 * s, -10, 36), (2.4, 2.4, 2.4), lambda i, j, k: HERMIT_DARK)
        tube(body, [(1 * s, -10, 14, 1), (9 * s, -13, 30, .8), (14 * s, -11, 35, .7)], lambda i, j, k: HERMIT_LIGHT)  # feelers
    eyes = eye_boxes((-5, -4, 3, 4), -13, -12, 35, 37)
    for p in eyes:
        body.pop(p, None)
    parts = {"Body": (body, (0, 0, 13)), "Eyes": (eyes, (0, 0, 13))}
    crab_legs(parts, (6, 11), (13, 16), (16, 1), (-5, -1, 3), lambda i, j, k: HERMIT_DARK if k < 4 else (HERMIT_LIGHT if (k // 3) % 2 else HERMIT_MID), 1.8)
    claw = {}
    tube(claw, [(-7, -6, 13, 2), (-14, -9, 15, 2.2), (-15, -13, 20, 2.2)], flesh)
    ellipsoid(claw, (-15, -15, 25), (4.2, 4, 5), flesh)
    tube(claw, [(-18, -16, 28, 1.9), (-18, -17, 34, 1.1)], lambda i, j, k: SPIRAL_LIGHT if k > 31 else HERMIT_LIGHT)
    tube(claw, [(-13, -16, 28, 1.9), (-13, -17, 34, 1.1)], lambda i, j, k: SPIRAL_LIGHT if k > 31 else HERMIT_LIGHT)
    parts["RightClaw"] = (claw, (-7, -6, 13))
    shield = {}
    for i in range(-15, 15):  # a round fan; the ribs run from the hinge at the bottom
        for k in range(4, 36):
            x, z = i + .5, k - 1.5
            a = math.atan2(x, z)
            rib = math.cos(a * 11)
            r = math.hypot(x / 14, (k + .5 - 19) / 15)
            if r <= 1 + .05 * rib and abs(a) < 1.15:
                dome = int(round(3.4 * math.sqrt(max(0, 1 - r * r)) + (.5 if rib > 0 else -.5)))
                far = math.hypot(x, z)
                band = SCALLOP_DARK if rib < -.45 else (SCALLOP_LIGHT if 12 < far < 17 or far > 25 else SCALLOP_MID)
                box(shield, i, i, -16 - dome, -15, k, k, band)
    box(shield, -6, 5, -17, -15, 1, 5, SCALLOP_DARK)  # hinge
    box(shield, -4, 3, -18, -18, 2, 4, SCALLOP_LIGHT)
    parts["Shield"] = (shield, (0, -13, 14))
    parts["ShieldCracks"] = (shield_cracks(shield, CRACKS), (0, -13, 14))
    return parts


def boat_crab_giant():
    """A king crab that wears an upturned rowing boat as its shell (big voxels)."""
    shell = ramp([(17, KING_LIGHT), (23, KING_MID), (99, KING_DARK)], .25)
    body = {}
    ellipsoid(body, (0, 0, 21), (12, 10, 7), shell)
    front = front_of(body)
    for i in range(-5, 5):  # jaws
        for k in range(16, 21):
            if (i, k) in front:
                body[(i, front[(i, k)], k)] = BONE if k in (16, 20) and i % 2 else MOUTH
    for s in (-1, 1):
        tube(body, [(1.6 * s, -10, 19, 1.2), (2.2 * s, -11, 15, .9)], lambda i, j, k: KING_LIGHT)
        tube(body, [(5 * s, -8, 23, 1.5), (6 * s, -11, 27, 1.3)], shell)
        ellipsoid(body, (6 * s, -12, 28), (2.3, 2, 2.3), lambda i, j, k: KING_DARK)
        for i, j, k in ((9, -5, 20), (11, 1, 21), (9, 6, 20)):
            ellipsoid(body, (i * s, j, k), (1.6, 1.6, 1.6), lambda a, b, c: BARNACLE)
    for j in range(-17, 17):  # the hull, upside down
        half = 11.5 * math.sqrt(max(0, 1 - ((j + .5) / 17.5) ** 2))
        for i in range(-12, 12):
            x = abs(i + .5)
            if x > half:
                continue
            top = 27 + int(round(10 * math.sqrt(max(0, 1 - (x / (half + .6)) ** 2)) * (.65 + .35 * half / 11.5)))
            for k in range(26, top + 1):
                c = BOAT_WHITE if k <= 27 else (BOAT_PAINT_DARK if (k % 3 == 0) else BOAT_PAINT)
                body[(i, j, k)] = c
            body[(i, j, 26)] = WOOD_DARK
    for j in range(-16, 17):  # keel
        top = max((k for (a, b, k) in body if a == 0 and b == j), default=27)
        box(body, -1, 0, j, j, top, top + 2, WOOD_MID if j % 5 else WOOD_DARK)
    for (i, j, k) in [p for p in body if p[2] > 27]:  # a hole in the planks
        if i > 3 and (j - 3) ** 2 + (k - 32) ** 2 * 1.4 < 10 + (j * k) % 4:
            body[(i, j, k)] = WOOD_DARK
    speckle(body, BARNACLE, .03, lambda i, j, k: k > 28)
    for i, j, n in ((-9, 6, 9), (-10, -4, 6), (8, 10, 8), (10, -6, 5), (-3, 15, 7)):
        hang(body, i, j, 26, n, WEED if n % 2 else WEED_LIGHT)
    tube(body, [(-3, 8, 36, 1.2), (-4, 9, 50, 1)], lambda i, j, k: WOOD_MID if k % 4 else WOOD_DARK)  # mast with a lantern
    box(body, -5, 5, 8, 9, 49, 50, WOOD_LIGHT)
    box(body, 3, 5, 7, 10, 47, 47, IRON)
    box(body, 3, 5, 7, 10, 43, 46, SAND_GLOW)
    box(body, 3, 5, 7, 10, 42, 42, IRON)
    eyes = {}
    for i in (-7, 5):
        box(eyes, i, i + 1, -15, -14, 27, 29, EYE)
    for p in eyes:
        body.pop(p, None)
    parts = {"Body": (body, (0, 0, 20)), "Eyes": (eyes, (0, 0, 20))}
    crab_legs(parts, (10, 20), (16, 27), (18, 1), (-5, 1, 7), lambda i, j, k: KING_DARK if k < 6 else (KING_LIGHT if k > 25 else KING_MID), 2.3)
    for side, big in ((1, 1.25), (-1, 1.0)):
        claw = {}
        tube(claw, [(9, -6, 19, 2.3), (14, -11, 16, 2.5), (12, -15, 11, 2.6)], shell)
        c = (11, -19, 9)
        ellipsoid(claw, c, (4 * big, 4.5 * big, 4.5 * big), shell)
        for di in (-2.6, 2.6):
            tube(claw, [(c[0] + di * big, -22, 8, 1.8 * big), (c[0] + di * 1.4 * big, -22 - 4 * big, 7, 1.5 * big), (c[0] + di * .3, -22 - 8 * big, 6, 1)],
                 lambda i, j, k, j0=-22 - 5 * big: BONE if j < j0 else KING_LIGHT)
        for a, k in ((0, 4), (2, 3), (-2, 3)):
            ellipsoid(claw, (c[0] + a, c[1], c[2] + k * big), (1.2, 1.2, 1.2), lambda i, j, kk: KING_DARK)
        parts["LeftClaw" if side > 0 else "RightClaw"] = (claw if side > 0 else mirror(claw), (9 * side, -6, 19))
    return parts


# --- Stage 2: Meeuwenrots ------------------------------------------------------------------------
def seagull():
    """A furious gull with a stolen fish in its beak."""
    feather = ramp([(13, GULL_WHITE), (99, GULL_GREY)], .15)
    body = {}
    ellipsoid(body, (0, 1, 10), (5.5, 9, 5.5), feather)
    tube(body, [(0, -6, 12, 4), (0, -9, 15, 3.6)], lambda i, j, k: GULL_WHITE)
    for s in (-1, 1):  # webbed feet
        tube(body, [(2.5 * s, 2, 5, .9), (2.5 * s, 4, 1, .9)], lambda i, j, k: BEAK_DARK)
        box(body, 1 if s > 0 else -4, 3 if s > 0 else -2, 1, 5, 0, 0, BEAK)
    head = {}
    ellipsoid(head, (0, -10, 19), (5, 5.2, 4.8), lambda i, j, k: GULL_WHITE)
    for n in range(8):  # hooked beak, open
        half = 2 if n < 4 else 1
        box(head, -half, half - 1, -16 - n, -16 - n, 18 - (n > 5) * 2, 20 - n // 4, BEAK)
        if n < 6:
            box(head, -half, half - 1, -15 - n, -15 - n, 14 - n // 3, 15 - n // 3, BEAK_DARK)
    box(head, -2, 1, -15, -14, 15, 18, MOUTH)
    box(head, -1, 0, -20, -19, 12, 12, RED)
    for i in range(-9, 10):  # the fish
        r = 2 if abs(i) < 5 else (1 if abs(i) < 7 else (2 if i > 6 else 0))
        if r:
            box(head, i, i, -19, -18, 16 - r, 16 + r - 1, FISH_LIGHT if i % 3 else FISH_MID)
    box(head, -7, -7, -20, -20, 16, 16, MOUTH)
    for s in (-1, 1):  # angry brows
        for n in range(4):
            i = (1 + n) if s > 0 else (-2 - n)
            box(head, i, i, -16, -13, 21 + n // 2, 22 + n // 2, GULL_DARK)
    for i, n in ((-1, 3), (0, 4), (1, 2)):  # ruffled crest
        box(head, i, i, -8 + i, -7 + i, 23, 23 + n, GULL_WHITE)
    front = front_of(head)
    eyes = {}
    for i in (-5, -4, -3, 2, 3, 4):
        for k in (19, 20):
            j = min(front.get((i, k), -12), -12)
            eyes[(i, j - 1, k)] = EYE
    parts = {"Body": (body, (0, 0, 10)), "Head": (head, (0, -8, 15)), "Eyes": (eyes, (0, -8, 15))}
    wing = {}
    for n in range(4, 27):
        bend = (n - 4) // 3 if n < 13 else 3 - (n - 13) // 5
        start, width = -5 + max(0, n - 13) // 3, 10 - max(0, n - 11) // 2
        for j in range(start, start + width + (n % 3 == 0)):
            c = GULL_DARK if n > 20 else (GULL_WHITE if j > start + width - 3 else GULL_GREY)
            if n in (23, 25) and j == start + 1:
                c = GULL_WHITE
            wing[(n, j, 12 + bend)] = c
            if j < start + 3:
                wing[(n, j, 11 + bend)] = c
    both(parts, "Wing", wing, (4, 0, 12))
    tail = {}
    for n in range(7):
        box(tail, -2 - n // 2, 1 + n // 2, 8 + n, 8 + n, 10, 11, GULL_DARK if n > 4 else GULL_WHITE)
    parts["Tail"] = (tail, (0, 8, 10))
    return parts


def zombie_fisher():
    """A dead fisherman in yellow oilskins, with a hook for a hand and a catch on his belt."""
    skin = lambda i, j, k: DEAD_LIGHT if (i * 3 + j * 5 + k * 2) % 8 else DEAD_MID
    coat = lambda i, j, k: OILSKIN_DARK if k % 7 == 0 else (OILSKIN_LIGHT if (i + j * 2 + k) % 9 else OILSKIN_MID)
    parts = {}
    leg = {}
    box(leg, 1, 6, -3, 2, 0, 13, SWAMP_DARK)  # rubber boots
    box(leg, 1, 6, -5, 2, 0, 2, SWAMP_DARK)
    box(leg, 1, 6, -5, 2, 0, 0, IRON_DARK)
    box(leg, 1, 7, -4, 3, 11, 12, SWAMP_MID)
    both(parts, "Leg", leg, (3.5, 0, 14))
    torso = {}
    for k in range(12, 31):  # wide coat
        half = 9 - (k - 12) // 8
        box(torso, -half, half - 1, -5, 4, k, k, coat)
    box(torso, -1, 0, -6, -6, 12, 30, OILSKIN_DARK)
    for k in (16, 20, 24, 28):
        box(torso, -3, -2, -6, -6, k, k, IRON_DARK)
    for i in range(-9, 9, 3):  # torn hem
        hang(torso, i, -5, 11, 1 + (i * i) % 4, OILSKIN_MID)
        hang(torso, i, 4, 11, 2 + (i * 5) % 3, OILSKIN_MID)
    box(torso, -8, 7, -6, 4, 18, 19, ROPE)
    for i, c in ((4, FISH_LIGHT), (7, CORAL_LIGHT)):  # fish on the belt
        box(torso, i, i + 1, -8, -7, 10, 16, c)
        box(torso, i - 1, i + 2, -7, -7, 8, 9, c)
        torso[(i, -9, 15)] = MOUTH
        hang(torso, i, -7, 18, 2, ROPE)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    box(head, -5, 4, -6, 4, 31, 41, skin)
    for n, i in enumerate(range(-6, 6)):  # beard
        box(head, i, i, -8, -5, 31 - (2, 3, 5, 6, 8, 9, 8, 9, 6, 5, 4, 2)[n], 34, FOAM if n % 3 else STRIPE)
    box(head, -3, 2, -9, -9, 33, 33, MOUTH)
    head[(-2, -9, 32)] = head[(1, -9, 32)] = BONE
    box(head, -1, 0, -8, -7, 35, 37, DEAD_MID)
    tube(head, [(3, -8, 33, .8), (5, -13, 32, .8)], lambda i, j, k: WOOD_DARK)  # pipe
    box(head, 4, 6, -15, -13, 32, 35, WOOD_MID)
    for k, r in ((41, 9), (42, 8), (43, 6.3), (44, 6.2), (45, 5.8), (46, 4.8), (47, 3)):  # sou'wester
        disc(head, r, k, k, OILSKIN_MID if k in (41, 43) else OILSKIN_LIGHT, (0, -1 + (k == 41)))
    box(head, -5, 4, 7, 10, 38, 40, OILSKIN_LIGHT)
    box(head, -6, 5, 5, 7, 39, 41, OILSKIN_MID)
    box(head, -5, -3, -7, -7, 37, 39, DEAD_DARK)
    box(head, 2, 4, -7, -7, 37, 39, DEAD_DARK)
    eyes = eye_boxes((-5, -4, 3), -8, -8, 37, 38)
    eyes.update(eye_boxes((2,), -8, -8, 38, 38))
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    left = {}
    box(left, 8, 12, -12, 2, 25, 30, coat)
    box(left, 8, 12, -14, -13, 24, 30, OILSKIN_DARK)
    box(left, 9, 11, -17, -15, 26, 28, skin)
    for i in (8, 10, 12):
        box(left, i, i, -21, -17, 26, 26, skin)
    parts["LeftArm"] = (left, (9.5, 0, 28))
    right = {}
    box(right, -13, -9, -12, 2, 25, 30, coat)
    box(right, -13, -9, -14, -13, 24, 30, OILSKIN_DARK)
    disc(right, 1.8, 26, 28, IRON, (-11, -16))
    for j, k in ((-18, 27), (-19, 27), (-20, 28), (-21, 29), (-22, 30), (-22, 31), (-22, 32), (-21, 33), (-20, 34), (-19, 34), (-18, 33), (-18, 32)):
        box(right, -12, -11, j, j, k, k + (j < -20), STEEL_LIGHT)
    parts["RightArm"] = (right, (-9.5, 0, 28))
    return parts


def net_thrower():
    """A fat fisherman wrapped in his own nets, with a wicker lobster pot for a head."""
    def net(i, j, k):
        return NET if (i + k) % 5 == 0 or (i - k) % 5 == 0 else (JERSEY if k % 4 else JERSEY_DARK)
    parts = {}
    leg = {}
    box(leg, 1, 7, -3, 3, 2, 12, JERSEY_DARK)
    box(leg, 1, 7, -6, 3, 0, 3, LEATHER)
    both(parts, "Leg", leg, (4, 0, 12))
    torso = {}
    ellipsoid(torso, (0, 0, 20), (10.5, 8.5, 10.5), net)
    front = front_of(torso)
    for n in range(26):  # rope with floats around the shoulders
        a = n * math.tau / 26
        x, y, z = math.cos(a) * 9.6, math.sin(a) * 8, 25 + math.cos(a) * 2.4
        ellipsoid(torso, (x, y, z), (1.1, 1.1, 1.1), lambda i, j, k: ROPE)
        if n % 4 == 1:
            ellipsoid(torso, (x * 1.1, y * 1.1, z), (2.5, 2.5, 2.5), lambda i, j, k, c=(RED if n % 8 == 1 else CLAW_LIGHT): c if k != math.floor(z) else FOAM)
    for i in range(-9, 9, 2):  # loose meshes with lead weights
        for j in (-7, 6):
            n = 5 + (i * i) % 5
            hang(torso, i, j, 15, n, NET_DARK if i % 4 else NET)
            torso[(i, j, 15 - n)] = IRON
    box(torso, 3, 8, -10, -9, 14, 16, FISH_LIGHT)  # caught fish
    box(torso, 8, 9, -10, -9, 13, 17, FISH_MID)
    torso[(4, -11, 16)] = MOUTH
    parts["Torso"] = (torso, (0, 0, 12))
    head = {}

    def wicker(i, j, k):
        return WOOD_DARK if k % 4 == 0 else (WOOD_LIGHT if (i + j + (k // 4) % 2) % 2 else WOOD_MID)

    for k in range(30, 46):
        r = 7.4 - max(0, k - 41) * 1.1
        for i in range(-9, 9):
            for j in range(-9, 9):
                d = math.hypot(i + .5, j + .5)
                if d <= r:
                    gap = d > r - 1.6 and k % 4 and (i + j) % 3 == 0 and 31 < k < 41
                    head[(i, j, k)] = MOUTH if gap else wicker(i, j, k)
    ring_y(head, (0, 34), 0, 3, -9, -7, MOUTH)  # the funnel it spits from
    ring_y(head, (0, 34), 3, 4.4, -11, -7, ROPE)
    ring_y(head, (0, 34), 3.6, 5.2, -12, -11, WOOD_LIGHT)
    for s in (-1, 1):
        box(head, 2 if s > 0 else -6, 5 if s > 0 else -3, -9, -5, 38, 41, MOUTH)
    box(head, -1, 0, -1, 0, 46, 49, ROPE)  # loop of rope and a buoy
    ellipsoid(head, (4, 1, 47), (3, 3, 3), lambda i, j, k: RED if k < 47 else FOAM)
    for i, n in ((-6, 7), (6, 5), (-3, 4)):
        hang(head, i, 5, 41, n, WEED)
    eyes = eye_boxes((-5, -4, 3, 4), -10, -9, 39, 40)
    for p in eyes:
        head.pop(p, None)
    parts["Head"] = (head, (0, 0, 30))
    parts["Eyes"] = (eyes, (0, 0, 30))
    left = {}
    tube(left, [(10, 0, 25, 2.6), (14, -3, 19, 2.4), (13, -9, 18, 2.2)], lambda i, j, k: JERSEY if k % 3 else JERSEY_DARK)
    ellipsoid(left, (13, -12, 18), (2.4, 2.4, 2.4), lambda i, j, k: DEAD_LIGHT)
    parts["LeftArm"] = (left, (10, 0, 25))
    right = {}
    tube(right, [(-10, 0, 25, 2.6), (-14, -3, 20, 2.4), (-14, -9, 22, 2.2)], lambda i, j, k: JERSEY if k % 3 else JERSEY_DARK)
    ellipsoid(right, (-14, -12, 23), (2.4, 2.4, 2.4), lambda i, j, k: DEAD_LIGHT)
    ellipsoid(right, (-14, -14, 28), (5, 5, 4.5), lambda i, j, k: NET if (i + k) % 3 == 0 or (j - k) % 3 == 0 else NET_DARK)  # balled-up net
    for i, j, n in ((-18, -14, 6), (-11, -18, 5), (-15, -19, 8)):
        hang(right, i, j, 26, n, NET)
        right[(i, j, 26 - n)] = IRON
    parts["RightArm"] = (right, (-10, 0, 25))
    return parts


# --- Stage 3: Mangrovemoeras ---------------------------------------------------------------------
def swamp_zombie():
    """A corpse of mud and roots with a water lily for a hat."""
    skin = ramp([(8, MUD_DARK), (17, MUD_MID), (25, SWAMP_DARK), (99, SWAMP_MID)], .35)
    parts = {}
    leg = {}
    tube(leg, [(3.5, 0, 13, 2.9), (4.5, -1, 7, 2.4), (3.5, 0, 2, 2.6)], skin)
    box(leg, 1, 6, -4, 2, 0, 1, MUD_DARK)
    for i, j in ((0, -6), (3, -7), (6, -6), (7, 2)):  # root toes
        tube(leg, [(3.5, -2, 1, 1), (i, j, .9, .8)], lambda a, b, c: BARK_MID)
    both(parts, "Leg", leg, (3.5, 0, 14))
    torso = {}
    ellipsoid(torso, (0, 0, 22), (8, 5.6, 9.5), skin)
    ellipsoid(torso, (0, 1, 28), (9, 5.5, 4.5), skin)
    front = front_of(torso)
    for i in range(-3, 4):  # hollow chest full of roots
        for k in range(18, 27):
            if (i, k) in front and (i / 3.6) ** 2 + ((k - 22) / 4.6) ** 2 < 1:
                j = front[(i, k)]
                torso.pop((i, j, k), None)
                torso[(i, j + 1, k)] = BARK_LIGHT if (i + k // 2) % 3 == 0 else MOUTH
    speckle(torso, SWAMP_LIGHT, .1, lambda i, j, k: k > 24)
    for i, j, n in ((-8, -2, 7), (-5, -5, 9), (6, -4, 8), (8, 1, 6), (2, 5, 10), (-4, 5, 7), (5, 5, 6)):  # moss
        hang(torso, i, j, 29, n, SWAMP_LIGHT if n % 2 else LILY)
    for i, j, k in ((-7, 3, 42), (-9, 4, 38)):  # bulrushes
        tube(torso, [(-5, 3, 29, .8), (i, j, k, .8)], lambda a, b, c: SWAMP_LIGHT)
        tube(torso, [(i, j, k, 1.4), (i - .5, j, k + 5, 1.4)], lambda a, b, c: BARK_MID)
        box(torso, round(i) - 1, round(i) - 1, j, j, k + 6, k + 8, NET)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    ellipsoid(head, (0, -2, 36), (6, 6, 6), skin)
    front = front_of(head)
    for i in range(-5, 5):  # crooked open jaw
        for k in range(30, 35):
            if (i, k) in front and k >= 31 + (i > 1):
                head[(i, front[(i, k)], k)] = BONE if (k == 34 and i % 2) or (k == 31 and i % 3 == 0) else MOUTH
    disc(head, 10, 41, 41, lambda i, j, k: SWAMP_LIGHT if (i == 0 or j == 0 or abs(i) == abs(j)) else LILY, (0, -1))  # lily pad
    for n in range(2, 12):  # its notch
        for i in range(-n // 4, n // 4 + 1):
            head.pop((5 + i + n // 3, n - 1, 41), None)
    for p in [p for p in head if p[2] == 41 and math.hypot(p[0] + .5, p[1] + 1.5) > 8.8 and (p[0] + p[1]) % 3 == 0]:
        head[(p[0], p[1], 40)] = LILY
    for n in range(8):  # flower
        a = n * math.tau / 8
        tube(head, [(-3, -2, 43, 1.2), (-3 + math.cos(a) * 4, -2 + math.sin(a) * 4, 46, 1)], lambda i, j, k: FOAM if k > 45 else LILY_FLOWER)
    box(head, -4, -3, -3, -2, 43, 46, OILSKIN_LIGHT)
    eyes = {}
    front = front_of(head)
    for i, k0, k1 in ((-4, 35, 37), (-3, 35, 37), (-2, 35, 37), (2, 36, 37), (3, 36, 37)):
        for k in range(k0, k1 + 1):
            head[(i, front[(i, k)], k)] = MUD_DARK
            eyes[(i, front[(i, k)] - 1, k)] = EYE
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    arm = {}
    bark = lambda i, j, k: BARK_DARK if (i + j + k) % 4 == 0 else (BARK_MID if (j + k) % 3 else BARK_LIGHT)
    tube(arm, [(8.5, 0, 28, 2.6), (12, -5, 24, 2.1), (11, -13, 26, 1.8)], bark)
    for i, j, k in ((8, -19, 29), (11, -21, 26), (14, -19, 28), (10, -18, 22)):
        tube(arm, [(11, -13, 26, 1.2), (i, j, k, .8)], bark)
    hang(arm, 12, -6, 22, 8, SWAMP_LIGHT)
    hang(arm, 11, -10, 23, 5, LILY)
    both(parts, "Arm", arm, (8.5, 0, 28))
    return parts


def leech():
    """A giant leech: a ringed body and a round mouth full of teeth."""
    def ringed(axis_j):
        def fn(i, j, k):
            if k < 3:
                return LEECH_BELLY
            if j % 4 == 0:
                return LEECH_DARK
            return CLAW_MID if abs(i + .5) > 2 and abs(i + .5) < 3.2 and k > axis_j else (LEECH_LIGHT if k < 7 else LEECH_MID)
        return fn

    body = {}
    tube(body, [(0, -7, 7, 6), (0, 0, 8, 6.4), (0, 7, 6.6, 5.6)], ringed(10))
    head = {}
    tube(head, [(0, -7, 8, 5.6), (0, -12, 12, 5), (0, -16, 14, 5.4)], ringed(13))
    for r, j in ((7, -21), (7, -22)):  # sucker
        ring_y(head, (0, 14), 0, r, j, j, LEECH_LIGHT)
    ring_y(head, (0, 14), 0, 5.2, -23, -22, MOUTH)
    ring_y(head, (0, 14), 5.2, 7.2, -24, -22, LEECH_BELLY)
    ring_y(head, (0, 14), 0, 2, -23, -23, LEECH_LIGHT)
    for n in range(10):  # rings of teeth
        a = n * math.tau / 10
        i, k = math.floor(math.cos(a) * 4.7), math.floor(14 + math.sin(a) * 4.7)
        box(head, i, i, -25, -23, k, k, BONE)
        if n % 2:
            i, k = math.floor(math.cos(a) * 3), math.floor(14 + math.sin(a) * 3)
            box(head, i, i, -24, -23, k, k, BONE)
    eyes = {}
    for s in (-1, 1):
        for i, j in ((1, -18), (3, -14)):
            top = max(k for (a, b, k) in head if a == i and b == j)
            for a in (i, i + 1):
                x = a if s > 0 else -a - 1
                box(eyes, x, x, j, j + 1, top, top + 1, EYE)
    for p in eyes:
        head.pop(p, None)
    tail = {}
    tube(tail, [(0, 7, 6.6, 5.4), (0, 14, 5, 4.2), (0, 21, 4, 2.6)], ringed(8))
    ring_y(tail, (0, 4), 0, 4, 23, 24, LEECH_BELLY)
    return {"Body": (body, (0, 0, 6)), "Head": (head, (0, -7, 8)), "Eyes": (eyes, (0, -7, 8)), "Tail": (tail, (0, 7, 6))}


ROLES = [
    ("BeachCrab", beach_crab, VOXEL), ("ScallopCrab", scallop_crab, VOXEL), ("BoatCrabGiant", boat_crab_giant, BIG),
    ("Seagull", seagull, VOXEL), ("ZombieFisher", zombie_fisher, VOXEL), ("NetThrower", net_thrower, VOXEL),
    ("SwampZombie", swamp_zombie, VOXEL), ("Leech", leech, VOXEL),
]
