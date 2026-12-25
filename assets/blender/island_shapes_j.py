# The lobby island: the lucky wheel beside the lane to the square. A ship's wheel with eight painted
# parts on a frame of ship's timber; worn and overgrown until the paths are cleared.
# Parts: Frame, Disc (turns around its joint: the axle) and Pointer. The order of the colours is that of
# Config/Wheel.prizes. Same colours as IslandC, so ISLAND_B_TEXTURE fits. Front is -Y, Roblox x = -i.
import math

import voxel_kit as kit
from island_shapes_a import old_wood, tube, wave, weeds
from island_shapes_b import hanging_lantern, make_old
from voxel_kit import box

globals().update(kit.COLORS)

FINE = 0.2
AXLE = (0, -4, 25)  # 5 studs up; LobbyModels.luckyWheel.axle
RIM, HANDLE = 16.5, 21
# Clockwise from the top, as in Config/Wheel.prizes: coins, scrap, coins, chest, scrap, attachment, coins, jackpot
PAINT = [(IL_WHITE, IL_SHADE), (IB_NAVY, IB_NAVY_DARK), (IL_RED, IL_RED_DARK), (IL_WHITE, IL_SHADE),
         (IB_NAVY, IB_NAVY_DARK), (IL_RED, IL_RED_DARK), (IL_WHITE, IL_SHADE), (IL_YELLOW, SM_BRASS)]

COIN = ((0, 0), (1, 0), (0, 1), (1, 1), (-1, 0), (-1, 1), (0, -1), (1, -1), (0, 2), (1, 2), (2, 0), (2, 1))
SCRAP = ((-1, 0), (1, 0), (0, 1), (0, -1), (-1, 1), (1, -1), (1, 1), (-1, -1))
CHEST = tuple((i, k) for i in range(-2, 3) for k in range(-1, 2)) + ((-1, 2), (0, 2), (1, 2))
SIGHT = ((0, 2), (0, -2), (2, 0), (-2, 0), (0, 0), (1, 1), (-1, 1), (1, -1), (-1, -1))
STAR = ((0, 0), (0, 1), (0, 2), (1, 0), (2, 0), (-1, 0), (-2, 0), (0, -1), (1, 1), (-1, 1), (1, -2), (-1, -2), (1, -1), (-1, -1))
SIGNS = [(COIN, SM_BRASS), (SCRAP, SM_IRON_LIGHT), (COIN, IL_YELLOW), (CHEST, SM_TIMBER),
         (SCRAP, SM_IRON_LIGHT), (SIGHT, IL_WHITE), (COIN, SM_BRASS), (STAR, IL_RED)]


