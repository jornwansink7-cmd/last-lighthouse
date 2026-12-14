# The enemies of Story stages 11-12: the mushroom forest and the storm cliff. Same rules as
# story_shapes_a1.py; the colours come from voxel_kit.STORY_COLORS["StoryC"].
import math

import voxel_kit as kit
from story_shapes_a1 import ring_y
from theme_shapes_a import both, eye_boxes
from theme_shapes_a2 import angry_eyes, disc
from voxel_kit import box, ellipsoid, front_of, hang, mirror, tube

globals().update(kit.COLORS)

VOXEL = 0.125


def mushroom(vox, base, radius, height, light, dark, spot=None, lean=(0, 0)):
    """A small mushroom: stalk from base = (i, j, k) up, round cap on top."""
    i, j, k = base
    ti, tj = i + lean[0], j + lean[1]
    tube(vox, [(i, j, k, max(.8, radius * .35)), (ti, tj, k + height, max(.8, radius * .35))], lambda a, b, c: STALK_LIGHT)
    ellipsoid(vox, (ti, tj, k + height), (radius, radius, radius * .85),
              lambda a, b, c: spot if spot and (a * 5 + b * 3 + c * 7) % 11 == 0 else (dark if c < k + height + 1 else light), lambda a, b, c: c >= k + height)


