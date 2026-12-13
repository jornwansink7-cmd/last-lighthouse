# The nine enemies of the ghost lighthouse (block 3c). Same rules as theme_shapes_a.py and _a2.py.
import math

import voxel_kit as kit
from theme_shapes_a import both, eye_boxes
from theme_shapes_a2 import CRACKS, angry_eyes, disc, green_cross, shield_cracks
from voxel_kit import box, cracks, ellipsoid, front_of, hang, limb, mirror, ramp, speckle, tube

globals().update(kit.COLORS)

VOXEL = 0.125
BIG = 0.375


def bone(i, j, k):
    return BONE_MID if (i * 3 + j * 5 + k * 7) % 11 == 0 else BONE


def stone(jitter=.3):
    return ramp([(10, GRAVE_DARK), (24, GRAVE_MID), (99, GRAVE_LIGHT)], jitter)


def skull(vox, cx, cy, k0, size=1.0):
    """A skull from its teeth (k0) upwards, looking at -Y."""
    r = 5.5 * size
    ellipsoid(vox, (cx, cy, k0 + 9 * size), (r, r * 1.05, 5.6 * size), bone)
    half = int(round(3 * size))
    box(vox, cx - half, cx + half - 1, round(cy - r * .9), round(cy), k0 + 1, round(k0 + 5 * size), bone)
    front = front_of(vox)
    for i in range(cx - half, cx + half):  # teeth
        j = front[(i, k0 + 2)]
        for k in (k0 + 1, k0 + 2, k0 + 3):
            vox[(i, j, k)] = MOUTH if k == k0 + 2 or (i - cx) % 2 == 0 and k == k0 + 3 else BONE
    nose = round(k0 + 5.5 * size)
    for i in (cx - 1, cx):
        for k in (nose, nose + 1):
            if (i, k) in front:
                vox[(i, front[(i, k)], k)] = MOUTH


def skeleton():
    """The bones of an old lighthouse keeper: cap, torn coat and bare ribs."""
    parts = {}
    leg = {}
    box(leg, 2, 4, -1, 1, 1, 13, bone)
    for k in (6, 7):
        box(leg, 1, 5, -2, 2, k, k, BONE)  # knee
    box(leg, 3, 3, -1, 1, 2, 5, MOUTH)
    box(leg, 1, 5, -5, 2, 0, 1, bone)
    for i in (2, 4):
        leg.pop((i, -5, 0)), leg.pop((i, -5, 1))
    both(parts, "Leg", leg, (3, 0, 14))
    torso = {}
    box(torso, -5, 4, -2, 2, 13, 16, bone)  # hips
    box(torso, -2, 1, -3, -3, 14, 15, MOUTH)
    box(torso, -1, 0, 0, 2, 14, 30, BONE_MID)  # spine
    for k in (18, 21, 24, 27):  # ribs
        half = 6 if k > 19 else 5
        for i in range(-half, half):
            edge = i in (-half, half - 1)
            box(torso, i, i, -3 if not edge else -2, -3 if not edge else 2, k, k + 1, BONE if k % 2 else BONE_MID)
            box(torso, i, i, 3, 3, k, k + 1, BONE_MID)
    box(torso, -1, 0, -4, -4, 18, 28, BONE)
    for (i0, i1) in ((-8, -6), (5, 7)):  # open coat
        box(torso, i0, i1, -4, 4, 12, 29, lambda i, j, k: NAVY if k > 13 + (i * 3 + j) % 4 or k > 16 else WATER_DEEP)
    box(torso, -8, 7, 4, 5, 10, 29, NAVY)
    for i in range(-8, 8):
        hang(torso, i, 5, 9, (i * 5) % 4, NAVY)
    for s in (-1, 1):
        box(torso, 5 if s > 0 else -8, 7 if s > 0 else -6, -5, 4, 28, 30, WATER_DEEP)
        for k in (16, 20, 24):
            torso[(5 if s > 0 else -6, -5, k)] = BRASS
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    box(head, -1, 0, -1, 1, 30, 32, BONE_MID)
    skull(head, 0, -1, 30)
    for s in (-1, 1):
        ellipsoid(head, (2.6 * s, -6, 39), (2, 1.8, 2), lambda i, j, k: MOUTH)
    disc(head, 6.4, 42, 43, WATER_DEEP, (0, -1))  # cap
    disc(head, 7, 44, 46, NAVY, (0, -1))
    box(head, -5, 4, -10, -7, 42, 42, MOUTH)
    box(head, -1, 0, -9, -8, 43, 45, BRASS)
    eyes = eye_boxes((-3, 2), -8, -8, 38, 39)
    parts["Head"] = (head, (0, 0, 30))
    parts["Eyes"] = (eyes, (0, 0, 30))
    arm = {}
    box(arm, 8, 11, -4, 3, 24, 29, NAVY)
    for j in (-5, -4):
        hang(arm, 8 + (j % 2) * 2, j, 23, 3, NAVY)
    box(arm, 9, 10, -14, -4, 25, 27, bone)
    box(arm, 8, 11, -9, -8, 25, 27, BONE)
    box(arm, 8, 11, -16, -14, 25, 26, BONE)
    for i in (7, 9, 11):
        box(arm, i, i, -20, -16, 25, 25, BONE)
        arm[(i, -20, 24)] = BONE_DARK
    both(parts, "Arm", arm, (9.5, 0, 27))
    return parts


