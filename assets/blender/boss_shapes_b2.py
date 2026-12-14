# The bosses of Defense locations 9-10: Stormfeniks and Schaduwkoning. Same rules as boss_shapes_a1.py:
# voxels of 0.6 studs, glowing weak points Core, LeftVent and RightVent, and Eyes (the beam starts there).
import math

import voxel_kit as kit
from boss_shapes_a1 import VOXEL, mottle
from boss_shapes_b1 import carve, loft
from story_shapes_a1 import ring_y
from theme_shapes_a import both
from voxel_kit import box, ellipsoid, mirror, tube

globals().update(kit.COLORS)


def feather(vox, root, tip, width, fn, thick=2, rib=None):
    """A flat feather in the plane of x and z: widest in the middle, with a pointed tip. fn(t, side) -> colour."""
    length = math.dist(root, tip)
    dx, dz = (tip[0] - root[0]) / length, (tip[2] - root[2]) / length
    steps = math.ceil(length * 1.6)
    for s in range(steps + 1):
        t = s / steps
        w = width * (min(1, .55 + t * 1.2) if t < .75 else max(.15, (1 - t) / .25))
        for n in range(-math.ceil(w * 1.6), math.ceil(w * 1.6) + 1):
            u = n / 1.6
            if abs(u) > w:
                continue
            i = root[0] + (tip[0] - root[0]) * t - dz * u
            k = root[2] + (tip[2] - root[2]) * t + dx * u
            j = root[1] + (tip[1] - root[1]) * t
            c = rib if rib is not None and abs(u) < .5 and t < .85 else fn(t, u / w)
            for d in range(thick):
                vox[(math.floor(i), math.floor(j) + d, math.floor(k))] = c


def bolt(vox, points, r, c):
    """A jagged flash of lightning."""
    tube(vox, [(*p, r) for p in points], lambda i, j, k: c)


