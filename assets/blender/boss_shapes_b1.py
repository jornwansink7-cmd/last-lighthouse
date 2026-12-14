# The bosses of Defense locations 6-8: Zandfarao, Spookwachter and Tempelgolem. Same rules as
# boss_shapes_a1.py: voxels of 0.6 studs, glowing weak points Core, LeftVent and RightVent, and Eyes.
import math

import voxel_kit as kit
from boss_shapes_a1 import VOXEL, mottle
from story_shapes_a1 import ring_y
from theme_shapes_a import both
from voxel_kit import box, ellipsoid, hang, mirror, tube

globals().update(kit.COLORS)


def loft(vox, rows, fn, power=2.0, keep=None):
    """A body of horizontal slices: rows = [(k, centre i, centre j, radius i, radius j)], in between
    it is interpolated. power 2 = round, higher = more like a box."""
    for a, b in zip(rows, rows[1:]):
        for k in range(a[0], b[0] + 1):
            t = (k - a[0]) / max(1, b[0] - a[0])
            _, ci, cj, ri, rj = (a[n] + (b[n] - a[n]) * t for n in range(5))
            for i in range(math.floor(ci - ri), math.ceil(ci + ri)):
                for j in range(math.floor(cj - rj), math.ceil(cj + rj)):
                    d = abs((i + .5 - ci) / ri) ** power + abs((j + .5 - cj) / rj) ** power
                    if d <= 1 and (keep is None or keep(i, j, k, d)):
                        vox[(i, j, k)] = fn(i, j, k)


def carve(vox, *others):
    """Removes the voxels of other parts, so that nothing lies inside something else."""
    for other in others:
        for p in other:
            vox.pop(p, None)


def on_front(vox, points, fn, depth=1):
    """Recolours the front-most voxel of every column (i, k)."""
    front = kit.front_of(vox)
    for i, k in points:
        if (i, k) in front:
            for d in range(depth):
                if (i, front[(i, k)] + d, k) in vox:
                    vox[(i, front[(i, k)] + d, k)] = fn(i, front[(i, k)], k)


