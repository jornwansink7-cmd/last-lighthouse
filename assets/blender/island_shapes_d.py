# The lobby island, block 4: the lighthouse (a ruin until the last upgrade, then white with red bands
# and a gold roof; it stays closed), the lamp on top of the ruin (upgrade 7; inside the restored tower
# later) and the trophy hall (you can walk in; the statues and the ranking: TrophyHallController).
# Front is -Y, Roblox x = -i. A model stands on its lowest voxel. Only colours of IslandB (plus glowing
# ones), so no new texture is needed. Blocks you walk against: tools/generate_lobby.py.
import math

import voxel_kit as kit
from island_shapes_a import old_wood, rope, tube, wave, weeds
from island_shapes_b import hanging_lantern, make_old, parts, ring, stone
from island_shapes_c import moved, polar, rubble
from smithy_shapes import flagstones, floor_planks, slates, timber
from voxel_kit import box, ellipsoid, hang

globals().update(kit.COLORS)

TOWER = 0.65
LAMP = 0.52  # grows with the tower, so it still fits on the rim
SMALL = 0.4
TOP = 71  # last layer of the tower wall (y 46.8)
RIM = 60  # top of the ruin (y 39.65): the lamp of upgrade 7 stands on it


def radius(k):
    return 12 - k * .022


def disc(vox, k0, k1, outer, fn, inner=None):
    """Round layers around the middle; `outer` and `inner` are numbers or functions of k."""
    for k in range(k0, k1 + 1):
        r = outer(k) if callable(outer) else outer
        hole = (inner(k) if callable(inner) else inner) if inner is not None else -1
        n = math.ceil(r) + 1
        for i in range(-n, n):
            for j in range(-n, n):
                d = math.hypot(i + .5, j + .5)
                if hole < d <= r:
                    vox[(i, j, k)] = fn(i, j, k)


def tower_paint(i, j, k):
    if 24 <= k <= 30 or 48 <= k <= 54:
        return IL_RED_DARK if k in (24, 30, 48, 54) else IL_RED
    if k in (38, 39):
        return SM_BRASS
    return IB_SAIL if k % 6 == 0 else IL_WHITE


def base(vox, ruined):
    st = stone()
    disc(vox, 0, 3, 16, lambda i, j, k: SM_STONE_DARK if k == 3 and math.hypot(i + .5, j + .5) > 15 else (flagstones(i, j, k) if k == 3 else st(i, j, k)))
    box(vox, -5, 4, -19, -17, 0, 1, SM_STONE)  # steps to the door
    box(vox, -5, 4, -17, -16, 2, 2, SM_STONE_LIGHT)
    if ruined:
        make_old(vox, 1.4)


def door(vox, old):
    """Closed: the keeper's things are inside."""
    for i in range(-4, 4):
        for k in range(4, 19):
            top = 15 + math.sqrt(max(0, 16 - (i + .5) ** 2)) * .8
            if k > top + 1:
                continue
            j = min(j for j in range(-13, 0) if (i, j, k) in vox or j == -1)
            if k > top:
                vox[(i, j - 1, k)] = SM_STONE_LIGHT
                continue
            if old:
                c = SM_RUST if k in (7, 13) else old_wood(i, j, k)
            else:
                c = SM_IRON if k in (7, 13) else (SM_TIMBER_DARK if i in (-4, -1, 3) else SM_TIMBER)
            vox[(i, j, k)] = c
            if i in (-5, 4) or abs(i + .5) >= 3.5:
                vox[(i, j - 1, k)] = SM_STONE_LIGHT
    if not old:
        vox[(1, -13, 10)] = SM_BRASS


def windows(vox, ks, glow):
    for k0 in ks:
        for angle in (90, 0, 180, 270):
            x, y = polar(angle, radius(k0) - .5)
            i, j = math.floor(x), math.floor(y)
            for k in range(k0, k0 + 5):
                vox[(i, j, k)] = glow
                vox[(i - (1 if angle in (90, 270) else 0), j - (1 if angle in (0, 180) else 0), k)] = glow