# --- Stage 11: Paddenstoelenwoud -----------------------------------------------------------------
def spore_zombie():
    """A lost forester; a huge toadstool has taken the place of the head."""
    skin = lambda i, j, k: STALK_DARK if (i * 5 + j * 3 + k * 7) % 12 == 0 else (STALK_LIGHT if (i + j + k) % 5 else STALK_MID)
    coat = lambda i, j, k: LODEN_DARK if (i * 3 + j + k * 5) % 11 == 0 or k % 7 == 0 else LODEN_LIGHT
    parts = {}
    leg = {}
    box(leg, 1, 6, -3, 2, 5, 13, lambda i, j, k: BOAR_DARK if (i + k) % 7 == 0 else BOAR_MID)
    box(leg, 1, 6, -3, 2, 2, 5, skin)  # feet that grew into roots
    for i, j in ((1, -5), (3, -6), (6, -5), (7, 0), (2, 3), (5, 4)):
        tube(leg, [(3.5, 0, 2, 1.4), (i, j, .6, .9)], lambda a, b, c: STALK_DARK)
    both(parts, "Leg", leg, (3.5, 0, 14))
    torso = {}
    box(torso, -7, 6, -4, 3, 14, 30, coat)
    for k in range(18, 31):  # the coat burst open over the stalk
        half = 1 + (k - 18) // 4
        box(torso, -half - 1, half, -5, -4, k, k, skin)
    box(torso, -7, 6, -5, 4, 15, 16, LEATHER)
    box(torso, -2, 1, -6, -6, 14, 17, BRASS)
    for i in range(-7, 7):
        hang(torso, i, -4, 13, (i * i) % 4, LODEN_DARK)
        hang(torso, i, 3, 13, 1 + (i * 3) % 4, LODEN_DARK)
    for i, j, k, r in ((7, -1, 25, 3), (7, 1, 20, 2.4), (-8, 0, 22, 3), (-7, 2, 17, 2.2), (3, 4, 26, 3), (-3, 5, 21, 2.8)):  # shelf fungus
        ellipsoid(torso, (i, j, k), (r, r, 1.4), lambda a, b, c, k=k: TEAL_LIGHT if c >= k else GILL_LIGHT, lambda a, b, c, k=k: c >= k - 1)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    tube(head, [(0, 0, 31, 4.4), (0, -1, 38, 4.8)], skin)
    box(head, -3, 2, -6, -5, 32, 34, MOUTH)  # drooping mouth
    for i, n in ((-4, 3), (3, 2)):
        hang(head, i, -5, 33, n, MOUTH)
    for i in (-2, 1):
        head[(i, -6, 34)] = STALK_LIGHT
    for k in range(39, 50):  # the cap
        t = (k - 39) / 11
        r = 11.5 * math.sqrt(max(0, 1 - t ** 2.2))
        disc(head, r, k, k, lambda i, j, kk: CAP_DARK if kk == 39 else (CAP_MID if kk < 43 or (i * 3 + j * 5) % 9 == 0 else CAP_LIGHT), (0, 0))
    for i in range(-11, 11):  # gills below
        for j in range(-11, 11):
            d = math.hypot(i + .5, j + .5)
            if 4 < d < 10.4:
                head[(i, j, 38)] = GILL_LIGHT if int(math.atan2(j + .5, i + .5) * 7) % 2 else GILL_DARK
    for a, r, k, s in ((4.2, 10.2, 42, 2.2), (5.4, 9.4, 44, 2), (.4, 10, 42, 2.3), (1.7, 9.6, 43, 2.2), (2.9, 9.4, 44, 2), (4.9, 4, 49, 2.2), (1.2, 4.5, 48.5, 2)):
        ellipsoid(head, (math.cos(a) * r, math.sin(a) * r, k), (s, s, s * .8), lambda i, j, kk: SPORE_GLOW, lambda i, j, kk: (i, j, kk) in head)
    for i, j, n in ((-8, -5, 5), (-5, -8, 3), (6, -7, 4), (8, -3, 6), (7, 5, 5), (-6, 7, 6), (0, 9, 4)):  # slime threads
        hang(head, i, j, 37, n, GILL_DARK)
    eyes = eye_boxes((-4, -3, 2, 3), -7, -6, 35, 36)
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    left = {}
    box(left, 7, 11, -6, 2, 25, 30, coat)
    box(left, 8, 10, -16, -6, 25, 28, skin)
    for i in (7, 9, 11):
        tube(left, [(9, -15, 26, 1), (i, -20, 25, .8)], lambda a, b, c: STALK_MID)
    mushroom(left, (9, -9, 28), 2.6, 3, CAP_LIGHT, CAP_MID, GILL_LIGHT)
    mushroom(left, (10, -3, 30), 2.2, 2, TEAL_LIGHT, TEAL_MID)
    parts["LeftArm"] = (left, (9, 0, 28))
    right = {}
    box(right, -12, -8, -6, 2, 25, 30, coat)
    ellipsoid(right, (-10, -13, 26), (3.4, 7.5, 3.4), skin)  # swollen arm
    for n, (i, k) in enumerate(((-14, 27), (-13, 23), (-7, 25), (-11, 30))):
        ellipsoid(right, (i, -14 + n * 2, k), (2, 2, 1.6), lambda a, b, c: TEAL_LIGHT if c > k else TEAL_MID)
    for i in (-12, -10, -8):
        tube(right, [(-10, -18, 26, 1.2), (i, -22, 25, .9)], lambda a, b, c: STALK_MID)
    parts["RightArm"] = (right, (-10, 0, 28))
    return parts


