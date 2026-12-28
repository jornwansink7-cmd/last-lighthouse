# Set K: the door of every Defense lighthouse, the crystals that guard a boss and everything bosses let
# fall. Own palette voxel_kit.STORY_COLORS["DefenseK"]. Front is -Y, Roblox x = -i.
#   Door<Map>     origin = the bottom of the opening in the tower; the porch goes back from there (+Y).
#                 Placed by defense/client/LighthouseDoor; lengths of the porch as in DefenseMapModels.doors.
#   Crystal<Map>  Base stands still, Crystal* floats and turns (match/client/BossSourceController).
#   Fall<What>    points down; scaled to the size of the attack (match/client/BlockFxController).
import math

from defense_shapes_a import angle_of, disc, parts, polar
from island_shapes_a import wave
from voxel_kit import COLORS, box, cracks, ellipsoid, rng, speckle

globals().update(COLORS)

DOOR = 0.25
FALL = 0.2


# --- Doors ------------------------------------------------------------------------------------------
# Leaves i -10..9, k 2..36, front j -4; frame 24 wide; window above it k 39..42; steps and lamp in front.
class Style:
    def __init__(self, name):
        for part in ("P", "PD", "PL", "T", "TD", "M", "MD", "GLOW"):
            setattr(self, part, COLORS[f"K{name}_{part}"])


def side(i):
    """How far voxel i is from the middle: 0..9 on both leaves."""
    return i if i >= 0 else -i - 1