def ghost_hound():
    """A dead hound: ribs show, its legs fade into mist and a blue flame burns along its neck."""
    coat = ramp([(8, GHOST_LIGHT), (12, GHOST_MID), (17, GHOST_DARK), (99, WATER_DEEP)], .35)
    body = {}
    ellipsoid(body, (0, -5, 15), (4.6, 6.5, 5.5), coat)
    ellipsoid(body, (0, 5, 15), (3.4, 6.5, 3.8), coat)
    for j in (-6, -3, 0):  # ribs
        for (i, b, k) in list(body):
            if b == j and k < 18 and (i + (1 if i > 0 else -1), b, k) not in body:
                body[(i, b, k)] = BONE
    for n, j in enumerate(range(-10, 9, 2)):  # flames on the back
        top = max((k for (i, b, k) in body if b == j and i == 0), default=17)
        h = (5, 7, 5, 6, 4, 4, 3, 3, 2, 2)[n]
        box(body, -1, 0, j, j, top + 1, top + h, GHOST_GLOW)
        box(body, -1, 0, j + 1, j + 1, top + 1, top + max(1, h - 3), GHOST_GLOW)
    head = {}
    tube(head, [(0, -8, 17, 3), (0, -11, 21, 2.8)], coat)
    ellipsoid(head, (0, -13, 23), (4, 4.4, 3.8), coat)
    box(head, -3, 2, -22, -16, 22, 24, GHOST_MID)
    box(head, -2, 1, -23, -22, 24, 24, BAT_DARK)
    box(head, -3, 2, -21, -14, 17, 18, GHOST_DARK)  # dropped jaw
    box(head, -2, 1, -20, -14, 19, 19, MOUTH)
    for j in (-21, -19, -17):
        for i in (-3, 2):
            head[(i, j, 21)] = BONE
            head[(i, j + 1, 19)] = BONE
    for s in (-1, 1):  # torn ears
        for a, k0, k1 in ((2, 26, 30), (3, 26, 32), (4, 25, 29)):
            i = a if s > 0 else -a - 1
            box(head, i, i, -12, -10, k0, k1 - (s > 0) * 2, WATER_DEEP)
    eyes = {}
    for i in (-4, 2):
        box(eyes, i, i + 1, -18, -17, 25, 26, GHOST_GLOW)
        box(head, i, i + 1, -16, -14, 24, 27, MOUTH)
    parts = {"Body": (body, (0, 0, 15)), "Head": (head, (0, -8, 17)), "Eyes": (eyes, (0, -8, 17))}
    for name, j in (("FrontLeg", -7), ("BackLeg", 7)):
        leg = {}
        back = int(j > 0)
        box(leg, 2, 4, j - 2, j + 1 + back, 9, 15, coat)
        box(leg, 2, 4, j - 1 + back, j + back, 4, 9, GHOST_MID)
        for i, b, k in ((2, j, 3), (3, j, 3), (3, j, 2), (4, j + 1, 2), (2, j - 1, 1), (3, j + 1, 0), (4, j - 1, 0)):  # mist
            leg[(i, b + back, k)] = GHOST_LIGHT
        both(parts, name, leg, (3, j, 14))
    tail = {}
    tube(tail, [(0, 11, 16, 1.6), (0, 16, 18, 1.6), (0, 20, 16, 1.3), (0, 25, 19, .9)], lambda i, j, k: GHOST_DARK if j < 15 else (GHOST_MID if j < 21 else GHOST_LIGHT))
    parts["Tail"] = (tail, (0, 11, 16))
    return parts


