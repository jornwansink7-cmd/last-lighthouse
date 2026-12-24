# Story maps, set StoryMapB: the models of stages 6-10 (tools/story_stages_b.py). Like
# story_map_shapes_a.py: each model lies over the collision blocks of a marker in Map.Props with the
# same name, so the sizes here follow the blocks in the generator. Own palette
# voxel_kit.STORY_COLORS["StoryMapB"]. Frame: x = right, y = up, z = towards the front (studs).
import math

import voxel_kit as kit
from defense_shapes_a import FINE, parts
from island_shapes_a import wave
from story_map_shapes_a import SMALL, Grid, planks_x, planks_z
from voxel_kit import ellipsoid

globals().update(kit.COLORS)


def ring(g, vox, r, y0, y1, fn, inner=0.0, cx=0.0, cz=0.0):
    """A standing round tower or tube wall."""
    n = math.ceil(r / g.v)
    for i in range(-n, n):
        for j in range(-n, n):
            x, z = (i + .5) * g.v, (j + .5) * g.v
            if inner <= math.hypot(x, z) <= r:
                g.box(vox, cx + i * g.v, cx + (i + 1) * g.v, y0, y1, cz + j * g.v, cz + (j + 1) * g.v, fn)


def wood(i, j, k):
    return MQ_WOOD_LIGHT if wave(i, j, k // 3) > 1.3 else (MQ_WOOD_DARK if wave(i + 5, j, k // 3) < -1.2 else MQ_WOOD)


def ice(i, j, k):
    return MQ_ICE_LIGHT if wave(i, j, k) > 1 else (MQ_ICE_DARK if wave(i + 3, j, k) < -1 else MQ_ICE)


def stone(i, j, k):
    """Big cobbles with a dark seam."""
    row = k // 2
    if k % 4 == 0 or (i + (row % 2) * 2) % 5 == 0 and (j + row) % 5 == 0:
        return MQ_STONE_DARK
    return MQ_STONE_LIGHT if wave(i // 2, j // 2, row) > 1.2 else MQ_STONE


# --- Stage 6: the mine ------------------------------------------------------------------------------
def mine_entrance():
    g, vox = Grid(FINE), {}
    for s in (-1, 1):
        g.box(vox, s * 6.2 - 1, s * 6.2 + 1, 0, 12, -1.5, 1, wood)
        g.box(vox, s * 6.2 - 1.5, s * 6.2 + 1.5, 0, 1, -1.5, 1.5, MQ_STONE_DARK)
        for n in range(6):  # a brace to the beam
            x = s * (5 - n * .5)
            g.box(vox, x - .5, x + .5, 9 + n * .5, 10 + n * .5, -.5, .5, MQ_WOOD_DARK)
        g.box(vox, s * 6.2 - 1.5, s * 6.2 + 1.5, 11, 11.5, -1.5, 1.5, MQ_METAL_DARK)
    g.box(vox, -8.5, 8.5, 11.5, 13.5, -1.5, 1.5, wood)
    g.box(vox, -4.5, 4.5, 14, 16.5, .5, 1, planks_x(MQ_WOOD_LIGHT, MQ_WOOD, MQ_WOOD_DARK))
    for x in (-4, 3.5):
        g.box(vox, x, x + .5, 13.5, 14, .5, 1, MQ_METAL_DARK)
    for x, y in ((-7.5, 13.5), (6, 13.5), (-1, 13.5)):  # stones on top
        g.box(vox, x, x + 2, y, y + .5, -1, .5, MQ_ROCK)
    return parts(Body=vox)


def mine_support():
    g, vox = Grid(FINE), {}
    for s in (-1, 1):
        g.box(vox, s * 4.5 - .5, s * 4.5 + .5, 0, 11, -.5, .5, wood)
        g.box(vox, s * 4.5 - 1, s * 4.5 + 1, 0, .5, -1, 1, MQ_ROCK)
        g.box(vox, s * 4.5 - 1, s * 4.5 + 1, 10.5, 11, -1, 1, MQ_METAL_DARK)
        for n in range(4):
            x = s * (3.5 - n * .5)
            g.box(vox, x - .5, x + .5, 9 + n * .5, 9.5 + n * .5, -.5, .5, MQ_WOOD_DARK)
    g.box(vox, -5.5, 5.5, 11, 12, -.5, .5, wood)
    g.box(vox, 3, 3.5, 10, 11, 0, .5, MQ_METAL_DARK)  # the lamp
    g.box(vox, 2.5, 4, 10, 10.5, -.5, 1, MQ_METAL)
    g.box(vox, 2.5, 4, 9, 10, -.5, 1, MQ_LAMP_GLOW)
    g.box(vox, 2.5, 4, 8.5, 9, -.5, 1, MQ_METAL_DARK)
    return parts(Body=vox)


def mine_cart():
    g, vox = Grid(FINE), {}
    for k, (hx, hz) in enumerate([(1.5, 2.5), (1.5, 2.5), (2, 3), (2, 3), (2, 3), (2, 3)]):  # wider at the top
        y = 1 + k * .5
        g.box(vox, -hx, hx, y, y + .5, -hz, hz, lambda i, j, k: MQ_RUST if wave(i, j, k) > .9 else MQ_METAL)
    g.box(vox, -2, 2, 3.5, 4, -3, 3, MQ_METAL_DARK)
    g.box(vox, -1.5, 1.5, 3.5, 4, -2.5, 2.5, MQ_ROCK_DARK)
    for x, z, s in ((-1, -1.5, 1), (0, .5, 1.5), (-1, 1, 1), (.5, -2, 1)):  # ore, with crystals in it
        g.box(vox, x, x + s, 4, 4 + s * .5, z, z + s, MQ_ROCK if s > 1 else MQ_ROCK_DARK)
    g.box(vox, -.5, 0, 4, 5, -.5, 0, MQ_CRYSTAL_GLOW)
    for a in (-1, 1):
        for b in (-1.5, 1.5):  # wheels
            x0 = a * 1.75 - .25
            g.box(vox, x0, x0 + .5, 0, 1.5, b - .5, b + .5, MQ_METAL_DARK)
            g.box(vox, x0, x0 + .5, .5, 1, b - 1, b + 1, MQ_METAL_DARK)
    g.box(vox, -.5, .5, 1.5, 2, 3, 3.5, MQ_RUST)  # coupling
    return parts(Body=vox)


def spike(g, vox, x, z, height, half, lean, fn):
    """A crystal: a square column that leans and ends in a point."""
    y = 0.0
    while y < height:
        t = y / height
        r = half if t < .6 else half * max(.2, (1 - t) / .4)
        cx, cz = x + lean[0] * t, z + lean[1] * t
        g.box(vox, cx - r, cx + r, y, y + g.v, cz - r, cz + r, fn)
        y += g.v


def cave_crystal():
    g, vox = Grid(SMALL), {}
    c = lambda i, j, k: MQ_CRYSTAL_CORE_GLOW if wave(i, j, k) > 1.2 else MQ_CRYSTAL_GLOW
    spike(g, vox, 0, 0, 3.75, .7, (.2, -.4), c)
    spike(g, vox, 1, .5, 2.5, .5, (.9, .3), c)
    spike(g, vox, -.9, .4, 1.75, .4, (-.7, .3), c)
    spike(g, vox, .2, -.9, 1.5, .4, (.1, -.5), c)
    for n in range(7):
        a = n * .9
        g.box(vox, math.cos(a) * 1.1 - .4, math.cos(a) * 1.1 + .4, 0, .25 + n % 2 * .25, math.sin(a) * 1.1 - .4, math.sin(a) * 1.1 + .4, MQ_ROCK if n % 2 else MQ_ROCK_DARK)
    return parts(Body=vox)


# --- Stage 7: the ice ---------------------------------------------------------------------------------
def ice_ship():
    g, vox = Grid(FINE), {}
    hull = lambda i, j, k: ice(i, j, k) if k < 4 + wave(i, j, 0) else (MQ_HULL_DARK if k % 4 == 0 else (MQ_HULL_LIGHT if wave(i // 6, j // 6, k // 2) > 1.1 else MQ_HULL))
    z = -19.0
    while z < 25:  # the hull, closing in to the bow at the front
        half = 7 if z < 14 else 7 * (1 - ((z - 14) / 11) ** 1.6)
        half = max(.5, half - (.5 if z < -18 else 0))
        g.box(vox, -half, half, 0, 7, z, z + .5, hull)
        g.box(vox, -half, -half + .5, 7, 8 + max(0, (z - 14) * .12), z, z + .5, MQ_HULL_LIGHT)
        g.box(vox, half - .5, half, 7, 8 + max(0, (z - 14) * .12), z, z + .5, MQ_HULL_LIGHT)
        if half > 1:
            g.box(vox, -half + .5, half - .5, 7, 7.5, z, z + .5, lambda i, j, k: MQ_SNOW if wave(i, j, 0) > .4 else (MQ_WOOD_DARK if i % 4 == 0 else MQ_WOOD))
        z += .5
    g.box(vox, -5, 5, 7.5, 14, -16.5, -7.5, planks_x(MQ_HULL_LIGHT, MQ_HULL, MQ_HULL_DARK))  # the cabin
    g.box(vox, -5.5, 5.5, 14, 14.5, -17, -7, MQ_HULL_DARK)
    g.box(vox, -5.5, 5.5, 14.5, 15, -17, -7, lambda i, j, k: MQ_SNOW)
    for x in (-3.5, 1.5):
        g.box(vox, x, x + 2, 10.5, 12.5, -7.5, -7, MQ_ICE_DARK)
    g.box(vox, -1, 1, 7.5, 12, -7.5, -7, MQ_WOOD_DARK)
    g.box(vox, -.5, .5, 7.5, 31, 3.5, 4.5, MQ_WOOD_DARK)  # mast and yard with ice hanging from them
    g.box(vox, -7, 7, 25, 25.5, 3.5, 4.5, MQ_WOOD_DARK)
    g.box(vox, -5, 5, 25.5, 26, 3.5, 4.5, MQ_SNOW)
    for n, x in enumerate(range(-6, 7, 2)):
        g.box(vox, x, x + .5, 25 - (1 + n * 7 % 3), 25, 3.5, 4, MQ_ICE_LIGHT)
    for x0 in (-3.5, 1):
        g.box(vox, x0, x0 + 2.5, 18.5, 25, 4, 4.5, lambda i, j, k: MQ_SAIL if wave(i, 0, k) > -1.2 else MQ_SAIL_DARK)
    for n, z in enumerate(range(-18, 14, 2)):  # icicles under the rail
        for s in (-1, 1):
            x0 = 7 if s > 0 else -7.5
            g.box(vox, x0, x0 + .5, 7.5 - (1 + n * 5 % 4) * .5, 7.5, z, z + .5, MQ_ICE_LIGHT)
    return parts(Body=vox)


def polar_tent():
    g, vox = Grid(FINE), {}
    cloth = lambda i, j, k: MQ_TENT_DARK if j % 7 == 0 else (MQ_TENT_LIGHT if wave(i, j, k) > 1.3 else MQ_TENT)
    g.box(vox, -5.5, 5.5, 0, .5, -5, 5, lambda i, j, k: MQ_CLOTH_DARK if (i // 3 + j // 3) % 2 else MQ_CLOTH)
    y = 0.0
    while y < 8:  # two slopes to the ridge
        half = 6.2 * (1 - y / 8.4)
        for s in (-1, 1):
            x0 = s * half - .5
            g.box(vox, x0, x0 + 1, y, y + .5, -5, 5, cloth)
        g.box(vox, -half, half, y, y + .5, -5, -4.5, cloth)
        y += .5
    g.box(vox, -.5, .5, 7.5, 8, -5.5, 6, MQ_WOOD_DARK)
    for s in (-1, 1):  # snow against the sides, pegs
        g.box(vox, s * 6.4 - .8, s * 6.4 + .8, 0, .5, -4.5, 4, MQ_SNOW)
        g.box(vox, s * 6.6 - .25, s * 6.6 + .25, 0, 1, 5, 5.5, MQ_WOOD_DARK)
    g.box(vox, -.25, .25, 5.5, 7.5, 4, 4.5, MQ_METAL_DARK)  # a dark lamp in the doorway
    g.box(vox, -.5, .5, 4.5, 5.5, 4, 5, MQ_LAMP_GLOW)
    return parts(Body=vox)


def snow_flag():
    g, vox = Grid(SMALL), {}
    g.box(vox, -.25, .25, 0, 5, -.25, .25, lambda i, j, k: MQ_WOOD_LIGHT if k % 8 > 5 else MQ_WOOD)
    for n in range(8):  # a pennant, frayed at the end
        x = .25 + n * .25
        w = .6 - n * .045
        g.box(vox, x, x + .25, 4.3 - w, 4.3 + w, 0 if n % 4 < 2 else -.25, .25 if n % 4 < 2 else 0, MQ_FLAG if n % 3 else MQ_FLAG_DARK)
    for r, y in ((.9, 0), (.6, .25)):
        g.box(vox, -r, r, y, y + .25, -r, r, MQ_SNOW)
    return parts(Body=vox)


def ice_spikes():
    g, vox = Grid(FINE), {}
    spike(g, vox, 0, 0, 6.5, 1.3, (.2, -.8), ice)
    spike(g, vox, 1.6, .8, 4, .9, (1.2, .3), ice)
    spike(g, vox, -1.6, .5, 3, .9, (-.8, .3), ice)
    spike(g, vox, .2, 1.8, 2, .8, (0, .8), ice)
    g.box(vox, -2, 2.5, 0, .5, -1.5, 2, MQ_SNOW)
    return parts(Body=vox)


# --- Stage 8: the pirates ---------------------------------------------------------------------------
def fort_tower():
    g, vox = Grid(FINE), {}
    ring(g, vox, 5, 0, 16, stone)
    ring(g, vox, 5.5, 0, 1.5, stone)
    ring(g, vox, 5.5, 15, 16, MQ_STONE_DARK)
    ring(g, vox, 6, 16, 18, stone)
    for n in range(10):  # battlements
        a = n * math.pi / 5
        x, z = math.cos(a) * 5.2, math.sin(a) * 5.2
        g.box(vox, x - 1, x + 1, 18, 19.5, z - 1, z + 1, stone)
    for x, z in ((-.5, 4.5), (-.5, -5.5), (4.5, -.5), (-5.5, -.5)):  # arrow slits
        g.box(vox, x, x + 1, 8, 11, z, z + 1, MQ_BLACK)
    g.box(vox, -.25, .25, 18, 26, -.25, .25, MQ_WOOD_DARK)
    for n in range(8):  # a black flag with a skull
        x = .5 + n * .5
        z = 0 if n % 4 < 2 else -.25
        g.box(vox, x, x + .5, 23, 25.5, z - .25, z + .25, MQ_BLACK)
    g.box(vox, 1.5, 3, 24, 25, -.5, .5, MQ_BONE)
    g.box(vox, 2, 2.5, 23.5, 24, -.5, .5, MQ_BONE)
    return parts(Body=vox)


def pirate_cannon():
    g, vox = Grid(FINE), {}
    g.box(vox, -1.5, 1.5, .5, 1.5, -2.5, 1.5, planks_z(MQ_WOOD_LIGHT, MQ_WOOD, MQ_WOOD_DARK))
    for s in (-1, 1):
        x0 = 1 if s > 0 else -1.5
        g.box(vox, x0, x0 + .5, 1.5, 2.5, -2, 1.5, MQ_WOOD_DARK)
        for z in (-1.5, 1):
            x1 = 1.5 if s > 0 else -2
            g.box(vox, x1, x1 + .5, 0, 1.5, z - .5, z + .5, MQ_WOOD)
            g.box(vox, x1, x1 + .5, .5, 1, z - 1, z + 1, MQ_WOOD)
    z = -2.5
    while z < 4:  # the barrel, rising a little to the front
        r = 1 if z < -1 else (.75 if z < 3 else 1)
        y = 2.6 + (z + 2) * .14
        ellipsoid(vox, g.ij(0, y, z), (r / g.v + .3, 1, r / g.v + .3), lambda i, j, k: MQ_IRON_LIGHT if k > 7 else MQ_IRON)
        z += .5
    ellipsoid(vox, g.ij(0, 2.3, -3), (1, 1, 1), lambda i, j, k: MQ_IRON)
    g.box(vox, -.25, .25, 3.3, 3.8, 3.9, 4.1, MQ_BLACK)
    for x, y in ((2.5, 0), (3.25, 0), (2.9, .75)):  # cannonballs
        g.box(vox, x, x + .75, y, y + .75, -1.5, -.75, MQ_IRON)
    return parts(Body=vox)


def pirate_tree():
    """A jungle tree with a flat, layered crown and hanging vines."""
    g, vox = Grid(FINE), {}
    bark = lambda i, j, k: MQ_BARK_DARK if wave(i, j, k // 2) > .9 else MQ_BARK
    g.tube(vox, [(*g.ij(0, 0, 0), 1.4), (*g.ij(.2, 6, 0), .95), (*g.ij(0, 14, 0), .9)], bark)
    for a in (20, 140, 260):
        x, z = math.cos(math.radians(a)), math.sin(math.radians(a))
        g.tube(vox, [(*g.ij(0, 1.6, 0), .7), (*g.ij(x * 2.2, 0, z * 2.2), .5)], bark)
        g.tube(vox, [(*g.ij(0, 11.5, 0), .6), (*g.ij(x * 3, 13.6, z * 3), .5)], bark)
    leaves = lambda i, j, k: MQ_LEAF_LIGHT if wave(i, j, k) > 1.3 else (MQ_LEAF_DARK if wave(i + 7, j, k) < -1.1 else MQ_LEAF)
    for x, y, z, r, h in ((0, 15.6, 0, 4.8, 1.6), (3, 14, 1, 2.9, 1.3), (-3, 14.4, -1, 3, 1.4), (.5, 17.2, -.5, 3, 1.3), (-.6, 13.8, 3, 2.4, 1.1)):
        ellipsoid(vox, g.ij(x, y, z), (r / g.v, r / g.v, h / g.v), leaves)
    for n, (x, z) in enumerate([(3, 2.5), (-4, .5), (1, -3.5), (-1.5, 4)]):
        g.box(vox, x, x + .5, 9 + n % 3, 14, z, z + .5, MQ_LEAF_DARK)
    return parts(Body=vox)


def skull_stone():
    """A boulder carved like a skull, green light in its eyes."""
    g, vox = Grid(FINE), {}
    ellipsoid(vox, g.ij(0, 4, 0), (8.6, 7.6, 6.6), lambda i, j, k: MQ_MOSS if k > 10 and wave(i, j, 0) > .6 else stone(i, j, k))
    g.box(vox, -2.5, 2.5, 0, 2, 0, 3.5, stone)  # the jaw
    g.box(vox, -3.5, 3.5, 0, 1, -3, 2.5, stone)
    def carve(x0, x1, y0, y1, z0):  # a hollow, black at the back
        hole = {}
        g.box(hole, x0, x1, y0, y1, z0, 6, MQ_BLACK)
        for p in hole:
            vox.pop(p, None)
        g.box(vox, x0, x1, y0, y1, z0 - .5, z0, MQ_BLACK)
    for s in (-1, 1):
        carve(s * 1.75 - 1, s * 1.75 + 1, 3, 5, 2)
        g.box(vox, s * 1.75 - .5, s * 1.75 + .5, 3.5, 4.5, 2, 2.5, MQ_GREEN_GLOW)
    carve(-.5, .5, 2, 3, 2.5)
    for x in range(-2, 2):
        g.box(vox, x + .25, x + .75, .5, 1.5, 3.5, 4, MQ_BONE)
    return parts(Body=vox)


# --- Stage 9: the lagoon ------------------------------------------------------------------------------
def antenna_mast():
    g, vox = Grid(FINE), {}
    g.box(vox, -2, 2, 0, 1, -2, 2, stone)
    for s in (-1, 1):
        for t in (-1, 1):
            g.box(vox, s * .75 - .25, s * .75 + .25, 1, 14, t * .75 - .25, t * .75 + .25, MQ_METAL)
    for y in range(2, 14, 2):
        g.box(vox, -1, 1, y, y + .5, -1, 1, lambda i, j, k: MQ_RED if (k // 4) % 2 else MQ_METAL_DARK)
    g.box(vox, -.25, .25, 14, 20, -.25, .25, MQ_METAL)
    for n in range(3):
        half = 3.5 - n * .8
        y = 12 + n * 3
        g.box(vox, -half, half, y, y + .5, -.25, .25, MQ_METAL)
        for s in (-1, 1):
            g.box(vox, s * half - .25, s * half + .25, y - .5, y + 1, -.25, .25, MQ_METAL_DARK)
    g.box(vox, -.5, .5, 20, 21, -.5, .5, MQ_RED_GLOW)
    g.box(vox, -1, 1, 1, 4, .5, 1.7, MQ_TEAL)  # the switch box; its switch is a block of the map
    g.box(vox, -1, 1, 4, 4.5, .5, 2, MQ_TEAL_DARK)
    return parts(Body=vox)


def radio_shack():
    g, vox = Grid(FINE), {}
    for a in (-1, 1):
        for b in (-1, 1):
            g.box(vox, a * 5 - .5, a * 5 + .5, 0, 8, b * 3.6 - .5, b * 3.6 + .5, wood)
    x = -6.5
    while x < 6.5:  # a roof of palm leaves
        ragged = .5 if wave(int(x * 2), 0, 0) > 0 else 0
        g.box(vox, x, x + .5, 8, 8.5 + (1 if abs(x) < 3 else .5), -5 - ragged, 5 + ragged, lambda i, j, k: MQ_LEAF_DARK if (i + j // 3) % 4 == 0 else MQ_THATCH)
        x += .5
    g.box(vox, -5, 5, 0, 5, -4, -3.5, planks_x(MQ_WOOD_LIGHT, MQ_WOOD, MQ_WOOD_DARK))
    g.box(vox, -3, 3, 2.5, 3, -3.5, -.7, MQ_WOOD_LIGHT)
    for x in (-3, 2.5):
        g.box(vox, x, x + .5, 0, 2.5, -1.2, -.7, MQ_WOOD_DARK)
    g.box(vox, 2, 2.5, 5, 13, -4, -3.5, MQ_METAL)  # an aerial through the roof
    g.box(vox, 1, 3.5, 12, 12.5, -4, -3.5, MQ_METAL)
    g.box(vox, 3, 4, 7.5, 8, -.5, .5, MQ_METAL_DARK)
    g.box(vox, 3, 4, 6.5, 7.5, -.5, .5, MQ_LAMP_GLOW)
    return parts(Body=vox)


def glow_coral():
    g, vox = Grid(SMALL), {}
    c = lambda i, j, k: MQ_CORAL_CORE_GLOW if k > 9 else MQ_CORAL_GLOW
    g.tube(vox, [(*g.ij(0, 0, 0), .6), (*g.ij(.1, 2, 0), .45), (*g.ij(0, 4, .1), .3)], c)
    for a, y, l, up in ((10, 1.2, 1.7, 1.9), (130, 1.6, 1.5, 1.5), (250, 1, 1.8, 1.4), (70, 2.4, 1, 1.2), (200, 2.6, 1.1, 1)):
        x, z = math.cos(math.radians(a)) * l, math.sin(math.radians(a)) * l
        g.tube(vox, [(*g.ij(0, y, 0), .35), (*g.ij(x * .8, y + up * .4, z * .8), .3), (*g.ij(x, y + up, z), .25)], c)
    g.box(vox, -1, 1, 0, .25, -1, 1, MQ_ROCK_DARK)
    return parts(Body=vox)


def lagoon_hut():
    """Over house("Hut", 11 x 9, h = 8): walls of driftwood, a thatched roof."""
    g, vox = Grid(FINE), {}
    w, d, h, t, gap = 11, 9, 8, 1.0, 5.0
    wall_x = planks_x(MQ_DRIFT_LIGHT, MQ_DRIFT, MQ_DRIFT_DARK)
    wall_z = planks_z(MQ_DRIFT_LIGHT, MQ_DRIFT, MQ_DRIFT_DARK)
    g.box(vox, -w / 2, w / 2, 0, .5, -d / 2, d / 2, MQ_WOOD_DARK)
    g.box(vox, -w / 2, w / 2, 0, h, -d / 2, -d / 2 + t, wall_x)
    for s in (-1, 1):
        x0 = -w / 2 if s < 0 else w / 2 - t
        g.box(vox, x0, x0 + t, 0, h, -d / 2, d / 2, wall_z)
        g.box(vox, x0, x0 + t, h * .55 - 1, h * .55 + 1, -d / 6 - 1, -d / 6 + 1, MQ_LAMP_GLOW)
        xs = -w / 2 if s < 0 else gap / 2
        g.box(vox, xs, xs + 3, 0, h, d / 2 - t, d / 2, wall_x)
    g.box(vox, -gap / 2, gap / 2, 7.5, h, d / 2 - t, d / 2 + .5, MQ_WOOD_DARK)
    run, tan = w / 2 + 1.5, math.tan(math.radians(28))
    x = -run
    while x < run - 1e-6:
        top = h + tan * (run - abs(x + .25))
        g.box(vox, x, x + .5, top - 1, top, -d / 2 - 1, d / 2 + 1, lambda i, j, k: MQ_LEAF_DARK if (i * 3 + j // 2) % 7 == 0 else MQ_THATCH)
        if abs(x + .25) < w / 2:
            for z0 in (-d / 2, d / 2 - t):
                g.box(vox, x, x + .5, h, top - 1, z0, z0 + t, wall_x)
        x += .5
    g.box(vox, 3.5, 4.5, 3, 5, d / 2, d / 2 + .5, MQ_CORAL)  # a shell on the front wall
    return parts(Body=vox)


# --- Stage 10: the town ---------------------------------------------------------------------------
def brick_fn(light, mid, dark):
    return lambda i, j, k: dark if k % 3 == 2 else (light if wave(i // 2, j // 2, k // 3) > 1.4 else mid)


def town_house(h, brick, floors, chimney):
    """A solid house front of 14 x h x 11 with a cornice, windows on every side and some lit ones."""
    def build():
        g, vox = Grid(FINE), {}
        g.box(vox, -7, 7, 0, h, -5.5, 5.5, brick_fn(*brick))
        g.box(vox, -7, 7, 0, 1, -5.5, 6, MQ_STONE_DARK)  # plinth
        g.box(vox, -7.5, 7.5, h - 1, h - .5, -6, 6, MQ_STONE)
        g.box(vox, -7.5, 7.5, h, h + .5, -6, 6, MQ_STONE_DARK)
        g.box(vox, -7, 7, h + .5, h + 1.5, -5.5, 5.5, MQ_ROOF)
        for s in (-1, 1):  # corner stones
            for y in range(1, int(h) - 1, 2):
                g.box(vox, s * 6.5 - .5, s * 6.5 + .5, y, y + 1, 5, 6, MQ_STONE)
        n = 0
        for fl in range(floors):
            y = 3.5 + fl * 7
            for x in (-5.3, -.7, 3.4):
                n += 1
                if fl == 0 and x == -5.3:
                    continue
                lit = n % 4 == 2
                g.box(vox, x - .5, x + 3, y - .5, y, 5.5, 6.5, MQ_STONE)  # sill
                g.box(vox, x - .5, x + 3, y + 3.5, y + 4, 5.5, 6, MQ_STONE_DARK)
                g.box(vox, x, x + 2.5, y, y + 3.5, 5, 6, MQ_WINDOW_GLOW if lit else MQ_GLASS)
                if not lit:
                    g.box(vox, x + 1, x + 1.5, y, y + 3.5, 5.5, 6, MQ_WOOD_DARK)
                    if n % 3 == 0:  # boarded up
                        g.box(vox, x - .5, x + 3, y + 1, y + 1.5, 6, 6.5, MQ_WOOD_LIGHT)
                        g.box(vox, x - .5, x + 3, y + 2.25, y + 2.75, 6, 6.5, MQ_WOOD)
                else:
                    g.box(vox, x + 1, x + 1.5, y, y + 3.5, 5.5, 6.25, MQ_WOOD_DARK)
            for s in (-1, 1):  # dark windows in the side walls
                for z in (-3, 1.5):
                    x0 = 6.5 if s > 0 else -7.5
                    g.box(vox, x0, x0 + 1, y, y + 3, z, z + 2, MQ_GLASS)
        g.box(vox, -5, -1, 0, 7, 5, 6.5, MQ_STONE_DARK)  # the door in its frame, two steps
        g.box(vox, -4.5, -1.5, .5, 6.5, 5.5, 6.75, planks_z(MQ_DOOR, MQ_DOOR, MQ_DOOR_DARK))
        g.box(vox, -5, -1, 0, .5, 6, 7.5, MQ_STONE)
        g.box(vox, -2.25, -1.75, 3, 3.5, 6.5, 7.25, MQ_BRASS)
        if chimney:
            g.box(vox, 3, 5.5, h + 1, h + 5, -3.5, -1, brick_fn(*brick))
            g.box(vox, 2.5, 6, h + 5, h + 5.5, -4, -.5, MQ_STONE_DARK)
        else:  # a water tank
            g.box(vox, -4, 0, h + 1.5, h + 2, -3, 1, MQ_WOOD_DARK)
            ring(g, vox, 2, h + 2, h + 5, wood, cx=-2, cz=-1)
            ring(g, vox, 2.5, h + 5, h + 5.5, MQ_METAL_DARK, cx=-2, cz=-1)
        for k in range(2, int(h) - 2):  # a drainpipe
            g.box(vox, 6, 6.5, k, k + 1, 5.5, 6.25, MQ_RUST if k % 5 == 0 else MQ_METAL_DARK)
        return parts(Body=vox)
    return build


def town_wreck():
    """An abandoned old car: rusty, one wheel gone, its windows broken."""
    g, vox = Grid(FINE), {}
    paint = lambda i, j, k: MQ_RUST if wave(i, j, k) > .9 else (MQ_CAR_DARK if k < 3 else MQ_CAR)
    g.box(vox, -2, 2, 1, 3, -4.5, 4.5, paint)
    g.box(vox, -2.5, 2.5, 1, 1.5, -4, 4, MQ_CAR_DARK)
    g.box(vox, -1.5, 1.5, 3, 3.5, 2.5, 4.5, paint)  # bonnet
    g.box(vox, -2, 2, 3, 5, -3, 2, MQ_GLASS)
    for x in (-2, 1.5):  # pillars
        for z in (-3, -.5, 1.5):
            g.box(vox, x, x + .5, 3, 5, z, z + .5, paint)
    g.box(vox, -2, 2, 4.5, 5, -3, 2, paint)
    for s in (-1, 1):
        g.box(vox, s * 1.5 - .5, s * 1.5 + .5, 2, 3, 4, 4.75, MQ_BRASS if s > 0 else MQ_BLACK)  # headlights, one is out
        for z in (-2.75, 2.75):
            x0 = 1.75 if s > 0 else -2.25
            if s > 0 and z > 0:  # the missing wheel: a stone under the axle
                g.box(vox, 1.5, 2.5, 0, 1, 2.25, 3.25, MQ_STONE)
                continue
            g.box(vox, x0, x0 + .5, 0, 2, z - .5, z + .5, MQ_BLACK)
            g.box(vox, x0, x0 + .5, .5, 1.5, z - 1, z + 1, MQ_BLACK)
            g.box(vox, x0 + (.25 if s > 0 else -.25), x0 + .5 + (.25 if s > 0 else -.25), .75, 1.25, z - .25, z + .25, MQ_METAL)
    g.box(vox, -2, 2, 1, 1.5, 4.5, 5, MQ_METAL)
    g.box(vox, -2, 2, 1, 1.5, -5, -4.5, MQ_METAL_DARK)
    return parts(Body=vox)


def sewer_pipe():
    g, vox = Grid(FINE), {}
    for i in range(-8, 8):
        for k in range(1, 18):
            x, y = (i + .5) * .5, (k + .5) * .5
            r = math.hypot(x, y - 5)
            if r > 3.9:
                continue
            if r > 2.6:  # the pipe with a flange and bolts
                bolt = abs((math.degrees(math.atan2(y - 5, x)) % 45) - 22) < 5 and 3 < r < 3.6
                g.box(vox, i * .5, i * .5 + .5, y - .25, y + .25, -1.5, 1 if r < 3.4 else 1.5, lambda a, b, c: MQ_RUST if wave(a, b, c) > .8 else MQ_PIPE)
                if bolt:
                    g.box(vox, i * .5, i * .5 + .5, y - .25, y + .25, 1, 2, MQ_METAL_DARK)
            else:
                g.box(vox, i * .5, i * .5 + .5, y - .25, y + .25, 0, .5, MQ_BLACK)
    for n, x in enumerate((-1.5, -1, -.5, 0, .5, 1)):  # slime running out
        low = [1, 0, 0, 0, 0, .5][n]
        g.box(vox, x, x + .5, low, 3.5 + (n % 2) * .5, 1.5, 2, MQ_SLIME_GLOW)
        g.box(vox, x, x + .5, 2.5, 3.5, .5, 1.5, MQ_SLIME_GLOW)
    g.box(vox, -2.5, 2.5, 0, .5, 1.5, 4, lambda i, j, k: MQ_SLIME_GLOW if wave(i, j, 0) > -1 else MQ_SLIME)
    return parts(Body=vox)


RED_BRICK = (kit.COLORS["MQ_BRICK_LIGHT"], kit.COLORS["MQ_BRICK"], kit.COLORS["MQ_BRICK_DARK"])
GREY_BRICK = (kit.COLORS["MQ_GREY_LIGHT"], kit.COLORS["MQ_GREY"], kit.COLORS["MQ_GREY_DARK"])
ROLES = [
    ("MineEntrance", mine_entrance, FINE), ("MineSupport", mine_support, FINE), ("MineCart", mine_cart, FINE), ("CaveCrystal", cave_crystal, SMALL),
    ("IceShip", ice_ship, FINE), ("PolarTent", polar_tent, FINE), ("SnowFlag", snow_flag, SMALL), ("IceSpikes", ice_spikes, FINE),
    ("FortTower", fort_tower, FINE), ("PirateCannon", pirate_cannon, FINE), ("PirateTree", pirate_tree, FINE), ("SkullStone", skull_stone, FINE),
    ("AntennaMast", antenna_mast, FINE), ("RadioShack", radio_shack, FINE), ("GlowCoral", glow_coral, SMALL), ("LagoonHut", lagoon_hut, FINE),
    ("TownHouseA", town_house(16, GREY_BRICK, 2, True), FINE), ("TownHouseB", town_house(23, RED_BRICK, 3, False), FINE),
    ("TownWreck", town_wreck, FINE), ("SewerPipe", sewer_pipe, FINE),
]
