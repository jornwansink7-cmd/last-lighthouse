# Story maps, set StoryMapA: the models of stages 2-5 (tools/generate_story_maps.py). Each model lies
# over the collision blocks of a marker in Map.Props with the same name, so the sizes here follow the
# blocks in the generator. Own palette voxel_kit.STORY_COLORS["StoryMapA"].
#
# Shapes are written in the frame of the generator (studs; x = right, y = up from the marker,
# z = towards the front) and turned into voxels by Grid: i = x / v, j = -z / v, k = y / v. The front
# is -Y in Blender, Roblox x = -i, and a model stands on its lowest voxel (the marker's height).
import math

import voxel_kit as kit
from defense_shapes_a import FINE, parts
from island_shapes_a import wave
from voxel_kit import ellipsoid, tube

globals().update(kit.COLORS)

SMALL = 0.25


class Grid:
    """Fills voxels from boxes in studs. `up` lifts everything (when the lowest point is below 0)."""

    def __init__(self, v, up=0.0):
        self.v, self.up = v, up

    def rng(self, a, b):
        return range(math.floor(a / self.v + 1e-6), math.ceil(b / self.v - 1e-6))

    def box(self, vox, x0, x1, y0, y1, z0, z1, fn):
        f = fn if callable(fn) else (lambda i, j, k, c=fn: c)
        for k in self.rng(y0 + self.up, y1 + self.up):
            for j in self.rng(-z1, -z0):
                for i in self.rng(x0, x1):
                    vox[(i, j, k)] = f(i, j, k)

    def ij(self, x, y, z):
        return (x / self.v, -z / self.v, (y + self.up) / self.v)

    def tube(self, vox, points, fn):
        """points: (i, j, k, radius in studs) with i, j, k from ij()."""
        tube(vox, [(i, j, k, r / self.v) for i, j, k, r in points], fn)