def vampire_bat():
    """A fat bat with huge ears and leathery wings."""
    fur = ramp([(8, BAT_LIGHT), (12, BAT_MID), (99, BAT_DARK)], .3)
    body = {}
    ellipsoid(body, (0, 0, 9), (5, 5.5, 6), fur)
    front = front_of(body)
    for (i, k), j in front.items():
        if k < 12 and abs(i + .5) < 3.5:
            body[(i, j, k)] = BAT_LIGHT if (i + k) % 3 else PINK
    for i in (-3, 2):  # feet
        box(body, i, i, -1, 0, 1, 3, BAT_DARK)
        for a in (i - 1, i + 1):
            box(body, a, a, -3, -1, 1, 1, BONE_DARK)
    head = {}
    ellipsoid(head, (0, -5, 16), (5.5, 5, 5), fur)
    for s in (-1, 1):
        for a, k0, k1 in ((2, 20, 25), (3, 19, 28), (4, 19, 30), (5, 18, 28), (6, 18, 25)):  # ears
            i = a if s > 0 else -a - 1
            box(head, i, i, -5, -3, k0, k1, BAT_DARK)
            if 2 < a < 6:
                box(head, i, i, -6, -6, k0 + 1, k1 - 3, PINK)
    box(head, -2, 1, -11, -9, 14, 16, PINK)  # snout
    head[(-2, -11, 16)] = head[(1, -11, 16)] = BAT_DARK
    box(head, -3, 2, -10, -9, 12, 13, MOUTH)
    for i in (-3, 2):
        box(head, i, i, -11, -11, 10, 13, BONE)
    eyes = {}
    for i in (-4, 2):
        box(eyes, i, i + 1, -11, -10, 17, 18, EYE)
        box(head, i, i + 1, -9, -8, 16, 19, BAT_DARK)
    for p in eyes:
        head.pop(p, None)
    parts = {"Body": (body, (0, 0, 9)), "Head": (head, (0, -3, 13)), "Eyes": (eyes, (0, -3, 13))}
    wing = {}
    fingers = (4, 12, 18, 24)
    for n in range(4, 25):
        up = 11 + n // 4 if n < 13 else 14 - (n - 13) // 4
        front_j = -4 + abs(n - 12) // 3
        gap = min(abs(n - f) for f in fingers)
        rear = 12 - n // 4 - gap
        for j in range(front_j, rear + 1):
            wing[(n, j, up)] = BAT_DARK if n in fingers or j == front_j else (BAT_LIGHT if (j - front_j) > 7 else BAT_MID)
        box(wing, n, n, front_j, front_j + 1, up, up + 1, BAT_DARK)
    box(wing, 12, 13, -6, -5, 14, 16, BONE)  # thumb claw
    both(parts, "Wing", wing, (4, 0, 11))
    return parts


def crawling_ghost():
    """A long white ghost that drags itself along by its claws; its end fades into wisps."""
    sheet = ramp([(6, GHOST_DARK), (10, GHOST_MID), (99, GHOST_LIGHT)], .3)
    body = {}
    tube(body, [(0, -6, 12, 6), (0, 0, 11, 6.2), (0, 6, 9, 5)], sheet)
    ellipsoid(body, (0, -7, 14), (6.6, 6, 6.4), sheet)
    for (i, j) in sorted({(i, j) for (i, j, k) in body}):  # ragged hem
        if abs(i + .5) > 3.5 and j > -8:
            low = min(k for (a, b, k) in body if a == i and b == j)
            hang(body, i, j, low - 1, (i * 5 + j * 3) % 4, GHOST_MID)
    front = front_of(body)
    for i in range(-3, 3):  # screaming mouth
        for k in range(7, 13):
            if (i, k) in front and ((i + .5) / 3.2) ** 2 + ((k - 9.5) / 3.4) ** 2 <= 1:
                body[(i, front[(i, k)], k)] = MOUTH
    eyes = {}
    for i in (-5, -4, -3, 2, 3, 4):
        for k in (14, 15, 16, 17):
            if (i, k) in front and not (i in (-5, 4) and k in (14, 17)):
                j = front[(i, k)]
                body[(i, j, k)] = MOUTH
                if k in (15, 16) and i in (-4, -3, 2, 3):
                    eyes[(i, j - 1, k)] = GHOST_GLOW
    for i, j, k in ((-6, -2, 12), (5, 1, 13), (-5, 5, 10)):  # chain
        ellipsoid(body, (i, j, k), (1.6, 1.6, 1.6), lambda a, b, c: IRON)
    parts = {"Body": (body, (0, 0, 10)), "Eyes": (eyes, (0, 0, 10))}
    claw = {}
    tube(claw, [(5, -6, 12, 2), (10, -9, 11, 1.8), (11, -15, 6, 1.6)], sheet)
    box(claw, 8, 13, -19, -15, 3, 5, GHOST_MID)
    for i in (8, 10, 12):
        box(claw, i, i, -23, -19, 2, 3, GHOST_LIGHT)
        claw[(i, -24, 1)] = claw[(i, -23, 1)] = GHOST_DARK
    box(claw, 9, 12, -13, -12, 5, 11, IRON)  # shackle
    both(parts, "Claw", claw, (5, -5, 12))
    tail = {}
    tube(tail, [(0, 9, 8, 4.2), (2, 14, 7, 3), (-1, 19, 6, 2), (2, 24, 7, 1)], lambda i, j, k: GHOST_LIGHT if j < 15 else (GHOST_MID if j < 20 else GHOST_DARK))
    for n, (i, j) in enumerate(((3, 11), (-4, 12), (4, 16), (-2, 18))):
        tube(tail, [(i, j, 7, 1.2), (i * 1.6, j + 6, 6 + n % 3, .8)], lambda a, b, c: GHOST_MID)
    parts["Tail"] = (tail, (0, 8, 9))
    return parts


