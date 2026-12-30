# The 15 finds of the Story, one per stage, for the cabinet of the finds corner and its menu.
# Voxel 0.1, about 1.6-2 studs high; the game makes them smaller for the compartments. Front is -Y,
# Roblox x = -i, the feet on Z=0, the middle on i = 0.
import math

import voxel_kit as kit
from island_shapes_a import wave
from island_shapes_l import ellipsoid, parts, tube
from voxel_kit import box

globals().update(kit.COLORS)

V = 0.1


def picture(vox, rows, i0, k_top, j, colours):
    """Draws rows of characters on the plane j; a space or unknown character leaves the voxel alone."""
    for n, row in enumerate(rows):
        for m, ch in enumerate(row):
            if ch in colours:
                vox[(i0 + m, j, k_top - n)] = colours[ch]


def disc_y(vox, j0, j1, ci, ck, r, fn, hole=-1.0):
    """A round plate that looks at -Y."""
    n = math.ceil(r) + 1
    for i in range(-n, n):
        for k in range(-n, n):
            d = math.hypot(i + .5, k + .5)
            if hole < d <= r:
                for j in range(j0, j1 + 1):
                    vox[(ci + i, j, ck + k)] = fn(i, j, k) if callable(fn) else fn


def stand(vox, half, deep=3):
    """A small dark wooden foot."""
    box(vox, -half, half - 1, -deep, deep - 1, 0, 0, SM_TIMBER_DARK)
    box(vox, -half + 1, half - 2, -deep + 1, deep - 2, 1, 1, SM_TIMBER)


def paper(i, j, k):
    return FI_PAPER_DARK if wave(i, 1, k, .7) > 1.5 else FI_PAPER


def sea_chart():  # 1: the chart from the harbour master, with a cross at the Meeuwenrots
    v = {}
    stand(v, 7)
    box(v, -9, 8, 0, 0, 4, 15, paper)
    for k in (2, 16):  # rolled ends with wooden knobs
        box(v, -9, 8, -1, 1, k, k + 1, lambda i, j, kk: FI_PAPER_DARK if j == 1 or kk == k else FI_PAPER)
        for i in (-10, 9):
            box(v, i, i, -1, 0, k, k + 1, SM_BRASS)
    box(v, -8, 7, 0, 0, 5, 14, lambda i, j, k: FI_WATER_LIGHT if wave(i, 2, k, .8) > -1.2 else FI_WATER)
    picture(v, ("  gg            ", " gGGg      gg   ", " gGG      gGGg  ", "  g .      gg   ", "     .  g       ", "      ..    r r ", "  gg    ...  r  ", " gGGg       r r ", "  gg            "),
            -8, 14, 0, {"g": FI_SAND, "G": IL_LEAF, ".": FI_INK, "r": IL_RED})
    for i, k in ((3, 9), (5, 9), (4, 8), (3, 7), (5, 7)):  # the cross stands out
        v[(i, -1, k)] = IL_RED
    return parts(Body=v)


