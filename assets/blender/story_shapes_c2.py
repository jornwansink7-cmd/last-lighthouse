# The enemies of Story stages 13-14: the lava coast and the misty islands. See story_shapes_c1.py.
import math

import voxel_kit as kit
from story_shapes_a1 import crab_legs, ring_y
from theme_shapes_a import both
from theme_shapes_a2 import disc
from voxel_kit import box, ellipsoid, front_of, hang, mirror, tube

globals().update(kit.COLORS)

VOXEL = 0.125
BIG = 0.375


# --- Stage 13: Lavakust --------------------------------------------------------------------------
def lava_salamander():
    """A fat fire salamander on its hind legs: black with burning blotches and an enormous mouth."""
    def skin(i, j, k):
        n = math.sin(i * .55 + k * .35) + math.sin(j * .6 - k * .4 + 1) + math.sin((i + j) * .3 + 2)
        if n > 1.15:
            return SALA_YELLOW if n > 1.7 else SALA_ORANGE
        return SALA_LIGHT if (i * 3 + j * 5 + k * 7) % 13 == 0 else SALA_BLACK

    parts = {}
    leg = {}
    tube(leg, [(5, 1, 10, 3.6), (6, -1, 5, 2.8), (6, 0, 2, 2.4)], skin)
    box(leg, 3, 8, -5, 2, 0, 1, SALA_ORANGE)
    for i in (2, 4, 6, 8):
        ellipsoid(leg, (i + .5, -7, .6), (1.2, 2, 1), lambda a, b, c: SALA_YELLOW)
    both(parts, "Leg", leg, (5, 0, 10))
    torso = {}
    ellipsoid(torso, (0, 0, 18), (8.5, 7, 10), lambda i, j, k: SALA_BELLY if j < -3 and abs(i + .5) < 6 else skin(i, j, k))
    front = front_of(torso)
    for k in range(11, 27, 3):
        for i in range(-5, 5):
            if (i, k) in front and front[(i, k)] < -3:
                torso[(i, front[(i, k)], k)] = SALA_ORANGE
    for k in range(12, 29, 3):  # glowing ridge on its back
        back = max((j for (i, j, c) in torso if i == 0 and c == k), default=None)
        if back is not None:
            box(torso, -1, 0, back, back + 3, k, k + 1, MAGMA_GLOW)
    parts["Torso"] = (torso, (0, 0, 12))
    head = {}
    ellipsoid(head, (0, -4, 33), (10, 8, 5.6), skin)  # broad, flat head
    box(head, -8, 7, -12, -4, 27, 29, lambda i, j, k: SALA_BELLY if k < 29 else TONGUE)  # jaw
    for i in range(-9, 9):  # wide open mouth
        for j in range(-12, -3):
            for k in (30, 31):
                if (i, j, k) in head:
                    del head[(i, j, k)]
        box(head, i, i, -3, -3, 30, 31, MOUTH)
        if abs(i + .5) < 8 and i % 2:
            head[(i, -11, 30)] = BONE
            head[(i, -10, 31)] = BONE
    tube(head, [(0, -8, 30, 1.4), (1, -15, 30, 1.3), (2, -18, 27, 1.2), (2, -18, 24, 1.8)], lambda i, j, k: TONGUE)
    eyes = {}
    for s in (-1, 1):  # eyes on top of the head
        ellipsoid(head, (6 * s, -5, 38), (3.2, 3, 3), skin)
        ellipsoid(eyes, (6 * s, -8, 38.5), (2, 1.4, 2), lambda i, j, k: EYE)
        for n in range(3):  # gills like flames
            tube(head, [(8 * s, 0, 33, 1.2), ((12 + n) * s, 2, 32 + n * 3, 1), ((13 + n) * s, 3, 35 + n * 3.4, .8)], lambda i, j, k: MAGMA_GLOW if k > 34 + n * 2 else SALA_BELLY)
    for p in eyes:
        head.pop(p, None)
    parts["Head"] = (head, (0, -1, 28))
    parts["Eyes"] = (eyes, (0, -1, 28))
    arm = {}
    tube(arm, [(8, -1, 23, 2.6), (11, -5, 20, 2.2), (10, -12, 21, 2)], skin)
    for i in (7, 9, 11, 13):
        box(arm, i, i, -17, -13, 20, 21, SALA_ORANGE)
        box(arm, i, i, -19, -18, 20, 21, SALA_YELLOW)
    both(parts, "Arm", arm, (8, 0, 23))
    tail = {}
    tube(tail, [(0, 5, 12, 4.4), (0, 11, 7, 3.8), (2, 17, 4, 3), (5, 23, 3, 2.2), (6, 28, 5, 1.3)], skin)
    parts["Tail"] = (tail, (0, 5, 12))
    return parts


