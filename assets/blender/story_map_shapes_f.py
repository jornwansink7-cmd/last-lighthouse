# Story maps, set StoryMapF: the abandoned town of stage 10 (tools/story_stages_b.py). Laid by the
# CFrameValues of dress(). The houses use the builder of story_map_shapes_e.py and the floor plans of
# story_buildings_plan.py. Own palette voxel_kit.STORY_COLORS["StoryMapF"], which starts with the
# colours of StoryMapE. Frame: x = right, y = up, z = towards the front (studs).
import math

import expedition_map_shapes_a as suburb
import story_map_shapes_e as village
import voxel_kit as kit
from defense_shapes_a import FINE, parts
from expedition_map_shapes_a import Put, boards, bricks, ivy_fn, patchy, rust, wood
from island_shapes_a import wave
from outskirts_plan import FURNITURE
from story_map_shapes_a import SMALL, Grid

globals().update(kit.COLORS)
tiles = village.tiles
stone = patchy(TW_STONE_LIGHT, TW_STONE, TW_STONE_DARK, 2)
FONT = {
    "A": "010101111101101", "B": "110101110101110", "E": "111100111100111", "H": "101101111101101", "I": "111010010010111", "K": "101101110101101", "L": "100100100100111",
    "N": "111101101101101", "O": "111101101101111", "P": "111101111100100", "R": "110101110101101", "S": "111100111001111", "T": "111010010010010", "W": "101101111111101",
}


