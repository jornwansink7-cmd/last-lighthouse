# Story, set I: the five survivors of stage 15 (Config/Survivors, moved by shared/SurvivorFigure in the
# story and on the island), the footprints that lead to them and the float on the fishing spots of stage 9.
# Own palette voxel_kit.STORY_COLORS["StoryMapI"]. Front is -Y, Roblox x = -i, the feet stand on Z = 0.
# Figures: parts Torso, Head, LeftArm, RightArm, LeftLeg, RightLeg; an arm holds its thing, so it swings along.
import math

import voxel_kit as kit
from boss_shapes_b1 import carve, loft
from voxel_kit import box, ellipsoid, tube

globals().update(kit.COLORS)

V = 0.1
CHILD = 0.082  # Noor is a girl: the same body, smaller
HIP, SHOULDER, NECK = 18, 33, 35


def skin(light, dark):
    return lambda i, j, k: dark if (i * 3 + j * 5 + k * 7) % 17 == 0 else light


def cloth(main, dark, light=None):
    """Woven cloth: a dark fold now and then, a light thread."""
    def fn(i, j, k):
        n = math.sin(i * .9 + k * .22) + math.sin(k * .55 - j * .7)
        if n > 1.45:
            return dark
        return light if light is not None and n < -1.5 else main
    return fn


def leg(side, trousers, boot, sole, cuff=None, high=5):
    """side 1 = +X. Trousers with a knee fold, a boot with laces and a sole."""
    v = {}
    i0 = 1 if side > 0 else -7
    box(v, i0, i0 + 5, -3, 3, high, 18, trousers)
    box(v, i0, i0 + 5, -4, -4, 9, 11, trousers)  # the knee
    box(v, i0, i0 + 5, -5, 3, 1, high, boot)
    box(v, i0, i0 + 5, -7, -5, 1, 3, boot)  # the toe
    box(v, i0, i0 + 5, -7, 3, 0, 0, sole)
    for k in (4, 5):
        v[(i0 + 2, -6 + (k == 5), k)] = v[(i0 + 3, -6 + (k == 5), k)] = sole
    if cuff is not None:
        box(v, i0 - (side < 0), i0 + 5 + (side > 0), -5, 4, high + 1, high + 2, cuff)
    return v, (3.5 * side, 0, HIP)


def arm(side, sleeve, hand, cuff=None, bare=0):
    """Hangs down beside the body; `bare` = how many voxels of forearm show."""
    v = {}
    i0 = 9 if side > 0 else -14
    box(v, i0, i0 + 4, -3, 2, 19 + bare, 33, sleeve)
    box(v, i0 + (side > 0) * 0, i0 + 4, -2, 1, 34, 34, sleeve)  # round shoulder
    if bare:
        box(v, i0 + 1, i0 + 3, -2, 1, 18, 19 + bare, hand)
    if cuff is not None:
        box(v, i0 - (side < 0), i0 + 4 + (side > 0), -4, 3, 19 + bare, 20 + bare, cuff)
    box(v, i0, i0 + 4, -3, 2, 14, 18, hand)
    thumb = i0 if side > 0 else i0 + 4
    box(v, thumb, thumb, -4, -4, 16, 18, hand)
    return v, (11.5 * side, 0, SHOULDER)


def trunk(fn, waist=8, chest=8.6):
    v = {}
    loft(v, [(18, 0, 0, waist, 4.6), (24, 0, 0, waist, 4.6), (31, 0, 0, chest, 5), (34, 0, 0, chest - .8, 4.4)], fn, 5)
    return v


def face(tone, dark, eye, brow, smile=True, white=None):
    """A head 12 wide with eyes that have a white, brows, a nose, ears and a mouth."""
    v = {}
    box(v, -2, 1, -2, 2, 33, 35, dark)  # neck
    loft(v, [(35, 0, 0, 5, 5), (37, 0, 0, 6, 6), (45, 0, 0, 6, 6), (47, 0, 0, 5.4, 5.4)], skin(tone, dark), 5)
    for s in (-1, 1):
        a = 2 if s > 0 else -4
        box(v, a, a + 1, -6, -6, 40, 42, white or SV_WHITE)
        inner = a if s > 0 else a + 1
        box(v, inner, inner, -6, -6, 40, 41, eye)
        box(v, a, a + 1, -7, -7, 44, 44, brow)
        box(v, 6 if s > 0 else -7, 6 if s > 0 else -7, -1, 1, 39, 42, dark)  # ears
    box(v, -1, 0, -7, -7, 38, 40, dark)
    box(v, -2, 1, -6, -6, 36, 36, SV_MOUTH)
    if smile:
        for i in (-3, 2):
            v[(i, -6, 37)] = SV_MOUTH
    return v


