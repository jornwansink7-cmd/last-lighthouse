# Story maps, set StoryMapK: the sewer of stage 10 (tools/story_stages_b.py). Brick arcades that carry the
# walkways, stairs, pipes, pumps, the water wheel and the slime that flows. The moving things (SlimeWaves,
# SlimeBlob, SlimeBubble, SlimeBarrel, SlimeDrop, SewerRatling, WaterWheel) are moved by
# story/client/SewerFlowController. Frame: x = right, y = up, z = towards the front (studs), feet on y 0.
import math

import story_map_shapes_f as town
import voxel_kit as kit
from defense_shapes_a import FINE, parts
from expedition_map_shapes_a import Put, bricks, metal, patchy, rust, wood
from island_shapes_a import wave
from story_map_shapes_a import SMALL, Grid

globals().update(kit.COLORS)
town.FONT.update({"F": "111100111100100", "G": "111100101101111", "V": "101101101101010"})
stone = town.stone
brick = bricks(TW_BRICK_LIGHT, TW_BRICK, TW_BRICK_DARK)
iron = lambda i, j, k: OU_RUST if wave(i // 2, j // 2, k // 2) > 1.6 else TW_IRON
pipe = lambda i, j, k: OU_RUST if wave(i // 2, j // 2, k // 2) > 1.3 else (TW_PIPE_DARK if wave(i // 3, j // 3, k // 3) < -1.4 else TW_PIPE)
slime = lambda i, j, k: SL_LIGHT if wave(i // 2, j // 2, k) > 1.3 else (SL_DARK if wave(i // 2, j // 2, k) < -1.1 else SL_MID)
RAIL = 3  # height of a railing
DECK = 12  # height of the walkways (story_stages_b.py)


def dirty(fn, low=2.5):
    """Green and dark near the ground."""
    return lambda i, j, k: (OU_MOSS if wave(i // 2, j // 2, k) > .6 else TW_BRICK_DARK) if k * FINE < low + wave(i // 3, j // 3, 1) else fn(i, j, k)


def railing(a, x0, x1, y, z=2.5):
    a(x0, x1, y + RAIL - .5, y + RAIL, z, z + .5, iron); a(x0, x1, y + 1, y + 1.5, z, z + .5, iron)
    n = 0
    while x0 + n * 2 <= x1 - .5: a(x0 + n * 2, x0 + n * 2 + .5, y, y + RAIL + .5 * (n % 3 == 0), z, z + .5, TW_IRON_DARK); n += 1
    a(x1 - .5, x1, y, y + RAIL, z, z + .5, TW_IRON_DARK)


# --- The hall ----------------------------------------------------------------------------------------------
def bay(gap=0):
    """14.5 of the arcade: an arch 6 deep with the walkway on it. gap -1 / 1: no railing on the last 6 studs there."""
    def make():
        g, vox = Grid(FINE), {}
        a = Put(g, vox)
        fn = dirty(brick)
        for n in range(-15, 15):
            x = n * .5; m = abs(x + .25)
            top = 5.5 + 5 * math.sqrt(max(0, 1 - (m / 5.75) ** 2)) if m < 5.75 else 0
            top = round(top * 2) / 2
            if x < -7.5 or x >= 7.5: continue
            a(x, x + .5, top, 11, -3, 2.5, fn)
            if m < 5.75: a(x, x + .5, top, min(11, top + 1), 2.5, 3, TW_STONE_LIGHT if n // 2 % 2 else TW_STONE)  # the stones of the arch
            else: a(x, x + .5, 0, 5, 2.5, 3, dirty(lambda i, j, k: TW_STONE if k // 3 % 2 else TW_STONE_DARK)); a(x, x + .5, 5, 6, 2.5, 3, TW_STONE_LIGHT)
        a(-7.5, 7.5, 11, 11.5, -3, 3, TW_STONE_DARK)
        a(-7.5, 7.5, 11.5, 12, -3, 3, lambda i, j, k: TW_STONE if j in (-6, 5) else (TW_IRON_DARK if (i + j) % 2 else (OU_RUST if wave(i // 3, j // 3, 0) > 1.5 else TW_IRON)))
        railing(a, -7.5 if gap >= 0 else -1.5, 7.5 if gap <= 0 else 1.5, 12)
        for n, x in enumerate((-6, -3.5, .5, 2, 5)):  # slime that leaks over the edge
            for q in range(2 + n * 3 % 5): a(x, x + .5, 11 - q * .5, 11.5 - q * .5, 3, 3.5, SL_MID if q % 3 else SL_LIGHT)
        return parts(Body=vox)
    return make


def stair(side):
    """Goes up 12 over 20 studs towards +x (side 1) or -x; 5 wide, open below; the railing is in front."""
    def make():
        g, vox = Grid(FINE), {}
        put = Put(g, vox)
        steps(lambda x0, x1, *rest: put(x0, x1, *rest) if side > 0 else put(-x1, -x0, *rest))
        return parts(Body=vox)
    return make


def steps(a):
    for n in range(40):
        x = -10 + n * .5; y = math.ceil((n + 1) * .6 / 1) * .5
        a(x, x + .5, y - .5, y, -2.5, 2.5, lambda i, j, k: OU_YELLOW if n % 5 == 0 and j in (-5, 4) else (TW_IRON_DARK if (i + j) % 2 else TW_IRON))
        for z in (-2.5, 2): a(x, x + .5, max(0, y - 1.5), y - .5, z, z + .5, iron)
        a(x, x + .5, y + RAIL - .5, y + RAIL, 2, 2.5, iron)
        if n % 5 == 0: a(x, x + .5, y, y + RAIL, 2, 2.5, TW_IRON_DARK)
        if n in (18, 34):
            for z in (-2.5, 2): a(x, x + .5, 0, y - 1, z, z + .5, rust)


def outlet():
    """The mouth of a pipe, the slime hangs out of it."""
    g, vox = Grid(FINE), {}
    a = Put(g, vox)
    for i in range(-9, 9):
        for k in range(0, 18):
            x, y = (i + .5) * .5, (k + .5) * .5; r = math.hypot(x, y - 4.5)
            if r > 4.2: continue
            if r > 2.9:
                bolt = abs((math.degrees(math.atan2(y - 4.5, x)) % 45) - 22) < 6 and r > 3.4
                a(i * .5, i * .5 + .5, y - .25, y + .25, -1, 1.5 if r > 3.4 else 2, pipe)
                if bolt: a(i * .5, i * .5 + .5, y - .25, y + .25, 1.5, 2, TW_IRON_DARK)
            else: a(i * .5, i * .5 + .5, y - .25, y + .25, -1, -.5, OU_BLACK)
    a(-2, 2, 1.5, 2.5, -.5, 2, slime)
    for n in range(8): x = -2 + n * .5; a(x, x + .5, (0, .5, 0, 0, 0, 0, .5, 0)[n], 2 + n % 2 * .5, 2, 2.5, slime)
    for n in (1, 4, 6): a(-2 + n * .5, -1.5 + n * .5, 0, 2, 2.5, 3, SL_LIGHT if n == 4 else SL_MID)
    a(-3, 3, 0, .5, 2, 4, lambda i, j, k: SL_FOAM if wave(i, j, 0) > 1.2 else SL_LIGHT)
    return parts(Body=vox)


def gutter():
    """10 long towards +z, 4.5 wide: from a pipe to the channel."""
    g, vox = Grid(FINE), {}
    a = Put(g, vox)
    a(-1.5, 1.5, 0, .5, -5, 5, SL_DARK)
    for x in (-2.25, 1.5): a(x, x + .75, 0, .5, -5, 5, stone)
    return parts(Body=vox)


def bars(w, h, deep=1.0):
    """The dark mouth of a side tunnel behind bars."""
    def make():
        g, vox = Grid(FINE), {}
        a = Put(g, vox)
        half = w / 2 - 1
        for n in range(int(-w), int(w)):
            x = n * .5; m = abs(x + .25)
            top = round((h - 1 - half * .8 + half * .8 * math.sqrt(max(0, 1 - (m / half) ** 2))) * 2) / 2 if m < half else 0
            if m < half:
                a(x, x + .5, 0, top, -.5, 0, OU_BLACK if (n * 7) % 11 else TW_BRICK_DARK)
                a(x, x + .5, top, min(h, top + 1), -.5, deep, TW_STONE_LIGHT if n // 2 % 2 else TW_STONE)
                if n % 3 == 0: a(x, x + .5, 0, top, .5, 1, rust if n % 2 else TW_IRON)
                a(x, x + .5, 2, 2.5, .5, 1, TW_IRON_DARK); a(x, x + .5, h - 4, h - 3.5, .5, 1, TW_IRON_DARK)
            else: a(x, x + .5, 0, h - 1, -.5, deep, lambda i, j, k: TW_STONE if k // 3 % 2 else TW_STONE_DARK)
        for x, y in ((-1.5, 4), (1, 5)): a(x, x + .5, y, y + .5, 0, .5, OU_LAMP_GLOW)  # something looks back at you
        a(-half, half, 0, .5, 0, deep + .5, slime)
        return parts(Body=vox)
    return make


def pump():
    """8 wide, 7 high, 4 deep: a big pump with a flywheel and a dial."""
    g, vox = Grid(FINE), {}
    a = Put(g, vox)
    paint = lambda i, j, k: OU_RUST if wave(i // 2, j // 2, k // 2) > 1.3 else OU_GREEN
    a(-4, 4, 0, 1, -2, 2, stone)
    for k in range(12):  # a lying drum
        y = 1 + k * .5; half = math.sqrt(max(0, 9 - (y + .25 - 4) ** 2)) * .66
        a(-3, 1.5, y, y + .5, -round(half * 2) / 2, round(half * 2) / 2, paint)
        for x in (-3.5, 1.5): a(x, x + .5, y, y + .5, -round(half * 2) / 2, round(half * 2) / 2, TW_IRON_DARK)
    for n in range(28):  # the flywheel at the front
        an = n / 28 * math.tau; x, y = .0 - .75 + math.cos(an) * 2, 4 + math.sin(an) * 2; a(x // .5 * .5, x // .5 * .5 + .5, y // .5 * .5, y // .5 * .5 + .5, 2, 2.5, OU_RED)
    a(-2.75 // .5 * .5, 1, 3.5, 4, 2, 2.5, OU_RED_DARK); a(-1, -.5, 2, 6, 2, 2.5, OU_RED_DARK)
    a(2, 3.5, 1, 6.5, -1, 1, pipe); a(1.5, 4, 5, 5.5, -1.5, 1.5, TW_IRON_DARK); a(2, 3.5, 6.5, 8, -1.5, .5, pipe)
    a(2.5, 3, 3, 4, 1, 1.5, OU_CREAM); a(2.5, 3, 3.5, 4, 1.5, 2, OU_RED_GLOW)
    return parts(Body=vox)


def riser(valve):
    """A pipe up the wall behind the walkway, 10 high."""
    def make():
        g, vox = Grid(FINE), {}
        a = Put(g, vox)
        for y in range(20):
            a(-1, 1, y * .5, y * .5 + .5, -1, .5, pipe)
        for y in (0, 3, 6.5, 9.5): a(-1.5, 1.5, y, y + .5, -1, 1, TW_IRON_DARK)
        if valve:
            a(-.5, .5, 4.5, 5.5, .5, 1.5, TW_IRON)
            for n in range(16): an = n / 16 * math.tau; x, y = math.cos(an) * 1.4 - .25, 5 + math.sin(an) * 1.4 - .25; a(round(x * 2) / 2, round(x * 2) / 2 + .5, round(y * 2) / 2, round(y * 2) / 2 + .5, 1.5, 2, OU_RED)
            a(-1, 1, 4.75 // .5 * .5, 5, 1.5, 2, OU_RED_DARK)
        else: a(-.5, 0, 0, 5, .5, 1, SL_MID); a(-1, .5, 5, 5.5, .5, 1, SL_LIGHT)
        return parts(Body=vox)
    return make


WHEEL = 7  # radius


def wheel():
    """Turns round its x axis, 7 above its feet; 4 wide."""
    g, vox = Grid(FINE), {}
    for j in range(-14, 14):
        for k in range(0, 28):
            z, y = -(j + .5) * .5, (k + .5) * .5 - WHEEL; r = math.hypot(z, y); an = math.degrees(math.atan2(y, z)) % 30
            for i in range(-4, 4):
                rim = 5.6 < r < 6.4; edge = i in (-4, 3)
                paddle = 4.6 < r < 7 and min(an, 30 - an) * math.radians(1) * r < .32
                spoke = r < 5.8 and min(an, 30 - an) * math.radians(1) * r < .3 and edge and int(math.degrees(math.atan2(y, z)) % 360 // 30 + .5) >= 0
                if r < 1.1: c = TW_IRON_DARK
                elif rim and edge: c = OU_RUST if wave(j // 2, k // 2, i) > 1.4 else TW_IRON
                elif paddle: c = SL_MID if wave(i, j, k) > 1.5 else (OU_WOOD if i % 3 else OU_WOOD_DARK)
                elif spoke: c = OU_WOOD_DARK
                else: continue
                vox[(i, j, k)] = c
    return parts(Body=vox)


def wheel_frame():
    g, vox = Grid(FINE), {}
    a = Put(g, vox)
    for x in (-3.5, 2.5):
        for q in range(16):
            for s in (-1, 1): z = s * (4 - q * .25) // .5 * .5; a(x, x + 1, q * .5, q * .5 + .5, z, z + .5, wood)
        a(x, x + 1, 6.5, 8, -1, 1, TW_IRON); a(x - .5 if x < 0 else x + .5, x + .5 if x < 0 else x + 1.5, 7 - .5, 7.5, -.5, .5, OU_BRASS); a(x, x + 1, 0, .5, -4.5, 4.5, stone)
        a(x, x + 1, 3, 3.5, -3, 3, OU_WOOD_DARK)
    return parts(Body=vox)


def gate(width, high, peak):
    """The arch at the end of a tunnel; brick above the opening."""
    def make():
        g, vox = Grid(FINE), {}
        a = Put(g, vox)
        half = width / 2
        for n in range(int(-width), int(width)):
            x = n * .5; m = abs(x + .25); top = round((peak - half * .6 + half * .6 * math.sqrt(max(0, 1 - (m / half) ** 2))) * 2) / 2
            a(x, x + .5, top, high, -.75, .75, brick); a(x, x + .5, top, min(high, top + 1), .5, 1, TW_STONE_LIGHT if n // 2 % 2 else TW_STONE)
            if m > half - 1: a(x, x + .5, 0, top, -.5, 1, dirty(lambda i, j, k: TW_STONE if k // 3 % 2 else TW_STONE_DARK))
        for n in range(int(width) - 2):
            for q in range(1 + n * 5 % 4): a(-half + 1 + n, -half + 1.5 + n, peak - q * .5 - (abs(-half + 1.25 + n) / half) ** 2 * half * .6 // .5 * .5, peak + .5 - q * .5 - (abs(-half + 1.25 + n) / half) ** 2 * half * .6 // .5 * .5, .5, 1, SL_MID if q else OU_MOSS)
        return parts(Body=vox)
    return make


def slope_pipe():
    """A pipe along the wall of the way down: 8 long, goes 4 down towards +z."""
    g, vox = Grid(FINE), {}
    a = Put(g, vox)
    for n in range(16):
        z = -4 + n * .5; y = 4 - n * .25 // .5 * .5 - .5
        a(-.5, .5, y, y + 1, z, z + .5, pipe if n not in (1, 14) else TW_IRON_DARK)
        if n in (1, 14): a(-.75 // .5 * .5, 1, y - .5, y + 1.5, z, z + .5, TW_IRON_DARK)
        if n % 3 == 0: a(-.5, 0, y - 1.5 - n % 2 * .5, y - 1, z, z + .5, iron)
    return parts(Body=vox)


def wall_lamp():
    """An iron cage round the lamp; the cube in it belongs to the map. The wall is at z 0."""
    g, vox = Grid(SMALL), {}
    a = Put(g, vox)
    a(-.75, .75, -.25, 2.25, 0, .25, TW_IRON); a(-.25, .25, 1.75, 2.25, 0, 1.75, TW_IRON_DARK); a(-.75, .75, 1.5, 1.75, .25, 1.75, OU_YELLOW)
    for x in (-.75, .5):
        for z in (.25, 1.5): a(x, x + .25, 0, 1.5, z, z + .25, TW_IRON_DARK)
    a(-.75, .75, -.25, 0, .25, 1.75, TW_IRON_DARK)
    return parts(Body=vox)


def sign_danger():
    g, vox = Grid(SMALL), {}
    a = Put(g, vox)
    for q in range(12): half = 1.625 - q * .125; half = round(half * 4) / 4; a(-half, half, q * .25, q * .25 + .25, 0, .25, OU_BLACK); (a(-half + .25, half - .25, q * .25, q * .25 + .25, .25, .5, OU_YELLOW) if 0 < q < 11 and half > .3 else None)
    a(-.25, .25, 1, 2, .5, .75, OU_BLACK); a(-.25, .25, .5, .75, .5, .75, OU_BLACK)
    return parts(Body=vox)


def sign_slime():
    """A plate with GIF and an arrow of paint that ran."""
    g, vox = Grid(FINE), {}
    a = Put(g, vox)
    a(-4, 4, 0, 4, 0, .5, lambda i, j, k: OU_RUST if wave(i // 2, 0, k // 2) > 1.3 else OU_CREAM); a(-4, 4, 3.5, 4, 0, .5, OU_RED); a(-4, 4, 0, .5, 0, .5, OU_RED)
    town.letters(Put(g, vox, 0, 0, 0), "GIF", .75 // .5 * .5 + .5, .5, OU_RED_DARK, 1)
    return parts(Body=vox)


def junk():
    """Drums and rubbish that washed up: 5 wide, 3.5 high."""
    g, vox = Grid(SMALL), {}
    a = Put(g, vox)

    def drum(x, z, h, c, d):
        for i in range(-5, 5):
            for j in range(-5, 5):
                if math.hypot(i + .5, j + .5) < 5: a(x + i * .25, x + i * .25 + .25, 0, h, z + j * .25, z + j * .25 + .25, lambda p, q, k: d if k % 5 == 4 else (OU_RUST if wave(p // 2, q // 2, k // 2) > 1.5 else c))
    drum(-1.25, -.5, 3.25, OU_YELLOW, OU_BLACK); drum(1.5, -.75, 2.75, OU_BLUE, OU_BLUE_DARK)
    a(-.5, 1.5, 0, .75, 1, 2, OU_CRATE); a(1.75, 2.5, 0, .5, .75, 1.75, MT_WHITE); a(-2.5, -1, 0, .25, 1, 2.25, slime); a(-2.25, -1.75, .25, .75, 1.25, 1.75, MT_WHITE_DARK)
    a(-1.5, -1, 1, 2.25, .75, 1, OU_BLACK); a(-1.25, -1, 3.25, 3.5, -.5, 0, SL_LIGHT)
    return parts(Body=vox)


# --- What moves ---------------------------------------------------------------------------------------------
def waves():
    """6 wide, 8 long (z), fits onto itself; flows towards +z."""
    g, vox = Grid(FINE), {}
    for i in range(-6, 6):
        for j in range(-8, 8):
            t = j / 16 * math.tau
            w = math.sin(i * 1.3 + .8 * math.sin(t)) + .6 * math.sin(i * .7 + 2 * t) + .5 * math.cos(t + i * 2.1)
            foam = (i * 5 + 3) % 12 in (0, 7) and (j + i * 3) % 16 < 5
            vox[(i, j, 0)] = SL_FOAM if foam else (SL_LIGHT if w > .9 else (SL_DARK if w < -.8 else SL_MID))
            if foam and (j + i * 3) % 16 in (1, 2, 3): vox[(i, j, 1)] = SL_FOAM
            elif w > 1.5: vox[(i, j, 1)] = SL_LIGHT
    return parts(Body=vox)


def dome(r):
    def make():
        g, vox = Grid(SMALL), {}
        n = int(r / SMALL) + 1
        for i in range(-n, n):
            for j in range(-n, n):
                for k in range(0, n):
                    d = math.sqrt((i + .5) ** 2 + (j + .5) ** 2 + (k + .5) ** 2) * SMALL
                    if d < r: vox[(i, j, k)] = SL_FOAM if i < 0 and k > n * .5 and j > 0 else (SL_LIGHT if k > n * .4 else SL_MID)
        return parts(Body=vox)
    return make


def blob():
    """A lump in the falling slime, 2 high."""
    g, vox = Grid(SMALL), {}
    for i in range(-4, 4):
        for j in range(-2, 2):
            for k in range(0, 9):
                if ((i + .5) / 4) ** 2 + ((j + .5) / 2.2) ** 2 + ((k - 3.5) / 5) ** 2 < 1.05: vox[(i, j, k)] = SL_FOAM if k > 6 and i % 3 == 0 else (SL_LIGHT if (i + k) % 5 < 2 else SL_MID)
    return parts(Body=vox)


def barrel():
    """A drum that floats on its side, 3.5 long (x)."""
    g, vox = Grid(SMALL), {}
    for i in range(-7, 7):
        for j in range(-5, 5):
            for k in range(0, 10):
                if math.hypot(j + .5, k - 4.5) < 5: vox[(i, j, k)] = OU_BLACK if i in (-5, 4) else (OU_RUST if wave(i // 2, j // 2, k // 2) > 1.4 else (SL_LIGHT if k < 3 else OU_YELLOW))
    return parts(Body=vox)


def rat():
    """A small rat, 2 long without its tail; its nose is at +z."""
    v = .125
    g, vox = Grid(v), {}
    a = Put(g, vox)
    fur = lambda i, j, k: OU_CONCRETE_DARK if wave(i, j, k) > .4 else TW_IRON_DARK
    a(-.375, .375, .125, .875, -.75, .375, fur); a(-.25, .25, .875, 1, -.625, .125, fur); a(-.25, .25, .25, .75, .375, .875, fur); a(-.125, .125, .25, .5, .875, 1.125, fur); a(-.125, .125, .375, .5, 1.125, 1.25, TW_PLUM_LIGHT)
    for s in (-1, 1):
        a(s * .25 - .125, s * .25 + .125, .75, 1, .375, .5, TW_PLUM_LIGHT); a(s * .1875 - .0625 - (.0625 if s < 0 else 0), s * .1875 + .0625, .5, .625, .875, 1, OU_RED_GLOW)
        for z in (-.625, .125): a(s * .3125 - .0625, s * .3125 + .0625, 0, .25, z, z + .25, TW_PLUM)
    for n in range(9): x = math.sin(n * .7) * .15 // .125 * .125; a(x, x + .125, .25, .375, -.875 - n * .125, -.75 - n * .125, TW_PLUM_LIGHT)
    return parts(Body=vox)


def slime_tile():
    """12 x 12 of the flood of De Rioolreus (Config/BossSpecials SlimeFlood); fits the next tile."""
    v, bubbles = {}, {}
    for i in range(-12, 12):
        for j in range(-12, 12):
            w = math.sin(i / 24 * math.tau) + math.cos(j / 24 * math.tau) + .6 * math.sin((i + j) / 12 * math.tau)
            v[(i, j, 0)] = SL_MID if w > 1.2 else (SL_DARK if w < .2 else SL_DEEP)
    for n, (i, j, r) in enumerate(((-7, -4, 2.2), (5, 6, 1.7), (2, -8, 1.4), (-4, 8, 1.5), (9, -2, 1.2))):
        for x in range(-3, 4):
            for y in range(-3, 4):
                for z in range(0, 3):
                    if math.sqrt(x * x + y * y + z * z) < r: bubbles[(i + x, j + y, z + 1)] = SL_LIGHT if n % 2 else SL_MID
    return {"Body": (v, (0, 0, 0)), "Bubbles": (bubbles, (0, 0, 0))}


ROLES = [
    ("ArcadeBay", bay(), FINE), ("ArcadeBayLeft", bay(-1), FINE), ("ArcadeBayRight", bay(1), FINE), ("SewerStair", stair(1), FINE), ("SewerStairLeft", stair(-1), FINE),
    ("SlimeOutlet", outlet, FINE), ("SlimeGutter", gutter, FINE), ("BarTunnel", bars(10, 9), FINE), ("BarTunnelLow", bars(9, 8), FINE), ("SewerPump", pump, FINE),
    ("RiserValve", riser(True), FINE), ("RiserPipe", riser(False), FINE), ("WheelFrame", wheel_frame, FINE), ("HallGate", gate(16, 22, 15), FINE), ("TunnelRib", gate(10, 12, 10.5), FINE), ("SlopePipe", slope_pipe, FINE),
    ("WallLamp", wall_lamp, SMALL), ("SignDanger", sign_danger, SMALL), ("SignSlime", sign_slime, FINE), ("SewerJunk", junk, SMALL),
    ("WaterWheel", wheel, FINE), ("SlimeWaves", waves, FINE), ("SlimeBubble", dome(.8), SMALL), ("SlimeBlob", blob, SMALL), ("SlimeDrop", dome(.4), SMALL), ("SlimeBarrel", barrel, SMALL), ("SewerRatling", rat, .125),
    ("SewerSlimeTile", slime_tile, FINE),
]
