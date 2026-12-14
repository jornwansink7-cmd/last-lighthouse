# The smithy of the lobby (upgrade 2): abandoned and restored, the anvil and the ghost smith.
# The buildings stand around the middle of their plot, open side to the front (-Y), floor on Z=0.
import math

import voxel_kit as kit
from boss_shapes_b1 import carve, loft
from voxel_kit import box, ellipsoid, hang, mirror, speckle, tube

globals().update(kit.COLORS)

BUILDING = 0.4
FINE = 0.2
SMITH = 0.14


def masonry(light, mid, dark, seam, width=7, height=4):
    """Stones in rows, every second row shifted; works on walls in both directions."""
    def fn(i, j, k):
        row = k // height
        x = i + j + row % 2 * (width // 2) + 100
        if k % height == 0 or x % width == 0:
            return seam
        return (light, mid, mid, dark, mid)[(x // width * 7 + row * 13) % 5]
    return fn


def timber(i, j, k):
    return SM_TIMBER_DARK if (i * 5 + j * 3 + k // 5) % 9 == 0 else SM_TIMBER


def floor_planks(i, j, k):
    if i % 5 == 0:
        return SM_TIMBER_DARK
    return (SM_TIMBER, SM_TIMBER_LIGHT, SM_TIMBER)[(i // 5 * 3 + (j + i // 5 * 7) // 13) % 3]


def slates(i, j, k):
    row = (j + 60) // 4
    x = i + row % 2 * 3 + 60
    if (j + 60) % 4 == 0 or x % 6 == 0:
        return SM_SLATE_DARK
    return (SM_SLATE, SM_SLATE_LIGHT, SM_SLATE, SM_SLATE)[(x // 6 * 5 + row * 3) % 4]


def roof_height(j):
    return 27 + (19 - abs(j + 1)) * .55


def flagstones(i, j, k):
    row = (j + 60) // 6
    x = i + row % 2 * 4 + 60
    if (j + 60) % 6 == 0 or x % 9 == 0:
        return SM_STONE_DARK
    return (SM_STONE, SM_STONE_LIGHT, SM_STONE)[(x // 9 * 5 + row * 7) % 3]


def building_walls():
    stone = masonry(SM_STONE_LIGHT, SM_STONE, SM_STONE_DARK, SM_SEAM)
    walls = {}
    box(walls, -20, 19, -16, 15, 0, 0, flagstones)
    box(walls, -20, 19, 13, 15, 1, 26, stone)
    for i0 in (-20, 17):
        box(walls, i0, i0 + 2, -4, 12, 1, 26, stone)
        for j in range(-4, 16):  # gable
            for k in range(27, round(roof_height(j))):
                for i in range(i0, i0 + 3):
                    walls[(i, j, k)] = timber(i, j, k) if (j - 3) % 6 == 0 or k == 27 else SM_PLASTER
    return walls


def frame(vox):
    """Timber around the open front and on the corners."""
    for i0 in (-20, 17):
        box(vox, i0, i0 + 2, -16, -14, 1, 26, timber)
        box(vox, i0 - 1, i0 + 3, -17, -13, 1, 2, SM_STONE_DARK)
        box(vox, i0, i0 + 2, -13, -5, 24, 26, timber)
        tube(vox, [(i0 + 1.5, -13, 17, 1.2), (i0 + 1.5, -6, 24, 1.2)], timber)
    box(vox, -20, 19, -16, -14, 24, 26, timber)
    for s in (-1, 1):
        tube(vox, [(17 * s, -14.5, 17, 1.2), (10 * s, -14.5, 24, 1.2)], timber)


def furnace(cold):
    brick = masonry(SM_BRICK_LIGHT, SM_BRICK, SM_BRICK_DARK, SM_SEAM, 5, 3)
    stone = masonry(SM_STONE_LIGHT, SM_STONE, SM_STONE_DARK, SM_SEAM, 5, 4)
    vox = {}
    box(vox, -17, -4, 2, 12, 1, 4, stone)
    box(vox, -16, -5, 3, 12, 5, 15, brick)
    box(vox, -17, -4, 2, 12, 14, 15, stone)
    for k in range(16, 24):  # the hood
        n = (k - 16) // 2
        box(vox, -16 + n, -5 - n, 4 + n // 2, 12, k, k, brick)
    for (i, j, k) in list(vox):  # the mouth, an arch
        if j <= 9 and 5 <= k and (abs(i + 10.5 + .5) < 4 and k <= 9 or math.hypot(i + 10.5 + .5, (k - 9) * 1.1) < 4):
            del vox[(i, j, k)]
    box(vox, -15, -7, 9, 10, 5, 13, SM_COAL)
    box(vox, -15, -7, 1, 1, 4, 4, SM_IRON_LIGHT)  # iron lip
    for i in range(-14, -7):
        for j in range(3, 9):
            h = round(1 + .8 * math.sin(i * 1.9 + j * 2.3))
            for k in range(5, 6 + h):
                if cold:
                    vox[(i, j, k)] = SM_ASH if (i + j * 2 + k) % 3 else SM_COAL_LIGHT
                else:
                    vox[(i, j, k)] = SM_FORGE_GLOW if k == 5 + h else SM_COAL
    if not cold:  # flames
        for n, (i, j, h) in enumerate(((-13, 6, 2), (-12, 5, 4), (-11, 6, 5), (-10, 5, 3), (-9, 6, 4))):
            for k in range(6, 7 + h):
                vox[(i, j, k)] = SM_EMBER_GLOW if k < 6 + h * .6 else SM_FORGE_GLOW
    return vox


def chimney(vox, top):
    brick = masonry(SM_BRICK_LIGHT, SM_BRICK, SM_BRICK_DARK, SM_SEAM, 5, 3)
    box(vox, -14, -7, 6, 12, 24, top, brick)


def barrel(vox, i, j, radius, height, water=True):
    for k in range(1, height + 1):
        r = radius + .7 * math.sin(k / height * math.pi)
        for a in range(math.floor(i - r), math.ceil(i + r)):
            for b in range(math.floor(j - r), math.ceil(j + r)):
                d = math.hypot(a + .5 - i, b + .5 - j)
                if d <= r:
                    if k > height - 2 and d < r - 1.1:
                        if k == height - 1 and water:
                            vox[(a, b, k)] = SM_WATER_LIGHT if (a * 3 + b) % 5 == 0 else SM_WATER
                        continue
                    vox[(a, b, k)] = SM_IRON if k in (2, height - 2) else (SM_TIMBER_DARK if (a + b) % 3 == 0 else SM_TIMBER_LIGHT)


def lantern(vox, i, j, k):
    """Hangs with its top at k."""
    box(vox, i, i, j, j, k, k + 2, SM_IRON_DARK)
    box(vox, i - 1, i + 1, j - 1, j + 1, k - 1, k - 1, SM_IRON_DARK)
    box(vox, i - 1, i + 1, j - 1, j + 1, k - 4, k - 2, SM_WINDOW_GLOW)
    box(vox, i - 1, i + 1, j - 1, j + 1, k - 5, k - 5, SM_IRON_DARK)


def window(vox, i0, i1, j0, j1, k0, k1):
    for j in range(j0, j1 + 1):
        for k in range(k0, k1 + 1):
            edge = j in (j0, j1) or k in (k0, k1)
            cross = j == (j0 + j1) // 2 or k == (k0 + k1) // 2
            for i in range(i0, i1 + 1):
                vox[(i, j, k)] = SM_TIMBER_DARK if edge or cross else SM_WINDOW_GLOW


def smithy():
    walls = building_walls()
    frame(walls)
    for i0 in (-20, 17):
        window(walls, i0, i0 + 2, 0, 8, 10, 18)
    roof = {}
    for j in range(-21, 20):
        k = round(roof_height(j))
        for i in range(-23, 23):
            roof[(i, j, k)] = slates(i, j, k)
            roof[(i, j, k - 1)] = SM_TIMBER if i % 6 in (0, 1) or j in (-21, 19) else SM_TIMBER_DARK
    box(roof, -23, 22, -2, 0, 38, 38, lambda i, j, k: SM_SLATE_LIGHT if i % 5 else SM_SLATE_DARK)
    for i0 in (-23, 21):  # light edges
        for j in range(-21, 20):
            box(roof, i0, i0 + 1, j, j, round(roof_height(j)), round(roof_height(j)) + 1, SM_TIMBER_LIGHT)
    for p in [p for p in roof if -15 <= p[0] <= -6 and 5 <= p[1] <= 13]:  # room for the chimney
        del roof[p]
    forge = furnace(False)
    chimney(forge, 46)
    stone = masonry(SM_STONE_LIGHT, SM_STONE, SM_STONE_DARK, SM_SEAM, 5, 4)
    box(forge, -15, -6, 5, 13, 34, 35, stone)
    box(forge, -15, -6, 5, 13, 45, 47, stone)
    for p in [p for p in forge if p[2] > 42 and -12 <= p[0] <= -9 and 8 <= p[1] <= 10]:
        forge[p] = SM_COAL
    props = {}
    # bellows beside the fire
    for n in range(8):
        box(props, -3 + n // 3, 2 - n // 3, 4 + n, 4 + n, 5, 6 + n // 2, lambda i, j, k: SM_LEATHER_DARK if j % 2 else SM_LEATHER)
    box(props, -3, 2, 3, 12, 4, 4, timber)
    box(props, -3, -3, 4, 11, 1, 3, SM_TIMBER_DARK)
    box(props, 2, 2, 4, 11, 1, 3, SM_TIMBER_DARK)
    # tools on the back wall
    box(props, 1, 16, 12, 12, 21, 22, SM_TIMBER_LIGHT)
    for i, kind in ((3, "hammer"), (7, "tongs"), (11, "sword"), (15, "axe")):
        if kind == "hammer":
            box(props, i, i, 11, 11, 13, 22, SM_TIMBER_LIGHT)
            box(props, i - 2, i + 2, 10, 12, 12, 14, SM_IRON_LIGHT)
        elif kind == "tongs":
            for s in (-1, 1):
                box(props, i + s, i + s, 11, 11, 16, 22, SM_IRON)
                box(props, i, i, 11, 11, 14, 16, SM_IRON_LIGHT)
                box(props, i + s, i + s, 11, 11, 11, 14, SM_IRON)
        elif kind == "sword":
            box(props, i, i + 1, 11, 11, 9, 18, SM_IRON_LIGHT)
            box(props, i, i, 11, 11, 8, 8, SM_IRON_LIGHT)
            box(props, i - 2, i + 3, 11, 11, 19, 19, SM_BRASS)
            box(props, i, i + 1, 11, 11, 20, 22, SM_LEATHER)
        else:
            box(props, i, i, 11, 11, 10, 22, SM_TIMBER_LIGHT)
            box(props, i - 3, i, 11, 11, 11, 15, SM_IRON_LIGHT)
            box(props, i - 4, i - 4, 11, 11, 10, 16, SM_IRON_LIGHT)
    # workbench under them, with a vice and bars of iron
    box(props, 4, 16, 8, 12, 6, 6, SM_TIMBER_LIGHT)
    for i in (4, 15):
        box(props, i, i + 1, 8, 12, 1, 5, SM_TIMBER_DARK)
    box(props, 5, 8, 9, 11, 7, 7, SM_IRON)
    box(props, 5, 7, 9, 11, 8, 8, SM_BRASS)
    box(props, 12, 14, 8, 9, 7, 9, SM_IRON_DARK)
    box(props, 6, 14, 9, 11, 1, 3, lambda i, j, k: SM_COAL if (i + j + k) % 3 else SM_COAL_LIGHT)
    barrel(props, 12.5, -8, 4, 7)  # water to cool the metal
    barrel(props, -15, -7, 2.6, 8, False)
    for i, j, h in ((-16, -8, 16), (-14, -7, 14), (-15, -6, 15)):  # iron bars in a barrel
        box(props, i, i, j, j, 6, h, SM_IRON_LIGHT if i % 2 else SM_IRON)
    for n in range(3):  # fire wood
        for m in range(3 - n):
            box(props, -17 + 0, -12, -2 + m * 2 + n, -1 + m * 2 + n, 1 + n * 2, 2 + n * 2, lambda i, j, k: SM_PLASTER if i == -12 else SM_TIMBER)
    for s in (-1, 1):
        lantern(props, 14 * s, -15, 21)
    # the sign with an anvil, on an arm in front of the left post
    box(props, -19, -19, -25, -17, 22, 22, SM_IRON_DARK)
    for j in (-24, -19):
        box(props, -19, -19, j, j, 20, 21, SM_IRON_DARK)
    box(props, -19, -18, -26, -17, 12, 19, SM_TIMBER)
    for i in (-20, -17):
        for j, k in ((-25, 17), (-24, 17), (-23, 17), (-22, 17), (-21, 17), (-20, 17), (-19, 17), (-24, 16), (-23, 16), (-22, 16), (-21, 16), (-20, 16), (-22, 15), (-21, 15), (-23, 14), (-22, 14), (-21, 14), (-20, 14)):
            props[(i, j, k)] = SM_BRASS
    joint = (0, 0, 0)
    return {"Walls": (walls, joint), "Roof": (roof, joint), "Forge": (forge, joint), "Props": (props, joint)}


def smithy_ruin():
    walls = building_walls()
    frame(walls)
    for i0 in (-20, 17):
        window(walls, i0, i0 + 2, 0, 8, 10, 18)
    for p in [p for p in walls if walls[p] == SM_WINDOW_GLOW]:
        del walls[p]  # no glass left

    def height(i, j):  # whole stones are missing
        a, b = (i + j) // 4, (i - j) // 9
        if j < -5:
            return 27 if i < 0 else 12
        return 13 + 8 * math.sin(a * .55 + 1.2) + 4 * math.sin(a * 2.1 + b) + (5 if i < -10 else -2)
    for p in [p for p in walls if p[2] > max(3, height(p[0], p[1]))]:
        del walls[p]
    for p in [p for p in walls if p[1] < -13 and p[2] > 20 and p[0] > -17]:
        del walls[p]  # the beam above the front has come down
    for (i, j, k) in [p for p in walls if p[2] == 0]:  # weeds between the flagstones
        if math.sin(i * .4 + 1) + math.sin(j * .5 - i * .2) > .75:
            walls[(i, j, k)] = SM_MOSS if (i * 3 + j) % 4 else SM_MOSS_DARK
    tops = {}
    for (i, j, k) in walls:
        tops[(i, j)] = max(k, tops.get((i, j), 0))
    for (i, j), k in tops.items():  # moss on top, ivy down the sides
        if k > 3 and math.sin(i * .5) + math.sin(j * .45 + 2) > -.3:
            for n in range(1 + (i * 7 + j * 5) % 3):
                if (i, j, k - n) in walls:
                    walls[(i, j, k - n)] = SM_MOSS_LIGHT if (i + j + n) % 4 == 0 else SM_MOSS
    for n in range(26):  # ivy
        i = -20 + n if n < 14 else 4 + (n - 14)
        k = round(tops.get((i, 13), 0))
        if k > 5:
            hang(walls, i, 12, k, 3 + (n * 5) % (k - 2), SM_MOSS if n % 3 else SM_MOSS_DARK)
    for j in range(-3, 12):
        k = tops.get((-20, j), 0)
        if k > 6 and j % 3:
            hang(walls, -21, j, k, 4 + (j * 5) % (k - 4), SM_MOSS if j % 2 else SM_MOSS_LIGHT)
    forge = furnace(True)
    for p in [p for p in forge if p[2] > 17 + 2.5 * math.sin(p[0] * .9) + 2 * math.sin(p[1] * .8)]:
        del forge[p]
    for p in list(forge):
        if forge[p] in (SM_BRICK_LIGHT, SM_BRICK) and math.sin(p[0] * .7 + p[2] * .5) + math.sin(p[1] * .6 - p[2] * .3) > 1.15:
            forge[p] = SM_MOSS
    roof = {}  # one piece of roof still leans on the left wall, the rest has come down
    for j in range(2, 18):
        for i in range(-22, 2):
            edge = 1 - 5 * math.sin(j * .7) - 4
            if i < edge - (18 - j) * .3 - 4 and (i * 5 + j * 3) % 23:
                k = round(26 - (i + 22) * .62 + (17 - j) * .3)
                roof[(i, j, k)] = SM_MOSS if math.sin(i * .5 + j * .4) > .6 else slates(i, j, k)
                roof[(i, j, k - 1)] = SM_TIMBER_DARK
    tube(roof, [(-19, 4, 22, 1.4), (4, -2, 4, 1.4), (9, -4, 1.6, 1.3)], timber)
    tube(roof, [(17, 9, 10, 1.3), (6, 6, 5, 1.3), (-2, 3, 2, 1.2)], timber)
    tube(roof, [(-18, -15, 24, 1.4), (-4, -14, 12, 1.4), (8, -13, 2, 1.4)], timber)  # the front beam
    props = {}
    for n in range(46):  # fallen slates and stones
        i = round(17 * math.sin(n * 2.4) * (.35 + n % 5 * .15))
        j = round(1 + 12 * math.cos(n * 2.4) * (.3 + n % 4 * .2))
        if n % 3:
            box(props, i, i + 3, j, j + 2, 1, 1, SM_SLATE if n % 2 else SM_SLATE_DARK)
        else:
            box(props, i, i + 2 + n % 2, j, j + 2, 1, 2 + n % 2, SM_STONE if n % 2 else SM_STONE_LIGHT)
    # the anvil lies on its side, rusty
    rust = lambda i, j, k: SM_RUST_LIGHT if (i * 3 + j * 5 + k * 7) % 5 == 0 else (SM_RUST if (i + k) % 3 else SM_IRON_DARK)
    box(props, -3, 4, -10, -9, 1, 4, rust)
    box(props, -5, -4, -10, -9, 2, 3, rust)
    box(props, -1, 2, -8, -7, 2, 3, rust)
    box(props, -2, 3, -6, -6, 1, 4, rust)
    barrel(props, -9, -10, 2.4, 3, False)  # the stump
    for n in range(12):  # a broken barrel
        a = n * math.tau / 12
        box(props, round(12 + math.cos(a) * 3.4), round(12 + math.cos(a) * 3.4), round(-8 + math.sin(a) * 3.4), round(-8 + math.sin(a) * 3.4), 1, 3 + (n * 5) % 5, SM_TIMBER if n % 2 else SM_TIMBER_DARK)
    box(props, 9, 14, -11, -10, 1, 1, SM_RUST)
    for n in range(40):  # tall grass and ferns
        i = round(-18 + (n * 37) % 36)
        j = round(-15 + (n * 23) % 26)
        for m in range(3):
            hang(props, i + m % 2, j + m // 2, 2 + (n + m * 2) % 4, 2 + (n + m * 2) % 4, (SM_MOSS, SM_MOSS_LIGHT, SM_MOSS_DARK)[(n + m) % 3])
    for p in [p for p in props if p[2] < 1]:
        del props[p]
    # the sign hangs from one chain
    for n in range(9):
        box(props, -19, -18, -24 + n // 3, -19 + n // 3, 10 + n, 10 + n, SM_TIMBER_DARK if n % 4 == 0 else SM_TIMBER)
    box(props, -19, -19, -25, -17, 22, 22, SM_RUST)
    box(props, -19, -19, -18, -18, 19, 21, SM_RUST)
    joint = (0, 0, 0)
    return {"Walls": (walls, joint), "Roof": (roof, joint), "Forge": (forge, joint), "Props": (props, joint)}


def anvil():
    iron = lambda i, j, k: SM_IRON_LIGHT if k == 12 else (SM_IRON_DARK if k in (6, 9) else SM_IRON)
    vox = {}
    for k in range(0, 6):  # the stump
        for i in range(-6, 6):
            for j in range(-5, 5):
                d = math.hypot((i + .5) / 5.6, (j + .5) / 4.8)
                if d <= 1:
                    vox[(i, j, k)] = SM_IRON_DARK if k == 4 and d > .75 else (SM_TIMBER_LIGHT if k == 5 and d < .7 else (SM_TIMBER_DARK if (i + j) % 3 == 0 else SM_TIMBER))
    box(vox, -5, 4, -3, 2, 6, 6, iron)
    box(vox, -3, 2, -2, 1, 7, 8, iron)
    box(vox, -5, 4, -3, 2, 9, 9, iron)
    box(vox, -7, 6, -3, 2, 10, 12, iron)
    for n in range(5):  # the horn
        w = 2 - n // 2
        box(vox, 7 + n, 7 + n, -w - 1 if n < 4 else -1, w if n < 4 else 0, 10 + n // 2, 12, iron)
    box(vox, -9, -8, -2, 1, 11, 12, iron)
    return {"Body": (vox, (0, 0, 0))}


def ghost_smith():
    spirit = lambda i, j, k: SM_SPIRIT_LIGHT if math.sin(i * .5 + k * .35) + math.sin(j * .6 - k * .4) > 1 else (SM_SPIRIT_DARK if math.sin(i * .4 - k * .5 + 2) + math.sin(j * .5) > 1.1 else SM_SPIRIT)
    skin = lambda i, j, k: SM_SPIRIT_LIGHT if (i * 3 + j * 5 + k) % 7 else SM_SPIRIT
    shirt = lambda i, j, k: SM_SPIRIT_DEEP if (i + k * 2) % 9 == 0 else SM_SPIRIT_DARK
    apron = lambda i, j, k: SM_LEATHER_DARK if (i * 5 + k * 3) % 17 == 0 else SM_LEATHER
    torso = {}
    loft(torso, [(0, 3, 4, 1, 1), (4, 2, 3, 2.6, 2.4), (9, -1, 1.5, 5, 4), (15, 0, 0, 7.4, 5.4), (20, 0, 0, 8, 6)], spirit)  # his wisp of a tail
    loft(torso, [(19, 0, 0, 8, 6), (27, 0, 0, 9.4, 6.4), (32, 0, .5, 9.8, 5.8), (35, 0, .5, 6, 4.4)], shirt, 2.6)
    front = kit.front_of(torso)
    for (i, k), j in front.items():  # leather apron
        w = 5 if k > 26 else 6.6
        if 10 < k < 33 and abs(i + .5) < w and not (k < 14 and (i * 3 + 20) % 5 < 14 - k):
            torso[(i, j - 1, k)] = SM_BRASS if k == 32 and abs(i + .5) > w - 1 else apron(i, j, k)
    for p in [p for p in torso if p[2] in (20, 21) and p[1] > -8]:
        torso[p] = SM_LEATHER_DARK  # belt
    box(torso, -2, 1, -9, -7, 19, 22, SM_BRASS)
    for s in (-1, 1):  # straps
        for n in range(6):
            i = round(4.5 * s)
            box(torso, i - 1, i, -6 + n, -6 + n, 33 + min(n, 2), 34 + min(n, 2), SM_LEATHER_DARK)
    for n, (i, j, k) in enumerate(((4.5, 1, 12), (-5, 1, 11), (3, 4, 7), (-2.5, 3, 7))):  # loose wisps
        tube(torso, [(i, j, k, 1.3), (i + (1 if i > 0 else -1), j + 1, k - 4, .7)], spirit)
    head = {}
    ellipsoid(head, (0, -.5, 40), (5.4, 5.2, 5.6), skin)
    for s in (-1, 1):  # ears, deep eye sockets
        ellipsoid(head, (5.4 * s, 0, 40), (1.2, 1.4, 1.8), skin)
        i0 = 1 if s > 0 else -4
        box(head, i0, i0 + 2, -6, -4, 40, 42, SM_SPIRIT_DEEP)
        tube(head, [(1 * s, -6, 43, 1), (4.4 * s, -5, 44, 1)], lambda i, j, k: SM_BEARD)  # thick brows
    ellipsoid(head, (0, -6.4, 39), (1.6, 1.8, 1.6), lambda i, j, k: SM_SPIRIT)  # a big nose
    for n, i in enumerate(range(-5, 6)):  # his beard, in strands
        length = 12 - abs(i) * 1.3 + n % 2 * 1.5
        tube(head, [(i, -4 + abs(i) * .35, 37.5, 1.5), (i * .8, -7 + abs(i) * .3, 37 - length * .5, 1.5), (i * .55, -7.6 + abs(i) * .2, 37 - length, .8)],
             (lambda i, j, k: SM_BEARD) if n % 3 else (lambda i, j, k: SM_BEARD_DARK))
    tube(head, [(-3.6, -6.4, 37, 1.1), (0, -7.2, 37.6, 1.1), (3.6, -6.4, 37, 1.1)], lambda i, j, k: SM_BEARD)  # moustache
    box(head, -2, 1, -9, -8, 28, 29, SM_BRASS)  # ring in his beard
    for (i, j, k) in list(head):  # a cloth around his bald head
        if k > 42 and head[(i, j, k)] != SM_BEARD:
            head[(i, j, k)] = SM_CLOTH_DARK if k == 43 or (i + j) % 5 == 0 and k % 2 else SM_CLOTH
    tube(head, [(4, 4, 44, 1.2), (6, 7, 42, 1), (6, 9, 39, .8)], lambda i, j, k: SM_CLOTH)
    eyes = {}
    for i0 in (2, -3):
        box(eyes, i0 - (0 if i0 > 0 else 1), i0 + (1 if i0 > 0 else 0), -7, -6, 40, 41, SM_SPIRIT_GLOW)
    carve(head, eyes)
    # his right arm in the pose of a blow: the hammer rests on the anvil (2.4 studs in front of him)
    right = {}
    tube(right, [(-10, 0, 32, 3.6), (-12, -4, 26, 3)], shirt)
    tube(right, [(-12, -4, 26, 2.8), (-11, -8, 23.5, 2.6), (-8, -11, 24, 2.3)], skin)
    tube(right, [(-11, -7.6, 23.8, 3), (-10.4, -8.6, 23.6, 3)], lambda i, j, k: SM_LEATHER_DARK)  # wrist band
    ellipsoid(right, (-7, -12, 24), (2.4, 2.4, 2.4), skin)
    tube(right, [(-10, -9.5, 24.5, .9), (0, -17.5, 24.5, .9)], lambda i, j, k: SM_TIMBER_LIGHT)
    for k in range(20, 29):  # a heavy head: wide faces, a narrow middle
        n = 0 if 22 < k < 26 else 1
        box(right, -2 - n, 1 + n, -19 - n, -16 + n, k, k, SM_BRASS if k in (22, 26) else (SM_IRON_LIGHT if k in (20, 28) else SM_IRON))
    box(right, 2, 3, -19, -17, 24, 25, SM_TIMBER_LIGHT)
    left = {}
    tube(left, [(10, 0, 32, 3.6), (13, -3, 26, 3)], shirt)
    tube(left, [(13, -3, 26, 2.8), (12, -8, 22.5, 2.5), (9, -10, 21, 2.2)], skin)
    ellipsoid(left, (8.4, -11, 21), (2.4, 2.4, 2.4), skin)
    for d in (-.9, .9):
        tube(left, [(11, -8, 21 + d, 1), (6, -14, 21 + d * .4, 1), (3, -19, 21 + d * 2, 1)], lambda i, j, k: SM_IRON_LIGHT)
    carve(torso, right, left)
    carve(torso, head)
    return {"Torso": (torso, (0, 0, 20)), "Head": (head, (0, 0, 35)), "Eyes": (eyes, (0, 0, 35)),
            "LeftArm": (left, (10, 0, 32)), "RightArm": (right, (-10, 0, 32))}


ROLES = [("SmithyRuin", smithy_ruin, BUILDING), ("Smithy", smithy, BUILDING), ("Anvil", anvil, FINE), ("GhostSmith", ghost_smith, SMITH)]
