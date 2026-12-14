# The bosses of Defense locations 3-5: the Kraterwurm, the IJsmammoet and the Kraken. See boss_shapes_a1.py.
import math

import voxel_kit as kit
from boss_shapes_a1 import VOXEL, membrane, mottle
from story_shapes_a1 import ring_y
from theme_shapes_a import both
from voxel_kit import box, crystal, ellipsoid, hang, mirror, tube

globals().update(kit.COLORS)


# --- 3. De Kraterwurm ----------------------------------------------------------------------------
def crater_worm():
    """A worm as thick as a tower bursts out of the moon: a round maw with rings of teeth."""
    flesh = mottle(WORM_DARK, WORM_MID, WORM_LIGHT, 3.5)
    rock = mottle(REGOLITH_DARK, REGOLITH_MID, REGOLITH_LIGHT, 2.4)
    claw = lambda i, j, k: WORM_PLATE_DARK if (i + k) % 5 == 0 else WORM_PLATE

    def segments(vox, points, start=0):
        """Like tube, but in rings that overlap like armour."""
        n = start
        for a, b in zip(points, points[1:]):
            steps = math.ceil(math.dist(a[:3], b[:3]))
            for s in range(steps):
                i, j, k, r = (a[m] + (b[m] - a[m]) * s / steps for m in range(4))
                ring = n % 7
                r += (1.4, 1.2, .9, .6, .3, 0, -.7)[ring]
                ellipsoid(vox, (i, j, k), (r, r, 1.6 if ring else 1.2), (lambda a, b, c: WORM_GROOVE) if ring == 6 else flesh)
                n += 1
        return n
    parts = {}
    body = {}
    for n in range(26):  # crater rim of broken moon rock
        a = n * math.tau / 26
        r = 17 + math.sin(n * 2.3) * 2.5
        s = 3.4 + (n * 7 % 5) * .5
        ellipsoid(body, (math.cos(a) * r, 6 + math.sin(a) * r * .9, 1.5 + (n * 5 % 4) * .7), (s, s, s * 1.1), rock, lambda i, j, k: k >= 0)
    for n in range(14):
        a = n * math.tau / 14 + .2
        crystal(body, (math.cos(a) * 14, 6 + math.sin(a) * 13, 2), (math.cos(a) * (18 + n % 3), 6 + math.sin(a) * (17 + n % 3), 9 + (n * 3) % 6), 2.4, rock)
    for i in range(-17, 17):  # loose ground
        for j in range(-11, 23):
            if math.hypot(i + .5, (j - 5.5) * 1.1) < 17:
                box(body, i, i, j, j, 0, 1, rock)
    count = segments(body, [(0, 7, 1, 12.5), (0, 7, 14, 12), (0, 5, 24, 11.5), (0, 3, 30, 11)])
    for k in range(6, 30, 7):  # armour plates on its back
        box(body, -5, 4, 17 - k // 12, 20 - k // 12, k, k + 4, claw)
        tube(body, [(0, 19, k + 3, 2), (0, 24, k + 6, .9)], claw)
    parts["Body"] = (body, (0, 6, 4))
    neck = {}
    segments(neck, [(0, 3, 30, 11), (0, 0, 38, 10.6), (0, -3, 45, 10.4), (0, -6, 50, 10.4)], count)
    for k in (33, 40, 47):
        tube(neck, [(0, 12 - (k - 33) * .3, k, 2.4), (0, 18 - (k - 33) * .3, k + 5, .9)], claw)
    vent = {}
    ellipsoid(vent, (8, -8.5, 35), (3.2, 3, 3.8), lambda i, j, k: WORM_GLOW)
    for s in (-1, 1):
        ring_y(neck, (8 * s, 35), 3, 4.6, -9, -5, lambda i, j, k: GUM_DARK)
    for p in [*vent, *mirror(vent)]:
        neck.pop(p, None)
    parts["Neck"] = (neck, (0, 3, 30))
    parts["LeftVent"] = (vent, (0, 3, 30))
    parts["RightVent"] = (mirror(vent), (0, 3, 30))
    head = {}
    c = (0, 54)
    for j in range(-22, 2):  # a hollow barrel that widens towards the maw
        t = (2 - j) / 24
        outer = 9.5 + 4.5 * math.sin(t * 1.9) ** 1.2
        inner = outer - 2.6 if j < -10 else 0
        ring_y(head, c, inner, outer, j, j, lambda i, jj, k, j=j: GUM if j == -22 else (WORM_GROOVE if j % 6 == 0 else flesh(i, jj, k)))
    ellipsoid(head, (0, 1, 54), (9.5, 7, 9.5), flesh, lambda i, j, k: j > 1)  # round back
    ring_y(head, c, 4.5, 11, -11, -10, lambda i, j, k: GUM_DARK)
    for j, r, count, long in ((-21, 11.6, 18, 3.4), (-18, 10.8, 14, 3), (-15, 10, 12, 2.4)):  # rings of teeth
        for n in range(count):
            a = (n + (j % 2) * .5) * math.tau / count
            ca, sa = math.cos(a), math.sin(a)
            tube(head, [(ca * r, j, 54 + sa * r, 1.3), (ca * (r - long), j - 1.5, 54 + sa * (r - long), .7)], lambda i, jj, k: BONE)
    for n in range(4):  # hooked jaws around it
        a = math.pi / 4 + n * math.pi / 2
        ca, sa = math.cos(a), math.sin(a)
        tube(head, [(ca * 12, -12, 54 + sa * 12, 3), (ca * 17, -20, 54 + sa * 17, 2.4), (ca * 15, -28, 54 + sa * 15, 1.8), (ca * 10, -32, 54 + sa * 10, .9)], claw)
    for n in range(7):  # crest
        a = math.pi * (.15 + n * .7 / 6)
        tube(head, [(math.cos(a) * 12, -4, 54 + math.sin(a) * 12, 2), (math.cos(a) * 18, 3, 54 + math.sin(a) * 18, .9)], claw)
    core = {}
    ring_y(core, c, 0, 6, -15, -10, WORM_GLOW)
    for p in core:
        head.pop(p, None)
    eyes = {}
    for a in (.35, .85, 1.35, math.pi - 1.35, math.pi - .85, math.pi - .35):  # a crown of small eyes
        ellipsoid(eyes, (math.cos(a) * 13.4, -18, 54 + math.sin(a) * 13.4), (1.7, 1.7, 1.7), lambda i, j, k: EYE)
    for p in eyes:
        head.pop(p, None)
    parts["Head"] = (head, (0, -4, 50))
    parts["Core"] = (core, (0, -4, 50))
    parts["Eyes"] = (eyes, (0, -4, 50))
    arm = {}  # scythes it pulls itself forward with
    tube(arm, [(10, 2, 26, 3.6), (19, -2, 33, 3), (24, -6, 36, 3)], claw)
    tube(arm, [(24, -6, 36, 3), (27, -12, 26, 2.6), (25, -16, 14, 2), (21, -18, 4, .9)], lambda i, j, k: BONE if k < 14 else claw(i, j, k))
    for n in range(4):
        tube(arm, [(27 - n * .3, -10 - n, 28 - n * 4, 1.4), (30 - n * .3, -11 - n, 26 - n * 4, .8)], lambda i, j, k: BONE)
    both(parts, "Arm", arm, (10, 2, 26))
    tail = {}  # comes up out of the ground behind it
    segments(tail, [(14, 24, 0, 6), (18, 30, 12, 5.6), (14, 34, 24, 4.6), (6, 34, 33, 3.6), (0, 30, 37, 2.6)])
    tube(tail, [(0, 30, 37, 2.6), (-5, 25, 39, 2), (-9, 20, 37, .9)], lambda i, j, k: BONE)
    for n in range(8):
        a = n * math.tau / 8
        ellipsoid(tail, (14 + math.cos(a) * 7, 24 + math.sin(a) * 7, 1), (3, 3, 2.6), rock)
    for p in [p for p in tail if p[2] < 0]:
        del tail[p]
    for p in [p for p in body if p[2] < 0]:
        del body[p]
    parts["Tail"] = (tail, (14, 24, 0))
    return parts


# --- 4. De IJsmammoet ----------------------------------------------------------------------------
def ice_mammoth():
    """A shaggy mammoth with tusks of ice; a ship froze onto its back long ago."""
    tufts = (MAMMOTH_DARK, MAMMOTH_MID, MAMMOTH_MID, MAMMOTH_LIGHT, MAMMOTH_MID)
    fur = lambda i, j, k: tufts[(i // 2 * 3 + j // 2 * 7 + (k + (i // 2 * 5 + j // 2 * 3) % 7) // 7 * 4) % 5]
    ice = lambda i, j, k: ICE_LIGHT if (i + j * 2 + k) // 3 % 4 == 0 else (ICE_DARK if (i - j + k) // 3 % 7 == 0 else ICE_MID)
    parts = {}
    body = {}
    tube(body, [(0, 23, 25, 10.5), (0, 12, 28, 13), (0, -2, 31, 14), (0, -8, 31, 12.5)], fur)
    fringe = []
    for i in range(-14, 14):  # fringe of long hair
        for j in range(-18, 33):
            low = min((k for k in range(10, 34) if (i, j, k) in body), default=None)
            if low is not None and low < 25 and (i * 7 + j * 5) % 3 != 1:
                fringe.append((i, j, low - 1))
    for i, j, k in fringe:
        hang(body, i, j, k, 2 + (i * 5 + j * 11) % 6, MAMMOTH_DARK if (i + j) % 4 else MAMMOTH_MID)
    for (i, j, k) in [p for p in body if p[2] > 34 and (p[0], p[1], p[2] + 1) not in body]:  # snow
        if math.sin(i * .5) + math.sin(j * .4) > -.6:
            body[(i, j, k)] = SNOW
    for j in range(-8, 30):  # block of ice the ship is stuck in
        w = 9 - abs(j - 10) * .22
        for i in range(-10, 10):
            if abs(i + .5) < w + math.sin(j * .9 + i) * 1.2:
                box(body, i, i, j, j, 38, 44 + int(math.sin(i * .8 + j * .6) * 1.6), ice)
    vent = {}
    for dx, dz, h, w in ((0, 0, 9, 2.6), (3, -2, 6, 1.9), (-3, -1, 6, 1.9)):
        crystal(vent, (11 + dx * .6, -14, 33 + dz), (14 + dx * 1.4, -20, 33 + dz + h * .7), w, lambda i, j, k: FROST_GLOW)
    for s in (-1, 1):
        for n in range(6):
            a = n * math.tau / 6
            ellipsoid(body, ((11 + math.cos(a) * 4.5) * s, -12.5, 33 + math.sin(a) * 4.5), (1.8, 2, 1.8), ice)
    for p in [*vent, *mirror(vent)]:
        body.pop(p, None)
    parts["Body"] = (body, (0, 8, 28))
    parts["LeftVent"] = (vent, (0, 8, 28))
    parts["RightVent"] = (mirror(vent), (0, 8, 28))
    ship = {}
    wood = lambda i, j, k: WOOD_DARK if k % 3 == 0 else (WOOD_LIGHT if (j // 7 + k // 3) % 3 == 0 else WOOD_MID)
    for j in range(-12, 34):  # hull, bow pointing forwards and up
        t = (j + 12) / 46
        half = 8.5 * min(1, (t * 3.4) ** .7) * (1 if t < .8 else 1 - (t - .8) * 1.2)
        keel = 43 + (6 * (1 - t / .3) ** 2 if t < .3 else 0)
        rail = 54 + (4 * (1 - t / .35) if t < .35 else 0) + (4 if t > .74 else 0)
        for k in range(round(keel), round(rail) + 1):
            w = half * min(1, .45 + (k - keel) * .09)
            if math.sin(j * .7) + math.sin(k * .9 + 1) > 1.72:
                continue  # holes
            for i in range(-10, 10):
                if w - 1.6 < abs(i + .5) <= w or (abs(i + .5) <= w and k in (round(keel), round(rail) - 4)):
                    ship[(i, j, k)] = wood(i, j, k) if k != round(rail) else WOOD_LIGHT
    tube(ship, [(0, -11, 56, 1.6), (0, -19, 61, 1.2), (0, -24, 64, .8)], lambda i, j, k: WOOD_MID)  # bowsprit
    for j, top, lean in ((3, 78, 1), (20, 68, -2)):
        tube(ship, [(0, j, 46, 1.6), (lean * 2, j + 1, top, 1.1)], lambda i, j, k: WOOD_MID)
        box(ship, -11, 11, j, j, top - 6, top - 5, WOOD_DARK)
        for i in range(-10, 11):  # frozen rags of sail
            for z in range(8 + int(math.sin(i * .9 + j) * 5 + math.sin(i * .31) * 3)):
                ship[(i, j - 1 - (z > 3) - (z > 8), top - 7 - z)] = SAIL_DARK if (z + i) % 6 == 0 else SAIL_LIGHT
            if i % 2:
                hang(ship, i, j, top - 7, 2 + (i * i) % 3, ICE_LIGHT)
    for (i, j, k) in [p for p in ship if (p[0], p[1], p[2] + 1) not in ship and (p[0] + p[1]) % 5]:
        ship[(i, j, k + 1)] = SNOW
    for j in range(-8, 30, 2):  # icicles along the rail
        for i in (-9, 8):
            if (i, j, 50) in ship or (i + (1 if i < 0 else -1), j, 50) in ship:
                hang(ship, i, j, 50, 3 + (j * 7) % 5, ICE_LIGHT)
    parts["Ship"] = (ship, (0, 8, 43))
    head = {}
    ellipsoid(head, (0, -20, 33), (9.5, 8, 10), fur)
    ellipsoid(head, (0, -19, 42), (7.5, 6.5, 7), fur)  # high dome
    ellipsoid(head, (0, -26, 29), (6, 4.5, 6.5), lambda i, j, k: MAMMOTH_SKIN)
    for i in range(-7, 7):
        hang(head, i, -19 - (i * 3) % 3, 24, 6 + (i * 7) % 5, MAMMOTH_DARK)  # beard
        for n in range(2):
            hang(head, i, -26 + abs(i) // 2 + n, 47 - abs(i) // 2, 4 + (i * 5) % 4, MAMMOTH_LIGHT if (i + n) % 3 else MAMMOTH_MID)
    for p in [p for p in head if p[2] > 44 and (p[0], p[1], p[2] + 1) not in head]:
        head[p] = SNOW
    for s in (-1, 1):  # tusks
        tube(head, [(6 * s, -24, 26, 3), (12 * s, -30, 19, 2.8), (15 * s, -38, 18, 2.4), (13 * s, -44, 24, 1.9), (8 * s, -46, 31, 1)], ice)
        ellipsoid(head, (6 * s, -24, 27), (3.6, 3.6, 3), lambda i, j, k: MAMMOTH_DARK)
        for n, (x, j, k) in enumerate(((13, -34, 16), (15, -39, 16), (14, -42, 20))):
            hang(head, round(x * s), j, k, 3 + n % 2, SNOW_SHADE)
        box(head, 3 if s > 0 else -8, 7 if s > 0 else -4, -28, -24, 37, 38, MAMMOTH_DARK)  # brow
    core = {}
    for x, z, h, w in ((0, 41, 11, 3.2), (4, 40, 7, 2.2), (-4, 40, 7, 2.2)):
        crystal(core, (x, -24, z), (x * 1.8, -32, z + h * .8), w, lambda i, j, k: FROST_GLOW)
    for p in core:
        head.pop(p, None)
    eyes = {}
    for s in (-1, 1):
        box(eyes, 4 if s > 0 else -7, 6 if s > 0 else -5, -29, -26, 34, 36, EYE)
    for p in eyes:
        head.pop(p, None)
    parts["Head"] = (head, (0, -14, 34))
    parts["Core"] = (core, (0, -14, 34))
    parts["Eyes"] = (eyes, (0, -14, 34))
    trunk = {}
    tube(trunk, [(0, -29, 29, 4.2), (0, -33, 20, 3.6), (0, -33, 11, 3), (0, -37, 6, 2.6), (0, -42, 8, 2.2), (0, -43, 12, 1.8)],
         lambda i, j, k: MAMMOTH_DARK if (k + j) % 4 == 0 else MAMMOTH_SKIN)
    parts["Trunk"] = (trunk, (0, -28, 30))
    ear = {}
    for i in range(8, 19):
        for k in range(24, 41):
            if ((i - 12) / 6.5) ** 2 + ((k - 33) / 8) ** 2 < 1:
                inner = ((i - 12) / 4.5) ** 2 + ((k - 33) / 6) ** 2 < 1
                box(ear, i, i, -17 + (i - 8) // 3, -15 + (i - 8) // 3, k, k, MAMMOTH_SKIN if inner else MAMMOTH_MID)
    for i in range(9, 18, 2):
        hang(ear, i, -15 + (i - 8) // 3, 27, 5 + i % 3, MAMMOTH_DARK)
    both(parts, "Ear", ear, (8, -16, 36))
    for name, j in (("FrontLeg", -7), ("BackLeg", 21)):
        leg = {}
        tube(leg, [(8, j, 24, 6.2), (9.5, j, 12, 5.4), (9.5, j, 4, 5.4)], fur)
        for p in [p for p in leg if p[2] < 0]:
            del leg[p]
        box(leg, 5, 13, j - 5, j + 4, 0, 2, MAMMOTH_DARK)
        for n in range(14):
            a = n * math.tau / 14
            hang(leg, round(9 + math.cos(a) * 6), round(j + math.sin(a) * 6), 12 + n % 3, 6 + n % 4, MAMMOTH_MID if n % 3 else MAMMOTH_LIGHT)
        for i in (6, 9, 12):
            box(leg, i - 1, i, j - 7, j - 5, 0, 2, ICE_LIGHT)
        both(parts, name, leg, (8, j, 24))
    tail = {}
    tube(tail, [(0, 32, 30, 2), (0, 37, 22, 1.6), (1, 38, 14, 2.4), (1, 38, 10, 1.6)], lambda i, j, k: MAMMOTH_DARK if k < 18 else MAMMOTH_MID)
    parts["Tail"] = (tail, (0, 32, 30))
    return parts


# --- 5. De Kraken --------------------------------------------------------------------------------
def tentacle(vox, points, side=(0, -1, 0)):
    """A tapering arm with pale suckers along `side`."""
    skin = mottle(KRAKEN_DARK, KRAKEN_MID, KRAKEN_LIGHT, 3)
    tube(vox, points, lambda i, j, k: KRAKEN_SPOT if (i // 2 * 7 + j // 2 * 5 + k // 2 * 3) % 23 == 0 else skin(i, j, k))
    travelled = 0.0
    for a, b in zip(points, points[1:]):
        length = math.dist(a[:3], b[:3])
        steps = math.ceil(length)
        for s in range(steps):
            before = int(travelled / 4)
            travelled += length / steps
            if int(travelled / 4) > before:
                i, j, k, r = (a[n] + (b[n] - a[n]) * s / steps for n in range(4))
                q = max(.9, r * .55)
                ellipsoid(vox, tuple(v + side[n] * r * .85 for n, v in enumerate((i, j, k))), (q, q, q), lambda a, b, c: SUCKER_LIGHT)


def kraken():
    """A giant octopus that walks on its arms and swings half a shipwreck."""
    skin = mottle(KRAKEN_DARK, KRAKEN_MID, KRAKEN_LIGHT, 4)
    hide = lambda i, j, k: KRAKEN_SPOT if (i // 2 * 7 + j // 2 * 5 + k // 2 * 3) % 19 == 0 else skin(i, j, k)
    parts = {}
    body = {}
    ellipsoid(body, (0, 2, 23), (13, 12, 10), hide)
    ellipsoid(body, (0, 4, 34), (13.5, 12, 12), hide)
    for (i, j, k) in [p for p in body if p[2] > 20 and (p[0] * 7 + p[1] * 5 + p[2] * 11) % 97 == 0]:  # barnacles
        ellipsoid(body, (i, j, k), (1.6, 1.6, 1.6), lambda a, b, c: BARNACLE)
    ellipsoid(body, (0, -9, 29), (9.5, 5, 9), lambda i, j, k: KRAKEN_DARK)  # socket of the big eye
    ellipsoid(body, (0, -11, 29), (7.6, 5.5, 7), lambda i, j, k: SUCKER_LIGHT)
    core = {}
    ellipsoid(core, (0, -13, 29), (5.6, 5, 5.4), lambda i, j, k: KRAKEN_GLOW)
    for p in core:
        body.pop(p, None)
    for k in range(25, 34):  # slit pupil
        front = min((j for j in range(-20, -8) if (0, j, k) in core), default=-17)
        for i in (-1, 0):
            core.pop((i, front, k), None)
            body[(i, front, k)] = MOUTH
    for i in range(-10, 10):  # heavy, angry eyelid
        z = round(35 - abs(i + .5) * .1 + (1.5 if abs(i + .5) > 5 else 0))
        box(body, i, i, -17 + abs(i) // 3, -10, z, z + 2, KRAKEN_DARK)
    tube(body, [(0, -10, 18, 3.4), (0, -15, 15, 2.6), (0, -17, 11, 1.2)], lambda i, j, k: DRAKE_DARK)  # beak
    tube(body, [(0, -9, 13, 2.6), (0, -13, 11, 1.4)], lambda i, j, k: DRAKE_MID)
    vent = {}
    ring_y(vent, (9, 18), 0, 3.4, -18, -15, KRAKEN_GLOW)
    for s in (-1, 1):  # two big suckers
        ring_y(body, (9 * s, 18), 3.3, 5.2, -18, -7, lambda i, j, k: SUCKER_LIGHT if j < -15 else SUCKER_DARK)
        ring_y(body, (9 * s, 18), 0, 3.3, -14, -7, lambda i, j, k: SUCKER_DARK)
    eyes = {}
    for s in (-1, 1):
        ellipsoid(body, (10.5 * s, -5.5, 40), (3.6, 3.4, 3.6), lambda i, j, k: KRAKEN_DARK)
        ellipsoid(eyes, (10 * s, -8, 39), (2.2, 2.4, 2.2), lambda i, j, k: EYE)
    for p in eyes:
        body.pop(p, None)
    parts["Body"] = (body, (0, 2, 20))
    parts["Core"] = (core, (0, 2, 20))
    parts["LeftVent"] = (vent, (0, 2, 20))
    parts["RightVent"] = (mirror(vent), (0, 2, 20))
    parts["Eyes"] = (eyes, (0, 2, 20))
    mantle = {}
    tube(mantle, [(0, 5, 40, 13), (0, 8, 50, 12), (0, 11, 59, 8.5), (0, 13, 66, 4.5), (0, 14, 71, 2)], hide)
    for p in [p for p in mantle if p[2] < 36]:
        del mantle[p]
    for s in (-1, 1):  # fins
        membrane(mantle, (7 * s, 10, 48), (24 * s, 14, 58), (2 * s, 13, 69), hide, thick=2)
        membrane(mantle, (7 * s, 10, 46), (24 * s, 14, 58), (10 * s, 10, 44), hide, thick=2)
    for n in range(40):  # an old anchor chain around it
        a = n * math.tau / 40
        ellipsoid(mantle, (math.cos(a) * 12.6, 8 + math.sin(a) * 12.4, 49 + math.cos(a) * 3), (1.5, 1.5, 1.5), lambda i, j, k, n=n: IRON if n % 2 else RUST)
    rust = lambda i, j, k: RUST if (i * 3 + j * 5 + k) % 4 == 0 else IRON
    box(mantle, 5, 6, -9, -8, 40, 49, rust)  # its anchor
    box(mantle, 2, 9, -9, -8, 47, 48, rust)
    for n in range(-5, 6):
        z = round(39 + n * n * .12)
        box(mantle, 5 + n, 6 + n, -9, -8, z, z + 1, rust)
    for i, j, k, di, dk in ((-9, 0, 55, -6, 8), (8, 18, 58, 5, 9), (-4, 2, 62, -4, 9)):  # broken harpoons
        tube(mantle, [(i, j, k, 1), (i + di, j - 3, k + dk, 1)], lambda a, b, c: WOOD_LIGHT)
    parts["Mantle"] = (mantle, (0, 5, 40))
    for n, (j, jj, out) in enumerate(((-6, -19, 25), (4, 4, 31), (13, 24, 25))):  # walking arms
        leg = {}
        dj = (jj - j) / 3
        tentacle(leg, [(9, max(j, -2), 17, 5.2), (16, j + dj, 19, 4.6), (out * .85, j + dj * 2, 10, 3.8), (out, jj, 3, 3), (out + 6, jj + dj * .4, 2, 2.2),
                       (out + 9, jj + dj * 1.1, 5, 1.6), (out + 7, jj + dj * 1.5, 8, 1.1)], (0, -.9, -.4))
        for p in [p for p in leg if p[2] < 0]:
            del leg[p]
        both(parts, f"Leg{n + 1}", leg, (8, j, 17))
    left = {}  # raised to strike
    tentacle(left, [(11, -2, 25, 4.8), (21, -6, 26, 4.4), (29, -8, 36, 3.8), (29, -10, 49, 3.2), (23, -13, 58, 2.6), (16, -15, 59, 2), (13, -15, 54, 1.5), (17, -15, 51, 1)], (-.7, -.7, 0))
    parts["LeftArm"] = (left, (11, -2, 25))
    right = {}
    wood = lambda i, j, k: WOOD_DARK if k % 3 == 0 else (WOOD_LIGHT if (j // 6 + k // 3) % 3 == 0 else WOOD_MID)
    for j in range(-30, 2):  # the front half of a ship
        t = (j + 30) / 32
        half = 8 * min(1, (t * 2.2) ** .7)
        keel = 46 + 7 * max(0, 1 - t / .5) ** 2
        rail = 61 + 4 * (1 - t)
        broken = j > -3 + math.sin(j * 2) * 2
        for k in range(round(keel), round(rail) + 1):
            w = half * min(1, .4 + (k - keel) * .09)
            if math.sin(j * .8 + 2) + math.sin(k * .8) > 1.6 or (broken and (k * 7 + j * 3) % 4 < 2):
                continue
            for i in range(-9, 9):
                if w - 1.6 < abs(i + .5) <= w or (abs(i + .5) <= w and k in (round(keel), round(rail) - 3)):
                    right[(i - 29, j, k)] = BARNACLE if (i * 5 + j * 3 + k * 7) % 29 == 0 else wood(i, j, k)
    tube(right, [(-29, -29, 63, 1.4), (-29, -37, 68, .9)], lambda i, j, k: WOOD_MID)
    tube(right, [(-29, -10, 56, 1.4), (-31, -8, 75, 1)], lambda i, j, k: WOOD_MID)  # mast
    box(right, -39, -22, -9, -9, 70, 71, WOOD_DARK)
    for i in range(-38, -23):
        for z in range(max(1, 6 + int(math.sin(i * .9) * 4))):
            right[(i, -10 - (z > 4), 69 - z)] = SAIL_DARK if (z + i) % 6 == 0 else SAIL_LIGHT
    for i, j, n in ((-37, -8, 8), (-21, -12, 7), (-22, -4, 9), (-36, -16, 6), (-29, -20, 5)):
        hang(right, i, j, 52, n, WEED_LIGHT if n % 2 else WEED)
    tentacle(right, [(-11, -2, 25, 4.8), (-21, -5, 27, 4.4), (-29, -6, 36, 4), (-31, -8, 44, 3.4), (-39, -10, 50, 3), (-40, -12, 58, 2.6), (-34, -13, 66, 2.2),
                     (-24, -14, 66, 1.9), (-19, -14, 59, 1.5), (-20, -14, 54, 1)], (.5, -.8, 0))
    parts["RightArm"] = (right, (-11, -2, 25))
    return parts


ROLES = [("CraterWorm", crater_worm, VOXEL), ("IceMammoth", ice_mammoth, VOXEL), ("Kraken", kraken, VOXEL)]
