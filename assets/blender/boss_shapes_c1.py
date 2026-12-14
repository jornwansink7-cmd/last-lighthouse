# The bosses of Story mode: Spookkapitein (stage 5), Rioolreus (stage 10) and Leviathan (stage 15).
# Same rules as boss_shapes_a1.py: voxels of 0.6 studs, glowing weak points Core, LeftVent and RightVent,
# and Eyes (the beam starts there).
import math

import voxel_kit as kit
from boss_shapes_a1 import VOXEL, membrane, mottle
from boss_shapes_b1 import carve, loft
from story_shapes_a1 import ring_y
from theme_shapes_a import both
from voxel_kit import box, ellipsoid, hang, mirror, tube

globals().update(kit.COLORS)


# --- Stage 5. De Spookkapitein -------------------------------------------------------------------
def ghost_captain():
    """Half captain, half ship: he grew together with the bow of his own wreck."""
    coat = mottle(CAPT_COAT_DARK, CAPT_COAT, CAPT_COAT_LIGHT, 3.4)
    plank = lambda i, j, k: CAPT_PLANK_DARK if k % 4 == 0 or (j + k // 4 * 5) % 13 == 0 else (CAPT_PLANK_LIGHT if (k // 4 * 7 + j // 9) % 5 == 0 else CAPT_PLANK)
    gold = lambda i, j, k: CAPT_GOLD_DARK if (i * 3 + j * 5 + k * 7) % 11 == 0 else CAPT_GOLD
    iron = lambda i, j, k: CAPT_IRON_LIGHT if (i * 3 + j * 5 + k) % 13 == 0 else CAPT_IRON
    ghost = lambda i, j, k: CAPT_GHOST_LIGHT if (i + j * 2 + k) % 5 else CAPT_GHOST
    mist = lambda i, j, k: CAPT_GHOST_LIGHT if k > 8 else (CAPT_GHOST if k > 4 else CAPT_GHOST_DARK)
    parts = {}
    body = {}
    for k in range(7, 28):  # the bow of the ship
        rise = (k - 7) / 20
        for j in range(-22, 20):
            start = -19 + (1 - rise) * 9
            if j < start or j > 13 + 3 * math.sin(k * 1.3) + 2 * math.sin(k * .5):
                continue
            w = 14 * min(1, (j - start + 1) / 17) ** .6 * (.4 + .6 * rise ** .5)
            for i in range(math.floor(-w), math.ceil(w)):
                if k < 25 or abs(i + .5) > w - 1.6:  # a railing around the deck
                    body[(i, j, k)] = CAPT_GOLD_DARK if k == 27 else (CAPT_PLANK_LIGHT if k == 24 and i % 3 else plank(i, j, k))
    for k in (14, 23):  # iron bands
        for p in [p for p in body if p[2] == k]:
            body[p] = iron(*p)
    for i, k0 in ((6, 15), (-9, 17), (8, 9)):  # holes in the hull glow from inside
        for p in [p for p in body if abs(p[0] - i) < 2 and k0 <= p[2] < k0 + 4 and -12 < p[1] < -2]:
            body[p] = CAPT_HOLE
    for s in (-1, 1):  # broken ribs at the back
        for j in (15, 19):
            tube(body, [(0, j, 9, 1.4), (9 * s, j, 11, 1.3), (12.5 * s, j, 19, 1.2), (12 * s, j, 25 - (j + s) % 4 * 2, .9)], plank)
    tube(body, [(0, 12, 9, 1.8), (0, 24, 10, 1.4)], plank)
    tube(body, [(0, -17, 27, 1.8), (0, -22, 31, 1.3), (0, -25, 34, .9)], plank)  # short, broken bowsprit
    tube(body, [(0, -19, 25, 2), (0, -20, 21, 2), (0, -17, 17, 1.4)], gold)  # figurehead
    for a in range(17):  # the ship floats on mist
        x = a * 2.399
        r = 3 + (a * 5) % 9
        tube(body, [(math.cos(x) * r * .8, math.sin(x) * r * 1.2, 9, 3.4), (math.cos(x + .3) * r, math.sin(x + .3) * r * 1.3, 5, 2.6), (math.cos(x + .7) * r * 1.1, math.sin(x + .7) * r * 1.4, a % 3, 1)], mist)
    tube(body, [(0, 11, 24, 2.2), (0, 11, 66, 1.9), (1, 12, 79, 1.6)], plank)  # the mast, broken off
    box(body, 0, 0, 12, 12, 80, 83, CAPT_PLANK_LIGHT)
    box(body, 2, 2, 12, 12, 80, 81, CAPT_PLANK_LIGHT)
    for s in (-1, 1):  # rigging
        for t in range(34):
            box(body, round((1 + t * .37) * s), round((1 + t * .37) * s), 12, 12, 72 - round(t * 1.4), 73 - round(t * 1.4), CAPT_ROPE)
    vent = {}
    for s in (-1, 1):  # two lanterns on the bow
        i0 = 7 if s > 0 else -13
        box(body, i0, i0 + 5, -14, -9, 27, 28, iron)
        for i in (i0, i0 + 5):
            for j in (-14, -9):
                box(body, i, i, j, j, 29, 35, CAPT_IRON)
        box(body, i0, i0 + 5, -14, -9, 36, 36, gold)
        box(body, i0 + 1, i0 + 4, -13, -10, 37, 38, gold)
    box(vent, 8, 11, -14, -10, 29, 35, CAPT_GLOW)
    carve(body, vent, mirror(vent))
    parts["Body"] = (body, (0, 0, 14))
    parts["LeftVent"] = (vent, (0, 0, 14))
    parts["RightVent"] = (mirror(vent), (0, 0, 14))
    sail = {}
    tube(sail, [(-19, 10, 67, 1.3), (19, 10, 70, 1.3)], plank)
    for i in range(-17, 18):
        low = 40 + 5 * math.sin(i * .6) + 4 * math.sin(i * 1.7 + 1) + abs(i) * .3
        for k in range(math.ceil(low), 69):
            hole = math.hypot(i - 10, k - 56) < 3.4 or math.hypot(i + 12, k - 50) < 2.6
            if not hole:
                skull = math.hypot(i, k - 60) < 4.6 and not (k in (59, 60) and abs(i) in (1, 2))
                sail[(i, round(12.5 + 1.6 * math.sin((k - 40) * .11 * math.pi / 3)), k)] = CAPT_BONE if skull else (CAPT_SAIL_DARK if i % 7 == 0 or k % 9 == 0 else CAPT_SAIL)
    parts["Sail"] = (sail, (0, 11, 68))
    torso = {}
    loft(torso, [(24, 0, 1, 11, 9), (32, 0, 0, 9, 7), (44, 0, 0, 12.5, 8), (51, 0, 0, 14, 7.6), (55, 0, 0, 7, 6)], coat, 2.6)
    loft(torso, [(30, 0, 0, 10, 8), (32, 0, 0, 9.8, 7.8)], lambda i, j, k: CAPT_IRON, 2.6)  # belt
    box(torso, -3, 2, -10, -8, 29, 33, gold)
    front = kit.front_of(torso)
    for (i, k), j in front.items():  # open coat over a shirt
        w = 2.5 + (k - 33) * .2
        if 33 < k < 54 and abs(i + .5) < w:
            torso[(i, j, k)] = CAPT_SAIL if (i + k) % 6 else CAPT_SAIL_DARK
        elif 24 <= k < 54 and abs(i + .5) < w + 1.6:
            torso[(i, j, k)] = CAPT_GOLD
    core = {}
    ellipsoid(core, (0, -8, 42), (4.4, 3.4, 4.8), lambda i, j, k: CAPT_GLOW)  # his soul, in a ship's wheel
    ring_y(torso, (0, 42), 4.8, 6.6, -11, -8, plank)
    for a in range(8):
        x = a * math.tau / 8 + .4
        tube(torso, [(math.cos(x) * 6, -9.5, 42 + math.sin(x) * 6, 1.1), (math.cos(x) * 9, -9.5, 42 + math.sin(x) * 9, 1.1)], plank)
    carve(torso, core)
    for s in (-1, 1):  # epaulettes
        ellipsoid(torso, (14 * s, 0, 53), (5.6, 5.6, 3), gold)
        for a in range(10):
            x = a * math.tau / 10
            hang(torso, round(14 * s + math.cos(x) * 5), round(math.sin(x) * 5), 52, 4, CAPT_GOLD if a % 2 else CAPT_GOLD_DARK)
    parts["Torso"] = (torso, (0, 1, 27))
    parts["Core"] = (core, (0, 1, 27))
    head = {}
    ellipsoid(head, (0, -2, 61), (6.4, 6.4, 7), ghost)
    for s in (-1, 1):
        i0 = 1 if s > 0 else -5
        box(head, i0, i0 + 3, -9, -6, 61, 64, CAPT_HOLE)
    box(head, -1, 0, -10, -8, 58, 61, CAPT_GHOST)  # nose
    for n, i in enumerate(range(-6, 7, 2)):  # a beard of weed and tentacles
        length = 9 - abs(i) * .6 + n % 2 * 2
        tube(head, [(i, -7 + abs(i) // 3, 58, 1.5), (i * 1.15, -10 + abs(i) // 3, 58 - length * .5, 1.4), (i * 1.2 + math.sin(n * 2) * 1.5, -11 + abs(i) // 3, 58 - length, .8)],
             (lambda i, j, k: CAPT_WEED_LIGHT if (j + k) % 4 == 0 else CAPT_WEED) if n % 2 else (lambda i, j, k: CAPT_GHOST_DARK if k % 3 == 0 else CAPT_GHOST))
    for i in range(-15, 16):  # tricorn hat
        for j in range(-12, 12):
            edge = max(abs(i + .5) / 15 + max(0, j) / 13, (abs(i + .5) / 15) ** 2 + (j / 12) ** 2)
            if edge <= 1:
                lift = round(max(0, abs(i + .5) - 5) * .5 + max(0, j - 4) * .5)
                for d in range(2):
                    head[(i, j, 66 + lift + d)] = CAPT_GOLD if edge > .84 else CAPT_COAT_DARK
    loft(head, [(66, 0, -1, 7.5, 7), (71, 0, 0, 6.5, 6), (74, 0, 1, 4.5, 4)], lambda i, j, k: CAPT_GOLD if k in (67, 68) else CAPT_COAT_DARK)
    box(head, -5, 4, -11, -9, 68, 75, CAPT_COAT_DARK)  # raised front with a skull
    for r, row in enumerate(("..####..", ".######.", ".#.##.#.", ".######.", "..#.##..")):
        for c, mark in enumerate(row):
            if mark == "#":
                head[(c - 4, -12, 74 - r)] = CAPT_BONE
    tube(head, [(7, 2, 70, 1.4), (12, 6, 78, 2), (17, 10, 79, 1.6), (20, 12, 75, .9)], lambda i, j, k: CAPT_FEATHER_LIGHT if (i + k) % 3 else CAPT_FEATHER)
    eyes = {}
    for i0 in (2, -4):
        box(eyes, i0, i0 + 1, -10, -9, 62, 63, CAPT_GLOW)
    carve(head, eyes)
    parts["Head"] = (head, (0, 0, 55))
    parts["Eyes"] = (eyes, (0, 0, 55))
    left = {}  # a ship's cannon instead of a hand
    tube(left, [(15, 0, 50, 5), (25, -2, 46, 4.4), (27, -7, 44, 4.6)], coat)
    tube(left, [(27, -8, 44, 5.4), (27, -9, 44, 5.4)], gold)
    tube(left, [(27, -10, 44, 5), (27, -24, 45, 4)], iron)
    for j in (-13, -19):
        ring_y(left, (27, 44 if j == -13 else 45), 3, 5.6, j - 1, j, gold)
    ring_y(left, (27, 45), 2.4, 5.2, -29, -26, iron)
    ring_y(left, (27, 45), 0, 2.4, -28, -27, lambda i, j, k: CAPT_GLOW)
    for n in range(8):  # chain around it
        box(left, 22 + n, 22 + n, -16, -16, 49 - abs(n - 4) // 2, 50 - abs(n - 4) // 2, CAPT_IRON_LIGHT if n % 2 else CAPT_IRON)
    parts["LeftArm"] = (left, (15, 0, 51))
    right = {}  # his sabre
    tube(right, [(-15, 0, 50, 5), (-22, -3, 41, 4.4), (-23, -10, 39, 4.6)], coat)
    tube(right, [(-23, -11, 39, 5), (-23, -12, 39, 5)], gold)
    ellipsoid(right, (-23, -15, 39), (3.6, 3.6, 3.6), ghost)
    tube(right, [(-23, -16, 33, 1.5), (-23, -16, 44, 1.5)], gold)
    ring_y(right, (-26, 39), 4.2, 5.8, -17, -15, gold)
    box(right, -29, -19, -18, -14, 44, 45, gold)
    for k in range(46, 84):
        t = (k - 46) / 37
        c = -23 - 9 * t ** 2
        w = 3.4 * (1 - max(0, t - .8) * 4.6)
        for i in range(math.floor(c - w * .6), math.ceil(c + w * .6) + 1):
            for j in (-17, -16):
                right[(i, j, k)] = CAPT_STEEL_LIGHT if i <= c - w * .6 + 1 else (CAPT_GHOST_LIGHT if (k + i) % 9 == 0 else CAPT_STEEL)
    parts["RightArm"] = (right, (-15, 0, 51))
    return parts


# --- Stage 10. De Rioolreus ----------------------------------------------------------------------
def sewer_giant():
    """Everything that was flushed away came back: slime that wears the sewer itself as its armour."""
    slime = mottle(SEW_SLIME_DARK, SEW_SLIME, SEW_SLIME_LIGHT, 3.2)

    def brick(i, j, k):
        row = k // 3
        if k % 3 == 0 or (i + j + row * 3) % 6 == 0:
            return SEW_MORTAR
        return SEW_BRICK_LIGHT if (row * 5 + (i + j + row * 3) // 6 * 3) % 7 == 0 else (SEW_BRICK_DARK if (row * 3 + i // 6) % 5 == 0 else SEW_BRICK)
    rust = lambda i, j, k: SEW_RUST_DARK if (i * 5 + j * 3 + k * 7) % 13 == 0 else (SEW_RUST_LIGHT if (i + j * 2 + k) % 11 == 0 else SEW_RUST)
    concrete = lambda i, j, k: SEW_CONCRETE_DARK if (i * 3 + j * 7 + k * 5) % 17 == 0 else SEW_CONCRETE
    metal = lambda i, j, k: SEW_IRON_LIGHT if (i * 5 + j + k * 3) % 9 == 0 else SEW_IRON
    parts = {}
    body = {}
    loft(body, [(18, 0, 1, 15, 11), (26, 0, 0, 19, 14), (38, 0, 0, 20, 14), (48, 0, 1, 18, 12), (54, 0, 1, 11, 9)], slime, 2.4)
    loft(body, [(23, 0, 1, 17, 13), (30, 0, 0, 19, 15), (47, 0, 0, 19, 15), (50, 0, 0, 18, 14)], brick, 4)  # a piece of brick sewer
    loft(body, [(50, 0, 0, 19, 15), (52, 0, 0, 19, 15)], concrete, 4)
    for p in [p for p in body if p[1] < -4 and (p[0] + .5) ** 2 + (p[2] - 35) ** 2 < 81 or p[1] < -4 and abs(p[0] + .5) < 9 and 24 <= p[2] < 35]:
        del body[p]  # the tunnel
    for k in range(24, 45):
        for i in range(-9, 9):
            if (i + .5) ** 2 + max(0, k - 35) ** 2 < 81:
                body[(i, -5, k)] = SEW_HOLE
    for a in range(60):  # stones around the arch
        x = math.pi * a / 59
        for r in (9.5, 10.5, 11.3):
            for j in (-17, -16, -15):
                body[(math.floor(math.cos(x) * r), j, round(35 + math.sin(x) * r))] = SEW_CONCRETE_DARK if a % 10 == 0 else SEW_CONCRETE
    for s in (-1, 1):
        box(body, 9 if s > 0 else -12, 11 if s > 0 else -10, -17, -15, 22, 35, lambda i, j, k: SEW_CONCRETE_DARK if k % 5 == 0 else SEW_CONCRETE)
    for i in (-8, 7):  # what is left of the grate
        box(body, i, i, -15, -15, 24, 40, metal)
    for i, k0 in ((-4, 41), (3, 40)):
        box(body, i, i, -15, -15, k0, 44, metal)
    core = {}
    ellipsoid(core, (0, -11, 34), (5.4, 5, 6), lambda i, j, k: SEW_GLOW)
    for i in range(-9, 9):  # slime pours out of the tunnel
        n = 5 + (i * 7) % 6
        box(body, i, i, -16, -6, 22, 25 + (i % 3 == 0), slime)
        hang(body, i, -17, 25 - i % 2, n + 2, SEW_SLIME_LIGHT if i % 4 == 0 else SEW_SLIME)
        hang(body, i, -16, 23, n, SEW_SLIME_DARK)
    vent = {}
    ring_y(vent, (14, 45), 0, 3.4, -19, -17, lambda i, j, k: SEW_GLOW)
    for s in (-1, 1):  # two drain pipes
        ring_y(body, (14 * s, 45), 3.4, 5, -20, -13, rust)
        ring_y(body, (14 * s, 45), 4.6, 6.2, -17, -16, rust)
        hang(body, 14 * s, -20, 41, 7, SEW_SLIME_LIGHT)
        hang(body, 14 * s - 2, -20, 41, 4, SEW_SLIME)
    carve(body, core, vent, mirror(vent))
    for i, j, h, r in ((-13, 12, 74, 3), (-5, 14, 80, 3.4), (5, 14, 70, 3), (13, 12, 77, 2.6)):  # chimney pipes on its back
        tube(body, [(i, 10, 34, r), (i, j, 42, r), (i, j, h - r, r)], rust if i % 2 else concrete)
        for k in (50, h - 1):
            loft(body, [(k - 1, i, j, r + 1.4, r + 1.4), (k + 1, i, j, r + 1.4, r + 1.4)], metal)
        box(body, i - 2, i + 1, j - 2, j + 1, h + 1, h + 2, slime)
        for n in range(3):
            hang(body, round(i - r + n * r), round(j + r), h + 1, 5 + n * 3, SEW_SLIME_LIGHT)
    for s, j in ((-1, 4), (1, -6)):  # a red valve on each side
        i = 20 * s
        for a in range(24):
            x = a * math.tau / 24
            box(body, i - (s < 0), i + (s > 0), round(j + math.cos(x) * 4), round(j + math.cos(x) * 4), round(34 + math.sin(x) * 4), round(34 + math.sin(x) * 4), SEW_VALVE)
        box(body, i - (s < 0), i + (s > 0), j - 4, j + 4, 34, 34, SEW_VALVE)
        box(body, i - (s < 0), i + (s > 0), j, j, 30, 38, SEW_VALVE)
    parts["Body"] = (body, (0, 1, 22))
    parts["Core"] = (core, (0, 1, 22))
    parts["LeftVent"] = (vent, (0, 1, 22))
    parts["RightVent"] = (mirror(vent), (0, 1, 22))
    head = {}
    ellipsoid(head, (0, -5, 59), (10, 9, 8), slime)
    loft(head, [(51, 0, -8, 9, 7), (55, 0, -8, 10, 8)], slime, 2.6)  # heavy jaw
    box(head, -7, 6, -16, -12, 55, 57, SEW_HOLE)
    for i, h in ((-7, 4), (-4, 2), (-1, 3), (2, 2), (5, 4)):  # crooked teeth
        box(head, i, i + 1, -17, -15, 55, 54 + h, SEW_TOOTH)
    for s in (-1, 1):
        i0 = 2 if s > 0 else -7
        box(head, i0, i0 + 4, -15, -11, 60, 63, SEW_HOLE)
        for n in range(6):  # angry brows
            box(head, (1 + n) * s - (s < 0), (1 + n) * s - (s < 0), -16, -11, 63 + n // 2, 65 + n // 2, SEW_SLIME_DARK)
    for i in range(-13, 13):  # a manhole cover as its hat
        for j in range(-16, 10):
            d = math.hypot(i + .5, j + 3.5)
            if d <= 12.4:
                k = 68 + round(i * .22)
                top = d > 10.6 or (i // 2 + j // 2) % 2 == 0
                box(head, i, i, j, j, k - 1, k + (1 if top else 0), SEW_IRON_LIGHT if d > 10.6 else SEW_IRON)
    for i, j, n in ((-10, -10, 6), (9, -11, 5), (-5, -14, 3), (11, -4, 8), (-12, -3, 9)):
        hang(head, i, j, 67 + round(i * .22), n, SEW_SLIME_LIGHT)
    eyes = {}
    box(eyes, 3, 5, -16, -15, 60, 62, SEW_EYE_GLOW)
    box(eyes, -6, -4, -16, -15, 60, 62, SEW_EYE_GLOW)
    carve(head, eyes)
    parts["Head"] = (head, (0, -2, 53))
    parts["Eyes"] = (eyes, (0, -2, 53))
    left = {}  # a concrete sewer pipe as its forearm
    tube(left, [(19, 0, 47, 6.5), (26, 0, 40, 6), (28, -4, 32, 5.6)], slime)
    for j in range(-26, 7):
        ring_y(left, (29, 28), 5 if j < -14 else 0, 8.2 if j in (-26, -25, -24, -10, -9, 5, 6) else 7, j, j, concrete)
    ring_y(left, (29, 28), 0, 5, -15, -14, slime)
    for i in range(25, 34):
        hang(left, i, -26, 24, 4 + (i * 5) % 7, SEW_SLIME_LIGHT if i % 2 else SEW_SLIME)
    ellipsoid(left, (21, 1, 52), (6.4, 6.4, 3.4), brick)
    cat = lambda i, j, k: SEW_RAT_DARK if (i + j + k) % 4 == 0 else SEW_RAT  # a rat on its shoulder
    ellipsoid(left, (22, -1, 58), (2.8, 4.4, 3), cat)
    ellipsoid(left, (22, -6, 60), (2, 2.8, 2), cat)
    box(left, 20, 20, -5, -5, 62, 63, SEW_PINK)
    box(left, 23, 23, -5, -5, 62, 63, SEW_PINK)
    box(left, 21, 22, -10, -9, 59, 59, SEW_PINK)
    box(left, 20, 20, -8, -8, 60, 60, SEW_EYE_GLOW)
    box(left, 23, 23, -8, -8, 60, 60, SEW_EYE_GLOW)
    tube(left, [(22, 3, 57, .9), (25, 6, 54, .9), (28, 5, 50, .7)], lambda i, j, k: SEW_PINK)
    parts["LeftArm"] = (left, (19, 0, 48))
    right = {}  # a street lamp as its club
    tube(right, [(-19, 0, 47, 6.5), (-26, -1, 38, 6), (-27, -7, 31, 6)], slime)
    ellipsoid(right, (-27, -13, 29), (6, 5.4, 5.6), slime)
    tube(right, [(-27, -14, 12, 2.4), (-27, -14, 48, 2), (-28, -14, 66, 2), (-31, -15, 72, 1.8), (-36, -15, 74, 1.6)], lambda i, j, k: SEW_IRON_LIGHT if k % 9 == 0 else SEW_LAMP)
    tube(right, [(-27, -14, 9, 4), (-27, -14, 12, 4)], concrete)
    loft(right, [(70, -38, -15, 4, 4), (72, -38, -15, 4, 4), (75, -38, -15, 2.4, 2.4)], lambda i, j, k: SEW_LAMP, 3)
    box(right, -41, -36, -18, -13, 66, 69, lambda i, j, k: SEW_LAMP_GLOW)
    for i in (-31, -28, -25):
        tube(right, [(i, -17, 32, 1.7), (i, -18, 28, 1.7), (i, -16, 25, 1.4)], lambda i, j, k: SEW_SLIME_LIGHT)
    for i, n in ((-31, 7), (-27, 9), (-23, 5)):
        hang(right, i, -11, 26, n, SEW_SLIME)
    parts["RightArm"] = (right, (-19, 0, 48))
    leg = {}
    tube(leg, [(9, 1, 22, 7.4), (10, 0, 12, 6.6)], slime)
    loft(leg, [(0, 10, -2, 8, 10), (8, 10, -1, 7.4, 8.4)], brick, 4)
    loft(leg, [(8, 10, -1, 8.4, 9.4), (10, 10, -1, 8.4, 9.4)], concrete, 4)
    for i in (5, 10, 15):
        box(leg, i - 1, i + 1, -14, -12, 0, 3, slime)
    for i, j, n in ((4, -9, 5), (9, -11, 6), (15, -8, 4), (17, 3, 6), (8, 8, 7)):
        hang(leg, i, j, 11, n, SEW_SLIME_LIGHT)
    both(parts, "Leg", leg, (9, 1, 22))
    return parts


# --- Stage 15. De Leviathan ----------------------------------------------------------------------
def leviathan():
    """The sea serpent that put out every lighthouse: crowned with coral, with harpoons still in its back."""
    def scale(i, j, k):
        row = k // 3
        if (i + row % 2 * 2 + j) % 5 == 0 and k % 3 == 0:
            return LEV_DEEP
        n = math.sin(i * .2 + k * .16) + math.sin(j * .22 - k * .1 + 1)
        return LEV_LIGHT if n > 1.15 else (LEV_DEEP if n < -.9 else LEV_MID)
    belly = lambda i, j, k: LEV_BELLY_DARK if k % 4 == 0 else LEV_BELLY
    coral = lambda i, j, k: LEV_CORAL_LIGHT if (i * 3 + j + k * 5) % 5 == 0 else LEV_CORAL
    iron = lambda i, j, k: LEV_IRON_LIGHT if (i + j * 3 + k) % 4 == 0 else LEV_IRON
    skin = lambda i, j, k: LEV_FIN_LIGHT if (i * 2 + k) % 7 == 0 else LEV_FIN
    parts = {}
    body = {}
    ring = [(math.cos(a * math.tau / 24 + 2.2) * 19, 8 + math.sin(a * math.tau / 24 + 2.2) * 16, 7.5 + (a > 17) * (a - 17) * 1.1, 6.2 + a * .1) for a in range(25)]
    tube(body, ring, scale)
    for a in range(0, 24):  # pale belly where the coil touches the ground, fins on top
        x, y, z, r = ring[a]
        for p in [p for p in body if p[2] < 4 and math.hypot(p[0] - x, p[1] - y) < 3]:
            body[p] = belly(*p)
        if a % 2 == 0:
            out = (x / 19, (y - 8) / 16)
            tube(body, [(x, y, z + r, 1.8), (x + out[0] * 2, y + out[1] * 2, z + r + 4, 1.2), (x + out[0] * 4, y + out[1] * 4, z + r + 6, .7)], skin)
    tube(body, [(*ring[24],), (-4, 14, 20, 9), (0, 8, 24, 9.6)], scale)
    for x, y, k in ((-12, -5, 13), (13, -2, 13), (19, 12, 13), (5, -8, 12), (-19, 8, 13)):  # barnacles
        ellipsoid(body, (x, y, k), (2.4, 2.4, 2), lambda i, j, k: LEV_SHELL)
        box(body, round(x), round(x), round(y), round(y), k + 1, k + 2, LEV_HOLE)
    parts["Body"] = (body, (0, 8, 14))
    neck = {}
    spine = [(0, 8, 24, 9.6), (0, 1, 30, 9.8), (0, -3, 38, 9.6), (0, 0, 48, 8.4), (0, 1, 56, 7.2)]
    tube(neck, spine, scale)
    front = kit.front_of(neck)
    for (i, k), j in front.items():  # belly plates
        if abs(i + .5) < 5.4 and k > 22:
            for d in range(2):
                if (i, j + d, k) in neck:
                    neck[(i, j + d, k)] = belly(i, j, k)
    for x, y, z, r in ((0, 12, 34, 0), (0, 10, 42, 0), (0, 12, 50, 0), (0, 10, 57, 0)):  # spines down its neck
        tube(neck, [(x, y - 4, z, 2.4), (x, y + 2, z + 4, 1.8), (x, y + 6, z + 8, .8)], skin)
    core, vent = {}, {}
    ellipsoid(core, (0, -13, 36), (5, 4, 5.6), lambda i, j, k: LEV_GLOW)
    for a in range(12):  # cracked plates around the heart
        x = a * math.tau / 12
        tube(neck, [(math.cos(x) * 6, -11, 36 + math.sin(x) * 6.8, 1.6), (math.cos(x) * 7.4, -9.6, 36 + math.sin(x) * 8.4, 1)], lambda i, j, k: LEV_SHELL)
    ellipsoid(vent, (8, -4, 49), (3, 3.4, 3.8), lambda i, j, k: LEV_GLOW)  # gills
    for s in (-1, 1):
        ring_y(neck, (8 * s, 49), 3.2, 4.8, -5, -1, lambda i, j, k: LEV_DEEP)
    carve(neck, core, vent, mirror(vent))
    for n in range(46):  # an anchor chain around its neck
        x = n * math.tau / 46
        p = (round(math.cos(x) * 10), round(1 + math.sin(x) * 10), round(29 + math.sin(x) * 3 + (n % 2)))
        box(neck, p[0], p[0] + 1, p[1], p[1] + 1, p[2] - 1, p[2], iron)
    box(neck, 4, 5, -12, -10, 14, 27, iron)  # with the anchor
    box(neck, 1, 8, -12, -10, 24, 25, iron)
    for s in (-1, 1):
        tube(neck, [(4.5, -11, 14, 1.4), (4.5 + 4 * s, -11, 15, 1.3), (4.5 + 5.5 * s, -11, 19, 1)], iron)
    for i, j, k, di, dk in ((-6, 8, 40, -8, 13), (6, 9, 31, 10, 10)):  # harpoons
        tube(neck, [(i, j, k, 1), (i + di, j + 8, k + dk, 1)], lambda i, j, k: LEV_WOOD)
        tube(neck, [(i + di, j + 8, k + dk, 1), (i + di * .8, j + 11, k + dk * .4, .7)], lambda i, j, k: LEV_ROPE)
    parts["Neck"] = (neck, (0, 8, 25))
    parts["Core"] = (core, (0, 8, 25))
    parts["LeftVent"] = (vent, (0, 8, 25))
    parts["RightVent"] = (mirror(vent), (0, 8, 25))
    fin = {}  # a frill like a sail on both sides
    base = [(6, 2, 42), (7, 3, 46), (7, 3, 51), (6, 3, 56), (5, 3, 60)]
    tips = [(21, 8, 33), (27, 9, 43), (29, 9, 54), (25, 9, 66), (16, 8, 75)]
    for (a, b, c, d) in zip(base, base[1:], tips, tips[1:]):
        dip = tuple((c[n] + d[n]) / 2 * .84 + (a[n] + b[n]) / 2 * .16 for n in range(3))
        for tri in ((a, b, dip), (a, c, dip), (b, d, dip)):
            membrane(fin, *tri, lambda i, j, k: LEV_FIN_LIGHT if math.hypot(i - 6, k - 50) // 3 % 3 == 0 else LEV_FIN, lambda i, j, k: math.hypot(i - 22, k - 47) < 2.2 or math.hypot(i - 17, k - 63) < 1.8, 2)
    for a, b in zip(base, tips):
        tube(fin, [(*a, 1.8), (*[a[n] * .4 + b[n] * .6 for n in range(3)], 1.3), (*b, .8)], scale)
        box(fin, b[0] - 1, b[0], b[1] - 1, b[1], b[2] - 1, b[2], LEV_GLOW)
    both(parts, "Fin", fin, (6, 3, 50))
    head = {}
    ellipsoid(head, (0, -4, 64), (9, 9, 7), scale)
    loft(head, [(60, 0, -14, 7, 14), (64, 0, -14, 7.4, 14.6), (67, 0, -11, 6, 12), (70, 0, -6, 4.6, 8)], scale, 2.4)
    box(head, -5, 4, -26, -6, 59, 60, LEV_MOUTH)
    for j in range(-27, -8, 3):  # teeth
        w = round(7 * (1 - max(0, (-j - 14) / 14.6) ** 2.4) ** .42)
        long = 5 if j in (-24, -21) else 3
        for s in (-1, 1):
            i = w - 1 if s > 0 else -w
            hang(head, i, j, 60, long, LEV_TOOTH)
            hang(head, i, j + 1, 60, long - 2, LEV_TOOTH)
    for s in (-1, 1):
        box(head, 3 if s > 0 else -4, 3 if s > 0 else -4, -28, -27, 65, 66, LEV_HOLE)  # nostrils
        for n in range(8):  # brows
            ellipsoid(head, (s * (6 + n * .3), -16 + n * 1.7, 69 + n * .5), (1.8, 1.6, 1.4), lambda i, j, k: LEV_DEEP)
        tube(head, [(6 * s, -22, 61, 1.4), (11 * s, -26, 56, 1.1), (12 * s, -24, 49, .9), (14 * s, -20, 45, .7)], skin)  # whiskers
        tube(head, [(6 * s, -2, 69, 2.6), (11 * s, 3, 77, 2.2), (12 * s, 8, 85, 1.5), (10 * s, 11, 90, .8)], coral)  # crown of coral
        tube(head, [(11 * s, 3, 77, 1.8), (16 * s, 4, 81, 1.4), (17 * s, 5, 86, .8)], coral)
        tube(head, [(3 * s, -3, 70, 2), (5 * s, 1, 78, 1.6), (3 * s, 3, 84, .9)], coral)
        tube(head, [(8 * s, 2, 64, 2), (14 * s, 8, 66, 1.4), (18 * s, 12, 70, .8)], skin)
    for n in range(4):
        tube(head, [(0, -16 + n * 6, 68 + n, 1.8), (0, -13 + n * 6, 72 + n * 2, 1.2), (0, -10 + n * 6, 75 + n * 2, .7)], skin)
    eyes = {}
    for s in (-1, 1):
        box(eyes, 6 if s > 0 else -8, 7 if s > 0 else -7, -17, -13, 65, 67, LEV_EYE_GLOW)
        box(eyes, 5 if s > 0 else -6, 5 if s > 0 else -6, -19, -18, 65, 66, LEV_EYE_GLOW)
    carve(head, eyes)
    parts["Head"] = (head, (0, 0, 59))
    parts["Eyes"] = (eyes, (0, 0, 59))
    jaw = {}
    loft(jaw, [(50, 0, -10, 3.6, 8), (53, 0, -12, 5.6, 12), (56, 0, -12, 6.2, 12.6)], lambda i, j, k: belly(i, j, k) if k < 54 else scale(i, j, k), 2.4)
    box(jaw, -4, 3, -22, -4, 55, 56, LEV_MOUTH)
    tube(jaw, [(0, -6, 57, 1.8), (0, -15, 57, 1.6), (0, -22, 58, 1)], lambda i, j, k: LEV_TONGUE)
    for j in range(-23, -8, 3):
        w = round(6.2 * (1 - max(0, (-j - 12) / 12.6) ** 2.4) ** .42) if j > -24 else 2
        for s in (-1, 1):
            i = w - 1 if s > 0 else -w
            box(jaw, i, i, j, j, 57, 59, LEV_TOOTH)
    for i, n in ((-2, 6), (1, 8), (3, 4)):
        hang(jaw, i, -16, 51, n, LEV_WEED)
    carve(jaw, head)
    parts["Jaw"] = (jaw, (0, -1, 57))
    tail = {}
    tube(tail, [(*ring[0][:3], 6.2), (-21, 25, 14, 5.4), (-27, 28, 26, 4.2), (-25, 27, 38, 3.2), (-20, 26, 47, 2.4)], scale)
    for tip in ((-36, 27, 60), (-21, 27, 67), (-6, 27, 60)):
        tube(tail, [(-20, 26, 47, 1.8), (*tip, .9)], scale)
    for a, b in (((-36, 27, 60), (-21, 27, 66)), ((-21, 27, 66), (-6, 27, 60))):
        membrane(tail, (-20, 26, 46), a, ((a[0] + b[0]) / 2, 27, 59), skin, thick=2)
        membrane(tail, (-20, 26, 46), b, ((a[0] + b[0]) / 2, 27, 59), skin, thick=2)
    parts["Tail"] = (tail, (-15, 22, 9))
    return parts


ROLES = [("GhostCaptain", ghost_captain, VOXEL), ("SewerGiant", sewer_giant, VOXEL), ("Leviathan", leviathan, VOXEL)]