def cauldron_witch():
    """A green witch behind a bubbling cauldron; she throws its brew."""
    parts = {}
    leg = {}
    box(leg, 2, 4, -1, 1, 2, 9, lambda i, j, k: WITCH_LIGHT if k % 4 < 2 else PUMPKIN_MID)  # striped stockings
    box(leg, 1, 5, -4, 2, 0, 2, MOUTH)
    box(leg, 2, 4, -6, -5, 0, 1, MOUTH)
    box(leg, 2, 4, -5, -5, 2, 2, BRASS)
    both(parts, "Leg", leg, (3, 0, 9))
    torso = {}
    for k in range(6, 28):
        r = 5 + max(0, 18 - k) * .3 if k < 22 else 5.4
        disc(torso, r, k, k, lambda i, j, kk, k=k: WITCH_DARK if (math.atan2(j + .5, i + .5) * 4) % 2 < 1 and k < 18 else WITCH_LIGHT)
    disc(torso, 5.6, 18, 19, PUMPKIN_DARK)
    for k in range(13, 23):  # cauldron on a strap
        r = 6.4 - abs(k - 17) * .35 if k < 22 else 6.6
        disc(torso, r, k, k, IRON_DARK if k < 22 else IRON, (0, -10))
    disc(torso, 5, 22, 22, ALIEN_GLOW, (0, -10))
    for i, j, k in ((-2, -11, 23), (1, -9, 23), (2, -12, 23), (-1, -8, 24)):  # bubbles
        box(torso, i, i + 1, j, j + 1, k, k, ALIEN_GLOW)
    for i, n in ((-4, 4), (1, 6), (3, 3)):  # overflow
        hang(torso, i, -17 + (abs(i) > 2), 21, n, ALIEN_GLOW)
    parts["Torso"] = (torso, (0, 0, 9))
    head = {}
    box(head, -5, 4, -5, 4, 28, 37, WITCH_SKIN)
    box(head, -6, 5, -2, 5, 24, 38, lambda i, j, k: GRAVE_LIGHT if (i + j) % 3 else GRAVE_MID)  # grey hair
    box(head, -5, 4, -5, -3, 28, 37, WITCH_SKIN)
    tube(head, [(0, -6, 33, 1.3), (0, -10, 32, 1.1), (0, -11, 30, .9)], lambda i, j, k: WITCH_SKIN)  # hooked nose
    head[(0, -10, 33)] = SLIME_DARK
    box(head, -1, 0, -7, -5, 25, 28, WITCH_SKIN)
    for i in range(-4, 4):
        head[(i, -6, 29 + (abs(i + .5) > 2.6))] = MOUTH
    head[(-2, -6, 30)] = BONE
    for s in (-1, 1):
        for a in range(1, 5):
            head[(a if s > 0 else -a - 1, -6, 36 + a // 3)] = GRAVE_MID
    disc(head, 10.5, 38, 38, WITCH_DARK)  # pointed hat
    for n in range(14):
        r = 6.2 - n * .42
        disc(head, max(1, r), 39 + n, 39 + n, PUMPKIN_MID if n in (1, 2) else WITCH_DARK, (0, max(0, n - 7) // 2))
    box(head, -2, 1, -7, -7, 40, 42, BRASS)
    tube(head, [(0, 4, 51, 1.3), (1, 7, 50, 1)], lambda i, j, k: WITCH_DARK)
    eyes = eye_boxes((-4, -3, 2, 3), -6, -6, 33, 34)
    parts["Head"] = (head, (0, 0, 27))
    parts["Eyes"] = (eyes, (0, 0, 27))
    for side in (1, -1):
        arm = {}
        dj, _ = limb(arm, 6, 9, -2, 2, 26, 9, lambda i, j, k: WITCH_LIGHT if k > 18 else WITCH_DARK, slope=.8)
        box(arm, 7, 9, -6 + dj, -3 + dj, 18, 20, WITCH_SKIN)
        if side < 0:  # ladle
            tube(arm, [(8, -5 + dj, 19, .9), (8, -12, 33, .9)], lambda i, j, k: WOOD_LIGHT)
            ellipsoid(arm, (8, -13, 35), (3, 3, 2.4), lambda i, j, k: ALIEN_GLOW if k > 35 else IRON)
            arm = mirror(arm)
        parts["LeftArm" if side > 0 else "RightArm"] = (arm, (7 * side, 0, 25))
    return parts


def burning_pumpkin():
    """A carved pumpkin on vine legs; fire shines through its grin and burns out of the top."""
    body = {}
    for k in range(6, 26):
        z = (k + .5 - 15.5) / 10
        r = 10 * math.sqrt(max(0, 1 - z * z)) ** .8
        for i in range(-12, 12):
            for j in range(-12, 12):
                a = math.atan2(j + .5, i + .5)
                groove = math.cos(a * 9)
                if math.hypot(i + .5, j + .5) <= r + groove * .7:
                    body[(i, j, k)] = PUMPKIN_DARK if groove < -.55 else (PUMPKIN_LIGHT if k > 19 else PUMPKIN_MID)
    front = front_of(body)
    for i in range(-7, 7):  # wide grin with square teeth
        up = (abs(i + .5) > 4) + (abs(i + .5) > 6)
        for k in range(9 + up, 14 + up):
            tooth = (k > 11 + up and i in (-4, -3, 2, 3)) or (k < 11 + up and i in (-1, 0))
            if (i, k) in front and not tooth:
                body[(i, front[(i, k)], k)] = SAND_GLOW
    eyes = {}
    for s in (-1, 1):  # triangles
        for a in range(2, 7):
            for k in range(17, 18 + min(a - 2, 6 - a) * 2):
                i = a if s > 0 else -a - 1
                if (i, k) in front:
                    body[(i, front[(i, k)], k)] = PUMPKIN_DARK
                    eyes[(i, front[(i, k)] - 1, k)] = EYE
    disc(body, 5, 24, 26, SOIL_MID)  # burnt rim
    disc(body, 3.4, 26, 27, LEAF_DARK)
    tube(body, [(4, 2, 26, 1), (8, 1, 28, .9), (9, -3, 25, .8)], lambda i, j, k: LEAF_MID)
    fuse = {}
    for i, j, h in ((-2, -1, 3), (-1, -2, 4), (0, -2, 3), (-1, -1, 7), (0, -1, 5), (1, -1, 3), (-2, 0, 4), (-1, 0, 6), (0, 0, 8), (1, 0, 5), (-1, 1, 3), (0, 1, 4)):
        box(fuse, i, i, j, j, 28, 27 + h, ORANGE_GLOW)
    parts = {"Body": (body, (0, 0, 6)), "Eyes": (eyes, (0, 0, 6)), "Fuse": (fuse, (0, 0, 28))}
    leg = {}
    tube(leg, [(3, 0, 7, 1.5), (5, 0, 4, 1.4), (4, -1, 1, 1.5)], lambda i, j, k: LEAF_MID if k % 3 else LEAF_DARK)
    box(leg, 2, 6, -5, 1, 0, 1, LEAF_DARK)
    both(parts, "Leg", leg, (3, 0, 7))
    arm = {}
    tube(arm, [(9, 0, 17, 1.2), (13, -1, 19, 1.1), (15, -4, 23, 1)], lambda i, j, k: LEAF_MID if (i + k) % 4 else LEAF_DARK)
    for tip in ((18, -5, 25), (14, -6, 27), (13, -7, 23)):
        tube(arm, [(15, -4, 23, .9), (*tip, .8)], lambda i, j, k: LEAF_LIGHT)
    both(parts, "Arm", arm, (9, 0, 17))
    return parts


LETTERS = {"R": ("110", "101", "110", "101", "101"), "I": ("1", "1", "1", "1", "1"), "P": ("110", "101", "110", "100", "100")}


def grave_knight():
    """A dead knight in rusty armour who hides behind his own tombstone."""
    plate = lambda i, j, k: RUST if (i * 5 + j * 3 + k * 7) % 9 == 0 else (IRON if (i + j + k) % 5 else GRAVE_MID)
    parts = {}
    leg = {}
    box(leg, 2, 5, -2, 1, 2, 13, bone)
    box(leg, 1, 6, -3, 2, 0, 5, plate)
    box(leg, 1, 6, -6, -4, 0, 2, plate)
    box(leg, 1, 6, -4, 2, 7, 10, plate)
    both(parts, "Leg", leg, (3.5, 0, 14))
    torso = {}
    box(torso, -7, 6, -4, 3, 14, 17, SOIL_MID)
    box(torso, -8, 7, -5, 4, 18, 30, plate)
    for k in (20, 23, 26):  # hole with ribs
        box(torso, 1, 5, -5, -5, k, k + 1, BONE)
        box(torso, 1, 5, -5, -5, k + 2, k + 2, MOUTH)
    for s in (-1, 1):
        ellipsoid(torso, (9.5 * s, 0, 30), (3.6, 4.6, 3.2), plate)
    for i in range(-7, 7):  # rotten cape
        hang(torso, i, 5, 30, 16 + (i * 7) % 8, WITCH_DARK if i % 3 else BAT_MID)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    skull(head, 0, -1, 30)
    for s in (-1, 1):
        ellipsoid(head, (2.6 * s, -6, 39), (2, 1.8, 2), lambda i, j, k: MOUTH)
    for k in range(35, 46):  # open helmet
        r = 6.8 if k < 42 else 6.8 - (k - 41) * 1.1
        for i in range(-8, 8):
            for j in range(-8, 8):
                d = math.hypot(i + .5, j + 1.5)
                if d <= r and (d > r - 1.6 or k > 42) and (j > -4 or k > 41):
                    head[(i, j, k)] = plate(i, j, k)
    box(head, -1, 0, -9, -7, 37, 43, GRAVE_LIGHT)  # nose guard
    tube(head, [(0, 0, 46, 1.2), (0, 4, 50, 1.4), (0, 9, 48, 1)], lambda i, j, k: PARKA_DARK)  # worn plume
    eyes = eye_boxes((-4, -3, 2, 3), -8, -8, 38, 39)
    parts["Head"] = (head, (0, 0, 30))
    parts["Eyes"] = (eyes, (0, 0, 30))
    left = {}
    dj, _ = limb(left, 9, 12, -3, 2, 28, 11, plate, slope=.5)
    box(left, 9, 12, -4 + dj, 1 + dj, 14, 18, GRAVE_DARK)
    parts["LeftArm"] = (left, (10.5, 0, 28))
    right = {}
    box(right, -12, -11, -2, 1, 21, 28, bone)
    box(right, -13, -10, -4, 1, 14, 21, plate)
    box(right, -12, -11, -6, 1, 15, 16, SOIL_MID)
    box(right, -12, -11, -7, -7, 11, 20, GRAVE_LIGHT)
    for j in range(-27, -7):  # notched sword
        if j not in (-13, -20):
            box(right, -12, -11, j, j, 14 if j % 5 else 15, 17, RUST if j % 6 == 0 else GRAVE_LIGHT)
    box(right, -12, -11, -20, -20, 15, 17, RUST)
    box(right, -12, -11, -13, -13, 15, 17, RUST)
    parts["RightArm"] = (right, (-11, 0, 28))
    shield = {}
    for i in range(-11, 11):  # tombstone with a round top
        for k in range(1, 36):
            top = 24 + 11 * math.sqrt(max(0, 1 - ((i + .5) / 11) ** 2))
            if k <= top:
                edge = k > top - 2 or i in (-11, 10)
                box(shield, i, i, -14, -10, k, k, stone()(i, 0, k))
                if edge:
                    shield[(i, -15, k)] = GRAVE_LIGHT
    for i in range(-12, 12):
        box(shield, i, i, -15, -9, 1, 3, GRAVE_DARK)
    i = -5
    for letter in "RIP":
        for row, line in enumerate(LETTERS[letter]):
            for col, bit in enumerate(line):
                if bit == "1":
                    box(shield, i + col, i + col, -14, -14, 26 - row * 2, 27 - row * 2, MOUTH)
        i += len(LETTERS[letter][0]) + 1 + (letter == "I") * 0 + 0
    for n, k in enumerate((14, 11)):
        box(shield, -6 + n, 5 - n, -14, -14, k, k, GRAVE_DARK)
    for i in range(-11, 11):  # moss
        hang(shield, i, -15, 4 + (i * 7) % 5, 1 + (i * 3) % 4, LEAF_MID if i % 3 else LEAF_DARK)
    tube(shield, [(8, -15, 30, 1), (9, -15, 20, .9)], lambda a, b, c: LEAF_DARK)
    parts["Shield"] = (shield, (0, -10, 18))
    parts["ShieldCracks"] = (shield_cracks(shield, CRACKS), (0, -10, 18))
    return parts


def ghost_nurse():
    """A floating nurse with an infusion stand; below her apron there is only mist."""
    torso = {}
    for k in range(2, 14):  # mist
        r = 2 + k * .36
        c = math.sin(k * .7) * 1.4
        for i in range(-9, 9):
            for j in range(-9, 9):
                if math.hypot(i + .5 - c, j + .5) <= r + ((i * 3 + j * 5 + k) % 3) * .4:
                    torso[(i, j, k)] = GHOST_DARK if k < 5 else (GHOST_MID if k < 10 else GHOST_LIGHT)
    for k in range(13, 30):  # dress
        half = 5 + max(0, 19 - k) // 2
        box(torso, -half, half - 1, -4, 3, k, k, lambda i, j, kk: GHOST_DARK if i % 4 == 0 else GHOST_MID)
    for k in range(11, 28):  # apron
        half = 4 if k > 19 else 5
        box(torso, -half, half - 1, -5, -5, k, k, SUIT_LIGHT)
    speckle(torso, PARKA_DARK, .05, lambda i, j, k: j == -5 and k < 19)
    box(torso, -6, 5, -5, 4, 19, 20, SUIT_MID)
    for s in (-1, 1):
        ellipsoid(torso, (6 * s, 0, 28), (2.6, 3.4, 2.6), lambda i, j, k: SUIT_LIGHT)
    parts = {"Torso": (torso, (0, 0, 14)), "Cross": (green_cross(torso, -6, 23), (0, 0, 14))}
    head = {}
    box(head, -1, 0, -1, 1, 29, 31, GHOST_MID)
    ellipsoid(head, (0, -1, 36), (5, 5, 5.5), lambda i, j, k: GHOST_LIGHT)
    for k in range(26, 43):  # long black hair
        for i in range(-7, 7):
            for j in range(-4, 6):
                d = ((i + .5) / 6.4) ** 2 + (j / 5.6) ** 2
                if .55 < d <= 1 and (j > -3 or k > 39) and k > 26 + (i * 5 + j) % 4:
                    head[(i, j, k)] = BAT_DARK if (i + j) % 4 else BAT_MID
    front = front_of(head)
    for i in (-3, -2, 1, 2):
        for k in (35, 36, 37):
            head[(i, front[(i, k)], k)] = MOUTH
    for i in range(-2, 2):  # stitched mouth
        head[(i, front[(i, 32)], 32)] = MOUTH
        if i % 2:
            head[(i, front[(i, 33)], 33)] = MOUTH
    box(head, -5, 4, -5, 2, 42, 43, SUIT_LIGHT)  # cap
    for k in range(44, 48):
        box(head, -5 - (k > 45), 4 + (k > 45), -5, -4, k, k, SUIT_LIGHT)
    box(head, -1, 0, -6, -6, 43, 47, PARROT_RED)
    box(head, -3, 2, -6, -6, 45, 45, PARROT_RED)
    eyes = {}
    for i in (-3, 1):
        for a in (i, i + 1):
            eyes[(a, front[(a, 36)] - 1, 36)] = GREEN_GLOW
            eyes[(a, front[(a, 35)] - 1, 35)] = GREEN_GLOW
    parts["Head"] = (head, (0, 0, 29))
    parts["Eyes"] = (eyes, (0, 0, 29))
    left = {}
    dj, _ = limb(left, 6, 8, -2, 1, 27, 10, lambda i, j, k: SUIT_LIGHT if k > 24 else GHOST_LIGHT, slope=.9)
    for i in (6, 7, 8):
        box(left, i, i, -7 + dj, -3 + dj, 18 + i % 2, 18 + i % 2, GHOST_LIGHT)
    ellipsoid(left, (7.5, -5 + dj, 21), (2.2, 3, 2.2), lambda i, j, k: SUIT_LIGHT if j % 2 else PARROT_RED)  # roll of bandage
    parts["LeftArm"] = (left, (6.5, 0, 26))
    right = {}
    dj, _ = limb(right, -9, -7, -2, 1, 27, 9, lambda i, j, k: SUIT_LIGHT if k > 24 else GHOST_LIGHT, slope=.8)
    j = -3 + dj
    box(right, -9, -7, j - 1, j + 1, 18, 20, GHOST_LIGHT)
    box(right, -8, -8, j, j, 1, 46, SUIT_MID)  # infusion stand
    box(right, -12, -4, j, j, 46, 46, SUIT_MID)
    for i in (-11, -5):
        box(right, i, i, j - 2, j + 2, 1, 1, SUIT_DARK)
    box(right, -12, -4, j, j, 1, 1, SUIT_DARK)
    box(right, -14, -10, j - 1, j + 1, 37, 44, ALIEN_GLOW)  # glowing bag
    box(right, -14, -10, j - 1, j + 1, 45, 45, SUIT_LIGHT)
    tube(right, [(-12, j, 36, .8), (-11, j - 1, 28, .8), (-8, j - 2, 22, .8)], lambda a, b, c: SUIT_LIGHT)
    parts["RightArm"] = (right, (-7, 0, 26))
    return parts


def grave_giant():
    """The graveyard itself stands up: soil, coffins and tombstones around a huge skull (big voxels)."""
    soil = ramp([(8, SOIL_DARK), (22, SOIL_MID), (99, SOIL_LIGHT)], .4)
    parts = {}
    leg = {}
    ellipsoid(leg, (4, 0, 10), (3.6, 4, 5), soil)
    box(leg, 1, 6, -4, 3, 0, 6, soil)
    box(leg, 1, 7, -6, 3, 0, 2, SOIL_DARK)
    box(leg, 2, 4, -5, -4, 5, 10, stone())  # small stone stuck in its shin
    cracks(leg, BONE_MID, 2, 4)
    both(parts, "Leg", leg, (3.5, 0, 13))
    torso = {}
    ellipsoid(torso, (0, 1, 23), (10.5, 7.5, 11), soil)
    for (i, j, k) in list(torso):  # grass on top
        if (i, j, k + 1) not in torso and k > 26:
            torso[(i, j, k)] = LEAF_DARK if (i + j) % 3 else LEAF_MID
    for k in (19, 22, 25):  # ribs of a buried giant
        for i in range(-6, 6):
            j = min((b for (a, b, c) in torso if a == i and c == k), default=None)
            if j is not None:
                torso[(i, j - 1, k)] = BONE if i not in (-1, 0) else BONE_DARK
    front = front_of(torso)
    box(torso, -1, 0, front[(0, 19)] - 1, front[(0, 19)] - 1, 18, 27, BONE_MID)
    for i0, j, h, tilt in ((-9, 4, 9, 0), (3, 6, 12, 1), (-3, 7, 8, 0)):  # tombstones
        for n in range(h):
            box(torso, i0 + (n * tilt) // 4, i0 + 4 + (n * tilt) // 4, j, j + 1, 29 + n, 29 + n, GRAVE_MID if n < h - 1 else GRAVE_LIGHT)
        box(torso, i0 + 1, i0 + 3, j, j + 1, 29 + h, 29 + h, GRAVE_LIGHT)
    box(torso, 6, 7, 0, 1, 31, 42, WOOD_DARK)  # leaning cross
    box(torso, 3, 10, 0, 1, 38, 39, WOOD_MID)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    skull(head, 0, -6, 29)
    for s in (-1, 1):
        ellipsoid(head, (2.6 * s, -11, 38), (2.2, 1.8, 2), lambda i, j, k: MOUTH)
    cracks(head, BONE_DARK, 4, 6, lambda i, j, k: k > 38)
    for (i, j, k) in list(head):
        if k > 41 and (i, j, k + 1) not in head and (i + j) % 3:
            head[(i, j, k + 1)] = LEAF_DARK
    parts["Head"] = (head, (0, -3, 30))
    eyes = {}
    for i in (-4, 2):
        box(eyes, i, i + 1, -13, -13, 37, 38, EYE)
    parts["Eyes"] = (eyes, (0, -3, 30))
    for side in (1, -1):
        arm = {}
        ellipsoid(arm, (12, 0, 29), (4, 4.6, 4.6), soil)
        tube(arm, [(13, 0, 27, 3), (14, -1, 18, 2.6), (14, -3, 12, 3.2)], soil)
        box(arm, 11, 12, -5, -3, 24, 31, stone())
        box(arm, 11, 16, -7, 0, 6, 11, SOIL_MID)
        if side > 0:
            for i in (11, 13, 15):  # bony fingers
                box(arm, i, i, -8, -7, 3, 7, BONE)
                box(arm, i, i, -7, -6, 2, 3, BONE_MID)
        else:  # swings a coffin
            for n, j in enumerate(range(-24, 2)):
                half = 3 + min(n // 2, 2) if n < 6 else 5 - (n - 6) // 7
                box(arm, 13 - half, 13 + half, j, j, 3, 9, lambda a, b, k, half=half: WOOD_DARK if a in (13 - half, 13 + half) or k in (3, 9) and b % 5 == 0 else WOOD_MID)
            box(arm, 13, 13, -21, -8, 10, 10, BRASS)
            box(arm, 11, 15, -17, -17, 10, 10, BRASS)
            arm = mirror(arm)
        parts["LeftArm" if side > 0 else "RightArm"] = (arm, (12 * side, 0, 30))
    return parts


ROLES = [
    ("Skeleton", skeleton, VOXEL), ("GhostHound", ghost_hound, VOXEL), ("VampireBat", vampire_bat, VOXEL),
    ("CrawlingGhost", crawling_ghost, VOXEL), ("CauldronWitch", cauldron_witch, VOXEL), ("BurningPumpkin", burning_pumpkin, VOXEL),
    ("GraveKnight", grave_knight, VOXEL), ("GhostNurse", ghost_nurse, VOXEL), ("GraveGiant", grave_giant, BIG),
]
