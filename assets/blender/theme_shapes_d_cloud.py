# The nine enemies of the cloud island (block 3d). Same rules as theme_shapes_a.py and _a2.py.
import math

import voxel_kit as kit
from theme_shapes_a import both, eye_boxes
from theme_shapes_a2 import CRACKS, disc, green_cross, shield_cracks, six_legs
from voxel_kit import box, ellipsoid, front_of, hang, limb, mirror, ramp, tube

globals().update(kit.COLORS)

VOXEL = 0.125
BIG = 0.375


def puffs(vox, blobs, colors=None, low=0, high=20):
    """A cloud of overlapping balls, dark below and light on top. blobs = (x, y, z, radius)."""
    dark, mid, light = colors or (CLOUD_DARK, CLOUD_MID, CLOUD_LIGHT)
    fn = ramp([(low + (high - low) * .3, dark), (low + (high - low) * .6, mid), (999, light)], .45)
    for x, y, z, r in blobs:
        ellipsoid(vox, (x, y, z), (r, r, r * .85), fn)


def bolt(vox, points, j0, j1, width, c):
    """A flat zigzag through points (i, k)."""
    for (i0, k0), (i1, k1) in zip(points, points[1:]):
        steps = max(abs(i1 - i0), abs(k1 - k0), 1)
        for n in range(steps + 1):
            i, k = round(i0 + (i1 - i0) * n / steps), round(k0 + (k1 - k0) * n / steps)
            box(vox, i, i + width - 1, j0, j1, k, k, c)