def glow_crab():
    """A hermit crab that lives in a little volcano."""
    crust = lambda i, j, k: GLOWCRAB_DARK if (i * 5 + j * 3 + k * 7) % 11 == 0 else (GLOWCRAB_LIGHT if k > 8 and (i + j) % 3 == 0 else GLOWCRAB_MID)
    rock = lambda i, j, k: BASALT_DARK if (i * 5 + j * 3 + k * 7) % 9 < 2 else (BASALT_LIGHT if (i + j * 2 + k * 3) % 8 == 0 else BASALT_MID)
    body = {}
    ellipsoid(body, (0, -5, 8), (6, 6, 4), crust)
    for k in range(6, 24):  # the cone
        t = (k - 6) / 17
        r = 10 - 6.2 * t ** .8
        for i in range(-11, 11):
            for j in range(-8, 15):
                a = math.atan2(j + .5 - 4, i + .5)
                d = math.hypot(i + .5, j + .5 - 4)
                edge = r + math.sin(a * 5 + k * .3) * .8
                if d < edge and not (k > 20 and d < r - 1.8):
                    flow = (a * 3 + math.sin(k * .5) * .6) % (math.tau / 1.5) < .55 and d > edge - 1.6
                    body[(i, j, k)] = MAGMA_GLOW if flow or (k == 20 and d < r - 1.6) else rock(i, j, k)
    for i, j, k, r in ((0, 4, 21, 2.6), (1, 4, 25, 1.4), (-1, 5, 28, 1)):  # spitting lava
        ellipsoid(body, (i, j, k), (r, r, r), lambda a, b, c: MAGMA_GLOW)
    for i in (-4, -2, 1, 3):  # mouth parts
        hang(body, i, -11, 7, 3, GLOWCRAB_LIGHT)
    box(body, -3, 2, -10, -10, 6, 8, MOUTH)
    for s in (-1, 1):  # feelers
        tube(body, [(1.5 * s, -10, 10, .8), (3 * s, -15, 15, .7), (6 * s, -18, 17, .7)], lambda i, j, k: GLOWCRAB_LIGHT)
        tube(body, [(3 * s, -8, 11, 1), (4 * s, -10, 15, 1)], crust)
    eyes = {}
    for s in (-1, 1):
        ellipsoid(eyes, (4 * s, -11, 16.5), (2, 2, 2), lambda i, j, k: EYE)
    for p in eyes:
        body.pop(p, None)
    parts = {"Body": (body, (0, 0, 8)), "Eyes": (eyes, (0, 0, 8))}
    crab_legs(parts, (5, 7), (12, 12), (16, 0), (-5, 0, 5), lambda i, j, k: CHAR if k < 2 else crust(i, j, k), 1.6)
    for s, size in ((1, 1), (-1, 1.45)):  # one big claw
        claw = {}
        tube(claw, [(5 * s, -8, 8, 1.8), (9 * s, -12, 8, 1.8), (8 * s, -15, 9, 2)], crust)
        c = (8 * s, -18, 10)
        ellipsoid(claw, c, (2.6 * size, 3.6 * size, 3 * size), crust)
        tube(claw, [(c[0], c[1] - 2 * size, c[2] + 1.6 * size, 1.5 * size), (c[0], c[1] - 6 * size, c[2] + 2.6 * size, .9 * size), (c[0], c[1] - 8 * size, c[2] + 1 * size, .7)], lambda i, j, k: GLOWCRAB_LIGHT)
        tube(claw, [(c[0], c[1] - 2 * size, c[2] - 1.4 * size, 1.4 * size), (c[0], c[1] - 7 * size, c[2] - .8 * size, .8)], lambda i, j, k: CHAR)
        parts["LeftClaw" if s > 0 else "RightClaw"] = (claw, (5 * s, -8, 8))
    return parts