def spore_boar():
    """A wild boar overgrown with blue toadstools, half blind with rage."""
    def fur(i, j, k):
        n = (i * 5 + j * 3 + k * 7) % 13
        return BOAR_DARK if n < 4 or k > 18 else (BOAR_LIGHT if n > 10 or k < 8 else BOAR_MID)

    body = {}
    ellipsoid(body, (0, 4, 12), (6, 9, 6), fur)
    ellipsoid(body, (0, -4, 13.5), (6.8, 7, 7), fur)  # heavy shoulders
    for j in range(-9, 13):  # bristles
        top = max((k for (i, b, k) in body if b == j and i == 0), default=None)
        if top:
            box(body, -1, 0, j, j, top + 1, top + 1 + (j % 3), BOAR_DARK)
    for base, r, h, light, dark in (((-3, -4, 19), 4, 4, TEAL_LIGHT, TEAL_MID), ((3, 0, 18), 3.4, 6, TEAL_LIGHT, TEAL_DARK), ((-2, 4, 17), 2.8, 4, CAP_LIGHT, CAP_MID),
                                    ((2, 8, 15), 3.2, 4, TEAL_LIGHT, TEAL_MID), ((5, -6, 17), 2.2, 3, CAP_LIGHT, CAP_MID), ((-5, 8, 14), 2, 3, TEAL_LIGHT, TEAL_DARK)):
        mushroom(body, base, r, h, light, dark, SPORE_GLOW)
    for i, j, n in ((-5, -2, 3), (4, 3, 2), (3, -5, 4), (-3, 6, 2)):  # moss
        low = min((k for (a, b, k) in body if a == i and b == j), default=8)
        hang(body, i, j, low - 1, n, LODEN_LIGHT)
    head = {}
    ellipsoid(head, (0, -12, 12), (5, 5, 5.4), fur)
    tube(head, [(0, -14, 11, 3.8), (0, -20, 8.6, 2.9)], fur)
    box(head, -3, 2, -24, -22, 6, 11, SNOUT)
    for i in (-2, 1):
        box(head, i, i, -24, -24, 8, 9, MOUTH)
    box(head, -2, 1, -22, -15, 4, 5, BOAR_MID)
    for s in (-1, 1):  # tusks and ears
        for n, (j, k) in enumerate(((-19, 6), (-20, 7), (-21, 8), (-21, 9), (-21, 10), (-20, 11))):
            x = 3 + (n > 1) + (n > 3)
            box(head, x if s > 0 else -x - 1, x if s > 0 else -x - 1, j - 1, j, k, k, BONE)
        tube(head, [(4 * s, -10, 16, 1.6), (6 * s, -9, 20, 1.2), (6.5 * s, -8, 22, .7)], lambda i, j, k: BOAR_DARK if k > 18 else BOAR_MID)
    mushroom(head, (2, -12, 16), 2.6, 3, CAP_LIGHT, CAP_MID, GILL_LIGHT)
    eyes = {}
    for i in (-5, -4, 3, 4):
        for k in (13, 14):
            eyes[(i, -18, k)] = EYE
            box(head, i, i, -17, -13, k, k, BOAR_DARK)
        box(head, i, i, -18, -14, 15, 15, BOAR_DARK)
    parts = {"Body": (body, (0, 0, 11)), "Head": (head, (0, -8, 13)), "Eyes": (eyes, (0, -8, 13))}
    for name, j, jj in (("FrontLeg", -6, -7), ("BackLeg", 9, 10)):
        leg = {}
        tube(leg, [(4, j, 10, 2.6), (4.5, jj, 5, 1.7), (4.5, jj, 2, 1.4)], fur)
        box(leg, 3, 5, jj - 2, jj + 1, 0, 1, CHAR)
        both(parts, name, leg, (4, j, 10))
    tail = {}
    tube(tail, [(0, 12, 14, 1), (1, 15, 13, .9), (0, 16, 10, .9)], lambda i, j, k: BOAR_MID)
    ellipsoid(tail, (0, 16, 8), (1.4, 1.4, 2), lambda i, j, k: BOAR_DARK)
    parts["Tail"] = (tail, (0, 12, 14))
    return parts