def hair_cap(v, fn, low_back=38, side=41, fringe=45, r=6.9):
    """Hair round the skull: open at the face."""
    for i in range(-8, 8):
        for j in range(-8, 8):
            for k in range(low_back, 51):
                x, y, z = (i + .5) / r, (j + .3) / r, (k - 43) / 7.3
                if abs(x) ** 4 + abs(y) ** 4 + abs(max(z, 0)) ** 4 > 1 or (i, j, k) in v:
                    continue
                if j < -4 and k < fringe + (abs(i) < 3):
                    continue
                if j < 1 and k < side:
                    continue
                v[(i, j, k)] = fn(i, j, k)


def strands(a, b, light):
    return lambda i, j, k: light if (i * 2 + j + k // 5) % 9 == 0 else (b if (i + j * 2 + k // 4) % 4 == 0 else a)


# --- Mara, the doctor: a long white coat over a red jumper, stethoscope, her bag ----------------------
def mara():
    white = cloth(SV_WHITE, SV_GREY_LIGHT)
    body = trunk(cloth(SV_RED, SV_RED_DARK, SV_RED_LIGHT))
    coat = {}
    loft(coat, [(9, 0, 1, 9.6, 6.6), (18, 0, .4, 9, 5.8), (24, 0, 0, 8.9, 5.6), (31, 0, 0, 9.4, 5.8), (34, 0, 0, 8.4, 5.2)], white, 5,
         keep=lambda i, j, k, d: d > .42 and not (j < -2 and abs(i + .5) < 1.6 + max(0, (k - 24)) * .33 + max(0, 18 - k) * .5))
    for k in range(9, 35):  # hem and edges of the coat
        for i in range(-10, 10):
            if (i, -6, k) in coat and ((i + 1, -6, k) not in coat and i < 0 or (i - 1, -6, k) not in coat and i > 0):
                coat[(i, -6, k)] = SV_GREY_LIGHT
    body.update(coat)
    for i0 in (-8, 4):  # pockets, a pen and a thermometer
        box(body, i0, i0 + 3, -7, -7, 14, 18, SV_GREY_LIGHT)
        box(body, i0, i0 + 3, -8, -8, 18, 18, SV_GREY)
    box(body, 4, 7, -7, -7, 26, 29, SV_GREY_LIGHT)
    box(body, 5, 5, -8, -8, 28, 31, SV_BLUE), box(body, 7, 7, -8, -8, 28, 30, SV_RED)
    for s in (-1, 1):  # the stethoscope round her neck
        tube(body, [(4.6 * s, 3, 34.6, .9), (5 * s, -3, 34, .9), (3.4 * s, -6.6, 29, .8), (1.6 * s, -6.8, 25, .8)], lambda i, j, k: SV_INK)
    tube(body, [(1.6, -6.8, 25, .8), (-1.6, -6.8, 25, .8), (-2, -7, 21, .8)], lambda i, j, k: SV_INK)
    box(body, -4, -1, -8, -7, 18, 20, SV_STEEL), box(body, -3, -2, -9, -9, 19, 19, SV_STEEL_LIGHT)
    head = face(SV_SKIN_TAN, SV_SKIN_TAN_DARK, SV_BROWN_DARK, SV_HAIR_DARK)
    dark = strands(SV_HAIR_DARK, SV_INK, SV_HAIR_BROWN)
    hair_cap(head, dark, 38, 40, 45)
    ellipsoid(head, (0, 9.4, 47), (4, 3.6, 3.8), dark)  # a bun with a red ribbon
    for a in range(0, 360, 12):
        x, z = math.cos(math.radians(a)) * 3.6, math.sin(math.radians(a)) * 3.4
        head[(math.floor(x), 7, math.floor(47 + z))] = SV_RED
    box(head, -7, -7, -4, -3, 39, 40, SV_BRASS), box(head, 6, 6, -4, -3, 39, 40, SV_BRASS)
    left, right = arm(1, white, SV_SKIN_TAN, SV_GREY_LIGHT), arm(-1, white, SV_SKIN_TAN, SV_GREY_LIGHT)
    box(left[0], 14, 14, -3, 2, 25, 30, SV_TEAL)  # an armband with a white cross
    box(left[0], 8, 14, -4, -4, 25, 30, SV_TEAL), box(left[0], 8, 14, 3, 3, 25, 30, SV_TEAL)
    for (i, k) in ((11, 26), (11, 27), (11, 28), (11, 29), (10, 27), (12, 27), (10, 28), (12, 28)):
        left[0][(i, -5, k)] = SV_WHITE
    bag = {}  # the doctor's bag in her right hand, its long side forward
    loft(bag, [(3, -11.5, -.5, 3, 8), (9, -11.5, -.5, 3, 8), (12, -11.5, -.5, 1.4, 7)],
         lambda i, j, k: SV_LEATHER_DARK if k in (3, 12) or j in (-6, 5) else SV_LEATHER, 5)
    for j in (-5, 4):
        box(bag, -12, -12, j, j, 12, 14, SV_BRASS)
    box(bag, -12, -12, -5, 4, 14, 14, SV_LEATHER_DARK)
    for (j, k) in ((-1, 5), (-1, 6), (-1, 7), (-1, 8), (0, 5), (0, 6), (0, 7), (0, 8), (-2, 6), (-2, 7), (1, 6), (1, 7)):
        bag[(-15, j, k)] = SV_TEAL
    carve(bag, right[0])
    right[0].update(bag)
    trousers = cloth(SV_NAVY, SV_INK)
    return {"Torso": (body, (0, 0, HIP)), "Head": (head, (0, 0, NECK)), "LeftArm": left, "RightArm": right,
            "LeftLeg": leg(1, trousers, SV_LEATHER_DARK, SV_INK), "RightLeg": leg(-1, trousers, SV_LEATHER_DARK, SV_INK)}


# --- Bram, the fisherman: blue jumper, yellow oilskin trousers with braces, a big beard, his catch ------
def bram():
    knit = lambda i, j, k: SV_BLUE_DARK if k % 3 == 0 else (SV_BLUE_LIGHT if (i + k // 3) % 4 == 0 else SV_BLUE)
    oil = cloth(SV_YELLOW, SV_YELLOW_DARK, SV_YELLOW_LIGHT)
    body = trunk(knit, 9, 9)
    loft(body, [(18, 0, -.3, 9.6, 5.8), (24, 0, -.3, 9.6, 5.8)], oil, 5)
    box(body, -6, 5, -7, -6, 23, 29, oil)  # the bib with a pocket
    box(body, -3, 2, -8, -8, 24, 27, SV_YELLOW_DARK)
    for s in (-1, 1):
        i0 = 4 if s > 0 else -6
        box(body, i0, i0 + 1, -7, -6, 29, 33, SV_LEATHER_DARK)
        box(body, i0, i0 + 1, -6, 5, 34, 35, SV_LEATHER_DARK)
        box(body, i0, i0 + 1, 5, 6, 24, 34, SV_LEATHER_DARK)
        box(body, i0, i0 + 1, -8, -8, 28, 29, SV_BRASS)
    loft(body, [(34, 0, 0, 5, 5), (36, 0, 0, 4.6, 4.6)], knit, 3)  # rolled collar
    head = face(SV_SKIN_RED, SV_SKIN_RED_DARK, SV_BLUE_DARK, SV_BEARD, smile=False)
    beard = strands(SV_BEARD, SV_BEARD_DARK, SV_WHITE)
    for i in range(-7, 7):
        depth = 7 - (abs(i + .5) / 3.2) ** 1.6
        for k in range(math.floor(34 - depth), 41):
            for j in range(-10, 2):
                edge = 9.2 - max(0, 33 - k) * .45 - abs(i + .5) * .25
                if -j <= edge and (i, j, k) not in head and not (k > 37 and abs(i + .5) < 5 and j < -5) and not (j > -4 and abs(i + .5) < 5.5):
                    head[(i, j, k)] = beard(i, j, k)
    hair_cap(head, beard, 37, 41, 46, 6.8)
    for s in (-1, 1):  # moustache
        tube(head, [(.8 * s, -8.6, 37.6, 1), (4 * s, -8, 36.6, .9)], strands(SV_WHITE, SV_BEARD, SV_BEARD))
    box(head, -1, 0, -9, -8, 38, 41, SV_SKIN_RED_DARK)
    wool = lambda i, j, k: SV_RED_DARK if (i + j) % 3 == 0 else SV_RED
    loft(head, [(45, 0, 0, 7.2, 7.2), (48, 0, 0, 7.2, 7.2), (51, 0, .4, 5.8, 5.8), (53, 0, .8, 3, 3)], wool, 3.4)
    loft(head, [(44, 0, 0, 7.8, 7.8), (46, 0, 0, 7.8, 7.8)], lambda i, j, k: SV_RED_LIGHT if (i + j) % 2 else SV_RED, 3.4)
    for i in range(-6, 6):  # keep the face free under the brim
        for k in (44,):
            head.pop((i, -8, k), None)
    left, right = arm(1, knit, SV_SKIN_RED, SV_BLUE_DARK, 3), arm(-1, knit, SV_SKIN_RED, SV_BLUE_DARK, 3)
    fish = right[0]  # two fish on a string
    for n, (j, top) in enumerate(((-3, 12), (2, 10))):
        tube(fish, [(-11.5, j * .4, 14, .5), (-11.5, j, top, .5)], lambda i, j, k: SV_ROPE)
        for k in range(top - 11, top + 1):
            t = (top - k) / 11
            r = 2.9 * math.sin(math.pi * min(1, t * 1.05 + .08)) ** .7 if t < .85 else 1 + (t - .85) * 12
            for jj in range(-4, 5):
                if abs(jj) <= r:
                    for i in (-13, -12, -11):
                        fish[(i, j + jj, k)] = SV_FISH_DARK if jj > r * .35 else (SV_FISH if (jj + k) % 3 else SV_STEEL_LIGHT)
        fish[(-14, j - 1, top - 2)] = SV_INK
    return {"Torso": (body, (0, 0, HIP)), "Head": (head, (0, 0, NECK)), "LeftArm": left, "RightArm": right,
            "LeftLeg": leg(1, oil, SV_GREEN_DARK, SV_INK, SV_GREEN, 7), "RightLeg": leg(-1, oil, SV_GREEN_DARK, SV_INK, SV_GREEN, 7)}


# --- Ilse, the mechanic: ochre shirt, dungarees, goggles in her ginger hair, belt with tools, a spanner ----
def ilse():
    shirt = cloth(SV_YELLOW, SV_YELLOW_DARK, SV_YELLOW_LIGHT)
    denim = cloth(SV_DENIM, SV_DENIM_DARK, SV_DENIM_LIGHT)
    body = trunk(shirt)
    loft(body, [(18, 0, 0, 8.6, 5.4), (24, 0, 0, 8.6, 5.4)], denim, 5)
    box(body, -5, 4, -7, -5, 24, 30, denim)
    box(body, -3, 2, -8, -8, 26, 29, SV_DENIM_DARK)
    box(body, -2, -2, -9, -9, 28, 31, SV_YELLOW_LIGHT)  # a pencil
    for s in (-1, 1):
        i0 = 3 if s > 0 else -5
        box(body, i0, i0 + 1, -6, 4, 34, 35, denim), box(body, i0, i0 + 1, -6, -5, 30, 34, denim), box(body, i0, i0 + 1, 5, 5, 24, 34, denim)
        box(body, i0, i0 + 1, -8, -8, 29, 30, SV_BRASS)
    loft(body, [(20, 0, 0, 9.4, 6.2), (22, 0, 0, 9.4, 6.2)], lambda i, j, k: SV_LEATHER_DARK if k == 20 else SV_LEATHER, 5)  # belt
    box(body, -2, 1, -8, -7, 20, 22, SV_BRASS)
    box(body, 5, 8, -9, -7, 15, 21, SV_LEATHER), box(body, 5, 8, -9, -9, 20, 21, SV_LEATHER_DARK)
    box(body, 6, 6, -8, -8, 22, 25, SV_RED), box(body, 8, 8, -8, -8, 22, 24, SV_STEEL)  # screwdriver, file
    box(body, -9, -8, -8, -7, 13, 21, SV_WOOD), box(body, -10, -6, -9, -7, 19, 21, SV_STEEL)  # hammer
    head = face(SV_SKIN, SV_SKIN_DARK, SV_GREEN_DARK, SV_HAIR_GINGER_DARK)
    for p in ((-5, 39), (-3, 39), (3, 39), (5, 39), (4, 38), (-4, 38)):
        if (p[0], -6, p[1]) in head:
            head[(p[0], -6, p[1])] = SV_FRECKLE
    box(head, 3, 5, -7, -7, 37, 37, SV_GREASE)  # grease on her cheek
    ginger = strands(SV_HAIR_GINGER, SV_HAIR_GINGER_DARK, SV_HAIR_GINGER_LIGHT)
    hair_cap(head, ginger, 37, 38, 45, 7.2)
    for s in (-1, 1):  # short locks that stick out
        for (j, k) in ((-2, 38), (2, 36), (5, 35)):
            tube(head, [(6.4 * s, j, k + 3, 1.3), (8 * s, j + 1, k, .8)], ginger)
    tube(head, [(-3, -6, 48, 1.4), (1, -7, 46.6, 1.2)], ginger)
    strap = {}
    loft(strap, [(46, 0, 0, 7.7, 7.7), (48, 0, 0, 7.7, 7.7)], lambda i, j, k: SV_LEATHER_DARK, 4, keep=lambda i, j, k, d: d > .72)
    head.update(strap)
    for s in (-1, 1):  # goggles pushed up
        for i in range(-3, 4):
            for k in range(-3, 4):
                d = math.hypot(i, k)
                if d <= 3.2:
                    x = 3 * s + s * .5 + i
                    head[(math.floor(x), -9, 47 + k)] = SV_BRASS if d > 2.1 else (SV_GLASS_LIGHT if i + k > 1 else SV_GLASS)
                    head[(math.floor(x), -8, 47 + k)] = SV_BRASS_DARK
    left, right = arm(1, shirt, SV_SKIN, SV_YELLOW_DARK, 7), arm(-1, shirt, SV_SKIN, SV_YELLOW_DARK, 7)
    for a in (left[0], right[0]):
        for (i, j, k) in list(a):
            if k < 18:
                a[(i, j, k)] = SV_LEATHER if (i + k) % 5 else SV_LEATHER_DARK  # work gloves
    sp = {}  # a big spanner, held forward
    box(sp, -12, -11, -18, 5, 15, 16, lambda i, j, k: SV_STEEL_LIGHT if k == 16 else SV_STEEL)
    for i in range(-16, -6):
        for j in range(-25, -16):
            d = math.hypot(i + 11.5, j + 20.5)
            if d <= 4.6 and not (j < -19 and abs(i + 11.5) < 2):
                box(sp, i, i, j, j, 15, 16, SV_STEEL_LIGHT if d > 3.4 else SV_STEEL)
    for i in range(-15, -7):
        for j in range(3, 10):
            if 1.4 < math.hypot(i + 11.5, j - 6) <= 3.2:
                box(sp, i, i, j, j, 15, 16, SV_STEEL)
    carve(sp, right[0])
    right[0].update(sp)
    return {"Torso": (body, (0, 0, HIP)), "Head": (head, (0, 0, NECK)), "LeftArm": left, "RightArm": right,
            "LeftLeg": leg(1, denim, SV_LEATHER, SV_INK, SV_DENIM_LIGHT), "RightLeg": leg(-1, denim, SV_LEATHER, SV_INK, SV_DENIM_LIGHT)}


# --- Tobias, the bookkeeper: green waistcoat, bow tie, round glasses, a cap, satchel and his ledger --------
def tobias():
    shirt = cloth(SV_CREAM, SV_PAPER_DARK, SV_WHITE)
    vest = lambda i, j, k: SV_GREEN_DARK if (i % 4 == 0) != (k % 5 == 0) else (SV_GREEN_LIGHT if i % 4 == 0 else SV_GREEN)
    body = trunk(shirt, 7.6, 8)
    loft(body, [(17, 0, 0, 8.4, 5.4), (24, 0, 0, 8.2, 5.2), (31, 0, 0, 8.6, 5.6), (34, 0, 0, 7.8, 5)], vest, 5,
         keep=lambda i, j, k, d: not (j < -3 and abs(i + .5) < (k - 27) * .55))
    for k in (18, 21, 24, 27):
        box(body, -1, 0, -7, -6, k, k, SV_BRASS)
    for s in (-1, 1):  # bow tie, collar points
        for n in range(4):
            box(body, *(sorted((s * (n + 1) - (s < 0) * 0, s * (n + 1)))), -7, -6, 32 - n // 2, 33 + n // 2, SV_RED if n < 3 else SV_RED_DARK)
    box(body, -1, 0, -8, -6, 32, 33, SV_RED_DARK)
    for n in range(8):  # watch chain
        body[(1 + n, -7, 22 - round(math.sin(n / 7 * math.pi) * 2))] = SV_BRASS
    for n in range(30):  # strap of the satchel over his shoulder
        t = n / 29
        i = round(-7 + t * 15)
        box(body, i, i + 1, -7, -7, round(34 - t * 15), round(35 - t * 15), SV_LEATHER_DARK)
        box(body, i, i + 1, 5, 6, round(34 - t * 15), round(35 - t * 15), SV_LEATHER_DARK)
    box(body, 8, 11, -4, 5, 12, 20, SV_LEATHER), box(body, 11, 12, -4, 5, 16, 20, SV_LEATHER_DARK), box(body, 13, 13, 0, 1, 15, 17, SV_BRASS)
    for j in range(-2, 4, 2):
        box(body, 9, 10, j, j, 21, 22, SV_PAPER)
    head = face(SV_SKIN_DEEP, SV_SKIN_DEEP_DARK, SV_INK, SV_INK, smile=False)
    hair_cap(head, strands(SV_INK, SV_HAIR_DARK, SV_HAIR_DARK), 38, 40, 46, 6.8)
    for s in (-1, 1):  # round glasses
        for i in range(-3, 4):
            for k in range(-3, 4):
                if 2.2 < math.hypot(i, k) <= 3.3:
                    head[(math.floor(3 * s + s * .2 + i - (s < 0) * 0), -8, 41 + k)] = SV_BRASS
        box(head, 6 if s > 0 else -7, 6 if s > 0 else -7, -7, -2, 42, 42, SV_BRASS)
        box(head, 2 if s > 0 else -4, 3 if s > 0 else -3, -7, -7, 45 , 45, SV_INK)  # worried brows
    box(head, -1, 0, -8, -8, 41, 41, SV_BRASS)
    tweed = lambda i, j, k: SV_LEATHER_DARK if (i + k) % 4 == 0 else (SV_TWEED_LIGHT if (j + k) % 5 == 0 else SV_TWEED)
    loft(head, [(47, 0, 0, 7.4, 7.4), (49, 0, -.4, 8, 8), (51, 0, .2, 6.6, 6.6)], tweed, 3)
    for i in range(-6, 6):
        for j in range(-11, -5):
            if math.hypot((i + .5) / 6, (j + 5) / 5.6) < 1:
                head[(i, j, 47)] = SV_LEATHER_DARK
    box(head, -1, 0, -1, 0, 52, 52, SV_LEATHER_DARK)
    left, right = arm(1, shirt, SV_SKIN_DEEP, SV_GREEN_DARK, 4), arm(-1, shirt, SV_SKIN_DEEP, SV_GREEN_DARK, 4)
    book = {}  # the ledger under his right arm
    box(book, -14, -10, -9, 4, 10, 18, SV_PAPER)
    box(book, -15, -15, -10, 4, 9, 19, SV_RED_DARK), box(book, -9, -9, -10, 4, 9, 19, SV_RED_DARK), box(book, -15, -9, 5, 5, 9, 19, SV_RED)
    box(book, -16, -16, -7, 1, 13, 15, SV_BRASS)
    box(book, -12, -12, -11, -10, 7, 12, SV_YELLOW)
    for (i, j, k) in list(book):
        if -14 <= i <= -10 and k in (10, 18) or (-14 <= i <= -10 and j == -9 and k % 2):
            book[(i, j, k)] = SV_PAPER_DARK
    carve(book, right[0])
    right[0].update(book)
    trousers = cloth(SV_TWEED, SV_LEATHER_DARK, SV_TWEED_LIGHT)
    return {"Torso": (body, (0, 0, HIP)), "Head": (head, (0, 0, NECK)), "LeftArm": left, "RightArm": right,
            "LeftLeg": leg(1, trousers, SV_INK, SV_LEATHER_DARK, None, 3), "RightLeg": leg(-1, trousers, SV_INK, SV_LEATHER_DARK, None, 3)}


# --- Noor, the girl who draws: purple raincoat, hood down, two plaits, sketchbook and a little lantern -------
def noor():
    coat = cloth(SV_PURPLE, SV_PURPLE_DARK, SV_PURPLE_LIGHT)
    body = trunk(coat, 8, 8)
    loft(body, [(11, 0, 0, 10.4, 7.4), (18, 0, 0, 8.8, 5.8), (26, 0, 0, 8.4, 5.4)], coat, 4)
    for k in range(11, 13):
        for (i, j, kk) in [p for p in body if p[2] == k]:
            body[(i, j, kk)] = SV_CREAM if k == 11 else SV_PURPLE_LIGHT
    for k in (14, 19, 24, 29):  # wooden toggles
        box(body, -2, 1, -8 if k < 18 else -6, -7 if k < 18 else -6, k, k, SV_WOOD)
        box(body, 0, 0, -8, -6, k, k, SV_ROPE)
    ellipsoid(body, (0, 5, 33.5), (6.5, 3.2, 4), coat)  # the hood on her back
    ellipsoid(body, (0, 4.6, 36), (4.6, 2, 2), lambda i, j, k: SV_PURPLE_DARK)
    scarf = lambda i, j, k: SV_CREAM if (i + j) % 5 < 2 else SV_TEAL
    loft(body, [(33, 0, 0, 5.6, 5.6), (35, 0, 0, 5.2, 5.2)], scarf, 3)
    box(body, 2, 4, -8, -6, 26, 33, lambda i, j, k: SV_CREAM if k % 4 == 0 else SV_TEAL)
    head = face(SV_SKIN_WARM, SV_SKIN_WARM_DARK, SV_BROWN_DARK, SV_HAIR_BROWN)
    for (i, k) in ((-5, 38), (-4, 38), (4, 38), (3, 38)):
        head[(i, -6, k)] = SV_BLUSH
    brown = strands(SV_HAIR_BROWN, SV_HAIR_DARK, SV_HAIR_BROWN_LIGHT)
    hair_cap(head, brown, 38, 40, 44, 7)
    for s in (-1, 1):  # plaits with a ribbon
        for n in range(6):
            ellipsoid(head, (7.2 * s, 2.5 - n * .5, 39 - n * 2.4), (1.9, 1.9, 1.7), (lambda i, j, k: SV_HAIR_BROWN) if n % 2 else (lambda i, j, k: SV_HAIR_BROWN_LIGHT))
        ellipsoid(head, (7.2 * s, -.6, 25.6), (1.7, 1.7, .9), lambda i, j, k: SV_YELLOW)
        ellipsoid(head, (7.2 * s, -.8, 23.4), (1.3, 1.3, 1.7), brown)
    box(head, 4, 6, -8, -7, 46, 47, SV_YELLOW), box(head, 5, 5, -8, -8, 45, 48, SV_YELLOW)  # a hairpin like a star
    left, right = arm(1, coat, SV_SKIN_WARM, SV_CREAM), arm(-1, coat, SV_SKIN_WARM, SV_CREAM)
    book = left[0]  # sketchbook under her left arm, crayons sticking out
    pad = {}
    box(pad, 13, 13, -10, 5, 8, 20, SV_TEAL), box(pad, 14, 14, -9, 4, 9, 19, SV_PAPER), box(pad, 15, 15, -9, 4, 9, 19, SV_PAPER)
    for (j, k, c) in ((-2, 11, SV_WHITE), (-2, 12, SV_RED), (-2, 13, SV_WHITE), (-2, 14, SV_RED), (-2, 15, SV_WHITE), (-2, 16, SV_YELLOW), (-3, 16, SV_YELLOW_LIGHT), (-4, 16, SV_YELLOW_LIGHT), (-5, 17, SV_YELLOW_LIGHT),
                      (-1, 11, SV_WHITE), (-1, 12, SV_RED), (-1, 13, SV_WHITE), (-1, 14, SV_RED), (-1, 15, SV_WHITE), (-1, 16, SV_YELLOW)):
        pad[(15, j, k)] = c  # she drew the lighthouse and its light
    for j in range(-8, 4):
        pad[(15, j, 10)] = SV_BLUE
        pad[(15, j, 11)] = pad[(15, j, 11)] if j in (-2, -1) else (SV_BLUE_LIGHT if j % 3 else SV_PAPER)
    for n, c in enumerate((SV_RED, SV_YELLOW, SV_BLUE)):
        box(pad, 14, 14, 1 + n, 1 + n, 20, 22, c)
    carve(pad, book)
    book.update(pad)
    lamp = {}  # a storm lantern in her right hand
    tube(lamp, [(-11.5, -4.5, 9.5, .6), (-11.5, -3.5, 13, .6), (-11.5, 2.5, 13, .6), (-11.5, 3.5, 9.5, .6)], lambda i, j, k: SV_STEEL)
    loft(lamp, [(0, -11.5, -.5, 4, 4), (1, -11.5, -.5, 4, 4)], lambda i, j, k: SV_BRASS_DARK, 3)
    loft(lamp, [(2, -11.5, -.5, 2.7, 2.7), (7, -11.5, -.5, 2.7, 2.7)], lambda i, j, k: SV_LAMP_GLOW, 3)
    loft(lamp, [(8, -11.5, -.5, 4, 4), (10, -11.5, -.5, 2, 2)], lambda i, j, k: SV_BRASS, 3)
    for i in (-15, -9):
        for j in (-4, 2):
            box(lamp, i, i, j, j, 1, 8, SV_BRASS)
    carve(lamp, right[0])
    right[0].update({(i, j, k + 1): c for (i, j, k), c in lamp.items()})
    tights = lambda i, j, k: SV_CREAM if k % 4 < 2 else SV_TEAL
    return {"Torso": (body, (0, 0, HIP)), "Head": (head, (0, 0, NECK)), "LeftArm": left, "RightArm": right,
            "LeftLeg": leg(1, tights, SV_YELLOW, SV_YELLOW_DARK, SV_YELLOW_LIGHT, 7), "RightLeg": leg(-1, tights, SV_YELLOW, SV_YELLOW_DARK, SV_YELLOW_LIGHT, 7)}


# --- A footprint, 0.9 x 1.5: heel and sole pressed in, a crumbled rim. Coloured by its part ----------------
def footprint(side):
    def make():
        deep, rim = {}, {}
        def inside(i, j, grow=0):
            y = j + .5
            sole = ((i + .5 - .5) / (3.1 + grow)) ** 2 + ((y + 3.2) / (4.3 + grow)) ** 2 <= 1
            heel = ((i + .5) / (2.4 + grow)) ** 2 + ((y - 4.7) / (2.5 + grow)) ** 2 <= 1
            return sole or heel or (abs(i + .5) < 1.2 + grow and -1 < y < 4)
        for i in range(-6, 6):
            for j in range(-9, 9):
                if inside(i, j):
                    deep[(i, j, 0)] = SV_INK
                    if j % 3 == 0 and not -1 < j < 3:  # the ribs of the sole
                        deep[(i, j, 1)] = SV_INK
                elif inside(i, j, 1.2):
                    rim[(i, j, 0)] = SV_LEATHER
                    if (i * 5 + j * 3) % 7 < 4:
                        rim[(i, j, 1)] = SV_LEATHER
        parts = {"TintDark": deep, "TintLight": rim}
        if side < 0:
            parts = {n: kit.mirror(v) for n, v in parts.items()}
        return {n: (v, (0, 0, 0)) for n, v in parts.items()}
    return make


# --- The float of a fishing spot: half under water (the water is at k 6), rings of foam round it ------------
def bobber():
    v = {}
    for k in range(0, 13):
        r = 5.6 * math.sin(math.pi * (k + 1) / 14) ** .6
        for i in range(-6, 6):
            for j in range(-6, 6):
                if math.hypot(i + .5, j + .5) <= r:
                    v[(i, j, k)] = SV_RED if k > 7 else (SV_RED_DARK if k == 7 else (SV_WHITE if (i + j) % 6 else SV_GREY_LIGHT))
    box(v, -1, 0, -1, 0, 13, 18, lambda i, j, k: SV_WHITE if k % 4 < 2 else SV_RED)
    box(v, -2, 1, -2, 1, 13, 13, SV_BRASS)
    box(v, -1, 0, -1, 0, 19, 21, SV_LAMP_GLOW)
    ring = {}
    for i in range(-16, 16):
        for j in range(-16, 16):
            d, a = math.hypot(i + .5, j + .5), math.degrees(math.atan2(j + .5, i + .5)) % 360
            if 7.4 < d <= 9 and a % 90 < 66 or 13 < d <= 14.4 and (a + 40) % 72 < 40:
                ring[(i, j, 6)] = SV_WHITE if d < 10 else SV_FOAM
    return {"Body": (v, (0, 0, 0)), "Ripple": (ring, (0, 0, 0))}


ROLES = [
    ("SurvivorMara", mara, V), ("SurvivorBram", bram, V), ("SurvivorIlse", ilse, V), ("SurvivorTobias", tobias, V), ("SurvivorNoor", noor, CHILD),
    ("PrintLeft", footprint(1), V), ("PrintRight", footprint(-1), V), ("Bobber", bobber, V),
]