def planks_x(light, mid, dark):
    """Horizontal planks along x: rows of 2 voxels, now and then a darker board."""
    return lambda i, j, k: dark if k % 4 == 0 else (light if wave(i // 6, j, k // 2) > .8 else mid)


def planks_z(light, mid, dark):
    return lambda i, j, k: dark if k % 4 == 0 else (light if wave(i, j // 6, k // 2) > .8 else mid)


# --- A wooden hut like house() in the generator: floor, walls with a door gap in front, gabled roof --
def hut(g, vox, glow, w, d, h, wall, roof, frame, slope=28):
    t, gap, door = 1.0, 5.0, 7.5
    g.box(vox, -w / 2, w / 2, 0, 0.5, -d / 2, d / 2, MP_WOOD_DARK)
    walls_x = planks_x(MP_PLANK_LIGHT, wall, MP_PLANK_DARK)
    walls_z = planks_z(MP_PLANK_LIGHT, wall, MP_PLANK_DARK)
    g.box(vox, -w / 2, w / 2, 0, h, -d / 2, -d / 2 + t, walls_x)  # back
    for s in (-1, 1):
        x0 = s * (w / 2) if s < 0 else w / 2 - t
        g.box(vox, x0, x0 + t, 0, h, -d / 2, d / 2, walls_z)
        # a lit window in each side wall
        g.box(glow, x0, x0 + t, h * .55 - 1, h * .55 + 1, -d / 6 - 1.25, -d / 6 + 1.25, MP_WINDOW_GLOW)
        g.box(vox, x0 - (0.5 if s < 0 else 0), x0 + t + (0.5 if s > 0 else 0), h * .55 - 1.5, h * .55 - 1, -d / 6 - 1.75, -d / 6 + 1.75, frame)
        side = (w - gap) / 2
        xs = -w / 2 if s < 0 else gap / 2
        g.box(vox, xs, xs + side, 0, h, d / 2 - t, d / 2, walls_x)  # front, beside the door
    g.box(vox, -gap / 2, gap / 2, door, h, d / 2 - t, d / 2, walls_x)  # lintel
    g.box(vox, -gap / 2 - .5, gap / 2 + .5, door - .5, door, d / 2 - t - .5, d / 2 + .5, frame)
    for s in (-1, 1):  # door posts
        g.box(vox, s * gap / 2 - (0.5 if s > 0 else 0), s * gap / 2 + (0.5 if s < 0 else 0), 0, door, d / 2 - .5, d / 2 + .5, frame)
    # roof: rising to the ridge in steps of one voxel, 1 stud thick, overhang 1 stud at the front/back
    run, tan = w / 2 + 1.2, math.tan(math.radians(slope))
    tiles = lambda i, j, k: MP_ROOF_DARK if j % 4 == 0 else roof
    x = -run
    while x < run - 1e-6:
        top = h + tan * (run - abs(x + g.v / 2))
        g.box(vox, x, x + g.v, top - 1, top, -d / 2 - 1, d / 2 + 1, tiles)
        if abs(x + g.v / 2) < w / 2:  # gables
            for z0 in (-d / 2, d / 2 - t):
                g.box(vox, x, x + g.v, h, top - 1, z0, z0 + t, walls_x)
        x += g.v


def radio_hut():
    g, vox, glow = Grid(FINE), {}, {}
    hut(g, vox, glow, 12, 10, 8, MP_PLANK, MP_ROOF, MP_WOOD_DARK)
    # an aerial on the roof and a small sign beside the door
    g.box(vox, 3, 3.5, 11, 15, -2, -1.5, MP_METAL)
    g.box(vox, 1.5, 5, 14, 14.5, -2, -1.5, MP_METAL)
    g.box(vox, 3.5, 5.5, 4, 5.5, 5, 5.5, MP_PAINT_WHITE)
    g.box(vox, 3.5, 5.5, 4.5, 5, 5.25, 5.75, MP_RUST)
    vox.update(glow)
    return parts(Body=vox)


def radio_mast():
    g, vox, glow = Grid(FINE), {}, {}
    for sx in (-1, 1):  # a lattice of two posts with cross braces
        g.box(vox, sx * 0.75 - .25, sx * 0.75 + .25, 0, 26, -.25, .25, MP_METAL)
    for k in range(0, 26, 2):
        g.box(vox, -1, 1, k, k + .5, -.25, .25, MP_METAL_DARK if k % 4 else MP_METAL)
    for y in range(4, 26, 6):
        g.box(vox, -1.5, 1.5, y, y + .5, -.25, .25, MP_METAL)
        g.box(vox, -.25, .25, y, y + .5, -1.5, 1.5, MP_METAL)
    g.box(vox, -1.5, 1.5, 0, .5, -1.5, 1.5, MP_METAL_DARK)
    g.box(glow, -.5, .5, 26, 27, -.5, .5, MP_RED_GLOW)
    vox.update(glow)
    return parts(Body=vox)


def seagull_nest():
    g, vox = Grid(SMALL), {}
    for k in range(0, 6):  # a ring of twigs, wider at the top
        r = 1.4 + k * .16
        for a in range(0, 360, 8):
            x, z = math.cos(math.radians(a)) * r, math.sin(math.radians(a)) * r
            c = MP_TWIG if wave(int(x * 8), int(z * 8), k) > 0 else MP_TWIG_DARK
            g.box(vox, x - .25, x + .25, k * .25, k * .25 + .25, z - .25, z + .25, c)
    g.box(vox, -1.4, 1.4, 0, .5, -1.4, 1.4, MP_TWIG_DARK)
    for (x, z) in [(-.6, -.3), (.6, .2)]:  # two eggs with spots
        ellipsoid(vox, g.ij(x, 0.9, z), (2, 2, 2.6), lambda i, j, k: MP_EGG_SPOT if (i * 3 + j * 5 + k * 7) % 11 == 0 else MP_EGG)
    for (x, z) in [(2.2, 1.2), (-2.1, -1.5), (1.4, -2.2)]:  # droppings around it
        g.box(vox, x - .25, x + .25, 0, .25, z - .25, z + .25, MP_WHITE)
    return parts(Body=vox)


def beach_wreck():
    """A small fishing boat lying on its side in the sand, its mast broken."""
    g, vox = Grid(FINE), {}
    paint = lambda i, j, k: MP_PAINT_WHITE if k >= 5 else (MP_PAINT_TEAL if k >= 3 else MP_HULL_DARK)
    for z in [n * .5 - 7 for n in range(28)]:
        t = abs(z) / 7
        half = 3 * (1 - t ** 3) + .5
        lean = 1.2  # lies over to one side
        for x in [n * .5 - 3.5 for n in range(15)]:
            if abs(x) > half:
                continue
            bottom = 0 + (abs(x) / half) ** 2 * 0.5
            top = 2.6 + (x + 3.5) / 7 * lean
            if abs(x) > half - .6 or abs(z) > 6.3:  # the shell only
                g.box(vox, x, x + .5, bottom, top, z, z + .5, paint)
            else:
                g.box(vox, x, x + .5, bottom, bottom + .5, z, z + .5, MP_HULL)
    for z in (-3, 0, 3):  # thwarts
        g.box(vox, -2.5, 2.5, 1.5, 2, z, z + .5, MP_WOOD_LIGHT)
    g.box(vox, -1.5, 1, 0, 1.5, 2, 4, MP_HULL_DARK)  # a hole in the side, filled with sand
    g.tube(vox, [(*g.ij(.5, 1, 2), 0.5), (*g.ij(3, 5, 3.5), 0.5), (*g.ij(5, 7.5, 4.5), 0.45)], lambda i, j, k: MP_WOOD)
    return parts(Body=vox)


# --- Stage 3 --------------------------------------------------------------------------------------
def mangrove():
    g, vox = Grid(FINE), {}
    bark = lambda i, j, k: MP_BARK if wave(i, j, k) > -.5 else MP_BARK_DARK
    for n in range(6):  # arching prop roots from the mud to the trunk
        a = math.radians(n * 60 + 20)
        x, z = math.sin(a) * 3.2, math.cos(a) * 3.2
        g.tube(vox, [(*g.ij(x, 0, z), .5), (*g.ij(x * .7, 2.2, z * .7), .55), (*g.ij(x * .3, 3.4, z * .3), .6), (*g.ij(0, 4, 0), .7)], bark)
    g.tube(vox, [(*g.ij(0, 3.5, 0), 1.5), (*g.ij(.3, 7, -.2), 1.4), (*g.ij(.6, 9.6, -.3), 1.2)], bark)
    for (x, z, y) in [(2.4, 1, 9.5), (-2.4, -1.2, 9.8), (.6, 2.6, 10.2)]:
        g.tube(vox, [(*g.ij(.6, 9, -.3), .8), (*g.ij(x, y + .8, z), .6)], bark)
    leaves = lambda i, j, k: MP_LEAF_LIGHT if wave(i, j, k) > 1.2 else (MP_LEAF_DARK if wave(i + 7, j, k) < -1.2 else MP_LEAF)
    for (x, z, y, r, rh) in [(0, 0, 11, 4.6, 1.8), (2.6, 1.2, 12.2, 3, 1.6), (-2.6, -1, 12.0, 3.2, 1.5), (.8, -2.6, 12.6, 2.6, 1.4), (-.6, 2.4, 12.8, 2.4, 1.3)]:
        ellipsoid(vox, g.ij(x, y, z), (r / g.v, r / g.v, rh / g.v), leaves)
    return parts(Body=vox)


def reeds():
    g, vox = Grid(SMALL), {}
    for n in range(9):
        a = n * 2.4
        x, z = math.sin(a) * (0.6 + n % 3 * .45), math.cos(a) * (0.6 + n % 3 * .45)
        height = 3 + (n * 7 % 5) * .45
        lean = ((n % 3) - 1) * .4
        for s in range(int(height / .25)):
            y = s * .25
            xx = x + lean * (y / height) ** 2
            g.box(vox, xx, xx + .25, y, y + .25, z, z + .25, MP_REED if s % 6 < 4 else MP_REED_DARK)
        if n % 2 == 0:  # a cattail on every other stalk
            xx = x + lean
            g.box(vox, xx - .125, xx + .375, height - .25, height + .75, z - .125, z + .375, MP_CATTAIL)
        else:  # a leaf
            g.box(vox, x, x + .25, .5, 2, z + .25, z + .5, MP_REED_DARK)
    g.box(vox, -1, 1, 0, .25, -1, 1, MP_MUD)
    return parts(Body=vox)


STILT_DROP = 6.5  # the stilts reach 6.5 studs under the platform top; the marker sits at their feet


def stilt_house():
    g, vox, glow = Grid(FINE, up=STILT_DROP), {}, {}
    deck = planks_z(MP_WOOD_LIGHT, MP_WOOD, MP_WOOD_DARK)
    g.box(vox, -11, 11, -.8, 0, -9, 11, lambda i, j, k: MP_WOOD_DARK if i % 4 == 0 else MP_WOOD)
    for sx in (-10, 10):
        for sz in (-8, 10):
            g.box(vox, sx - .5, sx + .5, -STILT_DROP, -.8, sz - .5, sz + .5, lambda i, j, k: MP_MUD if k < 6 else MP_BARK)
    for sx in (-10, 10):  # cross braces under the platform
        g.box(vox, sx - .25, sx + .25, -3, -2.5, -8, 10, MP_BARK_DARK)
    g.box(vox, -10, 10, -3, -2.5, -8.25, -7.75, MP_BARK_DARK)
    for x in [n * 2 - 10.5 for n in range(11)]:  # a low rail around the platform, open at the stairs
        for z in (-8.75, 10.75):
            if z > 0 and abs(x + .25) < 3:
                continue
            g.box(vox, x, x + .5, 0, 1.5, z - .25, z + .25, MP_WOOD_DARK)
    for z in [n * 2 - 8.5 for n in range(10)]:
        for x in (-10.75, 10.75):
            g.box(vox, x - .25, x + .25, 0, 1.5, z, z + .5, MP_WOOD_DARK)
    hut(g, vox, glow, 14, 12, 8, MP_PLANK_DARK, MP_LEAF_DARK, MP_BARK_DARK, slope=32)  # a thatched roof
    for (x, z) in [(-8, 9), (8, -7)]:  # moss and hanging vines
        g.box(vox, x, x + 1, 0, .5, z, z + 1.5, MP_MOSS)
    for x in (-7.5, -3, 4, 7):
        g.box(vox, x, x + .5, 6.5, 8.5, 7, 7.5, MP_SEAWEED)
    vox.update(glow)
    return parts(Body=vox)


# --- Stage 4 --------------------------------------------------------------------------------------
WRECK_L, WRECK_W, WRECK_H = 26, 10, 8


def wreck():
    """A big hull standing upright in the sand, a hole in its +Z side to walk in (wreck_blocks)."""
    g, vox = Grid(FINE), {}
    L, W, H, t, gap = WRECK_L, WRECK_W, WRECK_H, 1.0, 5.0
    hull = lambda i, j, k: MP_BARNACLE if k < 3 and wave(i, j, k) > .6 else (MP_SEAWEED if k < 2 else
                                                                            (MP_HULL_DARK if k % 4 == 0 else (MP_HULL_LIGHT if wave(i // 6, j, k // 2) > 1 else MP_HULL)))
    g.box(vox, -L / 2, L / 2, 0, .5, -W / 2, W / 2, MP_WOOD)
    g.box(vox, -L / 2, L / 2, 0, H, -W / 2, -W / 2 + t, hull)
    side = (L - gap) / 2
    for s in (-1, 1):
        x0 = -L / 2 if s < 0 else gap / 2
        g.box(vox, x0, x0 + side, 0, H, W / 2 - t, W / 2, hull)
    g.box(vox, -gap / 2, gap / 2, 6.5, H, W / 2 - t, W / 2, hull)
    for s in (-1, 1):  # broken planks around the hole
        g.box(vox, s * gap / 2 - (1 if s > 0 else 0), s * gap / 2 + (1 if s < 0 else 0), 0, 6.5, W / 2 - .5, W / 2 + .5, MP_HULL_DARK)
    g.box(vox, -L / 2, -L / 2 + t, 0, H + 1.5, -W / 2, W / 2, hull)  # stern, a little higher
    g.box(vox, -L / 2 - .5, -L / 2 + 1.5, H + 1.5, H + 2, -W / 2, W / 2, MP_WOOD_DARK)
    # the bow: the two sides close in to a point 4 studs past the end
    x = L / 2
    while x < L / 2 + 4:
        half = W / 2 * (1 - (x - L / 2) / 4)
        g.box(vox, x, x + .5, 0, H + (x - L / 2) * .4, -half, -half + 1, hull)
        g.box(vox, x, x + .5, 0, H + (x - L / 2) * .4, half - 1, half, hull)
        x += .5
    for n in range(3):  # what is left of the deck
        x0 = -L / 2 + 4 + n * 7.5 - 1.5
        g.box(vox, x0, x0 + 3, H - .5, H, -W / 2 + .5, W / 2 - .5, MP_WOOD_DARK)
    g.tube(vox, [(*g.ij(L / 6, 0, 0), .5), (*g.ij(L / 6 + 1.7, 8, 0), .45), (*g.ij(L / 6 + 3.3, 15.5, 0), .4)], lambda i, j, k: MP_WOOD_DARK)
    for y in (11, 13.5):  # a broken yard with a rag of sail
        g.box(vox, L / 6 + 1, L / 6 + 4.5, y, y + .5, -.25, .25, MP_WOOD)
    g.box(vox, L / 6 + 1.5, L / 6 + 3.5, 9, 11, -.1, .4, MP_SAIL_DARK)
    for (x, z) in [(-9, -5.4), (3, -5.4), (8, 5.4)]:  # portholes
        g.box(vox, x, x + 1, 4.5, 5.5, z - .3, z + .3, MP_METAL_DARK)
    return parts(Body=vox)


def wreck_bow():
    """The bow of a sunken ship sticking up out of the water at an angle."""
    g, vox = Grid(FINE), {}
    hull = lambda i, j, k: MP_BARNACLE if k < 10 and wave(i, j, k) > .8 else (MP_HULL_DARK if (j + k) % 5 == 0 else MP_HULL)
    for s in range(30):  # a wedge, rising forwards at about 35 degrees
        u = s * .5
        y, z = u * .57, u * .82 - 6
        width = 2.6 * (1 - u / 15) + .3
        g.box(vox, -width, width, y, y + 4 * (1 - u / 18), z, z + .6, hull)
    g.tube(vox, [(*g.ij(0, 2, -2), .45), (*g.ij(0, 8, 2), .4), (*g.ij(0, 13, 4.5), .35)], lambda i, j, k: MP_WOOD_DARK)
    g.box(vox, -.25, .25, 6, 12, 3, 3.5, MP_ROPE)
    return parts(Body=vox)


def sea_anchor():
    g, vox = Grid(SMALL), {}
    rust = lambda i, j, k: MP_RUST_DARK if wave(i, j, k) > .9 else MP_RUST
    g.box(vox, -.4, .4, 0, 5, -.4, .4, rust)  # shank
    for n in range(10):  # curved arms with flukes
        x = n * .25 + .25
        y = .4 + (x / 2.5) ** 2 * 1.6
        for s in (-1, 1):
            g.box(vox, s * x - .25 if s > 0 else s * x, s * x if s > 0 else s * x + .25, y, y + .5, -.3, .3, rust)
    for s in (-1, 1):
        g.box(vox, s * 2.4 - (.5 if s < 0 else 0), s * 2.4 + (.5 if s > 0 else 0), 1.6, 2.8, -.5, .5, rust)
    g.box(vox, -1.6, 1.6, 4.2, 4.6, -.3, .3, MP_RUST_DARK)  # stock
    for a in range(0, 360, 20):  # ring
        x, y = math.cos(math.radians(a)) * .7, 5.6 + math.sin(math.radians(a)) * .7
        g.box(vox, x - .125, x + .125, y - .125, y + .125, -.125, .125, MP_METAL_DARK)
    for n in range(8):  # a bit of chain in the sand
        g.box(vox, .5 + n * .4, .9 + n * .4, 0, .25, 1 + n * .3, 1.4 + n * .3, MP_METAL_DARK)
    return parts(Body=vox)


# --- Stage 5 --------------------------------------------------------------------------------------
SHIP_UNDER = 4.0  # the hull reaches 4 studs under the marker's 0 (the waterline); the marker sits there
SHIP_W, SHIP_L, SHIP_DECK = 20, 64, 6


def ghost_ship():
    """The ghost ship at the quay. Built in world-aligned studs around the marker (turn 0): x = east,
    z = south (the bow), so the generator frame has the same axes."""
    g, vox, glow = Grid(FINE, up=SHIP_UNDER), {}, {}
    W, L, D = SHIP_W, SHIP_L, SHIP_DECK
    wood = lambda i, j, k: MP_GHOST_WOOD_DARK if k % 4 == 0 else (MP_GHOST_WOOD_LIGHT if wave(i, j // 6, k // 2) > 1.1 else MP_GHOST_WOOD)
    # frame of the generator here: z points to the bow, i.e. "front" = +z (south)
    for z in [n * .5 - L / 2 for n in range(int(L / .5))]:
        taper = max(0.0, (z - (L / 2 - 10)) / 10)  # narrower towards the bow
        half = W / 2 * (1 - .35 * taper ** 2)
        bottom = -SHIP_UNDER + 1.5 * (1 - (1 - abs(z) / (L / 2)) ** .3)
        g.box(vox, -half, -half + 1, bottom, D, z, z + .5, wood)
        g.box(vox, half - 1, half, bottom, D + 2, z, z + .5, wood)  # the far side has a rail
        g.box(vox, -half + 1, half - 1, D - 1, D, z, z + .5, lambda i, j, k: MP_GHOST_WOOD_DARK if j % 3 == 0 else MP_GHOST_WOOD_LIGHT)
    for s in (-1, 1):
        g.box(vox, -W / 2, W / 2, D, D + 2, s * (L / 2 - .5) - .5, s * (L / 2 - .5) + .5, wood)
    for z in range(-26, 30, 6):  # green portholes along both sides
        for x in (-W / 2, W / 2 - .5):
            g.box(glow, x, x + .5, 1, 2, z, z + 1, MP_GHOST_GLOW)
    # the bow rising up to a figurehead
    for n in range(16):
        u = n * .5
        half = (W * .65 / 2) * (1 - u / 8.5)
        g.box(vox, -half, half, D - 3 + u * .55, D - 1 + u * .55, L / 2 + u, L / 2 + u + .5, wood)
    g.box(vox, -.5, .5, D + 2, D + 4, L / 2 + 7, L / 2 + 8, MP_GHOST_WOOD_LIGHT)
    g.tube(vox, [(*g.ij(0, D + 3, L / 2 + 7), .4), (*g.ij(0, D + 5, L / 2 + 14), .3)], lambda i, j, k: MP_GHOST_WOOD_DARK)
    # masts with yards and torn sails
    sail = lambda i, j, k: MP_SAIL if wave(i, j, k) > -1 else MP_SAIL_DARK
    for mz in (18, 2):
        g.box(vox, -.5, .5, D, D + 30, mz - .5, mz + .5, MP_GHOST_WOOD_DARK)
        for y, half in ((D + 12, 8), (D + 24, 6)):
            g.box(vox, -half - .5, half + .5, y, y + .5, mz - .25, mz + .25, MP_GHOST_WOOD_DARK)
        for x in [n * .5 - 8 for n in range(32)]:
            for y in [D + 12.5 + n * .5 for n in range(23)]:
                if abs(x) > 8 - (y - D - 12) * .2:
                    continue
                if wave(int(x * 2), int(y * 2), mz) > 1.6 or (y < D + 14 and abs(x * 3 + mz) % 5 < 1.2):
                    continue  # holes and a ragged bottom edge
                g.box(vox, x, x + .5, y, y + .5, mz + .5, mz + 1, sail)
        g.box(glow, -.5, .5, D + 30, D + 31, mz - .5, mz + .5, MP_GHOST_GLOW)
    # the cabin at the stern (cabin walls of the generator), door gap in its south wall
    cz0, cz1, h = -L / 2 + 2, -L / 2 + 14, 7
    g.box(vox, -7, 7, D, D + h, cz0, cz0 + 1, wood)
    for s in (-1, 1):
        x0 = -7 if s < 0 else 6
        g.box(vox, x0, x0 + 1, D, D + h, cz0, cz1, wood)
        x0 = -7 if s < 0 else 2.5
        g.box(vox, x0, x0 + 4.5, D, D + h, cz1 - 1, cz1, wood)
        g.box(glow, x0 + 1.5, x0 + 3, D + 3.5, D + 5, cz1 - 1, cz1, MP_GHOST_GLOW)  # windows
    g.box(vox, -2.5, 2.5, D + 6.5, D + h, cz1 - 1, cz1, wood)
    g.box(vox, -7.5, 7.5, D + h, D + h + 1, cz0 - .5, cz1 + .5, MP_GHOST_WOOD_DARK)
    for x in [n * 1.5 - 7 for n in range(10)]:  # railing on the cabin roof
        g.box(vox, x, x + .5, D + h + 1, D + h + 2, cz0 - .5, cz0, MP_GHOST_WOOD_DARK)
        g.box(vox, x, x + .5, D + h + 1, D + h + 2, cz1, cz1 + .5, MP_GHOST_WOOD_DARK)
    g.box(glow, 5, 6, D + h + 1, D + h + 2.5, cz1 - 1, cz1, MP_GHOST_GLOW)  # a lantern on the roof
    for z in (-10, 12, 26):  # seaweed hanging from the hull
        g.box(vox, -W / 2 - .5, -W / 2, -2, 3, z, z + .5, MP_SEAWEED)
    vox.update(glow)
    return parts(Body=vox)


def gravestone():
    g, vox = Grid(SMALL), {}
    stone = lambda i, j, k: MP_MOSS if k < 2 and wave(i, j, k) > 0 else (MP_STONE_DARK if wave(i, j, k) > 1.2 else MP_STONE)
    for y in [n * .25 for n in range(12)]:  # a rounded top, leaning back a little
        half = 1.1 if y < 2.4 else 1.1 * math.sqrt(max(0.0, 1 - ((y - 2.4) / .7) ** 2))
        back = y * .08
        g.box(vox, -half, half, y, y + .25, -.3 - back, .3 - back, stone)
    g.box(vox, -.25, .25, 1.4, 2.3, .3, .5, MP_STONE_LIGHT)  # a cross carved in front
    g.box(vox, -.6, .6, 1.9, 2.1, .3, .5, MP_STONE_LIGHT)
    g.box(vox, -1.2, 1.2, 0, .5, .3, 4.2, lambda i, j, k: MP_MOSS if wave(i, j, k) > 1 else MP_DIRT)  # the grave
    return parts(Body=vox)


def dead_tree():
    g, vox = Grid(FINE), {}
    wood = lambda i, j, k: MP_DEADWOOD_DARK if wave(i, j, k) > .6 else MP_DEADWOOD
    g.tube(vox, [(*g.ij(0, 0, 0), 1.3), (*g.ij(.2, 4, 0), 1.0), (*g.ij(-.3, 8, .2), .8), (*g.ij(.2, 10, 0), .5)], wood)
    for (a, y, l, rise) in [(20, 5, 3.5, 2), (150, 6.5, 3, 2.5), (260, 7.5, 2.6, 1.5), (80, 8.5, 2.2, 2.2)]:
        x, z = math.cos(math.radians(a)) * l, math.sin(math.radians(a)) * l
        g.tube(vox, [(*g.ij(0, y, 0), .5), (*g.ij(x * .6, y + rise * .5, z * .6), .4), (*g.ij(x, y + rise, z), .3)], wood)
    for a in (40, 170, 300):  # roots
        x, z = math.cos(math.radians(a)) * 1.8, math.sin(math.radians(a)) * 1.8
        g.tube(vox, [(*g.ij(0, .6, 0), .6), (*g.ij(x, 0, z), .4)], wood)
    return parts(Body=vox)


def chapel():
    """A roofless chapel: the walls of the generator (cf frame), a pointed window in the back wall."""
    g, vox, glow = Grid(FINE), {}, {}
    stone = lambda i, j, k: MP_MOSS if k < 3 and wave(i, j, k) > .4 else (MP_STONE_DARK if (k // 2 + i // 3) % 5 == 0 else (MP_STONE_LIGHT if wave(i, j, k) > 1.3 else MP_STONE))
    g.box(vox, -8, 8, 0, .5, -7.5, 7.5, MP_STONE_DARK)
    g.box(vox, -8, 8, 0, 9, -7.5, -6.5, stone)
    for y in [5 + n * .5 for n in range(12)]:  # the window: a gap that closes in a point
        half = 1.2 * min(1, (10.5 - y) / 2.5)
        if half > 0:
            g.box(vox, -half, half, y, y + .5, -7.6, -6.4, lambda i, j, k: None)
    for p in [p for p, c in vox.items() if c is None]:
        del vox[p]
    for x in (-1.5, 1.5):  # a few gable stones above the window
        g.box(vox, x - .5, x + .5, 9, 10 - abs(x) * .3, -7.5, -6.5, stone)
    g.box(vox, -8.5, -7.5, 0, 7, -7, 7, stone)
    for z in [n * .5 - 7 for n in range(28)]:  # the right wall is broken off, ragged
        top = 4 - (1.5 if wave(0, int(z * 2), 0) > 1 else 0)
        g.box(vox, 7.5, 8.5, 0, top, z, z + .5, stone)
    g.box(vox, -8, -3, 0, 9, 6.5, 7.5, stone)
    g.box(vox, 3, 8, 0, 5, 6.5, 7.5, stone)
    g.box(vox, -2, 2, 0, 2, -6, -4, MP_STONE_LIGHT)  # altar
    g.box(vox, -2.25, 2.25, 1.75, 2.25, -6.25, -3.75, MP_STONE)
    for x in (-1.5, 1.5):  # two candles
        g.box(vox, x - .25, x + .25, 2.25, 2.75, -5.5, -5, MP_PAINT_WHITE)
        g.box(glow, x - .25, x + .25, 2.75, 3.25, -5.5, -5, MP_CANDLE_GLOW)
    for (x, z, s) in [(6, 4, 1.2), (5, -3, .9), (-5, 5, .8)]:  # rubble
        g.box(vox, x - s, x + s, 0, s, z - s, z + s, stone)
    vox.update(glow)
    return parts(Body=vox)


ROLES = [
    ("RadioHut", radio_hut, FINE), ("RadioMast", radio_mast, FINE), ("SeagullNest", seagull_nest, SMALL), ("BeachWreck", beach_wreck, FINE),
    ("Mangrove", mangrove, FINE), ("Reeds", reeds, SMALL), ("StiltHouse", stilt_house, FINE),
    ("Wreck", wreck, FINE), ("WreckBow", wreck_bow, FINE), ("SeaAnchor", sea_anchor, SMALL),
    ("GhostShip", ghost_ship, FINE), ("Gravestone", gravestone, SMALL), ("DeadTree", dead_tree, FINE), ("Chapel", chapel, FINE),
]
