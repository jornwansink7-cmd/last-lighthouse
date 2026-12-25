# The special bosses of level 5 (Config/SpecialBosses), part 1: De Stroomkoning (Neon), De Lavagolem
# (Vulkaan), Het Moederschip (Maan), De Sneeuwreus (Pool) and De Reuzenmurene (Onderwater).
# Voxels of 0.6 studs; the glowing weak points are Core, LeftVent and RightVent; Eyes glow too.
import math

import voxel_kit as kit
from boss_shapes_a1 import VOXEL, membrane, mottle
from boss_shapes_b1 import carve, loft
from story_shapes_a1 import ring_y
from theme_shapes_a import both
from theme_shapes_a2 import disc
from voxel_kit import box, ellipsoid, hang, mirror, tube

globals().update(kit.COLORS)


# --- 1. De Stroomkoning --------------------------------------------------------------------------
def power_king():
    """A king made of a power station: insulators for legs, a transformer as chest, a crown of sparks."""
    plate = lambda i, j, k: PK_PLATE_DARK if k % 9 == 0 or i % 10 == 0 else (PK_PLATE_LIGHT if (i * 5 + j * 3 + k * 7) % 37 == 0 else PK_PLATE)
    copper = lambda i, j, k: PK_COPPER_DARK if k % 2 else PK_COPPER
    hazard = lambda i, j, k: PK_RUBBER if (i + j + k) // 3 % 2 else PK_HAZARD
    gold = lambda i, j, k: PK_GOLD_DARK if (i * 5 + j * 3 + k * 7) % 19 == 0 else PK_GOLD
    cloth = lambda i, j, k: PK_CLOAK_DARK if (i + 40) % 7 < 2 else PK_CLOAK
    parts = {}
    leg = {}
    box(leg, 3, 15, -11, 6, 0, 3, plate)
    box(leg, 3, 15, -11, 6, 4, 5, hazard)
    for k in range(6, 24, 4):  # insulators
        disc(leg, 6, k, k + 1, lambda i, j, k: PK_CERAMIC, (9, -1))
        disc(leg, 4.2, k + 2, k + 3, lambda i, j, k: PK_CERAMIC_DARK, (9, -1))
    for i in (5, 9, 13):
        box(leg, i - 1, i, -13, -12, 0, 2, PK_PLATE_LIGHT)
    both(parts, "Leg", leg, (9, 0, 23))

    torso = {}
    loft(torso, [(22, 0, 0, 12, 8), (30, 0, 0, 14, 9), (43, 0, 0, 16, 10), (48, 0, 0, 13, 8)], plate, 5)
    loft(torso, [(22, 0, 0, 13, 9), (25, 0, 0, 13, 9)], hazard, 5)
    for s in (-1, 1):  # cooling ribs at the sides
        for k in range(28, 42, 3):
            box(torso, min(15 * s, 19 * s), max(15 * s, 19 * s), -5, 5, k, k, PK_PLATE_LIGHT)
    for i in range(-10, 10, 4):  # louvres on the belly
        box(torso, i, i + 1, -10, -9, 27, 29, PK_RUBBER)
    ring_y(torso, (0, 37), 0, 8.6, -12, -9, gold)
    core, vent = {}, {}
    ring_y(core, (0, 37), 0, 5.6, -14, -11, PK_GLOW)
    for a in range(12):  # windings around the heart
        x = a * math.tau / 12
        ellipsoid(torso, (math.cos(x) * 7.4, -12, 37 + math.sin(x) * 7.4), (1.5, 1.6, 1.5), lambda i, j, k: PK_COPPER)
    for s in (-1, 1):  # coils as shoulders, with a spark on top
        for n in range(12):
            disc(torso, (7.4 if n % 2 == 0 else 6) - n * .22, 44 + n, 44 + n, lambda i, j, k: PK_COPPER if k % 2 == 0 else PK_COPPER_DARK, (19 * s, 0))
        disc(torso, 2.6, 56, 59, lambda i, j, k: PK_CERAMIC, (19 * s, 0))
        ellipsoid(torso, (19 * s, 0, 61), (2.6, 2.6, 2.6), lambda i, j, k: PK_SPARK_GLOW)
        ring_y(torso, (19 * s, 49), 3.4, 5, -10, -6, gold)
    ring_y(vent, (19, 49), 0, 3.4, -10, -7, PK_GLOW)
    for i, k in ((-9, 44), (-4, 46), (4, 46), (9, 44)):  # royal chain
        ellipsoid(torso, (i, -10, k), (1.8, 1.4, 1.8), gold)
    for i, n in ((-12, 9), (-10, 6), (11, 8), (13, 5)):  # loose cables
        hang(torso, i, -10, 27, n, PK_RUBBER)
    carve(torso, core, vent, mirror(vent))
    parts["Torso"] = (torso, (0, 0, 24))
    parts["Core"] = (core, (0, 0, 24))
    parts["LeftVent"] = (vent, (0, 0, 24))
    parts["RightVent"] = (mirror(vent), (0, 0, 24))

    cape = {}  # torn, with a fur edge of white cable ties
    for i in range(-17, 17):
        low = 5 + round(3 * math.sin(i * 1.3) + 2 * math.sin(i * .5))
        for k in range(low, 47):
            j = 10 + round((46 - k) * .17 + math.sin(i * .55) * 1.4)
            for d in range(2):
                cape[(i, j + d, k)] = cloth(i, j, k)
            if k > 42 and abs(i) < 16:
                cape[(i, j + 2, k)] = PK_CERAMIC if (i * 3 + k) % 5 else PK_RUBBER
    parts["Cape"] = (cape, (0, 10, 46))

    head = {}
    loft(head, [(48, 0, -2, 5, 5), (51, 0, -2, 6.6, 6.6), (61, 0, -2, 6.6, 6.6)], plate, 4)
    box(head, -5, 4, -10, -8, 50, 57, PK_RUBBER)  # face screen in a gold frame
    for i in range(-6, 6):
        box(head, i, i, -10, -9, 58, 58, gold)
    for i in (-6, 5):
        box(head, i, i, -10, -9, 49, 58, gold)
    for i in range(-5, 5, 2):  # beard of cables
        hang(head, i, -10, 49, 7 - abs(i + 1) // 2, PK_COPPER if i % 4 == 1 else PK_RUBBER)
        hang(head, i, -9, 49, 5, PK_RUBBER)
    eyes = {}
    box(eyes, -4, -2, -11, -10, 54, 55, PK_GLOW)
    box(eyes, 1, 3, -11, -10, 54, 55, PK_GLOW)
    box(eyes, -3, 2, -11, -10, 51, 51, PK_GLOW)
    disc(head, 8, 60, 62, gold, (0, -2))  # crown with sparks on every point
    for a in range(8):
        x = a * math.tau / 8 - math.pi / 2
        px, py = math.cos(x) * 7, -2 + math.sin(x) * 7
        top = 71 if a == 0 else (68 if a % 2 == 0 else 65)
        tube(head, [(px, py, 62, 1.3), (px * 1.12, -2 + (py + 2) * 1.12, top, 1)], gold)
        ellipsoid(head, (px * 1.12, -2 + (py + 2) * 1.12, top + 1.5), (1.7, 1.7, 1.7), lambda i, j, k: PK_SPARK_GLOW)
    carve(head, eyes)
    parts["Head"] = (head, (0, -1, 49))
    parts["Eyes"] = (eyes, (0, -1, 49))

    def arm():
        vox = {}
        for n in range(24):  # ribbed cable with copper bands
            t = n / 23
            c = (19 + 6 * t, -4 * t * t, 43 - 18 * t)
            ellipsoid(vox, c, (4.4 if n % 4 < 2 else 3.6,) * 3, lambda i, j, k, n=n: PK_COPPER if n % 8 < 2 else PK_RUBBER)
        ellipsoid(vox, (25, -5, 23), (6, 6, 5.4), plate)
        for di in (-4, 0, 4):
            tube(vox, [(25 + di, -9, 21, 1.6), (25 + di, -12, 17, 1.3), (25 + di, -9, 14, 1)], lambda i, j, k: PK_PLATE_LIGHT)
        return vox
    parts["LeftArm"] = (arm(), (19, 0, 43))
    right = mirror(arm())
    tube(right, [(-26, -12, 2, 1.4), (-26, -12, 48, 1.4)], lambda i, j, k: PK_GOLD_DARK if k % 8 < 2 else PK_GOLD)  # sceptre: a tesla coil
    for n in range(10):
        disc(right, 4.6 - n * .3 + (n % 2) * .8, 46 + n, 46 + n, copper, (-26, -12))
    ellipsoid(right, (-26, -12, 60), (4.4, 4.4, 4.4), lambda i, j, k: PK_SPARK_GLOW)
    for a in range(6):
        x = a * math.tau / 6
        c, s = math.cos(x), math.sin(x)
        tube(right, [(-26 + c * 5, -12, 60 + s * 5, .8), (-26 + c * 8 - s * 2, -12, 60 + s * 8 + c * 2, .7), (-26 + c * 11, -12, 60 + s * 11, .6)], lambda i, j, k: PK_SPARK_GLOW)
    parts["RightArm"] = (right, (-19, 0, 43))
    return parts


# --- 2. De Lavagolem -----------------------------------------------------------------------------
def lava_golem():
    """Boulders that float on glowing lava, with a small volcano as a hump."""
    rock = mottle(LG_ROCK_DARK, LG_ROCK, LG_ROCK_LIGHT, 2.8)
    lava = lambda i, j, k: LG_LAVA_GLOW

    def boulder(vox, c, r, power=3.2):
        rows = []
        for n in range(-4, 5):
            t = n / 4.4
            w = (1 - abs(t) ** power) ** (1 / power)
            rows.append((round(c[2] + r[2] * n / 4), c[0], c[1], max(1, r[0] * w), max(1, r[1] * w)))
        loft(vox, rows, rock, power)

    parts = {}
    leg = {}
    tube(leg, [(9, 0, 22, 5), (10, -1, 5, 5)], lava)
    boulder(leg, (10, -2, 5), (8, 10, 5))
    boulder(leg, (9, 0, 16), (7, 7, 4.4))
    both(parts, "Leg", leg, (9, 0, 22))

    torso = {}
    ellipsoid(torso, (0, 1, 36), (17, 11, 14), lava)
    for c, r in (((-9, -3, 27), (8, 8, 5)), ((8, -3, 26), (9, 8, 4.4)), ((0, 5, 26), (10, 8, 5)),
                 ((-13, -1, 38), (6.4, 10, 5)), ((13, -1, 37), (6.4, 10, 5.4)), ((-9, -5, 47), (9, 8, 4)), ((10, -5, 47), (8.6, 8, 4)),
                 ((0, 8, 39), (15, 6, 7)), ((0, -8, 27), (4, 4, 3))):
        boulder(torso, c, r)
    core, vent = {}, {}
    ellipsoid(core, (0, -10, 37), (5.6, 4, 5.4), lambda i, j, k: LG_CORE_GLOW)
    for a in range(9):  # broken edge around the heart
        x = a * math.tau / 9
        boulder(torso, (math.cos(x) * 8, -9, 37 + math.sin(x) * 7.4), (2.4, 2.6, 2.4))
    ellipsoid(vent, (12, -11, 47), (3.4, 3, 3), lambda i, j, k: LG_CORE_GLOW)
    loft(torso, [(48, 0, 7, 13, 9), (54, 0, 8, 10, 7.6), (62, 0, 8, 6.6, 5.6)], rock, 2.2)  # the volcano on its back
    disc(torso, 3.8, 60, 63, lava, (0, 8))
    for x, n in ((-5, 9), (-1, 14), (3, 8), (6, 12)):  # lava running down it
        for d in range(n):
            t = d / 14
            for w in range(2):
                torso[(round(x * (1 + t * .8)) + w, round(2.6 - t * 5), 61 - d)] = LG_LAVA_GLOW
                torso[(round(x * (1 + t * .8)) + w, round(13 + t * 3.6), 61 - d)] = LG_LAVA_GLOW
    for c, t in (((-12, 8, 49), (-17, 12, 59)), ((13, 8, 49), (19, 13, 57)), ((9, 13, 45), (12, 21, 51)), ((-8, 13, 44), (-11, 21, 49))):
        kit.crystal(torso, c, t, 3.2, lambda i, j, k: LG_OBSIDIAN_LIGHT if (i + k) % 5 == 0 else LG_OBSIDIAN)
    carve(torso, core, vent, mirror(vent))
    parts["Torso"] = (torso, (0, 0, 24))
    parts["Core"] = (core, (0, 0, 24))
    parts["LeftVent"] = (vent, (0, 0, 24))
    parts["RightVent"] = (mirror(vent), (0, 0, 24))

    head = {}
    ellipsoid(head, (0, -8, 54), (7, 6, 5), lava)
    boulder(head, (0, -8, 57), (8.4, 7, 4))
    boulder(head, (0, -9, 49), (7, 6.4, 2.4))  # jaw
    for i in (-6, -3, 1, 4):  # stone teeth over a mouth of lava
        box(head, i, i + 1, -15, -13, 51, 52, LG_ROCK_LIGHT)
    for s in (-1, 1):
        kit.crystal(head, (6 * s, -7, 58), (13 * s, -11, 67), 2.8, lambda i, j, k: LG_OBSIDIAN_LIGHT if (i + k) % 5 == 0 else LG_OBSIDIAN)
        boulder(head, (4 * s, -14, 58.6), (4, 2, 1.6))  # brows
    eyes = {}
    box(eyes, -6, -3, -16, -14, 54, 56, LG_EYE_GLOW)
    box(eyes, 2, 5, -16, -14, 54, 56, LG_EYE_GLOW)
    carve(head, eyes)
    parts["Head"] = (head, (0, -5, 51))
    parts["Eyes"] = (eyes, (0, -5, 51))

    left = {}
    tube(left, [(20, 0, 46, 5), (25, -2, 30, 4.6), (27, -5, 16, 4.6)], lava)
    boulder(left, (20, 0, 47), (8, 8, 5.4))
    boulder(left, (24, -2, 35), (6.4, 6.4, 4.4))
    boulder(left, (26, -4, 25), (8, 8, 4.4))
    boulder(left, (27, -6, 14), (9, 9, 5.4))
    for di in (-6, 0, 6):  # knuckles
        boulder(left, (27 + di, -13, 11), (2.8, 3, 3.6))
    both(parts, "Arm", left, (20, 0, 45))
    return parts


# --- 3. Het Moederschip --------------------------------------------------------------------------
def mother_ship():
    """A saucer on four long feelers, with the biggest alien of the moon behind the glass."""
    hull = lambda i, j, k: MS_HULL_DARK if round(math.atan2(j + .5, i + .5) * 24 / math.tau) % 3 == 0 and k % 2 == 0 or k in (27, 36) else (MS_HULL_LIGHT if (i * 5 + j * 3 + k) % 31 == 0 else MS_HULL)
    dark = lambda i, j, k: MS_PANEL_LIGHT if (i + j) % 6 == 0 else MS_PANEL
    skin = mottle(MS_SKIN_DARK, MS_SKIN, MS_SKIN_LIGHT, 2.2)
    parts = {}
    body = {}
    loft(body, [(20, 0, 0, 9, 9), (23, 0, 0, 13, 13)], dark)
    loft(body, [(23, 0, 0, 14, 14), (29, 0, 0, 23, 23), (32, 0, 0, 25, 25), (35, 0, 0, 24, 24), (38, 0, 0, 17, 17), (41, 0, 0, 13, 13)], hull)
    disc(body, 6, 18, 20, lambda i, j, k: MS_BEAM_GLOW)
    disc(body, 14, 40, 42, dark)
    core, vent = {}, {}
    ellipsoid(core, (0, -20, 28), (6, 5, 5), lambda i, j, k: MS_CORE_GLOW)
    for a in range(16):  # frame of the big lens
        x = a * math.tau / 16
        ellipsoid(body, (math.cos(x) * 7, -20 - math.sin(x) * 3, 28 + math.sin(x) * 6), (2, 2.4, 2), dark)
    ellipsoid(vent, (18, -16, 29), (4, 4, 3.4), lambda i, j, k: MS_CORE_GLOW)
    for s in (-1, 1):
        ellipsoid(body, (17 * s, -14, 29), (6, 5, 4.6), dark)
        box(body, min(20 * s, 24 * s), max(20 * s, 24 * s), 6, 14, 36, 38, dark)  # engines on top
        tube(body, [(22 * s, 8, 38, 3), (22 * s, 20, 40, 3)], hull)
        ring_y(body, (22 * s, 40), 0, 2, 23, 23, lambda i, j, k: MS_BEAM_GLOW)
        tube(body, [(9 * s, 10, 42, .9), (13 * s, 14, 60, .8)], lambda i, j, k: MS_PANEL_LIGHT)  # aerials
        ellipsoid(body, (13 * s, 14, 61), (1.8, 1.8, 1.8), lambda i, j, k: MS_BEAM_GLOW)
    box(body, -12, -5, 12, 18, 37, 40, MS_PATCH)  # a dent with a plate over it
    for i, j in ((-12, 18), (-5, 18), (-12, 12), (-5, 12)):
        body[(i, j, 41)] = MS_PANEL_LIGHT
    carve(body, core, vent, mirror(vent))
    parts["Body"] = (body, (0, 0, 32))
    parts["Core"] = (core, (0, 0, 32))
    parts["LeftVent"] = (vent, (0, 0, 32))
    parts["RightVent"] = (mirror(vent), (0, 0, 32))
    ring = {}  # turns round and round
    for a in range(240):
        x = a * math.tau / 240
        box(ring, round(math.cos(x) * 28), round(math.cos(x) * 28), round(math.sin(x) * 28), round(math.sin(x) * 28), 32, 33, dark)
    for a in range(12):
        x = a * math.tau / 12
        ellipsoid(ring, (math.cos(x) * 28, math.sin(x) * 28, 33), (2.6, 2.6, 2.2), (lambda i, j, k: MS_LAMP_GLOW) if a % 2 == 0 else dark)
        if a % 2:
            tube(ring, [(math.cos(x) * 28, math.sin(x) * 28, 33, 1.4), (math.cos(x) * 32, math.sin(x) * 32, 33, .8)], hull)
    parts["Ring"] = (ring, (0, 0, 33))
    head = {}  # the pilot, up to its chest in the cockpit
    loft(head, [(42, 0, 0, 5, 4), (46, 0, -1, 4, 3.6)], skin)
    ellipsoid(head, (0, -2, 50), (7, 6.4, 5), skin)
    ellipsoid(head, (0, 0, 56), (10, 8.6, 6.6), lambda i, j, k: MS_BRAIN_DARK if math.sin(i * 1.1 + math.sin(j * .9) * 2) + math.sin(k * 1.3 + i * .3) > .8 else MS_BRAIN)
    box(head, -2, 1, -9, -8, 47, 47, MS_SKIN_DARK)
    eyes = {}
    for s in (-1, 1):
        ellipsoid(eyes, (3.8 * s, -7, 51), (2.8, 2.4, 2.4), lambda i, j, k: MS_EYE_GLOW)
        tube(head, [(5 * s, -3, 43, 1.6), (9 * s, -8, 44, 1.4), (7 * s, -11, 45, 1.2)], skin)  # little arms at the controls
    carve(head, eyes)
    parts["Head"] = (head, (0, 0, 43))
    parts["Eyes"] = (eyes, (0, 0, 43))
    dome = {}  # only the ribs of the cockpit: the glass is gone
    for a in range(3):
        x = a * math.tau / 6  # none in front of its face
        for n in range(33):
            t = math.pi * n / 32
            p = (math.cos(t) * 13.4 * math.cos(x), math.cos(t) * 13.4 * math.sin(x), 42 + math.sin(t) * 24)
            ellipsoid(dome, p, (1.1, 1.1, 1.1), dark)
    ellipsoid(dome, (0, 0, 67), (3, 3, 2), lambda i, j, k: MS_LAMP_GLOW)
    parts["Dome"] = (dome, (0, 0, 42))

    def feeler(x, y, out, fwd):
        vox = {}
        pts = [(x, y, 24), (x + out * 7, y + fwd * 5, 22), (x + out * 9, y + fwd * 8, 12), (x + out * 6, y + fwd * 9, 3)]
        for a, b in zip(pts, pts[1:]):
            for n in range(9):
                t = n / 8
                c = [a[m] + (b[m] - a[m]) * t for m in range(3)]
                ellipsoid(vox, c, ((3 if n % 3 else 3.8) - .02 * (24 - c[2]),) * 3, (lambda i, j, k: MS_PANEL_LIGHT) if n % 3 == 0 else dark)
        for a in range(3):  # claw
            t = a * math.tau / 3 + .4
            tube(vox, [(*pts[3][:2], 3, 2), (pts[3][0] + math.cos(t) * 5, pts[3][1] + math.sin(t) * 5, 3, 1.5), (pts[3][0] + math.cos(t) * 6, pts[3][1] + math.sin(t) * 6, 0.8, 1)], hull)
        return vox
    both(parts, "Arm", feeler(12, -10, 1, -1), (12, -10, 25))
    both(parts, "Leg", feeler(12, 11, 1, 1), (12, 11, 25))
    return parts


# --- 4. De Sneeuwreus ----------------------------------------------------------------------------
def snow_giant():
    """An avalanche that learned to walk: shaggy, with horns of ice and half a forest on its back."""
    def fur(i, j, k):
        n = math.sin(i * .9 + math.sin(k * .35) * 1.2) + math.sin(j * .8 + k * .12)
        return SG_FUR_DARK if n < -1.15 else (SG_FUR if n < .5 else SG_FUR_LIGHT)
    ice = lambda i, j, k: SG_ICE_LIGHT if (i + j * 2 + k) % 6 == 0 else SG_ICE
    skin = mottle(SG_SKIN_DARK, SG_SKIN, SG_SKIN_LIGHT, 2.2)
    snow = lambda i, j, k: SG_SNOW

    def shaggy(vox, low, chance=.5, reach=5):
        """Locks of hair that hang from the lower edge."""
        bottom = {}
        for (i, j, k) in vox:
            bottom[(i, j)] = min(k, bottom.get((i, j), 999))
        for (i, j), k in sorted(bottom.items()):
            if k > low and (i * 7 + j * 5) % 3 == 0 and kit.rng.random() < chance:
                for n in range(1, kit.rng.randint(2, reach)):
                    vox[(i, j, k - n)] = SG_FUR if (i + j) % 2 else SG_FUR_DARK

    parts = {}
    leg = {}
    tube(leg, [(9, 1, 22, 8), (10, 0, 11, 7)], fur)
    shaggy(leg, 5)
    loft(leg, [(0, 10, -4, 8, 11), (4, 10, -3, 7, 9.4)], skin, 3)
    for i in (5, 10, 15):
        box(leg, i - 1, i, -17, -14, 0, 1, SG_CLAW)
    both(parts, "Leg", leg, (9, 1, 22))

    torso = {}
    loft(torso, [(20, 0, 2, 13, 10), (28, 0, 1, 16, 12), (40, 0, 1, 20, 13), (50, 0, 4, 18, 11), (55, 0, 6, 11, 8)], fur, 2.4)
    shaggy(torso, 14, .7, 7)
    ellipsoid(torso, (0, -7, 30), (9, 6, 9), lambda i, j, k: skin(i, j, k) if k % 5 else SG_SKIN_DARK)  # bare belly
    core, vent = {}, {}
    ellipsoid(core, (0, -12, 41), (5.4, 4, 5.4), lambda i, j, k: SG_CORE_GLOW)
    for a in range(10):  # ice frozen round its heart
        x = a * math.tau / 10
        kit.crystal(torso, (math.cos(x) * 6, -11, 41 + math.sin(x) * 6), (math.cos(x) * 11, -13, 41 + math.sin(x) * 10), 1.9, ice)
    ellipsoid(vent, (15, -8, 48), (3.6, 3.6, 3.4), lambda i, j, k: SG_CORE_GLOW)
    for s in (-1, 1):
        for di, dk, dj in ((-4, 6, 0), (5, 5, 1), (0, 9, 3), (7, 0, 0)):
            kit.crystal(torso, (15 * s + di * s * .6, -5 + dj, 49), (15 * s + di * s * 1.6, -5 + dj, 51 + dk), 2.2, ice)
        ellipsoid(torso, (12 * s, 5, 53), (9, 8, 3.4), snow)
    ellipsoid(torso, (0, 9, 55), (12, 7, 3), snow)
    for x, y, h in ((-7, 11, 20), (5, 13, 15)):  # fir trees it took along
        tube(torso, [(x, y, 53, 1.4), (x, y, 54 + h, 1)], lambda i, j, k: SG_TRUNK)
        for n in range(4):
            r = 6 - n * 1.2
            loft(torso, [(58 + round(n * h * .2), x, y, r, r), (62 + round(n * h * .2), x, y, 1.4, 1.4)], lambda i, j, k: SG_SNOW if (i * 3 + j + k * 5) % 6 == 0 else (SG_PINE_DARK if (i + j + k) % 3 == 0 else SG_PINE))
    box(torso, 11, 12, 13, 14, 44, 62, SG_TRUNK)  # and a signpost
    box(torso, 6, 18, 12, 12, 56, 60, SG_WOOD)
    box(torso, 8, 16, 11, 11, 58, 58, SG_TRUNK)
    carve(torso, core, vent, mirror(vent))
    parts["Torso"] = (torso, (0, 0, 24))
    parts["Core"] = (core, (0, 0, 24))
    parts["LeftVent"] = (vent, (0, 0, 24))
    parts["RightVent"] = (mirror(vent), (0, 0, 24))

    head = {}
    ellipsoid(head, (0, -9, 56), (9, 8, 8), fur)
    ellipsoid(head, (0, -14, 55), (6.4, 4, 5.6), skin)  # face
    ellipsoid(head, (0, -18, 54), (2.4, 1.8, 1.6), lambda i, j, k: SG_SKIN_DARK)
    box(head, -5, 4, -18, -14, 49, 51, SG_MOUTH)
    for i, n in ((-5, 4), (-3, 2), (2, 2), (4, 4)):
        box(head, i, i, -19, -18, 50, 49 + n, SG_CLAW)
    for i in range(-7, 7):  # beard of icicles
        hang(head, i, -16 + abs(i) // 3, 48, 3 + (i * 5) % 6, SG_ICE_LIGHT if i % 2 else SG_ICE)
        hang(head, i, -15 + abs(i) // 3, 49, 4, SG_FUR)
    for i in range(-6, 6):
        box(head, i, i, -19, -16, 59, 60, SG_FUR_DARK if i % 3 == 0 else SG_FUR)  # brows
    for s in (-1, 1):
        tube(head, [(7 * s, -7, 60, 3), (14 * s, -8, 62, 2.6), (18 * s, -11, 68, 2), (17 * s, -14, 75, 1)], ice)
    eyes = {}
    box(eyes, -5, -3, -19, -17, 56, 58, SG_EYE_GLOW)
    box(eyes, 2, 4, -19, -17, 56, 58, SG_EYE_GLOW)
    carve(head, eyes)
    parts["Head"] = (head, (0, -5, 52))
    parts["Eyes"] = (eyes, (0, -5, 52))

    arm = {}
    tube(arm, [(21, 1, 46, 8), (27, -1, 34, 7.4), (29, -5, 20, 7.4)], fur)
    shaggy(arm, 12, .6, 6)
    ellipsoid(arm, (29, -8, 11), (7, 7.4, 6), skin)
    for di in (-5, 0, 5):
        tube(arm, [(29 + di, -13, 9, 2.2), (29 + di, -16, 4, 1.8)], skin)
        box(arm, 28 + di, 29 + di, -18, -17, 1, 4, SG_CLAW)
    ellipsoid(arm, (22, 3, 52), (7, 7, 3), snow)
    both(parts, "Arm", arm, (21, 1, 46))
    return parts


# --- 5. De Reuzenmurene --------------------------------------------------------------------------
def giant_moray():
    """A moray eel as thick as a train: spots, a fin along its whole back and a second jaw in its mouth."""
    def scale(i, j, k):
        n = math.sin(i * .75 + 1) * math.sin(j * .7 + k * .2) + math.sin(k * .72) * math.sin(i * .4 + j * .5)
        return MO_SPOT if n > .78 else (MO_DARK if n < -.75 else MO_SKIN)
    belly = lambda i, j, k: MO_BELLY_DARK if k % 4 == 0 else MO_BELLY
    fin = lambda i, j, k: MO_FIN_LIGHT if (j + k) % 4 == 0 else MO_FIN
    flesh = lambda i, j, k: MO_MOUTH_DARK if (i + j * 2) % 7 == 0 else MO_MOUTH
    parts = {}

    def ridge(vox, points, height):
        """The fin along its back: points = (i, j, k, di, dj, dk), the direction it stands up in."""
        for a, b in zip(points, points[1:]):
            for s in range(13):
                p = [a[n] + (b[n] - a[n]) * s / 12 for n in range(6)]
                for h in range(height * 2):
                    for w in range(2):
                        vox[(math.floor(p[0] + p[3] * h / 2) + w, math.floor(p[1] + p[4] * h / 2), math.floor(p[2] + p[5] * h / 2))] = MO_FIN_EDGE if h >= height * 2 - 2 else fin(0, round(p[1]), round(p[2]))

    body = {}
    spine = [(0, -2, 10, 10), (4, 8, 9, 9.6), (15, 14, 9, 9), (19, 24, 8.6, 8.4), (10, 33, 8, 7.6)]
    tube(body, spine, scale)
    for p in [p for p in body if p[2] < 3]:
        body[p] = belly(*p)
    ridge(body, [(3, 7, 17, 0, 0, 1), (14, 14, 17, 0, 0, 1), (18, 24, 16, 0, 0, 1), (10, 33, 15, 0, 0, 1)], 5)
    for x, y, k in ((8, 2, 15), (22, 17, 13), (-6, 3, 15)):  # shells and an anemone
        ellipsoid(body, (x, y, k), (2.4, 2.4, 2), lambda i, j, k: MO_SHELL)
    for a in range(7):
        x = a * math.tau / 7
        tube(body, [(24, 20, 14, 1.4), (24 + math.cos(x) * 4, 20 + math.sin(x) * 4, 19, .9)], lambda i, j, k: MO_ANEMONE)
    parts["Body"] = (body, (0, 2, 8))
    tail = {}
    tube(tail, [(10, 33, 8, 7.6), (-3, 36, 8, 6.4), (-14, 31, 8, 5), (-20, 22, 10, 3.6), (-23, 15, 14, 2)], scale)
    ridge(tail, [(10, 33, 14, 0, 0, 1), (-3, 36, 13, 0, 0, 1), (-14, 31, 12, 0, 0, 1), (-20, 22, 12, 0, 0, 1), (-24, 13, 16, 0, 0, 1)], 5)
    parts["Tail"] = (tail, (10, 33, 8))
    neck = {}
    tube(neck, [(0, -2, 10, 10), (0, 4, 20, 10.4), (0, 6, 30, 10.4), (0, 3, 40, 9.8), (0, -2, 49, 9)], scale)
    front = kit.front_of(neck)
    for (i, k), j in front.items():
        if abs(i + .5) < 6 and k > 8:
            for d in range(2):
                if (i, j + d, k) in neck:
                    neck[(i, j + d, k)] = belly(i, j, k)
    ridge(neck, [(0, 11, 14, 0, 1, .2), (0, 15, 22, 0, 1, .2), (0, 16, 32, 0, 1, .3), (0, 12, 42, 0, 1, .5), (0, 6, 52, 0, .8, .8)], 6)
    core, vent = {}, {}
    ellipsoid(core, (0, -5, 31), (5.4, 4, 6), lambda i, j, k: MO_CORE_GLOW)
    for a in range(14):
        x = a * math.tau / 14
        ellipsoid(neck, (math.cos(x) * 6.6, -3.6, 31 + math.sin(x) * 7.4), (1.8, 2.2, 1.8), lambda i, j, k: MO_DARK)
    ellipsoid(vent, (8.4, -4, 43), (3, 3.4, 3.4), lambda i, j, k: MO_CORE_GLOW)  # round gill holes
    for s in (-1, 1):
        ring_y(neck, (8 * s, 43), 3.2, 4.8, -5, -1, lambda i, j, k: MO_DARK)
    tube(neck, [(-10, 0, 18, 1), (0, -8, 16, 1), (10, 0, 18, 1)], lambda i, j, k: MO_ROPE)  # a diver's helmet on a rope
    ellipsoid(neck, (2, -11, 13), (4.6, 4.4, 4.6), lambda i, j, k: MO_BRASS_DARK if k % 4 == 0 else MO_BRASS)
    ring_y(neck, (2, 13), 0, 2.4, -16, -15, lambda i, j, k: MO_GLASS)
    ring_y(neck, (2, 13), 2.4, 3.4, -16, -15, lambda i, j, k: MO_BRASS_DARK)
    carve(neck, core, vent, mirror(vent))
    parts["Neck"] = (neck, (0, 0, 10))
    parts["Core"] = (core, (0, 0, 10))
    parts["LeftVent"] = (vent, (0, 0, 10))
    parts["RightVent"] = (mirror(vent), (0, 0, 10))
    head = {}
    ellipsoid(head, (0, -3, 55), (9.4, 10, 9), scale)
    tube(head, [(0, -6, 60, 8), (0, -16, 60, 6.6), (0, -26, 58, 4.8), (0, -31, 57, 3.4)], scale)  # long snout
    for (i, j, k) in [p for p in head if p[1] < -9 and p[2] < 55]:
        del head[(i, j, k)]
    box(head, -5, 4, -28, -9, 55, 55, flesh)
    for j in range(-32, -10, 3):  # crooked teeth
        w = 4 if j < -26 else 6
        for s in (-1, 1):
            hang(head, w - 1 if s > 0 else -w, j, 54, 4 if j % 2 else 6, MO_TOOTH)
            hang(head, w - 1 if s > 0 else -w, j + 1, 54, 2, MO_TOOTH)
    ridge(head, [(0, 6, 58, 0, .8, .8), (0, 0, 64, 0, .4, 1), (0, -8, 67, 0, 0, 1)], 6)
    for s in (-1, 1):
        tube(head, [(2.4 * s, -31, 60, 1.2), (3.4 * s, -34, 64, 1)], lambda i, j, k: MO_SPOT)  # nostril tubes
        tube(head, [(4 * s, -14, 66, 1.2), (6 * s, -14, 70, 1)], lambda i, j, k: MO_SPOT)
        ellipsoid(head, (6 * s, -17, 63), (2.6, 3, 2.6), lambda i, j, k: MO_DARK)
    eyes = {}
    for s in (-1, 1):
        ellipsoid(eyes, (7 * s, -18, 63), (2, 2.4, 2), lambda i, j, k: MO_EYE_GLOW)
    carve(head, eyes)
    parts["Head"] = (head, (0, 0, 52))
    parts["Eyes"] = (eyes, (0, 0, 52))
    jaw = {}
    tube(jaw, [(0, -4, 48, 6.6), (0, -14, 43, 5.4), (0, -23, 38, 4), (0, -27, 36, 3)], lambda i, j, k: belly(i, j, k) if k < 42 + j * .35 + 4 else scale(i, j, k))
    top = {}
    for (i, j, k) in jaw:
        top[(i, j)] = max(k, top.get((i, j), -99))
    for (i, j), k in top.items():
        if j < -8 and abs(i + .5) < 4:
            jaw[(i, j, k)] = flesh(i, j, k)
    for j in range(-27, -8, 3):
        w = 3 if j < -22 else 5
        k = round(48 + (j + 4) * .5)
        for s in (-1, 1):
            box(jaw, w - 1 if s > 0 else -w, w - 1 if s > 0 else -w, j, j, k + 2, k + (6 if j % 2 else 8), MO_TOOTH)
    tube(jaw, [(0, -4, 51, 3), (0, -13, 50, 2.4)], flesh)  # the second jaw comes out of its throat
    ellipsoid(jaw, (0, -15, 50), (3.4, 3, 3), lambda i, j, k: MO_MOUTH_DARK if k == 50 else MO_MOUTH)
    for i in (-3, -1, 1):
        jaw[(i, -18, 51)] = jaw[(i, -18, 49)] = MO_TOOTH
    carve(jaw, head)
    parts["Jaw"] = (jaw, (0, -2, 49))
    return parts


ROLES = [("PowerKing", power_king, VOXEL), ("LavaGolem", lava_golem, VOXEL), ("MotherShip", mother_ship, VOXEL),
         ("SnowGiant", snow_giant, VOXEL), ("GiantMoray", giant_moray, VOXEL)]
