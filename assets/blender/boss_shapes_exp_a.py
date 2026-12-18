# The boss of Schrootexpeditie area 1: De Sloper, a giant demolition worker grown into his machine.
# Same rules as boss_shapes_a1.py: voxels of 0.6 studs, glowing weak points Core (the engine in the cab on
# his chest), LeftVent and RightVent (exhaust grilles on his shoulders) and Eyes (the beam starts there).
import math

import voxel_kit as kit
from boss_shapes_a1 import VOXEL, mottle
from boss_shapes_b1 import carve, loft
from story_shapes_a1 import ring_y
from theme_shapes_a import both
from voxel_kit import box, ellipsoid, hang, mirror, tube

globals().update(kit.COLORS)


def demolisher():
    """De Sloper: hard hat, an excavator cab as his chest, a bucket for a hand and a wrecking ball on a chain."""
    skin = mottle(SL_SKIN_DARK, SL_SKIN, SL_SKIN_LIGHT, 2.6)
    paint = lambda i, j, k: SL_RUST if (i * 7 + j * 3 + k * 5) % 23 == 0 else (SL_YELLOW_DARK if k % 6 == 0 or (i * 3 + k) % 17 == 0 else SL_YELLOW)
    steel = lambda i, j, k: SL_STEEL_LIGHT if (i * 5 + j + k * 3) % 11 == 0 else (SL_STEEL_DARK if (i + j * 3 + k) % 7 == 0 else SL_STEEL)
    hazard = lambda i, j, k: SL_BLACK if ((i + k) // 2) % 2 else SL_YELLOW
    denim = lambda i, j, k: SL_DENIM_DARK if (i + k) % 5 == 0 else SL_DENIM
    parts = {}

    leg = {}  # legs in torn jeans on caterpillar tracks
    tube(leg, [(9, 0, 25, 5.4), (10, -1, 14, 5)], denim)
    for (i, j, k) in list(leg):
        if (i * 5 + k * 3) % 19 == 0:
            leg[(i, j, k)] = skin(i, j, k)  # holes in the jeans
    loft(leg, [(0, 10, -2, 6, 11), (9, 10, -2, 6, 11)], lambda i, j, k: SL_RUBBER if (j + k) % 3 else SL_STEEL_DARK, 6)
    for j in (-10, -4, 2, 8):
        box(leg, 3, 4, j, j + 1, 3, 6, steel)
        box(leg, 16, 17, j, j + 1, 3, 6, steel)
    box(leg, 4, 16, -14, -13, 2, 7, paint)  # a mud guard in front
    both(parts, "Leg", leg, (9, 0, 25))

    torso = {}
    loft(torso, [(24, 0, 0, 14, 9), (32, 0, -1, 16, 10), (44, 0, -1, 17, 10), (49, 0, 0, 15, 9)], paint, 5)
    for k in (24, 25):  # hazard stripes at the bottom
        for (i, j, kk) in [p for p in torso if p[2] == k]:
            torso[(i, j, kk)] = hazard(i, j, kk)
    for i in range(-9, 9):  # the cab window
        for k in range(33, 46):
            if abs(i + .5) < 9 - max(0, k - 42):
                torso[(i, -12, k)] = SL_GLASS_LIGHT if (i + k) % 9 == 0 or (i - k) % 11 == 0 else SL_GLASS
                torso.pop((i, -11, k), None)
    for i in range(-10, 10):  # frame round the window
        torso[(i, -12, 32)] = SL_BLACK
        torso[(i, -12, 46)] = SL_BLACK
    for k in range(32, 47):
        torso[(-10, -12, k)] = SL_BLACK
        torso[(9, -12, k)] = SL_BLACK
    for i, k in ((-6, 44), (-5, 43), (-4, 42), (3, 36), (4, 37), (2, 40)):  # cracks
        torso[(i, -13, k)] = SL_GLASS_LIGHT
    core = {}
    ellipsoid(core, (0, -12, 39), (4.4, 2, 4.4), lambda i, j, k: SL_CORE_GLOW)  # the engine glows through a hole in the glass
    ring_y(torso, (0, 39), 4.4, 5.8, -14, -12, steel)
    vent = {}
    ring_y(vent, (13, 47), 0, 3, -12, -10, lambda i, j, k: SL_VENT_GLOW)
    for s in (-1, 1):  # exhaust pipes behind the shoulders, with a grille in front
        i = 13 * s
        ring_y(torso, (i, 47), 3, 4.6, -12, -9, steel)
        tube(torso, [(i, -6, 47, 3.6), (i, 2, 50, 3.4), (i, 4, 60, 2.6)], steel)
        ring_y(torso, (i, 61), 0, 3, 3, 5, SL_BLACK)
    for j in range(-9, 9, 3):  # rivets along the sides
        for k in (28, 36, 44):
            for i in (-17, 16):
                torso[(i, j, k)] = SL_STEEL_LIGHT
    box(torso, -6, 5, 9, 11, 27, 44, steel)  # engine block on the back
    for k in range(29, 43, 3):
        box(torso, -6, 5, 12, 12, k, k, SL_STEEL_DARK)
    box(torso, -13, 12, -11, -11, 26, 28, lambda i, j, k: SL_CONCRETE_DARK if (i + k) % 4 else SL_CONCRETE)  # crumbs of concrete
    carve(torso, core, vent, mirror(vent))
    parts["Torso"] = (torso, (0, 0, 26))
    parts["Core"] = (core, (0, 0, 26))
    parts["LeftVent"] = (vent, (0, 0, 26))
    parts["RightVent"] = (mirror(vent), (0, 0, 26))

    head = {}
    loft(head, [(49, 0, -3, 6, 6), (55, 0, -3, 7, 6.6), (60, 0, -3, 6.6, 6.2)], skin, 3)
    box(head, -5, 4, -10, -9, 50, 52, SL_MOUTH)
    for i, h in ((-5, 1), (-3, 2), (-1, 1), (1, 2), (3, 1)):
        box(head, i, i + 1, -10, -10, 52 - h + 1, 52, SL_TOOTH)
    for s in (-1, 1):  # heavy brows
        for n in range(5):
            box(head, (1 + n) * s - (s < 0), (1 + n) * s - (s < 0), -10, -9, 57 - n // 2, 57 - n // 2, SL_SKIN_DARK)
    for k in range(59, 64):  # the hard hat
        r = 8.6 if k == 59 else 7.4 - (k - 60) * .7
        loft(head, [(k, 0, -3, r, r * .95), (k, 0, -3, r, r * .95)], lambda i, j, kk: SL_YELLOW_DARK if kk == 59 else paint(i, j, kk), 2)
    box(head, -1, 0, -11, 3, 63, 64, SL_YELLOW_DARK)  # ridge
    box(head, -2, 1, -12, -11, 60, 62, SL_BLACK)  # lamp
    box(head, -1, 0, -13, -13, 61, 61, SL_LAMP_GLOW)
    eyes = {}
    box(eyes, 2, 4, -10, -10, 54, 55, SL_EYE_GLOW)
    box(eyes, -5, -3, -10, -10, 54, 55, SL_EYE_GLOW)
    carve(head, eyes)
    parts["Head"] = (head, (0, -2, 49))
    parts["Eyes"] = (eyes, (0, -2, 49))

    left = {}  # a hydraulic arm with a digger bucket
    tube(left, [(19, 0, 45, 5.4), (22, -2, 36, 4.6)], skin)
    ellipsoid(left, (19, 0, 47), (5.6, 5.6, 3.6), paint)  # shoulder plate
    tube(left, [(22, -2, 37, 2.6), (23, -8, 30, 2.4)], steel)
    tube(left, [(19, -1, 40, 1.2), (22, -7, 31, 1.2)], lambda i, j, k: SL_STEEL_LIGHT)  # piston
    for i in range(15, 32):  # the bucket
        for j in range(-22, -5):
            for k in range(16, 32):
                shell = math.hypot(j + 13.5, k - 31.5)
                if 9 < shell < 11.2:
                    left[(i, j, k)] = paint(i, j, k) if i not in (15, 31) else SL_YELLOW_DARK
                elif i in (15, 31) and shell < 11.2:
                    left[(i, j, k)] = SL_YELLOW_DARK
    for i in (16, 20, 24, 28):  # teeth
        box(left, i, i + 1, -26, -23, 22, 24, SL_STEEL_LIGHT)
    for i, j, k in ((19, -15, 22), (25, -12, 21), (22, -10, 24), (27, -16, 23)):  # rubble in the bucket
        box(left, i, i + 2, j, j + 2, k, k + 2, SL_CONCRETE if i % 2 else SL_BRICK)
    parts["LeftArm"] = (left, (19, 0, 43))

    right = {}  # a huge arm with the wrecking ball on a chain
    tube(right, [(-19, 0, 45, 5.8), (-23, -3, 35, 5.2), (-24, -6, 28, 4.8)], skin)
    ellipsoid(right, (-19, 0, 47), (6, 6, 3.8), paint)
    ellipsoid(right, (-24, -7, 26), (4.6, 4.6, 4.2), skin)  # fist
    for a in range(0, 360, 30):  # chain wound round the forearm
        x = math.radians(a)
        right[(round(-23 + math.cos(x) * 5.6), round(-4 + math.sin(x) * 5.6), 32 + a // 90)] = SL_CHAIN
    links = [(-24, -8, 22), (-24, -11, 19), (-24, -14, 16), (-24, -16, 13)]
    for n, (i, j, k) in enumerate(links):  # the chain down to the ball
        box(right, i - (n % 2), i, j - 1, j + 1, k - 1, k + 1, SL_CHAIN)
    ball = lambda i, j, k: SL_RUST_DARK if (i * 3 + j * 5 + k * 7) % 9 == 0 else (SL_RUST if (i + j + k) % 4 == 0 else SL_STEEL_DARK)
    ellipsoid(right, (-24, -19, 6.5), (6.5, 6.5, 6.5), ball)
    box(right, -26, -23, -20, -18, 12, 14, SL_CHAIN)
    parts["RightArm"] = (right, (-19, 0, 43))
    return parts


ROLES = [("Demolisher", demolisher, VOXEL)]
