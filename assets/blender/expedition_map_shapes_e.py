# Schrootexpeditie, set ExpMapE: the signal rocket that calls the boat (expedition/client/SignalRocketController).
# Colours of ExpMapA first, so the texture of ExpMapA fits; the glowing parts have no texture at all.
# Feet at the lowest voxel, front -Y.
import math

from defense_shapes_a import parts
from island_shapes_a import wave
from voxel_kit import COLORS, box

globals().update(COLORS)


def rocket():
    """1.6 wide, 5.4 high, voxel 0.2: red and cream bands, four fins, a fuse at the bottom."""
    v = {}
    for k in range(3, 27):
        r = 3.6 if k < 19 else 3.6 * (1 - ((k - 19) / 8) ** 1.6)
        for i in range(-4, 4):
            for j in range(-4, 4):
                if math.hypot(i + .5, j + .5) < max(r, .8):
                    if k >= 19:
                        c = OU_RED if k > 19 else OU_METAL_DARK
                    elif k in (3, 4):
                        c = OU_METAL_DARK
                    elif k in (10, 11, 12):
                        c = OU_YELLOW if (i + j + k) // 2 % 2 else OU_BLACK
                    else:
                        c = OU_RED_DARK if wave(i, j, k) > 1.9 else (OU_CREAM if k % 8 < 4 else OU_RED)
                    v[(i, j, k)] = c
    for d in range(4):  # fins
        for out in range(4):
            for k in range(0, 9 - out * 2):
                for w in (-1, 0):
                    p = (3 + out, w) if d == 0 else (-4 - out, w) if d == 1 else (w, 3 + out) if d == 2 else (w, -4 - out)
                    v[(p[0], p[1], k)] = OU_RED_DARK if out == 3 or k == 0 else OU_RED
    box(v, -2, 1, -2, 1, 1, 2, OU_BLACK)  # nozzle
    return parts(Body=v)


def flame():
    """The jet under the rocket, 1.6 wide, 3.6 high, pointing down; its top is at 3.6. Voxel 0.2."""
    v = {}
    for k in range(18):
        r = 4 * ((k + 1) / 18) ** .7
        for i in range(-4, 4):
            for j in range(-4, 4):
                d = math.hypot(i + .5, j + .5) + .35 * math.sin(i * 2.1 + j * 3.3 + k)
                if d < r:
                    v[(i, j, k)] = FX_WHITE_GLOW if d < r * .42 and k > 5 else (OU_LAMP_GLOW if d < r * .8 and k > 2 else OU_RED_GLOW)
    return parts(Body=v)


def star():
    """The burning flare in the sky: a hot heart with red spikes, 3 wide. Voxel 0.25."""
    v = {}
    for i in range(-6, 7):
        for j in range(-6, 7):
            for k in range(-6, 7):
                d = math.sqrt(i * i + j * j + k * k)
                spike = min(math.hypot(i, j), math.hypot(j, k), math.hypot(i, k)) < 1
                if d < 2.6:
                    v[(i, j, k + 6)] = FX_WHITE_GLOW
                elif d < 3.6 or spike and d < 6.5:
                    v[(i, j, k + 6)] = OU_RED_GLOW
    return parts(Body=v)


def parachute():
    """8 wide, 8 high, voxel 0.25: striped canopy, cords down to a hook where the flare hangs (its feet)."""
    v = {}
    for i in range(-16, 16):
        for j in range(-16, 16):
            r = math.hypot(i + .5, j + .5)
            if r > 16:
                continue
            top = math.sqrt(max(0, 1 - (r / 16.2) ** 2)) * 11
            part_no = int((math.atan2(j + .5, i + .5) + math.pi) / (math.pi / 4)) % 8
            c = OU_RED if part_no % 2 else OU_CREAM
            if part_no % 2 and wave(i, j, 0) > 1.7:
                c = OU_RED_DARK
            low = top - 1.6 if r < 14 else 0
            for k in range(int(low), int(top) + 1):
                v[(i, j, k + 21)] = c
    for d in range(8):  # cords
        a = d * math.pi / 4 + math.pi / 8
        for k in range(2, 22):
            v[(round(math.cos(a) * 15 * (k - 1) / 20 - .5), round(math.sin(a) * 15 * (k - 1) / 20 - .5), k)] = OU_BLACK
    box(v, -1, 0, -1, 0, 0, 3, OU_METAL_DARK)
    return parts(Body=v)


def spark(color):
    def make():
        """A little burning star, 0.8 wide. Voxel 0.2."""
        v = {}
        for p in ((0, 0, 0), (1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)):
            v[(p[0], p[1], p[2] + 1)] = COLORS[color]
        return parts(Body=v)
    return make


def puff():
    """Smoke, about 2 wide: lumps of blocks. Voxel 0.25."""
    v = {}
    for (x, y, z, r) in ((0, 0, 3, 3.2), (2, 1, 2, 2.3), (-2, 1, 3, 2.4), (0, -2, 2, 2.2), (0, 1, 5, 2)):
        for i in range(-6, 7):
            for j in range(-6, 7):
                for k in range(0, 9):
                    if math.sqrt((i - x) ** 2 + (j - y) ** 2 + (k - z) ** 2) < r:
                        v[(i, j, k)] = OU_METAL if k < 2 or wave(i, j, k) > 1.2 else OU_CREAM
    return parts(Body=v)


ROLES = [("SignalRocket", rocket, .2), ("SignalFlame", flame, .2), ("SignalStar", star, .25), ("SignalParachute", parachute, .25),
         ("SignalSparkRed", spark("OU_RED_GLOW"), .2), ("SignalSparkGold", spark("OU_LAMP_GLOW"), .2), ("SignalPuff", puff, .25)]
