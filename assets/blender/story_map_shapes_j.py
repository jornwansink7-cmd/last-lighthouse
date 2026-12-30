# Story maps, set StoryMapJ: what fills the town of stage 10 (tools/story_stages_b.py): house fronts you
# cannot enter (14 wide, 11 deep, front at z 5.5), the market, the tram, things in the streets and on the
# quay. Same colours as StoryMapF, so its texture fits. Frame: x = right, y = up, z = towards the front
# (studs), feet on y 0.
import math

import story_map_shapes_f as town
import voxel_kit as kit
from defense_shapes_a import FINE, parts
from expedition_map_shapes_a import Put, boards, bricks, ivy_fn, leaf, metal, patchy, rust, wood
from island_shapes_a import wave
from story_map_shapes_a import SMALL, Grid

globals().update(kit.COLORS)
stone = town.stone
town.FONT.update({"C": "111100100100111", "D": "110101101101110", "F": "111100111100100", "G": "111100101101111", "M": "101111111101101", "U": "101101101101111", "V": "101101101101010"})
roof_tiles = town.tiles
W, D = 7, 5.5  # half the width and depth of a front


# --- House fronts -------------------------------------------------------------------------------------------
def window(a, x, y, w=2.5, h=3.5, look="dark", trim=OU_WHITE_DIRTY, z=D):
    """Left bottom corner of the glass at (x, y). look: dark, lit, board, broken."""
    a(x - .5, x + w + .5, y - .5, y, z, z + 1, TW_STONE_LIGHT)
    a(x - .5, x + w + .5, y + h, y + h + .5, z, z + .5, trim)
    for s in (x - .5, x + w): a(s, s + .5, y, y + h, z, z + .5, trim)
    a(x, x + w, y, y + h, z - .5, z, TW_WINDOW_GLOW if look == "lit" else OU_GLASS)
    if look != "broken":
        mid = (x + w / 2 - .25) // .5 * .5; bar = (y + h * .6) // .5 * .5
        if w > 2: a(mid, mid + .5, y, y + h, z, z + .25, trim)
        a(x, x + w, bar, bar + .5, z, z + .25, trim)
    else:
        for n in range(3): a(x + n * .75, x + n * .75 + .5, y, y + .5 + n % 2 * .5, z, z + .25, OU_GLASS_EDGE)
    if look == "board":
        a(x - .5, x + w + .5, y + .5, y + 1, z + .5, z + 1, OU_WOOD_LIGHT); a(x - .5, x + w, y + 1.5, y + 2, z + .5, z + 1, OU_WOOD); a(x, x + w + .5, y + 2.5, y + 3, z + .5, z + 1, OU_WOOD_LIGHT)


def door(a, x, color, dark, boarded=False):
    a(x - 2, x + 2, 0, 7, D, D + .5, TW_STONE_DARK); a(x - 1.5, x + 1.5, .5, 6.5, D + .5, D + 1, lambda i, j, k: dark if i % 3 == 0 or k in (4, 8) else color)
    a(x - 2, x + 2, 0, .5, D, D + 2, TW_STONE); a(x + .5, x + 1, 3, 3.5, D + 1, D + 1.5, OU_BRASS)
    if boarded:
        for y in (2, 4.5): a(x - 2, x + 2, y, y + .5, D + 1, D + 1.5, OU_WOOD_LIGHT)


def climb(a, x0, x1, seed, high):
    """Ivy up the front."""
    n = 0
    while x0 + n * .5 < x1:
        top = high * (.5 + .3 * math.sin(n * .6 + seed) + .2 * math.sin(n * 1.7 + seed))
        for q in range(int(top * 2)):
            if wave(n + seed, 3, q) > -1.4: a(x0 + n * .5, x0 + n * .5 + .5, q * .5, q * .5 + .5, D + .5, D + 1, ivy_fn)
        n += 1


def sides(a, floors, h0=3.5, step=7):
    for fl in range(floors):
        for s in (-1, 1):
            for z in (-3, 1.5):
                x0 = W - .5 if s > 0 else -W - .5
                a(x0, x0 + 1, h0 + fl * step, h0 + 3 + fl * step, z, z + 2, OU_GLASS)
                a(x0, x0 + 1, h0 - .5 + fl * step, h0 + fl * step, z - .5, z + 2.5, TW_STONE)


def shutters(a, x, y, w, h, color, dark, hang=0):
    slats = lambda i, j, k: dark if k % 2 else color
    a(x - 2, x - .5, y, y + h, D + .5, D + 1, slats)
    a(x + w + .5, x + w + 2, y - hang, y + h - hang, D + .5, D + 1, slats)


def step_house():
    """A narrow Dutch merchant's house: two of them side by side, each with a stepped gable."""
    g, vox = Grid(FINE), {}
    a = Put(g, vox)
    looks = [bricks(OU_BRICK_LIGHT, OU_BRICK, OU_BRICK_DARK), bricks(OU_BLUE_WALL_LIGHT, OU_BLUE_WALL, OU_BLUE_WALL_DARK)]
    for n, (x0, x1, h) in enumerate(((-7, 0, 15), (0, 7, 17.5))):
        wall = looks[n]; mid = (x0 + x1) / 2
        a(x0, x1, 0, h, -D, D, wall)
        for q in range(4):  # the steps, with a stone on each
            half = 3.5 - q * .85 // .5 * .5
            a(mid - half, mid + half, h + q * 1.5, h + q * 1.5 + 1.5, 4.5, D, wall)
            a(mid - half, mid + half, h + q * 1.5 + 1, h + q * 1.5 + 1.5, 4.5, D + .5, TW_STONE_LIGHT)
        for q in range(7):  # the roof behind it runs front to back, one side has a hole
            a(x0 + q * .5, x1 - q * .5, h + q, h + q + 1, -D, 4.5, roof_tiles(OU_ROOF_RED, OU_ROOF_RED_DARK) if n else roof_tiles(OU_ROOF_GREY, OU_ROOF_DARK))
        a(x0, x1, 0, 1, D, D + .5, TW_STONE_DARK)
        for fl in (1, 2) if n else (1,): window(a, x0 + 1, 3 + fl * 5.5, 1.5, 3.5, ("lit", "board", "broken")[(fl + n) % 3]); window(a, x0 + 4.5, 3 + fl * 5.5, 1.5, 3.5, ("dark", "lit", "board")[(fl * 2 + n) % 3])
        window(a, x0 + 4.5, 3, 1.5, 3.5, "board" if n else "dark")
        door(a, x0 + 2.5 - .5, (OU_GREEN, OU_RED_DARK)[n], (OU_GREEN_DARK, OU_BLACK)[n], n == 0)
    a(1, 3, 21, 25, -4, -2, bricks(OU_BRICK_LIGHT, OU_BRICK, OU_BRICK_DARK)); a(.5, 3.5, 25, 25.5, -4.5, -1.5, TW_STONE_DARK)
    sides(a, 2); climb(a, -7, -4, 2, 13)
    return parts(Body=vox)


