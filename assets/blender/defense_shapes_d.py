# Defense maps, group D (Wolken, Afgrond): per location a lighthouse, a bridge over the moat and a
# few props, laid over the blocks of tools/generate_defense_maps.py (see defense_shapes_a for the
# sizes the lighthouse and bridge must have). Own palette voxel_kit.STORY_COLORS["DefenseD"].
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


# --- Wolken ----------------------------------------------------------------------------------------
def marble(i, j, k):
    w = wave(i, j, k, .8)
    return DD_MARBLE_VEIN if abs(w - 1.2) < .12 else (DD_MARBLE_SHADE if w < -1.3 else DD_MARBLE)


def cloud_wall(i, j, k):
    a = angle_of(i, j)
    if 13 <= k <= 18 or 35 <= k <= 40:
        return DD_GOLD if k in (13, 18, 35, 40) else DD_SKY_BLUE
    if int(a) % 24 < 3:  # fluted like a column
        return DD_MARBLE_SHADE
    return marble(i, j, k)


def cloud_tower():
    tower, gallery, frame, roof = lighthouse_frame(
        cloud_wall, lambda i, j, k: DD_GOLD if k == 61 else marble(i, j, k),
        lambda i, j, k: DD_GOLD, lambda i, j, k: DD_MARBLE_SHADE,
        lambda i, j, k: DD_SKY_BLUE if k < 74 else DD_GOLD,
        lambda i, k: DD_SKY_DARK if k % 4 else DD_GOLD, None)
    for side in (1, -1):  # golden wings beside the door
        for n in range(10):
            for k in range(14 + n // 2, 26 - n // 3):
                tower[(side * (10 + n) - (1 if side < 0 else 0), -4 + n // 3, k)] = DD_GOLD if n % 3 else DD_MARBLE
    return parts(Tower=tower, Gallery=gallery, Frame=frame, Roof=roof)


def cloud_bridge():
    return plank_deck(lambda i, j, k: DD_MARBLE if (i // 4 + j // 4) % 2 else DD_MARBLE_SHADE, lambda i, j, k: DD_MARBLE_SHADE,
                      lambda i, j, k: DD_GOLD, lambda i, j, k: DD_MARBLE, lambda i, j, k: DD_SKY_GLOW, marble)


def marble_column(broken):
    vox = {}
    box(vox, -5, 4, -5, 4, 0, 1, DD_MARBLE_SHADE)
    top = 20 if broken else 26
    for k in range(2, top):
        disc(vox, k, k, 3.2, lambda i, j, kk: DD_MARBLE_SHADE if int(angle_of(i, j)) % 45 < 10 else marble(i, j, kk))
    if broken:
        for p in [p for p in vox if p[2] > 15 + (p[0] - p[1]) * .7]:
            del vox[p]
        box(vox, 6, 11, -3, 2, 0, 2, marble)
    else:
        box(vox, -5, 4, -5, 4, 26, 27, DD_GOLD)
    return parts(Body=vox)


def marble_arch():
    vox = {}
    for i0 in (-16, 10):
        box(vox, i0, i0 + 5, -3, 2, 0, 1, DD_MARBLE_SHADE)
        box(vox, i0 + 1, i0 + 4, -2, 1, 2, 22, marble)
    for i in range(-16, 16):
        h = 22 + round(math.cos((i + .5) / 16 * math.pi / 2) * 6)
        box(vox, i, i, -3, 2, h - 3, h, lambda a, b, kk: DD_GOLD if kk == h else marble(a, b, kk))
    for p in [p for p in vox if p[0] > 4 and p[2] > 20 + (p[0] - 4) * .8]:  # broken on one side
        del vox[p]
    return parts(Body=vox)


def cloud_puff():
    vox = {}
    for n, (x, y, z, r) in enumerate(((0, 0, 8, 14), (-14, 2, 5, 10), (13, -2, 6, 11), (4, 4, 16, 9), (-6, -4, 14, 8))):
        ellipsoid(vox, (x, y, z), (r * 1.3, r, r * .7), lambda i, j, k: DD_CLOUD if k > 6 else DD_CLOUD_SHADE)
    return parts(Body=grounded(vox))


def floating_islet():
    vox = {}
    disc(vox, 20, 21, 14, lambda i, j, k: DD_GRASS if k == 21 else DD_DIRT)
    for k in range(0, 20):
        r = 13 * (k / 20) ** .7
        disc(vox, k, k, r, lambda i, j, kk: DD_ROCK if wave(i, j, kk) > -1 else DD_ROCK_DARK)
    box(vox, -1, 0, -1, 0, 22, 27, DD_DIRT)
    ellipsoid(vox, (0, 0, 30), (5, 5, 4), lambda i, j, k: DD_GRASS)
    return parts(Body=vox)


# --- Afgrond ---------------------------------------------------------------------------------------
def void_stone(i, j, k):
    w = wave(i, j, k)
    return DD_VOID_LIGHT if w > 1.4 else (DD_VOID_DARK if w < -1 else DD_VOID)


def abyss_wall(i, j, k):
    a = angle_of(i, j)
    crack = math.sin(a / 8 + k / 5) + math.sin(a / 23 - k / 7 + 1)
    if crack > 1.75:
        return DD_RIFT_GLOW
    if 13 <= k <= 18 or 35 <= k <= 40:
        return DD_VOID_PURPLE if (int(a) // 15 + k) % 2 else DD_VOID_DARK
    if k % 3 == 0:
        return DD_VOID_DARK
    return void_stone(i, j, k)


def abyss_tower():
    tower, gallery, frame, roof = lighthouse_frame(
        abyss_wall, lambda i, j, k: DD_VOID_DARK, lambda i, j, k: DD_VOID_PURPLE, lambda i, j, k: DD_VOID_DARK,
        lambda i, j, k: DD_VOID_PURPLE if (i + j + k) % 4 else DD_RIFT_GLOW,
        lambda i, k: DD_VOID_DARK if k % 3 else DD_VOID_PURPLE, DD_RIFT_GLOW)
    for n in range(6):  # crystal spikes round the foot
        x, y = polar(n * 60 + 25, 10.6)
        for k in range(0, 5 + n % 3 * 2):
            tower[(math.floor(x), math.floor(y), k)] = DD_CRYSTAL_GLOW if k > 1 else DD_VOID_DARK
    return parts(Tower=tower, Gallery=gallery, Frame=frame, Roof=roof)


def abyss_bridge():
    return plank_deck(lambda i, j, k: DD_VOID_LIGHT if (i + j) % 5 == 0 else DD_VOID, lambda i, j, k: DD_VOID_DARK,
                      lambda i, j, k: DD_VOID_DARK, lambda i, j, k: DD_VOID, lambda i, j, k: DD_RIFT_GLOW, void_stone)


def crystal(seed):
    vox = {}
    box(vox, -3, 2, -3, 2, 0, 1, void_stone)
    for n, (x, y, h, lean) in enumerate(((0, 0, 20, 0), (3, 2, 12, .3), (-3, 1, 10, -.35), (1, -3, 8, .2))):
        lean += seed * .05
        for k in range(2, h + 2):
            r = 1.6 * (1 - (k - 2) / h) + .4
            ox = x + lean * k
            for i in range(math.floor(ox - r) - 1, math.ceil(ox + r) + 1):
                for j in range(math.floor(y - r) - 1, math.ceil(y + r) + 1):
                    if abs(i + .5 - ox) + abs(j + .5 - y) <= r:
                        vox[(i, j, k)] = DD_CRYSTAL_GLOW if seed % 2 == 0 or n % 2 == 0 else DD_RIFT_GLOW
    return parts(Body=vox)


def spire():
    vox = {}
    for k in range(40):
        r = 5 * (1 - k / 40) ** .8 + .5
        cx = math.sin(k / 9) * 1.5
        for i in range(-7, 8):
            for j in range(-7, 8):
                if math.hypot(i + .5 - cx, j + .5) <= r:
                    vox[(i, j, k)] = DD_RIFT_GLOW if (math.sin(i * .9 + k * .4) + math.sin(j * .8 - k * .3) > 1.85) else void_stone(i, j, k)
    return parts(Body=vox)


def torn_rock():
    vox = {}
    for k in range(0, 18):
        r = 14 * (k / 18) ** .6 + 1
        disc(vox, k, k, r, lambda i, j, kk: DD_RIFT_GLOW if (math.sin(i * .5 + kk) + math.sin(j * .6) > 1.9) else void_stone(i, j, kk))
    disc(vox, 18, 19, 15, void_stone)
    for n in range(4):
        x, y = polar(n * 90 + 20, 7)
        box(vox, math.floor(x), math.floor(x) + 1, math.floor(y), math.floor(y) + 1, 20, 24 + n * 2, DD_CRYSTAL_GLOW)
    return parts(Body=vox)


def cloud_bell():
    def deco(frame, bell):
        for side in (1, -1):  # little wings on the post
            for n in range(4):
                box(frame, -1 if side < 0 else 0, -1 if side < 0 else 0, side * (1 + n) - (1 if side < 0 else 0), side * (1 + n) - (1 if side < 0 else 0), 16 - n, 18, DD_GOLD)
    return wave_bell(marble, DD_GOLD, DD_GOLD, DD_SKY_GLOW, DD_MARBLE_SHADE, deco=deco)


def abyss_bell():
    def deco(frame, bell):
        for k in (5, 11, 17):
            frame[(-1, -2, k)] = DD_RIFT_GLOW
    return wave_bell(void_stone, DD_VOID_DARK, DD_VOID_DARK, DD_RIFT_GLOW, DD_VOID_DARK, deco=deco)


ROLES = [
    ("CloudBell", cloud_bell, FINE), ("AbyssBell", abyss_bell, FINE),
    ("CloudTower", cloud_tower, TOWER), ("CloudBridge", cloud_bridge, FINE), ("MarbleColumn", lambda: marble_column(False), FINE),
    ("MarbleColumnB", lambda: marble_column(True), FINE), ("MarbleArch", marble_arch, FINE), ("CloudPuff", cloud_puff, BIG),
    ("FloatingIslet", floating_islet, BIG),
    ("AbyssTower", abyss_tower, TOWER), ("AbyssBridge", abyss_bridge, FINE), ("Crystal", lambda: crystal(0), FINE),
    ("CrystalB", lambda: crystal(1), FINE), ("Spire", spire, FINE), ("TornRock", torn_rock, BIG),
]
