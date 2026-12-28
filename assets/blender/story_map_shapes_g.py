# Story, set G: the small things you carry, find, pull or break (Config/BlockModels `mesh`, laid over the
# part by story/client/BlockModelsController). Own palette voxel_kit.STORY_COLORS["StoryMapG"], voxel 0.1
# stud. Voxel (0, 0, 0) is the lowest point; how far that is under the middle of the part is `bottom` in
# Config/BlockModels. +Y here is +Z of the part (the front of a switch, a padlock and the radio), Roblox
# x = -i. A part named Tint* gets no texture but the colour of the part.
import math

from defense_shapes_a import angle_of, disc, parts, polar
from island_shapes_a import wave
from voxel_kit import COLORS, box, ellipsoid

globals().update(COLORS)

V = 0.1


def round_x(v, i0, i1, cy, cz, r, fn, hole=-1):
    """A cylinder along X."""
    n = math.ceil(r) + 1
    for i in range(i0, i1 + 1):
        for j in range(-n, n):
            for k in range(-n, n):
                d = math.hypot(j + .5, k + .5)
                if hole < d <= r:
                    v[(i, cy + j, cz + k)] = fn(i, j, k) if callable(fn) else fn


def round_y(v, j0, j1, cx, cz, r, fn, hole=-1):
    """A cylinder along Y."""
    n = math.ceil(r) + 1
    for j in range(j0, j1 + 1):
        for i in range(-n, n):
            for k in range(-n, n):
                d = math.hypot(i + .5, k + .5)
                if hole < d <= r:
                    v[(cx + i, j, cz + k)] = fn(i, j, k) if callable(fn) else fn


