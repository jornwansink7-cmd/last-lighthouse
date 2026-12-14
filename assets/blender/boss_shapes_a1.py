# The bosses of Defense locations 1-2: the Mecha-Kolos and the Vulkaandraak. Same rules as the other
# shape modules, but with voxels of 0.6 studs: a boss is about 35-40 studs high.
# Every boss has the glowing weak points Core, LeftVent and RightVent, and Eyes (its beam starts there).
import math

import voxel_kit as kit
from story_shapes_a1 import ring_y
from theme_shapes_a import both
from voxel_kit import box, ellipsoid, hang, mirror, tube

globals().update(kit.COLORS)

VOXEL = 0.6


def mottle(dark, mid, light, size=3.0):
    """Big, soft patches of three colours (few triangles on a big body)."""
    def fn(i, j, k):
        n = math.sin(i / size + math.sin(k / size) * 1.3) + math.sin(j / size - k / size * .7 + 1) + math.sin((i - j + k) / size * .6 + 2)
        return light if n > 1 else (dark if n < -.9 else mid)
    return fn


def membrane(vox, a, b, c, fn, hole=lambda i, j, k: False, thick=1):
    """A thin skin between three points."""
    steps = math.ceil(max(math.dist(a, b), math.dist(a, c), math.dist(b, c)) * 1.5)
    for s in range(steps + 1):
        for t in range(steps + 1 - s):
            u, v = s / steps, t / steps
            i, j, k = (math.floor(a[n] + (b[n] - a[n]) * u + (c[n] - a[n]) * v) for n in range(3))
            if not hole(i, j, k):
                for d in range(thick):
                    vox[(i, j + d, k)] = fn(i, j, k)


# --- 1. Mecha-Kolos ------------------------------------------------------------------------------
SIGN_ANCHOR = ["...###...", "...#.#...", "...###...", "....#....", ".#######.", "....#....", "....#....", "#...#...#", "##..#..##", ".#######.", "...###..."]
SIGN_FISH = ["....###....#", "..#######.##", ".##.########", "############", ".###########", "..#######.##", "....###....#"]


def sign(vox, i0, k0, j, picture, color, frame):
    """A dark board with a neon picture on its front."""
    w, h = len(picture[0]), len(picture)
    box(vox, i0 - 2, i0 + w + 1, j, j + 1, k0 - 2, k0 + h + 1, SIGN_BOARD)
    for n in range(i0 - 2, i0 + w + 2):
        vox[(n, j - 1, k0 - 2)] = vox[(n, j - 1, k0 + h + 1)] = frame
    for n in range(k0 - 2, k0 + h + 2):
        vox[(i0 - 2, j - 1, n)] = vox[(i0 + w + 1, j - 1, n)] = frame
    for r, row in enumerate(picture):
        for c, mark in enumerate(row):
            if mark == "#":
                vox[(i0 + c, j - 1, k0 + h - 1 - r)] = color


