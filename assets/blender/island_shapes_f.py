# The lobby island, block 6: things along the coast (the ground itself: tools/island_ground.py).
# Rock clusters with seaweed, shells and a starfish, a tide pool, dune grass and a seaweed clump.
# Only colours of IslandC, so the texture of IslandB fits. Front is -Y, Roblox x = -i.
import math

import voxel_kit as kit
from island_shapes_a import one, patches, wave
from voxel_kit import box, ellipsoid

globals().update(kit.COLORS)

ROCK = 0.5
SMALL = 0.2


def stone(i, j, k):
    return patches(SM_STONE_LIGHT, SM_STONE, SM_STONE_DARK, .6)(i, j, k)


def boulder(vox, i, j, r, h):
    ellipsoid(vox, (i, j, 0), (r, r * .85, h), stone, keep=lambda a, b, c: c >= 0)


def wet(vox, line):
    """Below `line` the rock is wet and green: the tide reaches it."""
    for (i, j, k), c in list(vox.items()):
        if k <= line and wave(i * 2, j * 2, k) > -.4:
            vox[(i, j, k)] = SM_MOSS_DARK if (i + j + k) % 3 else SM_MOSS


def shore_rocks(seed):
    vox = {}
    spots = [(0, 0, 4.5, 5), (5, 2, 3, 3.5), (-4, 3, 2.6, 2.6), (2, -4, 2.2, 2)]
    for n, (i, j, r, h) in enumerate(spots):
        a = seed * 1.7 + n
        boulder(vox, round(i * math.cos(a) - j * math.sin(a)), round(i * math.sin(a) + j * math.cos(a)), r, h)
    wet(vox, 1)
    for n in range(6):  # barnacles
        a = n * 1.1 + seed
        i, j = round(math.cos(a) * 4.5), round(math.sin(a) * 4)
        if (i, j, 1) in vox:
            vox[(i, j, 2)] = IL_WHITE
    return one(vox)


def shells():
    vox = {}
    for n, (i, j) in enumerate(((0, 0), (6, 3), (-5, 4), (3, -6), (-7, -3), (9, -2), (-2, 8))):
        colour = (IL_WHITE, IL_PINK, IL_SHADE, IB_SAIL)[n % 4]
        box(vox, i, i + 1, j, j, 0, 0, colour)
        vox[(i, j + 1, 0)] = colour
        if n % 2:
            vox[(i, j, 1)] = colour
    for d in range(1, 4):  # a starfish
        for di, dj in ((d, 0), (-d, 0), (0, d), (0, -d)):
            vox[(-3 + di, -8 + dj, 0)] = IB_ORANGE if d < 3 else IB_ORANGE_DARK
    vox[(-3, -8, 0)] = IB_ORANGE
    vox[(-3, -8, 1)] = IB_ORANGE_DARK
    return one(vox)


def tide_pool():
    vox = {}
    for i in range(-14, 14):
        for j in range(-11, 11):
            d = math.hypot((i + .5) / 13, (j + .5) / 10)
            if d < .72:
                vox[(i, j, 0)] = SM_WATER if wave(i, j, 0) < .8 else SM_WATER_LIGHT
            elif d < 1:
                h = 1 + (1 if wave(i, j, 3) > .2 else 0)
                for k in range(0, h + 1):
                    vox[(i, j, k)] = stone(i, j, k) if k == h or wave(i, j, k) < .6 else SM_MOSS
    for d in range(1, 3):  # a starfish on the edge
        for di, dj in ((d, 0), (-d, 0), (0, d), (0, -d)):
            vox[(9 + di, -6 + dj, 3)] = IB_ORANGE
    for i, j in ((-6, 3), (-5, 2), (4, 4), (5, 3), (-2, -4)):  # weed in the water
        vox[(i, j, 1)] = IL_LEAF_DARK
    return one(vox)


def dune_grass():
    vox = {}
    for n in range(11):
        a = n * 2.4
        i, j = round(math.cos(a) * (n % 4) * 1.6), round(math.sin(a) * (n % 4) * 1.6)
        h = 6 + (n * 5) % 7
        for k in range(h):
            lean = round(k * k * .02 * (1 if n % 2 else -1))
            vox[(i + lean, j, k)] = IL_DRY_LIGHT if k > h - 3 else (IL_DRY if k > 2 else IL_LEAF_DARK)
    return one(vox)


def seaweed():
    vox = {}
    for n in range(9):
        a = n * 2.1
        i, j = round(math.cos(a) * (2 + n % 3) * 1.3), round(math.sin(a) * (2 + n % 3))
        for k in range(1 + n % 2):
            box(vox, i, i + 1, j, j, k, k, SM_MOSS_DARK if (i + n) % 2 else IL_LEAF_DARK)
        vox[(i + 2, j, 0)] = SM_MOSS
    return one(vox)


ROLES = [
    ("ShoreRocks", lambda: shore_rocks(0), ROCK), ("ShoreRocksB", lambda: shore_rocks(3), ROCK),
    ("Shells", shells, SMALL), ("TidePool", tide_pool, SMALL * 1.5),
    ("DuneGrass", dune_grass, SMALL), ("Seaweed", seaweed, SMALL * 1.5),
]
