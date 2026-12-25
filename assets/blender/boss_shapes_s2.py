# The special bosses of level 5, part 2: De Sfinx (Woestijn), De Spiegelgeest (Spook), De Vleesetende
# Plant (Jungle), De Wolkenwalvis (Wolken) and De Schaduwtweeling (Afgrond). Rules: boss_shapes_s1.py.
import math

import voxel_kit as kit
from boss_shapes_a1 import VOXEL, membrane, mottle
from boss_shapes_b1 import carve, loft
from story_shapes_a1 import ring_y
from theme_shapes_a import both
from theme_shapes_a2 import disc
from voxel_kit import box, ellipsoid, hang, mirror, tube

globals().update(kit.COLORS)


# --- 6. De Sfinx ---------------------------------------------------------------------------------
def sphinx():
    """A statue that got up: the body of a lion in worn sandstone blocks, stone wings, a broken nose."""
    patch = mottle(SX_STONE_DARK, SX_STONE, SX_STONE_LIGHT, 3.4)
    stone = lambda i, j, k: SX_CRACK if k % 9 == 0 or (j + (k // 9) * 5) % 13 == 0 else patch(i, j, k)
    gold = lambda i, j, k: SX_GOLD_DARK if (i * 5 + j * 3 + k * 7) % 19 == 0 else SX_GOLD
    stripes = lambda i, j, k: SX_GOLD if (k + abs(i + .5) * .6) % 4 < 1.6 else SX_BLUE
    parts = {}

    def leg(x, y, top, heavy):
        vox = {}
        tube(vox, [(x, y, top, 7 + heavy), (x + 1, y + (3 if heavy else 0), top * .55, 5.4 + heavy * .6), (x + 1, y, 7, 4.4)], stone)
        loft(vox, [(0, x + 1, y - 4, 6.4, 8), (4, x + 1, y - 3, 5.6, 7)], patch, 3)
        for di in (-4, 0, 4):
            box(vox, round(x + di), round(x + di) + 1, round(y) - 14, round(y) - 11, 0, 1, SX_CRACK)
        loft(vox, [(8, x + 1, y, 5.6, 5.6), (10, x + 1, y, 5.6, 5.6)], gold)  # anklet
        return vox
    both(parts, "FrontLeg", leg(10, -9, 26, 0), (10, -9, 26))
    both(parts, "BackLeg", leg(10, 24, 25, 1.6), (10, 24, 25))

    body = {}
    tube(body, [(0, -8, 32, 13), (0, 8, 31, 11.4), (0, 24, 29, 12)], stone)
    ellipsoid(body, (0, -11, 36), (14, 9, 12), stone)
    for p in [p for p in body if -4 < p[1] < 13 and p[2] > 36]:  # saddle cloth with hieroglyphs
        edge = p[1] in (-3, 12) or p[2] in (37, 38)
        body[p] = SX_GOLD if edge else (SX_RED if (p[1] * 3 + p[0] * 2 + p[2]) % 7 == 0 else SX_TURQUOISE if (p[1] + p[2]) % 5 == 0 else SX_BLUE)
    front = kit.front_of(body)
    for (i, k), j in front.items():  # wide collar
        r = math.hypot(i + .5, k - 52)
        if 13 < r < 23 and j < -12:
            for d in range(2):
                if (i, j + d, k) in body:
                    body[(i, j + d, k)] = (SX_GOLD, SX_TURQUOISE, SX_GOLD, SX_BLUE, SX_RED)[int(r - 13) // 2]
    core, vent = {}, {}
    ellipsoid(core, (0, -20, 33), (5.4, 3.4, 5.8), lambda i, j, k: SX_CORE_GLOW)
    ring_y(body, (0, 33), 4.6, 8, -21, -17, gold)
    for s in (-1, 1):  # scarab wings round the stone
        for n in range(3):
            tube(body, [(6 * s, -20, 32 + n * 2, 1.4), (13 * s, -18, 33 + n * 4, 1)], lambda i, j, k, n=n: (SX_BLUE, SX_TURQUOISE, SX_GOLD)[n])
        ring_y(body, (13 * s, 41), 0, 5, -16, -12, gold)
    ring_y(vent, (13, 41), 0, 3.4, -18, -14, SX_CORE_GLOW)
    for (i, j, k) in ((-9, 30, 38), (6, 18, 41), (9, 30, 36)):  # pieces have broken off
        for p in [p for p in body if math.dist(p, (i, j, k)) < 3]:
            del body[p]
    carve(body, core, vent, mirror(vent))
    parts["Body"] = (body, (0, 0, 30))
    parts["Core"] = (core, (0, 0, 30))
    parts["LeftVent"] = (vent, (0, 0, 30))
    parts["RightVent"] = (mirror(vent), (0, 0, 30))

    head = {}
    tube(head, [(0, -11, 44, 6), (0, -12, 50, 6)], patch)
    ellipsoid(head, (0, -13, 56), (7.4, 7.4, 9), patch)
    loft(head, [(40, 0, -7, 11, 4), (50, 0, -6, 13, 6), (57, 0, -7, 11, 8), (64, 0, -8, 8, 8), (67, 0, -8, 5, 5)], stripes, 2.6, lambda i, j, k, d: j > -12 or k > 61)  # headdress
    for s in (-1, 1):  # flaps over the shoulders
        box(head, min(7 * s, 10 * s), max(7 * s, 10 * s), -15, -10, 38, 54, stripes)
        box(head, min(7 * s, 10 * s), max(7 * s, 10 * s), -16, -10, 36, 37, gold)
    box(head, -8, 7, -20, -12, 61, 63, gold)  # band with a cobra
    tube(head, [(0, -20, 62, 1.6), (0, -23, 65, 1.6), (0, -21, 69, 2.2), (0, -23, 72, 1.6)], lambda i, j, k: SX_TURQUOISE if k % 3 == 0 else SX_GOLD)
    for s in (-1, 1):
        box(head, 2 if s > 0 else -6, 5 if s > 0 else -3, -21, -18, 59, 59, SX_PAINT)  # brows and painted eyes
        box(head, 2 if s > 0 else -7, 6 if s > 0 else -3, -20, -18, 55, 55, SX_PAINT)
    box(head, -1, 0, -21, -20, 53, 57, patch)
    box(head, -1, 0, -21, -21, 51, 53, SX_CRACK)  # the broken nose
    box(head, -3, 2, -21, -19, 49, 50, SX_RED)
    box(head, -2, 1, -21, -18, 40, 46, lambda i, j, k: SX_GOLD if k % 3 == 0 else SX_BLUE)  # beard
    eyes = {}
    box(eyes, -6, -3, -21, -18, 56, 58, SX_EYE_GLOW)
    box(eyes, 2, 5, -21, -18, 56, 58, SX_EYE_GLOW)
    carve(head, eyes)
    parts["Head"] = (head, (0, -10, 45))
    parts["Eyes"] = (eyes, (0, -10, 45))

    wing = {}  # rows of stone feathers, raised
    tube(wing, [(11, 0, 41, 4), (19, 3, 50, 3.6), (23, 6, 62, 3), (21, 9, 71, 2)], stone)
    arm = [(12, 1, 42), (17, 3, 48), (21, 5, 56), (23, 6, 63), (21, 9, 71)]
    for n in range(17):
        t = n / 16 * (len(arm) - 1)
        a, b = arm[min(int(t), 3)], arm[min(int(t), 3) + 1]
        base = [a[m] + (b[m] - a[m]) * (t - min(int(t), 3)) for m in range(3)]
        long = 12 + n * .9
        tip = (base[0] + 4 + n * .12, base[1] + long, base[2] - 7 + n * .9)
        color = SX_GOLD if n % 4 == 0 else (SX_TURQUOISE if n % 4 == 2 else None)
        tube(wing, [(*base, 2), (*[(base[m] * .4 + tip[m] * .6) for m in range(3)], 1.9), (*tip, 1.2)], lambda i, j, k, c=color, b=base: c if c is not None and j > b[1] + 9 else patch(i, j, k))
    both(parts, "Wing", wing, (11, 1, 41))
    tail = {}
    tube(tail, [(0, 34, 32, 3), (3, 42, 30, 2.6), (7, 47, 38, 2.4), (5, 48, 48, 2.2), (0, 46, 54, 2)], stone)
    ellipsoid(tail, (-1, 45, 57), (3.6, 3.6, 5), gold)
    parts["Tail"] = (tail, (0, 33, 32))
    return parts


# --- 7. De Spiegelgeest --------------------------------------------------------------------------
def mirror_ghost():
    """The lady of a haunted house: she lives in a gold mirror, with a mask of glass and shards around her."""
    robe = lambda i, j, k: MG_ROBE_DARK if round(math.atan2(j + .5, i + .5) * 30 / math.tau + math.sin(k * .15)) % 4 == 0 else (MG_ROBE_LIGHT if round(math.atan2(j + .5, i + .5) * 30 / math.tau) % 4 == 2 and k % 7 else MG_ROBE)
    gold = lambda i, j, k: MG_GOLD_DARK if (i * 5 + j * 3 + k * 7) % 11 == 0 else (MG_GOLD_LIGHT if (i + k) % 7 == 0 else MG_GOLD)
    glass = lambda i, j, k: MG_MIRROR_LIGHT if (i - k) % 17 in (0, 1, 4) else (MG_MIRROR_DARK if (i - k) % 17 > 11 else MG_MIRROR)
    parts = {}
    skirt = {}  # hangs in tatters and does not touch the ground everywhere
    for a in range(200):
        x = a * math.tau / 200
        low = round(5 + 4 * math.sin(a * .31) + 3 * math.sin(a * .77))
        for k in range(max(low, 0), 32):
            r = 9 + (31 - k) * .42 + 1.4 * math.sin(a * .377)
            for d in range(3):
                p = (math.floor(math.cos(x) * (r - d)), math.floor(2 + math.sin(x) * (r - d) * .86), k)
                skirt[p] = MG_ROBE_DARK if a % 17 < 4 else (MG_ROBE_LIGHT if a % 17 in (9, 10) else MG_ROBE)
    for n in range(9):  # wisps of light under it
        x = n * math.tau / 9
        tube(skirt, [(math.cos(x) * 9, 2 + math.sin(x) * 8, 12, 1.8), (math.cos(x + .3) * 11, 2 + math.sin(x + .3) * 9, 5, 1.3), (math.cos(x + .6) * 10, 2 + math.sin(x + .6) * 9, 1, .8)], lambda i, j, k: MG_CORE_GLOW)
    parts["Skirt"] = (skirt, (0, 2, 30))

    torso = {}
    loft(torso, [(28, 0, 3, 10, 8), (36, 0, 3, 9, 7), (46, 0, 3, 13, 8), (51, 0, 3, 9, 6), (54, 0, 2, 5, 5)], robe)
    for i in range(-12, 12):  # the mirror she is trapped in
        for k in range(24, 51):
            d = math.hypot((i + .5) / 9.6, (k + .5 - 37.5) / 12.4)
            if d < 1:
                box(torso, i, i, -8, -7, k, k, glass)
            elif d < 1.24:
                box(torso, i, i, -10, -5, k, k, gold)
    for a in range(16):  # curls round the frame
        x = a * math.tau / 16
        ellipsoid(torso, (math.cos(x) * 12, -8, 37.5 + math.sin(x) * 15), (1.9, 1.9, 1.9), gold)
    for s in (-1, 1):
        ellipsoid(torso, (4 * s, -9, 54), (3.4, 1.8, 2.2), gold)
        ellipsoid(torso, (9 * s, -9, 51), (2.6, 1.8, 2.6), lambda i, j, k: MG_ROSE)
    core, vent = {}, {}
    ellipsoid(core, (0, -9, 38), (4.2, 2, 5), lambda i, j, k: MG_CORE_GLOW)
    for a, long in ((.3, 8), (1.4, 10), (2.3, 7), (3.5, 8), (4.5, 9), (5.6, 8)):  # the glass has burst
        tube(torso, [(math.cos(a) * 3, -8, 38 + math.sin(a) * 4, .8), (math.cos(a + .2) * long * .6, -8, 38 + math.sin(a + .2) * long * .7, .7), (math.cos(a) * long, -8, 38 + math.sin(a) * long, .6)], lambda i, j, k: MG_CORE_GLOW)
    ellipsoid(vent, (17, -6, 50), (3.4, 2, 4), lambda i, j, k: MG_CORE_GLOW)
    for s in (-1, 1):  # hand mirrors on her shoulders
        for a in range(14):
            x = a * math.tau / 14
            ellipsoid(torso, (17 * s + math.cos(x) * 4.6, -5, 50 + math.sin(x) * 5.4), (1.5, 1.8, 1.5), gold)
        tube(torso, [(17 * s, -4, 45, 1.4), (15 * s, -1, 38, 1.2)], gold)
        tube(torso, [(10 * s, 2, 47, 4), (16 * s, 0, 48, 3.6)], robe)
    carve(torso, core, vent, mirror(vent))
    parts["Torso"] = (torso, (0, 2, 30))
    parts["Core"] = (core, (0, 2, 30))
    parts["LeftVent"] = (vent, (0, 2, 30))
    parts["RightVent"] = (mirror(vent), (0, 2, 30))

    head = {}
    ellipsoid(head, (0, 0, 62), (7, 6.6, 8), lambda i, j, k: MG_HAIR)
    for i in range(-9, 9):  # long straight hair
        n = 20 + round(5 * math.sin(i * 1.7))
        for d in range(n):
            j = round(3 - abs(i) * .5 + d * .1)
            if abs(i) > 4 or d < 1:
                head[(i, j - 3, 64 - d)] = MG_HAIR
            head[(i, j + 2, 64 - d)] = head[(i, j + 3, 64 - d)] = MG_HAIR
    for i in range(-6, 6):  # a mask of mirror glass, one corner gone
        for k in range(54, 69):
            if math.hypot((i + .5) / 6, (k + .5 - 61.5) / 7.6) < 1 and not (i > 1 and k < 58):
                box(head, i, i, -8, -6, k, k, glass)
    for i in range(1, 5):  # underneath: nothing but teeth
        box(head, i, i, -6, -5, 55, 57, MG_HAIR if i % 2 else MG_MIRROR_LIGHT)
    for s in (-1, 1):
        tube(head, [(5 * s, -4, 68, 1.4), (10 * s, -2, 72, 1.3), (9 * s, -2, 78, 1)], gold)  # a comb like a crown
    tube(head, [(-5, -5, 68, 1.4), (0, -6, 70, 1.6), (5, -5, 68, 1.4)], gold)
    kit.crystal(head, (0, -5, 70), (0, -4, 81), 2, glass)
    for s in (-1, 1):
        kit.crystal(head, (4 * s, -5, 70), (5 * s, -4, 77), 1.6, glass)
    eyes = {}
    box(eyes, -5, -2, -9, -8, 61, 63, MG_EYE_GLOW)
    box(eyes, 1, 4, -9, -8, 61, 63, MG_EYE_GLOW)
    hang(eyes, -4, -9, 60, 5, MG_EYE_GLOW)  # tears of light
    hang(eyes, 3, -9, 60, 2, MG_EYE_GLOW)
    carve(head, eyes)
    parts["Head"] = (head, (0, 0, 54))
    parts["Eyes"] = (eyes, (0, 0, 54))

    arm = {}
    tube(arm, [(17, 0, 47, 4), (24, -3, 38, 4.4), (27, -10, 32, 5.6)], robe)  # wide sleeve
    for a in range(9):
        x = a * math.tau / 9
        hang(arm, round(27 + math.cos(x) * 4.4), round(-10 + math.sin(x) * 4), 28, 4 + a * 5 % 6, MG_ROBE_DARK if a % 2 else MG_ROBE)
    tube(arm, [(27, -11, 31, 2.4), (28, -17, 29, 2)], lambda i, j, k: MG_MIRROR_DARK)
    for di, dk in ((-5, 1), (-2, 4), (2, 4), (5, 1)):  # fingers of glass
        kit.crystal(arm, (28 + di * .4, -18, 29 + dk * .3), (28 + di, -28, 27 + dk), 1.5, glass)
    both(parts, "Arm", arm, (17, 0, 46))

    shards = {}  # turn round her
    for n in range(10):
        x = n * math.tau / 10
        c = (math.cos(x) * 32, 2 + math.sin(x) * 30, 32 + 9 * math.sin(n * 2.4))
        h = 5 + n % 3 * 2
        for u in range(-3, 4):
            for w in range(-h, h + 1):
                if abs(u) / 3.2 + abs(w) / h < 1:
                    shards[(round(c[0] - math.sin(x) * u), round(c[1] + math.cos(x) * u), round(c[2] + w))] = glass(u, 0, w)
    parts["Shards"] = (shards, (0, 2, 32))
    return parts


# --- 8. De Vleesetende Plant ---------------------------------------------------------------------
def carnivore_plant():
    """A flytrap that eats explorers: it walks on its roots and has more mouths than one."""
    stem = lambda i, j, k: CP_STEM_LIGHT if round(math.atan2(j, i + .5) * 5) % 5 == 0 else (CP_STEM_DARK if (i * 3 + j * 5 + k * 2) % 11 == 0 else CP_STEM)
    leaf = lambda i, j, k: CP_STEM_DARK if (i + j + k) % 6 == 0 else CP_STEM
    root = lambda i, j, k: CP_ROOT_DARK if (i * 2 + j + k * 3) % 7 < 2 else CP_ROOT
    flesh = lambda i, j, k: CP_MOUTH_DARK if math.sin(i * .9) + math.sin(j * .8 + k * .5) > 1.1 else CP_MOUTH
    tooth = lambda i, j, k: CP_TOOTH
    parts = {}
    leg = {}
    for (x, y), bend in (((21, -13), 6), ((25, 3), 5), ((18, 18), 6)):  # three roots on each side
        tube(leg, [(6, y * .3, 17, 4.6), (x * .7, y * .8, 14 + bend * .5, 3.8), (x, y, 6, 3), (x + 4, y * 1.15, 1.6, 1.8), (x + 9, y * 1.3, 1, 1)], root)
        tube(leg, [(x, y, 5, 2), (x + 1, y * 1.5, 1.4, 1)], root)
    both(parts, "Leg", leg, (6, 0, 17))

    torso = {}
    ellipsoid(torso, (0, 2, 23), (14, 12.6, 12), stem)  # bulb
    tube(torso, [(0, 4, 32, 7), (2, 8, 41, 6), (0, 6, 49, 5.6)], stem)
    for n in range(9):  # thorns
        a = n * 2.4
        k = 33 + n * 1.8
        kit.crystal(torso, (math.cos(a) * 5, 7 + math.sin(a) * 5, k), (math.cos(a) * 11, 7 + math.sin(a) * 11, k + 2), 1.4, lambda i, j, k: CP_LIP)
    core, vent = {}, {}
    ellipsoid(core, (0, -10, 24), (5.8, 3.6, 6.4), lambda i, j, k: CP_CORE_GLOW)
    for s in (-1, 1):  # the bulb has split open round it
        for n in range(9):
            t = n / 8 * math.pi
            ellipsoid(torso, (s * (1 + math.sin(t) * 6.4), -10, 24 + math.cos(t) * 9), (2, 2.6, 2), lambda i, j, k: CP_LIP)
    ellipsoid(vent, (16, -6, 34), (3, 3, 3), lambda i, j, k: CP_CORE_GLOW)
    for s in (-1, 1):  # flowers at its sides
        tube(torso, [(8 * s, 0, 29, 2.4), (13 * s, -3, 32, 2), (16 * s, -4, 34, 2)], stem)
        for a in range(7):
            x = a * math.tau / 7
            ellipsoid(torso, (16 * s + math.cos(x) * 5.4, -5, 34 + math.sin(x) * 5.4), (3, 1.4, 3), lambda i, j, k: CP_PETAL_DARK if (i + k) % 4 == 0 else CP_PETAL)
    for a, long in ((.5, 24), (1.2, 22), (1.95, 22), (2.65, 24)):  # big leaves behind
        d = (math.cos(a), math.sin(a))
        for n in range(long):
            t = n / long
            w = math.sin(math.pi * min(1, t * .9 + .12)) * 6
            z = 26 + math.sin(t * 2.6) * 11
            for u in range(-math.ceil(w), math.ceil(w) + 1):
                p = (round(d[0] * (8 + n) - d[1] * u), round(4 + d[1] * (8 + n) + d[0] * u), round(z + abs(u) * .5))
                torso[p] = torso[(p[0], p[1], p[2] - 1)] = CP_STEM_LIGHT if u == 0 else leaf(*p)
    carve(torso, core, vent, mirror(vent))
    parts["Torso"] = (torso, (0, 2, 16))
    parts["Core"] = (core, (0, 2, 16))
    parts["LeftVent"] = (vent, (0, 2, 16))
    parts["RightVent"] = (mirror(vent), (0, 2, 16))

    def lobe(vox, c, r, up, teeth, size):
        """Half of a trap: a thick shell with flesh inside and long teeth along the rim."""
        ellipsoid(vox, c, r, lambda i, j, k: stem(i, j, k), lambda i, j, k: (k >= c[2]) if up else (k < c[2]))
        inner = [q - 2.2 for q in r]
        for p in [p for p in vox if (abs(p[2] + .5 - c[2]) < r[2])]:
            d = sum(((p[n] + .5 - c[n]) / inner[n]) ** 2 for n in range(3))
            if d < 1 and ((p[2] >= c[2]) if up else (p[2] < c[2])):
                if d < .62:
                    del vox[p]
                else:
                    vox[p] = flesh(*p)
        rim = round(c[2]) if up else round(c[2]) - 1
        for p in [p for p in vox if p[2] == rim and vox[p] not in (CP_MOUTH, CP_MOUTH_DARK)]:
            vox[p] = CP_LIP
        for n in range(teeth):
            a = math.pi + math.pi * (n + .5) / teeth
            b = (c[0] + math.cos(a) * (r[0] - .6), c[1] + math.sin(a) * (r[1] - .6), c[2])
            z = size * (1 if up is False else -1)
            tube(vox, [(*b, size * .16), (b[0] + math.cos(a) * size * .25, b[1] + math.sin(a) * size * .3, b[2] + z * .6, size * .13), (b[0], b[1] - size * .05, b[2] + z, size * .08)], tooth)

    head = {}
    lobe(head, (0, -9, 57), (15, 17, 12), True, 9, 9)
    tube(head, [(0, 6, 48, 5.6), (0, 6, 56, 6)], stem)
    for a in range(-3, 4):  # a crest of leaves
        kit.crystal(head, (a * 3, 2, 65 - abs(a)), (a * 6, 12, 76 - abs(a) * 3), 2.4, leaf)
    for s in (-1, 1):  # spots
        for (i, j, k) in ((9 * s, -2, 66), (5 * s, -13, 67), (12 * s, -8, 62)):
            for p in [p for p in head if math.dist(p, (i, j, k)) < 2.6]:
                head[p] = CP_PETAL_DARK
    eyes = {}
    for s in (-1, 1):
        ellipsoid(eyes, (6.4 * s, -20, 64), (2.4, 2.4, 2.4), lambda i, j, k: CP_EYE_GLOW)
        ellipsoid(eyes, (10.6 * s, -16, 63), (1.6, 1.6, 1.6), lambda i, j, k: CP_EYE_GLOW)
    carve(head, eyes)
    parts["Head"] = (head, (0, 5, 52))
    parts["Eyes"] = (eyes, (0, 5, 52))
    jaw = {}
    lobe(jaw, (0, -9, 49), (13.6, 15.6, 8), False, 8, 8)
    tube(jaw, [(0, 0, 47, 3), (1, -12, 48, 3.4), (2, -22, 47, 2.6), (4, -28, 41, 2), (3, -29, 35, 1.4)], flesh)  # tongue
    tube(jaw, [(-7, -14, 47, 1.2), (-9, -21, 54, 1.2)], lambda i, j, k: CP_BONE)  # what is left of an explorer
    ellipsoid(jaw, (-9.4, -21.6, 55), (2.2, 1.8, 1.6), lambda i, j, k: CP_BONE)
    disc(jaw, 5, 48, 48, lambda i, j, k: CP_HAT, (7, -14))
    disc(jaw, 3, 49, 51, lambda i, j, k: CP_HAT, (7, -14))
    carve(jaw, head)
    parts["Jaw"] = (jaw, (0, 4, 50))

    arm = {}
    tube(arm, [(9, 5, 38, 3), (18, 2, 47, 2.8), (27, -3, 46, 2.6), (30, -8, 37, 2.6)], stem)
    for c, k in (((17, 5, 49), 0), ((25, 0, 48), 1)):
        kit.crystal(arm, c, (c[0] + 3, c[1] + 5, c[2] + 6), 1.8, leaf)
    lobe(arm, (30, -15, 35), (6, 8, 5), True, 6, 4)
    low = {}
    lobe(low, (30, -15, 31), (5.4, 7.4, 4), False, 5, 4)
    arm.update({p: c for p, c in low.items() if p not in arm})
    tube(arm, [(30, -8, 37, 2.6), (30, -9, 32, 2.6)], stem)
    both(parts, "Arm", arm, (9, 5, 38))
    return parts


# --- 9. De Wolkenwalvis --------------------------------------------------------------------------
def cloud_whale():
    """A whale that swims through the sky, with a ruined temple and its own rain cloud."""
    skin = mottle(CW_SKIN_DARK, CW_SKIN, CW_SKIN_LIGHT, 3.6)
    cloud = lambda i, j, k: CW_CLOUD_DARK if (i * 3 + j * 5 + k * 2) % 13 == 0 else CW_CLOUD
    marble = lambda i, j, k: CW_MARBLE_DARK if (i * 5 + j * 3 + k * 7) % 11 == 0 else CW_MARBLE
    groove = lambda i, j, k: CW_BELLY_DARK if (i + 40) % 4 == 0 else CW_BELLY
    parts = {}

    def puff(vox, c, r, n):
        for m in range(n):
            a = m * 2.4
            d = r * .75 * math.sqrt(m / n)
            ellipsoid(vox, (c[0] + math.cos(a) * d * 1.3, c[1] + math.sin(a) * d, c[2] + (1 - m / n) * r * .3), (r * .55, r * .5, r * .42), cloud)

    body = {}
    tube(body, [(0, -8, 36, 15), (0, 8, 36, 16), (0, 22, 37, 13), (0, 34, 39, 9)], skin)
    for p in [p for p in body if p[2] < 30 - max(0, (p[1] - 10) * -.02)]:
        body[p] = groove(*p)
    for x, y, r, n in ((-13, 6, 11, 7), (13, 12, 11, 7), (0, 26, 10, 6), (12, -6, 8, 5), (-11, -8, 8, 5)):  # rides on clouds
        puff(body, (x, y, 20), r, n)
    for x, y in ((-7, 2), (7, 2), (-7, 12), (7, 12), (-7, 22)):  # the temple on its back
        top = 66 if (x, y) != (7, 12) else 58
        disc(body, 2.8, 48, 51, marble, (x, y))
        disc(body, 2, 51, top, lambda i, j, k: CW_MARBLE_DARK if i % 2 else CW_MARBLE, (x, y))
        if top == 66:
            box(body, x - 3, x + 2, y - 3, y + 2, 66, 67, marble)
    box(body, -10, 9, -2, 5, 68, 70, marble)
    for n in range(6):  # pediment
        box(body, -10 + n * 2, 9 - n * 2, -2, 4, 71 + n, 71 + n, marble)
    ring_y(body, (0, 73), 0, 2, -3, -3, lambda i, j, k: CW_GOLD)
    box(body, -10, -5, 5, 24, 68, 69, marble)
    loft(body, [(49, 0, 12, 11, 15), (52, 0, 12, 10, 14)], lambda i, j, k: CW_GRASS if k > 50 else CW_MARBLE_DARK, 3)
    parts["Body"] = (body, (0, 8, 34))
    rain = {}  # falls out of the cloud all the time
    for n in range(26):
        a = n * 2.4
        r = 3 + math.sqrt(n) * 3.6
        x, y = round(math.cos(a) * r), round(8 + math.sin(a) * r * 1.1)
        k = (n * 7) % 14 + 1
        hang(rain, x, y, k + 3, 4, CW_RAIN_GLOW if n % 3 else CW_SKIN_LIGHT)
    hang(rain, 0, 8, 3, 4, CW_SKIN_LIGHT)  # down to the ground: the whale itself floats
    parts["Rain"] = (rain, (0, 8, 14))

    head = {}
    tube(head, [(0, -8, 38, 14.6), (0, -20, 38, 13), (0, -28, 37, 9.6)], skin)
    for p in [p for p in head if p[2] < 32]:
        del head[p]
    for p in [p for p in head if p[2] in (32, 33) and p[1] < -12]:  # baleen
        head[p] = CW_BELLY if (p[0] + p[1]) % 2 else CW_BELLY_DARK
    for (i, j, k) in ((5, -26, 46), (-7, -23, 48), (1, -30, 45), (9, -18, 48), (-3, -14, 52)):  # barnacles
        ellipsoid(head, (i, j, k), (2.2, 2.2, 1.8), lambda i, j, k: CW_BARNACLE)
    core, vent = {}, {}
    ellipsoid(core, (0, -36, 40), (5, 3.4, 4.8), lambda i, j, k: CW_CORE_GLOW)
    for a in range(12):
        x = a * math.tau / 12
        ellipsoid(head, (math.cos(x) * 6, -35, 40 + math.sin(x) * 5.8), (1.9, 2.4, 1.9), lambda i, j, k: CW_GOLD)
    ellipsoid(vent, (12, -26, 44), (3, 3.4, 3), lambda i, j, k: CW_CORE_GLOW)
    for s in (-1, 1):
        for a in range(10):
            x = a * math.tau / 10
            ellipsoid(head, (12 * s + math.cos(x) * 4, -24, 44 + math.sin(x) * 4), (1.5, 2, 1.5), lambda i, j, k: CW_GOLD)
        ellipsoid(head, (12.6 * s, -18, 37), (2, 4, 3.4), lambda i, j, k: CW_SKIN_DARK)
    eyes = {}
    for s in (-1, 1):
        ellipsoid(eyes, (13.6 * s, -20, 37), (1.6, 2.6, 2), lambda i, j, k: CW_EYE_GLOW)
    carve(head, core, vent, mirror(vent), eyes, body)
    parts["Head"] = (head, (0, -4, 36))
    parts["Core"] = (core, (0, -4, 36))
    parts["LeftVent"] = (vent, (0, -4, 36))
    parts["RightVent"] = (mirror(vent), (0, -4, 36))
    parts["Eyes"] = (eyes, (0, -4, 36))
    jaw = {}
    tube(jaw, [(0, -6, 31, 12), (0, -20, 28, 11), (0, -29, 27, 7.6)], groove)
    for p in [p for p in jaw if p[2] > 30]:
        del jaw[p]
    carve(jaw, body, head)
    parts["Jaw"] = (jaw, (0, -4, 30))
    fin = {}
    tube(fin, [(13, -2, 32, 4.4), (22, 2, 28, 4), (32, 8, 27, 3), (40, 15, 30, 1.6)], skin)
    membrane(fin, (14, 4, 31), (39, 16, 30), (24, 16, 27), skin, thick=2)
    membrane(fin, (14, 4, 30), (39, 16, 29), (24, 16, 26), groove, thick=2)
    for n in range(4):
        ellipsoid(fin, (20 + n * 6, 0 + n * 4, 30), (1.6, 1.6, 1.6), lambda i, j, k: CW_BARNACLE)
    both(parts, "Fin", fin, (13, 0, 33))
    tail = {}
    tube(tail, [(0, 32, 39, 8.6), (0, 44, 43, 5.6), (0, 54, 49, 3.4)], skin)
    for s in (-1, 1):
        tube(tail, [(0, 54, 49, 3), (11 * s, 59, 53, 2.6), (20 * s, 66, 55, 1.4)], skin)
        for z in (0, 1):
            membrane(tail, (0, 54, 50 + z), (20 * s, 66, 55 + z), (2 * s, 64, 52 + z), skin)
    carve(tail, body)
    parts["Tail"] = (tail, (0, 33, 39))
    return parts


# --- 10. De Schaduwtweeling ----------------------------------------------------------------------
def shadow_twins():
    """Two shadows in one cloak that are tearing loose from each other: one laughs, the other one cries."""
    parts = {}
    robe = {}
    for a in range(220):
        x = a * math.tau / 220
        low = round(4 + 4 * math.sin(a * .29) + 3 * math.sin(a * .83))
        for k in range(max(low, 0), 28):
            r = 11 + (27 - k) * .3 + 1.2 * math.sin(a * .4)
            for d in range(3):
                p = (math.floor(math.cos(x) * (r - d) * 1.25), math.floor(math.sin(x) * (r - d) * .8), k)
                robe[p] = ST_CLOTH_DARK if a % 16 < 5 else (ST_CLOTH_LIGHT if a % 16 == 10 else ST_CLOTH)
    for a in range(12):  # smoke instead of feet
        x = a * math.tau / 12
        tube(robe, [(math.cos(x) * 14, math.sin(x) * 9, 9, 2.6), (math.cos(x + .25) * 18, math.sin(x + .25) * 12, 3, 2.2), (math.cos(x + .4) * 22, math.sin(x + .4) * 14, 1.6, 1.4)], lambda i, j, k: ST_CLOTH_DARK if k % 3 else ST_CLOTH)
    parts["Robe"] = (robe, (0, 0, 27))

    def cloth_of(light):
        d, m, l = (ST_PALE_DARK, ST_PALE, ST_PALE_LIGHT) if light else (ST_CLOTH_DARK, ST_CLOTH, ST_CLOTH_LIGHT)
        return lambda i, j, k: d if (i * 2 + round(math.sin(k * .3) * 2)) % 7 < 2 else (l if (i * 2 + k // 5) % 11 == 0 else m)
    torso = {}
    for s in (1, -1):
        cloth = cloth_of(s > 0)
        tube(torso, [(5 * s, 0, 24, 9), (8 * s, 0, 34, 7.4), (12 * s, 0, 44, 8), (13 * s, 0, 50, 5.4)], cloth)
        ellipsoid(torso, (19 * s, 0, 47), (6, 6, 5), cloth)
        loft(torso, [(46, 13 * s, 0, 11, 7.4), (49, 13 * s, 0, 8, 6.4)], lambda i, j, k: ST_GOLD if k == 46 else ST_CLOTH_DARK, 2)
        for n in range(3):  # spikes on the outer shoulder
            kit.crystal(torso, ((19 + n * 2) * s, 3, 49), ((24 + n * 5) * s, 7, 62 - n * 5), 2, lambda i, j, k: ST_SILVER_DARK if (i + k) % 4 == 0 else ST_SILVER)
    core, vent = {}, {}
    ellipsoid(core, (0, -9, 32), (4.8, 3.4, 6.4), lambda i, j, k: ST_CORE_GLOW)
    for n in range(7):  # threads of light between the two, above the tear
        z = 38 + n * 1.8
        w = 2.4 + n * 1.1
        tube(torso, [(-w - 2, -3, z, .9), (0, -4 - n % 2, z - 1.6, .7), (w + 2, -3, z, .9)], lambda i, j, k: ST_CORE_GLOW)
    for n in range(16):  # torn edges round the heart
        a = n * math.tau / 16
        kit.crystal(torso, (math.cos(a) * 5.6, -7, 32 + math.sin(a) * 7), (math.cos(a) * 8.6, -10, 32 + math.sin(a) * 10.4), 1.5, lambda i, j, k: ST_PALE if i >= 0 else ST_CLOTH_LIGHT)
    ellipsoid(vent, (20, -6, 47), (3.2, 2.6, 3.2), lambda i, j, k: ST_CORE_GLOW)
    for s in (-1, 1):
        ring_y(torso, (20 * s, 47), 3, 4.8, -7, -4, lambda i, j, k: ST_GOLD)
    # The inner arms pull at each other
    for s in (-1, 1):
        cloth = cloth_of(s > 0)
        tube(torso, [(8 * s, -2, 46, 3.4), (4 * s, -10, 48, 2.8), (-1.5 * s, -12, 53 + s * 2, 2.4)], cloth)
        ellipsoid(torso, (-2 * s, -12, 55 + s * 2), (2.4, 2, 2.4), lambda i, j, k: ST_SILVER)
    carve(torso, core, vent, mirror(vent))
    parts["Torso"] = (torso, (0, 0, 24))
    parts["Core"] = (core, (0, 0, 24))
    parts["LeftVent"] = (vent, (0, 0, 24))
    parts["RightVent"] = (mirror(vent), (0, 0, 24))

    eyes_of = {}
    for s, name in ((-1, "Head"), (1, "SecondHead")):
        head = {}
        x = 14 * s
        cloth = cloth_of(s > 0)
        ellipsoid(head, (x, 1, 58), (7.6, 7.6, 8.6), cloth)  # hood with a point that falls to the outside
        tube(head, [(x, 3, 63, 5), (x + 4 * s, 7, 69, 3.4), (x + 10 * s, 11, 70, 2), (x + 13 * s, 12, 65, 1.2)], cloth)
        face, back = (ST_MASK, ST_MASK_DARK) if s < 0 else (ST_MASK_DARK, ST_MASK)
        eyes = {}
        for i in range(-6, 6):
            for k in range(50, 65):
                if math.hypot((i + .5) / 5.6, (k + .5 - 57.5) / 7.2) < 1:
                    curve = (i + .5) ** 2 / 9
                    mouth = 52.6 + curve if s < 0 else 55 - curve  # laughs / cries
                    c = back if abs(k + .5 - mouth) < 1 and abs(i + .5) < 4.6 else face
                    box(head, x + i, x + i, -8, -6, k, k, c)
        for e in (-1, 1):
            for n in range(3):
                i = x + (1 + n if e > 0 else -2 - n)
                slant = n // 2 if s < 0 else (2 - n) // 2
                box(eyes, i, i, -9, -7, 58 + slant, 60 + slant, ST_EYE_GLOW)
            if s > 0:
                hang(eyes, x + (2 if e > 0 else -3), -9, 57, 5, ST_EYE_GLOW)  # tears
        for a in range(14):
            t = a * math.tau / 14
            ellipsoid(head, (x + math.cos(t) * 6.4, -6, 57.5 + math.sin(t) * 8), (1.2, 1.4, 1.2), lambda i, j, k: ST_GOLD)
        carve(head, eyes)
        eyes_of[name] = eyes
        if name == "SecondHead":
            head.update(eyes)  # becomes SecondHeadGlow
        parts[name] = (head, (x, 1, 51))
    parts["Eyes"] = (eyes_of["Head"], (-14, 1, 51))

    for s, name in ((1, "LeftArm"), (-1, "RightArm")):  # a hooked blade each
        arm = {}
        cloth = cloth_of(s > 0)
        tube(arm, [(22 * s, 0, 45, 4.4), (28 * s, -3, 35, 4.2), (30 * s, -9, 27, 5)], cloth)
        for n in range(7):
            hang(arm, (27 + n) * s, -7 - n % 3, 24, 3 + n * 3 % 5, ST_CLOTH_DARK if n % 2 else (ST_PALE_DARK if s > 0 else ST_CLOTH))
        ellipsoid(arm, (30 * s, -13, 26), (2.8, 3, 2.8), lambda i, j, k: ST_SILVER_DARK)
        tube(arm, [(30 * s, -14, 12, 1.4), (30 * s, -14, 44, 1.4)], lambda i, j, k: ST_GOLD if k % 9 < 2 else ST_CLOTH_DARK)
        for n in range(60):  # hooks outwards and to the front, so that faces and weak points stay free
            t = n / 59
            a = math.pi * (.98 - t * 1.05)
            w = 4 * math.sin(math.pi * min(1, t * .8 + .2)) + .6
            for u in range(round(w * 2)):
                r = 12 - u / 2
                out = r * math.cos(a) + 11
                c = ST_BLADE_GLOW if u < 2 else (ST_SILVER if u < 5 else ST_SILVER_DARK)
                x, y = round((30 + out * .75) * s), round(-14 - out * .66)
                for d in range(2):
                    arm[(x, y - d, round(42 + r * math.sin(a)))] = c
        parts[name] = (arm, (22 * s, 0, 45))
    return parts


ROLES = [("Sphinx", sphinx, VOXEL), ("MirrorGhost", mirror_ghost, VOXEL), ("CarnivorePlant", carnivore_plant, VOXEL),
         ("CloudWhale", cloud_whale, VOXEL), ("ShadowTwins", shadow_twins, VOXEL)]