def lighthouse():
    base_vox, tower, gallery, glass, lamp, roof = {}, {}, {}, {}, {}, {}
    base(base_vox, False)
    disc(tower, 4, TOP, radius, tower_paint)
    door(tower, False)
    windows(tower, (33, 58), SM_WINDOW_GLOW)
    disc(gallery, 72, 73, 16, lambda i, j, k: SM_BRASS if k == 73 and math.hypot(i + .5, j + .5) > 15 else SM_IRON_DARK)
    for n in range(28):  # railing
        x, y = polar(n * 360 / 28, 15.3)
        box(gallery, math.floor(x), math.floor(x), math.floor(y), math.floor(y), 74, 77, SM_IRON_DARK)
    for n in range(72):
        x, y = polar(n * 5, 15.3)
        gallery[(math.floor(x), math.floor(y), 78)] = SM_BRASS
    disc(lamp, 74, 75, 7, lambda i, j, k: SM_IRON)
    disc(glass, 76, 86, 6, lambda i, j, k: IB_GLASS, 5)
    for n in range(8):  # frame of the lamp room
        x, y = polar(n * 45 + 22.5, 6)
        box(lamp, math.floor(x), math.floor(x), math.floor(y), math.floor(y), 76, 86, SM_IRON_DARK)
    for p in [p for p in glass if p[:2] in {q[:2] for q in lamp if q[2] == 80}]:
        del glass[p]
    ellipsoid(lamp, (0, 0, 81), (3.2, 3.2, 3.6), lambda i, j, k: IL_LANTERN_GLOW)
    disc(lamp, 76, 77, 3, lambda i, j, k: SM_BRASS)
    disc(roof, 87, 87, 7.5, lambda i, j, k: SM_IRON_DARK)
    for k in range(88, 96):
        disc(roof, k, k, 7 * math.cos((k - 88) / 8 * math.pi / 2) + .4, lambda i, j, k: SM_BRASS if (i + j + k) % 5 else IB_ORANGE)
    box(roof, -1, 0, -1, 0, 96, 101, SM_BRASS)
    ellipsoid(roof, (0, 0, 103), (1.6, 1.6, 1.6), lambda i, j, k: SM_BRASS)
    box(roof, -4, 3, 0, 0, 99, 99, SM_IRON_DARK)  # weather vane
    box(roof, 2, 4, 0, 0, 100, 100, IL_RED)
    return parts(Base=base_vox, Tower=tower, Gallery=gallery, Glass=glass, Lamp=lamp, Roof=roof)


def ruin_top(i, j):
    a = math.atan2(j + .5, i + .5)
    drop = max(0, math.cos(a - 2.3)) ** 3 * 24  # a breach on one side
    return RIM - round(drop + (wave(i, j, 0) + 3) * .7 if drop > 1 else 0)


def lighthouse_ruin():
    base_vox, tower, gear = {}, {}, {}
    base(base_vox, True)
    disc(tower, 4, RIM, radius, tower_paint, lambda k: radius(k) - 3)
    for p in [p for p in tower if p[2] > ruin_top(p[0], p[1])]:
        del tower[p]
    door(tower, True)
    windows(tower, (33,), SM_COAL)
    for p, c in list(tower.items()):  # faded paint, cracks, moss
        if c in (IL_WHITE, IB_SAIL):
            tower[p] = IB_SAIL_DARK if wave(*p) > .6 else (IL_DRY if wave(*p, .6) < -1.6 else IB_SAIL)
        elif c in (IL_RED, IL_RED_DARK):
            tower[p] = IL_RED_DARK if wave(*p) > -.5 else IB_SAIL_DARK
        elif c == SM_BRASS:
            tower[p] = SM_RUST
        if wave(*p, 1.3) > 1.9 or (p[2] < 12 and wave(*p) > 1.2):
            tower[p] = SM_MOSS if p[2] % 3 else SM_MOSS_DARK
    for n in range(9):  # ivy
        x, y = polar(n * 40 + 15, radius(20) + .5)
        top = min(RIM - 4, 14 + (n * 17) % 34)
        hang(gear, math.floor(x), math.floor(y), top, top - 6 - n % 5, SM_MOSS if n % 2 else SM_MOSS_DARK)
    disc(gear, 4, 5, lambda k: radius(k) - 3, lambda i, j, k: SM_STONE_DARK if wave(i, j, k) > 0 else SM_ASH)
    for n in range(5):  # pieces of the gallery and the old railing on the ground
        x, y = polar(130 + n * 22, 19 + n % 2 * 3)
        box(gear, round(x) - 2, round(x) + 1, round(y) - 1, round(y), 0, 1 + n % 2, SM_RUST if n % 2 else SM_STONE_DARK)
    tube(gear, [(-14, 16, 1, .6), (-6, 21, 4, .6)], lambda i, j, k: SM_RUST)
    tube(gear, [(17, 6, 1, .6), (21, -3, 1, .6)], lambda i, j, k: SM_RUST_LIGHT)
    rubble(gear, 14, 19, 18, 0, (SM_STONE, SM_STONE_DARK, IB_SAIL_DARK, SM_MOSS))
    weeds(gear, 26, 18, 18, 0)
    for p in [p for p in gear if math.hypot(p[0] + .5, p[1] + .5) < radius(p[2]) + .5 and p[2] > 1 and p[2] > 5]:
        del gear[p]
    return parts(Base=base_vox, Tower=tower, Gear=gear)