def sector(i, k):
    """Which prize, seen from the front (Blender x runs to the right there): 0 at the top, clockwise."""
    angle = math.degrees(math.atan2(i, k)) % 360
    return int((angle + 22.5) // 45) % 8, abs((angle + 22.5) % 45 - 22.5)


def disc():
    vox = {}
    ai, aj, ak = AXLE
    for i in range(-22, 23):
        for k in range(-22, 23):
            r = math.hypot(i, k)
            n, off = sector(i, k)
            light, dark = PAINT[n]
            if r <= RIM - 2:
                edge = r * math.radians(22.5 - off) < .75  # a thin dark line between two parts
                for j in (0, 1):
                    vox[(ai + i, aj + j, ak + k)] = SM_TIMBER_DARK if edge else light
            elif r <= RIM:  # the wooden rim, a bit thicker, with brass at the joints
                for j in (-1, 0, 1, 2):
                    vox[(ai + i, aj + j, ak + k)] = SM_BRASS if off > 19.5 else (SM_TIMBER_LIGHT if off < 8 else SM_TIMBER)
    for n in range(8):  # handles, on the lines between the parts
        a = math.radians(n * 45 + 22.5)
        tube(vox, [(math.sin(a) * (RIM - 1), aj + .5, ak + math.cos(a) * (RIM - 1), .6),
                   (math.sin(a) * HANDLE, aj + .5, ak + math.cos(a) * HANDLE, .6)], lambda i, j, k: SM_TIMBER)
        for d in range(2):
            p = (round(math.sin(a) * HANDLE), aj, round(ak + math.cos(a) * HANDLE))
            vox[(p[0], p[1] + d, p[2])] = SM_TIMBER_LIGHT
    for n, (sign, colour) in enumerate(SIGNS):  # what is painted on each part
        a = math.radians(n * 45)
        ci, ck = round(math.sin(a) * 10.5), round(math.cos(a) * 10.5)
        for i, k in sign:
            vox[(ci + i, aj - 1, ak + ck + k)] = colour
    for i in range(-4, 5):  # the hub
        for k in range(-4, 5):
            r = math.hypot(i, k)
            if r <= 4.2:
                vox[(ai + i, aj - 1, ak + k)] = SM_BRASS if r > 3 else SM_TIMBER
            if r <= 2.2:
                vox[(ai + i, aj - 2, ak + k)] = SM_BRASS
    return vox


def frame():
    vox = {}
    timber = lambda i, j, k: SM_TIMBER_DARK if (i * 2 + j + k // 5) % 5 == 0 else SM_TIMBER
    for side in (-1, 1):  # two legs that lean together behind the wheel
        tube(vox, [(side * 15, 3, 0, 1.5), (side * 3, 3, 27, 1.5)], timber)
        box(vox, side * 15 - 3, side * 15 + 2, -3, 8, 0, 2, lambda i, j, k: SM_STONE_DARK if (i + j + k) % 5 == 0 else SM_STONE)
        tube(vox, [(side * 14, 9, 1, .9), (side * 5, 4, 20, .9)], timber)  # props
    box(vox, -14, 13, 2, 4, 5, 7, timber)  # cross beam
    box(vox, -3, 2, 1, 5, 23, 50, timber)  # the post up to the pointer
    box(vox, -1, 1, -2, 1, 24, 26, SM_IRON)  # axle
    # the little roof
    for j in range(-9, 8):
        k = 55 - round(abs(j + 1) * .6)
        for i in range(-13, 13):
            vox[(i, j, k)] = IL_RED if (i // 3 + j // 2) % 3 else IL_RED_DARK
            vox[(i, j, k - 1)] = SM_TIMBER_DARK
    box(vox, -13, 12, -2, 0, 56, 56, SM_TIMBER_LIGHT)
    box(vox, -10, 9, 1, 3, 48, 49, timber)
    for side in (-9, 8):
        box(vox, side, side, 1, 2, 49, 51, timber)
    return vox


def pointer():
    vox = {}
    for n in range(5):  # a brass arrow that points down at the rim
        box(vox, -n, n, -6, -5, 43 + n, 43 + n, SM_BRASS)
    box(vox, -1, 1, -6, 0, 47, 48, SM_IRON_DARK)
    vox[(0, -7, 46)] = IL_RED
    return vox


def wheel():
    f, d, p = frame(), disc(), pointer()
    f = {q: c for q, c in f.items() if q[2] >= 0}
    hanging_lantern(f, -12, -8, 52)
    hanging_lantern(f, 11, -8, 52)
    return {"Frame": (f, (0, 0, 0)), "Disc": (d, AXLE), "Pointer": (p, (0, -5, 48))}


def wheel_old():
    f, d, p = frame(), disc(), pointer()
    for (i, j, k) in list(f):  # half the roof has blown away
        if k > 50 and (i > 1 + (j % 3) or wave(i, j, k) > 1.6):
            del f[(i, j, k)]
    make_old(f, .9)
    faded = {IL_WHITE: IB_SAIL_DARK, IB_NAVY: SM_SLATE, IL_RED: IL_RED_DARK, IL_YELLOW: IL_DRY, SM_BRASS: SM_COPPER,
             IL_SHADE: IB_SAIL_DARK, SM_IRON_LIGHT: SM_IRON}
    for p0, c in list(d.items()):
        i, j, k = p0
        c = faded.get(c, c)
        if c in (SM_TIMBER, SM_TIMBER_LIGHT, SM_TIMBER_DARK):
            c = old_wood(i, j, k)
        elif wave(i, 0, k) > 1.7:
            c = old_wood(i, j, k)  # the paint has peeled off
        d[p0] = c
    a = math.radians(4 * 45 + 22.5)  # one handle has broken off
    for (i, j, k) in list(d):
        r = math.hypot(i, k - AXLE[2])
        if r > RIM + 1 and abs(i - math.sin(a) * r) < 2.5 and abs(k - AXLE[2] - math.cos(a) * r) < 2.5:
            del d[(i, j, k)]
    for p0, c in list(p.items()):
        p[p0] = SM_RUST if c == SM_BRASS else c
    tube(f, [(5, -9, .5, .8), (13, -6, .5, .8)], old_wood)  # the handle and a plank in the grass
    weeds(f, 12, 17, 7, 0)
    f = {q: c for q, c in f.items() if q[2] >= 0}
    return {"Frame": (f, (0, 0, 0)), "Disc": (d, AXLE), "Pointer": (p, (0, -5, 48))}


ROLES = [("LuckyWheelOld", wheel_old, FINE), ("LuckyWheel", wheel, FINE)]
