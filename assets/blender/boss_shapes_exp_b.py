# The boss of Schrootexpeditie area 2: De Ploegbaas, a giant zombie foreman grown into a mobile crane.
# Same rules as boss_shapes_exp_a.py: voxels of 0.6 studs, glowing weak points Core (the hot radiator in
# the truck grille on his chest), LeftVent and RightVent (oil coolers on his shoulders) and Eyes.
import math

import voxel_kit as kit
from boss_shapes_a1 import VOXEL, mottle
from boss_shapes_b1 import carve, loft
from story_shapes_a1 import ring_y
from theme_shapes_a import both
from voxel_kit import box, ellipsoid, hang, mirror, tube

globals().update(kit.COLORS)


def wheel(vox, i0, i1, cj, ck, r, steel):
    """A truck wheel seen from the side (round in j and k), with a steel hub on the outside."""
    for j in range(math.floor(cj - r), math.ceil(cj + r)):
        for k in range(math.floor(ck - r), math.ceil(ck + r)):
            d = math.hypot(j + .5 - cj, k + .5 - ck)
            if d <= r:
                for i in range(i0, i1 + 1):
                    hub = d < r * .45 and i == i1
                    vox[(i, j, k)] = steel(i, j, k) if hub else (PB_TIRE_DARK if (round(math.atan2(j - cj, k - ck) * 4)) % 2 else PB_TIRE)