def mecha_kolos():
    """A walking harbour crane: a container as chest, the cab as head, neon signs hanging from the jib."""
    hazard = lambda i, j, k: KOLOS_BLACK if (i + k) // 3 % 2 else KOLOS_YELLOW
    yellow = lambda i, j, k: KOLOS_YELLOW_DARK if (i * 5 + j * 3 + k * 7) % 41 == 0 or k % 11 == 0 else KOLOS_YELLOW
    steel = lambda i, j, k: HULL_STEEL_DARK if k % 5 == 0 else HULL_STEEL_MID
    parts = {}
    leg = {}
    box(leg, 3, 15, -10, 8, 0, 4, lambda i, j, k: KOLOS_BLACK if j % 3 == 0 else HULL_STEEL_DARK)  # tracks as feet
    for j in range(-8, 8, 4):
        for i in (2, 16):
            box(leg, i, i, j, j + 2, 1, 3, HULL_STEEL_LIGHT)
    box(leg, 4, 14, -8, 6, 5, 7, hazard)
    box(leg, 6, 12, -4, 4, 8, 15, yellow)
    for i in (5, 13):  # pistons
        box(leg, i, i, -6, -5, 7, 22, HULL_STEEL_LIGHT)
    box(leg, 4, 14, -6, 5, 14, 18, steel)
    box(leg, 6, 12, -8, -7, 14, 18, HULL_STEEL_DARK)
    box(leg, 7, 11, -9, -9, 15, 17, SIGN_PINK_GLOW)
    box(leg, 6, 12, -3, 4, 19, 26, yellow)
    both(parts, "Leg", leg, (9, 0, 25))
    torso = {}
    box(torso, -14, 13, -6, 6, 25, 29, steel)
    box(torso, -5, 4, -8, 7, 22, 28, hazard)

    def container(i, j, k):
        dark = (i if abs(j) > 8 else j) % 3 == 0
        return (CONTAINER_RED_DARK if dark else CONTAINER_RED) if i < 0 else (CONTAINER_BLUE_DARK if dark else CONTAINER_BLUE)
    box(torso, -17, 16, -9, 9, 30, 47, container)
    for i0, i1 in ((-17, -15), (14, 16), (-1, 0)):  # frame
        box(torso, i0, i1, -10, 10, 30, 47, yellow)
    for k0 in (30, 46):
        box(torso, -17, 16, -10, 10, k0, k0 + 1, hazard)
    ring_y(torso, (0, 38), 0, 8, -11, -10, HULL_STEEL_DARK)  # reactor
    ring_y(torso, (0, 38), 5.2, 7.2, -13, -12, HULL_STEEL_LIGHT)
    for n in range(8):
        a = n * math.tau / 8
        ellipsoid(torso, (math.cos(a) * 7, -12, 38 + math.sin(a) * 7), (1.2, 1.5, 1.2), lambda i, j, k: KOLOS_BLACK)
    core = {}
    ring_y(core, (0, 38), 0, 5, -13, -12, KOLOS_GLOW)
    for side in (-1, 1):  # frames of the cooling grills
        i0 = 8 if side > 0 else -14
        box(torso, i0, i0 + 5, -12, -10, 39, 46, KOLOS_BLACK)
    vent = {}
    for k in (40, 42, 44):
        box(vent, 9, 12, -14, -14, k, k, KOLOS_GLOW)
    box(vent, 9, 12, -13, -13, 40, 45, KOLOS_GLOW)
    for i in range(-12, 12, 4):  # row of lamps below
        box(torso, i, i + 2, -11, -11, 32, 33, SIGN_YELLOW_GLOW)
    for k in range(30, 64):  # lattice mast on its back
        for i in (-5, 4):
            for j in (11, 18):
                box(torso, i, i + 1, j, j + 1, k, k, KOLOS_YELLOW)
        s = (k - 30) % 8
        z = s if s < 5 else 8 - s
        if k % 8 == 0:
            box(torso, -5, 5, 11, 19, k, k, KOLOS_YELLOW_DARK)
        for j in (11, 19):
            box(torso, -4 + z * 2, -3 + z * 2, j, j, k, k, KOLOS_YELLOW_DARK)
    box(torso, -8, 7, 9, 20, 64, 67, steel)  # slewing ring
    for i in range(-32, 27):  # the jib
        for j in (12, 17):
            for k in (68, 73):
                if i < 8 or k == 68:
                    torso[(i, j, k)] = torso[(i, j + 1, k)] = KOLOS_YELLOW
        if i % 5 == 0:
            box(torso, i, i, 12, 18, 68, 68, KOLOS_YELLOW_DARK)
            if i < 8:
                box(torso, i, i, 12, 12, 68, 73, KOLOS_YELLOW_DARK)
                box(torso, i, i, 18, 18, 68, 73, KOLOS_YELLOW_DARK)
    box(torso, 18, 27, 12, 20, 67, 75, steel)  # counterweight
    box(torso, 18, 27, 11, 11, 69, 73, hazard)
    tube(torso, [(0, 15, 74, 1.6), (0, 15, 79, 1.2)], lambda i, j, k: KOLOS_BLACK)
    ellipsoid(torso, (0, 15, 80), (2, 2, 2), lambda i, j, k: SIGN_PINK_GLOW)
    for i, k in ((-28, 60), (-21, 60), (12, 61), (22, 61)):  # chains of the signs
        box(torso, i, i, 14, 14, k - 3, 68, KOLOS_BLACK)
    sign(torso, -29, 48, 13, SIGN_ANCHOR, SIGN_PINK_GLOW, SIGN_PINK_GLOW)
    sign(torso, 11, 52, 13, SIGN_FISH, SIGN_CYAN_GLOW, SIGN_YELLOW_GLOW)
    parts["Torso"] = (torso, (0, 0, 26))
    parts["Core"] = (core, (0, 0, 26))
    parts["LeftVent"] = (vent, (0, 0, 26))
    parts["RightVent"] = (mirror(vent), (0, 0, 26))
    head = {}
    box(head, -4, 3, -5, 3, 48, 50, KOLOS_BLACK)
    box(head, -8, 7, -13, 3, 51, 61, yellow)  # the cab
    box(head, -7, 6, -14, -14, 54, 60, KOLOS_BLACK)  # windscreen
    for side in (-9, 8):
        box(head, side, side, -10, -1, 54, 59, KOLOS_BLACK)
    box(head, -9, 8, -15, 4, 62, 63, hazard)  # roof
    for i in range(-6, 6, 2):  # grill as a mouth
        box(head, i, i, -15, -14, 50, 52, HULL_STEEL_LIGHT)
    box(head, -7, 6, -14, -13, 49, 49, KOLOS_YELLOW_DARK)
    for i in (-6, 4):
        box(head, i, i + 1, -11, -9, 64, 66, SIGN_YELLOW_GLOW)
    box(head, 0, 0, 0, 0, 64, 70, KOLOS_BLACK)
    eyes = {}
    for n in range(5):  # angry headlights
        for i in (1 + n, -2 - n):
            box(eyes, i, i, -15, -15, 55 + n // 2, 57 + n // 2, SIGN_YELLOW_GLOW)
    parts["Head"] = (head, (0, -2, 49))
    parts["Eyes"] = (eyes, (0, -2, 49))
    left = {}  # arm with a clamshell grab
    ellipsoid(left, (21, 0, 43), (5.5, 6, 6), steel)
    ring_y(left, (21, 43), 0, 3, -7, -6, KOLOS_YELLOW)
    box(left, 19, 24, -3, 3, 27, 40, yellow)
    for k in range(28, 39, 5):
        box(left, 20, 23, -4, -4, k, k + 2, KOLOS_BLACK)
    ellipsoid(left, (21.5, -1, 25), (4.5, 5, 4), steel)
    tube(left, [(21.5, -2, 24, 2.4), (21.5, -8, 17, 2.2)], lambda i, j, k: HULL_STEEL_LIGHT)
    box(left, 17, 26, -12, -5, 14, 18, hazard)
    for s in (-1, 1):  # two shells with teeth
        for k in range(4, 14):
            w = 5.5 - abs(k - 9) * .5
            c = 21.5 + s * (2.2 + w * .5)
            box(left, round(c - w * .45), round(c + w * .45), -14, -3, k, k, CONTAINER_RED if k % 4 else CONTAINER_RED_DARK)
        for j in (-14, -10, -6):
            box(left, round(21.5 + s * 2.5), round(21.5 + s * 2.5), j, j + 1, 1, 4, HULL_STEEL_LIGHT)
    parts["LeftArm"] = (left, (19, 0, 43))
    right = {}  # arm with an anchor on a chain
    ellipsoid(right, (-21, 0, 43), (5.5, 6, 6), steel)
    ring_y(right, (-21, 43), 0, 3, -7, -6, KOLOS_YELLOW)
    box(right, -25, -20, -3, 3, 27, 40, yellow)
    for k in range(28, 39, 5):
        box(right, -24, -21, -4, -4, k, k + 2, KOLOS_BLACK)
    ellipsoid(right, (-22.5, -1, 25), (4.5, 5, 4), steel)
    box(right, -26, -19, -10, -2, 19, 25, yellow)
    box(right, -26, -19, -11, -11, 19, 25, hazard)
    rust = lambda i, j, k: RUST if (i * 3 + j * 5 + k * 7) % 5 == 0 else IRON
    for n in range(3):
        ring_y(right, (-22, 17 - n * 3), .8, 2.2, -8 + n % 2, -7 + n % 2, HULL_STEEL_LIGHT)
    box(right, -24, -21, -9, -5, 2, 12, rust)
    box(right, -29, -17, -8, -6, 10, 11, rust)
    for n in range(-9, 10):
        z = round(1 + n * n * .07)
        box(right, -23 + n, -22 + n, -9, -5, z, z + 2, rust)
    for i0 in (-33, -14):
        box(right, i0, i0 + 3, -9, -5, 6, 8, rust)
    parts["RightArm"] = (right, (-19, 0, 43))
    return parts


# --- 2. De Vulkaandraak --------------------------------------------------------------------------
def volcano_dragon():
    """An old black dragon: lava glows in the cracks between its scales, its wings are torn."""
    patch = mottle(DRAKE_DARK, DRAKE_MID, DRAKE_LIGHT, 3.2)

    def scale(i, j, k):
        a = math.sin(i * .33 + math.sin(k * .21) * 1.8) + math.sin(j * .27 + k * .3)
        b = math.sin((i + j) * .23 - k * .34 + 1)
        return DRAKE_LAVA_GLOW if abs(a) < .17 and b > -.35 else patch(i, j, k)
    horn = lambda i, j, k: DRAKE_HORN_DARK if (i + j + k) % 4 == 0 else DRAKE_HORN
    parts = {}
    body = {}
    tube(body, [(0, 24, 25, 8.5), (0, 14, 27, 11), (0, 2, 30, 12.5), (0, -7, 33, 10)], scale)
    for j in range(-12, 24):  # plates on the belly
        for i in range(-6, 6):
            low = min((k for k in range(12, 34) if (i, j, k) in body), default=None)
            if low is not None:
                body[(i, j, low)] = body[(i, j, low + 1)] = DRAKE_BELLY_DARK if j % 4 == 0 else DRAKE_BELLY
    for n, j in enumerate(range(-6, 28, 5)):  # ridge of spikes
        top = max((k for k in range(20, 50) if (0, j, k) in body), default=34)
        h = 6 + (n % 2) * 2
        tube(body, [(0, j, top, 2.2), (0, j + 2, top + h * .6, 1.5), (0, j + 4, top + h, .8)], horn)
    vent = {}
    ellipsoid(vent, (8, -14, 32), (3.2, 3, 3.6), lambda i, j, k: DRAKE_CORE_GLOW)
    for side in (-1, 1):  # burst skin around the lava blisters
        ring_y(body, (8 * side, 32), 3, 4.8, -15, -11, lambda i, j, k: DRAKE_DARK)
    for s in (vent, mirror(vent)):
        for p in s:
            body.pop(p, None)
    parts["Body"] = (body, (0, 4, 28))
    parts["LeftVent"] = (vent, (0, 4, 28))
    parts["RightVent"] = (mirror(vent), (0, 4, 28))
    neck = {}
    tube(neck, [(0, -8, 35, 8), (0, -14, 42, 6.6), (0, -14, 49, 5.6), (0, -13, 54, 5.4)], scale)
    for j, k in ((-4, 43), (-7, 48), (-7, 53)):
        tube(neck, [(0, j, k, 1.8), (0, j + 4, k + 3, 1.2), (0, j + 6, k + 5, .8)], horn)
    core = {}
    ellipsoid(core, (0, -20, 42), (4, 3.6, 5.5), lambda i, j, k: DRAKE_CORE_GLOW)
    for k in range(34, 53):  # throat plates around it
        for i in range(-4, 4):
            front = min((j for j in range(-24, 0) if (i, j, k) in neck), default=None)
            if front is not None:
                neck[(i, front, k)] = DRAKE_BELLY_DARK if k % 3 == 0 else DRAKE_BELLY
    for p in core:
        neck.pop(p, None)
    parts["Neck"] = (neck, (0, -8, 36))
    parts["Core"] = (core, (0, -8, 36))
    head = {}
    ellipsoid(head, (0, -15, 58), (6.5, 7, 5.6), patch)
    tube(head, [(0, -18, 59, 5), (0, -25, 58, 4.2), (0, -31, 57, 3.6)], patch)  # snout
    box(head, -4, 3, -33, -18, 54, 55, MOUTH)
    tube(head, [(0, -17, 52, 3.6), (0, -25, 50.5, 2.8), (0, -30, 51, 2.2)], lambda i, j, k: DRAKE_BELLY if k < 50 else DRAKE_MID)  # jaw
    for j in range(-32, -18, 3):  # teeth
        for i in (-4, 3):
            hang(head, i, j, 54, 2, DRAKE_HORN)
            hang(head, i + (1 if i < 0 else -1), j + 1, 54, 2, DRAKE_HORN)
    box(head, -2, 1, -29, -17, 53, 53, DRAKE_LAVA_GLOW)  # fire in its mouth
    for s in (-1, 1):
        ellipsoid(head, (2.5 * s, -33, 60), (1.5, 1.6, 1.5), lambda i, j, k: DRAKE_LIGHT)
        tube(head, [(4 * s, -11, 62, 2.6), (7 * s, -3, 67, 2), (7 * s, 5, 69, 1.4), (6 * s, 10, 73, .9)], horn)  # horns
        tube(head, [(6 * s, -11, 57, 1.8), (10 * s, -5, 58, 1.4), (12 * s, 0, 61, .8)], horn)
        tube(head, [(5 * s, -13, 53, 1.5), (8 * s, -8, 50, 1.2), (9 * s, -4, 49, .8)], horn)
        box(head, 3 if s > 0 else -6, 5 if s > 0 else -4, -23, -17, 62, 63, DRAKE_DARK)  # brow
    for n in range(4):
        tube(head, [(0, -22 + n * 5, 62, 1.2), (0, -19 + n * 5, 65, .8)], horn)
    eyes = {}
    for s in (-1, 1):
        box(eyes, 4 if s > 0 else -6, 5 if s > 0 else -5, -23, -20, 59, 61, EYE)
    for p in eyes:
        head.pop(p, None)
    parts["Head"] = (head, (0, -12, 55))
    parts["Eyes"] = (eyes, (0, -12, 55))
    wing = {}
    skin = lambda i, j, k: WING_DARK if (i + k) % 9 == 0 else (WING_LIGHT if math.sin(i * .3) + math.sin(k * .35) > .7 else WING_MID)

    def torn(i, j, k):
        return math.sin(i * .42 + 1) + math.sin(k * .5 + i * .2) > 1.62
    root, wrist = (7, 4, 39), (23, 12, 62)
    tips = [(46, 18, 58), (44, 22, 40), (33, 24, 26), (15, 18, 26)]
    for a, b in zip(tips, tips[1:]):
        mid = tuple((a[n] + b[n]) / 2 * .8 + wrist[n] * .2 for n in range(3))  # scalloped edge
        membrane(wing, wrist, a, mid, skin, torn)
        membrane(wing, wrist, mid, b, skin, torn)
    membrane(wing, root, wrist, tips[3], skin, torn)
    tube(wing, [(*root, 3.4), (15, 9, 49, 2.8), (*wrist, 2.6)], patch)
    for t in tips[:3]:
        tube(wing, [(*wrist, 1.8), (*[(wrist[n] + t[n]) / 2 + (1.5 if n == 2 else 0) for n in range(3)], 1.4), (*t, .8)], patch)
    tube(wing, [(*wrist, 2), (24, 8, 67, 1.4), (23, 5, 71, .8)], horn)
    both(parts, "Wing", wing, root)
    leg = {}
    tube(leg, [(9, -6, 28, 5.6), (14, -8, 19, 4.4), (13, -10, 10, 3.4), (13, -12, 3, 3.6)], scale)
    claws = lambda far: lambda i, j, k: DRAKE_HORN if j < far else DRAKE_DARK
    for i in (10, 13, 16):
        tube(leg, [(i, -14, 2, 1.8), (i + (i - 13) * .3, -19, 1.5, 1.3), (i + (i - 13) * .4, -22, .8, .8)], claws(-17))
    tube(leg, [(15, -5, 18, 1.8), (18, -1, 21, .9)], horn)
    both(parts, "FrontLeg", leg, (9, -6, 28))
    leg = {}
    tube(leg, [(9, 20, 25, 6.8), (14, 15, 16, 5), (13, 23, 9, 3.4), (13, 20, 3, 3.6)], scale)
    for i in (10, 13, 16):
        tube(leg, [(i, 18, 2, 1.8), (i + (i - 13) * .3, 13, 1.5, 1.3), (i + (i - 13) * .4, 10, .8, .8)], claws(15))
    both(parts, "BackLeg", leg, (9, 20, 25))
    tail = {}
    tube(tail, [(0, 27, 24, 7), (2, 37, 16, 5.4), (6, 46, 9, 4), (4, 55, 5, 3), (-3, 62, 5, 2.2), (-8, 66, 8, 1.4)], scale)
    for j, k, i, h in ((33, 26, 1, 6), (41, 18, 4, 5), (49, 12, 6, 4)):
        tube(tail, [(i, j, k - 3, 1.8), (i, j + 3, k + h - 2, .9)], horn)
    for s in (-1, 1):  # blade at the tip
        tube(tail, [(-8, 66, 8, 1.6), (-8 + s * 5, 66, 12, 1.2), (-9 + s * 3, 70, 17, .8)], horn)
    parts["Tail"] = (tail, (0, 27, 24))
    return parts


ROLES = [("MechaKolos", mecha_kolos, VOXEL), ("VolcanoDragon", volcano_dragon, VOXEL)]