# --- The lamp of upgrade 7, on the rim of the ruin (voxel 0.52) ----------------------------------------
def lamp_old():
    gear = {}
    for a, b in ((-9, 9), (-8, 10)):  # boards across the top
        tube(gear, [(-11, a, 0, .6), (10, b, 0, .6)], old_wood)
    box(gear, -3, 2, 6, 11, 1, 1, SM_RUST)
    box(gear, -3, 2, 6, 11, 2, 7, lambda i, j, k: SM_RUST if i in (-3, 2) or j in (6, 11) else SM_COAL_LIGHT)
    box(gear, -1, 0, 5, 5, 3, 5, SM_EMBER_GLOW)  # still glows a little
    for p in [p for p in gear if p[2] > 2 and p[0] > 0 and p[1] < 8 and p[2] < 7 and (p[0], p[1]) != (0, 5)]:
        del gear[p]
    box(gear, -3, 2, 6, 11, 8, 8, SM_RUST_LIGHT)
    box(gear, -1, 0, 8, 9, 9, 10, SM_RUST)
    tube(gear, [(4, -4, 1, .6), (8, 1, 1, .6)], lambda i, j, k: SM_RUST)
    box(gear, -8, -6, -6, -4, 1, 2, SM_COAL)
    return parts(Gear=gear)


def lamp_new():
    deck, lamp, glass = {}, {}, {}
    disc(deck, 0, 0, 13, lambda i, j, k: SM_TIMBER_DARK if (i * 2) % 7 == 0 else floor_planks(i, j, k))
    disc(deck, 1, 1, 13, lambda i, j, k: SM_BRASS, 12)
    for n in range(16):
        x, y = polar(n * 22.5, 12.4)
        box(deck, math.floor(x), math.floor(x), math.floor(y), math.floor(y), 2, 4, SM_IRON_DARK)
    disc(deck, 5, 5, 13, lambda i, j, k: SM_BRASS, 12)
    disc(lamp, 1, 2, 6, lambda i, j, k: SM_IRON)
    disc(lamp, 3, 3, 6.5, lambda i, j, k: SM_BRASS)
    disc(glass, 4, 11, 5.5, lambda i, j, k: IB_GLASS, 4.5)
    for n in range(6):
        x, y = polar(n * 60, 5)
        box(lamp, math.floor(x), math.floor(x), math.floor(y), math.floor(y), 4, 11, SM_BRASS)
    for p in [p for p in glass if (p[0], p[1], 4) in lamp]:
        del glass[p]
    ellipsoid(lamp, (0, 0, 8), (2.8, 2.8, 3.4), lambda i, j, k: IL_LANTERN_GLOW)
    for k in range(12, 16):
        disc(lamp, k, k, 6.6 - (k - 12) * 1.7, lambda i, j, k: IL_RED if k < 14 else IL_RED_DARK)
    box(lamp, -1, 0, -1, 0, 16, 16, SM_BRASS)
    return parts(Deck=deck, Lamp=lamp, Glass=glass)


# --- Trophy hall: 20.4 wide, 22.4 deep, inside 18 x 20; the statues stand on plinths --------------------
H_I, H_J = (-25, 25), (-28, 27)
SIDE_PLINTHS = (-16, -8, 0, 8, 16)  # j of the middle of the plinths on both side walls
BACK_PLINTHS = (-12, 0, 12)  # i of the middle of the plinths at the back


def hall_roof(i):
    return 30 + round((26 - abs(i)) * .55)