def foreman():
    """De Ploegbaas: a white hard hat and a megaphone, a crane truck for a body and a grab on the boom."""
    skin = mottle(PB_SKIN_DARK, PB_SKIN, PB_SKIN_LIGHT, 2.6)
    paint = lambda i, j, k: PB_RUST if (i * 7 + j * 3 + k * 5) % 23 == 0 else (PB_ORANGE_DARK if k % 7 == 0 or (i * 3 + k) % 19 == 0 else PB_ORANGE)
    steel = lambda i, j, k: PB_STEEL_LIGHT if (i * 5 + j + k * 3) % 11 == 0 else (PB_STEEL_DARK if (i + j * 3 + k) % 7 == 0 else PB_STEEL)
    hazard = lambda i, j, k: PB_BLACK if ((i + k) // 2) % 2 else PB_WHITE
    parts = {}

    leg = {}  # a bogie with two big wheels on each side, a steel strut up to the body
    wheel(leg, 5, 13, -6, 6, 6, steel)
    wheel(leg, 5, 13, 7, 6, 6, steel)
    box(leg, 6, 12, -8, 9, 11, 14, paint)  # mud guard over both wheels
    box(leg, 6, 12, -9, -9, 9, 13, paint)
    tube(leg, [(9, 0, 14, 3.6), (9, 0, 25, 4)], steel)
    box(leg, 4, 14, -13, -11, 1, 3, steel)  # outrigger foot in front
    box(leg, 8, 10, -11, -8, 2, 3, PB_STEEL_DARK)
    both(parts, "Leg", leg, (9, 0, 25))

    torso = {}
    loft(torso, [(24, 0, 0, 14, 10), (32, 0, -1, 16, 11), (44, 0, -1, 17, 10), (49, 0, 0, 15, 9)], paint, 5)
    for k in (24, 25):
        for (i, j, kk) in [p for p in torso if p[2] == k]:
            torso[(i, j, kk)] = hazard(i, j, kk)
    for i in range(-9, 9):  # truck grille on the chest
        for k in range(31, 44):
            torso[(i, -12, k)] = PB_GRILLE if (k % 2 == 0 or i in (-9, 8)) else PB_BLACK
            torso.pop((i, -11, k), None)
    for i in range(-12, 12):  # bumper
        for k in (29, 30):
            torso[(i, -13, k)] = PB_STEEL_LIGHT if (i + k) % 5 else PB_STEEL
    for s in (-1, 1):  # headlights either side of the grille
        box(torso, 11 * s - (s < 0) * 2, 11 * s + (s > 0) * 2, -13, -12, 38, 40, PB_LIGHT_GLOW)
    core = {}
    ellipsoid(core, (0, -12, 37), (4.4, 2, 4.4), lambda i, j, k: PB_CORE_GLOW)  # the radiator glows red hot
    ring_y(torso, (0, 37), 4.4, 5.8, -14, -12, steel)
    vent = {}
    ring_y(vent, (13, 47), 0, 3, -12, -10, lambda i, j, k: PB_VENT_GLOW)
    for s in (-1, 1):  # oil coolers on the shoulders, hoses to the back
        i = 13 * s
        ring_y(torso, (i, 47), 3, 4.6, -12, -9, steel)
        tube(torso, [(i, -6, 47, 3.4), (i, 2, 49, 3.2), (i, 6, 44, 2.4)], lambda a, b, c: PB_HOSE)
    box(torso, -16, 15, 9, 12, 26, 33, steel)  # a winch drum on the back
    for k in range(26, 34, 2):
        box(torso, -14, 13, 13, 13, k, k, PB_CABLE)
    box(torso, -3, 2, 0, 3, 49, 51, PB_BLACK)  # rotating beacon on top
    box(torso, -2, 1, 1, 2, 52, 53, PB_BEACON_GLOW)
    for j in range(-9, 9, 3):
        for k in (28, 36, 44):
            for i in (-17, 16):
                torso[(i, j, k)] = PB_STEEL_LIGHT
    carve(torso, core, vent, mirror(vent))
    parts["Torso"] = (torso, (0, 0, 26))
    parts["Core"] = (core, (0, 0, 26))
    parts["LeftVent"] = (vent, (0, 0, 26))
    parts["RightVent"] = (mirror(vent), (0, 0, 26))

    head = {}
    loft(head, [(49, 0, -3, 6, 6), (55, 0, -3, 7, 6.6), (60, 0, -3, 6.6, 6.2)], skin, 3)
    box(head, -5, 4, -10, -9, 50, 52, PB_MOUTH)
    for i, h in ((-4, 2), (-2, 1), (1, 2), (3, 1)):
        box(head, i, i, -10, -10, 52 - h + 1, 52, PB_TOOTH)
    for i in range(-6, 6):  # a big grey moustache
        box(head, i, i, -10, -10, 53, 53 + (1 if abs(i + .5) > 3 else 0), PB_MOUSTACHE)
    box(head, 2, 3, -11, -9, 50, 50, PB_CIGAR)  # cigar stub with a glowing tip
    head[(3, -12, 50)] = PB_EYE_GLOW
    for k in range(59, 64):  # the foreman's white hard hat
        r = 8.6 if k == 59 else 7.4 - (k - 60) * .7
        loft(head, [(k, 0, -3, r, r * .95), (k, 0, -3, r, r * .95)], lambda i, j, kk: PB_WHITE_DARK if kk == 59 or (i + j) % 9 == 0 else PB_WHITE, 2)
    box(head, -1, 0, -11, 3, 63, 64, PB_WHITE_DARK)
    box(head, -3, 2, -11, -11, 61, 62, PB_ORANGE)  # company sticker
    eyes = {}
    box(eyes, 2, 4, -10, -10, 55, 56, PB_EYE_GLOW)
    box(eyes, -5, -3, -10, -10, 55, 56, PB_EYE_GLOW)
    carve(head, eyes)
    parts["Head"] = (head, (0, -2, 49))
    parts["Eyes"] = (eyes, (0, -2, 49))

    left = {}  # the crane boom over his shoulder with an orange-peel grab on the cable
    ellipsoid(left, (19, 0, 47), (5.6, 5.6, 3.6), paint)
    tube(left, [(19, 2, 48, 3.2), (25, -12, 56, 2.8), (31, -24, 58, 2.4)], lambda i, j, k: PB_ORANGE_DARK if (j + k) % 4 == 0 else PB_ORANGE)
    tube(left, [(19, -1, 44, 1.4), (25, -14, 52, 1.2)], lambda i, j, k: PB_STEEL_LIGHT)  # hydraulic ram
    box(left, 30, 33, -27, -24, 55, 58, steel)  # pulley
    hang(left, 31, -26, 54, 14, PB_CABLE)
    gi, gj, gk = 31, -26, 38
    box(left, gi - 4, gi + 4, gj - 4, gj + 4, gk, gk + 2, steel)  # top of the grab
    for a in range(0, 360, 90):  # four big tines, curling inwards
        x, y = math.cos(math.radians(a + 45)), math.sin(math.radians(a + 45))
        tube(left, [(gi + x * 4, gj + y * 4, gk, 1.8), (gi + x * 8, gj + y * 8, gk - 7, 1.6), (gi + x * 5, gj + y * 5, gk - 14, 1.4)],
             lambda i, j, k: PB_ORANGE if k > gk - 6 else PB_STEEL_DARK)
    for i, j, k in ((gi, gj, gk - 10), (gi - 1, gj + 1, gk - 7)):  # scrap held in the grab
        box(left, i - 2, i + 2, j - 2, j + 2, k, k + 2, PB_RUST)
    parts["LeftArm"] = (left, (19, 0, 43))

    right = {}  # a huge arm with a megaphone in the fist
    tube(right, [(-19, 0, 45, 5.8), (-23, -3, 35, 5.2), (-24, -6, 28, 4.8)], skin)
    ellipsoid(right, (-19, 0, 47), (6, 6, 3.8), lambda i, j, k: PB_HIVIS if (i + k) % 6 else PB_REFLECT)  # hi-vis sleeve
    ellipsoid(right, (-24, -7, 26), (4.6, 4.6, 4.2), skin)
    for n in range(12):  # the megaphone, pointing forwards and widening
        r = 1.6 + n * .35
        ring_y(right, (-24, 26), 0, r, -11 - n, -11 - n, PB_WHITE if n < 10 else PB_MEGAPHONE_RIM)
    box(right, -25, -24, -14, -12, 21, 23, PB_BLACK)
    parts["RightArm"] = (right, (-19, 0, 43))
    return parts


ROLES = [("Foreman", foreman, VOXEL)]