# --- 6. De Zandfarao -----------------------------------------------------------------------------
def sand_pharaoh():
    """Half pharaoh, half sphinx: a wrapped king with a sun disc on the sandstone body of a lion."""
    stone = mottle(DUNE_DARK, DUNE_MID, DUNE_LIGHT, 3.6)
    gold = lambda i, j, k: PHARAOH_GOLD_DARK if (i * 5 + j * 3 + k * 7) % 23 == 0 else PHARAOH_GOLD
    wrap = lambda i, j, k: WRAP_DARK if (k * 2 + i + (j // 3)) % 7 == 0 else (WRAP_LIGHT if (k * 2 + i) // 7 % 3 else WRAP_MID)
    bands = lambda i, j, k: LAPIS if k // 2 % 2 else PHARAOH_GOLD
    parts = {}
    body = {}
    tube(body, [(0, 27, 23, 9.5), (0, 14, 24, 9.5), (0, 0, 25, 10.5), (0, -5, 27, 10)], stone)
    for j in (9, 10, 19, 20):  # golden straps around the lion
        for p in [p for p in body if p[1] == j]:
            body[p] = gold(*p)
    for s in (-1, 1):  # saddle cloth with fringe
        for j in range(8, 22):
            for k in range(17, 30):
                for i in range(10, 5, -1):
                    ii = i if s > 0 else -i - 1
                    if (ii, j, k) in body:
                        body[(ii, j, k)] = PHARAOH_GOLD if j in (8, 21) or k in (17, 18) else (LAPIS if (j + k) % 5 else TURQUOISE)
                        break
    # the pharaoh's torso
    loft(body, [(30, 0, -5, 9, 7), (36, 0, -5, 8, 6), (45, 0, -5, 12.5, 7.5), (51, 0, -5, 13.5, 7), (54, 0, -5, 7, 5.5)], wrap, 2.6)
    loft(body, [(30, 0, -5, 10, 8), (33, 0, -5, 9.4, 7.4)], gold, 2.6)  # belt
    for p in [p for p in body if p[2] >= 43 and p[1] < 6]:  # broad collar in rings
        d = math.hypot(p[0] + .5, (p[2] - 55) * 1.15)
        if 5 < d < 13.5:
            body[p] = (PHARAOH_GOLD, LAPIS, PHARAOH_GOLD, TURQUOISE, LAPIS)[int(d) % 5]
    for k in range(8, 31):  # apron hanging in front of the lion's chest
        w = 4 + (30 - k) // 6
        for i in range(-w, w):
            edge = i in (-w, w - 1) or k < 10
            box(body, i, i, -17, -16, k, k, PHARAOH_GOLD if edge else ((LAPIS, WRAP_LIGHT, TURQUOISE, WRAP_LIGHT)[(k // 2) % 4]))
    core = {}
    ellipsoid(core, (0, -13, 42), (4.2, 3.4, 5), lambda i, j, k: PHARAOH_GLOW)  # scarab of turquoise light
    ring_y(body, (0, 42), 4.6, 6.2, -13, -10, gold)
    for s in (-1, 1):
        for n in range(8):  # its golden wings
            for d in range(4 - n // 3):
                i = round(s * (6 + n))
                box(body, i if s > 0 else i - 1, i if s > 0 else i - 1, -13 + n // 3, -11 + n // 3, 42 + n // 2 - d, 42 + n // 2 - d, TURQUOISE if d % 2 else PHARAOH_GOLD)
        ellipsoid(body, (3 * s, -14, 49), (1.5, 1.5, 1.5), gold)
    vent = {}
    ellipsoid(vent, (10, -13, 25), (3.2, 3, 3.6), lambda i, j, k: PHARAOH_GLOW)
    for s in (-1, 1):
        ring_y(body, (10 * s, 25), 3.4, 5, -14, -9, gold)
    carve(body, core, vent, mirror(vent))
    for i, j, k, n in ((8, 14, 14, 5), (-7, 10, 14, 7), (3, 18, 14, 4), (-5, 24, 14, 6), (6, 4, 14, 5), (-9, 20, 15, 4)):  # sand runs out of its cracks
        hang(body, i, j, k, n, DUNE_LIGHT)
        hang(body, i + 1, j, k, n - 2, DUNE_LIGHT)
    parts["Body"] = (body, (0, 4, 26))
    parts["Core"] = (core, (0, 4, 26))
    parts["LeftVent"] = (vent, (0, 4, 26))
    parts["RightVent"] = (mirror(vent), (0, 4, 26))
    head = {}
    cloth = lambda i, j, k: LAPIS if (k + abs(i) // 3) // 2 % 2 else PHARAOH_GOLD
    loft(head, [(54, 0, -3, 10.5, 5), (58, 0, -3, 12.5, 6), (64, 0, -4, 11, 7.5), (70, 0, -4, 8.5, 7), (72, 0, -4, 5, 4.5)], cloth, 2.6)
    for s in (-1, 1):  # lappets on the chest
        for k in range(44, 58):
            i0 = 6 if s > 0 else -10
            box(head, i0, i0 + 3, -15 + (k - 44) // 4, -12 + (k - 44) // 4, k, k, cloth)
    loft(head, [(55, 0, -10, 5, 4), (58, 0, -10, 6.4, 5.4), (64, 0, -10, 6.8, 5.8), (68, 0, -10, 6, 4.6)], gold, 2.6)  # golden mask
    box(head, -8, 7, -14, -8, 67, 69, PHARAOH_GOLD_DARK)
    for s in (-1, 1):
        i0 = 2 if s > 0 else -6
        box(head, i0, i0 + 3, -16, -15, 64, 64, KOHL)  # brows and make-up around the eyes
        box(head, i0, i0 + 3, -16, -15, 60, 61, KOHL)
        box(head, 6 if s > 0 else -7, 6 if s > 0 else -7, -15, -13, 61, 62, KOHL)
    box(head, -1, 0, -17, -15, 59, 63, PHARAOH_GOLD)  # nose
    box(head, -3, 2, -16, -15, 57, 57, KOHL)  # mouth
    for k in range(48, 56):  # beard
        w = 2 if k > 50 else 1
        box(head, -w, w - 1, -16, -13, k, k, LAPIS if k % 2 else PHARAOH_GOLD)
    tube(head, [(0, -14, 69, 1.5), (0, -17, 72, 1.3), (0, -15, 75, 1.5), (0, -18, 77, 1.2)], lambda i, j, k: TURQUOISE if (j + k) % 3 == 0 else PHARAOH_GOLD)  # cobra
    for a in range(16):  # sun disc behind the head
        x = a * math.tau / 16
        tube(head, [(math.cos(x) * 14, 5, 66 + math.sin(x) * 14, 1.3), (math.cos(x) * (19 if a % 2 else 17), 5, 66 + math.sin(x) * (19 if a % 2 else 17), .8)], gold)
    ring_y(head, (0, 66), 11.4, 14.6, 4, 6, gold)
    ring_y(head, (0, 66), 9.4, 11.4, 4, 5, lambda i, j, k: SUN_GLOW)
    box(head, -2, 1, 2, 5, 66, 80, PHARAOH_GOLD_DARK)
    eyes = {}
    for i0 in (2, -5):
        box(eyes, i0, i0 + 2, -17, -16, 62, 63, PHARAOH_GLOW)
    carve(head, eyes)
    parts["Head"] = (head, (0, -5, 54))
    parts["Eyes"] = (eyes, (0, -5, 54))
    for s, name in ((1, "LeftArm"), (-1, "RightArm")):
        arm = {}
        tube(arm, [(15 * s, -5, 49, 4.6), (20 * s, -6, 40, 3.6), (19 * s, -14, 36, 3.2), (17 * s, -19, 37, 3)], wrap)
        ellipsoid(arm, (15.5 * s, -5, 50), (5.2, 5.4, 4.6), gold)
        for j in range(-17, -11):  # bracelet
            for p in [p for p in arm if p[1] == j and p[2] < 41]:
                arm[p] = bands(p[0], 0, j)
        ellipsoid(arm, (17 * s, -20, 37), (3.4, 3, 3.4), stone)
        if s > 0:  # crook
            tube(arm, [(17, -21, 20, 1.5), (17, -21, 64, 1.5), (18, -21, 69, 1.5), (22, -21, 71, 1.5), (25, -21, 68, 1.5), (25, -21, 64, 1.3)], lambda i, j, k: LAPIS if k // 3 % 2 else PHARAOH_GOLD)
        else:  # flail
            tube(arm, [(-17, -21, 24, 1.5), (-17, -21, 60, 1.5)], lambda i, j, k: LAPIS if k // 3 % 2 else PHARAOH_GOLD)
            tube(arm, [(-17, -21, 60, 1.6), (-20, -21, 64, 1.6), (-31, -21, 62, 1.6)], gold)  # its three strings hang outwards
            for i in (-31, -27, -23):
                for k in range(40, 62):
                    box(arm, i, i + 1, -22, -21, k, k, PHARAOH_GOLD_DARK if k % 4 == 0 else (TURQUOISE if k < 47 else PHARAOH_GOLD))
                ellipsoid(arm, (i + 1, -21, 39), (1.9, 2, 2.6), gold)
        parts[name] = (arm, (15 * s, -5, 49))
    leg = {}
    tube(leg, [(9, -7, 23, 5.6), (10, -7, 12, 4.4), (10, -8, 4, 4.2)], stone)
    loft(leg, [(0, 10, -11, 5, 7.5), (4, 10, -10, 4.6, 6.5)], stone, 2.6)
    for p in [p for p in leg if p[2] in (9, 10, 11)]:
        leg[p] = gold(*p) if p[2] != 10 else LAPIS
    for i in (7, 10, 12):  # claws
        box(leg, i, i, -20, -17, 0, 1, PHARAOH_GOLD)
    both(parts, "FrontLeg", leg, (9, -7, 23))
    leg = {}
    ellipsoid(leg, (10, 25, 19), (5.5, 9, 9), stone)
    tube(leg, [(11, 30, 12, 4), (11, 26, 4, 4)], stone)
    loft(leg, [(0, 11, 22, 4.8, 8), (4, 11, 23, 4.4, 6.5)], stone, 2.6)
    for i in (8, 11, 13):
        box(leg, i, i, 12, 15, 0, 1, PHARAOH_GOLD)
    both(parts, "BackLeg", leg, (10, 25, 21))
    tail = {}
    tube(tail, [(0, 36, 24, 2.4), (2, 43, 20, 2), (5, 48, 26, 1.8), (5, 48, 36, 1.8), (2, 46, 42, 1.8)], stone)
    tube(tail, [(2, 46, 42, 3), (0, 44, 47, 3.4), (-2, 43, 52, 1.4)], lambda i, j, k: LAPIS if (i + k) % 4 == 0 else PHARAOH_GOLD)
    parts["Tail"] = (tail, (0, 35, 24))
    return parts


# --- 7. De Spookwachter --------------------------------------------------------------------------
def ghost_keeper():
    """The keeper who never left: his body is a ruined lighthouse in a torn coat, his head burns in the lamp room."""
    coat = mottle(KEEPER_COAT_DARK, KEEPER_COAT_MID, KEEPER_COAT_LIGHT, 3.4)

    def tower(i, j, k):
        turn = math.atan2(j, i + .5) / math.tau * 20
        if (i * 3 + j * 5 + k * 7) % 29 == 0:
            return PLASTER_DARK
        return RED_PAINT if (k + turn) // 5 % 4 < 2 else PLASTER
    rope = lambda i, j, k: ROPE_DARK if k % 2 else ROPE_LIGHT
    parts = {}
    body = {}
    loft(body, [(12, 0, 0, 11.5, 11.5), (54, 0, 0, 9.5, 9.5)], tower)
    for i0, k0, n in ((-9, 17, 4), (4, 46, 3), (-4, 49, 3), (6, 35, 3)):  # bricks show where plaster is gone
        for di in range(n + 1):
            for dk in range(n):
                on_front(body, [(i0 + di, k0 + dk)], lambda i, j, k: BRICK_DARK if k % 2 and i % 3 == 0 else BRICK)

    def open_coat(i, j, k, d):  # a shell, open in front and ragged at the bottom
        a = math.atan2(i + .5, -(j + .5))
        hem = 10 + 5 * math.sin(a * 5 + 1) + 4 * math.sin(a * 11)
        return d > .68 and k > hem and abs(a) > .88 + .2 * (k < 30) * (30 - k) / 20
    loft(body, [(3, 0, 2, 19, 18), (24, 0, 1, 16, 15), (42, 0, 0, 14, 13), (54, 0, 0, 14, 12)], coat, 2, open_coat)
    for s in (-1, 1):  # brass buttons along the coat
        for k in range(26, 50, 6):
            i = round(s * (11 if k > 36 else 12.4))
            j = min((p[1] for p in body if p[0] == i and p[2] == k), default=-12)
            ellipsoid(body, (i, j, k), (1.5, 1.4, 1.5), lambda i, j, k: BRASS)
    loft(body, [(47, 0, 1, 18.5, 15), (50, 0, 1, 18, 14.5), (55, 0, 0, 12, 11)], coat, 2.2, lambda i, j, k, d: k > 46 + 2 * math.sin(i * .8) and not (abs(i + .5) < 8 and j < 0 and k < 52))  # shoulder cape
    for a in range(20):  # flames of souls under the coat instead of legs
        x = a * math.tau / 20
        r = 7 + a % 3 * 3
        h = 10 + (a * 7) % 8
        tube(body, [(math.cos(x) * r, math.sin(x) * r, h + 4, 2.4), (math.cos(x + .2) * (r + 1), math.sin(x + .2) * (r + 1), h * .5, 1.8), (math.cos(x + .5) * (r - 1), math.sin(x + .5) * (r - 1), (a * 5) % 5, .9)],
             lambda i, j, k: SOUL_LIGHT if k > 10 else (SOUL_MID if k > 5 else SOUL_DARK))
    core, vent = {}, {}
    ring_y(core, (0, 38), 0, 4.6, -12, -10, lambda i, j, k: KEEPER_IRON if i in (-1, 0) and abs(k - 38) > 2 else KEEPER_GLOW)  # round window
    core = {p: c for p, c in core.items() if c == KEEPER_GLOW}
    ring_y(body, (0, 38), 4.6, 6.6, -13, -9, lambda i, j, k: KEEPER_IRON if (i + k) % 5 else BRASS)
    box(vent, 3, 7, -13, -11, 21, 28, lambda i, j, k: KEEPER_GLOW)
    for s in (-1, 1):
        i0 = 2 if s > 0 else -9
        box(body, i0, i0 + 6, -13, -9, 20, 30, KEEPER_IRON)
        box(body, i0 - 1, i0 + 7, -14, -9, 19, 19, PLASTER_DARK)
    for p in [p for p in vent if p[2] == 28 and p[0] in (3, 7)]:
        del vent[p]
    carve(body, core, vent, mirror(vent))
    for i in (-1, 0):
        box(body, i, i, -13, -13, 34, 35, KEEPER_IRON)
    for n in range(30):  # chain over the shoulder
        t = n / 29
        i, k = round(-13 + 24 * t), round(50 - 19 * t)
        j = min((p[1] for p in body if p[0] == i and p[2] == k), default=-11) - 1
        box(body, i, i + 1, j, j, k, k + 1, KEEPER_IRON if n % 2 else STEEL_WORN)
    parts["Body"] = (body, (0, 0, 30))
    parts["Core"] = (core, (0, 0, 30))
    parts["LeftVent"] = (vent, (0, 0, 30))
    parts["RightVent"] = (mirror(vent), (0, 0, 30))
    head = {}
    iron = lambda i, j, k: STEEL_WORN if (i * 3 + j * 5 + k) % 13 == 0 else KEEPER_IRON
    loft(head, [(56, 0, 0, 13.5, 13.5), (58, 0, 0, 13.5, 13.5)], iron)  # gallery
    for a in range(24):
        x = a * math.tau / 24
        i, j = round(math.cos(x) * 12.5 - .5), round(math.sin(x) * 12.5 - .5)
        if a not in (3, 4, 14, 17, 18, 19):  # the railing is broken in places
            box(head, i, i, j, j, 59, 61 + (a % 5 == 0), KEEPER_IRON)
            ring = round(math.cos(x + .13) * 12.5 - .5), round(math.sin(x + .13) * 12.5 - .5)
            head[(i, j, 62)] = head[(*ring, 62)] = STEEL_WORN
    for a in range(8):  # posts of the lamp room, wide open in front
        x = (a + .5) * math.tau / 8
        tube(head, [(math.cos(x) * 9.4, math.sin(x) * 9.4, 59, 1), (math.cos(x) * 9.4, math.sin(x) * 9.4, 73, 1)], iron)
    ellipsoid(head, (0, 2, 66), (6.5, 5.5, 8), lambda i, j, k: SOUL_GLOW)  # fire of souls
    for a in range(7):
        x = a * math.tau / 7
        tube(head, [(math.cos(x) * 5, 2 + math.sin(x) * 4, 66, 1.8), (math.cos(x) * 6.5, 2 + math.sin(x) * 5, 71 + a % 3, .9)], lambda i, j, k: SOUL_GLOW)
    bone = lambda i, j, k: BONE_DARK if (i * 5 + j * 3 + k * 7) % 19 == 0 else SKULL
    ellipsoid(head, (0, -4, 67), (6.4, 5.6, 5.8), bone)  # the skull
    box(head, -4, 3, -9, -3, 59, 63, bone)
    for i in range(-4, 4):
        box(head, i, i, -9, -9, 60, 61, KEEPER_IRON if i % 2 else SKULL)
    box(head, -1, 0, -10, -8, 63, 64, KEEPER_IRON)
    for s in (-1, 1):
        i0 = 1 if s > 0 else -5
        box(head, i0, i0 + 3, -10, -7, 65, 68, KEEPER_IRON)
    tube(head, [(-3, -9, 61, 1), (-7, -14, 60, 1), (-7, -15, 63, 1.4)], lambda i, j, k: BRASS if k > 61 else WOOD_DARK)  # pipe
    loft(head, [(73, 0, 0, 12.5, 12.5), (75, 0, 0, 11.5, 11.5), (80, 1, 0, 6.5, 6.5), (84, 2, 0, 2.5, 2.5)], lambda i, j, k: KEEPER_COAT_DARK if (math.atan2(j, i + .5) * 5) % 2 < .35 else RED_PAINT)  # roof as a hat
    tube(head, [(2, 0, 84, 1.4), (3, 0, 89, 1)], iron)
    box(head, 3, 9, 0, 0, 87, 88, BRASS)  # weather vane
    for a in range(14):  # weed and drips under the gallery
        x = a * math.tau / 14
        hang(head, round(math.cos(x) * 12.5), round(math.sin(x) * 12.5), 55, 3 + a * 5 % 6, WEED if a % 3 else SOUL_MID)
    eyes = {}
    for i0 in (2, -4):
        box(eyes, i0, i0 + 1, -10, -9, 66, 67, KEEPER_GLOW)
    carve(head, eyes)
    parts["Head"] = (head, (0, 0, 56))
    parts["Eyes"] = (eyes, (0, 0, 56))
    soul = lambda i, j, k: SOUL_LIGHT if (i + j + k) % 5 else SOUL_MID
    left = {}  # a ship's lantern as big as a hut
    tube(left, [(16, 0, 50, 5), (24, -3, 46, 4.6), (28, -10, 46, 5)], coat)
    for p in [p for p in left if p[1] < -12]:
        left[p] = BRASS
    tube(left, [(28, -12, 46, 3), (28, -18, 45, 3)], soul)
    ring_y(left, (28, 41), 2.6, 4, -19, -18, lambda i, j, k: BRASS)
    loft(left, [(34, 28, -18, 6, 6), (37, 28, -18, 3, 3)], iron, 4)
    for i in (22, 33):
        for j in (-24, -13):
            box(left, i, i, j, j, 18, 34, KEEPER_IRON)
    box(left, 24, 31, -22, -15, 19, 33, lambda i, j, k: SOUL_GLOW)
    loft(left, [(14, 28, -18, 6.5, 6.5), (18, 28, -18, 6.5, 6.5)], iron, 4)
    box(left, 22, 33, -24, -24, 26, 26, KEEPER_IRON)
    parts["LeftArm"] = (left, (16, 0, 50))
    right = {}  # a boat hook with a chain
    tube(right, [(-16, 0, 50, 5), (-23, -2, 42, 4.6), (-24, -9, 37, 5)], coat)
    for p in [p for p in right if p[1] < -11]:
        right[p] = BRASS
    tube(right, [(-24, -12, 37, 3), (-24, -16, 37, 3.4)], soul)
    tube(right, [(-24, -17, 6, 1.6), (-24, -17, 70, 1.6)], lambda i, j, k: WOOD_DARK if k % 7 == 0 else WOOD_MID)
    for k in (60, 63, 40):
        ellipsoid(right, (-24, -17, k), (2.4, 2.4, 1.4), rope)
    tube(right, [(-24, -17, 68, 2), (-24, -17, 80, 1.2)], lambda i, j, k: STEEL_WORN)
    tube(right, [(-24, -17, 70, 1.8), (-30, -17, 74, 1.8), (-34, -17, 70, 1.6), (-33, -17, 64, 1)], lambda i, j, k: STEEL_WORN)
    hang(right, -34, -17, 63, 7, SOUL_MID)
    parts["RightArm"] = (right, (-16, 0, 50))
    return parts


# --- 8. De Tempelgolem ---------------------------------------------------------------------------
MASK = ["################",
        "#..##......##..#",
        "#####......#####",
        "##...######...##",
        "##...######...##",
        "################",
        "#####.####.#####",
        "####..####..####",
        "################",
        "##............##",
        "##.#.##..##.#.##",
        "##............##",
        "################"]


def temple_golem():
    """A temple that stood up: it walks on its fists like a gorilla, with a stepped pyramid on its back."""
    def stone(i, j, k):
        row = k // 6
        if k % 6 == 0 or (i + row * 4) % 9 == 0 and abs(i) < 60:
            return RUIN_DARK
        return RUIN_LIGHT if (i // 9 * 5 + row * 3 + j // 7) % 4 == 0 else RUIN_MID

    def mossy(i, j, k):
        return MOSS_LIGHT if math.sin(i * .5) + math.sin(j * .45 + k * .2) > .55 else stone(i, j, k)
    vine = lambda i, j, k: VINE_LIGHT if (i + j + k) % 4 == 0 else VINE_DARK
    carving = lambda i, j, k: RUIN_DARK if (i // 2 + k // 2) % 2 else AMBER_STONE
    parts = {}
    body = {}
    loft(body, [(16, 0, 4, 14, 11), (22, 0, 2, 16, 12), (34, 0, -1, 18, 13), (43, 0, -1, 18, 13)], stone, 6)
    half = 16
    for n, k0 in enumerate(range(44, 68, 6)):  # the pyramid
        h = half - n * 3
        box(body, -h, h - 1, 6 - h, 6 + h - 2, k0, k0 + 5, mossy)
        box(body, -h - 1, h, 5 - h, 6 + h - 1, k0 + 5, k0 + 5, lambda i, j, k: MOSS_LIGHT if math.sin(i * .7) + math.sin(j * .6) > 0 else RUIN_LIGHT)
    for k in range(50, 68):  # stairs
        j = 6 - half + (k - 44) // 6 * 3 - 2
        box(body, -3, 2, j + (k % 2), j + 4, k, k, RUIN_LIGHT if k % 2 else RUIN_DARK)
    box(body, -5, 4, 1, 10, 68, 77, stone)  # the shrine on top
    box(body, -7, 6, -1, 12, 78, 79, carving)
    box(body, -5, 4, 1, 10, 80, 81, MOSS_LIGHT)
    box(body, -2, 1, 0, 1, 68, 74, RUIN_DARK)
    box(body, -1, 0, 0, 0, 68, 73, JEWEL_FIRE_GLOW)
    box(body, -8, 7, -15, -13, 18, 20, carving)  # doorway around the core
    for i0 in (-9, 6):
        box(body, i0, i0 + 2, -17, -12, 16, 34, carving)
    box(body, -10, 9, -18, -12, 34, 36, RUIN_LIGHT)
    box(body, -6, 5, -14, -12, 19, 33, RUIN_BLACK)
    core = {}
    for k in range(20, 33):  # a cut jewel
        w = 5 - max(0, abs(k - 26) - 2)
        if w > 0:
            box(core, -w, w - 1, -17, -14, k, k, lambda i, j, k: JEWEL_GLOW)
    vent = {}
    for k in range(37, 46):
        w = 3.5 - max(0, abs(k - 41) - 1.5) * .8
        box(vent, round(14 - w), round(13 + w), -17, -14, k, k, lambda i, j, k: JEWEL_GLOW)
    for s in (-1, 1):
        i0 = 9 if s > 0 else -19
        box(body, i0, i0 + 9, -15, -13, 35, 47, carving)
    carve(body, core, vent, mirror(vent))
    for i, j, k, n in ((-17, -5, 44, 16), (-12, -14, 34, 13), (17, 2, 44, 20), (15, -8, 43, 12), (-18, 6, 43, 18), (11, 18, 49, 22), (-10, 19, 49, 18), (2, 20, 49, 25), (-15, 14, 46, 14), (6, -5, 54, 8)):
        for z in range(n):  # vines with leaves
            p = (i + round(math.sin(z * .6)), j, k - z)
            box(body, p[0], p[0] + 1, p[1] - 1, p[1], p[2], p[2], vine)
            if z % 4 == 2:
                box(body, p[0] - 1, p[0] + 2, p[1] - 1, p[1], p[2], p[2], LEAF_LIGHT)
    for i, j, k in ((-12, 0, 49), (11, 10, 49), (-8, 14, 55), (3, 3, 81)):  # bushes
        ellipsoid(body, (i, j, k + 1), (4, 4, 3), lambda i, j, k: LEAF_LIGHT if (i * 3 + j + k * 5) % 5 == 0 else LEAF_MID)
    tube(body, [(-13, 9, 49, 1.8), (-15, 9, 58, 1.5), (-13, 9, 66, 1.3)], lambda i, j, k: BARK_MID)  # a palm on its shoulder
    for a in range(7):
        x = a * math.tau / 7
        tube(body, [(-13, 9, 67, 1.3), (-13 + math.cos(x) * 5, 9 + math.sin(x) * 5, 69, 1.3), (-13 + math.cos(x) * 9, 9 + math.sin(x) * 9, 65, .8)], lambda i, j, k: LEAF_MID if (i + j) % 3 else LEAF_LIGHT)
    parts["Body"] = (body, (0, 4, 24))
    parts["Core"] = (core, (0, 4, 24))
    parts["LeftVent"] = (vent, (0, 4, 24))
    parts["RightVent"] = (mirror(vent), (0, 4, 24))
    head = {}
    loft(head, [(38, 0, -19, 8, 6), (42, 0, -19, 9, 7), (56, 0, -18, 9, 7), (58, 0, -18, 8, 6)], lambda i, j, k: RUIN_LIGHT if (i * 3 + j * 5 + k * 7) % 11 else RUIN_MID, 5)
    for r, row in enumerate(MASK):
        for c, mark in enumerate(row):
            i, k = c - 8, 54 - r
            if mark == "#":
                box(head, i, i, -28, -25, k, k, AMBER_STONE if r in (0, 5, 12) else RUIN_LIGHT)
            else:
                box(head, i, i, -26, -25, k, k, RUIN_BLACK)
    box(head, -4, 3, -29, -27, 45, 47, RUIN_MID)  # wide nose
    box(head, -3, 2, -29, -29, 50, 52, JADE_INLAY)
    for n in range(-4, 5):  # crown of stone feathers
        h = 10 - abs(n)
        i = n * 3
        box(head, i - 1, i + 1, -22, -20, 56, 58 + h, lambda i, j, k: JADE_INLAY if k % 5 == 0 else (AMBER_STONE if i % 3 == 1 else RUIN_MID))
    for s in (-1, 1):  # ear discs
        i0 = 9 if s > 0 else -11
        box(head, i0, i0 + 1, -22, -16, 44, 51, AMBER_STONE)
        box(head, 10 if s > 0 else -11, 10 if s > 0 else -11, -21, -17, 45, 50, JADE_INLAY)
    for i in (-7, 1, 6):
        hang(head, i, -29, 43, 6 + i % 4, VINE_DARK)
    eyes = {}
    for i0 in (3, -6):
        box(eyes, i0, i0 + 2, -27, -27, 50, 51, JEWEL_GLOW)
    parts["Head"] = (head, (0, -12, 46))
    parts["Eyes"] = (eyes, (0, -12, 46))
    arm = {}
    loft(arm, [(36, 25, -3, 7, 8), (42, 25, -3, 8, 9), (48, 24, -3, 6.5, 7.5)], mossy, 5)
    ellipsoid(arm, (25, -3, 34), (4.5, 5, 5), lambda i, j, k: RUIN_DARK)
    loft(arm, [(26, 25, -5, 6, 6.5), (32, 25, -4, 5.5, 6)], stone, 6)
    loft(arm, [(12, 26, -9, 8.5, 8.5), (25, 25, -7, 7.5, 7.5)], stone, 6)
    loft(arm, [(14, 26, -9, 9.5, 9.5), (16, 26, -9, 9.5, 9.5)], carving, 6)
    loft(arm, [(22, 25, -7, 8.5, 8.5), (24, 25, -7, 8.5, 8.5)], carving, 6)
    loft(arm, [(0, 26, -12, 8, 8), (10, 26, -11, 8, 8)], lambda i, j, k: RUIN_DARK if (i - 18) % 4 == 0 or k == 6 else RUIN_MID, 6)  # fist
    for i in (20, 24, 28, 32):
        box(arm, i - 1, i + 1, -22, -20, 1, 6, RUIN_LIGHT)
    for i, j, k, n in ((31, -8, 44, 14), (20, -11, 38, 9), (28, 5, 40, 16)):
        for z in range(n):
            box(arm, i + round(math.sin(z * .6)), i + round(math.sin(z * .6)) + 1, j, j, k - z, k - z, vine)
    both(parts, "Arm", arm, (21, -3, 43))
    leg = {}
    loft(leg, [(5, 9, 9, 6, 6.5), (20, 9, 8, 7, 7.5)], stone, 6)
    loft(leg, [(12, 9, 8, 7.5, 8), (14, 9, 8, 7.5, 8)], carving, 6)
    loft(leg, [(0, 9, 6, 7.5, 9.5), (5, 9, 6, 7, 9)], mossy, 6)
    for i in (4, 8, 12):
        box(leg, i, i + 2, -6, -4, 0, 2, RUIN_LIGHT)
    both(parts, "Leg", leg, (9, 8, 20))
    return parts


ROLES = [("SandPharaoh", sand_pharaoh, VOXEL), ("GhostKeeper", ghost_keeper, VOXEL), ("TempleGolem", temple_golem, VOXEL)]