def broken_radio():  # 2: the radio from the hut on the Meeuwenrots
    v = {}
    box(v, -8, 7, -3, 3, 1, 10, lambda i, j, k: SM_TIMBER_DARK if i in (-8, 7) or k in (1, 10) else (SM_TIMBER_LIGHT if (k + i // 6) % 3 == 0 else SM_TIMBER))
    for i in (-7, 5):
        box(v, i, i + 1, -3, 2, 0, 0, SM_IRON_DARK)
    disc_y(v, -4, -4, -3, 6, 3.6, lambda i, j, k: SM_BRASS if math.hypot(i + .5, k + .5) > 2.9 else (FI_INK if (i + k) % 2 else SM_IRON_DARK))  # speaker
    box(v, 2, 6, -4, -4, 6, 8, lambda i, j, k: FI_PAPER if k != 7 else (IL_RED if i == 4 else FI_INK))  # dial
    for i in (2, 5):
        box(v, i, i + 1, -5, -4, 3, 4, SM_BRASS)
    box(v, 3, 4, -5, -4, 9, 9, FI_LAMP_GLOW)
    # a panel is off: wires hang out, the aerial is bent
    box(v, -7, -4, -2, 2, 10, 10, FI_BLACK)
    for n, c in enumerate((IL_RED, IL_YELLOW, IB_NAVY)):
        box(v, -7 + n, -7 + n, -n, -n, 10, 12 + n % 2, c)
        v[(-8 + n, -n, 13 + n % 2)] = c
    tube(v, [(6, 1, 10, .7), (6, 1, 15, .7), (9, 1, 18, .7)], SM_IRON)
    box(v, 9, 10, 1, 2, 18, 19, IL_RED)
    return parts(Body=v)


def coat():  # 3: the wet coat of Tobias, on a stand
    v = {}
    box(v, -4, 3, -4, 3, 0, 0, SM_TIMBER_DARK)
    box(v, -1, 0, -1, 0, 1, 20, SM_TIMBER)
    box(v, -2, 1, -1, 0, 20, 20, SM_BRASS)
    cloth = lambda i, j, k: FI_COAT_DARK if wave(i, j, k // 3, .9) > 1.2 or k < 5 else (FI_COAT_LIGHT if wave(i, j, k, .7) < -1.7 else FI_COAT)
    for k in range(3, 18):  # the body gets wider to the hem
        half = 5 if k > 14 else 4 + (14 - k) // 5
        box(v, -half, half - 1, -2, 1, k, k, cloth)
    for s in (-1, 1):  # sleeves
        for n in range(11):
            i = s * (5 + n // 4) - (s < 0)
            box(v, i - (s < 0), i + (s > 0), -1, 0, 16 - n, 16 - n, FI_COAT_LIGHT if n == 10 else cloth)
    box(v, -4, 3, -3, 2, 17, 18, FI_COAT_LIGHT)  # collar
    box(v, -1, 0, -3, -3, 17, 18, IB_SAIL)
    box(v, 0, 0, -3, -3, 3, 16, FI_COAT_DARK)
    for k in (6, 9, 12, 15):
        v[(-1, -3, k)] = SM_BRASS
    for i in (-5, 2):  # pockets, a notebook sticks out
        box(v, i, i + 2, -3, -3, 6, 8, FI_COAT_DARK)
        box(v, i, i + 2, -3, -3, 8, 8, FI_COAT_LIGHT)
    box(v, 3, 4, -3, -3, 9, 10, FI_PAPER)
    for i, j, k in ((-6, -3, 2), (-3, -3, 1), (2, -3, 2), (5, -2, 1), (-8, -1, 4), (7, -1, 4)):  # it drips
        v[(i, j, k)] = FI_WATER_LIGHT
    ellipsoid(v, (0, 0, 0), (8, 5, .9), FI_WATER_LIGHT, lambda i, j, k: k == 0 and (i, j, k) not in v)
    return parts(Body=v)


def book(v, cover, dark, trim, i0=-6, i1=5, k0=2, k1=17):
    """Stands upright, the cover at the front, a little thicker than real."""
    box(v, i0, i1, -2, 2, k0, k1, cover)
    box(v, i0 + 1, i1 + 1, -1, 1, k0 + 1, k1 + 1, lambda i, j, k: IB_SAIL_DARK if j == 0 else IB_SAIL)  # pages
    box(v, i0, i0, -2, 2, k0, k1, dark)
    for i in (i0 + 1, i1 - 1):
        for k in (k0, k1 - 1):
            box(v, i, i + 1, -3, -3, k, k + 1, trim)


def logbook():  # 4: the logbook of the captain
    v = {}
    stand(v, 6)
    book(v, FI_BLUE_BOOK, FI_BLUE_BOOK_DARK, SM_BRASS)
    picture(v, ("   aa   ", "  a  a  ", "   aa   ", " aaaaaa ", "   aa   ", "a  aa  a", "aa aa aa", " aaaaaa ", "   aa   "), -4, 14, -3, {"a": FI_GOLD})
    box(v, 2, 3, -3, -3, 0, 2, IL_RED)  # ribbon
    for i, k in ((-5, 3), (4, 9), (-5, 11)):  # salt and a barnacle
        v[(i, -3, k)] = IL_WHITE
    return parts(Body=v)


def bottle():  # 5: the letter in a bottle
    v = {}
    for i in (-6, 3):  # cradle
        box(v, i, i + 1, -4, 3, 0, 2, SM_TIMBER)
        box(v, i, i + 1, -4, -4, 3, 3, SM_TIMBER_DARK)
        box(v, i, i + 1, 3, 3, 3, 3, SM_TIMBER_DARK)
    box(v, -8, 5, -1, 0, 1, 1, SM_TIMBER_DARK)
    for i in range(-9, 10):
        r = 4.2 if i < 4 else (3.2 if i == 4 else (2.4 if i == 5 else 1.7))
        if i in (8,):
            r = 2.3
        for j in range(-5, 5):
            for k in range(-5, 5):
                y, z = j + .5, k + .5
                if math.hypot(y, z) <= r:
                    c = FI_GLASS_DARK if z < -r * .5 or i == -9 else FI_GLASS
                    if i < 4 and y < 0 and -2 < z < 2.6 and -8 < i < 3:  # through the glass: the rolled letter
                        c = FI_PAPER_DARK if z < -1 else (IL_RED if i == -3 else (FI_INK if k == 1 and i % 4 else FI_PAPER))
                    elif z > r * .55 and i % 9 not in (0, 1):
                        c = FI_GLASS_LIGHT
                    v[(i, j, 7 + k)] = c
    for i in (10, 11):
        box(v, i, i, -1, 0, 6, 7, FI_CORK)
    tube(v, [(7, -2, 5, .7), (8, -3, 2, .7), (9, -3, 0, .7)], IL_ROPE)
    return parts(Body=v)


def miner_lamp():  # 6: the lamp from the mine, with the mine map of Tobias
    v = {}
    box(v, -8, 7, -4, 4, 0, 0, SM_STONE_DARK)
    box(v, -8, 1, -3, 3, 1, 3, lambda i, j, k: SM_BRASS if k == 3 or i in (-8, 1) else SM_COPPER)
    box(v, -6, -1, -2, 2, 4, 10, FI_LAMP_GLOW)
    for i in (-7, 0):
        for j in (-3, 3):
            box(v, i, i, j, j, 4, 10, SM_IRON_DARK)
    box(v, -7, 0, -3, -3, 7, 7, SM_IRON_DARK)
    box(v, -8, 1, -3, 3, 11, 12, SM_BRASS)
    box(v, -6, -1, -2, 2, 13, 14, SM_IRON_DARK)
    for n in range(-5, 5):  # handle
        k = 15 + round(math.sqrt(max(0, 25 - (n + .5) ** 2)) * .8)
        box(v, n - 3, n - 3, 0, 0, k - (abs(n + .5) > 3), k, SM_IRON)
    box(v, 3, 7, 1, 1, 1, 9, lambda i, j, k: FI_PAPER_DARK if (i, k) in ((7, 9), (3, 1)) else FI_PAPER)  # the map leans beside it
    picture(v, ("ii i", "i  i", "iiii", " b  ", "bbb "), 3, 8, 1, {"i": FI_INK, "b": FI_WATER_LIGHT})
    for i, j, k in ((4, -2, 1), (5, -2, 1), (5, -3, 1), (4, -2, 2)):  # a lump of ore
        v[(i, j, k)] = FI_ROCK if k == 1 else FI_ICE
    return parts(Body=v)


def frozen_diary():  # 7: the diary of Bram, in a block of ice
    v = {}
    book(v, FI_LEATHER, FI_LEATHER_DARK, SM_IRON, k0=1, k1=16)
    picture(v, ("  ffff  f", " ffffffff", "fefffffff", " ffffffff", "  ffff  f"), -4, 13, -3, {"f": FI_ICE_LIGHT, "e": FI_INK})  # a fish: Bram is a fisherman
    for i in range(-10, 10):  # ice grows over the lower part and up the right side
        for j in range(-5, 5):
            top = 5 + wave(i, j, 0, .6) * 1.2 + max(0, i - 2) * 1.0 - (abs(i + .5) > 8.5) * 3 - (abs(j + .5) > 4) * 1.5
            for k in range(0, max(1, round(top))):
                if (i, j, k) not in v or j < -2:
                    v[(i, j, k)] = FI_ICE_LIGHT if wave(i, j, k, .7) > .9 else (FI_ICE_DARK if k == 0 or wave(i, j, k, .7) < -1.4 else FI_ICE)
    for i in range(-6, 7):  # snow and icicles at the top
        box(v, i, i, -2, 1, 17, 17 + (wave(i, 0, 0) > .3), FI_SNOW)
        if i % 3 == 0:
            box(v, i, i, -3, -3, 15 - i % 2, 17, FI_ICE_LIGHT)
    return parts(Body=v)


def pirate_gold():  # 8: gold from the treasury
    v = {}
    coin = lambda i, j, k: FI_GOLD_LIGHT if (i * 3 + j * 5 + k * 7) % 5 == 0 else (FI_GOLD_DARK if (i + j * 2 + k * 3) % 4 == 0 else FI_GOLD)
    for i in range(-10, 10):
        for j in range(-6, 6):
            h = 7.5 - math.hypot((i + .5) * .75, (j + .5) * 1.25) + wave(i, j, 0, .8) * .5
            box(v, i, i, j, j, 0, round(h) if h >= 1 else -1, coin)
    for i, j in ((-9, -5), (8, -5), (-10, 3), (9, 2)):
        box(v, i, i + 1, j, j + 1, 0, 0, FI_GOLD)
    # a goblet, a skull and jewels
    box(v, -4, -1, -1, 2, 7, 8, FI_GOLD_DARK)
    box(v, -3, -2, 0, 1, 9, 11, FI_GOLD)
    for k in range(12, 18):
        r = 3 if k > 13 else 2
        for i in range(-r, r):
            for j in range(-r, r):
                if math.hypot(i + .5, j + .5) <= r + .1 and (k < 14 or math.hypot(i + .5, j + .5) > r - 1.1):
                    v[(i - 2, j + 1, k)] = IL_RED if k == 15 and (i + j) % 3 == 0 else (FI_GOLD_LIGHT if k == 17 or i == -r else FI_GOLD)
    box(v, 2, 6, -4, 0, 4, 8, IB_SAIL)
    box(v, 3, 5, -4, -1, 3, 3, IB_SAIL)
    for i in (2, 5):
        box(v, i, i + 1, -5, -4, 5, 6, FI_BLACK)
        v.pop((i, -5, 5), None), v.pop((i + 1, -5, 5), None), v.pop((i, -5, 6), None), v.pop((i + 1, -5, 6), None)
    v[(4, -4, 4)] = FI_BLACK
    for i, j, k, c in ((-7, -4, 3, IL_RED), (0, -5, 3, FI_ICE), (8, -2, 2, IL_PURPLE), (-5, -5, 2, IL_LEAF)):
        box(v, i, i + 1, j, j + 1, k, k + 1, c)
    return parts(Body=v)


def lagoon_antenna():  # 9: the aerial fished out of the lagoon, a little jellyfish still on it
    v = {}
    ellipsoid(v, (0, 0, 0), (7, 4.5, 2.4), lambda i, j, k: FI_SAND_DARK if wave(i, j, k) > 1 else FI_SAND, lambda i, j, k: k >= 0)
    box(v, -1, 0, -1, 0, 1, 20, lambda i, j, k: SM_IRON if i else SM_IRON_DARK)
    for k, half in ((8, 8), (12, 7), (16, 5)):
        box(v, -half, half - 1, -1, 0, k, k, lambda i, j, kk: FI_BRONZE if i % 5 == 0 else SM_IRON)
        for i in (-half - 1, half):
            box(v, i, i, -1, 0, k - 1, k + 1, SM_BRASS)
        box(v, -2, 1, -2, 1, k, k, SM_IRON_DARK)
    box(v, -2, 1, -2, 1, 20, 21, IL_RED)
    for i, j, top in ((-5, -2, 8), (-4, 1, 6), (4, 1, 7), (2, -3, 4)):  # seaweed
        for k in range(1, top):
            v[(i + (k // 2 % 2), j, k)] = SM_MOSS if k % 3 else SM_MOSS_DARK
    tube(v, [(-1, -2, 7, .7), (-3, -2, 10, .7), (0, -2, 13, .7)], SM_MOSS)
    ellipsoid(v, (5, -2, 13.5), (3, 2.6, 2.6), lambda i, j, k: FI_CAP_SPOT if (i + j * 2 + k) % 6 == 0 else FI_JELLY, lambda i, j, k: k >= 13)
    for i in (3, 5, 6):
        for k in range(9 + i % 2, 13):
            v[(i + (k % 4 == 0), -2, k)] = FI_JELLY_DARK
    return parts(Body=v)


def beacon():  # 10: the emergency transmitter, still on
    v = {}
    box(v, -7, 6, -4, 3, 0, 10, lambda i, j, k: FI_ORANGE_DARK if k in (0, 10) or i in (-7, 6) else FI_ORANGE)
    box(v, -7, 6, -5, -5, 1, 2, lambda i, j, k: FI_BLACK if (i + k) // 2 % 2 else IL_YELLOW)
    box(v, -5, 0, -5, -5, 4, 8, SM_IRON_DARK)  # a small screen with a wave
    for i, k in ((-5, 6), (-4, 6), (-3, 7), (-2, 5), (-1, 6), (0, 6)):
        v[(i, -5, k)] = FI_SOUL_GLOW
    for k, c in ((8, IL_RED), (6, IL_WHITE), (4, IL_WHITE)):
        box(v, 3, 4, -5, -5, k, k, c)
    for i in (-6, 5):  # handles
        box(v, i, i, -1, 0, 11, 12, SM_IRON_DARK)
    box(v, -6, -3, -1, 0, 13, 13, SM_IRON_DARK)
    box(v, 2, 5, -1, 0, 13, 13, SM_IRON_DARK)
    box(v, -2, 1, -2, 1, 11, 11, SM_IRON)
    box(v, -2, 1, -2, 1, 12, 15, lambda i, j, k: FI_RED_GLOW)
    box(v, -1, 0, -1, 0, 16, 16, IL_WHITE)
    box(v, 5, 5, 2, 2, 11, 20, SM_IRON)
    box(v, 5, 5, 2, 2, 21, 21, IL_RED)
    ellipsoid(v, (-6, 0, 10), (3, 3, 2), FI_GLASS, lambda i, j, k: k >= 10 and (i, j, k) not in v)  # slime of the sewer
    box(v, -8, -8, -3, -2, 5, 10, FI_GLASS)
    box(v, -8, -8, 0, 0, 8, 10, FI_GLASS_DARK)
    return parts(Body=v)


def easel(v, half, k0, k1, frame, frame_light):
    """A drawing in a frame, leaning on a small stand."""
    for i in (-half + 1, half - 2):
        box(v, i, i + 1, -2, 3, 0, 0, SM_TIMBER_DARK)
        box(v, i, i + 1, 2, 2, 1, k0 + 3, SM_TIMBER_DARK)
    box(v, -half, half - 1, 0, 1, k0, k1, SM_TIMBER_DARK)
    for i in range(-half, half):
        for k in range(k0, k1 + 1):
            edge = min(i + half, half - 1 - i, k - k0, k1 - k)
            v[(i, -1 if edge < 1 else 0, k)] = (frame_light if (i + k) % 5 == 0 else frame) if edge < 1 else FI_PAPER


def drawing():  # 11: drawing of Noor: a harbour with cranes and a flash of lightning
    v = {}
    easel(v, 10, 1, 17, SM_TIMBER, SM_TIMBER_LIGHT)
    picture(v, (
        "  ggggg     gggg  ",
        " ggggggg   gggggg ",
        "  gggggg    gggg  ",
        "      y           ",
        "     yy    rrrrrr ",
        "    yyyy   r   r  ",
        " bbbbbyy   r   k  ",
        " b   by    r      ",
        " b   k     r      ",
        " b        rrr     ",
        " b        r r     ",
        "bbb   nnnnnnnn    ",
        "wwwww  nnnnnn  www",
        "wWwwWwwwWwwwWwwwWw",
        "wwwwwwwwwwwwwwwwww"), -9, 16, 0,
        {"g": FI_STORM, "y": IL_YELLOW, "r": IL_RED, "b": FI_ORANGE, "k": FI_INK, "n": FI_LEATHER, "w": FI_WATER, "W": FI_WATER_LIGHT})
    for n, c in enumerate((IL_RED, FI_WATER, IL_YELLOW)):  # her crayons
        box(v, -4 + n * 3, -3 + n * 3 + 1, -4 + n % 2, -4 + n % 2, 0, 0, c)
    return parts(Body=v)


def compass():  # 12: the compass that points to the glowing coast
    v = {}
    disc = lambda k, r, fn: [v.__setitem__((i, j, k), fn(i, j, k) if callable(fn) else fn) for i in range(-9, 9) for j in range(-9, 9) if math.hypot(i + .5, j + .5) <= r]
    disc(0, 5.5, FI_GOLD_DARK)
    disc(1, 7.4, FI_GOLD)
    disc(2, 7.6, FI_GOLD_DARK)
    disc(3, 7.4, lambda i, j, k: FI_PAPER if math.hypot(i + .5, j + .5) < 6.2 else FI_GOLD)
    for i, j in ((0, 5), (0, -6), (5, 0), (-6, 0)):
        for a in (0, -1):
            v[(i + a if i == 0 else i, j + a if j == 0 else j, 3)] = FI_INK
    for n in range(-5, 5):  # the needle glows: not to the north, but to the coast
        c = FI_LAVA_GLOW if n < 0 else FI_INK
        box(v, n, n, round(n * .7), round(n * .7) + (abs(n) < 3), 4, 4, c)
    v[(0, 0, 5)] = SM_BRASS
    disc_y(v, 7, 8, 0, 11, 7.4, lambda i, j, k: FI_GOLD_DARK if math.hypot(i + .5, k + .5) > 6.4 else (FI_GOLD if j == 8 else FI_GOLD_LIGHT))  # open lid
    picture(v, ("     rr     ", "     rr     ", "     rr     ", "    rrww    ", "wwwwrrwwrrrr", "rrrrwwrrwwww", "    wwrr    ", "     ww     ", "     ww     ", "     ww     "), -6, 15, 6, {"r": IL_RED, "w": IL_WHITE})
    box(v, -2, 1, 6, 8, 3, 4, SM_BRASS)
    disc_y(v, 7, 8, 0, 20, 2.2, SM_BRASS, 1.0)
    return parts(Body=v)


def carved_stone():  # 13: coordinates scratched in basalt from the lava coast
    v = {}
    for i in range(-8, 8):
        for j in range(-4, 4):
            top = 18 - abs(i + .5) * .5 - (abs(i + .5) > 6) * 3 + wave(i, 0, 0, .8) - (j > 1) * (j - 1) * 2
            for k in range(0, round(top)):
                if abs(j + .5) < 4.2 - k * .08:
                    v[(i, j, k)] = FI_BASALT_DARK if wave(i, j, k, .8) > 1.1 else (FI_ROCK_DARK if wave(i, j, k, .8) < -1.5 else FI_BASALT)
    front = {}
    for (i, j, k) in v:
        front[(i, k)] = min(j, front.get((i, k), 9))
    marks = ("n    ii ii", "nn n i   i", "n nn ii  i", "n  n  i  i", "n  n ii  i", "          ", "iii i  w w", "i i i  w w", "i i i  www", "iii i  www")
    for n, row in enumerate(marks):
        for m, ch in enumerate(row):
            p = (m - 5, 14 - n)
            if ch != " " and p in front:
                v[(p[0], front[p], p[1])] = FI_PAPER
    for i0, k0, steps in ((-7, 0, ((0, 1), (1, 1), (0, 1), (1, 0))), (5, 0, ((0, 1), (0, 1), (-1, 1), (0, 1))), (-1, 0, ((0, 1), (1, 1), (0, 1)))):  # lava still glows in the cracks
        i, k = i0, k0
        for di, dk in ((0, 0), *steps):
            i, k = i + di, k + dk
            if (i, k) in front:
                v[(i, front[(i, k)], k)] = FI_LAVA_GLOW
    return parts(Body=v)


def spyglass():  # 14: the spyglass from the misty archipelago
    v = {}
    for a, b in ((-5, -3), (4, -3), (-1, 4)):  # three legs
        tube(v, [(0, 0, 9, .8), (a, b, 0, .8)], lambda i, j, k: SM_BRASS if k < 2 else SM_TIMBER)
    box(v, -1, 0, -1, 0, 9, 11, SM_BRASS)
    for i in range(-11, 11):  # along X, the wide end up on the right
        r, c = (1.6, FI_GOLD) if i < -5 else ((2.3, FI_LEATHER) if i < 2 else (3.1, FI_LEATHER_DARK))
        if i in (-11, -5, -6, 1, 2, 10, 9):
            r, c = r + .5, FI_GOLD_LIGHT if i in (-5, 2) else FI_GOLD
        rise = 13 + round(i * .28)
        for j in range(-5, 5):
            for k in range(-5, 5):
                if math.hypot(j + .5, k + .5) <= r:
                    v[(i, j, rise + k)] = FI_ICE_LIGHT if i == 10 and math.hypot(j + .5, k + .5) < 2.3 else c
    for i, k in ((4, 15), (6, 15), (5, 16)):  # a small star scratched in the leather
        v[(i, -4, k)] = FI_GOLD
    return parts(Body=v)


FIVE = (
    "                  ",
    " yy               ",
    " yy               ",
    "                  ",
    "hhh rrr ggg eee   ",
    "sss sss sss ddd   ",
    "sss www sss ddd hh",
    "www bbb aaa nnn ss",
    "wrw aaa aba nnn ss",
    "www aaa bbb nnn pp",
    "www aaa bbb nnn pp",
    "kkk eee bbb kkk pp",
    "kkk eee kkk kkk kk",
    "llllllllllllllllll",
    "lLllLllLllLllLllLl",
)


def portrait():  # 15: drawing of Noor: all five of them, rescued
    v = {}
    easel(v, 10, 1, 17, FI_GOLD, FI_GOLD_LIGHT)
    picture(v, FIVE, -9, 16, 0, {
        "y": IL_YELLOW, "v": IL_RED, "h": FI_LEATHER_DARK, "r": IL_RED, "g": FI_ORANGE, "b": IB_NAVY, "s": FI_SKIN, "d": FI_SKIN_DEEP,
        "w": FI_CLOUD_SHADE, "a": IL_YELLOW, "n": IL_LEAF_DARK, "p": FI_CAP, "k": FI_INK, "e": IL_LEAF, "l": IL_LEAF, "L": IL_LEAF_LIGHT})
    picture(v, ("r r", "rrr", " r "), 3, 15, 0, {"r": IL_RED})
    for i in (-10, 9):  # corners of the frame
        for k in (1, 17):
            box(v, i, i, -2, -1, k, k, FI_GOLD_LIGHT)
    box(v, -2, 1, -2, -1, 18, 18, FI_GOLD)
    box(v, -1, 0, -2, -1, 19, 19, IL_RED)
    return parts(Body=v)


ROLES = [(name, make, V) for name, make in (
    ("Find1", sea_chart), ("Find2", broken_radio), ("Find3", coat), ("Find4", logbook), ("Find5", bottle),
    ("Find6", miner_lamp), ("Find7", frozen_diary), ("Find8", pirate_gold), ("Find9", lagoon_antenna), ("Find10", beacon),
    ("Find11", drawing), ("Find12", compass), ("Find13", carved_stone), ("Find14", spyglass), ("Find15", portrait),
)]
