# Defense maps, group C (Spook, Jungle): per location a lighthouse, a bridge over the moat and a few
# props, laid over the blocks of tools/generate_defense_maps.py (see defense_shapes_a for the sizes
# the lighthouse and bridge must have). Own palette voxel_kit.STORY_COLORS["DefenseC"].
import math

import voxel_kit as kit
from defense_shapes_a import FINE, TOWER, angle_of, disc, lighthouse_frame, parts, plank_deck, polar, wave_bell
from island_shapes_a import wave
from voxel_kit import box, ellipsoid

globals().update(kit.COLORS)

BIG = 2.0


def grounded(vox):
    lowest = min(k for (_, _, k) in vox)
    return {(i, j, k - lowest): c for (i, j, k), c in vox.items()}


# --- Spook -----------------------------------------------------------------------------------------
def grave_stone(i, j, k):
    w = wave(i, j, k)
    return DC_STONE_LIGHT if w > 1.3 else (DC_MOSS if w < -1.6 else (DC_STONE_DARK if w < -.8 else DC_STONE))


def ghost_wall(i, j, k):
    a = angle_of(i, j)
    if 13 <= k <= 18 or 35 <= k <= 40:
        return DC_STONE_DARK if (int(a) // 15 + k) % 2 else DC_PURPLE_DARK
    row = k // 3
    if k % 3 == 0 or int(a + (row % 2) * 10) % 20 < 2:
        return DC_MORTAR
    crack = math.sin(a / 11 + k / 6) + math.sin(a / 19 - k / 4 + 2)
    if crack > 1.9:
        return DC_SPIRIT_GLOW
    return grave_stone(i, j, k)


def ghost_tower():
    tower, gallery, frame, roof = lighthouse_frame(
        ghost_wall, lambda i, j, k: DC_STONE_DARK, lambda i, j, k: DC_IRON, lambda i, j, k: DC_IRON,
        lambda i, j, k: DC_PURPLE_DARK if (i + j + k) % 3 else DC_IRON,
        lambda i, k: DC_DEAD_WOOD if k % 4 else DC_IRON, DC_SPIRIT_GLOW)
    for p in list(tower):  # moss and ivy at the foot
        if p[2] < 10 and wave(*p, 1.3) > 1.1:
            tower[p] = DC_MOSS
    for n in range(10):  # cobwebs of iron under the gallery
        x, y = polar(n * 36, 12.4)
        for k in range(56, 60):
            if (n + k) % 2:
                gallery[(math.floor(x), math.floor(y), k)] = DC_IRON
    return parts(Tower=tower, Gallery=gallery, Frame=frame, Roof=roof)


def ghost_bridge():
    p = plank_deck(lambda i, j, k: DC_DEAD_WOOD if (j * 7 + i // 5) % 5 else DC_ROT, lambda i, j, k: DC_DEAD_DARK,
                   lambda i, j, k: DC_DEAD_DARK, lambda i, j, k: DC_DEAD_WOOD, None, lambda i, j, k: DC_DEAD_DARK)
    rails = p["Rails"][0]
    for s in (-20, 18):  # ghost lights on the end posts
        for i in (-12, 10):
            rails[(i, s, 10)] = DC_SPIRIT_GLOW
            rails[(i + 1, s, 10)] = DC_SPIRIT_GLOW
    return p


def tombstone(cross):
    vox = {}
    box(vox, -3, 2, -8, 1, 0, 0, DC_DIRT)  # the grave in front
    box(vox, -3, 2, -8, -1, 1, 1, lambda i, j, k: DC_DIRT if (i + j) % 3 else DC_MOSS)
    if cross:
        box(vox, -1, 0, 0, 1, 1, 10, grave_stone)
        box(vox, -4, 3, 0, 1, 7, 8, grave_stone)
    else:
        for k in range(1, 9):
            w = 3 if k < 7 else (2 if k == 7 else 1)
            box(vox, -w, w - 1, 0, 1, k, k, grave_stone)
        for i in range(-2, 2):
            vox[(i, -1, 5)] = DC_STONE_DARK
    return parts(Body=vox)


def crypt():
    body, glow = {}, {}
    box(body, -26, 25, -20, 19, 0, 1, DC_STONE_DARK)
    box(body, -24, 23, -18, 17, 2, 22, lambda i, j, k: DC_MORTAR if k % 4 == 0 else grave_stone(i, j, k))
    for k in range(23, 31):  # the roof
        s = 26 - (k - 23) * 3
        box(body, -max(2, s), max(2, s) - 1, -20, 19, k, k, DC_STONE_DARK if k % 2 else DC_STONE)
    box(body, -6, 5, -19, -19, 2, 17, DC_IRON)
    box(body, -5, 4, -20, -20, 2, 15, DC_DEAD_DARK)
    for (i, k) in ((-3, 19), (-2, 19), (1, 19), (2, 19), (-1, 20), (0, 20), (-1, 18), (0, 18)):
        glow[(i, -20, k)] = DC_SPIRIT_GLOW
    for p in list(body):
        if wave(*p, 1.3) > 1.8:
            body[p] = DC_MOSS
    body.update(glow)
    return parts(Body=body)


def dead_tree():
    vox = {}
    for k in range(28):
        r = 2.2 - k * .05
        disc(vox, k, k, max(.8, r), lambda i, j, kk: DC_DEAD_WOOD if (i + kk) % 4 else DC_DEAD_DARK)
    for n, (a, k0, length) in enumerate(((20, 14, 12), (150, 18, 10), (260, 22, 9), (80, 25, 7), (320, 10, 8))):
        x = y = 0.0
        for s in range(length):
            x += math.cos(math.radians(a)) * .9
            y += math.sin(math.radians(a)) * .9
            vox[(math.floor(x), math.floor(y), k0 + s // 2)] = DC_DEAD_DARK
    return parts(Body=vox)


def pumpkin():
    vox = {}
    ellipsoid(vox, (0, 0, 3), (4.5, 4.5, 3.2), lambda i, j, k: DC_PUMPKIN_DARK if int(angle_of(i, j)) % 45 < 8 else DC_PUMPKIN)
    for (i, k) in ((-3, 4), (-2, 4), (1, 4), (2, 4), (-2, 2), (-1, 1), (0, 1), (1, 2)):
        vox[(i, -5, k)] = DC_CANDLE_GLOW
    box(vox, -1, 0, -1, 0, 6, 7, DC_MOSS)
    return parts(Body=grounded(vox))


# --- Jungle ----------------------------------------------------------------------------------------
def temple_stone(i, j, k):
    w = wave(i, j, k)
    return DC_MOSS_LIGHT if w > 1.5 else (DC_TEMPLE_DARK if w < -1.2 else DC_TEMPLE)


def jungle_wall(i, j, k):
    a = angle_of(i, j)
    if 13 <= k <= 18 or 35 <= k <= 40:
        return DC_JADE if (int(a) // 12 + k) % 2 else DC_TEMPLE_DARK
    if k % 4 == 0 or int(a + (k // 4 % 2) * 11) % 22 < 2:
        return DC_TEMPLE_DARK
    return temple_stone(i, j, k)


def jungle_tower():
    tower, gallery, frame, roof = lighthouse_frame(
        jungle_wall, lambda i, j, k: DC_MOSS if k == 61 else temple_stone(i, j, k),
        lambda i, j, k: DC_TRUNK, lambda i, j, k: DC_TEMPLE_DARK,
        lambda i, j, k: DC_LEAF if (i + j + k) % 3 else DC_LEAF_DARK,
        lambda i, k: DC_TRUNK if k % 4 else DC_TEMPLE_DARK, DC_JEWEL_GLOW)
    for n in range(9):  # vines down the tower
        x, y = polar(n * 40 + 7, 10.4)
        top = 58 - (n * 13) % 20
        for k in range(top - 14 - n % 5 * 3, top):
            tower[(math.floor(x), math.floor(y), k)] = DC_LEAF if k % 3 else DC_LEAF_DARK
    return parts(Tower=tower, Gallery=gallery, Frame=frame, Roof=roof)


def jungle_bridge():
    p = plank_deck(lambda i, j, k: DC_TRUNK if j % 3 else DC_TRUNK_DARK, lambda i, j, k: DC_TRUNK_DARK,
                   lambda i, j, k: DC_ROPE, lambda i, j, k: DC_TRUNK_DARK, None, None)
    rails = p["Rails"][0]
    for (i, j, k) in list(rails):  # leaves growing on the ropes
        if k == 6 and wave(i, j, k) > .8:
            rails[(i, j, k + 1)] = DC_LEAF
    return p


def jungle_tree():
    trunk, crown = {}, {}
    for k in range(30):
        disc(trunk, k, k, 2.4 if k > 2 else 4 - k * .6, lambda i, j, kk: DC_TRUNK if (i + kk // 3) % 3 else DC_TRUNK_DARK)
    for n, (dx, dy, dz, rx, rz) in enumerate(((0, 0, 32, 11, 4), (5, 3, 29, 7, 3), (-5, -2, 30, 7, 3), (1, -4, 35, 7, 3))):
        ellipsoid(crown, (dx, dy, dz), (rx, rx, rz), lambda i, j, k: DC_LEAF_LIGHT if wave(i, j, k) > 1 else (DC_LEAF_DARK if wave(i, j, k) < -1 else DC_LEAF))
    for n in range(6):  # hanging vines
        x, y = polar(n * 60 + 15, 8)
        for k in range(18 + n % 3 * 3, 30):
            crown[(math.floor(x), math.floor(y), k)] = DC_LEAF_DARK
    return parts(Trunk=trunk, Crown=crown)


def totem():
    vox = {}
    box(vox, -4, 3, -4, 3, 0, 1, DC_TEMPLE_DARK)
    box(vox, -3, 2, -3, 2, 2, 17, temple_stone)
    box(vox, -4, 3, -4, 3, 18, 25, lambda i, j, k: DC_MOSS if k == 25 else temple_stone(i, j, k))
    for i in (-3, 1):
        box(vox, i, i + 1, -5, -5, 21, 22, DC_JEWEL_GLOW)
    box(vox, -2, 1, -5, -5, 19, 19, DC_TEMPLE_DARK)
    box(vox, -6, -5, -1, 0, 20, 22, temple_stone)
    box(vox, 4, 5, -1, 0, 20, 22, temple_stone)
    return parts(Body=vox)


def fern():
    vox = {}
    for n in range(8):
        a = math.radians(n * 45 + 10)
        for s in range(9):
            x, y = math.cos(a) * s * .8, math.sin(a) * s * .8
            k = round(s * 1.2 - s * s * .12) + 1
            vox[(math.floor(x), math.floor(y), max(0, k))] = DC_LEAF_LIGHT if s % 3 else DC_LEAF
    box(vox, -1, 0, -1, 0, 0, 1, DC_LEAF_DARK)
    return parts(Body=vox)


def temple_back():
    vox = {}
    for layer in range(6):
        s = 36 - layer * 5
        d = round(s * .7)
        box(vox, -s, s - 1, -d, d - 1, layer * 6, layer * 6 + 5,
            lambda i, j, k: DC_TEMPLE_DARK if k % 6 == 5 else temple_stone(i, j, k))
    for k in range(0, 36):  # stairs at the front
        j0 = round(-26 + k * 20 / 36)
        box(vox, -5, 4, j0, j0 + 1, k, k, DC_TEMPLE)
    box(vox, -6, 5, -6, 5, 36, 43, temple_stone)
    ellipsoid(vox, (0, 0, 47), (3, 3, 3), lambda i, j, k: DC_JEWEL_GLOW)
    return parts(Body=grounded(vox))


def moss_rock():
    vox = {}
    for n in range(3):
        a = n * 2.1
        ellipsoid(vox, (math.cos(a) * 3, math.sin(a) * 2.5, 3), (6 - n, 5 - n, 4 - n * .5), temple_stone)
    for p in list(vox):
        if (p[0], p[1], p[2] + 1) not in vox and wave(*p) > -.5:
            vox[p] = DC_MOSS
    return parts(Body=grounded(vox))


def ghost_bell():
    def deco(frame, bell):
        box(frame, -2, 1, -2, 1, 23, 24, DC_IRON)
        frame[(-1, -2, 23)] = DC_SPIRIT_GLOW
        for k in range(2, 12):
            if wave(0, 0, k) > 0:
                frame[(-1, -2, k)] = DC_MOSS
    return wave_bell(DC_DEAD_WOOD, DC_IRON, DC_STONE_DARK, DC_MOSS, DC_STONE, deco=deco)


def jungle_bell():
    def deco(frame, bell):
        for k in range(2, 22, 4):
            box(frame, -1, 0, -1, 0, k, k, DC_LEAF_DARK)
        for k in range(8, 21):
            frame[(1, 0, k)] = DC_LEAF
    return wave_bell(DC_TRUNK, DC_ROPE, DC_JADE, DC_TEMPLE_DARK, DC_TEMPLE, deco=deco)


ROLES = [
    ("GhostBell", ghost_bell, FINE), ("JungleBell", jungle_bell, FINE),
    ("GhostTower", ghost_tower, TOWER), ("GhostBridge", ghost_bridge, FINE), ("Tombstone", lambda: tombstone(False), FINE),
    ("TombCross", lambda: tombstone(True), FINE), ("Crypt", crypt, FINE), ("DeadTree", dead_tree, FINE), ("Pumpkin", pumpkin, FINE),
    ("JungleTower", jungle_tower, TOWER), ("JungleBridge", jungle_bridge, FINE), ("JungleTree", jungle_tree, TOWER),
    ("Totem", totem, FINE), ("Fern", fern, FINE), ("TempleBack", temple_back, BIG), ("MossRock", moss_rock, FINE),
]