def antenna():  # 2.8 high, middle of the part at k 12
    v = {}
    disc(v, 0, 1, 9, lambda i, j, k: SI_DARK if k == 0 or angle_of(i, j) % 90 < 12 else SI_STEEL)
    disc(v, 2, 3, 5, SOLID(SI_DARK))
    for n in range(4):
        x, y = polar(n * 90 + 45, 6.6)
        box(v, math.floor(x), math.floor(x), math.floor(y), math.floor(y), 2, 2, SI_BRASS)
    box(v, -5, 4, -4, 3, 4, 10, lambda i, j, k: SI_GREEN_DARK if i in (-5, 4) or k in (4, 10) else SI_GREEN)  # the box with a dial
    round_y(v, -5, -5, -1, 7, 2.6, SI_CREAM)
    box(v, -1, 0, -6, -6, 7, 8, SI_RED)
    box(v, 3, 3, -5, -5, 5, 5, SI_RED)
    box(v, 3, 3, -5, -5, 8, 9, SI_LAMP_GLOW)
    box(v, -1, 0, -1, 0, 11, 27, lambda i, j, k: SI_STEEL_LIGHT if i else SI_STEEL)
    for k, half in ((13, 11), (17, 9), (21, 7), (24, 5)):
        box(v, -half, half - 1, -1, -1, k, k, SI_STEEL_LIGHT)
        for i in (-half - 1, half):
            box(v, i, i, -2, 0, k - 1, k + 1, SI_BRASS)
        box(v, -2, 1, -2, 1, k, k, SI_DARK)
    for m in range(9):  # wire from the top to the box
        box(v, 1 + m // 2, 1 + m // 2, 1, 1, 24 - m * 2, 25 - m * 2, SI_COPPER)
    for i in range(-5, 5):  # a small dish
        for k in range(-5, 5):
            d = math.hypot(i + .5, k + .5)
            if d < 5:
                box(v, i + 9, i + 9, -4 + int(d * .5), -4 + int(d * .5), 7 + k, 7 + k, SI_STEEL_LIGHT if d > 3.8 else SI_CREAM)
    box(v, 5, 9, -3, -2, 6, 7, SI_DARK)
    box(v, 8, 9, -7, -5, 6, 7, SI_BRASS)
    box(v, -2, 1, -2, 1, 28, 31, SI_RED_GLOW)
    box(v, -2, 1, -2, 1, 32, 32, SI_DARK)
    return parts(Body=v)


def SOLID(c):
    return lambda i, j, k: c


def battery():  # 1.6 x 1.2 x 1.2, middle at k 6
    v = {}
    box(v, -8, 7, -6, 5, 0, 9, lambda i, j, k: SI_BLACK if k in (0, 9) or i % 4 == 0 and j in (-6, 5) and k > 6 else SI_DARK)
    box(v, -9, 8, -7, 6, 2, 5, lambda i, j, k: SI_YELLOW_DARK if k in (2, 5) else SI_YELLOW)
    box(v, -9, 8, -7, 6, 10, 10, SI_STEEL)
    for i0, c in ((-7, SI_RED), (4, SI_BLUE)):  # poles with a clamp
        box(v, i0, i0 + 2, -1, 1, 11, 12, c)
        box(v, i0 + 1, i0 + 1, 0, 0, 13, 13, SI_BRASS)
        box(v, i0 - 1, i0 + 3, 0, 0, 12, 12, SI_BRASS)
    for n in range(8):  # cable over the lid
        box(v, -5 + n, -5 + n, 2 + (n in (2, 3, 4)), 2 + (n in (2, 3, 4)), 11, 11, SI_RED if n < 4 else SI_BLUE)
    for i in (-7, 6):  # a leather handle
        box(v, i, i, -5, -4, 10, 14, SI_LEATHER)
    box(v, -7, 6, -5, -4, 15, 15, SI_LEATHER_DARK)
    bolt = ((1, 5), (0, 5), (0, 4), (-1, 4), (1, 3), (0, 3), (-1, 3), (0, 2), (-1, 2))
    for i, k in bolt:
        v[(i, -8, k)] = SI_BLACK
    for n in range(4):  # charge
        box(v, -6 + n * 2, -6 + n * 2, -7, -7, 7, 8, SI_GREEN_GLOW if n < 3 else SI_BLACK)
    for i in (-9, 8):
        for j in (-7, 6):
            box(v, i, i, j, j, 2, 5, SI_STEEL)
    return parts(Body=v)


def speaker():  # 1.4 x 1.4 x 1, middle at k 8 (feet 1)
    v = {}
    box(v, -7, 6, -4, 5, 1, 14, lambda i, j, k: SI_WOOD_DARK if (i + 7) % 5 == 4 and j == 5 or wave(i, j * 3, k, .5) > 1.2 else SI_WOOD)
    for k in (1, 14):
        box(v, -8, 7, -5, 6, k, k, SI_WOOD_DARK)
    for i in (-8, 7):
        for j in (-5, 6):
            box(v, i, i, j, j, 1, 14, SI_BRASS if i == j else SI_WOOD_DARK)
            box(v, i, i, j, j, 0, 0, SI_BLACK)
    for r, y, c, hole in ((5.6, -5, SI_BRASS, 4.4), (4.4, -5, SI_DARK, 3.6), (3.6, -4, SI_LEATHER, -1), (1.8, -5, SI_DARK, -1), (1.1, -6, SI_STEEL_LIGHT, -1)):
        round_y(v, y, y, 0, 7, r, c, hole)
    for n in range(8):
        x, y = polar(n * 45 + 22, 5.1)
        box(v, math.floor(x), math.floor(x), -6, -6, 7 + math.floor(y), 7 + math.floor(y), SI_BRASS_LIGHT)
    box(v, 4, 5, -5, -5, 12, 13, SI_LAMP_GLOW)
    box(v, -6, -5, -6, -5, 12, 13, SI_BRASS)
    for i in (-4, 3):
        box(v, i, i, 0, 1, 15, 16, SI_BRASS)
    box(v, -4, 3, 0, 1, 17, 17, SI_LEATHER_DARK)
    for n in range(7):  # a loose cable behind it
        box(v, -2 + n // 2, -2 + n // 2, 6, 7 if n > 4 else 6, 9 - n, 9 - n, SI_COPPER)
    return parts(Body=v)


def key():  # lies flat, 1.7 long, middle at k 1
    v = {}
    for i in range(-5, 5):
        for j in range(-5, 5):
            d, a = math.hypot(i + .5, j + .5), angle_of(i, j) % 120
            if 2.8 < d < 4.8 or d < 1.4 or d <= 3 and (a < 16 or a > 104):
                box(v, i - 5, i - 5, j, j, 0, 2 if d > 2.8 and d < 4 else 1, SI_BRASS_LIGHT if d > 3.9 else SI_BRASS)
    v[(-5, 0, 2)] = v[(-6, 0, 2)] = v[(-5, -1, 2)] = v[(-6, -1, 2)] = SI_RED
    box(v, 0, 9, -1, 0, 0, 1, lambda i, j, k: SI_BRASS_DARK if i in (1, 3) else SI_BRASS)
    for i in (0, 2):
        box(v, i, i, -2, 1, 0, 2, SI_BRASS_LIGHT)
    for i, long in ((5, 3), (6, 2), (8, 4), (9, 3)):
        box(v, i, i, 1, long, 0, 1, SI_BRASS)
    return parts(Body=v)


def backpack():  # 1.8 x 1.2 x 1.3, front -Y, middle at k 6
    v = {}
    for k in range(0, 13):
        out = 0 if 1 < k < 11 else 1
        box(v, -7 + out, 6 - out, -4 + out, 4 - out, k, k, lambda i, j, kk: SI_CANVAS_DARK if kk < 2 or i % 7 == 0 and j < 0 else (SI_CANVAS_LIGHT if wave(i, j, kk, .6) > 1 else SI_CANVAS))
    box(v, -8, 7, -5, 5, 9, 12, lambda i, j, k: SI_LEATHER if k == 9 else SI_CANVAS_DARK)  # flap
    box(v, -6, 5, -5, -4, 7, 8, SI_CANVAS_DARK)
    for i in (-4, 3):  # straps with buckles
        box(v, i, i, -6, -6, 3, 12, SI_LEATHER)
        box(v, i - (i > 0), i + (i < 0), -7, -7, 6, 7, SI_BRASS)
    box(v, -3, 2, -7, -5, 1, 5, SI_CANVAS_LIGHT)
    box(v, -3, 2, -8, -8, 4, 5, SI_LEATHER)
    v[(0, -9, 4)] = v[(-1, -9, 4)] = SI_BRASS
    for i0 in (-9, 7):  # side pockets, one with a bottle
        box(v, i0, i0 + 1, -3, 2, 1, 6, SI_CANVAS_LIGHT if i0 < 0 else SI_CANVAS_DARK)
    disc(bottle := {}, 7, 10, 1.6, SOLID(SI_GREEN))
    disc(bottle, 11, 12, .9, SOLID(SI_LEATHER_DARK))
    v.update({(i - 9, j, k): c for (i, j, k), c in bottle.items()})
    round_x(v, -10, 9, 0, 16, 3.2, lambda i, j, k: SI_LEATHER_DARK if i in (-6, 5) else (SI_CREAM if i in (-10, 9) and math.hypot(j + .5, k + .5) % 2 < 1 else (SI_RED if i % 4 else SI_RED_DARK)))
    for m in range(6):  # a rope on the side
        box(v, 9, 9, 3 - m % 2, 3 - m % 2, 2 + m, 2 + m, SI_CREAM)
    return parts(Body=v)


def spyglass():  # along Y, 3 long, wide end at -Y, middle at k 5
    v = {}
    for j0, j1, r, a, b in ((-15, -4, 4.6, SI_LEATHER, SI_LEATHER_DARK), (-3, 5, 3.7, SI_BRASS, SI_BRASS_DARK), (6, 14, 2.8, SI_BRASS_LIGHT, SI_BRASS)):
        round_y(v, j0, j1, 0, 5, r, lambda i, j, k, a=a, b=b: b if (j + 20) % 6 == 0 or k < -r * .5 else a)
    for j, r in ((-17, 5.4), (-16, 5.4), (-4, 5), (5, 4.2), (14, 3.5), (15, 3.5)):
        round_y(v, j, j, 0, 5, r, SI_BRASS_LIGHT if j != 15 else SI_DARK)
    round_y(v, -17, -17, 0, 5, 4, SI_GLASS)
    for i, k in ((-2, 7), (-1, 7), (-2, 6)):
        v[(i, -17, k)] = SI_CREAM
    round_y(v, 15, 15, 0, 5, 1.8, SI_GLASS)
    for m in range(8):  # a cord with a red tassel
        box(v, 4 + (m > 5), 4 + (m > 5), 2, 2, 5 - m // 2, 5 - m // 2, SI_RED)
    box(v, 4, 5, 1, 3, 0, 1, SI_RED_DARK)
    return parts(Body=v)


def lever():  # 3.5 high, middle at k 17
    v = {}
    box(v, -5, 4, -5, 4, 0, 1, SI_DARK)
    for i in (-4, 3):
        for j in (-4, 3):
            box(v, i, i, j, j, 2, 2, SI_BRASS)
    round_x(v, -3, 2, 0, 4, 3.4, lambda i, j, k: SI_BRASS if i in (-3, 2) else SI_STEEL)
    box(v, -2, 1, -2, 1, 6, 26, lambda i, j, k: SI_STEEL_LIGHT if i == -2 or k % 7 == 0 else SI_STEEL)
    box(v, 2, 2, -1, 0, 9, 24, SI_BRASS)  # the grip that frees it
    for k in (10, 22):
        box(v, -3, 3, -2, 1, k, k + 1, SI_DARK)
    disc(v, 26, 27, 3, SOLID(SI_BRASS))
    disc(v, 28, 34, lambda k: 2.6 if k in (28, 34) else (3.4 if k in (30, 32) else 3), lambda i, j, k: SI_RED_LIGHT if k == 34 or i == -3 else (SI_RED_DARK if k in (29, 31, 33) else SI_RED))
    disc(v, 35, 35, 1.6, SOLID(SI_BRASS_LIGHT))
    return parts(Body=v)


def switch():  # fitted to the part: 1 x 1.4 x 0.4, front +Y, middle at k 8
    v, tint = {}, {}
    box(v, -6, 5, -5, 0, 0, 15, lambda i, j, k: SI_STEEL if i in (-6, 5) or k in (0, 15) else SI_DARK)
    for i in (-5, 4):
        for k in (1, 14):
            v[(i, 1, k)] = SI_BRASS
    for i0 in (-3, 1):  # copper clips top and bottom
        for k0 in (3, 11):
            box(v, i0, i0 + 1, 1, 3, k0, k0 + 1, SI_COPPER)
    box(v, -4, 3, 1, 1, 7, 8, SI_BLACK)
    box(v, -2, 1, -4, -2, 16, 18, SI_STEEL)  # the pipe of the cable
    for i in (-3, 2):  # the handle in the colour of the part
        box(tint, i, i, 2, 3, 5, 12, 0)
    box(tint, -3, 2, 3, 4, 10, 12, 0)
    box(tint, -1, 0, 5, 7, 10, 12, 0)
    box(tint, -2, 1, 8, 9, 9, 13, 0)
    round_y(tint, 1, 1, 0, 8, 1.2, 0)
    return parts(Body=v, Tint=tint)


def padlock():  # 0.9 x 1.3 x 0.5, front +Y, middle at k 6
    v = {}
    for k in range(0, 9):
        out = 1 if k in (0, 8) else 0
        box(v, -5 + out, 4 - out, -3, 2, k, k, lambda i, j, kk: SI_BRASS_DARK if kk == 0 or i in (-5, 4) else (SI_RUST if wave(i, j, kk, .8) > 1.2 else SI_BRASS))
    for k in (1, 7):
        box(v, -5, 4, 3, 3, k, k, SI_BRASS_LIGHT)
    for i in (-4, 3):
        for k in (1, 7):
            v[(i, 4, k)] = SI_DARK
    round_y(v, 3, 3, 0, 4, 2.4, SI_STEEL)
    round_y(v, 4, 4, 0, 5, 1.2, SI_BLACK)
    box(v, -1, 0, 4, 4, 2, 4, SI_BLACK)
    for i in (-4, 2):  # the bow
        box(v, i, i + 1, -1, 0, 9, 12, lambda i, j, k: SI_STEEL_LIGHT if i in (-4, 2) else SI_STEEL)
    box(v, -3, 2, -1, 0, 12, 13, SI_STEEL)
    box(v, -2, 1, -1, 0, 14, 14, SI_STEEL_LIGHT)
    return parts(Body=v)


def brazier():  # 1.5 wide, 2.6 high, middle at k 13
    v = {}
    for n in range(3):  # three feet
        x, y = polar(n * 120 + 30, 6.5)
        for m in range(7):
            t = m / 6
            a, b = math.floor(x * (1 - t * .7)), math.floor(y * (1 - t * .7))
            box(v, a - 1, a, b - 1, b, m, m + 1, SI_DARK)
    disc(v, 5, 16, lambda k: 2.4 if k % 5 else 3.2, lambda i, j, k: SI_BRASS if k % 5 == 0 else (SI_STEEL if i < 0 else SI_DARK))
    disc(v, 17, 22, lambda k: 4 + (k - 17) * .75, lambda i, j, k: SI_BRASS_DARK if k == 17 or angle_of(i, j) % 45 < 9 else SI_BRASS)
    disc(v, 22, 22, 6, SOLID(SI_BLACK))
    disc(v, 23, 24, 7.6, lambda i, j, k: SI_BRASS_LIGHT if k == 24 else SI_BRASS, 6)
    for n in range(6):  # wood and coals round the wick
        x, y = polar(n * 60, 3.6)
        box(v, math.floor(x) - 1, math.floor(x), math.floor(y) - 1, math.floor(y), 23, 24 + n % 2, SI_WOOD_DARK if n % 2 else SI_BLACK)
    box(v, -1, 0, -1, 0, 23, 27, SI_CREAM)
    box(v, -1, 0, -1, 0, 28, 28, SI_BLACK)
    for n in range(4):
        x, y = polar(n * 90, 7.2)
        for m in range(3):
            box(v, math.floor(x), math.floor(x), math.floor(y), math.floor(y), 20 - m, 21 - m, SI_STEEL)
    return parts(Body=v)


def radio():  # 2.8 x 2 x 1.4, front +Y, middle at k 9
    v = {}
    box(v, -13, 12, -6, 5, 1, 16, lambda i, j, k: SI_WOOD_DARK if wave(i * .4, j, k * 2, .8) > 1.1 else SI_WOOD)
    for k in (0, 1, 17):
        box(v, -14, 13, -7, 6, k, k, SI_WOOD_DARK)
    box(v, -11, 1, 6, 6, 3, 15, SI_BRASS)  # the grille with the cloth behind it
    box(v, -10, 0, 7, 7, 4, 14, lambda i, j, k: SI_LEATHER_DARK if (i + 10) % 3 == 2 or k == 9 else SI_CREAM)
    box(v, 3, 11, 6, 6, 9, 15, SI_BRASS)  # the scale
    box(v, 4, 10, 7, 7, 10, 14, lambda i, j, k: SI_BLACK if k == 11 or k == 13 and i % 2 else SI_CREAM)
    box(v, 8, 8, 8, 8, 10, 14, SI_RED)
    for x in (5, 10):
        round_y(v, 6, 8, x, 5, 2, lambda i, j, k: SI_BRASS_LIGHT if j == 8 else SI_BRASS)
        box(v, x - 1, x, 9, 9, 5, 6, SI_DARK)
    v[(11, 7, 8)] = SI_LAMP_GLOW
    for i in (-7, 6):
        box(v, i, i, -1, 0, 18, 20, SI_BRASS)
    box(v, -7, 6, -1, 0, 21, 21, SI_LEATHER)
    return parts(Body=v)


def scroll():  # along Y, 2.5 long, middle at k 4
    v = {}
    round_y(v, -11, 10, 0, 4, 3.6, lambda i, j, k: SI_PAPER_DARK if (math.atan2(k + .5, i + .5) * 2 + math.hypot(i, k)) % 3 < .7 or j in (-11, 10) else SI_PAPER)
    for j in (-13, -12, 11, 12):
        round_y(v, j, j, 0, 4, 2 if j in (-13, 12) else 1.2, SI_WOOD_DARK)
    round_y(v, -2, 1, 0, 4, 4.4, lambda i, j, k: SI_RED if j in (-1, 0) else SI_RED_DARK)
    box(v, -2, 1, -2, 1, 8, 9, SI_RED)
    box(v, -1, 0, -1, 0, 10, 10, SI_BRASS)
    for j in range(-9, 9, 3):  # figures along the edge
        box(v, 1, 2, j, j + 1, 7, 7, SI_INK)
    return parts(Body=v)


def page():  # lies flat, 1.5 x 1, middle at k 0.5
    v = {}
    for i in range(-8, 8):
        a = -5 + (i * 7 % 5 == 0)
        b = 4 - (i * 3 % 7 == 1)
        for j in range(a, b + 1):
            lift = 1 if i in (-8, 7) or j == b and i > 3 else 0
            v[(i, j, lift)] = SI_PAPER_DARK if i in (-8, 7) or j in (a, b) else SI_PAPER
    for j, i0, i1 in ((-3, -6, 4), (-1, -6, 5), (1, -6, 2)):
        for i in range(i0, i1 + 1):
            if i % 4 != 3:
                v[(i, j, 1)] = SI_INK
    box(v, 3, 5, 1, 3, 1, 1, SI_RED)
    v[(4, 2, 2)] = SI_RED_DARK
    for i, j in ((-6, 3), (-5, 3), (-5, 2), (-4, 3)):  # a drawing of a wave
        v[(i, j, 1)] = SI_BLUE
    return parts(Body=v)


def bucket():  # 1.4, middle at k 7
    v = {}
    disc(v, 0, 13, lambda k: 5 + k * .14, lambda i, j, k: SI_DARK if k in (0, 4, 10) else (SI_RUST if wave(i, j, k, .7) > 1.2 else (SI_STEEL_LIGHT if angle_of(i, j) % 60 < 8 else SI_STEEL)), lambda k: -1 if k == 0 else 4 + k * .14)
    disc(v, 13, 13, 7.6, SOLID(SI_STEEL_LIGHT), 6)
    disc(v, 9, 9, 5.4, lambda i, j, k: SI_WATER_LIGHT if wave(i, j, 0, .9) > .8 else SI_WATER)
    for i in range(-7, 7):
        z = 14 + round(math.sqrt(max(0, 49 - (i + .5) ** 2)) * .7)
        box(v, i, i, 0, 0, 14 if i in (-7, 6) else z - (abs(i + .5) > 4), z, SI_DARK)
    box(v, -2, 1, -1, 0, 18, 19, SI_WOOD)
    for i, j in ((-2, -2), (1, 1)):  # two fish
        box(v, i, i + 2, j, j, 9, 10, SI_BLUE)
        v[(i + 3, j, 11)] = SI_BLUE
    return parts(Body=v)


ROLES = [
    ("ItemAntenna", antenna, V), ("ItemBattery", battery, V), ("ItemSpeaker", speaker, V), ("ItemKey", key, V), ("ItemBackpack", backpack, V),
    ("ItemSpyglass", spyglass, V), ("ItemLever", lever, V), ("ItemSwitch", switch, V), ("ItemPadlock", padlock, V), ("ItemBrazier", brazier, V),
    ("ItemRadio", radio, V), ("ItemScroll", scroll, V), ("ItemPage", page, V), ("ItemBucket", bucket, V),
]