def spore_ball():
    """A swollen puffball on stumpy legs; the glowing plume on top is about to blow."""
    skin = lambda i, j, k: PUFF_DARK if (i * 5 + j * 3 + k * 7) % 17 == 0 else (PUFF_LIGHT if k > 17 or (i + j + k) % 4 == 0 else PUFF_MID)
    body = {}
    ellipsoid(body, (0, 0, 18), (11, 10.5, 11), skin)
    for n in range(34):  # warts on the skin
        z = 1 - 2 * (n + .5) / 34
        r = math.sqrt(1 - z * z)
        a = n * 2.4
        x, y = math.cos(a) * r, math.sin(a) * r
        if y > -.55 or abs(z) > .75:
            ellipsoid(body, (x * 10.8, y * 10.3, 18 + z * 10.8), (1.5, 1.5, 1.5), lambda i, j, k: PUFF_SPOT)
    for n in range(9):  # crater on top
        a = n * math.tau / 9
        tube(body, [(math.cos(a) * 4, math.sin(a) * 4, 27, 1.5), (math.cos(a) * 5.5, math.sin(a) * 5.5, 31 + n % 2, 1)], lambda i, j, k: PUFF_DARK if k > 29 else PUFF_MID)
    front = front_of(body)
    for i in range(-6, 6):  # stitched, crooked mouth
        top = 14 + abs(i + .5) // 3
        for k in range(11, int(top) + 1):
            if (i, k) in front:
                body[(i, front[(i, k)], k)] = MOUTH
        if i % 3 == 0:
            for k in (12, 13):
                if (i, k) in front:
                    body[(i, front[(i, k)] - 1, k)] = PUFF_LIGHT
    for path in (((-8, 22), (-6, 24), (-7, 26)), ((6, 25), (8, 23), (7, 21)), ((8, 16), (9, 14), (8, 12))):  # glowing splits
        for (a, b), (c, d) in zip(path, path[1:]):
            for n in range(5):
                p = (round(a + (c - a) * n / 4), round(b + (d - b) * n / 4))
                if p in front:
                    body[(p[0], front[p], p[1])] = SPORE_GLOW
    eyes = angry_eyes(body, (2, 3, 4, 5), 18, 21, PUFF_SPOT)
    for base, r, h in (((-9, 3, 12), 2.4, 2), ((9, 4, 10), 2.8, 2), ((4, 9, 12), 3, 2)):
        mushroom(body, base, r, h, TEAL_LIGHT, TEAL_MID, None, (2 if base[0] > 0 else -2, 2))
    fuse = {}
    tube(fuse, [(0, 0, 28, 2.4), (1, 0, 33, 2), (-1, 1, 36, 1.4), (0, 1, 39, .8)], lambda i, j, k: ORANGE_GLOW)
    parts = {"Body": (body, (0, 0, 8)), "Eyes": (eyes, (0, 0, 8)), "Fuse": (fuse, (0, 0, 28))}
    leg = {}
    tube(leg, [(5, 0, 9, 2.8), (5.5, 0, 3, 2.5)], lambda i, j, k: STALK_MID if (i + j + k) % 5 else STALK_DARK)
    box(leg, 3, 8, -5, 2, 0, 2, STALK_DARK)
    for i in (3, 5, 7):
        box(leg, i, i, -7, -6, 0, 1, STALK_LIGHT)
    both(parts, "Leg", leg, (5, 0, 8))
    arm = {}
    tube(arm, [(10, -2, 18, 1.7), (14, -5, 15, 1.4), (14, -9, 17, 1.2)], lambda i, j, k: STALK_MID if (i + k) % 4 else STALK_LIGHT)
    for d in (-2, 0, 2):
        tube(arm, [(14, -9, 17, 1), (14 + d, -13, 18 + abs(d) / 2, .8)], lambda i, j, k: STALK_LIGHT)
    both(parts, "Arm", arm, (10, -2, 18))
    return parts


# --- Stage 12: Stormklif -------------------------------------------------------------------------
def bolt(vox, points, width, fn):
    """A jagged flash: straight pieces with sharp corners."""
    for (a, b, c), (d, e, f) in zip(points, points[1:]):
        steps = int(max(abs(d - a), abs(e - b), abs(f - c))) + 1
        for n in range(steps + 1):
            t = n / steps
            x, y, z = a + (d - a) * t, b + (e - b) * t, c + (f - c) * t
            box(vox, round(x - width / 2), round(x + width / 2) - 1, round(y - width / 2), round(y + width / 2) - 1, round(z - width / 2), round(z + width / 2) - 1, fn)