def frame(v, s, porch=0.0, arch=0):
    box(v, -12, 11, 0, 0, 0, 44, s.TD)
    for i0 in (-12, 10):  # posts with a foot and a capital
        box(v, i0, i0 + 1, -5, -1, 0, 44, lambda i, j, k: s.TD if k % 9 == 8 else s.T)
        out = -1 if i0 < 0 else 1
        for k0, k1 in ((0, 4), (35, 38)):
            box(v, min(i0, i0 + out), max(i0 + 1, i0 + 1 + out), -6, -1, k0, k1, s.TD)
    box(v, -10, 9, -5, -1, 37, 38, s.T)
    box(v, -10, 9, -2, -1, 39, 42, s.GLOW)
    for i in (-10, -6, -1, 0, 5, 9):
        box(v, i, i, -4, -1, 39, 42, s.TD)
    box(v, -14, 13, -6, -1, 43, 45, lambda i, j, k: s.TD if k == 43 else s.T)
    box(v, -15, 14, -14, -1, 0, 0, s.TD)  # two steps
    box(v, -13, 12, -10, -1, 1, 1, s.T)
    deep = round(porch * 4)
    if deep:
        for i0 in (-13, 10):
            box(v, i0, i0 + 2, 1, deep + 2, 0, 44, lambda i, j, k: s.TD if (k // 4 + (j // 6) * 2) % 5 == 0 or k % 4 == 0 else s.T)
        box(v, -14, 13, 0, deep + 3, 45, 46, s.T)
        box(v, -12, 11, 1, deep + 3, 47, 47, s.TD)


def leaves(v, fn, thick=lambda i, k: 3):
    for i in range(-10, 10):
        for k in range(2, 37):
            c = fn(i, side(i), k)
            if c is not None:
                box(v, i, i, -1 - thick(side(i), k), -1, k, k, c)
    for k in range(2, 37):  # the gap between them
        for i in (-1, 0):
            for j in range(-8, -2):
                v.pop((i, j, k), None) if i == 0 else None


def window(v, s, k0=23, k1=31, u0=3, u1=7):
    for sign in (-1, 1):
        a, b = (u0, u1) if sign > 0 else (-u1 - 1, -u0 - 1)
        box(v, a - 1, b + 1, -5, -4, k0 - 1, k1 + 1, s.MD)
        box(v, a, b, -5, -5, k0, k1, s.GLOW)
        box(v, (a + b) // 2, (a + b) // 2, -6, -5, k0, k1, s.M)
        box(v, a, b, -6, -5, (k0 + k1) // 2, (k0 + k1) // 2, s.M)


def handles(v, s, k0=13, k1=18):
    for i in (-3, 2):
        box(v, i, i, -7, -7, k0, k1, s.M)
        for k in (k0, k1):
            box(v, i, i, -7, -4, k, k, s.MD)


def hinges(v, s, levels, long=6):
    for k in levels:
        for sign in (-1, 1):
            for u in range(10 - long, 10):
                i = u if sign > 0 else -u - 1
                box(v, i, i, -5, -4, k, k + (1 if u > 10 - long else 0), s.MD if u % 3 == 0 else s.M)


def lamp(v, s, k=52):
    box(v, -1, 0, -9, -1, k + 1, k + 1, s.MD)
    box(v, -1, 0, -2, -1, k - 4, k + 1, s.MD)
    box(v, -4, 3, -13, -6, k, k, s.M)
    box(v, -3, 2, -12, -7, k + 1, k + 1, s.MD)
    box(v, -2, 1, -11, -8, k - 5, k - 1, s.GLOW)
    for i in (-3, 2):
        for j in (-12, -7):
            box(v, i, i, j, j, k - 5, k - 1, s.MD)
    box(v, -3, 2, -12, -7, k - 6, k - 6, s.M)


def door_neon():
    s, v = Style("NE"), {}
    frame(v, s, 2.2)
    leaves(v, lambda i, u, k: s.PD if k % 7 == 1 or u in (0, 9) else (s.PL if k % 7 == 0 else s.P), lambda u, k: 2 if k % 7 == 1 else 3)
    window(v, s, 25, 30)
    handles(v, s)
    for i in (-2, 1):
        box(v, i, i, -5, -5, 4, 35, KA_CYAN_GLOW)
    for sign in (-1, 1):  # arrows of light that point at the handles
        for n in range(4):
            for k in (9 + n, 9 - n):
                i = 4 + n if sign > 0 else -5 - n
                box(v, i, i, -5, -5, k, k, KA_PINK_GLOW)
    box(v, 13, 16, -5, -2, 15, 21, KA_BLACK)  # keypad
    for n in range(6):
        box(v, 13 + n % 2 * 2, 13 + n % 2 * 2, -6, -6, 16 + n // 2 * 2, 16 + n // 2 * 2, KA_CYAN_GLOW)
    box(v, -11, 10, -8, -6, 46, 51, KA_BLACK)  # the sign over the door: a lighthouse between two beams
    for i in range(-10, 10):
        for k in (46, 51):
            box(v, i, i, -9, -9, k, k, KA_PINK_GLOW)
    box(v, -1, 0, -9, -9, 47, 50, KA_CYAN_GLOW)
    for u in range(3, 9):
        for i in (u, -u - 1):
            box(v, i, i, -9, -9, 49 - (u > 5), 49 + (u > 5), KA_CYAN_GLOW)
    box(v, 15, 16, -3, -1, 0, 40, s.MD)  # a cable
    return parts(Body=v)


def door_volcano():
    s, v = Style("VO"), {}
    frame(v, s, 3.6)
    leaves(v, lambda i, u, k: s.PD if u % 3 == 2 else (s.PL if (k * 5 + u) % 17 == 0 else s.P), lambda u, k: 2 if u % 3 == 2 else 3)
    window(v, s, 24, 30)
    hinges(v, s, (5, 19, 33), 10)
    handles(v, s)
    for k in (5, 19, 33):  # rivets
        for u in (2, 5, 8):
            for i in (u, -u - 1):
                box(v, i, i, -6, -6, k, k, KA_IRON_LIGHT)
    for i0 in (-12, 10):
        for k in range(5, 36):
            if wave(i0, 0, k, .9) > .4:
                box(v, i0 + (k // 3) % 2, i0 + (k // 3) % 2, -6, -6, k, k, s.GLOW)
    for n, i in enumerate((-13, -10, -6, 5, 9, 12)):  # basalt teeth on the lintel
        box(v, i, i + 1, -6, -2, 46, 48 + n * 7 % 4, KA_BASALT if n % 2 else s.TD)
    for i, long in ((-9, 5), (-8, 3), (4, 4), (8, 6)):  # lava that drips from it
        box(v, i, i, -7, -7, 45 - long, 45, s.GLOW)
    lamp(v, s)
    return parts(Body=v)


def door_moon():
    s, v = Style("MO"), {}
    frame(v, s)

    def panel(i, u, k):
        if k < 8:
            return KA_YELLOW if (i + k) % 6 < 3 else KA_BLACK
        return s.TD if k in (8, 20, 33) or u == 9 else (s.PD if (u + k) % 11 == 0 else s.P)
    leaves(v, panel, lambda u, k: 2 if k in (8, 20, 33) else 3)
    for sign in (-1, 1):  # round windows
        for i in range(-5, 5):
            for k in range(-5, 5):
                d = math.hypot(i + .5, k + .5)
                if d < 5:
                    box(v, i + sign * 5, i + sign * 5, -5 if d > 3.2 else -4, -4, 27 + k, 27 + k, s.MD if d > 3.2 else s.GLOW)
    for sign in (-1, 1):  # the arms of the lock
        i0 = 1 if sign > 0 else -8
        box(v, i0, i0 + 6, -6, -4, 14, 15, s.M)
    box(v, -3, 2, -7, -4, 12, 17, s.MD)
    box(v, -1, 0, -8, -8, 14, 15, s.GLOW)
    for i0 in (-12, 10):
        for k in (10, 18, 26):
            box(v, i0, i0 + 1, -6, -6, k, k + 2, s.GLOW if k != 18 else KA_RED)
    box(v, -8, 7, -7, -3, 46, 48, s.T)  # beacon box
    box(v, -6, 5, -8, -8, 47, 47, KA_BLACK)
    for i in (-6, 5):
        box(v, i - 1, i + 1, -6, -4, 49, 52, KA_RED)
        box(v, i - 2, i + 2, -7, -3, 49, 49, s.MD)
    for i0 in (-17, 14):  # pipes beside the door
        box(v, i0, i0 + 1, -3, -2, 0, 38, lambda i, j, k: s.MD if k % 10 == 0 else s.M)
    return parts(Body=v)


def door_polar():
    s, v = Style("PO"), {}
    frame(v, s)
    leaves(v, lambda i, u, k: s.PD if u % 3 == 2 else (s.PL if (k * 3 + u * 5) % 19 == 0 else s.P), lambda u, k: 2 if u % 3 == 2 else 3)
    for sign in (-1, 1):  # white braces under the window
        for n in range(16):
            u = 1 + n // 2
            i = u if sign > 0 else -u - 1
            box(v, i, i, -5, -5, 4 + n, 5 + n, s.T)
        for k in (2, 20, 35):
            box(v, 0 if sign > 0 else -10, 9 if sign > 0 else -2, -5, -5, k, k + 1, s.T)
    window(v, s, 24, 31)
    handles(v, s, 10, 15)
    for n in range(40):  # a wreath over the gap
        x, y = polar(n * 9, 4.6 + (n % 3) * .5)
        i, k = math.floor(x), math.floor(y) + 28
        box(v, i, i, -8, -6, k, k, (KA_RED if n % 10 == 0 else (KA_LEAF_LIGHT if n % 3 == 0 else KA_LEAF_DARK)))
    box(v, -2, 1, -9, -7, 22, 23, KA_RED)
    for i in range(-16, 16):  # snow on the lintel, the steps and against the posts
        h = 2 + int(wave(i, 0, 0, .5) * 1.2)
        box(v, i, i, -7, 0, 46, 46 + max(0, h), KA_SNOW)
        if i % 3 == 0:
            box(v, i, i, -7, -7, 42 - (i * 7) % 4, 45, KA_ICE)
        if abs(i) > 7:
            box(v, i, i, -12 + abs(i) % 3, -6, 1, 1 + (abs(i) - 7) // 3, KA_SNOW)
    lamp(v, s, 54)
    box(v, -4, 3, -13, -6, 55, 55, KA_SNOW)
    return parts(Body=v)


def door_sea():
    s, v = Style("SE"), {}
    frame(v, s, 2.8)
    leaves(v, lambda i, u, k: s.PD if u in (0, 9) or k in (2, 3, 35, 36, 19) else (s.PL if (k + u * 3) % 23 == 0 else s.P), lambda u, k: 4 if u == 9 or k in (2, 3, 35, 36) else 3)
    for u in (9,):
        for k in range(4, 36, 4):
            for i in (u, -u - 1):
                box(v, i, i, -6, -6, k, k, s.M)
    for sign in (-1, 1):
        for i in range(-4, 4):
            for k in range(-4, 4):
                d = math.hypot(i + .5, k + .5)
                if d < 4.3:
                    box(v, i + sign * 5, i + sign * 5, -6 if d > 2.8 else -5, -5, 28 + k, 28 + k, s.M if d > 2.8 else s.GLOW)
    for i in range(-7, 7):  # the wheel that turns the lock
        for k in range(-7, 7):
            d, a = math.hypot(i + .5, k + .5), angle_of(i, k) % 60
            if 5 < d < 6.8 or d < 1.8 or d < 6 and (a < 12 or a > 48) and d > 1:
                box(v, i, i, -8, -7, 13 + k, 13 + k, s.M if d > 1.8 else s.MD)
    box(v, -1, 0, -7, -4, 12, 13, s.MD)
    for n, (i, k) in enumerate(((-12, 7), (-11, 10), (11, 5), (10, 9), (11, 30), (-12, 34), (-14, 2), (13, 1))):
        box(v, i, i + 1, -7, -6, k, k + 1, KA_CORAL if n % 2 else KA_BARNACLE)
    for i0, high in ((-16, 22), (15, 15), (17, 26)):  # seaweed
        for k in range(high):
            i = i0 + round(math.sin(k * .5) * 1.2)
            box(v, i, i, -4, -3, k, k, KA_LEAF if k % 5 else KA_LEAF_LIGHT)
    lamp(v, s)
    return parts(Body=v)


def door_desert():
    s, v = Style("DE"), {}
    frame(v, s, 3.6)
    leaves(v, lambda i, u, k: s.PD if u in (0, 9) or k in (2, 36) or k % 12 == 0 else (s.PL if (u + k) % 6 == 0 or (u - k) % 6 == 0 else s.P), lambda u, k: 4 if u in (0, 9) or k % 12 == 0 else 3)
    for i in range(-9, 9):  # the golden sun across both leaves, with an eye
        for k in range(-9, 9):
            d, a = math.hypot(i + .5, k + .5), angle_of(i, k) % 30
            if d < 5 or d < 8.6 and (a < 7 or a > 23):
                box(v, i, i, -6 if d < 5 else -5, -5, 20 + k, 20 + k, s.M if d > 5 or d < 3.6 else s.MD)
    for i in range(-3, 3):
        box(v, i, i, -7, -7, 19, 20, KA_TURQUOISE if i in (-1, 0) else KA_BLACK)
    handles(v, s, 6, 10)
    window(v, s, 30, 33)
    for u in range(0, 16):  # wings over the lintel
        for i in (u, -u - 1):
            top = 52 - u // 3
            for k in range(46, top):
                box(v, i, i, -5, -3, k, k, KA_TURQUOISE if (k + u) % 4 == 0 else (KA_RED_CLAY if (k + u) % 4 == 2 else s.M))
    for i in range(-3, 3):
        for k in range(47, 53):
            if math.hypot(i + .5, k - 49.5) < 3.2:
                box(v, i, i, -7, -3, k, k, KA_RED_CLAY)
    for i0 in (-12, 10):  # signs cut into the posts
        for n in range(6):
            k = 7 + n * 5
            box(v, i0 + n % 2, i0 + n % 2, -6, -6, k, k + 2, KA_TURQUOISE if n % 2 else s.TD)
            box(v, i0, i0 + 1, -6, -6, k + 1, k + 1, s.TD)
    for i0 in (-18, 15):  # fire bowls
        box(v, i0 + 1, i0 + 1, -9, -9, 1, 9, s.MD)
        box(v, i0 - 1, i0 + 3, -11, -7, 10, 11, s.M)
        box(v, i0, i0 + 2, -10, -8, 12, 13, s.GLOW)
        box(v, i0 + 1, i0 + 1, -9, -9, 14, 16, s.GLOW)
    return parts(Body=v)


def door_ghost():
    s, v = Style("GH"), {}
    frame(v, s)
    gaps = {(3, 8), (4, 8), (3, 9), (7, 28), (7, 29), (6, 29), (7, 30), (2, 33), (2, 34), (8, 14), (8, 15)}

    def rot(i, u, k):
        if (u, k) in gaps and i > 0 or (9 - u, 38 - k) in gaps and i < 0:
            return s.GLOW if (u + k) % 2 else KA_BLACK
        return s.PD if u % 3 == 2 or (k * 7 + u * 3) % 13 == 0 else s.P
    leaves(v, rot, lambda u, k: 1 if (u + k) % 29 == 0 else (2 if u % 3 == 2 else 3))
    hinges(v, s, (6, 31), 8)
    for n in range(20):  # a board nailed across, crooked
        i, k = -10 + n, 14 + round(n * .3)
        box(v, i, i, -6, -5, k, k + 2, KA_WOOD_PALE if n % 7 else KA_WOOD_GREY)
    for i, k in ((-8, 16), (7, 20)):
        box(v, i, i, -7, -7, k, k, s.MD)
    window(v, s, 25, 30)
    for i in range(-4, 4):  # the skull on the lintel
        for k in range(46, 54):
            if math.hypot(i + .5, k - 50) < 4 and k > 47 or k <= 47 and -3 < i < 2:
                box(v, i, i, -8, -4, k, k, KA_BONE if (i + k) % 5 else KA_BONE_DARK)
    for i in (-3, -2, 1, 2):
        box(v, i, i, -9, -9, 49, 50, s.GLOW)
    for i in (-2, 0):
        box(v, i, i, -9, -8, 46, 46, KA_BLACK)
    for n in range(7):  # cobwebs in the corners
        for m in range(7 - n):
            if n in (0, 3) or m in (0, 3) or n == m:
                box(v, 9 - n, 9 - n, -6, -6, 36 - m, 36 - m, KA_WEB)
                box(v, -10 + n, -10 + n, -6, -6, 36 - m, 36 - m, KA_WEB)
    for i0, high in ((-16, 9), (14, 6)):  # candles
        box(v, i0, i0 + 1, -9, -8, 1, high, KA_BONE)
        box(v, i0, i0, -9, -9, high + 1, high + 2, s.GLOW)
    return parts(Body=v)


def door_jungle():
    s, v = Style("JU"), {}
    frame(v, s)
    leaves(v, lambda i, u, k: s.PD if u % 4 == 3 or k in (2, 36) else (s.PL if (k * 3 + u) % 14 == 0 else s.P), lambda u, k: 2 if u % 4 == 3 else 3)
    for sign in (-1, 1):  # glowing runes in stone plates
        a = 2 if sign > 0 else -9
        for k0 in (6, 24):
            box(v, a, a + 6, -5, -4, k0, k0 + 8, s.T)
            box(v, a + 1, a + 5, -6, -6, k0 + 7, k0 + 7, s.GLOW)
            box(v, a + 3, a + 3, -6, -6, k0 + 1, k0 + 7, s.GLOW)
            box(v, a + (1 if sign > 0 else 4), a + (2 if sign > 0 else 5), -6, -6, k0 + 3, k0 + 3, s.GLOW)
    handles(v, s, 16, 21)
    box(v, -9, 8, -9, -3, 46, 56, lambda i, j, k: s.TD if (i + k * 2) % 9 == 0 else s.T)  # the face of the temple
    box(v, -7, 6, -10, -9, 47, 48, s.TD)
    for i in range(-6, 6, 2):
        box(v, i, i, -10, -10, 47, 48, KA_BONE)
    for i0 in (-6, 2):
        box(v, i0, i0 + 3, -10, -10, 51, 53, s.TD)
        box(v, i0 + 1, i0 + 2, -11, -11, 51, 52, s.GLOW)
        box(v, i0, i0 + 3, -11, -10, 54, 54, s.T)
    box(v, -1, 0, -12, -9, 49, 52, s.T)
    box(v, -10, 9, -7, -4, 57, 58, KA_LEAF)
    for n, i in enumerate((-13, -11, -9, -5, 4, 7, 10, 12)):  # vines
        long = 10 + n * 7 % 17
        for m in range(long):
            x = i + round(math.sin(m * .6 + n) * .8)
            box(v, x, x, -7, -7, 45 - m, 45 - m, KA_LEAF_DARK if m % 2 else KA_LEAF)
            if m % 4 == 2:
                box(v, x - 1, x + 1, -8, -8, 45 - m, 45 - m, KA_LEAF_LIGHT)
        if n % 3 == 0:
            box(v, x, x + 1, -9, -8, 45 - long, 46 - long, KA_FLOWER)
    for p, c in list(v.items()):  # moss on the stone
        if c == s.T and wave(*p, .4) > 1.1:
            v[p] = KA_LEAF
    return parts(Body=v)


def door_cloud():
    s, v = Style("CL"), {}
    frame(v, s)

    def panel(i, u, k):
        if u in (0, 9) or k in (2, 3, 19, 20, 35, 36):
            return s.PD
        return s.M if u in (1, 8) or k in (4, 18, 21, 34) else (s.PL if (u + k) % 9 == 0 else s.P)
    leaves(v, panel, lambda u, k: 4 if u in (0, 9) or k in (2, 3, 19, 20, 35, 36) else 3)
    for sign in (-1, 1):  # suns low, windows high
        for i in range(-3, 3):
            for k in range(-3, 3):
                if math.hypot(i + .5, k + .5) < 3:
                    box(v, i + sign * 5 - (sign < 0) + (sign < 0), i + sign * 5, -5, -5, 11 + k, 11 + k, s.M)
    window(v, s, 24, 31, 4, 6)
    handles(v, s, 17, 22)
    for i0 in (-17, 13):  # marble columns
        for i in range(i0, i0 + 4):
            for k in range(1, 43):
                box(v, i, i, -8, -5, k, k, s.TD if i % 2 and 4 < k < 39 else s.T)
        for k0, k1 in ((1, 3), (40, 42)):
            box(v, i0 - 1, i0 + 4, -9, -4, k0, k1, s.M if k0 == 40 else s.T)
    for n in range(10):  # pediment
        box(v, -18 + n * 2, 17 - n * 2, -9, -2, 43 + n, 43 + n, s.T if n else s.TD)
        for i in (-18 + n * 2, -17 + n * 2, 16 - n * 2, 17 - n * 2):
            box(v, i, i, -10, -2, 43 + n, 43 + n, s.M)
    for i in range(-3, 3):
        for k in range(45, 51):
            if math.hypot(i + .5, k - 47.5) < 3:
                box(v, i, i, -11, -10, k, k, s.GLOW)
    for x, r in ((-19, 4), (18, 4), (-14, 3), (15, 3)):  # little clouds at its feet
        ellipsoid(v, (x, -12, 2), (r, 3, 3), lambda i, j, k: KA_SNOW if k > 1 else KA_CLOUD)
    return parts(Body=v)


def door_abyss():
    s, v = Style("AB"), {}
    frame(v, s, 2.8)
    leaves(v, lambda i, u, k: s.PD if (u + k // 3) % 4 == 0 or u == 9 else (s.PL if (u * 5 + k) % 21 == 0 else s.P), lambda u, k: 4 if (u + k // 3) % 4 == 0 else 3)
    for i in range(-9, 9):  # an eye across both leaves
        for k in range(-6, 6):
            x, y = i + .5, k + .5
            lid = 5.6 * (1 - (x / 9) ** 2)
            if abs(y) < lid + 1.4:
                inner = abs(y) < lid
                d = math.hypot(x, y)
                c = s.MD if not inner else (KA_BLACK if abs(x) < 1.2 and abs(y) < 3.4 else (s.GLOW if d < 4.2 else KA_EYE))
                box(v, i, i, -7 if not inner else -6, -5, 22 + k, 22 + k, c)
    handles(v, s, 6, 11)
    for sign in (-1, 1):  # arms that hold the door, out of the posts
        for m, k0 in enumerate((8, 33)):
            for n in range(12):
                u = 12 - n
                i = u if sign > 0 else -u - 1
                k = k0 + round(math.sin(n * .5) * 2) * (1 if m else -1)
                box(v, i, i, -7, -5, k, k + (2 if n < 6 else 1), s.TD if n % 3 else s.GLOW)
    for u in range(0, 15, 3):  # crown of thorns
        for i in (u, -u - 1):
            for n in range(9 - u // 3):
                box(v, i, i + (n < 3), -6 + n // 4, -4, 46 + n, 46 + n, s.MD if n < 6 - u // 3 else s.M)
    for i0 in (-17, 15):  # floating lamps on a thorn
        box(v, i0, i0 + 1, -7, -6, 0, 13, lambda i, j, k: s.MD if k % 5 else s.M)
        box(v, i0 - 1, i0 + 2, -8, -5, 16, 19, s.GLOW)
        box(v, i0, i0 + 1, -7, -6, 20, 21, s.M)
    return parts(Body=v)


# --- Crystals: base 0..1.5 studs, the crystal from 1.75 to 10 studs (voxel 0.25) ----------------------------
def prism(v, x, y, z0, z1, wide, count, fn, tip0=0.25, tip1=0.35, lean=(0, 0), turn=0):
    """A crystal with `count` flat sides, pointed at both ends (tip = share of the height)."""
    step = 360 / count
    for k in range(z0, z1):
        t = (k + .5 - z0) / (z1 - z0)
        r = wide * min(1, .16 + t / tip0 * .84 if tip0 else 1, .12 + (1 - t) / tip1 * .88)
        cx, cy = x + lean[0] * t, y + lean[1] * t
        n = math.ceil(r) + 2
        for i in range(math.floor(cx) - n, math.floor(cx) + n):
            for j in range(math.floor(cy) - n, math.floor(cy) + n):
                dx, dy = i + .5 - cx, j + .5 - cy
                a = (math.degrees(math.atan2(dy, dx)) + turn) % 360
                off = a % step - step / 2
                if math.hypot(dx, dy) * math.cos(math.radians(off)) <= r:
                    v[(i, j, k)] = fn(int(a // step), abs(off) / (step / 2), t)


def facets(dark, mid, light, glow=None):
    """A shade per side, other shades on the two points; one slanting vein per side glows."""
    def fn(face, off, t):
        if glow is not None and abs(t - .3 - .09 * (face * 3 % 5) - off * .16) < .03:
            return glow
        if off > .86:
            return light
        return (dark, mid, light)[(face * 2 + (0 if t < .3 else (1 if t < .68 else 2))) % 3]
    return fn


def rocks(v, radius, dark, mid, light, high=5):
    for i in range(-radius - 1, radius + 1):
        for j in range(-radius - 1, radius + 1):
            d = math.hypot(i + .5, j + .5) + wave(i, j, 0, .7) * .9
            h = high if d < radius * .55 else (high - 2 if d < radius * .8 else 2)
            if d < radius:
                box(v, i, i, j, j, 0, h, lambda a, b, k: light if k == h and (a + b) % 3 else (dark if k < 2 else mid))


def crystal_neon():
    base, c = {}, {}
    disc(base, 0, 2, 13, lambda i, j, k: KA_STEEL_DARK if angle_of(i, j) % 45 < 4 or k == 0 else KA_STEEL)
    disc(base, 3, 5, 9, lambda i, j, k: KA_STEEL_LIGHT if k == 5 else KA_STEEL_DARK, 5)
    disc(base, 3, 3, 5, lambda i, j, k: KA_CYAN_GLOW)
    for n in range(4):  # claws round it
        for m in range(14):
            x, y = polar(n * 90 + 45, 11 - (m / 13) ** 2 * 2.5)
            box(base, math.floor(x) - 1, math.floor(x), math.floor(y) - 1, math.floor(y), 3 + m, 3 + m, KA_CYAN_GLOW if m in (12, 13) else (KA_STEEL if m % 4 else KA_STEEL_LIGHT))
    fn = facets(KC_NEON_DARK, KC_NEON, KC_NEON_LIGHT, KA_CYAN_GLOW)
    prism(c, 0, 0, 7, 40, 6.6, 6, fn, .3, .3)
    for k0 in (17, 28):  # rings of the power station
        disc(c, k0, k0 + 1, 8.6, lambda i, j, k: KA_PINK_GLOW if angle_of(i, j) % 60 < 14 else KA_STEEL_DARK, 6.6)
    return parts(Base=base, Crystal=c)


def crystal_moon():
    base, c = {}, {}
    rocks(base, 13, KA_MOON_DARK, KA_MOON, KA_MOON_LIGHT)
    fn = facets(KC_MOON_DARK, KC_MOON, KC_MOON_LIGHT, KA_ALIEN_GLOW)
    plain = facets(KC_MOON_DARK, KC_MOON, KC_MOON_LIGHT)
    for n in range(5):
        x, y = polar(n * 72 + 20, 9)
        prism(base, x, y, 2, 11 + n * 3 % 5, 2.4, 5, plain, 0, .5, (x * .3, y * .3), n * 30)
    prism(c, 0, 0, 7, 40, 5.4, 5, fn, .25, .4)
    for n in range(4):  # smaller ones that grow out of it
        x, y = polar(n * 90, 3.6)
        prism(c, x, y, 13 + n * 2, 27 + n * 2, 2.6, 5, plain, .3, .5, (x * 1.3, y * 1.3), n * 20)
    return parts(Base=base, Crystal=c)


def crystal_jungle():
    base, c = {}, {}
    rocks(base, 13, KA_MOSS_STONE_DARK, KA_MOSS_STONE, KA_LEAF)
    for n in range(7):  # leaves folded open round it
        for m in range(15):
            t = m / 14
            x, y = polar(n * 360 / 7, 6 + t * 9)
            z = 4 + math.sin(t * 2.6) * 7
            wide = 2 if .15 < t < .75 else 1
            box(base, math.floor(x) - wide, math.floor(x) + wide - 1, math.floor(y) - wide, math.floor(y) + wide - 1, int(z), int(z), KA_LEAF_LIGHT if m % 4 == 0 else (KA_LEAF_DARK if m > 11 else KA_LEAF))
    fn = facets(KC_JUNGLE_DARK, KC_JUNGLE, KC_JUNGLE_LIGHT, KA_FLOWER_GLOW)
    plain = facets(KC_JUNGLE_DARK, KC_JUNGLE, KC_JUNGLE_LIGHT)
    prism(c, 0, 0, 7, 38, 6, 7, fn, .4, .5)
    for n in range(5):  # petals of crystal
        x, y = polar(n * 72 + 10, 5)
        prism(c, x, y, 11, 27, 2.4, 4, plain, .3, .6, (x * .8, y * .8), n * 25)
    for m in range(70):  # a vine that winds up
        x, y = polar(m * 13, 6.6 - max(0, m - 35) * .1)
        box(c, math.floor(x), math.floor(x), math.floor(y), math.floor(y), 10 + m * 22 // 70, 11 + m * 22 // 70, KA_LEAF_DARK if m % 5 else KA_LEAF_LIGHT)
    return parts(Base=base, Crystal=c)


# --- What falls (voxel 0.2; every model is scaled to the size in the attack) ----------------------------------
def lump(r, dark, mid, light, dents=7, seed=0, glow=None):
    """A rough boulder: a ball with flat sides cut off and dents in it."""
    v = {}
    cuts = []
    for n in range(dents):  # directions spread over the ball
        z = 1 - 2 * (n + .5) / dents
        x, y = polar(n * 137.5 + seed * 40, math.sqrt(1 - z * z))
        cuts.append((x, y, z, r * (.72 + .16 * ((n * 5 + seed) % 4) / 3)))
    for i in range(-r - 1, r + 1):
        for j in range(-r - 1, r + 1):
            for k in range(0, 2 * r + 1):
                x, y, z = i + .5, j + .5, k + .5 - r
                if math.sqrt(x * x + y * y + z * z) + wave(i + seed, j, k, .8) * .35 > r:
                    continue
                side = max(cuts, key=lambda c: x * c[0] + y * c[1] + z * c[2] - c[3])
                over = x * side[0] + y * side[1] + z * side[2] - side[3]
                if over > 0:
                    continue
                shade = side[2] + side[0] * .3
                v[(i, j, k)] = light if shade > .45 else (dark if shade < -.35 or wave(i, j + seed, k, .6) > 1.2 else mid)
    if glow is not None:
        cracks(v, glow, 10, 14)
    return v


def fall_rocket():
    v = {}
    for k in range(4, 27):
        r = 4 if k > 9 else 1.2 + (k - 4) * .5
        disc(v, k, k, r, lambda i, j, kk: KA_RED if kk < 9 or kk in (20, 21) else (KA_STEEL_LIGHT if i < -1 else KA_STEEL))
    disc(v, 27, 29, 3, lambda i, j, k: KA_STEEL_DARK)
    disc(v, 30, 31, 2.4, lambda i, j, k: KA_FIRE_GLOW)
    box(v, -1, 0, -1, 0, 0, 3, KA_YELLOW)
    for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):  # fins
        for n in range(4):
            for k in range(20 + n * 2, 31):
                i, j = (a * (4 + n) - (a < 0), b * (4 + n) - (b < 0))
                box(v, i - (a == 0), i, j - (b == 0), j, k, k, KA_STEEL_DARK if n < 3 else KA_YELLOW)
    for i in (-1, 0):
        box(v, i, i, -5, -5, 13, 17, KA_BLACK if i else KA_YELLOW)
    return parts(Body=v)


def fall_cannonball():
    v = {}
    ellipsoid(v, (0, 0, 8), (8, 8, 8), lambda i, j, k: KA_IRON_LIGHT if i < -3 and k > 10 and j < 0 else (KA_BLACK if k < 5 else KA_IRON))
    disc(v, 7, 8, 8.6, lambda i, j, k: KA_IRON_LIGHT if angle_of(i, j) % 30 < 8 else KA_IRON, 6)
    cracks(v, KA_GHOST_GLOW, 6, 10)
    return parts(Body=v)


def fall_rubble():
    v = {}
    box(v, -8, 5, -5, 4, 3, 10, lambda i, j, k: KA_MORTAR if k in (3, 6, 9) or (i + (k // 3) * 2) % 5 == 0 else (KA_BRICK_LIGHT if (i * 3 + k) % 7 == 0 else KA_BRICK))
    box(v, -5, 8, -6, 5, 0, 5, lambda i, j, k: KA_CONCRETE_DARK if wave(i, j, k, .7) > .8 else KA_CONCRETE)
    box(v, -3, 3, -3, 3, 11, 14, KA_CONCRETE)
    for i, j in ((-7, -2), (-1, 2), (5, 0)):  # bent iron
        box(v, i, i, j, j, 11, 15, KA_RUST)
        box(v, i, i + 2, j, j, 16, 16, KA_RUST)
    return parts(Body=v)


def fall_barrel():
    v = {}
    disc(v, 0, 19, lambda k: 7.4 if k in (0, 6, 7, 13, 14, 19) else 6.8, lambda i, j, k: KA_STEEL_DARK if k in (0, 19) else (KA_YELLOW_DARK if k in (6, 7, 13, 14) else KA_YELLOW))
    for j in (-1, 1):  # a warning triangle on both sides
        for n in range(6):
            for i in range(-n // 2 - 1, n // 2 + 1):
                y = -8 if j < 0 else 7
                box(v, i, i, y, y, 12 - n, 12 - n, KA_BLACK)
    disc(v, 20, 20, 4, lambda i, j, k: KA_TOXIC_GLOW)
    for n in range(5):
        x, y = polar(n * 72, 7.2)
        box(v, math.floor(x), math.floor(x), math.floor(y), math.floor(y), 13 - n * 5 % 9, 19, KA_TOXIC_GLOW)
    return parts(Body=v)


def fall_grenade():
    v = {}
    ellipsoid(v, (0, 0, 7), (6, 6, 7.4), lambda i, j, k: KA_ARMY_DARK if k % 4 == 0 or int(angle_of(i, j)) % 45 < 9 else KA_ARMY)
    disc(v, 13, 16, 2.6, lambda i, j, k: KA_STEEL_DARK)
    box(v, -2, 5, -1, 0, 17, 17, KA_STEEL)
    for n in range(8):
        box(v, 5 + n // 5, 5 + n // 5, -1, 0, 16 - n, 16 - n, KA_STEEL)
    for i, k in ((-5, 15), (-6, 16), (-6, 17), (-5, 18), (-4, 18), (-3, 17), (-4, 15)):
        box(v, i, i, 0, 0, k, k, KA_YELLOW)
    box(v, -1, 0, -7, -6, 7, 8, KA_FIRE_GLOW)
    return parts(Body=v)


def fall_lava():
    return parts(Body=lump(9, KA_BASALT_DARK, KA_BASALT, KA_BASALT_LIGHT, 12, 1, KA_LAVA_GLOW))


def fall_moonrock():
    v = lump(9, KA_MOON_DARK, KA_MOON, KA_MOON_LIGHT, 14, 3)
    for n in range(7):  # craters: rings with a dark middle
        a, z = n * 137, 4 + n * 7 % 11
        x, y = polar(a, 8)
        for p in list(v):
            d = math.dist((p[0] + .5, p[1] + .5, p[2] + .5), (x, y, z))
            if d < 2:
                del v[p]
            elif d < 3.2:
                v[p] = KA_MOON_DARK
    return parts(Body=v)


def fall_icicle():
    v = {}
    fn = lambda face, off, t: KA_ICE_LIGHT if off > .75 else (KA_ICE_DARK if (face + int(t * 5)) % 3 == 0 else KA_ICE)
    prism(v, 0, 0, 0, 34, 5, 6, fn, .75, .06)
    for n in range(5):
        x, y = polar(n * 72, 3.6)
        prism(v, x, y, 12 + n * 3 % 7, 33, 2.4, 5, fn, .8, .1)
    disc(v, 32, 35, 6, lambda i, j, k: KA_SNOW if k > 32 else KA_ICE_LIGHT)
    return parts(Body=v)


def fall_snowball():
    v = lump(10, KA_SNOW_DARK, KA_SNOW, KA_SNOW, 26, 2)
    for n in range(5):  # stones and branches stuck in it
        x, y = polar(n * 72 + 10, 8.6)
        z = 5 + n * 5 % 11
        box(v, math.floor(x) - 1, math.floor(x) + 1, math.floor(y) - 1, math.floor(y) + 1, z, z + 1, KA_WOOD_GREY if n % 2 else KA_CONCRETE_DARK)
    return parts(Body=v)


def fall_coral():
    v = lump(6, KA_SEA_STONE, KA_BARNACLE, KA_BARNACLE, 5, 4)
    for n in range(9):  # branches out of the stone
        a, up = n * 40, (n % 3) * 3
        for m in range(11):
            x, y = polar(a + m * 2, 3 + m * .7)
            z = 6 + up + m * .7
            box(v, math.floor(x) - (m < 6), math.floor(x), math.floor(y) - (m < 6), math.floor(y), int(z), int(z) + 1, KA_CORAL_LIGHT if m > 8 else (KA_CORAL if n % 2 else KA_CORAL_DARK))
    return parts(Body=v)


def fall_sandblock():
    v = {}
    box(v, -8, 7, -8, 7, 0, 15, lambda i, j, k: KA_SAND_DARK if i in (-8, 7) and j in (-8, 7) or k in (0, 15) and (i in (-8, 7) or j in (-8, 7)) else (KA_SAND_LIGHT if wave(i, j, k, .6) > .8 else KA_SAND))
    eye = ("..######..", ".#..##..#.", "#...##...#", ".#..##..#.", "..######..", "...#...#..", "..##....#.")
    for row, line in enumerate(eye):
        for n, c in enumerate(line):
            if c == "#":
                for p in ((n - 5, -8, 11 - row), (4 - n, 7, 11 - row), (-8, 4 - n, 11 - row), (7, n - 5, 11 - row)):
                    v[p] = KA_TURQUOISE if row < 5 else KA_GOLD
    for p in ((-8, -8, 15), (-7, -8, 15), (-8, -7, 15), (7, 7, 0), (6, 7, 0), (7, 7, 1), (-8, -8, 14), (7, -8, 15), (-8, 7, 0)):
        v.pop(p, None)  # chipped
    return parts(Body=v)


def fall_tombstone():
    v = {}
    for k in range(0, 24):
        w = 7 if k < 17 else math.sqrt(max(0, 49 - (k - 17) ** 2))
        box(v, -round(w), round(w) - 1, -2, 2, k, k, lambda i, j, kk: KA_GRAVE_LIGHT if j == -2 and abs(i + .5) > 5 else (KA_GRAVE_DARK if wave(i, j, kk, .6) > .8 else KA_GRAVE))
    for y in (-3, 3):
        box(v, -1, 0, y, y, 9, 19, KA_BONE_DARK)
        box(v, -4, 3, y, y, 14, 15, KA_BONE_DARK)
    box(v, -8, 7, -3, 3, 0, 2, KA_GRAVE_DARK)
    for i, k in ((-6, 3), (-5, 4), (-6, 5), (5, 3), (4, 17), (5, 16), (-3, 23), (2, 23)):
        box(v, i, i + 1, -3, 0, k, k, KA_LEAF)
    cracks(v, KA_BLACK, 2, 12)
    return parts(Body=v)


def fall_temple():
    v = {}
    box(v, -7, 6, -6, 6, 0, 15, lambda i, j, k: KA_MOSS_STONE_DARK if k in (0, 15) or i in (-7, 6) and j in (-6, 6) else KA_MOSS_STONE)
    for y, s in ((-7, -1), (7, 1)):  # an angry face on both sides
        for i0 in (-6, 1):
            box(v, i0, i0 + 4, y, y, 9, 11, KA_MOSS_STONE_DARK)
            box(v, i0 + 1, i0 + 2, y + s, y + s, 9, 10, KA_RUNE_GLOW)
            box(v, i0, i0 + 4, y, y + (s > 0), 12, 12, KA_MOSS_STONE)
        box(v, -1, 0, min(y, y + s), max(y, y + s), 6, 9, KA_MOSS_STONE)
        box(v, -5, 4, y, y, 2, 4, KA_MOSS_STONE_DARK)
        for i in (-5, -2, 1, 4):
            box(v, i, i, y + s, y + s, 3, 4, KA_BONE)
    for p, c in list(v.items()):
        if c == KA_MOSS_STONE and (p[2] > 12 or wave(*p, .5) > 1) and wave(p[0], p[1], 3, .7) > -.2:
            v[p] = KA_LEAF if (p[0] + p[1]) % 3 else KA_LEAF_LIGHT
    return parts(Body=v)


def fall_bolt():
    v, x = {}, 0
    for k in range(0, 44):
        x += .8 if (k // 9) % 2 else -.8
        r = 1 if k < 9 else (2 if k < 26 else 3)
        i = round(x)
        box(v, i - r, i + r - 1, -r, r - 1, k, k, KA_BOLT_GLOW)
        if k > 5:
            box(v, i - r + 1, i + r - 2, -r - 1, r, k, k, KA_BOLT)
    return parts(Body=v)


def fall_void():
    v = {}
    prism(v, 0, 0, 0, 32, 5.4, 5, facets(KC_VOID_DARK, KC_VOID, KC_VOID_LIGHT, KA_VOID_GLOW), .6, .3)
    for n in range(4):
        x, y = polar(n * 90 + 20, 4)
        prism(v, x, y, 14, 30, 2, 4, facets(KC_VOID_DARK, KC_VOID, KC_VOID_LIGHT), .3, .5, (x * .8, y * .8))
    return parts(Body=v)


def fall_spark():
    v = {}
    prism(v, 0, 0, 0, 26, 4.4, 4, facets(KC_NEON_DARK, KC_NEON, KC_NEON_LIGHT, KA_CYAN_GLOW), .6, .35)
    for n in range(3):  # bolts that jump off it
        for m in range(9):
            x, y = polar(n * 120 + (m // 3) * 25, 4 + m * .5)
            box(v, math.floor(x), math.floor(x), math.floor(y), math.floor(y), 8 + n * 4 + m, 9 + n * 4 + m, KA_CYAN_GLOW)
    return parts(Body=v)


def fall_mirror():
    v = {}
    for k in range(0, 28):  # a splinter of a mirror: thin, with a silver edge
        w = 6 * min(1, k / 18, (30 - k) / 6)
        lean = round(math.sin(k * .3) * 1.2)
        a, b = -round(w * .8) + lean, round(w) + lean
        for i in range(a, b + 1):
            edge = i in (a, b)
            box(v, i, i, -2 if edge else -1, 1 if edge else 0, k, k, KA_STEEL_LIGHT if edge else (KA_GHOST_GLOW if (i + k) % 9 < 2 else KA_MIRROR))
    return parts(Body=v)


def fall_bubble():
    v = {}
    ellipsoid(v, (0, 0, 8), (8, 8, 8), lambda i, j, k: KA_POISON_LIGHT if i < -2 and k > 10 else (KA_POISON_DARK if k < 4 else KA_POISON))
    for n in range(9):
        x, y = polar(n * 137, 7)
        z = 3 + n * 5 % 11
        ellipsoid(v, (x, y, z), (2.2, 2.2, 2.2), lambda i, j, k: KA_TOXIC_GLOW)
    return parts(Body=v)


def fall_seed():
    v = {}
    ellipsoid(v, (0, 0, 10), (6.5, 6.5, 10), lambda i, j, k: KA_SEED_DARK if int(angle_of(i, j)) % 40 < 10 else (KA_SEED_LIGHT if k > 12 else KA_SEED))
    for ring in range(3):  # thorns
        for n in range(6):
            x, y = polar(n * 60 + ring * 30, 6.4)
            for m in range(4):
                a, b = x * (1 + m * .16), y * (1 + m * .16)
                box(v, math.floor(a), math.floor(a), math.floor(b), math.floor(b), 6 + ring * 4, 6 + ring * 4 + (m < 2), KA_BONE if m > 1 else KA_SEED_DARK)
    for n in range(5):  # leaves at the top
        for m in range(7):
            x, y = polar(n * 72, 1 + m)
            box(v, math.floor(x) - 1, math.floor(x), math.floor(y) - 1, math.floor(y), 19 + (m < 4) * m - (m >= 4) * (m - 6), 19 + (m < 4) * m - (m >= 4) * (m - 6), KA_LEAF_LIGHT if m > 4 else KA_LEAF)
    for n in range(4):
        box(v, -4 + n * 2, -4 + n * 2, -7, -6, 9 + n % 2, 10 + n % 2, KA_FLOWER_GLOW)
    return parts(Body=v)


def fall_hail():
    v = {}
    fn = lambda face, off, t: KA_ICE_LIGHT if off > .8 or t > .8 else (KA_ICE_DARK if (face + int(t * 4)) % 3 == 0 else KA_ICE)
    prism(v, 0, 0, 0, 17, 8.4, 6, fn, .4, .4)
    prism(v, 0, 0, 2, 15, 8.8, 5, fn, .3, .5, turn=20)
    speckle(v, KA_SNOW, .12)
    return parts(Body=v)


def fall_battery():
    v = {}
    disc(v, 0, 19, lambda k: 6.6 if k in (0, 1, 18, 19) else 6, lambda i, j, k: KA_STEEL_LIGHT if k in (0, 1, 18, 19) else (KA_YELLOW if k > 12 else (KA_BLACK if k != 12 else KA_CYAN_GLOW)))
    disc(v, 20, 22, 2.6, lambda i, j, k: KA_STEEL)
    for y in (-7, 6):  # a bolt on both sides
        for i, k in ((1, 11), (0, 10), (0, 9), (-1, 8), (-2, 7), (-1, 7), (0, 7), (1, 7), (1, 6), (0, 5), (-1, 4), (-1, 3)):
            v[(i, y, k)] = v[(i - 1, y, k)] = KA_CYAN_GLOW
    return parts(Body=v)


def fall_coffin():
    v = {}
    for k in range(0, 28):
        w = 4 + round(3 * (k / 19 if k < 19 else (28 - k) / 9 * .7 + .3))
        box(v, -w, w - 1, -4, 3, k, k, lambda i, j, kk, w=w: KA_IRON if i in (-w, w - 1) and kk % 6 == 0 else (KD_PLANK_DARK if (i + 40) % 4 == 0 or i in (-w, w - 1) else KD_PLANK))
        box(v, -w + 1, w - 2, -5, -5, k, k, lambda i, j, kk: KD_PLANK_DARK if (i + 40) % 3 == 0 else KD_PLANK)
    box(v, -1, 0, -6, -6, 8, 23, KA_GOLD)
    box(v, -4, 3, -6, -6, 17, 18, KA_GOLD)
    for i, k in ((-5, 14), (4, 10), (3, 24), (-4, 5)):  # light through the holes
        box(v, i, i, -6, -6, k, k + 1, KA_GHOST_GLOW)
    return parts(Body=v)


def fall_trunk():
    v = {}
    disc(v, 0, 33, lambda k: 5 + max(0, 5 - k) * .5, lambda i, j, k: KD_PLANK if k in (0, 33) and math.hypot(i, j) < 4 else (KA_LEAF if wave(i, j, k, .4) > 1.1 else (KD_BARK_DARK if int(angle_of(i, j)) % 36 < 10 else KD_BARK)))
    for n in range(6):  # roots
        x, y = polar(n * 60, 1)
        for m in range(7):
            a, b = math.floor(x * (5 + m)), math.floor(y * (5 + m))
            box(v, a - 1, a, b - 1, b, max(0, 5 - m), max(0, 6 - m), KD_BARK_DARK)
    for n in range(3):  # broken branches with leaves
        x, y = polar(n * 120 + 30, 1)
        z = 14 + n * 6
        for m in range(8):
            a, b = math.floor(x * (4 + m)), math.floor(y * (4 + m))
            box(v, a - 1, a, b - 1, b, z + m // 2, z + 1 + m // 2, KD_BARK)
        ellipsoid(v, (a, b, z + 5), (4, 4, 3), lambda i, j, k: KA_LEAF_LIGHT if k > z + 5 else KA_LEAF_DARK)
    return parts(Body=v)


ROLES = [
    ("DoorNeon", door_neon, DOOR), ("DoorVolcano", door_volcano, DOOR), ("DoorMoon", door_moon, DOOR), ("DoorPolar", door_polar, DOOR), ("DoorSea", door_sea, DOOR),
    ("DoorDesert", door_desert, DOOR), ("DoorGhost", door_ghost, DOOR), ("DoorJungle", door_jungle, DOOR), ("DoorCloud", door_cloud, DOOR), ("DoorAbyss", door_abyss, DOOR),
    ("CrystalNeon", crystal_neon, DOOR), ("CrystalMoon", crystal_moon, DOOR), ("CrystalJungle", crystal_jungle, DOOR),
    ("FallRocket", fall_rocket, FALL), ("FallCannonball", fall_cannonball, FALL), ("FallRubble", fall_rubble, FALL), ("FallBarrel", fall_barrel, FALL), ("FallGrenade", fall_grenade, FALL),
    ("FallLava", fall_lava, FALL), ("FallMoonRock", fall_moonrock, FALL), ("FallIcicle", fall_icicle, FALL), ("FallSnowball", fall_snowball, FALL), ("FallCoral", fall_coral, FALL),
    ("FallSandBlock", fall_sandblock, FALL), ("FallTombstone", fall_tombstone, FALL), ("FallTemple", fall_temple, FALL), ("FallBolt", fall_bolt, FALL), ("FallVoid", fall_void, FALL),
    ("FallSpark", fall_spark, FALL), ("FallMirror", fall_mirror, FALL), ("FallBubble", fall_bubble, FALL), ("FallSeed", fall_seed, FALL), ("FallHail", fall_hail, FALL), ("FallBattery", fall_battery, FALL), ("FallCoffin", fall_coffin, FALL), ("FallTrunk", fall_trunk, FALL),
]