# --- 9. De Stormfeniks ---------------------------------------------------------------------------
def storm_phoenix():
    """A thunderbird as high as a house: its feathers go from night blue to yellow, with lightning as its crest."""
    plume = lambda i, j, k: (PLUME_NAVY, PLUME_BLUE, PLUME_BLUE, PLUME_SKY)[(k + (i // 3 + j // 3) % 2 * 2) // 2 % 4]  # rows of small feathers
    puff = lambda i, j, k: THUNDERHEAD_LIGHT if math.sin(i * .5 + k * .4) + math.sin(j * .5) > .5 else THUNDERHEAD_MID
    gold = lambda i, j, k: TALON_DARK if (i + j * 3 + k) % 6 == 0 else TALON_GOLD
    parts = {}
    body = {}
    tube(body, [(0, 20, 28, 6), (0, 12, 30, 9), (0, 3, 34, 11.5), (0, -3, 39, 10.5)], plume)
    for i, j, k, r in ((-9, -6, 46, 4.5), (9, -6, 46, 4.5), (0, 8, 47, 5), (-7, 5, 47, 5), (7, 5, 47, 5), (-11, 0, 46, 4), (11, 0, 46, 4), (-5, -11, 47, 3.6), (5, -11, 47, 3.6)):
        ellipsoid(body, (i, j, k), (r, r, r * .8), puff)  # a collar of thunder clouds
    for n, (i, k) in enumerate(((-6, 30), (0, 28), (6, 30), (-3, 33), (3, 33))):  # yellow breast feathers
        j = min((p[1] for p in body if p[0] == i and p[2] == k), default=-8)
        for z in range(5):
            w = 2 - z // 2
            box(body, i - w, i + w - 1 if w else i, j - 1, j, k - z + 2, k - z + 2, PLUME_YELLOW if z > 2 else PLUME_SKY)
    core, vent = {}, {}
    ellipsoid(core, (0, -14, 39), (4.6, 3.4, 5.4), lambda i, j, k: PHOENIX_GLOW)
    for a in range(10):
        x = a * math.tau / 10
        tube(body, [(math.cos(x) * 5.4, -12, 39 + math.sin(x) * 6.2, 1.6), (math.cos(x) * 8, -11, 39 + math.sin(x) * 9, .9)], lambda i, j, k: PLUME_YELLOW)
    ellipsoid(vent, (12, -8, 37), (3.2, 3.2, 4), lambda i, j, k: PHOENIX_GLOW)
    for s in (-1, 1):
        ring_y(body, (12 * s, 37), 3.4, 5, -9, -4, lambda i, j, k: PLUME_NAVY)
    carve(body, core, vent, mirror(vent))
    parts["Body"] = (body, (0, 4, 32))
    parts["Core"] = (core, (0, 4, 32))
    parts["LeftVent"] = (vent, (0, 4, 32))
    parts["RightVent"] = (mirror(vent), (0, 4, 32))
    head = {}
    tube(head, [(0, -3, 46, 6.5), (0, -7, 54, 5), (0, -10, 60, 5.4)], plume)
    ellipsoid(head, (0, -11, 62), (6.2, 7.4, 6), plume)
    for s in (-1, 1):  # yellow mask and brows
        for n in range(8):
            ellipsoid(head, (s * (4.6 + n * .22), -15 + n * 1.4, 64 + n * .5), (1.5, 1.5, 1.2), lambda i, j, k: PLUME_YELLOW)
    tube(head, [(0, -17, 62, 3.8), (0, -22, 61, 3), (0, -26, 58, 2), (0, -27, 54, 1)], gold)  # hooked beak
    tube(head, [(0, -17, 58, 2.6), (0, -22, 56.5, 1.6)], lambda i, j, k: TALON_DARK)
    for side, out, h, back in ((0, 0, 19, 6), (-1, 6, 14, 10), (1, 6, 14, 10), (-1, 11, 7, 12), (1, 11, 7, 12)):  # crest of lightning
        z = side or 1
        bolt(head, [(side * 2, -10, 66), (side * out * .5 + z * 3, -10 + back * .4, 66 + h * .42), (side * out * .5 - z * 1.5, -10 + back * .45, 66 + h * .46),
                    (side * out * .9 + z * 2, -10 + back * .8, 66 + h * .78), (side * out * .9 - z, -10 + back * .85, 66 + h * .8), (side * out * 1.2 + z, -10 + back * 1.2, 66 + h * 1.15)], .95, STORM_GLOW)
    eyes = {}
    for s in (-1, 1):
        box(eyes, 5 if s > 0 else -7, 6 if s > 0 else -6, -17, -14, 61, 63, EYE)
    carve(head, eyes)
    parts["Head"] = (head, (0, -4, 47))
    parts["Eyes"] = (eyes, (0, -4, 47))

    def primary(t, u):
        if t > .82:
            return PLUME_YELLOW
        return PLUME_NAVY if abs(u) > .78 else (PLUME_BLUE if t < .5 else PLUME_SKY)

    def covert(t, u):
        return PLUME_SKY if t > .75 else (PLUME_NAVY if abs(u) > .7 else PLUME_BLUE)
    wing = {}
    shoulder, elbow, wrist = (10, 2, 42), (24, 6, 49), (34, 5, 62)
    tips = [(38, 80), (46, 78), (53, 73), (57, 65), (58, 56), (54, 47), (48, 39), (41, 33), (33, 28), (25, 25)]
    for n, (x, z) in enumerate(tips):  # long feathers, from the tip of the wing to the body
        t = n / (len(tips) - 1)
        if t < .5:
            root = [wrist[a] + (elbow[a] - wrist[a]) * t * .7 for a in range(3)]
        else:
            root = [elbow[a] + (shoulder[a] - elbow[a]) * (t - .5) * 1.1 + (wrist[a] - elbow[a]) * .65 * max(0, .75 - t) * 2 for a in range(3)]
        feather(wing, tuple(root), (x, 9 + n * .5, z), 3.1, primary, 2, STORM_GLOW if n % 3 == 1 else None)
    for n in range(9):  # short ones in front
        t = n / 8
        a, b = (wrist, elbow) if t < .5 else (elbow, shoulder)
        f = t * 2 if t < .5 else t * 2 - 1
        root = [a[m] + (b[m] - a[m]) * f for m in range(3)]
        out = (1 - t) * 12 + 2
        feather(wing, (root[0], 3, root[2] + 1), (root[0] + out, 5, root[2] - 5 - t * 9), 2.6, covert, 2)
    tube(wing, [(*shoulder, 4.4), (*elbow, 3.6), (*wrist, 3), (36, 5, 67, 1.6)], plume)
    both(parts, "Wing", wing, shoulder)
    leg = {}
    ellipsoid(leg, (7, 3, 25), (5.4, 6.4, 8), plume)
    tube(leg, [(7, 3, 18, 3), (8, 7, 12, 2.4), (8, 4, 3, 2.2)], gold)
    for dx, dy in ((-4, -9), (0, -11), (4, -9), (0, 8)):  # talons
        tube(leg, [(8, 4, 2.5, 2), (8 + dx * .6, 4 + dy * .6, 2.4, 1.7), (8 + dx, 4 + dy, 1.6, 1.3)], gold)
        tube(leg, [(8 + dx, 4 + dy, 2, 1.2), (8 + dx * 1.2, 4 + dy * 1.3, .6, .8)], lambda i, j, k: PLUME_NAVY)
    both(parts, "Leg", leg, (7, 3, 27))
    tail = {}
    for n in range(-3, 4):  # long tail feathers with a flash at the end
        x, z = n * 9, 46 - abs(n) * 7
        feather(tail, (n * 1.2, 22, 28), (x, 50 - abs(n) * 2, z), 2.8, primary, 2, STORM_GLOW if n % 2 == 0 else None)
        ellipsoid(tail, (x, 50 - abs(n) * 2, z), (3.4, 1.6, 3.4), lambda i, j, k: PLUME_YELLOW)
        ellipsoid(tail, (x, 49 - abs(n) * 2, z), (1.7, 2, 1.7), lambda i, j, k: PLUME_NAVY)
    parts["Tail"] = (tail, (0, 20, 28))
    return parts


# --- 10. De Schaduwkoning ------------------------------------------------------------------------
def shadow_king():
    """The first keeper's shadow: a king of black iron with an open rib cage, a starry cape and a scythe."""
    iron = mottle(NIGHT_DARK, NIGHT_MID, NIGHT_LIGHT, 3.2)
    trim = lambda i, j, k: OLD_GOLD_DARK if (i * 3 + j * 5 + k * 7) % 7 == 0 else OLD_GOLD
    bone = lambda i, j, k: PALE_BONE_DARK if (i * 5 + j * 3 + k * 7) % 11 == 0 else PALE_BONE
    void = lambda i, j, k: VOID_CLOTH_DARK if math.sin(i * .5) > .2 else VOID_CLOTH
    parts = {}
    leg = {}
    tube(leg, [(7, 1, 30, 4.6), (9, -2, 18, 3.6)], iron)
    loft(leg, [(14, 9, -3, 4.8, 5), (19, 9, -3, 4.6, 5), (24, 9, -3, 2, 3)], iron)  # knee with a spike
    tube(leg, [(9, -6, 20, 2), (9, -9, 24, 1.4), (9, -10, 28, .8)], trim)
    tube(leg, [(9, -1, 14, 3.4), (9, 1, 5, 3.8)], iron)
    loft(leg, [(0, 9, -3, 4.4, 8), (4, 9, -1, 4, 6)], iron, 2.6)
    tube(leg, [(9, -10, 2, 2.4), (9, -15, 2, 1.6), (9, -18, 4, .9)], trim)  # pointed shoe
    for k in (5, 13):
        for p in [p for p in leg if p[2] == k]:
            leg[p] = trim(*p)
    both(parts, "Leg", leg, (7, 1, 30))
    torso = {}
    loft(torso, [(27, 0, 1, 9, 6.5), (32, 0, 1, 10, 7), (34, 0, 1, 7, 5.5)], iron, 2.6)  # hips
    for n in range(-3, 4):  # plates of the skirt
        x = n * 3.4
        for k in range(16 + abs(n), 31):
            w = 1.7 - max(0, 20 - k) * .25
            if w > .4:
                box(torso, round(x - w), round(x + w) - 1, -8 + abs(n) // 2, -7 + abs(n) // 2, k, k, trim if k < 19 + abs(n) else iron)
    ellipsoid(torso, (0, -7, 31), (2.4, 2, 2.4), trim)
    tube(torso, [(0, 4, 33, 2.6), (0, 5, 42, 2.4), (0, 4, 52, 2.6)], bone)  # spine
    for n, k in enumerate((36, 40, 44, 48)):  # ribs, open in the middle
        w = 8.5 + n * 1.1
        for s in (-1, 1):
            tube(torso, [(0, 5, k + 1, 1.4), (w * .75 * s, 4, k + 2, 1.4), (w * s, -2, k, 1.4), (w * .85 * s, -8, k - 2, 1.3), ((6.6 - n * .2) * s, -11, k - 3, 1)], bone)
    loft(torso, [(50, 0, 0, 12, 8), (54, 0, 0, 13, 8), (57, 0, 0, 6, 5)], iron, 2.6)  # gorget
    for p in [p for p in torso if p[2] == 50]:
        torso[p] = trim(*p)
    for a in range(12):  # smoke of shadow in the chest
        x = a * 2.4
        ellipsoid(torso, (math.cos(x) * 4, 1 + math.sin(x) * 2, 35 + a * 1.2), (2, 1.8, 1.8), void)
    core = {}
    ellipsoid(core, (0, -6, 42), (4.4, 4.4, 5.6), lambda i, j, k: KING_GLOW)  # the heart
    tube(core, [(-2, -6, 46, 2), (-4, -6, 49, 1)], lambda i, j, k: KING_GLOW)
    tube(core, [(2, -6, 46, 2), (4, -6, 48, 1)], lambda i, j, k: KING_GLOW)
    vent = {}
    ellipsoid(vent, (17, -9, 53), (3.6, 2.6, 3), lambda i, j, k: KING_GLOW)
    for s in (-1, 1):  # shoulder plates: skulls of sea monsters that bite on a red light
        ellipsoid(torso, (17 * s, 0, 55), (8, 8.5, 5.5), iron)
        ellipsoid(torso, (17 * s, -5, 57), (6, 5.5, 3.6), bone)
        for n in range(-2, 3):
            box(torso, round(17 * s + n * 2.2) - (s < 0), round(17 * s + n * 2.2) - (s < 0), -11, -10, 54 + (abs(n) < 2), 56, bone)
            box(torso, round(17 * s + n * 2.2) - (s < 0), round(17 * s + n * 2.2) - (s < 0), -10, -9, 49, 50 + (n % 2), bone)
        box(torso, round(17 * s - 5), round(17 * s + 4), -9, -6, 49, 49, bone)
        for n, (dx, h) in enumerate(((-3, 10), (2, 13), (6, 9))):
            tube(torso, [((17 + dx) * s, 2, 58, 2), ((18 + dx * 1.4) * s, 4, 58 + h * .6, 1.5), ((17 + dx * 1.5) * s, 3, 58 + h, .8)], iron)
    carve(torso, core, vent, mirror(vent))
    parts["Torso"] = (torso, (0, 2, 31))
    parts["Core"] = (core, (0, 2, 31))
    parts["LeftVent"] = (vent, (0, 2, 31))
    parts["RightVent"] = (mirror(vent), (0, 2, 31))
    cape = {}
    for k in range(1, 56):
        t = (55 - k) / 54
        w = 14 + t * 8
        for i in range(-math.ceil(w), math.ceil(w)):
            edge = abs(i + .5) / w
            ragged = 4 + 5 * math.sin(i * .9) + 4 * math.sin(i * .37 + 1)
            if edge > 1 or k < ragged:
                continue
            j = round(8 + t * 8 + math.sin(i * .55) * 1.6 * (.3 + t) - edge ** 2 * 5)
            star = (i * 31 + k * 17 + (i * k) % 13) % 97 == 0
            c = STAR_GLOW if star else (OLD_GOLD if edge > .93 and k % 3 else (VOID_CLOTH_LIGHT if math.sin(i * .55) > .5 else void(i, j, k)))
            for d in range(2):
                cape[(i, j + d, k)] = c if d or not star else STAR_GLOW
    parts["Cape"] = (cape, (0, 7, 54))
    head = {}
    ellipsoid(head, (0, 0, 64), (7, 7, 7.5), void)  # a hood with nothing inside
    ellipsoid(head, (0, -3.5, 63.5), (5.2, 5, 6), lambda i, j, k: NIGHT_DARK)
    for s in (-1, 1):  # a torn mask of bone below the eyes
        for n in range(4):
            box(head, (n if s > 0 else -n - 1), (n if s > 0 else -n - 1), -9, -8, 57 + n, 61 - (n == 0), bone)
    for k in range(52, 57):
        box(head, -2 + (k < 54), 1 - (k < 54), -9, -7, k, k, bone)
    loft(head, [(68, 0, 0, 8.4, 8.4), (71, 0, 0, 8.4, 8.4)], trim, 2, lambda i, j, k, d: d > .5)  # crown
    for a in range(9):
        x = a * math.tau / 9 - math.pi / 2
        h = (17, 10, 13, 9, 12, 12, 9, 13, 10)[a]
        c, s = math.cos(x), math.sin(x)
        tube(head, [(c * 7.6, s * 7.6, 71, 1.7), (c * 9.6, s * 9.6, 71 + h * .55, 1.4), (c * 8, s * 8, 71 + h, .8)], iron if a % 2 else trim)
        if a % 2 == 0:
            ellipsoid(head, (c * 8.6, s * 8.6, 70), (1.6, 1.6, 1.6), lambda i, j, k: STAR_GLOW)
    eyes = {}
    for s in (-1, 1):
        for n in range(4):
            i = 1 + n if s > 0 else -2 - n
            box(eyes, i, i, -10, -9, 63 + n // 2, 64 + n // 2, KING_GLOW)
    carve(head, eyes)
    parts["Head"] = (head, (0, 1, 57))
    parts["Eyes"] = (eyes, (0, 1, 57))
    left = {}  # a claw that is far too long
    tube(left, [(19, 0, 52, 4), (25, -1, 42, 3.4), (26, -6, 32, 3.4)], iron)
    loft(left, [(30, 26, -6, 4.6, 4.6), (36, 26, -4, 4.8, 4.8)], trim)
    ellipsoid(left, (26, -9, 27), (4.6, 4, 4), iron)
    for n, (dx, dy) in enumerate(((-5, -3), (-2, -7), (2, -7), (5, -4), (-4, 3))):
        tube(left, [(26 + dx * .6, -9 + dy * .5, 25, 1.7), (26 + dx * 1.3, -9 + dy * 1.1, 19, 1.5), (26 + dx * .9, -10 + dy * 1.3, 12 + n % 2, .9)], lambda i, j, k: PALE_BONE if k < 16 else iron(i, j, k))
    parts["LeftArm"] = (left, (18, 0, 53))
    right = {}
    tube(right, [(-19, 0, 52, 4), (-25, -2, 43, 3.4), (-25, -11, 39, 3.4)], iron)
    for p in [p for p in right if -10 < p[1] < -6 and p[2] < 44]:
        right[p] = trim(*p)
    ellipsoid(right, (-25, -13, 39), (4, 3.8, 4), iron)
    tube(right, [(-25, -14, 2, 1.6), (-26, -14, 30, 1.6), (-25, -14, 55, 1.6), (-26, -14, 77, 1.6)], lambda i, j, k: OLD_GOLD if k % 12 < 2 else BLACKWOOD)
    ellipsoid(right, (-26, -14, 76), (3, 3, 3), bone)
    for n in range(61):  # the blade: a crescent with a burning edge
        t = n / 60
        a = math.pi * (.5 - t * .78)
        cx, cz = -26, 56
        x, z = cx + math.cos(a) * 27 * (1 if t < .5 else 1), cz + math.sin(a) * 21
        w = 7 * math.sin(math.pi * min(1, .28 + t * .72)) + .6
        for m in range(math.ceil(w * 1.5)):
            r = 1 - m / 1.5 / 24
            i, k = round(cx + (x - cx) * r), round(cz + (z - cz) * r)
            for d in range(2):
                right[(i if i < 60 else i, -15 + d, k)] = SCYTHE_GLOW if m >= math.ceil(w * 1.5) - 2 else (BLADE_LIGHT if m < 2 else BLADE_DARK)
    right = {(-52 - p[0] if c in (SCYTHE_GLOW, BLADE_LIGHT, BLADE_DARK) else p[0], p[1], p[2]): c for p, c in right.items()}  # the blade points outwards
    parts["RightArm"] = (right, (-18, 0, 53))
    return parts


ROLES = [("StormPhoenix", storm_phoenix, VOXEL), ("ShadowKing", shadow_king, VOXEL)]