def storm_pilot():
    """A crashed pilot: flying cap with goggles, torn parachute and lightning scars."""
    skin = lambda i, j, k: STORM_LIGHT if (i * 3 + j * 5 + k * 2) % 9 else STORM_MID
    parts = {}
    leg = {}
    box(leg, 1, 5, -2, 2, 5, 13, lambda i, j, k: SKY_DARK if k % 5 else NAVY)
    box(leg, 1, 5, -2, 2, 0, 6, LEATHER)
    box(leg, 1, 5, -5, -3, 0, 2, LEATHER)
    box(leg, 1, 5, -3, -3, 5, 5, BRASS)
    both(parts, "Leg", leg, (3, 0, 14))
    torso = {}
    box(torso, -7, 6, -4, 3, 14, 30, WOOD_MID)  # leather jacket
    box(torso, -7, 6, -4, 3, 14, 15, LEATHER)
    box(torso, -2, 1, -5, -5, 17, 30, CLOUD_MID)
    box(torso, -8, 7, -5, 4, 28, 31, CLOUD_LIGHT)  # wool collar
    for s in (-1, 1):  # parachute straps
        i = 4 if s > 0 else -6
        box(torso, i, i + 1, -5, -5, 15, 28, PARKA)
        box(torso, i, i + 1, -6, -6, 21, 22, BRASS)
    bolt(torso, [(1, 28), (-2, 24), (1, 22), (-1, 18)], -6, -6, 1, STORM_GLOW)  # scar
    for i in range(-9, 9):  # torn canopy on its back
        top = 31 - abs(i) // 3
        box(torso, i, i, 4, 5, top - 4, top, PARKA if (i // 3) % 2 else CLOUD_LIGHT)
        hang(torso, i, 5, top - 4, 12 + (i * 7) % 9, PARKA if (i // 3) % 2 else CLOUD_LIGHT)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    box(head, -5, 4, -6, 4, 32, 41, skin)
    box(head, -6, 5, -5, 5, 40, 43, LEATHER)  # cap with woolen flaps
    box(head, -6, 5, 0, 5, 31, 40, LEATHER)
    box(head, -5, 4, -7, -6, 41, 43, CLOUD_MID)
    for s in (-1, 1):
        box(head, 5 if s > 0 else -7, 6 if s > 0 else -6, -3, 1, 31, 39, CLOUD_MID)
        box(head, 6 if s > 0 else -7, 6 if s > 0 else -7, -2, 0, 32, 38, LEATHER)
    for i in (-5, 1):  # goggles pushed over the eyes
        box(head, i, i + 3, -8, -7, 36, 39, BRASS)
        box(head, i + 1, i + 2, -8, -8, 37, 38, MOUTH)
    box(head, -4, 3, -7, -7, 32, 34, MOUTH)
    for i in (-4, -2, 1, 3):
        head[(i, -7, 34)] = BONE
        head[(i - (i > 0), -7, 32)] = BONE
    for i, n in ((-4, 4), (-1, 6), (2, 5), (4, 3)):  # hair full of static
        box(head, i, i, 0, 0, 44, 43 + n, STORM_DARK)
        head[(i + 1, 0, 44 + n)] = STORM_DARK
    eyes = eye_boxes((-4, -3, 2, 3), -9, -9, 37, 38)
    parts["Head"] = (head, (0, 0, 32))
    parts["Eyes"] = (eyes, (0, 0, 32))
    arm = {}
    box(arm, 7, 11, -3, 2, 25, 30, WOOD_MID)
    box(arm, 7, 11, -13, 2, 25, 29, lambda i, j, k: LEATHER if j in (-13, -12) else WOOD_MID)
    box(arm, 8, 10, -16, -14, 26, 28, skin)
    for i in (7, 9, 11):
        box(arm, i, i, -20, -16, 26, 26, skin)
        arm[(i, -20, 25)] = STORM_DARK
    both(parts, "Arm", arm, (9, 0, 28))
    return parts


def wind_fox():
    """A slim fox made of wind, with huge ears and three curling tails."""
    coat = ramp([(11, FOX_LIGHT), (16, FOX_MID), (99, FOX_DARK)], .3)
    body = {}
    ellipsoid(body, (0, -5, 14), (3.8, 5.5, 4.6), coat)
    ellipsoid(body, (0, 4, 14), (3.2, 6.5, 3.8), coat)
    for j in range(-11, -5):  # white chest
        for i in range(-3, 3):
            for k in range(8, 15):
                if (i, j, k) in body and (i, j - 1, k) not in body:
                    body[(i, j, k)] = FOX_LIGHT
    for s in (-1, 1):  # streaks of wind along its flanks
        for n, k in enumerate((12, 15, 17)):
            x = 4 if s > 0 else -5
            box(body, x, x, -3 + n * 2, 6 + n * 2, k, k, FOX_LIGHT)
    head = {}
    tube(head, [(0, -8, 16, 2.6), (0, -11, 20, 2.6)], coat)
    ellipsoid(head, (0, -12, 22), (4.6, 4, 3.8), lambda i, j, k: FOX_LIGHT if k < 21 else FOX_MID)
    for n, j in enumerate(range(-20, -14)):  # thin snout
        half = 1 + n // 2
        box(head, -half, half - 1, j, j, 19, 20 + n // 2, lambda i, a, k: FOX_LIGHT if k < 20 else FOX_MID)
    box(head, -1, 0, -21, -20, 20, 21, MOUTH)
    for i in (-2, 1):
        head[(i, -17, 18)] = BONE
    for s in (-1, 1):  # ears
        for a, k0, k1 in ((1, 24, 28), (2, 24, 31), (3, 24, 33), (4, 23, 31), (5, 23, 27)):
            i = a if s > 0 else -a - 1
            box(head, i, i, -11, -10, k0, k1, FOX_DARK)
            if a in (2, 3, 4):
                box(head, i, i, -12, -12, k0 + 1, k1 - 3, PINK)
    eyes = {}
    for i in (-4, 2):
        box(eyes, i, i + 1, -17, -16, 22, 23, STORM_GLOW)
        box(head, i, i + 1, -15, -13, 21, 24, FOX_DARK)
    parts = {"Body": (body, (0, 0, 14)), "Head": (head, (0, -8, 16)), "Eyes": (eyes, (0, -8, 16))}
    for name, j in (("FrontLeg", -7), ("BackLeg", 6)):
        leg = {}
        back = int(j > 0)
        box(leg, 1, 3, j - 1, j + 1 + back, 8, 14, coat)
        box(leg, 1, 3, j - 1 + back, j + back, 3, 8, FOX_DARK)
        box(leg, 1, 3, j - 2, j + back, 0, 3, STORM_DARK)
        for a, b, k in ((0, 2, 4), (4, 1, 6), (4, -2, 3)):  # little gusts
            leg[(a, j + b, k)] = FOX_LIGHT
        both(parts, name, leg, (2, j, 14))
    tail = {}
    shade = lambda i, j, k: FOX_LIGHT if j > 19 or (j + k) % 5 == 0 else (FOX_MID if j > 13 else FOX_DARK)
    tube(tail, [(0, 9, 15, 1.4), (0, 15, 18, 2.4), (0, 21, 21, 2.6), (0, 24, 26, 2), (0, 21, 29, 1.2)], shade)
    for s in (-1, 1):
        tube(tail, [(0, 9, 15, 1.2), (4 * s, 15, 16, 2), (8 * s, 20, 17, 2.2), (10 * s, 22, 21, 1.6), (8 * s, 20, 24, 1)], shade)
    parts["Tail"] = (tail, (0, 9, 15))
    return parts


def lightning_bird():
    """A blue bird of prey with zigzag wings and a lightning bolt for a tail."""
    feathers = ramp([(7, CLOUD_MID), (11, SKY_MID), (99, SKY_DARK)], .35)
    body = {}
    ellipsoid(body, (0, 0, 9), (4.2, 6, 5), feathers)
    bolt(body, [(2, 13), (-2, 10), (1, 9), (-1, 5)], -7, -5, 2, BOLT)
    for i in (-3, 2):
        box(body, i, i, -2, 0, 1, 4, BOLT_DARK)
        for a in (i - 1, i + 1):
            box(body, a, a, -4, -2, 1, 1, BOLT_DARK)
    head = {}
    ellipsoid(head, (0, -6, 16), (4.4, 4.6, 4.2), feathers)
    tube(head, [(0, -10, 16, 2), (0, -13, 15, 1.5), (0, -15, 13, .9)], lambda i, j, k: BOLT if k > 14 else BOLT_DARK)
    for s in (-1, 1):  # swept back crest
        for n in range(8):
            i = 1 + n // 3
            box(head, i if s > 0 else -i - 1, i if s > 0 else -i - 1, -4 + n, -3 + n, 18 + n, 20 + n - n // 4, BOLT if n > 3 else SKY_MID)
    box(head, -4, 3, -10, -9, 19, 19, SKY_DARK)
    eyes = {}
    for i in (-4, 2):
        box(eyes, i, i + 1, -11, -10, 17, 18, STORM_GLOW)
        box(head, i, i + 1, -9, -8, 16, 19, SKY_DARK)
    for p in eyes:
        head.pop(p, None)
    parts = {"Body": (body, (0, 0, 9)), "Head": (head, (0, -3, 13)), "Eyes": (eyes, (0, -3, 13))}
    wing = {}
    for n in range(3, 26):
        zig = abs((n - 3) % 12 - 6)  # the wing itself zigzags
        j0 = -6 + zig + n // 6
        up = 11 + (n // 3 if n < 13 else 4 - (n - 13) // 4)
        length = 11 - n // 4
        for j in range(j0, j0 + length):
            depth = j - j0
            wing[(n, j, up)] = BOLT if depth < 2 else (SKY_DARK if depth < 5 else (SKY_MID if depth < length - 2 else SKY_LIGHT))
        box(wing, n, n, j0, j0 + 2, up + 1, up + 1, SKY_DARK if n % 4 else STORM_GLOW)
    both(parts, "Wing", wing, (3, 0, 11))
    tail = {}
    for n in range(20):  # flat bolt behind it
        i = (0, 1, 2, 3, 4, 5, 2, 1, 0, -1, -2, -3, -1, 0, 1, 2, 3, 1, 0, 0)[n]
        half = 3 if n < 12 else (2 if n < 17 else 1)
        box(tail, i - half, i + half - 1, 5 + n, 5 + n, 8 - n // 6, 9 - n // 6, BOLT if n % 6 else BOLT_DARK)
    parts["Tail"] = (tail, (0, 5, 8))
    return parts


def cloud_crawler():
    """A grumpy little rain cloud that walks on six lightning bolts."""
    body = {}
    puffs(body, [(0, 0, 13, 6), (-5, 1, 12, 4.6), (5, 0, 12, 4.8), (0, 5, 12, 5), (-2, -3, 12, 5), (3, 3, 17, 4.2), (-3, 1, 17, 4)], (STORM_MID, CLOUD_DARK, CLOUD_LIGHT), 7, 19)
    front = front_of(body)
    for i in range(-4, 4):  # mouth with drops between the teeth
        for k in (9, 10):
            if (i, k) in front:
                body[(i, front[(i, k)], k)] = MOUTH if k == 9 or i % 2 else BONE
    for s in (-1, 1):  # heavy brows
        for a in range(1, 6):
            i = a if s > 0 else -a - 1
            k = 15 + a // 2
            if (i, k) in front:
                box(body, i, i, front[(i, k)] - 1, front[(i, k)], k, k + 1, STORM_DARK)
    eyes = {}
    for i in (-4, -3, 2, 3):
        for k in (12, 13, 14):
            body[(i, front[(i, k)], k)] = STORM_DARK
            if k != 14 or i in (-4, 3):
                eyes[(i, front[(i, k)] - 1, k)] = STORM_GLOW
    for i, j, n in ((-5, 2, 3), (0, 6, 4), (4, 4, 2), (-1, 1, 3)):  # rain
        low = min(k for (a, b, k) in body if a == i and b == j)
        box(body, i, i, j, j, low - n, low - 1, SKY_LIGHT)
    parts = {"Body": (body, (0, 0, 12)), "Eyes": (eyes, (0, 0, 12))}
    shape = [(5, 9, 11), (6, 9, 11), (7, 10, 12), (8, 11, 13), (9, 12, 14), (10, 11, 14), (11, 7, 12), (12, 5, 8), (11, 4, 6), (12, 3, 5), (13, 0, 4), (14, 0, 1)]
    six_legs(parts, shape, (-5, 1, 7), 5, 10, lambda i, j, k: BOLT_DARK if k < 2 or (i + k) % 7 == 0 else BOLT)
    return parts


def thunder_cloud():
    """A towering thundercloud with a face, fists of cloud and lightning where its legs should be."""
    torso = {}
    puffs(torso, [(0, 0, 18, 7.5), (-6, 1, 19, 5), (6, 0, 19, 5), (0, 4, 20, 6), (-3, -2, 15, 5), (4, -1, 15, 5)], (STORM_DARK, STORM_MID, STORM_LIGHT), 9, 30)
    bolt(torso, [(-5, 13), (-8, 8), (-4, 7), (-7, 0)], -1, 0, 2, BOLT)
    bolt(torso, [(3, 13), (6, 8), (2, 6), (5, 0)], -1, 0, 2, BOLT)
    bolt(torso, [(-1, 12), (1, 8), (-2, 6), (0, 2)], 3, 4, 2, BOLT_DARK)
    for i, j, n in ((-3, -3, 4), (1, -4, 6), (7, 2, 5), (-9, 2, 4), (3, 5, 5), (-4, 5, 7)):
        box(torso, i, i, j, j, 10 - n, 9, SKY_LIGHT)
    parts = {"Torso": (torso, (0, 0, 10))}
    head = {}
    puffs(head, [(0, -1, 32, 7.5), (-6, 1, 31, 5), (6, 1, 31, 5), (0, 3, 35, 6), (-4, 0, 38, 4.4), (4, -1, 38, 4.8), (0, -3, 28, 6)], (STORM_MID, STORM_LIGHT, CLOUD_MID), 24, 42)
    front = front_of(head)
    for i in range(-5, 5):  # roaring mouth, ready to spit lightning
        for k in range(24, 31):
            if (i, k) in front and ((i + .5) / 4.6) ** 2 + ((k - 27) / 3.4) ** 2 <= 1:
                head[(i, front[(i, k)], k)] = MOUTH
                if abs(i + .5) < 2 and k in (26, 27):
                    head[(i, front[(i, k)], k)] = STORM_GLOW
    for i in (-3, -1, 0, 2):
        head[(i, front[(i, 30)], 30)] = BONE
        head[(i, front[(i, 29)], 29)] = BONE
    for s in (-1, 1):
        for a in range(1, 7):
            i = a if s > 0 else -a - 1
            k = 35 + a // 2
            if (i, k) in front:
                box(head, i, i, front[(i, k)] - 1, front[(i, k)], k, k + 1, STORM_DARK)
    eyes = {}
    for i in (-5, -4, -3, 2, 3, 4):
        for k in (32, 33, 34):
            head[(i, front[(i, k)], k)] = STORM_DARK
            if k < 34 or i in (-5, 4):
                eyes[(i, front[(i, k)] - 1, k)] = STORM_GLOW
    parts["Head"] = (head, (0, 0, 26))
    parts["Eyes"] = (eyes, (0, 0, 26))
    arm = {}
    puffs(arm, [(10, -1, 21, 3), (13, -5, 20, 3.6), (13, -9, 20, 4.4)], (STORM_DARK, STORM_MID, STORM_LIGHT), 15, 24)
    for i in (10, 12, 14):
        box(arm, i, i + 1, -14, -12, 18, 20, STORM_LIGHT)
    bolt(arm, [(13, 15), (11, 12), (14, 11), (12, 8)], -9, -9, 1, BOLT)
    both(parts, "Arm", arm, (9, 0, 21))
    return parts


def ball_lightning():
    """A crackling ball of lightning caught in a broken storm cage; its top electrode is the fuse."""
    body = {}
    for i in range(-8, 8):
        for j in range(-8, 8):
            for k in range(6, 22):
                d = math.sqrt((i + .5) ** 2 + (j + .5) ** 2 + (k - 13.5) ** 2)
                if d <= 7.4:
                    swirl = math.sin(i * .9 + k * .7) + math.cos(j * .8 - k * .5)
                    body[(i, j, k)] = STORM_GLOW if swirl > .4 and j > -3 else (BOLT if swirl > -.9 else BOLT_DARK)
    front = front_of(body)
    for i in range(-5, 5):  # wicked grin
        up = (abs(i + .5) > 2) + (abs(i + .5) > 4)
        for k in (8 + up, 9 + up, 10 + up):
            if (i, k) in front and not (k == 10 + up and i % 3 == 0):
                body[(i, front[(i, k)], k)] = STORM_DARK
    eyes = {}
    for i in (-5, -4, -3, -2, 1, 2, 3, 4):
        for k in range(13, 19):
            inner = abs(i + .5) < 2
            if k < 18 - inner - (abs(i + .5) < 3) and (i, k) in front:
                body[(i, front[(i, k)], k)] = STORM_DARK
                if k in (14, 15) and i in (-4, -3, 2, 3):
                    eyes[(i, front[(i, k)] - 1, k)] = GHOST_GLOW
    for n in range(0, 360, 4):  # bent iron rings
        a = math.radians(n)
        if 200 < n < 340:  # broken open in front of its face
            continue
        x, y = math.cos(a) * 9.6, math.sin(a) * 9.6
        box(body, math.floor(x), math.floor(x), math.floor(y), math.floor(y), 12 + int(x * .25), 13 + int(x * .25), STEEL_DARK)
    for n in range(-60, 241, 4):
        a = math.radians(n)
        x, z = math.cos(a) * 9.6, 13.5 + math.sin(a) * 9.6
        box(body, math.floor(x), math.floor(x), 0, 1, math.floor(z), math.floor(z), STEEL_MID)
    disc(body, 3, 22, 24, STEEL_DARK)
    bolt(body, [(-2, 5), (-5, 2), (-2, 1), (-4, -2)], 0, 0, 2, BOLT)
    bolt(body, [(1, 5), (4, 2), (1, 0), (3, -3)], 0, 0, 2, BOLT)
    body = {(i, j, k + 3): c for (i, j, k), c in body.items()}
    eyes = {(i, j, k + 3): c for (i, j, k), c in eyes.items()}
    fuse = {}
    box(fuse, -1, 0, -1, 0, 28, 31, ORANGE_GLOW)
    ellipsoid(fuse, (0, 0, 33), (2.4, 2.4, 2.4), lambda i, j, k: ORANGE_GLOW)
    parts = {"Body": (body, (0, 0, 16)), "Eyes": (eyes, (0, 0, 16)), "Fuse": (fuse, (0, 0, 28))}
    arm = {}  # sparks jump to both sides
    bolt(arm, [(8, 16), (12, 20), (11, 16), (16, 19), (15, 16), (19, 18)], 0, 1, 1, BOLT)
    bolt(arm, [(12, 20), (14, 24)], 0, 0, 1, BOLT)
    bolt(arm, [(15, 16), (17, 12)], 0, 0, 1, BOLT)
    both(parts, "Arm", arm, (8, 0, 16))
    return parts


def cloud_knight():
    """A knight of the sky in ivory armour with gold, a winged helmet and a shield made of cloud."""
    plate = lambda i, j, k: ARMOR_DARK if k % 6 == 0 else (ARMOR_LIGHT if (i + j) % 7 else ARMOR_MID)
    parts = {}
    leg = {}
    box(leg, 1, 6, -3, 2, 2, 13, plate)
    box(leg, 1, 6, -5, 2, 0, 3, ARMOR_MID)
    box(leg, 1, 6, -4, -4, 7, 9, GOLD)
    both(parts, "Leg", leg, (3.5, 0, 14))
    torso = {}
    box(torso, -7, 6, -4, 3, 14, 19, SKY_DARK)
    box(torso, -8, 7, -5, 4, 20, 30, plate)
    box(torso, -8, 7, -5, 4, 18, 19, GOLD)
    bolt(torso, [(2, 29), (-2, 25), (1, 24), (-2, 21)], -6, -6, 2, BOLT)
    for s in (-1, 1):
        ellipsoid(torso, (9.5 * s, 0, 30), (3.6, 4.6, 3.4), lambda i, j, k: GOLD if k < 29 else ARMOR_LIGHT)
    for i in range(-7, 7):  # blue cape
        hang(torso, i, 5, 30, 21 + (i * 5) % 4, SKY_MID if i % 4 else SKY_DARK)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    for k in range(31, 44):
        r = 6.2 if k < 40 else 6.2 - (k - 39) * 1.1
        disc(head, max(r, 1), k, k, plate)
    box(head, -5, 4, -8, -6, 35, 38, STORM_DARK)  # visor slit
    box(head, -1, 0, -9, -7, 31, 42, GOLD)
    box(head, -6, 5, -8, -6, 39, 40, GOLD)
    for k in (32, 33, 34):
        for i in (-4, -2, 1, 3):
            head[(i, -7, k)] = ARMOR_DARK
    for s in (-1, 1):  # wings on the helmet
        for n in range(4):
            x = 6 + n // 2
            x = x if s > 0 else -x - 1
            box(head, x, x, -1 + n * 2, n * 2, 37 + n, 46 - n + n * 2, CLOUD_LIGHT if n % 2 == 0 else CLOUD_MID)
    for j in range(-5, 7):  # plume
        box(head, -1, 0, j, j, 43, 46 - abs(j) // 2, SKY_MID)
    eyes = eye_boxes((-4, -3, 2, 3), -9, -9, 36, 37)
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    left = {}
    dj, _ = limb(left, 9, 12, -3, 2, 28, 11, plate, slope=.5)
    box(left, 9, 12, -4 + dj, 1 + dj, 14, 18, GOLD_DARK)
    parts["LeftArm"] = (left, (10.5, 0, 28))
    right = {}
    box(right, -13, -10, -3, 2, 15, 28, plate)
    box(right, -13, -10, -5, 1, 12, 16, GOLD_DARK)
    box(right, -12, -11, -8, 3, 13, 14, LEATHER)  # spear like a lightning bolt
    for n, j in enumerate(range(-30, -7)):
        z = (0, 1, 2, 3, 2, 1, 0, -1)[n % 8]
        box(right, -12, -11, j, j, 13 + z - 1, 14 + z, BOLT if n > 3 else STORM_GLOW)
    parts["RightArm"] = (right, (-11, 0, 28))
    shield = {}
    for i in range(-11, 11):  # golden core
        for k in range(4, 30):
            if math.hypot(i + .5, (k - 16.5) * .85) < 10.6:
                box(shield, i, i, -13, -10, k, k, GOLD if math.hypot(i + .5, (k - 16.5) * .85) > 8.6 else SKY_MID)
    for n in range(14):  # wreath of cloud
        a = n * math.tau / 14
        x, z = math.cos(a) * 10.6, 16.5 + math.sin(a) * 12.6
        ellipsoid(shield, (x, -12, z), (3.3, 2.4, 3), lambda i, j, k: CLOUD_DARK if k < 6 else (CLOUD_MID if (i + k) % 4 == 0 else CLOUD_LIGHT))
    bolt(shield, [(3, 25), (-4, 18), (2, 17), (-3, 8)], -15, -14, 3, BOLT)
    parts["Shield"] = (shield, (0, -10, 16))
    parts["ShieldCracks"] = (shield_cracks(shield, CRACKS), (0, -10, 16))
    return parts


def rain_fairy():
    """A small fairy with dragonfly wings who floats under an umbrella; her dress is falling rain."""
    torso = {}
    for k in range(6, 28):
        r = 3.6 + max(0, 20 - k) * .34
        for i in range(-10, 10):
            for j in range(-10, 10):
                if math.hypot(i + .5, j + .5) <= r:
                    torso[(i, j, k)] = SKY_LIGHT if (i + j * 2) % 5 == 0 else (SKY_DARK if k < 9 else SKY_MID)
    for (i, j) in sorted({(i, j) for (i, j, k) in torso if k == 6}):  # hem of drops
        if (i * 3 + j * 5) % 7 == 0:
            box(torso, i, i, j, j, (i + j) % 3, 5, SKY_LIGHT)
    disc(torso, 4.4, 20, 21, GOLD)
    for s in (-1, 1):  # wings on her back
        for (a0, k0), (a1, k1), w in (((2, 25), (15, 36), 3), ((2, 22), (14, 17), 2.4)):
            for n in range(25):
                f = n / 24
                x, z, r = a0 + (a1 - a0) * f, k0 + (k1 - k0) * f, w * math.sin(math.pi * min(1, .15 + f * .8)) + .6
                for a in range(int(x - r), int(x + r) + 1):
                    for k in range(int(z - r), int(z + r) + 1):
                        if math.hypot(a - x, k - z) <= r:
                            edge = math.hypot(a - x, k - z) > r - 1
                            torso.setdefault((a if s > 0 else -a - 1, 5, k), SKY_LIGHT if edge else (FOX_LIGHT if (a + k) % 4 else CLOUD_LIGHT))
    box(torso, -1, 0, 3, 5, 22, 26, SKY_DARK)
    front = front_of(torso)
    parts = {"Torso": (torso, (0, 0, 14)), "Cross": (green_cross(torso, front[(0, 15)] - 1, 15), (0, 0, 14))}
    head = {}
    box(head, -1, 0, -1, 1, 28, 29, FAIRY_SKIN)
    ellipsoid(head, (0, -1, 34), (5.4, 5, 5.2), lambda i, j, k: FAIRY_SKIN)
    for k in range(26, 42):  # wavy hair
        for i in range(-8, 8):
            for j in range(-5, 7):
                d = ((i + .5) / 6.6) ** 2 + (j / 6) ** 2 + max(0, (k - 35) / 6.4) ** 2
                if .6 < d <= 1.05 and (j > -2 or k > 37):
                    head[(i, j, k)] = SKY_DARK if (i + k) % 4 == 0 else FAIRY_HAIR
    front = front_of(head)
    for i in (-4, -3, 2, 3):
        for k in (33, 34, 35):
            head[(i, front[(i, k)], k)] = SKY_DARK
    for i in (-2, -1, 0, 1):
        head[(i, front[(i, 31)], 31 - (i in (-1, 0)))] = MOUTH
    for s in (-1, 1):
        box(head, 6 if s > 0 else -8, 7 if s > 0 else -7, -1, 0, 33, 35, FAIRY_SKIN)  # pointed ears
        head[(8 if s > 0 else -9, 0, 36)] = FAIRY_SKIN
    eyes = {}
    for i in (-4, -3, 2, 3):
        for k in (33, 34):
            eyes[(i, front[(i, k)] - 1, k)] = GREEN_GLOW
    parts["Head"] = (head, (0, 0, 28))
    parts["Eyes"] = (eyes, (0, 0, 28))
    left = {}
    tube(left, [(4, 0, 25, 1.4), (9, -2, 24, 1.2), (12, -6, 26, 1.2)], lambda i, j, k: FAIRY_SKIN)
    ellipsoid(left, (13, -7, 31), (2.6, 2.6, 2.8), lambda i, j, k: ALIEN_GLOW)  # healing drop
    box(left, 13, 13, -7, -7, 34, 36, ALIEN_GLOW)
    parts["LeftArm"] = (left, (4, 0, 25))
    right = {}
    tube(right, [(-4, 0, 25, 1.4), (-8, -2, 22, 1.2), (-9, -5, 24, 1.2)], lambda i, j, k: FAIRY_SKIN)
    box(right, -9, -9, -5, -5, 18, 50, WOOD_DARK)
    box(right, -9, -8, -6, -5, 17, 18, WOOD_DARK)
    for n in range(6):  # umbrella
        r = 10 - n * n * .3
        for i in range(-11, 11):
            for j in range(-11, 11):
                d = math.hypot(i + .5, j + .5)
                if r - 2.8 < d <= r:
                    k = 44 + n - (1 if d > 9 and int(math.degrees(math.atan2(j, i)) // 22) % 2 else 0)
                    c = PARROT_RED if int(math.degrees(math.atan2(j + .5, i + .5)) // 45) % 2 else CLOUD_LIGHT
                    right[(i - 9, j - 5, k)] = c
    disc(right, 3.4, 49, 50, PARROT_RED, (-9, -5))
    parts["RightArm"] = (right, (-4, 0, 25))
    return parts


def thunder_giant():
    """An old thunder god of stormcloud with a white beard, golden bands and a hammer (big voxels)."""
    storm = (STORM_DARK, STORM_MID, STORM_LIGHT)
    parts = {}
    leg = {}
    puffs(leg, [(4, 0, 9, 4), (4, 0, 4, 3.6)], storm, -4, 20)
    box(leg, 1, 7, -5, 3, 0, 2, GOLD_DARK)
    box(leg, 1, 6, -4, 3, 6, 7, GOLD)
    both(parts, "Leg", leg, (3.5, 0, 12))
    torso = {}
    puffs(torso, [(0, 1, 18, 8), (-5, 1, 25, 7), (5, 1, 25, 7), (0, 2, 28, 7.5), (0, -1, 23, 7.5)], storm, 8, 36)
    for k in range(12, 16):  # belt
        for (i, j, kk) in [p for p in torso if p[2] == k]:
            torso[(i, j, kk)] = GOLD if k in (12, 15) else GOLD_DARK
    front = front_of(torso)
    box(torso, -3, 2, front[(0, 14)] - 1, front[(0, 14)], 11, 16, GOLD)
    bolt(torso, [(1, 16), (-1, 14), (1, 13), (-1, 11)], front[(0, 14)] - 2, front[(0, 14)] - 2, 1, STORM_GLOW)
    for n in range(26):  # sash
        i, k = -8 + n * 16 // 26, 31 - n * 15 // 26
        for d in range(3):
            if (i, k - d) in front:
                torso[(i, front[(i, k - d)], k - d)] = SKY_MID
    for x in (-8, 8):  # cloud on the shoulders
        puffs(torso, [(x, 1, 33, 4), (x * .6, 4, 35, 3.6)], (CLOUD_DARK, CLOUD_MID, CLOUD_LIGHT), 29, 37)
    parts["Torso"] = (torso, (0, 0, 13))
    head = {}
    ellipsoid(head, (0, -4, 37), (5, 5, 5.6), lambda i, j, k: STORM_LIGHT)
    puffs(head, [(0, -8, 31, 3.6), (-3, -7, 33, 3), (3, -7, 33, 3), (0, -8, 27, 2.6), (1, -8, 24, 1.8)], None, 22, 34)  # beard
    puffs(head, [(0, -1, 42, 4), (-4, -1, 40, 3), (4, -1, 40, 3)], None, 36, 45)  # hair
    for i in range(-6, 6):  # crown
        for j in range(-10, 2):
            d = math.hypot(i + .5, j + 4.5)
            if 4.6 < d < 6:
                box(head, i, i, j, j, 40, 41 + (3 if (i + j) % 3 == 0 else 0), GOLD)
    box(head, -5, 4, -10, -9, 38, 39, CLOUD_LIGHT)  # brows
    box(head, -1, 0, -11, -9, 35, 38, STORM_LIGHT)
    for i in range(-2, 2):
        head[(i, -12, 32)] = MOUTH
        head[(i, -11, 32)] = MOUTH
    eyes = {}
    for i in (-4, 2):
        box(eyes, i, i + 1, -10, -10, 36, 37, STORM_GLOW)
        box(head, i, i + 1, -9, -8, 36, 37, STORM_DARK)
    parts["Head"] = (head, (0, -2, 33))
    parts["Eyes"] = (eyes, (0, -2, 33))
    for side in (1, -1):
        arm = {}
        puffs(arm, [(12, 0, 28, 4.6), (13, -1, 22, 4), (14, -2, 17, 3.8)], storm, 10, 34)
        box(arm, 10, 17, -6, 2, 13, 16, GOLD)
        box(arm, 10, 17, -6, 2, 14, 15, GOLD_DARK)
        puffs(arm, [(14, -3, 10, 4)], storm, 2, 18)
        if side > 0:
            for i in (11, 13, 15):
                box(arm, i, i + 1, -8, -6, 6, 10, STORM_LIGHT)
        else:  # hammer
            box(arm, 13, 14, -17, 2, 9, 10, WOOD_DARK)
            box(arm, 9, 18, -25, -18, 5, 14, STEEL_DARK)
            box(arm, 8, 9, -26, -17, 4, 15, GOLD)
            box(arm, 18, 19, -26, -17, 4, 15, GOLD)
            bolt(arm, [(15, 13), (12, 10), (15, 9), (12, 6)], -26, -26, 2, STORM_GLOW)
            arm = mirror(arm)
        parts["LeftArm" if side > 0 else "RightArm"] = (arm, (11 * side, 0, 30))
    return parts


ROLES = [
    ("StormPilot", storm_pilot, VOXEL), ("WindFox", wind_fox, VOXEL), ("LightningBird", lightning_bird, VOXEL),
    ("CloudCrawler", cloud_crawler, VOXEL), ("ThunderCloud", thunder_cloud, VOXEL), ("BallLightning", ball_lightning, VOXEL),
    ("CloudKnight", cloud_knight, VOXEL), ("RainFairy", rain_fairy, VOXEL), ("ThunderGiant", thunder_giant, BIG),
]
