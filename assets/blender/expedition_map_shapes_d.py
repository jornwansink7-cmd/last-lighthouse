# Schrootexpeditie, set ExpMapD: what was still built from blocks on the three maps. Own palette
# voxel_kit.STORY_COLORS["ExpMapD"]. Feet at the lowest voxel, front -Y.
import math

from defense_shapes_a import parts
from island_shapes_a import wave
from voxel_kit import COLORS, box, ellipsoid

globals().update(COLORS)


def jetty():
    """10 x 26 studs, 1 thick, voxel 0.25: tarred boards, tyres along the side, a crate rim."""
    v = {}
    for i0 in (-18, -2, 14):
        box(v, i0, i0 + 3, -52, 51, 0, 1, XD_WOOD_DARK)
    for n in range(26):
        j = -52 + n * 4
        a, b = (n * 7) % 3 // 2, (n * 5) % 4 // 3
        if n == 17:
            box(v, -20, 3, j, j + 2, 2, 3, XD_WOOD)  # a broken board
            continue
        box(v, -20 - a, 19 + b, j, j + 2, 2, 3, lambda i, jj, k: XD_MOSS if wave(i, jj, 0) > 1.8 else (XD_WOOD_DARK if n % 5 == 2 or wave(i * .4, n * 2, 0) < -1.2 else (XD_WOOD_LIGHT if n % 4 == 1 else XD_WOOD)))
        for i in (-17, 16):
            v[(i, j + 1, 3)] = XD_IRON
    for i0 in (-20, 18):  # a low rim with yellow stripes
        box(v, i0, i0 + 1, -52, 51, 4, 4, lambda i, j, k: XD_YELLOW if (j // 5) % 2 else XD_IRON)
    for s in (-1, 1):
        for j0 in (-34, -8, 18, 40):  # tyres
            for j in range(-5, 5):
                for k in range(-5, 5):
                    d = math.hypot(j + .5, k + .5)
                    if 2.4 < d < 5 and k + 1 >= -5:
                        i = 20 if s > 0 else -23
                        box(v, i, i + 2, j0 + j, j0 + j, k + 1, k + 1, XD_RUBBER)
    return parts(Body={(i, j, k + 4): c for (i, j, k), c in v.items()})


def jetty_pile():
    """0.9 wide; the map stretches it to the height of its part. Voxel 0.25, 6 high."""
    v = {}
    box(v, -2, 1, -2, 1, 0, 23, lambda i, j, k: XD_WEED if k < 13 and wave(i, j, k) > .1 else (XD_WOOD_DARK if (i + j) % 2 else XD_WOOD))
    for k in (6, 17):
        box(v, -3, 2, -3, 2, k, k, XD_IRON)
    return parts(Body=v)


def hang_lamp():
    """A factory lamp over a glowing plate of 2.6 x 0.3 x 2.6: the plate lies at its feet. Voxel 0.1."""
    v = {}
    for k in range(9):
        r = 17 - k * 1.5 if k < 7 else 6
        for i in range(-18, 18):
            for j in range(-18, 18):
                d = max(abs(i + .5), abs(j + .5), (abs(i + .5) + abs(j + .5)) * .75)
                if d < r and (k > 1 and d > r - 3 or k > 3 and d < 7 or k <= 1 and d > 14):
                    v[(i, j, k)] = XD_RUST if wave(i, j, k) > 1.6 else (XD_YELLOW if k == 1 else (XD_GREEN if k % 4 else XD_GREEN_DARK))
    box(v, -4, 3, -4, 3, 9, 13, XD_IRON)
    box(v, -5, 4, -5, 4, 12, 12, XD_IRON_LIGHT)
    for k in range(14, 27):
        box(v, -1, 0, -1, 0, k, k, XD_IRON if k % 3 else XD_IRON_LIGHT)
    return parts(Body=v)


def scum(foam):
    def make():
        """4 x 1.5 studs of dirt on the waste, 0.6 high, voxel 0.25; stretched by the map."""
        v = {}
        for i, j, r in ((-4, 0, 3.4), (1, 0, 3), (5, -1, 2.8), (-1, 1, 2.6)):
            ellipsoid(v, (i, j, 0), (r * 1.2, r * .85, 2.2), (lambda i, j, k: XD_FOAM_GLOW if wave(i, j, k) > .3 else XD_FOAM) if foam else (lambda i, j, k: XD_SLUDGE_LIGHT if k and wave(i, j, k) > .5 else XD_SLUDGE), lambda i, j, k: k >= 0)
        if foam:
            for i, j in ((-6, 1), (3, -2), (6, 1), (0, 2)):
                v[(i, j, 2)] = XD_FOAM_GLOW
        else:
            box(v, -2, 3, -1, -1, 1, 2, XD_WOOD_DARK)
            box(v, 4, 5, 0, 1, 1, 2, XD_YELLOW)
        return parts(Body=v)
    return make


ROLES = [("ExpJetty", jetty, .25), ("ExpJettyPile", jetty_pile, .25), ("HangLamp", hang_lamp, .1), ("ScumDark", scum(False), .25), ("ScumFoam", scum(True), .25)]