def lightning_being():
    """A storm spirit: a whirl of dark cloud with arms and a crown of lightning."""
    cloud = lambda i, j, k: THUNDER_DARK if (i * 3 + j * 5 + k) % 7 < 2 else (THUNDER_LIGHT if (i + j * 2 + k * 3) % 9 == 0 else THUNDER_MID)
    body = {}
    for k in range(0, 26):  # whirl, widening upwards
        t = k / 25
        r = 1.2 + 7 * t ** 1.3
        a = k * .55
        disc(body, r, k, k, lambda i, j, kk: THUNDER_LIGHT if (math.atan2(j, i) * 2 + kk * .6) % math.tau < 1.5 else cloud(i, j, kk), (round(math.cos(a) * 1.6 * (1 - t)), round(math.sin(a) * 1.6 * (1 - t) + 4 * (1 - t))))
    for i, j, k, r in ((-7, 1, 26, 4.4), (7, 1, 26, 4.4), (0, 2, 27, 5), (-3, -3, 26, 4), (3, -3, 26, 4)):
        ellipsoid(body, (i, j, k), (r, r * .9, r * .85), cloud)
    bolt(body, [(3, -8, 29), (-3, -8, 24), (2, -8, 22), (-3, -7, 16), (1, -5, 14), (-1, -3, 8)], 2, lambda i, j, k: FLASH_GLOW)  # flash on its chest
    bolt(body, [(-4, 6, 30), (3, 7, 25), (-2, 7, 21), (3, 7, 15), (0, 7, 8)], 2, lambda i, j, k: FLASH_GLOW)
    head = {}
    ellipsoid(head, (0, -3, 34), (5, 5, 5.4), cloud)
    box(head, -4, 3, -9, -7, 30, 32, THUNDER_DARK)  # jaw
    for n, i in enumerate(range(-4, 4)):
        box(head, i, i, -10, -8, 32 + n % 2, 32 + n % 2, FLASH_GLOW)  # crackling mouth
    for points in (((-3, -3, 37), (-7, -3, 41), (-4, -2, 43), (-8, -1, 49)), ((3, -3, 37), (7, -3, 41), (4, -2, 43), (8, -1, 49)), ((0, -2, 38), (2, -1, 42), (-1, 0, 44), (0, 1, 48))):
        bolt(head, points, 2, lambda i, j, k: FLASH_GLOW)
    eyes = {}
    for s in (-1, 1):
        for n in range(3):
            i = (1 + n) if s > 0 else (-2 - n)
            box(eyes, i, i, -10, -9, 35, 35 + n, EYE)
            box(head, i, i, -8, -5, 35, 38, THUNDER_DARK)
    parts = {"Body": (body, (0, 0, 16)), "Head": (head, (0, -2, 30)), "Eyes": (eyes, (0, -2, 30))}
    arm = {}
    ellipsoid(arm, (10, 0, 25), (3.4, 3.4, 3.4), cloud)
    bolt(arm, [(11, 0, 24), (16, -2, 21), (13, -5, 18), (17, -10, 17)], 2, lambda i, j, k: FLASH_GLOW)
    for tip in ((14, -15, 15), (17, -16, 18), (20, -14, 15)):
        bolt(arm, [(17, -10, 17), ((17 + tip[0]) / 2 + 1, -12, tip[2] + 1), tip], 1.4, lambda i, j, k: FLASH_GLOW)
    ellipsoid(arm, (15, -4, 19.5), (2.6, 2.6, 2.2), cloud)
    both(parts, "Arm", arm, (10, 0, 25))
    return parts


