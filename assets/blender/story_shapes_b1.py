# The enemies of Story stages 6-8: the mines, the ice floe and the pirate island. Same rules as
# story_shapes_a1.py; the colours come from voxel_kit.STORY_COLORS["StoryB"].
import math

import voxel_kit as kit
from story_shapes_a1 import ring_y
from theme_shapes_a import both, eye_boxes
from theme_shapes_a2 import disc
from voxel_kit import box, crystal, ellipsoid, front_of, hang, mirror, ramp, speckle, tube

globals().update(kit.COLORS)

VOXEL = 0.125
BIG = 0.375


def torus_y(vox, center, radius, thick, fn, squash=1.0, count=48):
    """A thick ring that faces forwards (a fur hood, a collar): center = (i, j, k)."""
    for n in range(count):
        a = n * math.tau / count
        ellipsoid(vox, (center[0] + math.cos(a) * radius, center[1], center[2] + math.sin(a) * radius * squash), (thick, thick, thick), fn)


# --- Stage 6: Mijneneiland -----------------------------------------------------------------------
def miner_zombie():
    """A sooty miner with a lamp on his helmet, a pickaxe and a basket of coal on his back."""
    skin = lambda i, j, k: SOOT_DARK if (i * 5 + j * 3 + k * 7) % 11 < 2 else (SOOT_LIGHT if (i + j + k) % 7 else SOOT_MID)
    cloth = lambda i, j, k: DENIM_DARK if k % 6 == 0 or (i * 3 + j + k * 5) % 13 == 0 else DENIM_LIGHT
    parts = {}
    leg = {}
    box(leg, 1, 6, -3, 2, 4, 13, cloth)
    box(leg, 2, 5, -4, -4, 7, 10, LEATHER)  # knee patch
    box(leg, 1, 6, -3, 2, 0, 4, WOOD_DARK)
    box(leg, 1, 6, -6, -4, 0, 2, WOOD_DARK)
    box(leg, 1, 6, -6, -5, 2, 2, STEEL_MID)
    both(parts, "Leg", leg, (3.5, 0, 14))
    torso = {}
    box(torso, -7, 6, -4, 3, 14, 30, lambda i, j, k: SOOT_MID if (i * 3 + k) % 8 < 2 else LINEN_DARK)  # dirty shirt
    box(torso, -7, 6, -5, 4, 14, 21, cloth)  # dungarees
    box(torso, -4, 3, -5, -5, 21, 27, cloth)
    box(torso, -2, 1, -6, -6, 22, 25, DENIM_DARK)
    for s in (-1, 1):
        i = 3 if s > 0 else -5
        box(torso, i, i + 1, -5, -5, 26, 30, LEATHER)
        box(torso, i, i + 1, 4, 4, 20, 30, LEATHER)
        box(torso, i, i + 1, -6, -6, 26, 27, BRASS)
    box(torso, -6, 5, 5, 11, 15, 29, lambda i, j, k: WOOD_DARK if k % 4 == 0 else (WOOD_LIGHT if (i + j + k // 4) % 2 else WOOD_MID))  # basket
    for i, j, k, r in ((-3, 8, 31, 3), (2, 7, 31, 3.2), (0, 9, 33, 2.8), (4, 9, 30, 2.4), (-5, 9, 30, 2.2)):
        ellipsoid(torso, (i, j, k), (r, r, r), lambda a, b, c: COAL if (a + b * 2 + c) % 5 else CAVE_DARK)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    box(head, -5, 4, -6, 4, 31, 40, skin)
    box(head, -1, 0, -8, -7, 34, 36, SOOT_LIGHT)
    for n, i in enumerate(range(-5, 5)):  # moustache over a grim mouth
        low = 33 - (2, 1, 1, 0, 0, 0, 0, 1, 1, 2)[n]
        box(head, i, i, -8, -7, low, 34, COAL)
    box(head, -3, 2, -7, -7, 31, 32, MOUTH)
    for i in (-3, -1, 1):
        head[(i, -7, 32)] = BONE
    for i in (-5, 1):
        box(head, i, i + 3, -7, -7, 36, 38, COAL)
    for k, r in ((39, 8), (40, 7.6), (41, 6.8), (42, 6.6), (43, 6), (44, 5), (45, 3.4)):  # helmet
        disc(head, r, k, k, HELMET_DARK if k == 39 else HELMET_LIGHT, (0, -1))
    box(head, -1, 0, -7, 5, 43, 46, HELMET_DARK)
    box(head, -3, 2, -10, -7, 41, 45, STEEL_DARK)
    box(head, -2, 1, -11, -11, 42, 44, SAND_GLOW)  # lamp
    eyes = eye_boxes((-4, -3, 2, 3), -8, -8, 36, 37)
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    left = {}
    box(left, 7, 11, -5, 2, 25, 30, LINEN_DARK)
    box(left, 8, 11, -15, -5, 25, 28, skin)
    for i in (7, 9, 11):
        box(left, i, i, -19, -16, 25, 25, skin)
    parts["LeftArm"] = (left, (9, 0, 28))
    right = {}
    box(right, -12, -8, -5, 2, 25, 30, LINEN_DARK)
    box(right, -12, -9, -14, -5, 25, 28, skin)
    box(right, -13, -8, -17, -13, 24, 29, LEATHER)
    box(right, -11, -10, -16, -15, 17, 46, lambda i, j, k: WOOD_LIGHT if k % 5 else WOOD_MID)  # pickaxe
    for n in range(-11, 12):
        drop = abs(n) * abs(n) // 22
        box(right, -12, -9, -16 + n, -15 + n, 44 - drop, 46 - drop - (abs(n) > 8), STEEL_LIGHT if abs(n) > 7 else STEEL_DARK)
    parts["RightArm"] = (right, (-10, 0, 28))
    return parts


def cave_moth():
    """A furry moth as big as a dog; the spots on its wings look like eyes."""
    fur = lambda i, j, k: MOTH_FUR if (i * 3 + j * 5 + k) % 4 else MOTH_LIGHT
    body = {}
    ellipsoid(body, (0, 0, 10), (5, 6, 5), fur)
    for n in range(26):  # thick collar
        a = n * math.tau / 26
        ellipsoid(body, (math.cos(a) * 4.6, -5 + (n % 2), 11 + math.sin(a) * 4.4), (1.8, 1.8, 1.8), fur)
    for s in (-1, 1):  # dangling legs
        for j in (-4, 0, 3):
            tube(body, [(3 * s, j, 7, .9), (6 * s, j - 1, 4, .8), (5 * s, j - 2, 0, .7)], lambda a, b, c: MOTH_DARK)
    head = {}
    ellipsoid(head, (0, -10, 12), (4.4, 4, 4), fur)
    for s in (-1, 1):  # feathery antennae
        points = [(2, -11, 15), (5, -14, 20), (9, -16, 23)]
        tube(head, [(x * s, y, z, .8) for x, y, z in points], lambda a, b, c: MOTH_DARK)
        for n in range(2, 9):
            x, y, z = 2 + n * .85, -11 - n * .65, 15 + n
            for d in (1, 2):
                head[(round(x * s + d * s), round(y), round(z) - d)] = MOTH_MID
                head[(round(x * s - d * s), round(y), round(z) + d)] = MOTH_MID
    tube(head, [(0, -13, 10, 1), (0, -16, 8, .9), (0, -17, 5, .9), (0, -15, 3, .8)], lambda a, b, c: MOTH_RED)  # curled tongue
    for i in (-3, 2):
        box(head, i, i, -14, -13, 8, 10, BONE)
    eyes = {}
    for s in (-1, 1):
        ellipsoid(eyes, (3.4 * s, -12, 13), (2.3, 2.3, 2.5), lambda a, b, c: EYE)
    for p in eyes:
        head.pop(p, None)
    tail = {}
    tube(tail, [(0, 5, 9, 4.2), (0, 10, 7, 3.8), (0, 15, 5, 2.4)], lambda i, j, k: MOTH_RED if j % 4 == 0 else (MOTH_MID if k < 6 else MOTH_LIGHT))
    parts = {"Body": (body, (0, 0, 10)), "Head": (head, (0, -6, 11)), "Eyes": (eyes, (0, -6, 11)), "Tail": (tail, (0, 5, 9))}
    wing = {}
    for i in range(3, 31):
        for j in range(-14, 20):
            x, y = i + .5, j + .5
            upper = ((x - 16) / 14) ** 2 + ((y + 4 + (x - 16) * .2) / 8.2) ** 2
            lower = ((x - 11) / 9.5) ** 2 + ((y - 8) / 9) ** 2
            if min(upper, lower) > 1:
                continue
            c = MOTH_DARK if min(upper, lower) > .8 else (MOTH_MID if (i * 2 + j) % 7 < 2 else MOTH_LIGHT)
            for cx, cy, r in ((19, -4.5, 4.6), (12, 9, 4)):
                d = math.hypot(x - cx, y - cy)
                if d < r:
                    c = MOTH_DARK if d > r - 1.1 else (MOTH_RED if d > r - 2.4 else COAL)
                    if d < 1:
                        c = MOTH_FUR
            k = 12 + (i - 3) // 5
            wing[(i, j, k)] = c
            if i < 7 or c == MOTH_DARK:
                wing[(i, j, k - 1)] = c
    both(parts, "Wing", wing, (4, 0, 12))
    return parts


def mine_giant():
    """A giant of rock with a mine shaft in its chest, a drill for a hand and a mine cart on its head."""
    rock = lambda i, j, k: CAVE_DARK if (i // 2 * 5 + j // 2 * 3 + k // 2 * 7) % 9 == 0 else (CAVE_LIGHT if (i // 2 + j // 2 * 2 + k // 2 * 3) % 5 == 0 else CAVE_MID)
    parts = {}
    leg = {}
    ellipsoid(leg, (6, 0, 12), (4.4, 4.6, 5), rock)
    box(leg, 2, 9, -5, 4, 1, 8, rock)
    box(leg, 1, 10, -7, 4, 0, 3, rock)
    for i, j in ((3, -8), (6, -8), (9, -8)):
        box(leg, i, i, j, j + 1, 0, 2, CAVE_DARK)
    box(leg, 1, 10, -6, 5, 8, 9, WOOD_MID)
    both(parts, "Leg", leg, (6, 0, 15))
    torso = {}
    ellipsoid(torso, (0, 0, 24), (12, 8, 11), rock)
    box(torso, -8, 7, -5, 5, 12, 18, rock)
    for s in (-1, 1):
        ellipsoid(torso, (10 * s, 0, 31), (5, 6, 5), rock)
    for i in range(-5, 5):  # the shaft
        for k in range(16, 29):
            for j in range(-10, -4):
                torso.pop((i, j, k), None)
            torso[(i, -4, k)] = COAL if (i + k) % 5 else CAVE_DARK
            if (i * 7 + k * 3) % 17 == 0:
                torso[(i, -5, k)] = GEM_GLOW
    for s in (-1, 1):  # props
        x = 5 if s > 0 else -7
        box(torso, x, x + 1, -10, -6, 14, 29, lambda i, j, k: WOOD_LIGHT if k % 5 else WOOD_MID)
    box(torso, -8, 7, -11, -6, 29, 31, lambda i, j, k: WOOD_LIGHT if i % 6 else WOOD_DARK)
    for i in (-3, 2):  # rails
        box(torso, i, i, -12, -5, 15, 15, STEEL_LIGHT)
    for j in (-12, -10, -8, -6):
        box(torso, -4, 3, j, j, 14, 14, WOOD_MID)
    for base, tip in (((-8, 4, 33), (-12, 7, 44)), ((-5, 5, 33), (-6, 9, 42)), ((9, 4, 33), (13, 6, 43)), ((6, 6, 32), (6, 11, 40)), ((-10, 5, 25), (-14, 11, 31))):
        crystal(torso, base, tip, 1.9, lambda i, j, k: GEM_GLOW)
    parts["Torso"] = (torso, (0, 0, 15))
    head = {}
    ellipsoid(head, (0, -3, 38), (6.5, 6, 6), rock)
    box(head, -6, 5, -10, -5, 32, 35, rock)  # jaw
    box(head, -5, 4, -10, -8, 35, 36, MOUTH)
    for i in (-5, -2, 1, 4):
        box(head, i, i, -10, -10, 34, 36, CAVE_LIGHT)
    box(head, -7, 6, -10, -8, 41, 42, CAVE_DARK)  # brow
    for k in range(42, 49):  # the cart
        w = 7 + (k - 42) // 3
        for i in range(-w, w):
            for j in range(-10, 6):
                edge = i in (-w, w - 1) or j in (-10, 5)
                if edge or k == 42:
                    head[(i, j, k)] = STEEL_DARK if k in (42, 48) or (i + j) % 7 == 0 else RUST
    for i, j, r in ((-3, -5, 3.4), (3, -2, 3.8), (-2, 1, 3.4), (4, -7, 2.6)):  # ore
        ellipsoid(head, (i, j, 48), (r, r, r), lambda a, b, c: CAVE_LIGHT if (a + b + c) % 4 else COAL)
    crystal(head, (0, -3, 49), (1, -4, 55), 1.7, lambda i, j, k: GEM_GLOW)
    eyes = {}
    for i in (-5, 2):
        box(eyes, i, i + 2, -10, -9, 38, 40, EYE)
    for p in eyes:
        head.pop(p, None)
    parts["Head"] = (head, (0, -2, 33))
    parts["Eyes"] = (eyes, (0, -2, 33))
    left = {}
    tube(left, [(14, 0, 30, 3.6), (17, -2, 22, 3.6), (16, -6, 14, 4)], rock)
    ellipsoid(left, (16, -8, 9), (5.5, 5.5, 5.5), rock)
    for i in (12, 15, 18):
        box(left, i, i + 1, -14, -11, 5, 9, rock)
    box(left, 12, 21, -9, -1, 16, 18, WOOD_MID)
    parts["LeftArm"] = (left, (13, 0, 30))
    right = {}
    tube(right, [(-14, 0, 30, 3.6), (-17, -2, 22, 3.6), (-16, -5, 15, 4)], rock)
    for n in range(24):  # drill, pointing forwards and down
        r = 6 - n * .24
        j, k = -5 - n * .75, 14 - n * .35
        for i in range(-24, -8):
            for z in range(int(k - 8), int(k + 8)):
                d = math.hypot(i + .5 + 16, z + .5 - k)
                if d <= r:
                    a = math.atan2(z + .5 - k, i + .5 + 16)
                    right[(i, round(j), z)] = STEEL_DARK if (a / math.tau * 3 + n * .22) % 1 < .34 else STEEL_LIGHT
    for n in range(2):
        for i in range(-24, -8):
            for z in range(6, 23):
                if math.hypot(i + .5 + 16, z + .5 - 14.5) < 6.8:
                    right[(i, -4 + n, z)] = RUST
    parts["RightArm"] = (right, (-13, 0, 30))
    return parts


# --- Stage 7: IJsschots --------------------------------------------------------------------------
def frozen_explorer():
    """A polar explorer who froze on the way: half of the body is still inside the ice."""
    parka = lambda i, j, k: COAT_DARK if k % 6 == 0 else (COAT_LIGHT if (i * 3 + j + k * 2) % 9 else COAT_MID)
    ice = lambda i, j, k: ICE_LIGHT if (i + j * 2 + k) % 5 else (FOAM if (i + k) % 3 == 0 else ICE_MID)
    fur = lambda i, j, k: FUR if (i * 3 + j + k * 5) % 4 else FUR_DARK
    parts = {}
    leg = {}
    box(leg, 1, 6, -3, 2, 3, 13, lambda i, j, k: NAVY if k % 5 else STEEL_DARK)
    box(leg, 0, 7, -4, 3, 4, 6, fur)
    box(leg, 1, 6, -5, 2, 0, 4, LEATHER)
    parts["RightLeg"] = (mirror(leg), (-3.5, 0, 14))
    left_leg = dict(leg)
    box(left_leg, -0, 8, -7, 4, 0, 5, ice)  # frozen to a block of ice
    crystal(left_leg, (7, -4, 5), (9, -6, 11), 1.4, ice)
    crystal(left_leg, (2, -5, 5), (1, -7, 10), 1.2, ice)
    parts["LeftLeg"] = (left_leg, (3.5, 0, 14))
    torso = {}
    for k in range(12, 31):
        half = 9 - (k - 12) // 9
        box(torso, -half, half - 1, -5, 4, k, k, parka)
    box(torso, -9, 8, -6, 5, 12, 13, fur)
    box(torso, -1, 0, -6, -6, 14, 30, COAT_DARK)
    for k in (17, 21, 25):
        box(torso, -3, 2, -6, -6, k, k, WOOD_LIGHT)
    box(torso, -8, 7, -6, 5, 18, 19, LEATHER)
    box(torso, 2, 9, -7, 4, 14, 24, ice)  # ice on one side
    for base, tip in (((8, -3, 23), (13, -6, 30)), ((9, 1, 20), (14, 3, 26)), ((5, -7, 22), (6, -10, 27)), ((8, -5, 15), (12, -9, 18))):
        crystal(torso, base, tip, 1.6, ice)
    box(torso, -7, 6, 5, 10, 16, 29, lambda i, j, k: CANVAS if k % 7 else CANVAS_SEAM)  # rucksack
    for j in range(5, 11):  # sleeping mat
        for k in range(29, 35):
            if math.hypot(j - 7.5, k - 31.5) < 3:
                box(torso, -9, 8, j, j, k, k, PARKA if math.hypot(j - 7.5, k - 31.5) > 1 else PARKA_DARK)
    tube(torso, [(-5, 12, 14, .8), (-8, 12, 22, .8), (-5, 12, 32, .8), (-2, 12, 22, .8), (-5, 12, 14, .8)], lambda a, b, c: WOOD_LIGHT)  # snowshoe
    for k in range(17, 30, 3):
        box(torso, -7, -3, 12, 12, k, k, ROPE)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    box(head, -5, 4, -5, 4, 31, 41, lambda i, j, k: COLD_SKIN if (i + j * 3 + k * 2) % 8 else COLD_SKIN_DARK)
    ellipsoid(head, (0, 2, 37), (8, 6, 8), parka, lambda i, j, k: j > -2)  # hood
    torus_y(head, (0, -3, 37), 6.8, 2.1, fur, 1.05)
    for n, i in enumerate(range(-5, 5)):  # beard of icicles
        length = (2, 4, 3, 6, 4, 7, 5, 3, 5, 2)[n]
        hang(head, i, -7, 33, length + 1, FOAM if n % 2 else ICE_LIGHT)
        hang(head, i, -6, 33, length, ICE_LIGHT)
    box(head, -3, 2, -7, -7, 33, 33, MOUTH)
    box(head, -5, 4, -7, -6, 36, 40, LEATHER)  # goggles
    for i in (-5, 1):
        box(head, i, i + 3, -8, -7, 36, 39, BRASS)
        box(head, i + 1, i + 2, -8, -8, 37, 38, MOUTH)
    for p in ((3, -9, 39), (4, -8, 40), (2, -8, 40)):
        head[p] = FOAM
    eyes = eye_boxes((-4, -3, 2, 3), -9, -9, 37, 38)
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    left = {}
    box(left, 8, 12, -10, 2, 25, 30, parka)
    box(left, 7, 13, -12, -10, 24, 31, fur)
    box(left, 8, 12, -16, -13, 25, 29, NAVY)  # mitten
    box(left, 7, 8, -15, -14, 27, 30, NAVY)
    for i, n in ((8, 4), (10, 6), (12, 3)):
        hang(left, i, -12, 24, n, ICE_LIGHT)
    parts["LeftArm"] = (left, (9.5, 0, 28))
    right = {}
    box(right, -13, -9, -10, 2, 25, 30, parka)
    box(right, -14, -8, -12, -10, 24, 31, fur)
    box(right, -13, -9, -16, -13, 25, 29, NAVY)
    box(right, -12, -11, -16, -15, 3, 48, lambda i, j, k: WOOD_LIGHT if k % 9 else BRASS)  # flag pole
    box(right, -12, -11, -15, -2, 38, 47, lambda i, j, k: FOAM if abs(j + 9) < 2 or k in (42, 43) else NAVY)  # its frozen flag
    for j in (-4, -7, -11):
        hang(right, -12, j, 37, 2 + (j * j) % 4, ICE_LIGHT)
    parts["RightArm"] = (right, (-9.5, 0, 28))
    return parts


def leopard_seal():
    """A leopard seal: spotted, scarred and with far too many teeth."""
    def skin(i, j, k):
        if (i // 2 * 7 + j // 2 * 5 + k // 2 * 3) % 11 == 0 and k > 4:
            return SEAL_SPOT
        return SEAL_LIGHT if k < 5 or (j < -5 and k < 8 - (j + 5) * .4) else (SEAL_MID if k < 10 - j * .25 else SEAL_DARK)

    body = {}
    tube(body, [(0, 9, 5, 4.6), (0, 2, 6.6, 6.4), (0, -5, 9, 6)], skin)
    for j, k in ((0, 12), (4, 11), (8, 9), (-4, 14)):  # ice on its back
        crystal(body, (0, j, k), (0, j + 3, k + 6), 1.5, lambda a, b, c: ICE_LIGHT if (a + c) % 3 else FOAM)
    for n in range(7):  # scars
        for s in (0, 3, 6):
            for i in range(3, 9):
                p = (i, -3 + n // 2 + s, 11 - n)
                if p in body:
                    body[p] = PARKA
    head = {}
    tube(head, [(0, -5, 10, 5.6), (0, -10, 14, 5.2), (0, -14, 16, 4.8)], skin)
    for n, j in enumerate(range(-25, -14)):  # jaws
        half = 3 + n // 4
        box(head, -half, half - 1, j, j, 15, 18 + n // 4, lambda i, jj, k: SEAL_MID if k < 18 else SEAL_DARK)
        low = 8 + n // 3
        box(head, -half, half - 1, j, j, low, low + 1, SEAL_LIGHT)
        box(head, -half + 1, half - 2, j, j, low + 2, low + 2, CORAL_DARK)
        if n % 2 == 0:
            for i in (-half, half - 1):
                box(head, i, i, j, j, 13 if n % 4 else 12, 14, BONE)
                box(head, i, i, j, j, low + 2, low + 3, BONE)
    box(head, -4, 3, -15, -13, 10, 15, PARKA_DARK)
    box(head, -2, 1, -26, -25, 17, 18, COAL)  # nose
    for s in (-1, 1):  # whiskers
        for k in (15, 17):
            for n in range(4):
                head[((3 + n) if s > 0 else (-4 - n), -24, k + n // 2)] = FOAM
    eyes = {}
    for i in (-5, 3):
        box(eyes, i, i + 1, -18, -16, 19, 20, EYE)
        box(head, i, i + 1, -18, -15, 21, 21, SEAL_SPOT)
    for p in eyes:
        head.pop(p, None)
    flipper = {}
    tube(flipper, [(5, -4, 7, 2.2), (9, -5, 4, 2), (13, -4, 1, 1.4)], skin)
    box(flipper, 9, 14, -8, 0, 0, 1, SEAL_DARK)
    for j in (-8, -5, -2):
        box(flipper, 15, 15, j, j, 0, 0, COAL)
    parts = {"Body": (body, (0, 0, 6)), "Head": (head, (0, -5, 10)), "Eyes": (eyes, (0, -5, 10))}
    both(parts, "FrontLeg", flipper, (5, -4, 7))
    tail = {}
    tube(tail, [(0, 9, 5, 4.4), (0, 16, 3.6, 2.8)], skin)
    for s in (-1, 1):
        tube(tail, [(0, 16, 3, 2), (4 * s, 21, 2, 1.8), (6 * s, 24, 2, 1.2)], lambda i, j, k: SEAL_DARK)
    parts["Tail"] = (tail, (0, 9, 5))
    return parts


def polar_bear_giant():
    """A polar bear as big as a house on four legs, with a harpoon and a lost expedition flag in its back."""
    def fur(i, j, k):
        n = (i // 2 * 3 + j // 2 * 5 + k // 2 * 7) % 8
        return BEAR_DARK if n == 0 else (BEAR_MID if n < 3 or k < 14 else BEAR_LIGHT)

    parts = {}
    body = {}
    ellipsoid(body, (0, 5, 21), (10, 11, 9), fur)
    ellipsoid(body, (0, -4, 23), (10.5, 9, 9.5), fur)
    for i in range(-9, 9):  # shaggy belly
        for j in range(-8, 14, 3):
            low = min((k for (a, b, k) in body if a == i and b == j), default=None)
            if low:
                hang(body, i, j, low - 1, 1 + (i * i + j) % 3, BEAR_MID)
    tube(body, [(4, 4, 28, .9), (8, 12, 42, .9)], lambda i, j, k: WOOD_LIGHT if k % 5 else WOOD_DARK)  # flag
    box(body, 8, 8, 12, 20, 36, 41, lambda i, j, k: FOAM if j in (15, 16) or k in (38, 39) else NAVY)
    tube(body, [(-5, 0, 29, .9), (-9, 2, 41, .9)], lambda i, j, k: STEEL_LIGHT)  # harpoon with its rope
    tube(body, [(-9, 2, 41, 1), (-12, 5, 34, .8), (-11, 8, 24, .8), (-11, 8, 15, .8)], lambda i, j, k: ROPE)
    for s in (0, 3, 6):  # scars on the flank
        for n in range(8):
            for i in range(6, 12):
                p = (i, s + n // 3 - 2, 26 - n)
                if p in body and (i + 1, p[1], p[2]) not in body:
                    body[p] = PARKA
    for base, tip in (((-3, -2, 31), (-4, 2, 38)), ((2, -1, 31), (3, 3, 37)), ((0, 7, 28), (0, 11, 35)), ((-6, 8, 27), (-8, 12, 32))):
        crystal(body, base, tip, 1.7, lambda i, j, k: ICE_LIGHT if (i + k) % 3 else FOAM)
    parts["Body"] = (body, (0, 2, 20))
    head = {}
    tube(head, [(0, -10, 25, 6.5), (0, -14, 26, 6)], fur)
    ellipsoid(head, (0, -16, 26), (6.6, 5.5, 6), fur)
    box(head, -3, 2, -25, -19, 24, 27, lambda i, j, k: BEAR_LIGHT if k > 24 else BEAR_MID)  # muzzle
    box(head, -2, 1, -26, -25, 26, 28, COAL)
    box(head, -3, 2, -24, -19, 18, 19, BEAR_MID)  # jaw
    box(head, -2, 1, -23, -19, 20, 20, CORAL_DARK)
    box(head, -3, 2, -19, -18, 19, 24, PARKA_DARK)
    for i, j in ((-3, -24), (2, -24), (-3, -21), (2, -21)):
        box(head, i, i, j, j, 22, 23, BONE)
        box(head, i, i, j, j, 20, 21 if j == -24 else 20, BONE)
    for s in (-1, 1):  # ears; one is torn
        ellipsoid(head, (5.5 * s, -13, 32), (2.2, 1.6, 2.4 if s > 0 else 1.4), lambda i, j, k: BEAR_LIGHT if j > -14 else PINK)
    eyes = {}
    for i in (-5, -4, 3, 4):
        for k in (28, 29):
            eyes[(i, -23, k)] = EYE
            box(head, i, i, -22, -17, k, k, COAL)
        box(head, i, i, -23, -17, 30, 30, BEAR_DARK)
    parts["Head"] = (head, (0, -9, 25))
    parts["Eyes"] = (eyes, (0, -9, 25))
    leg = {}
    tube(leg, [(6, -7, 18, 4.4), (6, -8, 10, 3.6), (6, -8, 4, 3.8)], fur)
    box(leg, 2, 9, -13, -5, 0, 3, fur)
    for i in (2, 4, 6, 8):
        box(leg, i, i, -15, -14, 0, 1, COAL)
    both(parts, "FrontLeg", leg, (6, -7, 18))
    back = {}
    tube(back, [(6, 10, 18, 4.8), (6, 12, 10, 3.6), (6, 10, 4, 3.6)], fur)
    box(back, 2, 9, 5, 12, 0, 3, fur)
    for i in (2, 4, 6, 8):
        box(back, i, i, 3, 4, 0, 1, COAL)
    both(parts, "BackLeg", back, (6, 10, 18))
    tail = {}
    ellipsoid(tail, (0, 17, 23), (2.4, 2.4, 2.6), fur)
    parts["Tail"] = (tail, (0, 15, 23))
    return parts


# --- Stage 8: Pirateneiland ----------------------------------------------------------------------
def bone_pirate():
    """A skeleton in a captain's coat that keeps its treasure inside its ribs."""
    bone = lambda i, j, k: BONE if (i * 3 + j + k * 5) % 7 else BONE_MID
    coat = lambda i, j, k: CRIMSON_DARK if (i * 7 + k * k * 3 + j) % 19 < 2 or i % 6 == 0 else CRIMSON
    parts = {}
    leg = {}
    box(leg, 2, 5, -2, 1, 8, 13, lambda i, j, k: HAT_BLACK if (i // 2 + k // 3) % 2 else STRIPE)
    for i, n in ((2, 2), (3, 4), (4, 1), (5, 3)):
        hang(leg, i, -2, 7, n, HAT_BLACK)
    box(leg, 3, 4, -1, 0, 0, 8, bone)
    box(leg, 2, 5, -2, 1, 5, 6, bone)
    box(leg, 2, 5, -6, 1, 0, 1, bone)
    both(parts, "Leg", leg, (3.5, 0, 14))
    torso = {}
    box(torso, -1, 0, 0, 1, 14, 31, bone)  # spine
    box(torso, -5, 4, -2, 2, 14, 16, bone)
    for k in range(19, 30, 3):  # ribs
        for i in range(-6, 6):
            for j in range(-4, 4):
                if max(abs(i + .5) / 6, abs(j + .5) / 4) > .8 and not (j < -3 and abs(i + .5) < 1):
                    torso[(i, j, k)] = bone(i, j, k)
    for i, j, k, r in ((0, -1, 19, 3.2), (-2, -1, 18, 2.6), (3, -1, 18, 2.4)):  # gold
        ellipsoid(torso, (i, j, k), (r, r * .8, r), lambda a, b, c: GOLD if (a + b + c) % 3 else GOLD_DARK)
    box(torso, 1, 2, -4, -3, 21, 22, RUBY)
    for s in (-1, 1):  # open coat
        a, b = (6, 8) if s > 0 else (-9, -7)
        box(torso, a, b, -5, 4, 13, 31, coat)
        edge = 6 if s > 0 else -7
        box(torso, edge, edge, -6, -6, 13, 31, GOLD)
        for i in range(a, b + 1):
            for j in (-5, 4):
                hang(torso, i, j, 12, 3 + (i * i + j) % 5, coat(i, j, 12))
    box(torso, -9, 8, 4, 5, 14, 31, coat)
    for i in range(-9, 9):
        hang(torso, i, 5, 13, 4 + (i * 5) % 6, coat(i, 5, 13))
    box(torso, -7, 6, -5, -4, 14, 16, LEATHER)
    box(torso, -2, 1, -6, -6, 13, 17, GOLD)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    ellipsoid(head, (0, -1, 37), (5.5, 5.5, 5.2), bone)
    box(head, -3, 2, -6, 0, 31, 33, bone)  # jaw
    for i in range(-3, 3):
        head[(i, -7, 33)] = BONE if i % 2 else MOUTH
        head[(i, -6, 32)] = BONE_MID
        box(head, i, i, -7, -6, 34, 34, BONE if i % 2 == 0 else MOUTH)
    box(head, 1, 1, -7, -7, 33, 34, GOLD)
    for i in (-4, 1):
        box(head, i, i + 2, -7, -5, 36, 39, MOUTH)
    box(head, -1, 0, -7, -6, 35, 36, MOUTH)
    for i in range(-13, 13):  # bicorne, worn sideways
        top = 49 - abs(i + .5) ** 2 / 22
        low = 41 + max(0, abs(i + .5) - 9) * .4
        for j in (-5, -4, 3, 4):
            for k in range(int(low), int(top) + 1):
                head[(i, j, k)] = GOLD if k == int(top) else HAT_BLACK
        for j in range(-3, 3):
            for k in range(int(low), int(low) + 2):
                head[(i, j, k)] = HAT_BLACK
    for i, k in ((-2, 46), (-1, 46), (0, 46), (1, 46), (-2, 45), (1, 45), (-1, 45), (0, 45), (-1, 44), (0, 44), (-2, 47), (-1, 47), (0, 47), (1, 47),
                 (-4, 43), (-3, 43), (3, 43), (2, 43), (-4, 47), (3, 47)):  # skull on the hat
        head[(i, -6, k)] = BONE
    head[(-2, -6, 46)] = head[(1, -6, 46)] = HAT_BLACK
    for n in range(8):  # feather
        box(head, 6 + n // 2, 7 + n // 2, 5, 6, 44 + n, 45 + n, RUBY if n % 3 else CRIMSON)
    eyes = eye_boxes((-3, 2), -8, -7, 37, 38)
    eyes.update(eye_boxes((-4, 1), -8, -7, 37, 37))
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    left = {}
    box(left, 9, 13, -8, 2, 26, 30, coat)
    box(left, 8, 13, -10, -8, 25, 31, GOLD)
    box(left, 10, 11, -14, -10, 27, 28, bone)
    disc(left, 1.8, 26, 28, STEEL_MID, (11, -15))
    for j, k in ((-17, 27), (-18, 27), (-19, 28), (-20, 29), (-20, 30), (-19, 31), (-18, 32), (-17, 32), (-16, 31)):  # hook
        box(left, 10, 11, j, j, k, k + 1, STEEL_LIGHT)
    parts["LeftArm"] = (left, (10, 0, 29))
    right = {}
    box(right, -14, -10, -8, 2, 26, 30, coat)
    box(right, -14, -9, -10, -8, 25, 31, GOLD)
    box(right, -12, -11, -14, -10, 27, 28, bone)
    box(right, -13, -10, -17, -14, 26, 29, bone)
    box(right, -12, -11, -16, -15, 19, 44, lambda i, j, k: WOOD_MID if k % 6 else BRASS)  # boarding axe
    for n in range(8):
        box(right, -12, -11, -17 - n, -17 - n, 38 - n // 2, 43 + n // 3, STEEL_LIGHT if n > 5 else STEEL_MID)
    for n in range(5):
        box(right, -12, -11, -14 + n, -14 + n, 40, 42 - n // 2, STEEL_MID)
    parts["RightArm"] = (right, (-10, 0, 29))
    return parts


def pirate_crow():
    """A ragged crow with an eye patch, a tiny hat and stolen jewellery."""
    feather = lambda i, j, k: CROW_LIGHT if (i * 3 + j * 5 + k * 2) % 9 == 0 else (CROW_MID if (i + j + k) % 3 else CROW_DARK)
    body = {}
    ellipsoid(body, (0, 1, 10), (5.4, 8, 5.2), feather)
    tube(body, [(0, -5, 12, 4), (0, -8, 15, 3.6)], feather)
    for n in range(14):  # gold chain
        a = n * math.tau / 14
        ellipsoid(body, (math.cos(a) * 4.8, -7 + math.sin(a) * 2.5, 12 + math.sin(a) * 3.6), (.9, .9, .9), lambda i, j, k: GOLD)
    box(body, -2, 1, -11, -10, 6, 9, GOLD)
    box(body, -1, 0, -12, -12, 7, 8, RUBY)
    for s in (-1, 1):
        tube(body, [(2.5 * s, 2, 6, 1), (3 * s, 0, 2, .9)], lambda i, j, k: CANNON_LIGHT)
        for d in (-1, 1):
            tube(body, [(3 * s, 0, 1.4, .8), (3 * s + d * 1.6, -4, .8, .7)], lambda i, j, k: CANNON_LIGHT)
    box(body, -7, 6, -3, -2, 0, 1, lambda i, j, k: WOOD_MID if i > 1 else STEEL_LIGHT)  # a stolen dagger
    box(body, 1, 2, -5, 0, 0, 1, BRASS)
    head = {}
    ellipsoid(head, (0, -10, 19), (4.8, 5, 4.8), feather)
    for n in range(11):  # heavy beak
        half = 3 - n // 4
        box(head, -half, half - 1, -15 - n, -15 - n, 18 - n // 3, 21 - n // 2 - (n > 8), PUFFER_MID if n < 8 else PUFFER_DARK)
        if n < 8:
            box(head, -half + (half > 1), half - 1 - (half > 1), -15 - n, -15 - n, 14 - n // 5, 15 - n // 5, PUFFER_DARK)
    box(head, -2, 1, -15, -14, 15, 18, MOUTH)
    for i, j, n in ((-3, -7, 3), (0, -6, 4), (2, -7, 2)):  # ruffled neck
        box(head, i, i, j, j + 1, 20, 20 + n, CROW_MID)
    for k, r in ((23, 6.4), (24, 4.4), (25, 4.2), (26, 3.6)):  # hat
        disc(head, r, k, k, CRIMSON if k != 24 else GOLD, (1, -10))
    box(head, 4, 5, -8, -7, 24, 30, STRIPE)
    for i in range(-5, 5):  # strap of the eye patch
        front = min((j for (a, j, k) in head if a == i and k == 21), default=None)
        if front is not None:
            head[(i, front - 1, 21 - (i > 2))] = LEATHER
    front = front_of(head)
    for i in range(1, 5):
        for k in range(18, 22):
            head[(i, min(front.get((i, k), -12), -12) - 1, k)] = COAL
    eyes = {}
    for i in (-5, -4, -3, -2):
        for k in (19, 20):
            if i > -5 or k == 19:
                eyes[(i, min(front.get((i, k), -12), -12) - 1, k)] = EYE
    parts = {"Body": (body, (0, 0, 10)), "Head": (head, (0, -7, 15)), "Eyes": (eyes, (0, -7, 15))}
    wing = {}
    for n in range(4, 27):
        start = -5 + max(0, n - 12) // 3
        length = 12 - (n % 3) * 2 - max(0, n - 18) // 2  # ragged feathers
        for j in range(start, start + length):
            c = CROW_DARK if j > start + length - 4 or n > 21 else (CROW_LIGHT if j == start else CROW_MID)
            k = 12 + (n - 4) // 3 - max(0, n - 14) // 2
            wing[(n, j, k)] = c
            if j < start + 3:
                wing[(n, j, k - 1)] = c
    for n, j in ((12, 1), (13, 1), (19, 2)):  # holes
        for k in range(8, 18):
            wing.pop((n, j, k), None)
    both(parts, "Wing", wing, (4, 0, 12))
    tail = {}
    for n in range(10):
        for i in range(-3 - n // 3, 3 + n // 3):
            if n < 7 or i % 2:
                box(tail, i, i, 8 + n, 8 + n, 9, 10, CROW_DARK if n > 5 else CROW_MID)
    parts["Tail"] = (tail, (0, 8, 10))
    return parts


def cannoneer():
    """A stout gunner whose head is a ship's cannon."""
    shirt = lambda i, j, k: LINEN_DARK if (i * 3 + k * 5) % 11 == 0 or k % 8 == 0 else LINEN
    skin = lambda i, j, k: ZOMBIE_LIGHT if (i + j * 3 + k) % 8 else ZOMBIE_MID
    parts = {}
    leg = {}
    box(leg, 1, 7, -3, 3, 5, 12, lambda i, j, k: CRIMSON_DARK if i % 4 == 0 else CRIMSON)
    box(leg, 2, 6, -2, 2, 2, 5, LINEN)
    box(leg, 1, 7, -6, 3, 0, 2, HAT_BLACK)
    box(leg, 3, 5, -7, -7, 1, 2, BRASS)
    both(parts, "Leg", leg, (4, 0, 12))
    torso = {}
    ellipsoid(torso, (0, 0, 20), (10, 8, 9.5), shirt)
    for (i, j, k) in list(torso):  # open waistcoat
        if abs(i + .5) > 5.5 or j > 1:
            torso[(i, j, k)] = DENIM_DARK if (i + k) % 6 else NAVY
    for n in range(40):
        a = n * math.tau / 40
        ellipsoid(torso, (math.cos(a) * 9, math.sin(a) * 7.4, 14), (1.2, 1.2, 1.7), lambda i, j, k: LEATHER)
    box(torso, -2, 1, -9, -8, 12, 16, BRASS)
    for s in (-1, 1):  # powder stains
        ellipsoid(torso, (3 * s, -7, 22), (2, 2, 1.6), lambda i, j, k: SOOT_MID, lambda i, j, k: (i, j, k) in torso)
    box(torso, -9, 8, -5, 5, 28, 30, lambda i, j, k: WOOD_LIGHT if i % 5 else WOOD_DARK)  # the carriage on his shoulders
    for s in (-1, 1):
        x = 6 if s > 0 else -9
        box(torso, x, x + 2, -7, 7, 30, 33, WOOD_MID)
        for j in (-5, 4):
            for y in range(j - 3, j + 4):
                for z in range(26, 33):
                    if math.hypot(y - j, z - 29) < 3.2:
                        torso[((9 if s > 0 else -10), y, z)] = IRON if math.hypot(y - j, z - 29) < 1.2 else WOOD_DARK
    parts["Torso"] = (torso, (0, 0, 12))
    head = {}
    for j in range(-15, 11):
        r = 5.8 if j > 4 else (5.2 if j > -4 else 4.7)
        if j in (-15, -14, -13):
            r = 6.4
        elif j in (-4, 4, 9):
            r += .8
        c = BRASS if j in (-13, -4, 4, 9) else CANNON_MID
        ring_y(head, (0, 37), 3 if j < -6 else 0, r, j, j, (lambda i, jj, k, c=c: CANNON_LIGHT if c == CANNON_MID and k > 39 and i < 0 else c))
    ring_y(head, (0, 37), 0, 3, -7, -7, COAL)
    ring_y(head, (0, 37), 0, 2, -8, -8, FIRE_DARK)
    ellipsoid(head, (0, 13, 37), (2.4, 2.6, 2.4), lambda i, j, k: CANNON_DARK)  # knob at the back
    for i in range(-4, 4):  # teeth on the muzzle
        if i % 2:
            box(head, i, i, -16, -16, 39, 41 - (abs(i + .5) > 3), BONE)
            box(head, i, i, -16, -16, 32 + (abs(i + .5) > 3), 34, BONE)
    tube(head, [(0, 6, 43, .9), (1, 7, 47, .8), (3, 8, 49, .8)], lambda i, j, k: ROPE)  # fuse
    ellipsoid(head, (4, 8, 50), (1.5, 1.5, 1.5), lambda i, j, k: FLAME_GLOW)
    box(head, -6, 5, -9, -5, 42, 43, CANNON_DARK)
    eyes = {}
    for s in (-1, 1):  # eyes on top, under angry brows
        x = 1 if s > 0 else -5
        box(head, x, x + 3, -10, -6, 42, 46, CANNON_DARK)
        box(eyes, x + 1 if s > 0 else x, x + 3 if s > 0 else x + 2, -11, -11, 43, 45, EYE)
        for n in range(4):
            i = x + n if s > 0 else x + 3 - n
            box(head, i, i, -12, -6, 46 + n // 2 - (n == 0), 47 + n // 2, HAT_BLACK)
    parts["Head"] = (head, (0, 2, 31))
    parts["Eyes"] = (eyes, (0, 2, 31))
    left = {}
    tube(left, [(10, 0, 24, 2.6), (13, -3, 18, 2.4), (11, -9, 17, 2.2)], shirt)
    ellipsoid(left, (10, -12, 16), (2.6, 2.6, 2), skin)
    ellipsoid(left, (10, -13, 21), (4, 4, 4), lambda i, j, k: CANNON_LIGHT if i < 9 and k > 22 else CANNON_DARK)  # cannonball
    parts["LeftArm"] = (left, (10, 0, 24))
    right = {}
    tube(right, [(-10, 0, 24, 2.6), (-14, -3, 18, 2.4), (-13, -8, 18, 2.2)], shirt)
    ellipsoid(right, (-13, -10, 18), (2.6, 2.6, 2.6), skin)
    box(right, -14, -13, -11, -10, 2, 38, lambda i, j, k: WOOD_LIGHT if k % 7 else WOOD_MID)  # ramrod
    disc(right, 2.6, 38, 43, lambda i, j, k: FUR if (i + j + k) % 3 else FUR_DARK, (-13, -10))
    parts["RightArm"] = (right, (-10, 0, 24))
    return parts


CANVAS, CANVAS_SEAM = KHAKI_DARK, WOOD_DARK

ROLES = [
    ("MinerZombie", miner_zombie, VOXEL), ("CaveMoth", cave_moth, VOXEL), ("MineGiant", mine_giant, BIG),
    ("FrozenExplorer", frozen_explorer, VOXEL), ("LeopardSeal", leopard_seal, VOXEL), ("PolarBearGiant", polar_bear_giant, BIG),
    ("BonePirate", bone_pirate, VOXEL), ("PirateCrow", pirate_crow, VOXEL), ("Cannoneer", cannoneer, VOXEL),
]
