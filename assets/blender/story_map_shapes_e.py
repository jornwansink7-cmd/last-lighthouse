# Story maps, set StoryMapE: the fishing village of stage 1 and the pirate village and fort of stage 8.
# Laid by the CFrameValues of dress() in tools/generate_story_maps.py. The houses use the builder of
# expedition_map_shapes_a.py and the floor plans of story_buildings_plan.py. Own palette
# voxel_kit.STORY_COLORS["StoryMapE"], which starts with the colours of ExpMapA.
# Frame: x = right, y = up, z = towards the front (studs).
import math

import expedition_map_shapes_a as suburb
import story_buildings_plan as plans
import voxel_kit as kit
from defense_shapes_a import FINE, parts
from expedition_map_shapes_a import Put, boards, ivy, patchy, rust, wood
from island_shapes_a import wave
from outskirts_plan import FURNITURE, PLANS
from story_map_shapes_a import SMALL, Grid

globals().update(kit.COLORS)

net = lambda i, j, k: MT_NET_DARK if (i + j + k) % 3 == 0 else MT_NET
straw = lambda i, j, k: MT_THATCH_DARK if (i * 2 + j) % 5 == 0 or wave(i // 2, j // 2, k // 2) < -1.8 else (MT_THATCH_LIGHT if wave(i, j // 3, k) > 1.2 else MT_THATCH)
FONT = {"H": "101101111101101", "A": "010101111101101", "V": "101101101101010", "E": "111100111100111", "N": "111101101101101"}


def tiles(mid, dark):
    """Old roof tiles: moss, and a stripe of darker tiles now and then."""
    return lambda i, j, k: OU_MOSS if wave(i // 3, j // 3, 0) > 1.6 else (dark if (i + (j // 2) % 2) % 3 == 0 else mid)


def fort_stone(i, j, k):
    """Big rough blocks, moss in the joints near the ground."""
    row = k // 3
    if k % 3 == 0 or (i + j + row % 2 * 3) % 7 == 0:
        return OU_MOSS if k < 9 and wave(i // 2, j // 2, row) > .9 else MT_FORT_DARK
    return MT_FORT_LIGHT if wave((i + j + row % 2 * 3) // 7, row, 0) > 1 else MT_FORT


def drift(i, j, k):
    """Upright driftwood boards."""
    n = (i + j) // 2
    return MT_DRIFT_DARK if (i + j) % 4 == 0 else (MT_DRIFT_LIGHT if wave(n, 0, k // 9) > 1.1 else MT_DRIFT)


# --- Furniture --------------------------------------------------------------------------------------------
suburb_furniture = suburb.furniture


def furniture(put, kind):
    w, h, d = FURNITURE[kind]
    a, b = w / 2, d / 2
    if kind == "cot":
        for x in (-a, a - .5):
            for z in (-b, b - .5): put(x, x + .5, 0, 1, z, z + .5, OU_WOOD_DARK)
        put(-a, a, 1, 1.5, -b, b, wood); put(-a, a, 1.5, 2, -b + 2, b, lambda i, j, k: OU_RED_DARK if j % 4 == 0 else OU_BLUE_DARK); put(-a + .5, a - .5, 1.5, 2, -b, -b + 1.5, OU_CREAM); put(-a, a, 1, 3, -b, -b + .5, OU_WOOD_DARK)
    elif kind == "stove":
        put(-a, a, 0, 3, -b, b, OU_BLACK); put(-a, a, 3, h, -b, b, OU_METAL_DARK); put(-.5, .5, 1, 2, b - .5, b, MT_EMBER_GLOW); put(-.5, .5, h, 8.4, -b, -b + 1, rust); put(-1, .5, h, h + 1, 0, 1, OU_COPPER)
    elif kind == "smalltable":
        put(-a, a, 2, 2.5, -b, b, wood)
        for x in (-a, a - .5):
            for z in (-b, b - .5): put(x, x + .5, 0, 2, z, z + .5, OU_WOOD_DARK)
        put(-1, 0, 2.5, 2.75, -.5, .5, OU_CREAM); put(.5, 1, 2.5, 3.5, 0, .5, OU_GREEN)
    elif kind == "nets":
        put(-a, a, 0, .5, -b, b, net); put(-a + .5, a - .5, .5, 1, -b + .5, b, net); put(-1, 1, 1, 1.5, -.5, 1, net)
        for x, z in ((-1.5, 1), (.5, -1), (1, 1)): put(x, x + .5, 1, 1.5, z, z + .5, OU_RED)
    elif kind == "boatframe":  # a boat upside down on trestles
        for z in (-b + 1, b - 1.5): put(-a, a, 1, 1.5, z, z + .5, OU_WOOD_DARK); put(-a, -a + .5, 0, 1, z, z + .5, OU_WOOD_DARK); put(a - .5, a, 0, 1, z, z + .5, OU_WOOD_DARK)
        for n in range(16):
            z = -b + n * .5; r = 2 * math.sqrt(max(0, 1 - (abs(z + .25) / 4.3) ** 3))
            for k in range(4):
                q = max(.5, round((r - k * k * .17) * 2) / 2)
                put(-q, q, 1.5 + k * .5, 2 + k * .5, z, z + .5, OU_RED if k == 3 else (OU_BLUE if (k + n // 5) % 3 else OU_BLUE_LIGHT))
    elif kind == "mapdesk":
        put(-a, -a + 1.5, 0, 2.5, -b, b, OU_WOOD_DARK); put(a - 1.5, a, 0, 2.5, -b, b, OU_WOOD_DARK); put(-a, a, 2.5, h, -b, b, wood)
        put(-2, 1, h, h + .25, -1, 1, lambda i, j, k: OU_BLUE_LIGHT if wave(i // 2, j // 2, 0) > 0 else OU_CREAM); put(1.5, 2, h, h + 1, -.5, 0, OU_BRASS); put(-a, -a + .5, h, h + .5, 0, .5, OU_RED)
        put(-1, 1, 0, 1.5, b, b + 1.5, wood); put(-1, 1, 1.5, 3.5, b + 1, b + 1.5, OU_WOOD_DARK)
    elif kind == "scope":
        for x, z in ((-a, -b), (a - .5, -b), (-.25, b - .5)): put(x, x + .5, 0, 3, z, z + .5, OU_WOOD_DARK)
        put(-.5, .5, 3, 3.5, -.5, .5, OU_BRASS); put(-.5, .5, 3.5, h, -1.5, 1, OU_BRASS); put(-.5, .5, 3.5, h, -2, -1.5, OU_BLACK)
    elif kind == "hammock":
        for z in (-b, b - .5): put(-.25, .25, 0, 5, z, z + .5, OU_WOOD_DARK); put(-1, 1, 0, .5, z, z + .5, OU_WOOD_DARK)
        for n in range(12):
            z = -b + .5 + n * .5; y = 2 + abs(n - 5.5) ** 2 * .06
            put(-1, 1, y, y + .5, z, z + .5, OU_SAND if n % 3 else OU_RED_DARK)
            for s in (-1, 1): put(s * 1.25 - .25, s * 1.25 + .25, y + .5, y + 1, z, z + .5, OU_SAND_DARK)
    elif kind == "kegs":
        for n, (x, y) in enumerate(((-2, 0), (0, 0), (-1, 2))):
            put(x, x + 2, y + .5, y + 1.5, -b, b, wood); put(x + .5, x + 1.5, y, y + 2, -b, b, wood); put(x, x + 2, y + .5, y + 1.5, -b + .5, -b + 1, OU_METAL_DARK); put(x, x + 2, y + .5, y + 1.5, b - 1, b - .5, OU_METAL_DARK)
            put(x + .75, x + 1.25, y + .5, y + 1, b, b + .5, OU_BRASS)
        put(1, 1.5, 2, 3, 0, .5, OU_GREEN)
    elif kind == "junk":
        put(-a, 0, 0, 1, -b, 0, OU_CRATE); put(-a, 0, 1, 1.5, -b, 0, OU_CRATE_DARK); put(0, a, 0, .5, -1, b, patchy(OU_SAND_LIGHT, OU_SAND, OU_SAND_DARK)); put(.5, 1.5, .5, 1, -.5, .5, OU_SAND); put(-1, -.5, 0, 1, .5, 1, OU_GREEN); put(-.5, .5, 0, .5, 0, .5, OU_BRASS)
    elif kind == "weaponrack":
        put(-a, a, 0, .5, -b, b, OU_WOOD_DARK); put(-a, a, 3.5, 4, -b, -b + .5, OU_WOOD_DARK); put(-a, -a + .5, 0, h, -b, b, OU_WOOD); put(a - .5, a, 0, h, -b, b, OU_WOOD)
        for n in range(3): x = -1.25 + n * 1.1; put(x, x + .25, 1.5, 5, 0, .25, OU_METAL_LIGHT); put(x - .25, x + .5, 1.5, 1.75, 0, .25, OU_BRASS); put(x, x + .25, .5, 1.5, 0, .25, OU_WOOD_DARK)
    else:
        suburb_furniture(put, kind)


suburb.furniture = furniture  # house() looks it up there


def house(name, wall, roof, seed, trim, extra=None):
    make = suburb.house(name, wall, roof, seed, trim)

    def build():
        made = make()
        p, g = PLANS[name], Grid(FINE)
        walls, inside = made["Walls"][0], made["Inside"][0]
        greens = (OU_IVY, OU_IVY_LIGHT, OU_IVY_DARK)
        for q in [q for q, color in walls.items() if color in greens and wave(q[0] // 5 + seed, q[1] // 5, 2) < 1]: del walls[q]  # leave a few plants
        if roof is straw: thatched(g, made["Roof"][0], p)
        x, y, z = plans.door_lamp(p)
        z = p.d / 2
        g.box(walls, x - .5, x + .5, y + .5, y + 1, z, z + 1.5, OU_METAL_DARK)     # the hood over the lamp beside the door
        g.box(inside, -.25, .25, p.h - .9, p.h, -.25, .25, OU_BLACK)              # the cord of the lamp inside
        if extra: extra(g, made, p)
        return made
    return build


def thatched(g, top, p):
    """No chimney on a pirate's hut, and a ridge of straw."""
    run = p.d / 2 + 1
    for q, color in list(top.items()):
        if color == OU_ROOF_DARK: top[q] = MT_THATCH_DARK
        if color in (OU_BRICK, OU_BRICK_LIGHT, OU_BRICK_DARK, OU_CONCRETE_DARK):
            y = p.h + p.rise / run * (run - abs((q[1] + .5) * g.v))
            if y - 1 <= q[2] * g.v <= y: top[q] = straw(*q)
            else: del top[q]


def sign(g, made, p):
    a = Put(g, made["Roof"][0], 0, 0, p.d / 2)
    a(-6, 6, 8.5, 12, 1, 1.5, OU_WOOD_DARK); a(-5.5, 5.5, 9, 11.5, 1.5, 2, OU_BLUE_DARK)
    for n, ch in enumerate("HAVEN"):
        for q, bit in enumerate(FONT[ch]):
            if bit == "1": a(-5 + n * 2 + q % 3 * .5, -4.5 + n * 2 + q % 3 * .5, 11 - q // 3 * .5, 11.5 - q // 3 * .5, 2, 2.5, OU_CREAM)
    a(3, 3.5, 12, 13, 1, 1.5, OU_METAL_DARK)


def floats(g, made, p):
    """Floats and an oar on the front wall."""
    a = Put(g, made["Walls"][0], 0, 0, p.d / 2)
    for n, x in enumerate((-p.w / 2 + .5, -p.w / 2 + 1.5)): a(x, x + 1, 2 + n * 1.5, 3 + n * 1.5, .5, 1.5, (OU_RED, OU_YELLOW)[n]); a(x + .25, x + .75, 3 + n * 1.5, 8, .5, 1, OU_SAND_DARK)
    a(p.w / 2 - 1, p.w / 2 - .5, .5, 7.5, .5, 1, OU_WOOD_LIGHT); a(p.w / 2 - 1.5, p.w / 2, 5.5, 7.5, .5, 1, OU_WOOD_LIGHT)


def skull(a, x, y, z, color):
    for q, bit in enumerate("0111011111101011111101110"):
        if bit == "1": a(x - 1.5 + q % 5 * .5, x - 1 + q % 5 * .5, y - q // 5 * .5, y + .5 - q // 5 * .5, z, z + .5, color)


def skull_board(g, made, p):
    a = Put(g, made["Roof"][0], 0, 0, p.d / 2)
    a(-2.5, 2, 8, 11.5, 1.5, 2, OU_WOOD_DARK); skull(a, 0, 10.5, 2, OU_CREAM)


# --- Outside ------------------------------------------------------------------------------------------------
def well():
    g, vox = Grid(FINE), {}
    for i in range(-6, 6):
        for j in range(-6, 6):
            r = math.hypot(i + .5, j + .5) * .5
            if r <= 2.6: g.box(vox, i * .5, i * .5 + .5, 0, .5 if r < 1.7 else 2.5, j * .5, j * .5 + .5, OU_BLUE_DARK if r < 1.7 else fort_stone)
            if 1.6 < r <= 3: g.box(vox, i * .5, i * .5 + .5, 2, 2.5, j * .5, j * .5 + .5, OU_CONCRETE)
    for s in (-1, 1): g.box(vox, s * 2.25 - .25, s * 2.25 + .25, 2.5, 6, -.25, .25, OU_WOOD_DARK)
    g.box(vox, -2.5, 3.5, 4.5, 5, -.25, .25, OU_WOOD); g.box(vox, 3.5, 4, 4, 5, -.25, .25, OU_METAL_DARK)
    g.box(vox, -.25, .25, 3.5, 4.5, -.25, .25, OU_SAND); g.box(vox, -.5, .5, 2.5, 3.5, -.5, .5, wood)
    for n in range(6): 
        for s in (-1, 1): g.box(vox, -3.5, 3.5, 6 + n * .5, 6.5 + n * .5, min(s * (3 - n * .5), s * (2.5 - n * .5)) - (.5 if s < 0 else 0), max(s * (3 - n * .5), s * (2.5 - n * .5)), tiles(OU_ROOF_RED, OU_ROOF_RED_DARK))
    return parts(Body=vox)


def drying_rack():
    g, vox = Grid(SMALL), {}
    for s in (-1, 1):
        g.box(vox, s * 3 - .25, s * 3 + .25, 0, 4.25, -.25, .25, wood)
        for n in range(5): g.box(vox, s * 3 - .25, s * 3 + .25, n * .5, n * .5 + .5, -1.25 + n * .25, -1 + n * .25, OU_WOOD_DARK); g.box(vox, s * 3 - .25, s * 3 + .25, n * .5, n * .5 + .5, 1 - n * .25, 1.25 - n * .25, OU_WOOD_DARK)
    g.box(vox, -3.5, 3.5, 3.75, 4.25, -.25, .25, OU_WOOD)
    for i in range(-11, 11):
        low = 1 + abs(math.sin(i * .35)) * 1.2
        for k in range(int(low * 4), 15):
            if i % 3 == 0 or k % 3 == 0: vox[(i, 0, k)] = MT_NET if (i + k) % 5 else MT_NET_DARK
    for x in (-2, .25, 1.75): g.box(vox, x, x + .5, 2.25, 3.75, .25, .5, lambda i, j, k: OU_METAL_LIGHT if k > 9 else OU_METAL)      # fish
    return parts(Body=vox)


def beach_rowboat():
    g, vox = Grid(FINE), {}
    for n in range(-9, 9):
        z = n / 2; w = max(.5, round(2 * math.sqrt(max(0, 1 - (abs(z + .25) / 4.8) ** 3)) * 2) / 2)
        g.box(vox, -w, w, 0, .5, z, z + .5, OU_BLUE_DARK)
        for s in (-1, 1):
            x = s * w
            if (n, s) in ((-3, 1), (-2, 1)): continue
            g.box(vox, x - (.5 if s > 0 else 0), x + (0 if s > 0 else .5), .5, 1.5 + (.5 if abs(n) > 6 else 0), z, z + .5, OU_WHITE_DIRTY if n % 7 == 0 else (OU_BLUE if n % 4 else OU_BLUE_LIGHT))
    g.box(vox, -1.5, 1.5, 1, 1.5, -.5, .5, wood); g.box(vox, -1.5, 1.5, 1, 1.5, 2, 2.5, wood); g.box(vox, -.5, .5, .5, 1, -3.5, -1.5, net); g.box(vox, 1, 1.5, 1.5, 2, -3.5, 3.5, OU_WOOD_LIGHT)
    return parts(Body=vox)


def flag(height, cloth, mark):
    def build():
        g, vox = Grid(SMALL), {}
        g.box(vox, -.75, .75, 0, .75, -.75, .75, OU_CONCRETE_DARK); g.box(vox, -.25, .25, .75, height, -.25, .25, wood); g.box(vox, -.5, .5, height, height + .5, -.5, .5, OU_BRASS)
        for n in range(20):
            x, z = .25 + n * .25, round(math.sin(n * .5) * 1.5) * .25
            low = height - 3.25 + (.5 if n > 16 and n % 2 else 0)
            g.box(vox, x, x + .25, low, height - .25, z, z + .25, cloth(n) if callable(cloth) else cloth)
            if mark:
                for q, bit in enumerate("0111011111101011111101110"):
                    if bit == "1" and q % 5 == (n - 5) // 2 and 5 <= n < 15: g.box(vox, x, x + .25, height - .75 - q // 5 * .5, height - .25 - q // 5 * .5, z - .25, z + .5, OU_CREAM)
        return parts(Body=vox)
    return build


def pirate_fire():
    g, vox = Grid(FINE), {}
    for n in range(10):
        a = n * math.pi / 5; x, z = math.cos(a) * 2.4, math.sin(a) * 2.4
        g.box(vox, round(x * 2) / 2 - .5, round(x * 2) / 2 + .5, 0, 1, round(z * 2) / 2 - .5, round(z * 2) / 2 + .5, OU_CONCRETE if n % 3 else OU_CONCRETE_DARK)
    g.box(vox, -2, 2, 0, .5, -2, 2, OU_BLACK); g.box(vox, -1.5, 1.5, .5, 1, -.5, .5, OU_BURNT); g.box(vox, -.5, .5, .5, 1, -1.5, 1.5, OU_BURNT)
    for s in (-1, 1): g.box(vox, s * 3 - .25, s * 3 + .25, 0, 5, -.25, .25, OU_WOOD_DARK)
    g.box(vox, -3, 3, 4.5, 5, -.25, .25, OU_WOOD); g.box(vox, -.25, .25, 4, 4.5, -.25, .25, OU_METAL_DARK); g.box(vox, -1, 1, 2.5, 4, -1, 1, OU_BLACK); g.box(vox, -.5, .5, 4, 4.25, -.5, .5, OU_GREEN)
    return parts(Body=vox)


def gold_pile():
    g, vox = Grid(SMALL), {}
    coin = lambda i, j, k: MT_GOLD_DARK if wave(i, j, k) < -.8 else (MT_GOLD_LIGHT if wave(i, j, k) > 1.3 else MT_GOLD)
    for i in range(-7, 7):
        for j in range(-7, 7):
            y = 1.3 - math.hypot(i + .5, j + .5) * .19 + wave(i, j, 0) * .1
            if y > .1: g.box(vox, i * .25, i * .25 + .25, 0, y, j * .25, j * .25 + .25, coin)
    g.box(vox, -.25, .5, 1, 1.5, -.25, .25, MT_GOLD_GLOW); g.box(vox, -1.25, -.75, .5, 1.25, .25, .75, OU_RED); g.box(vox, .75, 1, .5, 1.5, -.5, -.25, MT_GOLD_LIGHT); g.box(vox, .5, 1.25, 1.5, 1.75, -.75, 0, MT_GOLD_LIGHT)
    return parts(Body=vox)


# --- The fort: origin in the middle of the court; the gate looks at -z (stage8 in tools/story_stages_b.py) ------
def fort():
    g = Grid(FINE)
    sides, ends, room = {}, {}, {}
    plank = lambda i, j, k: OU_WOOD_DARK if j % 3 == 0 else wood(i, j, k)
    def battlement(vox, x0, x1, z0, z1, along):
        a, b = (x0, x1) if along == "x" else (z0, z1)
        n, q = 0, a
        while q < b - 1:
            if wave(n * 3, int(x0), 1) > -1.9:                          # one is missing here and there
                top = 12.5 if n % 5 else 12
                if along == "x": g.box(vox, q, q + 2, 11, top, z0, z1, fort_stone)
                else: g.box(vox, x0, x1, 11, top, q, q + 2, fort_stone)
            q += 4; n += 1
    for s in (-1, 1):
        x0 = 24 if s > 0 else -26
        g.box(sides, x0, x0 + 2, 0, 11, -22, 22, fort_stone); battlement(sides, x0, x0 + 2, -18, 18, "z")
        out = 26 if s > 0 else -26.5
        g.box(sides, out, out + .5, 9.5, 10, -22, 22, MT_FORT_DARK); g.box(sides, out, out + .5, 0, 1.5, -22, 22, MT_FORT_DARK)
        w0 = 21 if s > 0 else -24                                        # a walkway behind the wall, a few planks gone
        for n in range(34):
            if n not in (9, 10, 23): g.box(sides, w0, w0 + 3, 8, 8.5, -17 + n, -16.5 + n, wood); g.box(sides, w0, w0 + 3, 8, 8.5, -16.5 + n, -16 + n, OU_WOOD_DARK if n % 3 == 0 else OU_WOOD)
        for z in range(-16, 17, 8):
            for n in range(6): xx = (24 - n * .5 - .5) if s > 0 else (-24 + n * .5); g.box(sides, xx, xx + .5, 5 + n * .5, 5.5 + n * .5, z, z + .5, OU_WOOD_DARK)
        # the front, left and right of the gate
        a, b = (5, 26) if s > 0 else (-26, -5)
        g.box(ends, a, b, 0, 11, -22, -20, fort_stone); battlement(ends, 8 if s > 0 else -22, 22 if s > 0 else -8, -22, -20, "x")
        g.box(ends, a, b, 0, 1.5, -22.5, -22, MT_FORT_DARK); g.box(ends, a, b, 9.5, 10, -22.5, -22, MT_FORT_DARK)
        p = 5 if s > 0 else -6.5
        g.box(ends, p, p + 1.5, 0, 12, -23, -19.5, lambda i, j, k: OU_METAL_DARK if k in (4, 5, 16, 17) else wood(i, j, k))
        flagx = 13 if s > 0 else -15                                     # torn banners beside the gate
        for n in range(5):
            low = 3.5 + (n * 3 % 4) * .5
            g.box(ends, flagx + n * .5, flagx + n * .5 + .5, low, 9.5, -23, -22.5, OU_RED_DARK if n in (0, 4) else OU_RED)
    g.box(ends, -26, 26, 0, 11, 20, 22, fort_stone); battlement(ends, -18, 18, 20, 22, "x")
    g.box(ends, -6.5, 6.5, 9, 12, -23, -19.5, lambda i, j, k: OU_METAL_DARK if i in (-10, -9, 8, 9) else (OU_WOOD_DARK if k % 3 == 0 else wood(i, j, k)))
    skull(Put(g, ends, 0, 0, -23, 180), 0, 11.5, 0, OU_CREAM)
    # the treasure room against the north wall
    dark = lambda i, j, k: {MT_FORT: MT_FORT_DARK, MT_FORT_LIGHT: MT_FORT}.get(fort_stone(i, j, k), MT_FORT_SHADE)
    for s in (-1, 1):
        g.box(room, 4 if s > 0 else -11, 11 if s > 0 else -4, 0, 10, 9, 11, dark); g.box(room, 9 if s > 0 else -11, 11 if s > 0 else -9, 0, 10, 11, 20, dark)
        g.box(room, 3.5 if s > 0 else -4.5, 4.5 if s > 0 else -3.5, 0, 7.5, 8.5, 9, MT_FORT_LIGHT)
        for y in (3, 6): g.box(room, s * 7.5 - .5, s * 7.5 + .5, y, y + .5, 8.5, 9, OU_METAL_DARK)
        for n in range(8): g.box(room, s * 7.5 - .25, s * 7.5 + .25, 2 - n % 2 * .5 + n * .5, 2.5 + n * .5, 8.25, 8.75, OU_RUST)
    g.box(room, -4, 4, 7.5, 10, 9, 11, dark); g.box(room, -4.5, 4.5, 7.5, 8.5, 8.5, 9, MT_FORT_LIGHT)
    g.box(room, -11.5, 11.5, 10, 11, 8.5, 20, lambda i, j, k: OU_MOSS if k == 21 and wave(i // 3, j // 3, 0) > 1 else dark(i, j, k))
    skull(Put(g, room, 0, 0, 8.5, 180), 0, 9.75, 0, OU_CREAM)
    g.box(room, -9, 9, 0, .5, 11, 20, lambda i, j, k: MT_FORT_SHADE if (i // 4 + j // 4) % 2 else MT_FORT_DARK)
    ivy(sides, (52, 44), 20, 3); ivy(ends, (52, 44), 18, 8, skip=lambda i, j, k: abs(i) < 14)
    return parts(Sides=sides, Ends=ends, Room=room)


def fort_gate():
    """The door (with the block Door) and the keypad beside it; the front looks away from the court."""
    g, door, body = Grid(FINE), {}, {}
    g.box(door, -5, 5, 0, 9, -.5, .5, boards_up)
    for y in (1, 4, 7): g.box(door, -5, 5, y, y + 1, .5, 1, lambda i, j, k: OU_METAL if i % 4 == 0 else OU_METAL_DARK)
    g.box(door, 3, 3.5, 4.5, 6, 1, 1.5, OU_BRASS); g.box(door, 2.5, 4, 4.5, 5, 1, 1.5, OU_BRASS)
    g.box(body, 6.5, 8.5, 3, 5, 1, 2, OU_SAFE_DARK); g.box(body, 7, 8, 4.25, 4.75, 2, 2.25, MT_KEY_GLOW)
    for n in range(4): g.box(body, 6.75 + n % 2 * .75, 7.25 + n % 2 * .75, 3.25 + n // 2 * .5, 3.5 + n // 2 * .5, 2, 2.5, OU_BRASS)
    g.box(body, 7, 8, 0, 3, 1, 1.5, OU_WOOD_DARK)
    return parts(Door=door, Body=body)


boards_up = lambda i, j, k: OU_WOOD_DARK if i % 4 == 0 else (OU_WOOD_LIGHT if wave(i // 4, 0, k // 8) > 1 else OU_WOOD)

ROLES = [
    ("FisherHouse", house("FisherHouse", boards(MT_WHITE, MT_WHITE_MID, MT_WHITE_DARK), tiles(OU_ROOF_RED, OU_ROOF_RED_DARK), 1, OU_BLUE_WALL_DARK, floats), FINE),
    ("FisherHouseBlue", house("FisherHouseBlue", boards(OU_BLUE_WALL_LIGHT, OU_BLUE_WALL, OU_BLUE_WALL_DARK), tiles(OU_ROOF_GREY, OU_ROOF_DARK), 4, OU_WHITE, floats), FINE),
    ("FisherHouseRuin", house("FisherHouseRuin", boards(OU_GREEN_WALL_LIGHT, OU_GREEN_WALL, OU_GREEN_WALL_DARK), tiles(OU_ROOF_BROWN, OU_ROOF_BROWN_DARK), 2, OU_WHITE_DIRTY), FINE),
    ("NetShed", house("NetShed", drift, tiles(OU_ROOF_GREY, OU_ROOF_DARK), 6, OU_WOOD_DARK, floats), FINE),
    ("HarbourMaster", house("HarbourMaster", boards(OU_BRICK_LIGHT, OU_BRICK, OU_BRICK_DARK), tiles(OU_ROOF_GREY, OU_ROOF_DARK), 3, OU_WHITE, sign), FINE),
    ("PirateHut", house("PirateHut", drift, straw, 5, OU_WOOD_DARK, skull_board), FINE),
    ("PirateHutRum", house("PirateHutRum", boards(OU_WOOD_LIGHT, OU_WOOD, OU_WOOD_DARK), straw, 7, OU_WOOD_DARK), FINE),
    ("VillageWell", well, FINE), ("DryingRack", drying_rack, SMALL), ("BeachRowboat", beach_rowboat, FINE),
    ("HavenFlag", flag(14, lambda n: OU_RED if n // 5 % 2 == 0 else OU_CREAM, False), SMALL), ("PirateFlag", flag(16, OU_BLACK, True), SMALL),
    ("PirateFire", pirate_fire, FINE), ("GoldPile", gold_pile, SMALL), ("PirateFort", fort, FINE), ("FortGate", fort_gate, FINE),
]