def shocked_sailor():
    """A sailor in oilskins, struck by lightning: one half is still an X-ray picture."""
    def split(normal, bone):
        """Right of the crooked line you look straight through him."""
        def fn(i, j, k):
            if i < (-1 if k % 8 < 4 else 1):
                return normal(i, j, k)
            return bone(i, j, k)
        return fn

    oil = lambda i, j, k: OIL_DARK if (i * 5 + j * 3 + k * 7) % 19 == 0 else (OIL_LIGHT if (i + j + k) % 6 else OIL_MID)
    skin = lambda i, j, k: PALE_MID if (i * 3 + j * 5 + k) % 9 == 0 else PALE_LIGHT
    parts = {}
    right_leg = {}
    box(right_leg, -7, -2, -3, 2, 7, 13, oil)
    box(right_leg, -7, -2, -3, 2, 0, 7, KELP_DARK)
    box(right_leg, -7, -2, -6, -4, 0, 2, KELP_DARK)
    box(right_leg, -8, -1, -4, 3, 7, 8, KELP_LIGHT)
    parts["RightLeg"] = (right_leg, (-3.5, 0, 14))
    left_leg = {}
    box(left_leg, 1, 6, -3, 2, 0, 13, XRAY)
    box(left_leg, 1, 6, -6, -4, 0, 2, XRAY)
    box(left_leg, 3, 4, -4, -4, 3, 13, MASK)
    box(left_leg, 2, 5, -4, -4, 7, 8, MASK)
    for i in (2, 4, 6):
        box(left_leg, i - 1, i - 1, -7, -7, 0, 1, MASK)
    parts["LeftLeg"] = (left_leg, (3.5, 0, 14))
    torso = {}
    box(torso, -7, 6, -4, 3, 12, 30, split(oil, lambda i, j, k: XRAY))
    box(torso, -8, -1, -5, 4, 12, 13, OIL_MID)
    for k in (16, 20, 24, 28):
        box(torso, -3, -2, -5, -5, k, k, CHAR)
    for k in range(13, 31, 2):  # spine and ribs
        torso[(1, -5, k)] = MASK
        torso[(1, 4, k)] = MASK
    for k in range(18, 30, 3):
        box(torso, 1, 6, -5, -5, k, k, MASK)
        box(torso, 1, 6, 4, 4, k, k, MASK)
        box(torso, 7, 7, -4, 3, k, k, MASK)
    box(torso, 2, 5, -5, -5, 13, 14, MASK)
    for k in range(13, 31):  # the glowing seam
        x = -1 if k % 8 < 4 else 1
        torso[(x - 1, -5, k)] = torso[(x - 1, 4, k)] = FLASH_GLOW
    for i in range(-7, 0):
        hang(torso, i, 3, 11, (i * i) % 4, OIL_DARK)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    box(head, -5, 4, -6, 4, 31, 41, split(skin, lambda i, j, k: XRAY))
    box(head, 1, 4, -7, -7, 38, 40, MASK)  # half a skull
    box(head, 1, 4, -7, -7, 34, 35, MASK)
    box(head, 3, 4, -7, -7, 35, 38, MASK)
    for i in range(1, 5):
        head[(i, -7, 32)] = MASK if i % 2 else XRAY
        head[(i, -7, 33)] = MASK
    box(head, -4, -1, -7, -7, 31, 34, MOUTH)  # screaming half
    head[(-4, -7, 34)] = head[(-2, -7, 34)] = BONE
    for k, r in ((41, 8.6), (42, 8), (43, 6.4), (44, 6), (45, 5), (46, 3.4)):  # sou'wester
        disc(head, r, k, k, lambda i, j, kk: CHAR if (i * 3 + j * 5 + kk) % 13 < 2 else (OIL_MID if kk == 41 else OIL_LIGHT), (0, 0 if k > 42 else 1))
    for n, (x, y) in enumerate(((-7, 2), (-8, -2), (-7, 5), (6, 3), (7, -2), (6, 6), (-3, 7), (2, 7))):  # hair on end
        a = math.atan2(y, x)
        bolt(head, [(math.cos(a) * 5, math.sin(a) * 5, 36), (math.cos(a) * 8, math.sin(a) * 8, 38 + n % 3), (math.cos(a) * 10, math.sin(a) * 10, 36 + n % 4)], 1.4, lambda i, j, k: DRIFT_LIGHT)
    bolt(head, [(1, 0, 46), (3, 0, 50), (0, 0, 52), (2, 0, 57)], 2, lambda i, j, k: FLASH_GLOW)
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eye_boxes((-4, -3, 1, 2), -8, -8, 36, 37), (0, 0, 31))
    left = {}
    box(left, 7, 11, -16, 2, 25, 29, XRAY)
    box(left, 9, 9, -15, 1, 30, 30, MASK)
    box(left, 12, 12, -15, 1, 27, 27, MASK)
    box(left, 8, 10, -7, -5, 30, 30, MASK)
    for i in (7, 9, 11):
        box(left, i, i, -21, -17, 26, 26, MASK)
    parts["LeftArm"] = (left, (9, 0, 28))
    right = {}
    box(right, -12, -8, -11, 2, 25, 30, oil)
    box(right, -13, -7, -12, -11, 24, 31, OIL_MID)
    box(right, -12, -9, -16, -13, 25, 28, skin)
    box(right, -11, -10, -16, -15, 10, 42, lambda i, j, k: CHAR if k % 6 else STEEL_MID)  # burnt umbrella
    for n in range(8):
        a = n * math.tau / 8
        tube(right, [(-10.5, -15, 42, .8), (-10.5 + math.cos(a) * 4, -15 + math.sin(a) * 4, 45, .8), (-10.5 + math.cos(a) * 7, -15 + math.sin(a) * 7, 44 + n % 3 * 2, .7)], lambda i, j, k: STEEL_LIGHT)
    for i, j, n in ((-14, -15, 3), (-8, -18, 4), (-9, -11, 3)):
        hang(right, i, j, 44, n, CHAR)
    parts["RightArm"] = (right, (-10, 0, 28))
    return parts