def volcano_turtle_giant():
    """An ancient tortoise that carries a live volcano on its back."""
    skin = lambda i, j, k: TORT_DARK if (i // 2 * 5 + j // 2 * 3 + k // 2 * 7) % 8 == 0 else (TORT_LIGHT if (i + j * 2 + k * 3) % 7 == 0 else TORT_MID)
    rock = lambda i, j, k: BASALT_DARK if (i // 2 * 5 + j // 2 * 3 + k // 2 * 7) % 7 == 0 else (BASALT_LIGHT if (i // 2 + j // 2 * 2 + k // 2 * 3) % 6 == 0 else BASALT_MID)
    body = {}
    ellipsoid(body, (0, 3, 12), (12.5, 14.5, 4), lambda i, j, k: TORT_LIGHT if k < 12 else skin(i, j, k), lambda i, j, k: k < 14)
    for n in range(48):  # rim of the shell
        a = n * math.tau / 48
        ellipsoid(body, (math.cos(a) * 14, 3 + math.sin(a) * 15.5, 14), (2, 2, 1.8), lambda i, j, k, n=n: BASALT_LIGHT if n % 4 < 2 else BASALT_DARK)
    for k in range(14, 37):  # the mountain
        t = (k - 14) / 22
        rx, ry = 14 - 9.5 * t ** .75, 15.5 - 11 * t ** .75
        for i in range(-16, 16):
            for j in range(-14, 21):
                a = math.atan2((j + .5 - 3) / ry, (i + .5) / rx)
                d = math.hypot((i + .5) / rx, (j + .5 - 3) / ry) + math.sin(a * 6 + k * .25) * .06
                if d > 1 or (k > 32 and d < .55):
                    continue
                stream = min(abs((a - c - math.sin(k * .35) * .16 + math.pi) % math.tau - math.pi) for c in (-1.45, -.3, .9, 2.1, 3.4))
                body[(i, j, k)] = MAGMA_GLOW if (stream < .13 and d > .82) or (k == 32 and d < .6) else (MOSS if k < 18 and (i * 3 + j * 5 + k) % 7 == 0 else rock(i, j, k))
    for i, j, k, r in ((0, 3, 35, 2.4), (1, 2, 40, 1.8), (-2, 4, 43, 1.4), (2, 5, 46, 1.1)):  # eruption
        ellipsoid(body, (i, j, k), (r, r, r), lambda a, b, c: MAGMA_GLOW)
    for i, j, h in ((-11, 8, 6), (11, 2, 5), (-12, -2, 5)):  # dead trees on the slopes
        tube(body, [(i, j, 17, 1), (i, j, 17 + h, .8)], lambda a, b, c: CHAR)
        tube(body, [(i, j, 15 + h, .8), (i + 2, j, 18 + h, .7)], lambda a, b, c: CHAR)
    head = {}
    tube(head, [(0, -10, 13, 4.4), (0, -15, 16, 4), (0, -18, 17, 4)], skin)
    ellipsoid(head, (0, -19, 18), (5.4, 5, 4.6), skin)
    box(head, -3, 2, -25, -20, 17, 20, lambda i, j, k: TORT_LIGHT if k < 19 else skin(i, j, k))  # beak
    box(head, -2, 1, -25, -25, 15, 16, BONE)
    box(head, -3, 2, -23, -18, 13, 14, TORT_LIGHT)
    box(head, -2, 1, -22, -18, 15, 16, MOUTH)
    for i in (-5, -3, 2, 4):  # beard of stone
        hang(head, i, -17, 13, 2 + abs(i) % 3, BASALT_LIGHT)
    for s in (-1, 1):  # horned brows
        x = 2 if s > 0 else -6
        box(head, x, x + 3, -24, -18, 21, 22, BASALT_MID)
        tube(head, [(5 * s, -18, 21, 1.6), (7 * s, -15, 24, 1.2), (8 * s, -12, 25, .8)], lambda i, j, k: BASALT_DARK)
    eyes = {}
    for s in (-1, 1):
        x = 3 if s > 0 else -5
        box(eyes, x, x + 1, -25, -24, 19, 20, EYE)
        box(head, x, x + 1, -23, -18, 18, 20, BASALT_DARK)
    parts = {"Body": (body, (0, 2, 14)), "Head": (head, (0, -10, 14)), "Eyes": (eyes, (0, -10, 14))}
    for name, j, jj in (("FrontLeg", -7, -10), ("BackLeg", 12, 13)):
        leg = {}
        tube(leg, [(9, j, 12, 4.4), (11, jj, 6, 4), (11, jj, 2, 4)], skin)
        box(leg, 7, 14, jj - 4, jj + 3, 0, 2, skin)
        for i in (7, 10, 13):
            box(leg, i, i + 1, jj - 6, jj - 5, 0, 1, BASALT_LIGHT)
        both(parts, name, leg, (9, j, 12))
    tail = {}
    tube(tail, [(0, 17, 12, 2.8), (0, 22, 9, 2), (0, 25, 6, 1)], skin)
    parts["Tail"] = (tail, (0, 17, 12))
    return parts


# --- Stage 14: Mistarchipel ----------------------------------------------------------------------
def mist(i, j, k):
    n = math.sin(i * .5 + k * .22) + math.sin(j * .5 - k * .3)
    return MIST_LIGHT if n > .7 else (MIST_MID if n > -.6 else MIST_DARK)


def mist_ghost():
    """A tall shape of fog with antlers of driftwood, a wooden mask and arms that reach the ground."""
    wood = lambda i, j, k: DRIFT_DARK if (i * 3 + j * 5 + k) % 7 == 0 else (DRIFT_LIGHT if (i + k) % 4 == 0 else DRIFT_MID)
    parts = {}
    torso = {}
    for k in range(0, 38):  # robe of mist, wide and ragged at the bottom
        t = k / 37
        r = 8.4 - 3.6 * t + (1.5 if 30 < k < 36 else 0)
        for i in range(-12, 12):
            for j in range(-12, 12):
                a = math.atan2(j + .5, i + .5)
                d = math.hypot(i + .5, (j + .5) * 1.25) - math.sin(a * 7 + k * .12) * .7
                cut = (math.sin(a * 4 + 1) + math.sin(a * 9)) * 3 + 5
                if d < r and k > cut and (d > r - 2.4 or k > 14):
                    torso[(i, j, k)] = MIST_DEEP if d < r - 1.4 and k < 14 else mist(i, j, k)
    for n in range(5):  # ropes with things from the sea
        a = math.pi + .5 + n * .55
        tube(torso, [(math.cos(a) * 6.5, math.sin(a) * 6, 30 - n % 2 * 3, .8), (math.cos(a + .4) * 7.4, math.sin(a + .4) * 6.6, 25 - n % 2 * 3, .8)], lambda i, j, k: ROPE)
    ellipsoid(torso, (2, -7, 24), (1.8, 1.2, 1.8), lambda i, j, k: BONE)
    ellipsoid(torso, (-3, -7, 20), (1.6, 1.2, 2), lambda i, j, k: KELP_LIGHT)
    parts["Torso"] = (torso, (0, 0, 16))
    head = {}
    ellipsoid(head, (0, 0, 41), (6, 5.6, 6.4), mist)
    for i in range(-4, 4):  # mask of bleached wood
        for k in range(34, 47):
            w = 4 if k > 39 else 4 - (39 - k) * .55
            if abs(i + .5) < w + .6:
                box(head, i, i, -8, -6, k, k, MASK if (i * 5 + k * 3) % 9 else MASK_DARK)
    for s in (-1, 1):
        x = 1 if s > 0 else -3
        box(head, x, x + 1, -8, -7, 40, 43, MOUTH)  # hollow eyes
        box(head, x, x + 1, -9, -9, 44, 44, DRIFT_DARK)
        for tip in (((4, 0, 45), (8, 1, 50), (7, 1, 55), (10, 2, 59)), ((7, 1, 51), (12, 0, 53), (14, 0, 57)), ((7, 1, 55), (4, 1, 58), (4, 1, 61))):  # antlers
            tube(head, [(a * s, b, c, 1.2 - n * .15) for n, (a, b, c) in enumerate(tip)], wood)
        for i, j, k, n in ((12, 0, 52, 6), (8, 1, 49, 4), (10, 2, 57, 3)):
            hang(head, i if s > 0 else -i - 1, j, k, n, KELP_LIGHT if n > 4 else KELP_DARK)
    for k in range(36, 39):  # cracked mouth
        box(head, -1, 0, -8, -7, k, k, MOUTH)
    eyes = {}
    for i in (-3, -2, 1, 2):
        box(eyes, i, i, -9, -9, 41, 42, EYE)
    parts["Head"] = (head, (0, 0, 35))
    parts["Eyes"] = (eyes, (0, 0, 35))
    arm = {}
    tube(arm, [(7, 0, 33, 2.4), (11, -2, 24, 1.9), (11, -6, 14, 1.7)], mist)
    for i in range(8, 14):
        hang(arm, i, -2 - i % 2, 22, 4 + (i * 5) % 6, MIST_MID)  # sleeve
    for d in (-3, -1, 1, 3):  # twig fingers
        tube(arm, [(11, -6, 14, 1), (11 + d, -9, 10, .8), (11 + d * 1.2, -10, 5 + abs(d), .7)], wood)
    both(parts, "Arm", arm, (7, 0, 33))
    return parts


def mist_horse():
    """A water horse made of fog: bones shine through and kelp hangs from its mane."""
    hide = lambda i, j, k: KELP_DARK if (i * 5 + j * 3 + k * 7) % 19 == 0 else mist(i, j, k)
    body = {}
    tube(body, [(0, 9, 21, 5), (0, 2, 20, 4.6), (0, -5, 21, 5.2)], hide)
    for j in range(-4, 8, 3):  # ribs
        for k in range(15, 24):
            xs = [i for (i, b, c) in body if b == j and c == k]
            if xs:
                body[(max(xs), j, k)] = body[(min(xs), j, k)] = MASK
                for jj in (j + 1,):
                    ys = [i for (i, b, c) in body if b == jj and c == k]
                    if ys:
                        body[(max(ys), jj, k)] = body[(min(ys), jj, k)] = MIST_DEEP
    for j in range(-8, 12, 2):  # mist that drips off its belly
        for i in (-3, 0, 2):
            low = min((k for (a, b, k) in body if a == i and b == j), default=None)
            if low:
                hang(body, i, j, low - 1, 1 + (i * i + j * 3) % 4, MIST_DARK)
    ellipsoid(body, (0, -9, 20), (2, 2, 2.4), lambda i, j, k: MIST_GLOW)  # a light in its chest
    head = {}
    tube(head, [(0, -7, 23, 4.2), (0, -11, 30, 3.4), (0, -13, 35, 3.2)], hide)
    tube(head, [(0, -13, 36, 3.4), (0, -18, 33, 2.8), (0, -23, 29, 2.2)], lambda i, j, k: MASK if j < -14 and k > 28 + (-j - 20) * -.4 else hide(i, j, k))
    box(head, -2, 1, -23, -15, 25, 26, MASK_DARK)  # open jaw
    for j in range(-23, -17, 2):
        box(head, -2, -2, j, j, 27, 27, BONE), box(head, 1, 1, j, j, 27, 27, BONE)
    for i in (-2, 1):
        box(head, i, i, -26, -25, 29, 30, MOUTH)
    for s in (-1, 1):
        tube(head, [(2 * s, -12, 38, 1.2), (3 * s, -11, 42, .8)], lambda i, j, k: MIST_DARK)
    for n in range(12):  # mane of kelp and fog
        t = n / 11
        j, k = -10 + t * 8, 39 - t * 15
        for i in (-1, 0):
            tube(head, [(i, j, k, 1), (i + (3 if n % 2 else -3), j + 4, k - 1, .9), (i + (4 if n % 2 else -4), j + 6, k - 6 - n % 3, .7)], lambda a, b, c, n=n: (KELP_LIGHT, MIST_LIGHT, KELP_DARK, MIST_MID)[n % 4])
    eyes = {}
    for s in (-1, 1):
        box(head, 2 if s > 0 else -4, 3 if s > 0 else -3, -18, -15, 34, 36, MOUTH)
        box(eyes, 3 if s > 0 else -5, 4 if s > 0 else -4, -19, -17, 34, 36, EYE)
    for p in eyes:
        head.pop(p, None)
    parts = {"Body": (body, (0, 0, 20)), "Head": (head, (0, -6, 23)), "Eyes": (eyes, (0, -6, 23))}
    for name, pts in (("FrontLeg", [(3.5, -6, 19, 2.4), (3.5, -8, 11, 1.5), (3.5, -6, 4, 1.2)]), ("BackLeg", [(3.5, 9, 20, 3), (3.5, 8, 12, 1.7), (3.5, 12, 8, 1.3), (3.5, 11, 3, 1.2)])):
        leg = {}
        tube(leg, pts, hide)
        j = pts[-1][1]
        box(leg, 2, 4, j - 2, j + 1, 0, 2, DRIFT_DARK)
        for i, b, n in ((1, 1, 3), (5, 2, 4), (3, 3, 5)):  # fetlocks of mist
            hang(leg, i, j + b, 6, n, MIST_LIGHT)
        both(parts, name, leg, pts[0][:3])
    tail = {}
    for n in range(6):
        x = -2.5 + n
        tube(tail, [(0, 13, 23, 1.4), (x, 18, 20, 1.2), (x * 1.4, 21, 13, 1), (x * 1.6, 22 + n % 2, 7 - n % 3, .8)], lambda i, j, k, n=n: (MIST_LIGHT, KELP_LIGHT, MIST_MID)[n % 3])
    parts["Tail"] = (tail, (0, 13, 23))
    return parts


def mist_widow():
    """A floating veil with three faces; a lantern swings from one of its pale hands."""
    def veil(i, j, k):
        n = math.sin(math.atan2(j, i) * 8 + k * .1)
        return VEIL_LIGHT if n > .3 else (VEIL_MID if n > -.5 else VEIL_DARK)

    body = {}
    for k in range(2, 36):
        t = (k - 2) / 33
        r = 3 + 6 * math.sin(min(1, t * 1.25) * math.pi / 2) if k < 28 else 9 * math.sqrt(max(0, 1 - ((k - 28) / 8) ** 2))
        for i in range(-12, 12):
            for j in range(-12, 16):
                y = j + .5 - (1 - t) * 8  # trails behind
                a = math.atan2(y, i + .5)
                d = math.hypot(i + .5, y) - math.sin(a * 8 + k * .1) * .6
                cut = 8 + (math.sin(a * 3 + 2) + math.sin(a * 7)) * 3.4
                if d < r and k > cut and (d > r - 2.2 or k > 26):
                    body[(i, j, k)] = veil(i, y, k)
    front = front_of(body)
    for x, turn in ((0, 0), (-1, -1), (1, 1)):  # faces: one ahead, one on each side
        for i in range(-3, 3):
            for k in range(17, 29):
                w = 3 if k > 21 else 3 - (21 - k) * .5
                if abs(i + .5) > w:
                    continue
                c = MASK if (i * 5 + k * 3) % 11 else MASK_DARK
                hollow = (k in (24, 25) and i in (-3, -2, 1, 2)) or (k in (19, 20) and i in (-1, 0))
                if turn == 0:
                    box(body, i, i, -11, -8, k, k, c)
                    if hollow:
                        body[(i, -11, k)] = MOUTH
                else:
                    edge = 10 if turn > 0 else -11
                    box(body, min(edge, edge - 2 * turn), max(edge, edge - 2 * turn), i, i, k, k, c)
                    if hollow:
                        body[(edge, i, k)] = MOUTH
    for n in range(14):  # wreath of dead coral
        a = n * math.tau / 14
        tube(body, [(math.cos(a) * 7, math.sin(a) * 7, 31, 1.2), (math.cos(a) * 9, math.sin(a) * 9, 35 + n % 3 * 2, .9)], lambda i, j, k: DRIFT_LIGHT if k > 33 else DRIFT_MID)
    eyes = {}
    for i in (-3, -2, 1, 2):
        box(eyes, i, i, -12, -12, 24, 25, EYE)
    parts = {"Body": (body, (0, 0, 20)), "Eyes": (eyes, (0, 0, 20))}
    left = {}
    tube(left, [(9, -2, 20, 1.6), (13, -7, 17, 1.3), (13, -12, 19, 1.2)], lambda i, j, k: MASK if (i + j + k) % 5 else MASK_DARK)
    for d in (-2, 0, 2):
        tube(left, [(13, -12, 19, 1), (13 + d, -16, 20, .8), (13 + d, -18, 18, .7)], lambda i, j, k: MASK)
    for i in range(9, 14):
        hang(left, i, -4 - i % 3, 16, 3 + (i * 3) % 4, VEIL_MID)
    parts["LeftArm"] = (left, (9, -2, 20))
    right = {}
    tube(right, [(-9, -2, 20, 1.6), (-13, -7, 18, 1.3), (-13, -13, 21, 1.2)], lambda i, j, k: MASK if (i + j + k) % 5 else MASK_DARK)
    for i in range(-14, -9):
        hang(right, i, -4 - i % 3, 17, 3 + (i * i) % 4, VEIL_MID)
    box(right, -14, -13, -15, -14, 15, 20, STEEL_DARK)  # lantern
    box(right, -16, -11, -17, -12, 14, 15, STEEL_DARK)
    box(right, -15, -12, -16, -13, 8, 13, lambda i, j, k: MIST_GLOW)
    for i in (-16, -11):
        for j in (-17, -12):
            box(right, i, i, j, j, 7, 14, STEEL_DARK)
    box(right, -16, -11, -17, -12, 6, 7, STEEL_DARK)
    parts["RightArm"] = (right, (-9, -2, 20))
    return parts


ROLES = [
    ("LavaSalamander", lava_salamander, VOXEL), ("GlowCrab", glow_crab, VOXEL), ("VolcanoTurtleGiant", volcano_turtle_giant, BIG),
    ("MistGhost", mist_ghost, VOXEL), ("MistHorse", mist_horse, VOXEL), ("MistWidow", mist_widow, VOXEL),
]