def letters(a, text, y, z, color, loose=None):
    """Letters of 1.5 x 2.5, two studs apart, in the middle; number `loose` hangs half a stud lower."""
    x0 = -len(text)
    for n, ch in enumerate(text):
        for q, bit in enumerate(FONT[ch]):
            drop = .5 if n == loose else 0
            if bit == "1": a(x0 + n * 2 + q % 3 * .5, x0 + n * 2 + q % 3 * .5 + .5, y + 2 - q // 3 * .5 - drop, y + 2.5 - q // 3 * .5 - drop, z, z + .5, color)


# --- Furniture ----------------------------------------------------------------------------------------------
goods = lambda n: (OU_RED, OU_YELLOW, OU_BLUE, OU_CREAM, OU_GREEN)[n % 5]


def furniture(put, kind):
    w, h, d = FURNITURE[kind]
    a, b = w / 2, d / 2
    if kind == "shoprack":
        put(-.5, .5, 0, h, -b, b, OU_WOOD_DARK)
        for n in range(4):
            y = n * 1.5
            put(-a, a, y, y + .5, -b, b, wood)
            for z in range(6):
                for s in (-1, 1):
                    if n < 3 and wave(z * 3, n * 5, s * 4) > -.2: put(min(s * .5, s * 1.25), max(s * .5, s * 1.25), y + .5, y + 1.25, -b + z, -b + z + .75, goods(z + n + s))
    elif kind == "medshelf":
        put(-a, a, 0, h, -b, -b + .5, OU_WHITE_DIRTY)
        for x in (-a, a - .5): put(x, x + .5, 0, h, -b, b, OU_WHITE)
        for n in range(4):
            put(-a, a, n * 1.75, n * 1.75 + .5, -b, b, OU_WHITE)
            for x in range(6):
                if n < 3 and wave(x * 5, n * 3, 2) > -.4: put(-1.5 + x * .5, -1.25 + x * .5, n * 1.75 + .5, n * 1.75 + 1.25, 0, .25, (OU_GREEN, OU_CREAM, OU_COPPER, OU_BLUE_LIGHT)[(x + n) % 4])
    elif kind == "postcounter":
        put(-a, a, 0, 3, -b, b, wood); put(-a, a, 3, 3.5, -b, b, OU_WOOD_DARK); put(-a, a, .5, 2.5, b - .5, b, lambda i, j, k: OU_WOOD_DARK if i % 5 == 0 else OU_WOOD)
        for x in (-4, -1.5, 1, 3.5): put(x, x + .5, 3.5, 7, -.25, .25, OU_BRASS)
        put(-4, 4, 6.5, 7, -.25, .25, OU_BRASS); put(-3, -2, 3.5, 4, 0, .5, OU_CREAM); put(2, 3, 3.5, 4, -.5, .5, OU_RED)
    elif kind == "pigeonholes":
        put(-a, a, 0, h, -b, -b + .5, OU_WOOD_DARK)
        for x in range(7): xx = min(-a + x, a - .5); put(xx, xx + .5, 0, h, -b, b, OU_WOOD)
        for y in range(5): put(-a, a, y * 1.5, y * 1.5 + .5, -b, b, wood)
        for n in range(24):
            if wave(n * 7, 2, 1) > -.3: x, y = n % 6, n // 6; put(-a + .5 + x, -a + 1 + x, y * 1.5 + .5, y * 1.5 + 1, 0, .25, OU_CREAM if n % 3 else OU_CARD)
    elif kind == "mailbags":
        put(-a, 0, 0, 1.5, -b, 0, OU_CARD); put(-a + .5, -.5, 1.5, 2, -b + .5, -.5, OU_CARD_DARK); put(0, a, 0, 1.5, -.5, b, OU_CARD_DARK); put(.5, 1, 1.5, 2, 0, 1, OU_CARD)
        for x, z in ((-1, .5), (-.5, 1), (.5, -1), (-1.5, 1)): put(x, x + .5, 0, .25, z, z + .25, OU_CREAM)
    elif kind == "bench":
        put(-a, a, 1, 1.5, -b, b, wood); put(-a, a, 1.5, h, -b, -b + .5, OU_WOOD)
        for x in (-a, a - .5): put(x, x + .5, 0, 1, -b, b, TW_IRON)
    elif kind == "oven":
        put(-a, a, 0, h, -b, b - .5, bricks(OU_BRICK_LIGHT, OU_BRICK, OU_BRICK_DARK)); put(-a, a, 0, 1.5, b - .5, b, OU_BRICK_DARK); put(-a, a, 5, h, b - .5, b, OU_BRICK_DARK)
        put(-1.5, 1.5, 2, 4, b - .5, b - .25, TW_OVEN_GLOW)
        for s in (-1, 1): put(s * 2 - .5, s * 2 + .5, 1.5, 5, b - .5, b, OU_BRICK)
        put(-1.5, 1.5, 4, 5, b - .5, b, OU_BRICK); put(-1, 1, h, 10, -b, -b + 1.5, OU_BRICK_DARK); put(2, 2.5, 1.5, 6.5, b, b + .25, OU_WOOD_LIGHT)
    elif kind == "flour":
        sack = patchy(OU_WHITE, OU_CREAM, OU_SAND_LIGHT)
        put(-a, 0, 0, 1, -b, b, sack); put(0, a, 0, 1, -b, b - .5, sack); put(-1, 1, 1, 2, -b, 0, sack); put(-.5, 1, 0, .25, b - .25, b + .5, OU_WHITE)
    elif kind == "counter":  # a shop counter with a till
        put(-a, a, 0, 2.5, -b, b, wood); put(-a, a, .5, 2, b - .5, b, lambda i, j, k: OU_WOOD_DARK if i % 4 == 0 else OU_WOOD); put(-a, a, 2.5, 3, -b, b, OU_CREAM)
        put(1, 2.5, 3, 4, -.5, .5, TW_IRON); put(1, 2.5, 4, 4.5, -.5, 0, OU_BRASS); put(-2.5, -1, 3, 3.5, -.5, .5, OU_CARD)
    else:
        village.furniture(put, kind)


suburb.furniture = furniture  # house() looks it up there


# --- Houses ----------------------------------------------------------------------------------------------------
def awning(light, dark, x0, x1):
    """A torn striped awning over the shop window."""
    def add(a):
        for x in range(int(x0), int(x1)):
            for n in range(6):
                if n > 3 and wave(x * 3, n, 1) > .9: continue
                a(x, x + 1, 8.5 - n * .25 // .5 * .5, 9 - n * .25 // .5 * .5, .5 + n * .5, 1 + n * .5, light if x % 2 else dark)
            if x % 3: a(x, x + 1, 7, 7.5, 3, 3.5, light if x % 2 else dark)
    return add


def house(name, wall, roof, seed, trim, text=None, colors=None, extra=None):
    def more(g, made, p):
        top = made["Roof"][0]
        greens = (OU_IVY, OU_IVY_LIGHT, OU_IVY_DARK)
        for q in [q for q, color in top.items() if color in greens and wave(q[0] // 5 + seed, q[1] // 5, 2) < 1]: del top[q]
        a = Put(g, top, 0, 0, p.d / 2)
        if p.upper:  # corner stones and a cornice under the roof
            for s in (-1, 1):
                for y in range(int(p.h) + 1, int(p.h + p.upper) - 1, 2): a(s * (p.w / 2 - .5) - .5, s * (p.w / 2 - .5) + .5, y, y + 1, 0, .5, stone)
            a(-p.w / 2, p.w / 2, p.h + p.upper - 1, p.h + p.upper - .5, 0, .5, trim)
        if text:
            half = p.w / 2
            a(-half, half, p.h - .5, p.h + 3, .5, 1, OU_WOOD_DARK); a(-half + .5, half - .5, p.h, p.h + 2.5 + .0, 1, 1.5, colors[0]); letters(a, text, p.h, 1.5, OU_CREAM, len(text) - 2)
            awning(OU_CREAM, colors[1], -half + .0, -1)(a)
        if extra: extra(g, made, p)
    return village.house(name, wall, roof, seed, trim, more)


def cross(g, made, p):
    """The green cross of the pharmacy sticks out of the front; it still has power."""
    a = Put(g, made["Roof"][0], 6, 15, p.d / 2)
    a(-.25, .25, 0, .5, .5, 1, TW_IRON); a(-.5, .5, -1.5, 1.5, 1, 1.5, TW_CROSS_GLOW); a(-1.5, 1.5, -.5, .5, 1, 1.5, TW_CROSS_GLOW); a(-.5, .5, -.5, .5, .5, 1, TW_IRON)


def pretzel(g, made, p):
    a = Put(g, made["Roof"][0], 6.5, 15, p.d / 2)
    a(-.25, .25, 1.5, 2, .5, 2.5, TW_IRON)
    for x0, x1, y0, y1 in ((-1.5, -1, -.5, 1), (1, 1.5, -.5, 1), (-1.5, 0, 1, 1.5), (0, 1.5, 1, 1.5), (-1, 1, -1, -.5), (-.5, .5, -.5, 1)): a(x0, x1, y0, y1, 1.5, 2, OU_COPPER)


def clock(g, made, p):
    """The clock of the post office stopped in the night of the storm."""
    a = Put(g, made["Roof"][0], 0, p.h + p.upper + 1, p.d / 2)
    a(-2.5, 2.5, -1, 5, -1.5, 1, stone); a(-3, 3, 5, 5.5, -2, 1.5, TW_STONE_DARK); a(-1.5, 1.5, .5, 3.5, 1, 1.5, OU_CREAM); a(-2, 2, 0, .5, 1, 1.5, OU_BRASS); a(-2, 2, 3.5, 4, 1, 1.5, OU_BRASS)
    a(-.25, .25, 2, 3, 1.5, 1.75, OU_BLACK); a(0, 1, 1.75, 2.25, 1.5, 1.75, OU_BLACK)


# --- The square ------------------------------------------------------------------------------------------------
def fountain():
    g, vox = Grid(FINE), {}
    for i in range(-13, 13):
        for j in range(-13, 13):
            r = math.hypot(i + .5, j + .5) * .5
            x, z = i * .5, j * .5
            if r <= 6: g.box(vox, x, x + .5, 0, .5 if r < 5 else 1.5, z, z + .5, (OU_LEAF_DARK if wave(i // 2, j // 2, 0) > .6 else TW_TILE_DARK) if r < 5 else stone)
            if 4.8 < r <= 6.4: g.box(vox, x, x + .5, 1.5, 2, z, z + .5, OU_MOSS if wave(i // 3, j // 3, 1) > 1.3 else TW_STONE_LIGHT)
            if r <= 1.2: g.box(vox, x, x + .5, .5, 4.5, z, z + .5, stone)
            if r <= 2.4: g.box(vox, x, x + .5, 3.5 if r < 1.6 else 4, 4.5, z, z + .5, TW_STONE)
    g.box(vox, -.5, .5, 4.5, 6.5, -.5, .5, TW_VERDIGRIS); g.box(vox, -1, 1, 5, 6, -.5, .5, TW_VERDIGRIS); g.box(vox, -.5, .5, 6.5, 7.5, -.5, .5, TW_VERDIGRIS)  # a small statue
    g.box(vox, 1, 1.5, 5.5, 7.5, -.25, .25, TW_VERDIGRIS)
    for n in range(7): x, z = math.cos(n * .9) * 6.5, math.sin(n * .9) * 6.5; g.box(vox, round(x * 2) / 2, round(x * 2) / 2 + .5, 0, .5 + n % 3 * .5, round(z * 2) / 2, round(z * 2) / 2 + .5, OU_GRASS)
    return parts(Body=vox)


def sewer_gate():
    """The walls round the stair hole (10 x 28, behind the origin) and the arch over the grate."""
    g, vox = Grid(FINE), {}
    mossy = lambda i, j, k: OU_MOSS if wave(i // 3, j // 3, k // 2) > 1.7 else (TW_STONE_DARK if k % 3 == 0 or (i + j + k // 3 * 3) % 6 == 0 else TW_STONE)
    for s in (-1, 1):
        x = 5 if s > 0 else -6
        g.box(vox, x, x + 1, 0, 4, -28, 0, mossy); g.box(vox, x - (.5 if s < 0 else 0), x + (1.5 if s > 0 else 1), 4, 4.5, -28, 0, TW_STONE_LIGHT)
        g.box(vox, 5 if s > 0 else -6.5, 6.5 if s > 0 else -5, 0, 10, -1, .5, mossy); g.box(vox, 4.5 if s > 0 else -7, 7 if s > 0 else -4.5, 0, 1, -1.5, 1, TW_STONE_DARK)
        for z in range(-27, -2, 5): g.box(vox, x + .25 // .5 * .5, x + .5, 4.5, 6, z, z + .5, TW_IRON)
        g.box(vox, x, x + .5, 6, 6.5, -28, -1, lambda i, j, k: OU_RUST if wave(j // 4, 1, 1) > 1 else TW_IRON)
    g.box(vox, -6, 6, 0, 4, -29, -28, mossy); g.box(vox, -6.5, 6.5, 4, 4.5, -29.5, -28, TW_STONE_LIGHT)
    g.box(vox, -6.5, 6.5, 10, 11.5, -1, .5, TW_IRON_DARK); g.box(vox, -7, 7, 11.5, 12, -1.5, 1, TW_STONE_LIGHT); g.box(vox, -7, 7, 9.5, 10, -1.5, 1, TW_STONE_LIGHT)
    for n in range(12): x = -6.5 + n * 1.1 // .5 * .5; g.box(vox, x, x + .5, 9.5 - n * 5 % 4 * .5, 12, .5, 1, ivy_fn) if n < 4 or n > 9 else None
    return parts(Body=vox)


def sewer_grate():
    g, door = Grid(FINE), {}
    bar = lambda i, j, k: OU_RUST if wave(i // 2, 0, k // 3) > 1.2 else TW_IRON
    for n in range(11): x = -5 + n if n < 10 else 4.5; g.box(door, x, x + .5, 0, 9.5, -.25, .25, bar)
    for y in (0, 4, 9): g.box(door, -5, 5, y, y + .5, -.5, .5, TW_IRON_DARK)
    g.box(door, -4, -2.5, 3.5, 5, 0, 1, rust); g.box(door, -3.5, -3, 4, 4.5, 1, 1.25, OU_BLACK)
    return parts(Door=door)


def town_bench():
    g, vox = Grid(SMALL), {}
    for s in (-1, 1): g.box(vox, s * 2 - .25, s * 2 + .25, 0, 1.25, -.75, .75, TW_IRON); g.box(vox, s * 2 - .25, s * 2 + .25, 1.25, 3, -.75, -.5, TW_IRON)
    for n, z in enumerate((-.5, 0, .5)): g.box(vox, -2.75, 2.75 if n != 2 else .75, 1.25, 1.5, z, z + .25, wood)
    for y in (1.75, 2.5): g.box(vox, -2.75, 2.75, y, y + .5, -.5, -.25, wood)
    return parts(Body=vox)


def town_planter():
    """A stone tub; the tree in it is dead, the weeds are not."""
    g, vox = Grid(FINE), {}
    g.box(vox, -2, 2, 0, 2, -2, 2, stone); g.box(vox, -2.5, 2.5, 1.5, 2, -2.5, 2.5, TW_STONE_LIGHT); g.box(vox, -1.5, 1.5, 2, 2.5, -1.5, 1.5, OU_MUD); g.box(vox, -.5, .5, 2.5, 8, -.5, .5, OU_BARK)
    for n, (dx, dz, y, long) in enumerate(((1, 0, 5, 5), (-1, 0, 6, 4), (0, 1, 7, 4), (0, -1, 5.5, 5), (1, 0, 8, 2))):
        for q in range(long): x, z, yy = dx * (q + 1) * .5, dz * (q + 1) * .5, y + q * .5; g.box(vox, x - .5 if dx < 0 else x, x + .5 if dx >= 0 else x, yy, yy + .5, z - (.5 if dz < 0 else 0), z + (.5 if dz >= 0 else 0), OU_BARK_DARK)
    for n in range(10): x, z = -1.5 + n * 7 % 6 * .5, -1.5 + n * 3 % 6 * .5; g.box(vox, x, x + .5, 2.5, 3 + n % 3 * .5, z, z + .5, OU_GRASS if n % 2 else OU_GRASS_LIGHT)
    return parts(Body=vox)


def street_weeds():
    g, vox = Grid(SMALL), {}
    for n in range(26):
        x, z = math.cos(n * 2.4) * n * .09, math.sin(n * 2.4) * n * .09
        x, z = round(x * 4) / 4, round(z * 4) / 4
        g.box(vox, x, x + .25, 0, .5 + n * 5 % 7 * .25, z, z + .25, (OU_GRASS, OU_GRASS_DARK, OU_GRASS_LIGHT, OU_DRY)[n % 4])
        if n % 9 == 4: g.box(vox, x, x + .25, .5 + n * 5 % 7 * .25, .75 + n * 5 % 7 * .25, z, z + .25, OU_YELLOW)
    return parts(Body=vox)


# --- The pumping station: 72 x 26 x 62 round the hall of the boss, seen from outside and from below ---------------
def pump_station():
    g = Grid(1)
    ends, sides, top = {}, {}, {}

    def wall(inside):  # course of light stone every eight studs, tiles on the inside
        def fn(i, j, k):
            if inside(i, j): return TW_TILE_DARK if k % 6 == 0 else (TW_TILE_LIGHT if wave(i // 4, j // 4, k // 3) > 1.6 else TW_TILE)
            if k in (6, 7, 14) or k > 22: return TW_STONE
            return TW_BRICK_DARK if wave(i // 3, j // 3, k // 2) < -1.7 else (TW_BRICK_LIGHT if wave(i // 4, j // 4, k // 2) > 1.6 else TW_BRICK)
        return fn
    for s in (-1, 1):
        x0 = 34 if s > 0 else -36
        g.box(sides, x0, x0 + 2, 0, 24, -31, 31, wall(lambda i, j: abs(i + .5) < 35))
        for n in range(5):  # tall arched windows
            z = -22 + n * 11
            g.box(sides, x0, x0 + 2, 9, 19, z - 3, z + 3, TW_STONE_DARK)
            for y0, y1, r in ((10, 17, 2), (17, 18, 1)): g.box(sides, x0, x0 + 2, y0, y1, z - r, z + r, lambda i, j, k: TW_IRON_DARK if k in (13, 16) else (OU_GLASS if wave(i, j // 1, k // 3) > 1.1 else TW_WINDOW_GLOW))
        for n in range(6):  # buttresses
            z = -29 + n * 11.6 // 1
            b0, b1 = (36, 38) if s > 0 else (-38, -36)
            g.box(sides, b0, b1, 6, 21, z, z + 2, TW_BRICK_DARK); g.box(sides, b0, b1, 21, 22, z, z + 2, TW_STONE_LIGHT)
        p0 = 32 if s > 0 else -34
        for y in (3, 5): g.box(sides, p0, p0 + 1, y, y + 1, -29, 29, lambda i, j, k: TW_IRON if j % 10 == 0 else (OU_RUST if wave(j // 4, k, 2) > 1.4 else TW_PIPE))  # pipes inside
    for s in (-1, 1):
        z0 = 29 if s > 0 else -31
        g.box(ends, -34, 34, 0, 24, z0, z0 + 2, wall(lambda i, j: abs(j + .5) < 30))
    a = Put(g, ends, 0, 0, 31)
    a(-13, 13, 14, 20, -1, 0, TW_IRON_DARK)  # the sign: its text is on the block STADSGEMAAL
    a(-14, 14, 20, 21, 0, 1, TW_STONE_LIGHT); a(-14, 14, 13, 14, 0, 1, TW_STONE_LIGHT); a(-14, -13, 14, 20, 0, 1, TW_STONE_LIGHT); a(13, 14, 14, 20, 0, 1, TW_STONE_LIGHT)
    a(-7, 7, 6, 13, 0, 1, TW_STONE); a(-5, 5, 6, 13, 0, 1, lambda i, j, k: TW_IRON_DARK if i in (-1, 0) or k == 9 else TW_IRON); a(-6, 6, 8, 9, 1, 2, OU_WOOD); a(-6, 6, 11, 12, 1, 2, OU_WOOD_LIGHT)
    for x in (-26, -19, 18, 25):  # windows in the front
        a(x - 2, x + 3, 9, 19, -2, 0, TW_STONE_DARK); a(x - 1, x + 2, 10, 18, -2, 0, lambda i, j, k: TW_IRON_DARK if k in (13, 16) else (OU_GLASS if wave(i, 3, k // 3) > .9 else TW_WINDOW_GLOW))
    for x in (-32, 31): a(x, x + 2, 6, 22, 0, 1, TW_BRICK_DARK)
    for n in range(24):  # ivy on the front
        x = -34 + n if n < 12 else 10 + n
        a(x, x + 1, 6, 9 + n * 7 % 9, 0, 1, ivy_fn) if n % 4 else None
    slab = lambda i, j, k: OU_MOSS if k == 25 and wave(i // 4, j // 4, 0) > 1.5 else (OU_ROOF_DARK if (i // 6 + j // 6) % 2 else OU_ROOF_GREY)
    g.box(top, -37, 37, 24, 26, -32, 32, slab)
    for x0, x1, z0, z1 in ((-37, 37, 31, 32), (-37, 37, -32, -31), (-37, -36, -32, 32), (36, 37, -32, 32)): g.box(top, x0, x1, 26, 27, z0, z1, TW_STONE_LIGHT)
    for z in range(-24, 25, 12):  # beams under the roof
        g.box(top, -34, 34, 23, 24, z, z + 1, TW_IRON)
        g.box(top, -34, 34, 20, 21, z, z + 1, TW_IRON_DARK)
        for x in range(-32, 33, 8): g.box(top, x, x + 1, 21, 23, z, z + 1, TW_IRON)
    g.box(top, -10, 10, 26, 28, -14, 14, TW_IRON); g.box(top, -9, 9, 28, 29, -13, 13, lambda i, j, k: TW_IRON_DARK if i % 6 == 0 or j % 7 == 0 else OU_GLASS)  # roof light
    g.box(top, -31, -25, 26, 42, -24, -18, lambda i, j, k: TW_BRICK_DARK if k % 5 == 0 else TW_BRICK); g.box(top, -32, -24, 42, 43, -25, -17, TW_STONE); g.box(top, -29, -27, 43, 44, -22, -20, OU_BLACK)
    g.box(top, 18, 26, 26, 31, -22, -14, lambda i, j, k: OU_RUST if wave(i // 2, j // 2, k) > 1.3 else TW_PIPE); g.box(top, 17, 27, 31, 32, -23, -13, TW_PIPE_DARK)  # a water tank
    return parts(Ends=ends, Sides=sides, Roof=top)


ROLES = [
    ("TownShop", house("TownShop", bricks(OU_BRICK_LIGHT, OU_BRICK, OU_BRICK_DARK), tiles(OU_ROOF_GREY, OU_ROOF_DARK), 1, TW_STONE_LIGHT, "WINKEL", (OU_BLUE_DARK, OU_BLUE)), FINE),
    ("TownPharmacy", house("TownPharmacy", bricks(TW_TILE_LIGHT, TW_TILE, TW_TILE_DARK), tiles(OU_ROOF_BROWN, OU_ROOF_BROWN_DARK), 5, OU_WHITE, "APOTHEEK", (OU_GREEN_DARK, OU_GREEN), cross), FINE),
    ("TownPost", house("TownPost", bricks(OU_SAND_LIGHT, OU_SAND, OU_SAND_DARK), tiles(OU_ROOF_GREY, OU_ROOF_DARK), 3, TW_STONE_DARK, "POST", (OU_RED_DARK, OU_RED), clock), FINE),
    ("TownBakery", house("TownBakery", bricks(TW_PLUM_LIGHT, TW_PLUM, TW_PLUM_DARK), tiles(OU_ROOF_RED, OU_ROOF_RED_DARK), 7, OU_CREAM, "BAKKER", (OU_WOOD, OU_COPPER), pretzel), FINE),
    ("TownHomeA", house("TownHomeA", bricks(OU_BLUE_WALL_LIGHT, OU_BLUE_WALL, OU_BLUE_WALL_DARK), tiles(OU_ROOF_RED, OU_ROOF_RED_DARK), 2, OU_WHITE), FINE),
    ("TownHomeB", house("TownHomeB", bricks(OU_BRICK_LIGHT, OU_BRICK, OU_BRICK_DARK), tiles(OU_ROOF_GREY, OU_ROOF_DARK), 4, OU_CREAM), FINE),
    ("TownHomeRuin", house("TownHomeRuin", boards(OU_GREEN_WALL_LIGHT, OU_GREEN_WALL, OU_GREEN_WALL_DARK), tiles(OU_ROOF_BROWN, OU_ROOF_BROWN_DARK), 6, OU_WHITE_DIRTY), FINE),
    ("TownHomeD", house("TownHomeD", bricks(OU_SAND_LIGHT, OU_SAND, OU_SAND_DARK), tiles(OU_ROOF_BROWN, OU_ROOF_BROWN_DARK), 8, TW_STONE_DARK), FINE),
    ("Fountain", fountain, FINE), ("SewerGate", sewer_gate, FINE), ("SewerGrate", sewer_grate, FINE), ("TownBench", town_bench, SMALL), ("TownPlanter", town_planter, FINE),
    ("StreetWeeds", street_weeds, SMALL), ("PumpStation", pump_station, 1),
]