def hotel():
    """Three floors with iron balconies; one of them hangs loose. The sign still glows a little."""
    g, vox = Grid(FINE), {}
    a = Put(g, vox)
    h = 25
    a(-W, W, 0, h, -D, D, patchy(OU_SAND_LIGHT, OU_PLASTER, OU_PLASTER_DARK, 3)); a(-W, W, 0, 7.5, D, D + .5, bricks(TW_STONE_LIGHT, TW_STONE, TW_STONE_DARK))
    a(-W - .5, W + .5, 7.5, 8, D, D + 1, TW_STONE_LIGHT); a(-W - .5, W + .5, h - .5, h + .5, -D - .5, D + 1, TW_STONE_LIGHT)
    for q in range(5): a(-W + q * .5, W - q * .5, h + .5 + q, h + 1.5 + q, -D + q * .5, D - q * .5, roof_tiles(TW_VERDIGRIS, OU_BLUE_WALL_DARK))
    for x in (-3.5, 3.5): a(x - 1.5, x + 1.5, h + 1, h + 4.5, 3.5, 5, OU_PLASTER); a(x - 1, x + 1, h + 1.5, h + 4, 5, 5.5, OU_GLASS if x < 0 else TW_WINDOW_GLOW); a(x - 2, x + 2, h + 4.5, h + 5, 3, 5.5, TW_STONE_DARK)
    door(a, 0, OU_RED, OU_RED_DARK); a(-3, 3, 7.5, 8.5, D, 9, OU_RED_DARK)
    for x in range(-3, 3): a(x, x + 1, 6.5, 7.5, 8.5, 9, OU_RED if x % 2 else OU_CREAM)
    for s in (-1, 1): a(s * 2.75 - .25, s * 2.75 + .25, 0, 7.5, 8, 8.5, OU_BRASS)
    window(a, -6, 2.5, 2.5, 3.5, "board"); window(a, 3.5, 2.5, 2.5, 3.5, "broken")
    for fl in range(2):
        y = 10 + fl * 7.5
        for n, x in enumerate((-5.5, -1, 3.5)):
            window(a, x, y, 2, 4.5, ("dark", "lit", "board", "broken", "dark", "lit")[fl * 3 + n], OU_WHITE)
            if fl == 0 and n == 2:  # torn loose on one side
                for q in range(8): a(x - 1 + q * .5, x - .5 + q * .5, y - 1 - q * .25 // .5 * .5, y - .5 - q * .25 // .5 * .5, D, D + 2, TW_IRON_DARK)
                for q in range(0, 8, 2): a(x - 1 + q * .5, x - .5 + q * .5, y - .5 - q * .25 // .5 * .5, y + 1.5 - q * .25 // .5 * .5, D + 1.5, D + 2, rust)
                continue
            a(x - 1, x + 3, y - 1, y - .5, D, D + 2, TW_STONE_DARK); a(x - 1, x + 3, y + 1, y + 1.5, D + 1.5, D + 2, TW_IRON_DARK)
            for q in range(5): a(x - 1 + min(q, 3.5), x - .5 + min(q, 3.5), y - .5, y + 1, D + 1.5, D + 2, TW_IRON)
            for s in (x - 1, x + 2.5): a(s, s + .5, y + 1, y + 1.5, D, D + 2, TW_IRON_DARK)
    a(-6, 6, h - 2.5 + .0, h - 2 + .0, D, D + .5, TW_STONE_LIGHT)
    a(-7, -6, 9, 21, D + .5, D + 3.5, OU_RED_DARK); a(-7.5, -7, 8.5, 21.5, D + .5, D + 4, OU_BLACK)  # a sign that sticks out
    for n, ch in enumerate("HOTEL"):
        for q, bit in enumerate(town.FONT[ch]):
            if bit == "1": y = 20 - n * 2.25 // .5 * .5 - q // 3 * .5; z = D + 2.75 - q % 3 * .5; a(-6, -5.5, y, y + .5, z // .5 * .5, z // .5 * .5 + .5, OU_CREAM)
    sides(a, 3); climb(a, 3, 7, 5, 11)
    return parts(Body=vox)


def fish_house():
    """A low fish restaurant with a terrace roof and a big fish on the roof."""
    g, vox = Grid(FINE), {}
    a = Put(g, vox)
    a(-W, W, 0, 11, -D, D, boards(OU_WHITE, OU_WHITE_DIRTY, OU_SIDING_DARK)); a(-W, W, 0, 2, D, D + .5, bricks(TW_TILE_LIGHT, TW_TILE, TW_TILE_DARK))
    for q in range(6): a(-W - .5, W + .5, 11 + q * .75 // .5 * .5, 12 + q * .75 // .5 * .5, -D - .5 + q, D + .5 - q, roof_tiles(OU_BLUE, OU_BLUE_DARK))
    a(-6, 1.5, 2, 6.5, D, D + .5, OU_BLUE_DARK)
    for x in (-5.5, -3, -.5): a(x, x + 2, 2.5, 6, D, D + 1, OU_GLASS if x != -3 else TW_WINDOW_GLOW)
    a(-6, 0, 3, 3.5, D + 1, D + 1.5, OU_WOOD_LIGHT); a(-5, 1.5, 4.5, 5, D + 1, D + 1.5, OU_WOOD)
    door(a, 4.5, OU_BLUE, OU_BLUE_DARK)
    a(-6.5, 1.5, 7.5, 11, D + .5, D + 1, OU_BLUE_DARK)
    town.letters(Put(g, vox, -2.5, 0, 0), "VIS", 8, D + 1, OU_CREAM, 1)
    town.awning(OU_CREAM, OU_BLUE, -6, 2)(Put(g, vox, 0, -2, D))
    fish = lambda i, j, k: OU_COPPER if k % 3 else OU_VAN_LIGHT
    for i in range(-10, 9):  # the fish
        x = i * .5; r = max(.5, 2.2 * (1 - (abs(x + 1.25) / 4.2) ** 1.7)) if x < 2.5 else .5 + (x - 2.5)
        a(x, x + .5, 17.5 - r, 17.5 + r, -.5, .5, fish)
    a(-4, -3.5, 17.5, 18, -.75, .75, OU_WHITE); a(-.25, .25, 14, 16, -.25, .25, TW_IRON); a(1.5, 2, 14, 16.5, -.25, .25, TW_IRON)
    a(-6, -4, 13, 17, -3.5, -1.5, bricks(OU_BRICK_LIGHT, OU_BRICK, OU_BRICK_DARK))
    a(-6.5, -4.5, 0, 1.5, D + 1, D + 3, OU_CRATE); a(-6, -5, 1.5, 2, D + 1.5, D + 2.5, OU_BLUE_LIGHT)
    sides(a, 1); climb(a, 5, 7, 1, 9)
    return parts(Body=vox)


def hoist_house():
    """A warehouse with big shutters on every floor and a hoist beam with a crate still hanging on it."""
    g, vox = Grid(FINE), {}
    a = Put(g, vox)
    h = 19; wall = bricks(TW_BRICK_LIGHT, TW_BRICK, TW_BRICK_DARK)
    a(-W, W, 0, h, -D, D, wall)
    for q in range(14):  # a pointed gable
        half = W - q * .5
        a(-half, half, h + q * .5, h + q * .5 + .5, -D, D, wall); a(-half - 1, -half + .5, h + q * .5, h + q * .5 + .5, -D - .5, D + 1, roof_tiles(OU_ROOF_GREY, OU_ROOF_DARK)); a(half - .5, half + 1, h + q * .5, h + q * .5 + .5, -D - .5, D + 1, roof_tiles(OU_ROOF_GREY, OU_ROOF_DARK))
    a(-1, 1, h + 6.5, h + 7.5, -D - .5, D + 1, OU_ROOF_DARK)
    for fl in range(3):
        y = 1 + fl * 6.5
        a(-2.5, 2.5, y - .5, y + 5.5, D, D + .5, TW_STONE); a(-2, 2, y, y + 5, D, D + .75, OU_BLACK if fl == 1 else (lambda i, j, k: OU_GREEN_DARK if i % 3 == 0 or k % 9 == 0 else OU_GREEN))
        if fl == 1:  # one shutter open, one gone
            a(2, 4, y, y + 5, D + .5, D + 1, lambda i, j, k: OU_GREEN_DARK if i % 3 == 0 else OU_GREEN)
            a(-2, 2, y - .5, y, D, D + 1.5, OU_WOOD)
        if fl:
            for x in (-6, 4.5): window(a, x, y + 1, 1.5, 3, ("dark", "lit", "broken")[(fl + (x > 0)) % 3], TW_STONE_DARK) if not (fl == 1 and x > 0) else None
    for x in (-6, 4): window(a, x, 2, 2, 3, "board", TW_STONE_DARK)
    a(-.5, .5, h + 3, h + 4, D, 11, OU_WOOD_DARK); a(-.25, .25, 13, h + 3, 9.5, 10, MT_DRIFT_LIGHT)
    a(-1.5, 1.5, 10, 13, 8, 11, lambda i, j, k: OU_CRATE_DARK if k % 6 in (0, 5) or i in (-3, 2) else OU_CRATE); a(-1, 1, h + 1.5, h + 2.5, D, D + .5, OU_GLASS)
    sides(a, 2); climb(a, -7, -3.5, 4, 8)
    return parts(Body=vox)


def ruin_house():
    """The front has half collapsed: you look into the rooms, the rest lies in front of it."""
    g, vox = Grid(FINE), {}
    a = Put(g, vox)
    wall = bricks(OU_SAND_LIGHT, OU_SAND, OU_SAND_DARK)

    def top(x): return 16.5 if x < -3 else 16.5 - (x + 3) * 1.6 + math.sin(x * 3) * .8
    for n in range(28):
        x = -7 + n * .5; t = max(4, top(x) // .5 * .5)
        a(x, x + .5, 0, t, -D, -D + 1, wall)
        a(x, x + .5, 0, max(1.5, t - 3 - (n % 3) * .5) if x > -1 else t, D - 1, D, wall)
        if x < -6 or x >= 6: a(x, x + .5, 0, t, -D, D, wall)
        a(x, x + .5, 0, .5, -D, D, OU_FLOOR)
        if x < 3.5 + math.sin(n) * .6: a(x, x + .5, 7, 7.5, -D, D if x < -1 else D - 1 - n % 4 * .5, OU_FLOOR_DARK if n % 3 else OU_FLOOR)
        if x < -3: a(x, x + .5, t, t + 1, -D - .5, D + .5, roof_tiles(OU_ROOF_BROWN, OU_ROOF_BROWN_DARK))
        a(x, x + .5, 7.5, min(t, 14), -D + 1, -D + 1.25, (OU_COUCH if n % 4 < 2 else OU_COUCH_DARK) if t > 8 else wall)
    window(a, -5.5, 3, 2, 3.5, "board"); window(a, -5.5, 10, 2, 3.5, "broken")
    a(1, 3.5, 7.5, 9, -4, -.5, OU_WOOD_DARK); a(1, 3.5, 9, 9.5, -4, -.5, OU_CREAM); a(1, 3.5, 9, 11, -4.5, -4, OU_WOOD)  # a bed upstairs
    a(3, 5, .5, 3, -3, -1, wood); a(-1, .5, 7.5, 12, -4, -3, OU_WOOD)
    for n in range(4): a(-1 + n * 2, -.5 + n * 2, 6, 6.5, -D + 1, 5 + n % 2, OU_WOOD_DARK)  # beams of the floor
    for n in range(60):  # rubble
        x, z = -1.5 + n * 37 % 17 * .5, 3 + n * 23 % 11 * .5; r = max(0, 2.6 - abs(x - 3) * .45 - abs(z - 5) * .35)
        a(x, x + 1, 0, max(.5, r // .5 * .5), z, z + 1, (OU_SAND, OU_SAND_DARK, OU_CONCRETE, OU_ROOF_BROWN)[n % 4])
    a(0, 5, 1.5, 2, 6, 6.5, OU_WOOD_DARK); climb(a, -7, -5.5, 3, 15)
    return parts(Body=vox)


def burnt_house():
    """Burnt out: black walls, bare rafters, empty windows."""
    g, vox = Grid(FINE), {}
    a = Put(g, vox)
    base = bricks(OU_BRICK_LIGHT, OU_BRICK, OU_BRICK_DARK)
    wall = lambda i, j, k: base(i, j, k) if k < 16 + 5 * math.sin(i * .35 + j * .2) and wave(i // 3, j // 3, k // 3) > -1.2 else (OU_BLACK if wave(i, j, k // 2) < -.8 else OU_BURNT)
    h = 14
    for n in range(28):
        x = -7 + n * .5; t = h - (2 if 9 < n < 14 else 0) - n % 3 * .5
        a(x, x + .5, 0, t, D - 1, D, wall); a(x, x + .5, 0, h - n % 4 * .5, -D, -D + 1, wall)
    for n in range(22):
        z = -D + n * .5
        for s in (-7, 6): a(s, s + 1, 0, h - n % 3 * .5, z, z + .5, wall)
    a(-W, W, 0, .5, -D, D, OU_BURNT)
    for fl in range(2):
        for x in (-5.5, -1, 3.5):
            if fl == 0 and x == -1: continue
            y = 3 + fl * 6.5
            for z0, z1 in ((D - 1, D),):
                for i in g.rng(x, x + 2.5):
                    for k in g.rng(y, y + 3.5):
                        for j in g.rng(-z1, -z0): vox.pop((i, j, k), None)
            a(x - .5, x + 3, y - .5, y, D, D + .5, TW_STONE_DARK)
            if x > 0: a(x, x + 3, y + 1, y + 1.5, D, D + .5, OU_WOOD)
    door(a, 0, OU_BURNT, OU_BLACK, True)
    for z in (-4, -1, 2, 5):  # rafters
        for q in range(14):
            for s in (-1, 1):
                if z == 2 and s > 0 and q > 6: continue
                x = s * (7 - q * .5); a(x - .25, x + .25, h + q * .4 // .5 * .5, h + .5 + q * .4 // .5 * .5, z - .5, z, OU_BURNT)
    a(-3, 1, 0, 1.5, -2, 2, OU_BURNT); a(-.5, 0, .5, 9, -1, -.5, OU_BLACK); a(2, 6, .5, 2, -3, 1, OU_CONCRETE_DARK)
    a(4, 6, 12, 19, -4.5, -2.5, wall)
    return parts(Body=vox)


# --- The market -------------------------------------------------------------------------------------------
def striped(light, dark): return lambda i, j, k: light if i // 4 % 2 else dark


def stall(light, dark, goods):
    """8 wide, 5 deep, 7 high."""
    def make():
        g, vox = Grid(SMALL), {}
        a = Put(g, vox)
        for x in (-3.75, 3.5):
            for z in (-2.25, 2): a(x, x + .25, 0, 6 if z > 0 else 7, z, z + .25, OU_WOOD_DARK)
        a(-4, 4, 2.5, 2.75, -.5, 2.25, wood); a(-4, 4, .75, 2.5, 2, 2.25, lambda i, j, k: OU_WOOD_DARK if k % 4 == 0 else OU_WOOD)
        for q in range(22):  # the cloth slopes to the front, with tears
            z = -2.5 + q * .25; y = 7.25 - q * .05 // .25 * .25
            for n in range(17):
                x = -4.25 + n * .5
                if wave(n * 2, q, 3) < 2.1: a(x, x + .5, y, y + .25, z, z + .25, striped(light, dark))
        for n in range(17): a(-4.25 + n * .5, -3.75 + n * .5, 5.5 - n % 2 * .25, 6.25, 3, 3.25, striped(light, dark)) if n % 7 != 4 else None
        for n in range(3):  # trays
            x = -3.5 + n * 2.5
            a(x, x + 2, 2.75, 3.25, 0, 2, OU_CRATE_DARK); a(x + .25, x + 1.75, 3, 3.25, .25, 1.75, OU_BLACK)
            for q in range(14):
                gx, gz = x + .25 + q * 5 % 6 * .25, .25 + q * 7 % 6 * .25
                a(gx, gx + .25, 3.25, 3.5, gz, gz + .25, goods[(n + q // 5) % len(goods)])
        a(-3, -1.5, 0, 1.5, -2, -.5, OU_CRATE); a(1, 2.5, 0, 1, 2.75, 4, OU_CRATE); a(1.25, 2.25, 1, 1.25, 3, 3.75, goods[0])
        return parts(Body=vox)
    return make


def stall_broken():
    """Collapsed: the cloth hangs down on one side."""
    g, vox = Grid(SMALL), {}
    a = Put(g, vox)
    for x, z, h in ((-3.75, -2.25, 6.5), (-3.75, 2, 6), (3.5, -2.25, 2.5), (3.5, 2, 1)): a(x, x + .25, 0, h, z, z + .25, OU_WOOD_DARK)
    for n in range(33):
        x = -4 + n * .25; y = max(.25, 6.5 - n * .22) // .25 * .25
        for q in range(19):
            if wave(n, q, 1) < 1.9: a(x, x + .25, y, y + .25, -2.5 + q * .25, -2.25 + q * .25, OU_GREEN if n // 4 % 2 else OU_CREAM)
    a(-3.5, 1, 0, .5, 0, 2, wood)
    for n in range(14): x, z = -4 + n * 11 % 29 * .25, 2.5 + n * 5 % 9 * .25; a(x, x + .5, 0, .5, z, z + .5, (OU_RED, OU_VAN, OU_LEAF, OU_YELLOW)[n % 4])
    a(1.5, 3, 0, 1.5, 3, 4.5, OU_CRATE); a(-3.5, -2, .5, 2, -2, -.5, OU_CRATE)
    return parts(Body=vox)


def hand_cart():
    """On its side, what was in it lies on the ground."""
    g, vox = Grid(SMALL), {}
    a = Put(g, vox)
    a(-2.5, 2.5, 0, 3, -.25, 0, wood)
    for x in (-2.5, 2.25): a(x, x + .25, 0, 3, 0, 1.5, OU_WOOD_DARK)
    a(-2.5, 2.5, 0, .25, 0, 1.5, OU_WOOD); a(2.5, 5, .25, .5, 0, .25, OU_WOOD_LIGHT); a(2.5, 5, 2.5, 2.75, 0, .25, OU_WOOD_LIGHT)
    for n in range(24):  # a wheel in the air
        an = n * math.pi / 12; x, y = -.5 + math.cos(an) * 1.4, 1.75 + math.sin(an) * 1.4
        a(x // .25 * .25, x // .25 * .25 + .25, y // .25 * .25, y // .25 * .25 + .25, -.75, -.25, OU_WOOD_DARK)
    a(-1.75, .75, 1.75, 2, -.75, -.5, OU_WOOD); a(-.5, -.25, .5, 3, -.75, -.5, OU_WOOD)
    for n in range(18): x, z = -2 + n * 7 % 17 * .25, 1.75 + n * 3 % 8 * .25; a(x, x + .5, 0, .5, z, z + .5, (OU_VAN, OU_VAN_LIGHT, OU_RED)[n % 3])
    return parts(Body=vox)


def tram():
    """The last tram, off its rails: 26 long, 6 wide, 10 high; lies along x."""
    g, vox = Grid(FINE), {}
    a = Put(g, vox)
    body = lambda i, j, k: OU_RUST if wave(i // 2, j, k // 2) > 1.7 else (OU_CREAM if k > 9 else OU_GREEN)
    a(-13, 13, 1.5, 4.5, -3, 3, body); a(-13.5, 13.5, 2, 2.5, -3.5, 3.5, OU_BRASS); a(-12.5, 12.5, 1, 1.5, -2.5, 2.5, TW_IRON_DARK)
    a(-13, 13, 4.5, 8.5, -3, 3, OU_GLASS)
    for n in range(14):
        x = -13 + n * 2 - (.5 if n == 13 else 0); x = min(x, 12.5)
        for z in (-3, 2.5): a(x, x + .5, 4.5, 8.5, z, z + .5, OU_CREAM)
    for x in (-13, 12.5):
        for z in (-3, -1, .5, 2.5): a(x, x + .5, 4.5, 8.5, z, z + .5, OU_CREAM)
    for s in (-1, 1):  # some windows lit, broken or open to the inside
        z = 2.5 if s > 0 else -3
        a(-8.5, -7, 5, 8, z, z + .5, TW_WINDOW_GLOW); a(1.5, 3, 5, 8, z, z + .5, OU_BLACK); a(5.5, 7, 5, 7, z, z + .5, OU_BLACK)
        for x in (-11.5, 9.5): a(x, x + 2, 1.5, 8, z, z + .5, lambda i, j, k: OU_GREEN_DARK if i % 4 == 0 else (OU_GLASS if k > 9 else OU_GREEN))
    a(-13, 13, 8.5, 9.5, -3, 3, body); a(-13.5, 13.5, 9.5, 10, -3.5, 3.5, patchy(OU_ROOF_GREY, OU_ROOF_DARK, OU_ROOF_DARK)); a(-11, 11, 10, 10.5, -2, 2, OU_ROOF_DARK)
    for x in (-8, 7):  # wheels
        for q in (-1.5, 1):
            for z in (-3, 2.5): a(x + q, x + q + 1.5, 0, 1.5, z, z + .5, TW_IRON)
    a(-2, 2, 10.5, 11, -.5, .5, TW_IRON)
    for q in range(8): a(-2 + q * .5, -1.5 + q * .5, 11 + q * .5, 11.5 + q * .5, -.25, .25, rust)  # the bent pole
    a(-4, 4, 8.5, 9.5, 3, 3.5, OU_GREEN_DARK)
    for s in (-1, 1): a(13 if s > 0 else -13.5, 13.5 if s > 0 else -13, 3, 4, -.5, .5, OU_LAMP_GLOW if s > 0 else OU_BLACK)
    for n in range(12): a(-13 + n * .5, -12.5 + n * .5, 9.5 - n * 7 % 9 * .5, 10.5, 3, 4, ivy_fn)
    return parts(Body=vox)


def tram_rails():
    """8 studs of rails in the street, along x."""
    g, vox = Grid(SMALL), {}
    a = Put(g, vox)
    for z in (-2.25, 2): a(-4, 4, 0, .25, z, z + .25, lambda i, j, k: OU_RUST if wave(i // 2, 1, 1) > .8 else OU_METAL_DARK); a(-4, 4, 0, .25, z - .5, z, TW_STONE_DARK)
    return parts(Body=vox)


def statue():
    """A stone captain broken off his pedestal; the head lies beside it."""
    g, vox = Grid(FINE), {}
    a = Put(g, vox)
    a(-3, 3, 0, 1, -3, 3, stone); a(-2, 2, 1, 5, -2, 2, stone); a(-2.5, 2.5, 5, 5.5, -2.5, 2.5, TW_STONE_LIGHT); a(-1, 1, 2.5, 4, 2, 2.5, OU_BRASS)
    v = lambda i, j, k: TW_VERDIGRIS if wave(i, j, k) > -1 else TW_TILE_DARK
    for x in (-1, .5): a(x, x + 1, 5.5, 8, -.5, .5, v)
    a(-1.5, 1, 8, 8.5, -.5, 1, v)
    a(3.5, 8.5, 0, 2, -1, 1, v); a(4, 6, 0, 1, 1, 3.5, v); a(4.5, 5.5, 2, 2.5, -.5, .5, OU_BRASS)  # the body
    a(9.5, 11, 0, 1.5, .5, 2, v); a(9, 11.5, 0, .5, 2, 2.5, v); a(11, 12, 0, 1, 0, .5, v)
    for n in range(8): x, z = 3 + n * 5 % 9, -3 + n * 7 % 6; a(x, x + .5, 0, .5, z, z + .5, TW_STONE)
    for n in range(6): a(-3 + n, -2.5 + n, 1, 1.5 + n % 3 * .5, 2.5, 3, OU_GRASS)
    return parts(Body=vox)


# --- The streets --------------------------------------------------------------------------------------------
def wash_line():
    """16 between two houses, hangs 4 down; the origin is at the lowest corner of the clothes."""
    g, vox = Grid(SMALL), {}
    a = Put(g, vox)
    sag = lambda x: 4 - math.cos(x / 8 * math.pi / 2) * 1.25
    for n in range(64): x = -8 + n * .25; y = sag(x) // .25 * .25; a(x, x + .25, y, y + .25, 0, .25, MT_DRIFT_LIGHT)
    for x, w, h, c, kind in ((-6.5, 1.5, 2, OU_CREAM, 0), (-4, 1.75, 1.5, OU_RED, 1), (-1.25, 2.5, 2.25, OU_WHITE, 0), (2.25, 1.75, 1.5, OU_BLUE_LIGHT, 1), (5, 1.25, 1.75, OU_YELLOW, 2)):
        y = sag(x + w / 2) // .25 * .25
        a(x, x + w, y - h, y, 0, .25, c if kind else (lambda i, j, k, c=c: c if wave(i, 1, k) < 1.8 else OU_WHITE_DIRTY))
        if kind == 1: a(x - .5, x + w + .5, y - .75, y, 0, .25, c)
        if kind == 2: [vox.pop(p, None) for p in list(vox) if g.rng(x + .5, x + .75)[0] == p[0] and p[2] * .25 < y - .75]
        for q in (x, x + w - .25): a(q, q + .25, y, y + .5, -.25, .25, OU_WOOD_LIGHT)
    return parts(Body=vox)


def lamp_line():
    """A cable with a row of old lamps, 16 long; one still works."""
    g, vox = Grid(SMALL), {}
    a = Put(g, vox)
    for n in range(64): x = -8 + n * .25; y = (2.5 - math.cos(x / 8 * math.pi / 2) * 1.25) // .25 * .25; a(x, x + .25, y, y + .25, 0, .25, OU_BLACK)
    for n, x in enumerate((-6, -3.5, -1, 1.5, 4, 6.5)):
        y = (2.5 - math.cos(x / 8 * math.pi / 2) * 1.25) // .25 * .25
        if n == 4: continue
        a(x, x + .25, y - .5, y, 0, .25, TW_IRON); a(x - .25, x + .5, y - 1, y - .5, -.25, .5, OU_LAMP_GLOW if n in (1, 3) else (OU_RED, OU_GREEN, OU_YELLOW)[n % 3])
    return parts(Body=vox)


def rubble():
    """Bricks, beams and roof tiles, 7 wide, 2.5 high."""
    g, vox = Grid(FINE), {}
    a = Put(g, vox)
    fn = patchy(OU_CONCRETE_LIGHT, OU_BRICK, OU_CONCRETE_DARK)
    for i in range(-7, 7):
        for j in range(-6, 6):
            x, z = i * .5, j * .5; r = math.hypot(x / 3.5, z / 3)
            h = (1 - r) * 2.6 + wave(i, j, 0) * .3
            if h > .2: a(x, x + .5, 0, max(.5, h // .5 * .5), z, z + .5, fn)
    a(-3.5, 2, 1.5, 2, .5, 1, OU_WOOD_DARK); a(-.5, 0, 1, 4, -1, -.5, OU_WOOD); a(1.5, 3.5, .5, 1, 1, 2, OU_ROOF_RED); a(-3, -2, .5, 1.5, -2, -1, OU_BRICK_LIGHT); a(1, 2.5, 1, 1.5, -2, -1.5, rust)
    return parts(Body=vox)


def barrier():
    """A wooden road block: 7 wide, 4 high, red and white, with sandbags."""
    g, vox = Grid(SMALL), {}
    a = Put(g, vox)
    stripes = lambda i, j, k: OU_RED if (i + k) // 4 % 2 else OU_WHITE
    for y in (1.25, 3): a(-3.5, 3.5, y, y + .75, 0, .25, stripes)
    for x in (-2.75, 2.5):
        a(x, x + .25, 0, 4, -.25, 0, OU_WOOD_DARK); a(x, x + .25, 0, .25, -1.5, 1.5, OU_WOOD_DARK)
    for x, y in ((-3.25, 0), (-1.5, 0), (.25, 0), (2, 0), (-2.5, .5), (1, .5)): a(x, x + 1.5, y, y + .5, .75, 1.75, patchy(OU_SAND_LIGHT, OU_SAND, OU_SAND_DARK))
    a(2.5, 3, 3.75, 4.25, -.25, .25, OU_VAN_LIGHT)
    return parts(Body=vox)


def van():
    """A small delivery van with its back doors open: 5 wide, 10 long, 6.5 high; the front is +z."""
    g, vox = Grid(FINE), {}
    a = Put(g, vox)
    paint = lambda i, j, k: OU_RUST if wave(i, j // 2, k // 2) > 1.5 else (OU_BLUE_DARK if k < 4 else OU_BLUE)
    a(-2.5, 2.5, 1, 6, -5, 2, paint); a(-2, 2, 1.5, 5.5, -5, 1, OU_BLACK); a(-2.5, 2.5, 6, 6.5, -5, 2, OU_WHITE_DIRTY); a(-2.5, 2.5, 1, 3.5, 2, 5, paint)
    a(-2, 2, 3.5, 5.5, 2, 3, OU_GLASS); a(-2.5, 2.5, 5.5, 6, 2, 2.5, paint)
    for s in (-1, 1):
        a(s * 1.75 - .25, s * 1.75 + .25, 2, 3, 5, 5.5, OU_YELLOW if s < 0 else OU_BLACK); a(2.5 if s > 0 else -3, 3 if s > 0 else -2.5, 3, 5.5, -4, 1, OU_CREAM)
        a(2.5 if s > 0 else -4.5, 4.5 if s > 0 else -2.5, 1, 6, -5.5, -5, paint)
        for z in (-3.5, 3): a(2 if s > 0 else -3, 3 if s > 0 else -2, 0, 2, z - 1, z + 1, OU_BLACK)
    a(-1.5, .5, 1.5, 3.5, -4.5, -3, OU_CRATE); a(-2.5, 2.5, 1, 1.5, 5, 5.5, OU_METAL)
    return parts(Body=vox)


def burnt_car():
    """A burnt out car, 5 wide, 10 long, 4.5 high."""
    g, vox = Grid(FINE), {}
    a = Put(g, vox)
    paint = patchy(OU_RUST, OU_BURNT, OU_BLACK)
    a(-2.5, 2.5, .5, 2.5, -4.5, 4.5, paint); a(-2, 2, 1.5, 2.5, -2.5, 1.5, OU_BLACK)
    for x in (-2.5, 2):
        for z in (-3, 1.5): a(x, x + .5, 2.5, 4, z, z + .5, OU_BURNT)
    a(-2.5, 2.5, 4, 4.5, -3, 1, paint); a(-2, 0, 2.5, 3.5, 2.5, 4.5, paint) ; a(-1.5, 1.5, 1.5, 3, -1.5, -1, OU_BURNT)
    for s in (-1, 1):
        for z in (-3, 3): a(2 if s > 0 else -3, 3 if s > 0 else -2, 0, 1.5, z - .75 // .5 * .5, z + 1, TW_IRON_DARK)
    for n in range(5): x = -2 + n; a(x, x + .5, 2.5, 3 + n % 3 * .5, 3, 3.5, OU_GRASS)
    return parts(Body=vox)


def town_tree(dry):
    """A street tree that nobody pruned: 14 high."""
    def make():
        g, vox = Grid(FINE), {}
        a = Put(g, vox)
        a(-.5, .5, 0, 8, -.5, .5, OU_BARK); a(-1, 1, 0, .5, -1, 1, OU_BARK_DARK)
        for n in range(6):
            an = n * 1.05
            for q in range(7): x, z, y = math.cos(an) * q * .5, math.sin(an) * q * .5, 6 + n * .4 + q * .5; a(x // .5 * .5, x // .5 * .5 + .5, y // .5 * .5, y // .5 * .5 + .5, z // .5 * .5, z // .5 * .5 + .5, OU_BARK_DARK)
        blobs = ((0, 11, 0, 3), (2, 9.5, 1, 2.2), (-2, 9.5, -1, 2.3), (1, 10, -2, 2), (-1, 9, 2, 2))
        for bx, by, bz, r in blobs:
            for i in range(-7, 7):
                for j in range(-7, 7):
                    for k in range(-6, 6):
                        x, y, z = i * .5, k * .5, j * .5
                        d = math.sqrt(x * x + (y * 1.25) ** 2 + z * z) + wave(i, j, k) * .25
                        if d < r and (not dry or wave(i * 3, j * 3, k * 2) > .9): a(bx + x, bx + x + .5, by + y, by + y + .5, bz + z, bz + z + .5, patchy(OU_DRY_LIGHT, OU_DRY, OU_COPPER) if dry else leaf)
        return parts(Body=vox)
    return make


def bush():
    g, vox = Grid(SMALL), {}
    for i in range(-9, 9):
        for j in range(-8, 8):
            for k in range(0, 11):
                x, y, z = i * .25, k * .25, j * .25
                if math.sqrt((x / 2.1) ** 2 + (y / 2.5) ** 2 + (z / 1.8) ** 2) + wave(i, j, k) * .1 < 1: vox[(i, j, k)] = OU_FLOWER if wave(i * 5, j * 7, k * 3) > 2.45 else leaf(i, j, k)
    return parts(Body=vox)


def puddle():
    """Flat, 6 wide."""
    g, vox = Grid(SMALL), {}
    for i in range(-12, 12):
        for j in range(-9, 9):
            r = math.hypot(i / 12, j / 9) + wave(i, j, 0) * .09
            if r < .95: vox[(i, j, 0)] = OU_BLUE_WALL_DARK if r < .75 else OU_GLASS
    for i, j in ((-3, 2), (-2, 2), (-1, 2), (4, -3), (5, -3)): vox[(i, j, 0)] = OU_BLUE_WALL_LIGHT
    return parts(Body=vox)


def hang_sign(what):
    """An iron arm out of a wall (towards +z) with a painted board; the origin is under it at the wall."""
    def make():
        g, vox = Grid(SMALL), {}
        a = Put(g, vox)
        a(-.125, .125, 3.5, 3.75, 0, 3.25, TW_IRON); a(-.25, .25, 2.75, 4, 0, .25, TW_IRON); a(-.125, .125, 3, 3.5, .75, 1, TW_IRON)
        a(-.125, .125, 0, 3, .75, 3.25, OU_WOOD_DARK); a(-.25, .25, .25, 2.75, 1, 3, OU_GREEN_DARK if what else OU_RED_DARK)
        for s in (-.5, .25):
            if what: a(s, s + .25, .75, 1.75, 1.5, 2.25, OU_BRASS); a(s, s + .25, 1.75, 2.25, 1.25, 2.5, OU_CREAM); a(s, s + .25, 1, 1.5, 2.25, 2.5, OU_BRASS)  # a mug
            else: a(s, s + .25, .5, 2.5, 1.75, 2, OU_CREAM); a(s, s + .25, .5, 1, 1.25, 2.5, OU_CREAM); a(s, s + .25, 2, 2.25, 1.5, 2.25, OU_CREAM)  # an anchor
        return parts(Body=vox)
    return make


# --- The quay ------------------------------------------------------------------------------------------------
def quay_crane():
    """A small harbour crane: 24 high, its arm reaches 16 towards +z."""
    g, vox = Grid(FINE), {}
    a = Put(g, vox)
    paint = lambda i, j, k: OU_RUST if wave(i // 2, j // 2, k // 2) > 1.3 else OU_VAN
    for x in (-3, 2):
        for z in (-3, 2): a(x, x + 1, 0, 9, z, z + 1, paint)
    for y in (3, 8): a(-3, 3, y, y + .5, -3, -2.5, paint); a(-3, 3, y, y + .5, 2.5, 3, paint); a(-3, -2.5, y, y + .5, -3, 3, paint); a(2.5, 3, y, y + .5, -3, 3, paint)
    a(-3.5, 3.5, 9, 10, -3.5, 3.5, TW_IRON_DARK); a(-2.5, 2.5, 10, 15, -3, 2, paint); a(-2, 2, 12, 14, 2, 2.5, OU_GLASS); a(-3, 3, 15, 15.5, -3.5, 2.5, OU_ROOF_DARK); a(-2, 2, 10.5, 13, -5, -3, OU_CONCRETE_DARK)
    for q in range(34):
        z, y = 1 + q * .5, 13 + q * .33 // .5 * .5
        for x in (-1, .5): a(x, x + .5, y, y + .5, z, z + .5, paint); a(x, x + .5, y + 1.5, y + 2, z, z + .5, paint)
        if q % 4 == 0: a(-1, 1, y, y + 2, z, z + .5, rust)
    a(-.25, .25, 8, 24, 17, 17.5, OU_BLACK); a(-.5, .5, 7, 8, 16.75 // .5 * .5, 17.5, TW_IRON); a(-.5, 0, 6, 7, 17, 18, TW_IRON)
    return parts(Body=vox)


def sunk_boat():
    """A fishing boat that sank beside the quay: only its bow and mast are above the water. 12 long along x."""
    g, vox = Grid(FINE), {}
    a = Put(g, vox)
    for q in range(26):
        x = -6 + q * .5; y = q * .22 // .5 * .5; half = 2.5 if q < 16 else max(.5, 2.5 - (q - 16) * .24)
        half = half // .5 * .5 or .5
        a(x, x + .5, y, y + 2, -half, half, boards(OU_BLUE_LIGHT, OU_BLUE, OU_BLUE_DARK)); a(x, x + .5, y + 2, y + 2.5, -half, -half + .5, OU_WHITE_DIRTY); a(x, x + .5, y + 2, y + 2.5, half - .5, half, OU_WHITE_DIRTY)
    a(-3, 0, 2, 5.5, -1.5, 1.5, OU_CREAM); a(-2.5, .5, 3.5, 5, -1, 1, OU_GLASS); a(-3.5, .5, 5.5, 6, -2, 2, OU_RED_DARK)
    for q in range(20): a(1.5 - q * .1 // .5 * .5, 2 - q * .1 // .5 * .5, 4 + q * .5, 4.5 + q * .5, -.25, .25, OU_WOOD_DARK)
    return parts(Body=vox)


def fish_crates():
    """Stacked crates with a net over them, 6 wide, 4 high."""
    g, vox = Grid(SMALL), {}
    a = Put(g, vox)
    crate = lambda i, j, k: OU_CRATE_DARK if k % 5 == 4 else OU_CRATE
    for x, y, z in ((-3, 0, -1.5), (-.25, 0, -1.25), (-2, 1.25, -1.5), (1.75, 0, .5)):
        a(x, x + 2.5, y, y + 1.25, z, z + 2, crate); a(x + .25, x + 2.25, y + 1, y + 1.25, z + .25, z + 1.75, OU_BLUE_WALL_LIGHT)
    for i in range(-12, 4):  # the net
        for j in range(-7, 8):
            if (i + j) % 3 == 0 or (i - j) % 3 == 0:
                x, z = i * .25, j * .25; col = [p[2] for p in vox if p[0] == i and p[1] == -j - 1]
                a(x, x + .25, (max(col) + 1) * .25 if col else 0, (max(col) + 1) * .25 + .25 if col else .25, z, z + .25, MT_NET if (i + j) % 2 else MT_NET_DARK)
    for n in range(4): a(2 + n * .5 - 2, 2.5 + n * .5 - 2, .25, .75, 2, 2.5, OU_VAN_LIGHT)
    return parts(Body=vox)


ROLES = [
    ("FrontSteps", step_house, FINE), ("FrontHotel", hotel, FINE), ("FrontFish", fish_house, FINE), ("FrontHoist", hoist_house, FINE), ("FrontRuin", ruin_house, FINE), ("FrontBurnt", burnt_house, FINE),
    ("StallRed", stall(OU_CREAM, OU_RED, (OU_VAN, OU_LEAF, OU_RED)), SMALL), ("StallBlue", stall(OU_CREAM, OU_BLUE, (OU_BLUE_LIGHT, OU_METAL_LIGHT, OU_WHITE)), SMALL), ("StallBroken", stall_broken, SMALL),
    ("HandCart", hand_cart, SMALL), ("TownTram", tram, FINE), ("TramRails", tram_rails, SMALL), ("FallenStatue", statue, FINE),
    ("WashLine", wash_line, SMALL), ("LampLine", lamp_line, SMALL), ("TownRubble", rubble, FINE), ("TownBarrier", barrier, SMALL), ("TownVan", van, FINE), ("BurntCar", burnt_car, FINE),
    ("TownTree", town_tree(False), FINE), ("TownTreeDry", town_tree(True), FINE), ("TownBush", bush, SMALL), ("TownPuddle", puddle, SMALL),
    ("SignMug", hang_sign(True), SMALL), ("SignAnchor", hang_sign(False), SMALL),
    ("QuayCrane", quay_crane, FINE), ("SunkBoat", sunk_boat, FINE), ("FishCrates", fish_crates, SMALL),
]
