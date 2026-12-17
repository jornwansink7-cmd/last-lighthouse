# The lobby island, block 6: things along the coast (the ground itself: tools/island_ground.py).
# Rock clusters with seaweed, shells and a starfish, a tide pool, dune grass and a seaweed clump; and the
# rubbish of the abandoned island (gone with an upgrade): an old net, rusty barrels, a heap of rubble.
# Only colours of IslandC, so the texture of IslandB fits. Front is -Y, Roblox x = -i.
import math

import voxel_kit as kit
from island_shapes_a import old_wood, one, patches, tube, wave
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



def net_pile():
    """An old fishing net in a heap, with floats and a bit of rope."""
    vox = {}
    for i in range(-9, 9):
        for j in range(-7, 7):
            d = math.hypot((i + .5) / 9, (j + .5) / 7)
            if d < 1:
                h = round((1 - d) * 4 + wave(i, j, 0) * .6)
                for k in range(0, max(1, h)):
                    if (i + j + k) % 2 == 0 or k == h - 1:
                        vox[(i, j, k)] = IL_ROPE_DARK if (i * j + k) % 3 else IL_DRY
    for n, (i, j) in enumerate(((-6, -3), (4, 4), (7, -4), (-2, 5), (1, -5))):
        box(vox, i, i + 1, j, j + 1, 0, 1, IB_ORANGE if n % 2 else IL_RED)  # floats
    tube(vox, [(8, 2, 0, .6), (14, 5, 0, .6), (16, 1, 0, .6)], lambda i, j, k: IL_ROPE)
    return one(vox)


def rusty_barrels():
    vox = {}
    rust = lambda i, j, k: SM_RUST_LIGHT if wave(i, j, k) > .9 else (SM_RUST if (i + k) % 5 else SM_IRON_DARK)
    for k in range(0, 9):  # one standing
        for i in range(-3, 3):
            for j in range(-3, 3):
                if math.hypot(i + .5, j + .5) < 3.2 and not (k > 6 and i > 0 and j > 0):
                    vox[(i - 4, j, k)] = SM_IRON_DARK if k in (1, 7) else rust(i, j, k)
    for i in range(0, 9):  # one lying on its side
        for j in range(-3, 3):
            for k in range(0, 6):
                if math.hypot(j + .5, k - 2.5) < 3.1:
                    vox[(i + 2, j + 2, k)] = SM_IRON_DARK if i in (1, 7) else rust(i, j, k)
    for i, j in ((9, -2), (10, -3), (11, -2), (10, -1)):  # a spill
        vox[(i, j, 0)] = SM_COAL
    return one(vox)


def rubble_heap():
    """Stones, broken planks and a fallen beam: what the storms left on the hill and the cliff."""
    vox = {}
    stones = patches(SM_STONE_LIGHT, SM_STONE, SM_STONE_DARK, .7)
    for n in range(9):
        a = n * 2.3
        i, j = round(math.cos(a) * (n % 4) * 2.4), round(math.sin(a) * (n % 4) * 2)
        r = 2.2 - (n % 4) * .35
        ellipsoid(vox, (i, j, 0), (r, r, r * .8), stones, keep=lambda a, b, c: c >= 0)
    tube(vox, [(-10, -4, 1, .9), (7, 3, 3, .9)], old_wood)  # a beam
    for n in range(4):
        box(vox, -6 + n * 4, -3 + n * 4, 6 - n, 6 - n, 0, 0, old_wood)
    for i, j in ((3, -6), (-5, 4), (8, -1)):
        vox[(i, j, 1)] = SM_MOSS
    return one(vox)


ROLES = [
    ("ShoreRocks", lambda: shore_rocks(0), ROCK), ("ShoreRocksB", lambda: shore_rocks(3), ROCK),
    ("Shells", shells, SMALL), ("TidePool", tide_pool, SMALL * 1.5),
    ("DuneGrass", dune_grass, SMALL), ("Seaweed", seaweed, SMALL * 1.5),
    ("NetPile", net_pile, SMALL), ("RustyBarrels", rusty_barrels, SMALL), ("RubbleHeap", rubble_heap, SMALL * 1.5),
]