def hall_shell():
    floor, walls = {}, {}
    box(floor, *H_I, *H_J, 0, 0, flagstones)
    for i in range(-22, 23):
        for j in range(-25, 25):
            floor[(i, j, 0)] = SM_STONE_LIGHT if (i // 3 + j // 3) % 2 else IB_SAIL
    st = stone()
    for i in range(H_I[0], H_I[1] + 1):
        for j in range(H_J[0], H_J[1] + 1):
            if -22 <= i <= 22 and -25 <= j <= 24:
                continue
            top = hall_roof(i) - 1 if j in H_J else 29
            for k in range(1, top + 1):
                if j < -25 and (abs(i) <= 4 and k <= 13 or math.hypot(i, k - 13) < 4.6):
                    continue  # arched door
                c = st(i, j, k)
                if k in (28, 29):
                    c = SM_STONE_DARK
                elif k > 29:
                    c = SM_PLASTER if j == H_J[0] else st(i, j, k)
                walls[(i, j, k)] = c
    for i in (-25, -16, -8, 8, 16, 25):  # pilasters on the front
        box(walls, i - 1 if i > 0 else i, i if i > 0 else i + 1, -29, -29, 1, 27, lambda i, j, k: SM_STONE_DARK if k in (1, 2, 26, 27) else SM_STONE_LIGHT)
    for i in range(-26, 27):  # white edge of the gable
        walls[(i, -29, hall_roof(i))] = IL_WHITE
    for p in [p for p in walls if p[1] == -26 and 4.6 <= math.hypot(p[0], max(p[2] - 13, 0)) < 5.8]:
        walls[p] = SM_STONE_LIGHT
        walls[(p[0], -29, p[2])] = SM_STONE_LIGHT
    return floor, walls


def plinth_spots():
    """Middle and top (in voxels) of the 13 plinths: TrophyHallController puts a statue on each."""
    spots = [(-19.5 if s < 0 else 19.5, j) for s in (-1, 1) for j in SIDE_PLINTHS]
    return spots + [(i, 21.5) for i in BACK_PLINTHS]


def plinths(vox, broken):
    for n, (ci, cj) in enumerate(plinth_spots()):
        i0, j0 = math.floor(ci - 2.5), math.floor(cj - 2.5)
        if broken and n % 3 == 1:
            box(vox, i0 + 1, i0 + 3, j0, j0 + 4, 1, 1, SM_STONE_DARK)  # fell over
            tube(vox, [(ci + (3 if ci < 0 else -3), cj - 2, 1, 1), (ci + (3 if ci < 0 else -3), cj + 3, 1, 1)], lambda i, j, k: SM_STONE)
            continue
        box(vox, i0, i0 + 5, j0, j0 + 5, 1, 1, SM_STONE_DARK)
        box(vox, i0 + 1, i0 + 4, j0 + 1, j0 + 4, 2, 3, SM_STONE_LIGHT if not broken else SM_STONE)
        box(vox, i0, i0 + 5, j0, j0 + 5, 4, 4, SM_BRASS if not broken else SM_RUST)


def trophy_hall():
    floor, walls = hall_shell()
    roof, plinth, gear = {}, {}, {}
    for i in range(-27, 28):  # slate roof with a gold ridge
        box(roof, i, i, -30, 29, hall_roof(i), hall_roof(i), lambda i, j, k: slates(j, i, k))
    box(roof, -1, 0, -30, 29, hall_roof(0) + 1, hall_roof(0) + 1, SM_BRASS)
    box(roof, -22, 22, -25, 24, 26, 27, lambda i, j, k: SM_TIMBER_DARK if i % 6 == 0 or k == 27 else SM_TIMBER)
    for j in range(-24, 24, 8):  # beams
        box(roof, -22, 22, j, j + 1, 24, 25, timber)
    plinths(plinth, False)
    for j in range(-25, 19):  # red carpet to the back
        for i in range(-4, 4):
            floor[(i, j, 0)] = SM_BRASS if i in (-4, 3) else IL_RED
    for s in (-1, 1):  # banners between the statues
        wall = -22 if s < 0 else 22
        for n, j in enumerate((-12, -4, 4, 12)):
            for jj in (j - 1, j, j + 1):
                box(gear, wall, wall, jj, jj, 15 - (jj == j), 24, lambda i, j, k: SM_BRASS if k == 24 else (IB_NAVY if n % 2 else IL_RED))
            gear[(wall, j, 18)] = SM_BRASS
    for i0, i1 in ((-25, -23), (23, 25)):  # high windows at both ends of the side walls
        for j in (-21, 20):
            box(walls, i0, i1, j - 1, j + 1, 14, 22, SM_WINDOW_GLOW)
    box(gear, -11, 10, 24, 24, 14, 25, lambda i, j, k: SM_BRASS if i in (-11, 10) or k in (14, 25) else SM_TIMBER_DARK)  # the ranking
    for i in (-12, 12):  # lanterns beside the carpet, so nothing hangs in front of the ranking
        for j in (-16, 6):
            hanging_lantern(gear, i, j, 25)
    # front: a gold cup in the gable, lanterns at the door
    for k in range(32, 40):
        w = (3 if k > 35 else (1 if k > 33 else 2))
        box(gear, -w, w, -30, -30, k, k, SM_BRASS)
    box(gear, -3, 3, -30, -30, 31, 31, SM_BRASS)
    for i in (-4, 4):
        gear[(i * 1, -30, 37)] = SM_BRASS
    for i in (-6, 6):
        box(gear, i, i, -30, -27, 15, 15, SM_IRON_DARK)
        hanging_lantern(gear, i, -30, 14)
    box(gear, -4, 4, -31, -29, 0, 0, IL_RED)  # doormat
    return parts(Floor=floor, Walls=walls, Roof=roof, Plinths=plinth, Gear=gear)


def trophy_hall_ruin():
    floor, walls = hall_shell()
    for p in list(walls):
        i, j, k = p
        top = 16 + 6 * math.sin(i * .3 + 1) + 4 * math.sin(j * .4 + i * .2)
        if j > 15 and i < -10:
            top += 10
        if i > 12 and j < 0:
            top -= 9
        if k > max(2, top):
            del walls[p]
    make_old(walls, 1.0)
    for p, c in list(floor.items()):
        if wave(*p) > 1.3:
            floor[p] = SM_MOSS
    gear, plinth = {}, {}
    plinths(plinth, True)
    make_old(plinth, 1.4)
    for j in range(-25, 19):  # rotten carpet
        for i in range(-4, 4):
            if wave(i, j, 0, .8) > -1:
                floor[(i, j, 0)] = IL_RED_DARK if wave(i, j, 2) > -.5 else IL_OLD_DARK
    tube(gear, [(-20, 10, 22, 1.1), (6, -6, 1, 1.1)], old_wood)  # beams of the roof
    tube(gear, [(15, 18, 18, 1.1), (-4, 8, 1, 1.1)], old_wood)
    tube(gear, [(-18, -18, 1, 1.1), (14, -22, 1, 1.1)], old_wood)
    for n in range(14):  # slates on the floor
        i, j = round(18 * math.sin(n * 2.1)), round(20 * math.cos(n * 1.3))
        box(gear, i, i + 2, j, j + 1, 1, 1, slates(j, i, 0))
    for i in (-16, 16):  # a fallen pilaster in front
        tube(gear, [(i, -31, 1, 1.2), (i + (8 if i < 0 else -8), -38, 1, 1.2)], lambda i, j, k: SM_STONE_LIGHT if wave(i, j, k) < 1 else SM_MOSS)
    box(gear, -11, 10, 24, 24, 13, 20, lambda i, j, k: old_wood(i, j, k) if (i + k) % 5 else SM_COAL)
    tops = {}
    for (i, j, k) in walls:
        tops[(i, j)] = max(k, tops.get((i, j), 0))
    for n, i in enumerate(range(-24, 25, 3)):  # ivy on the front
        k = tops.get((i, -28), 0)
        if k > 6 and abs(i) > 5:
            hang(gear, i, -30, k, 3 + (n * 5) % (k - 3), SM_MOSS if n % 3 else SM_MOSS_DARK)
    rubble(gear, 20, 20, 22)
    weeds(gear, 34, 21, 23)
    front = {}
    weeds(front, 12, 18, 3, 0)
    gear.update(moved(front, 0, -33))
    return parts(Floor=floor, Walls=walls, Plinths=plinth, Gear=gear)


ROLES = [
    ("LighthouseRuin", lighthouse_ruin, TOWER), ("Lighthouse", lighthouse, TOWER),
    ("LampOld", lamp_old, LAMP), ("LampNew", lamp_new, LAMP),
    ("TrophyHallRuin", trophy_hall_ruin, SMALL), ("TrophyHall", trophy_hall, SMALL),
]