def storm_gunner():
    """The mad weatherman: a copper coil on his back, a weathercock on his hat, a lightning cannon in his arms."""
    coat = lambda i, j, k: TAR_DARK if (i * 3 + j + k * 5) % 13 == 0 or k % 8 == 0 else TAR_LIGHT
    skin = lambda i, j, k: PALE_MID if (i * 3 + j * 5 + k) % 8 == 0 else PALE_LIGHT
    copper = lambda i, j, k: PATINA if (i * 5 + j * 3 + k * 7) % 11 < 2 else (COPPER_LIGHT if (i + j + k) % 4 == 0 else COPPER_MID)
    parts = {}
    leg = {}
    box(leg, 1, 6, -3, 2, 4, 13, lambda i, j, k: NAVY if (i + k) % 6 else THUNDER_DARK)
    box(leg, 1, 6, -4, 3, 0, 4, CHAR)
    box(leg, 1, 6, -6, -5, 0, 2, CHAR)
    box(leg, 0, 7, -5, 4, 4, 5, COPPER_MID)
    both(parts, "Leg", leg, (3.5, 0, 14))
    torso = {}
    box(torso, -7, 6, -4, 3, 13, 30, coat)
    for k in range(8, 13):  # long coat tails
        box(torso, -8, 7, 2, 4, k, k, coat)
        box(torso, -8, -7, -4, 4, k, k, coat)
        box(torso, 6, 7, -4, 4, k, k, coat)
    box(torso, -7, 6, -5, -5, 15, 17, LEATHER)
    ring_y(torso, (0, 24), 0, 3.4, -5, -5, BRASS)  # barometer on his chest
    ring_y(torso, (0, 24), 0, 2.4, -6, -6, MASK)
    for p in ((0, 24), (1, 25), (1, 26), (-1, 23)):
        torso[(p[0], -7, p[1])] = RED
    box(torso, -4, 3, 4, 6, 16, 28, WOOD_DARK)
    for k in range(15, 46):  # the coil
        disc(torso, 2.2, k, k, COPPER_DARK, (0, 9))
        if k % 3 == 0 and k < 41:
            for n in range(40):
                a = n * math.tau / 40
                torso[(round(math.cos(a) * 4 - .5), round(9 + math.sin(a) * 4 - .5), k + (n > 20))] = copper(n, 0, k)
    for n in range(40):  # ring on top
        a = n * math.tau / 40
        ellipsoid(torso, (math.cos(a) * 5, 9 + math.sin(a) * 5, 45), (1.6, 1.6, 1.6), copper)
    ellipsoid(torso, (0, 9, 49), (2.8, 2.8, 2.8), lambda i, j, k: COIL_GLOW)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    box(head, -5, 4, -6, 3, 31, 41, skin)
    box(head, -1, 0, -8, -7, 34, 37, skin)
    box(head, -4, 3, -7, -7, 32, 33, MOUTH)
    for i in range(-4, 4, 2):
        head[(i, -7, 33)] = BONE
    for i in range(-5, 5):  # wild sideburns and a pointed beard
        hang(head, i, -6, 30, 4 - int(abs(i + .5)) // 2, MASK_DARK)
    for s in (-1, 1):
        box(head, 5 if s > 0 else -7, 6 if s > 0 else -6, -3, 2, 32, 39, lambda i, j, k: MASK if (i + j + k) % 3 else MASK_DARK)
        ring_y(head, (3 * s, 37), 0, 2.6, -8, -7, COPPER_MID)
    for k, r in ((41, 8), (42, 5.8), (43, 5.8), (44, 5.4), (45, 4.4)):
        disc(head, r, k, k, COPPER_MID if k == 42 else TAR_DARK, (0, -1))
    box(head, -1, 0, -2, -1, 46, 51, BRASS)  # weathercock
    box(head, -5, 4, -2, -1, 49, 49, BRASS)
    head[(-5, -1, 50)] = head[(-5, -1, 48)] = BRASS
    for n, (a, b) in enumerate(((-3, 3), (-4, 3), (-4, 2), (-2, 1), (2, 4))):
        box(head, a, b, -2, -1, 52 + n, 52 + n, GOLD)
    box(head, 3, 4, -2, -1, 56, 58, GOLD), box(head, 5, 5, -2, -1, 56, 56, ORANGE), box(head, 3, 3, -2, -1, 59, 59, RED)
    box(head, -5, -4, -2, -1, 54, 57, GOLD)
    eyes = {}
    for s in (-1, 1):
        ring_y(eyes, (3 * s, 37), 0, 1.7, -9, -9, EYE)
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    right = {}
    tube(right, [(-9, 0, 27, 2.8), (-11, -3, 21, 2.6), (-8, -8, 19, 2.3)], coat)
    ellipsoid(right, (-7, -9, 19), (2, 2, 2), skin)
    for j in range(-26, 3):  # the cannon, held at his hip
        r = 2.4 if j > -18 else 1.5
        ring_y(right, (-7, 18), 0, r, j, j, COPPER_DARK if j > -18 else STEEL_MID)
        if j in (-18, -14, -10, 1, 2):
            ring_y(right, (-7, 18), 0, 3.6, j, j, BRASS)
        elif j % 2 == 0 and -18 < j:
            ring_y(right, (-7, 18), 2.2, 3.4, j, j, copper)
    for s in (-1, 1):  # two prongs with a spark between them
        tube(right, [(-7, -22, 18, 1.2), (-7 + 4 * s, -25, 18, 1), (-7 + 3 * s, -29, 18, .9)], lambda i, j, k: STEEL_LIGHT)
    ellipsoid(right, (-7, -28, 18), (1.8, 1.8, 1.8), lambda i, j, k: COIL_GLOW)
    parts["RightArm"] = (right, (-9, 0, 27))
    left = {}
    tube(left, [(8, 0, 27, 2.8), (9, -5, 21, 2.6), (1, -12, 19, 2.2)], coat)
    ellipsoid(left, (-2, -13, 19), (2.2, 2.2, 2.2), skin)
    parts["LeftArm"] = (left, (8, 0, 27))
    return parts


ROLES = [
    ("SporeZombie", spore_zombie, VOXEL), ("SporeBoar", spore_boar, VOXEL), ("SporeBall", spore_ball, VOXEL),
    ("LightningBeing", lightning_being, VOXEL), ("ShockedSailor", shocked_sailor, VOXEL), ("StormGunner", storm_gunner, VOXEL),
]
