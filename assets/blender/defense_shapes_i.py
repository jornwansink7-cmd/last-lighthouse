# Defense maps, set I: what the enemies arrive in (Config/Arrivals, defense/client/ArrivalController).
# Own palette voxel_kit.STORY_COLORS["DefenseI"]. Front is -Y, Roblox x = -i, a model stands on its
# lowest voxel. Part names the client moves: DoorsA (slides towards +i) and DoorsB (towards -i) of the
# metro; Piece1..6 fly apart when a boulder or an ice block breaks; Beam is not here (blocks).
import math

from defense_shapes_a import angle_of, disc, parts, polar
from island_shapes_a import wave
from voxel_kit import COLORS, box, ellipsoid

globals().update(COLORS)

MID = 0.5
DOORS = (-11, 11)  # middle of the two doorways of a carriage, in voxels (5.5 studs)


# --- The metro: a carriage of 44 x 15 x 20 voxels, doorways on both sides --------------------------------
def carriage(cab):
    body, glow, a, b = {}, {}, {}, {}
    box(body, -22, 21, -7, 7, 0, 1, DI_STEEL_DARK)
    for i in (-17, -14, 13, 16):  # wheels
        for j in (-6, 5):
            box(body, i, i + 1, j, j + 1, -2, 0, DI_BLACK)
    box(body, -22, 21, -7, 7, 2, 2, DI_FLOOR)
    for k in range(3, 19):
        for i in range(-22, 22):
            for j in (-8, 7):
                body[(i, j, k)] = DI_STRIPE if k in (5, 6) else (DI_BODY_DARK if k in (3, 4) or i % 11 == 0 else DI_BODY)
        for j in range(-8, 8):
            for i in (-22, 21):
                body[(i, j, k)] = DI_BODY if abs(j + .5) > 2 or k > 14 else DI_BODY_DARK
    for n, k in enumerate((19, 20)):  # rounded roof
        box(body, -22, 21, -7 + n, 6 - n, k, k, DI_ROOF)
    for i in (-12, 6):
        box(body, i, i + 6, -3, 2, 21, 21, DI_STEEL_DARK)
    for j in (-8, 7):
        for i0, i1 in ((-20, -17), (-5, 4), (16, 19)):  # windows
            for i in range(i0, i1 + 1):
                for k in range(9, 15):
                    body.pop((i, j, k), None)
                    glow[(i, j, k)] = DI_WINDOW_GLOW
        for d in DOORS:
            box(body, d - 5, d + 4, j, j, 16, 16, DI_STEEL_DARK)
            for k in range(3, 16):
                for i in range(d - 4, d + 4):
                    body.pop((i, j, k), None)
                out = j - 1 if j < 0 else j + 1
                for i in range(d - 4, d + 4):
                    leaf = a if i >= d else b
                    edge = i in (d - 4, d - 1, d, d + 3) or k in (3, 15) or k < 8
                    leaf[(i, out, k)] = DI_DOOR if edge else DI_GLASS
    box(glow, -20, 19, -1, 0, 18, 18, DI_WINDOW_GLOW)  # strip light inside
    if cab:  # a sloping nose at +i with lamps
        for n in range(6):
            box(body, 22 + n, 22 + n, -8 + n // 2, 7 - n // 2, 0, 19 - n * 2, lambda i, j, k: DI_STRIPE if k in (5, 6) else (DI_GLASS if 9 <= k <= 16 and abs(j + .5) < 6 else DI_BODY))
        for j in (-5, 3):
            box(glow, 28, 28, j, j + 1, 2, 3, DI_LAMP_GLOW)
    result = parts(Body={(i, j, k + 2): c for (i, j, k), c in {**body, **glow}.items()},
                   DoorsA={(i, j, k + 2): c for (i, j, k), c in a.items()}, DoorsB={(i, j, k + 2): c for (i, j, k), c in b.items()})
    return result


def metro_car():
    return carriage(False)


def metro_head():
    return carriage(True)


def metro_tunnel():
    """The end of the street: the train comes out of the dark. Opening along X (stands at x = +-202)."""
    vox, glow = {}, {}
    wall = lambda i, j, k: DI_WALL_DARK if k % 8 == 0 or (j + (k // 8) * 5) % 12 == 0 else DI_WALL
    for i in range(-24, 25):
        for j in range(-38, 38):
            for k in range(0, 52):
                inside = abs(j + .5) < 12 and k < 28
                if inside:
                    continue
                if abs(i) >= 23 or abs(j + .5) < 14 and k < 30 or k == 51 or j in (-38, 37):
                    vox[(i, j, k)] = wall(i, j, k)
    for s in (-25, 25):
        for j in range(-14, 14):
            for k in range(0, 31):
                if abs(j + .5) > 12 or k > 28:
                    vox[(s, j, k)] = DI_STRIPE if (j + k) // 3 % 2 else DI_BLACK
        box(glow, s, s, -9, 8, 34, 35, DI_LAMP_GLOW)
        box(glow, s, s, -20, -18, 22, 25, DI_RED_GLOW)
        box(glow, s, s, 17, 19, 22, 25, DI_RED_GLOW)
    vox.update(glow)
    return parts(Body=vox)


# --- The ufo ------------------------------------------------------------------------------------------------
def ufo():
    hull, rim, dome = {}, {}, {}
    for k in range(0, 13):
        r = (9, 13, 17, 21, 25, 28, 28, 25, 21, 17, 14, 12, 10)[k]
        disc(hull, k, k, r, lambda i, j, kk: DI_UFO_DARK if int(angle_of(i, j) / 15) % 2 and kk in (2, 3, 8, 9) or kk in (5,) else (DI_UFO_LIGHT if kk > 6 else DI_UFO), r - 6 if 1 < k < 12 else None)
    disc(hull, 0, 0, 7, lambda i, j, k: DI_BEAM_GLOW)
    for n in range(12):  # lamps round the rim: this part turns
        x, y = polar(n * 30 + 15, 27.5)
        box(rim, math.floor(x) - 1, math.floor(x) + 1, math.floor(y) - 1, math.floor(y) + 1, 5, 6, DI_BEAM_GLOW)
        x, y = polar(n * 30 + 15, 25.5)
        box(rim, math.floor(x) - 1, math.floor(x) + 1, math.floor(y) - 1, math.floor(y) + 1, 7, 7, DI_UFO_DARK)
        for p in list(rim):
            hull.pop(p, None)
    ellipsoid(dome, (0, 0, 13), (9, 9, 9), lambda i, j, k: DI_DOME_LIGHT if wave(i, j, k, .4) > 1.6 else DI_DOME, lambda i, j, k: k >= 13)
    return parts(Body=hull, Rim=rim, Dome=dome)


# --- Things that break: six pieces round the middle ------------------------------------------------------------
def pieces(shape, inner=None):
    named = {}
    for (i, j, k), c in shape.items():
        n = int(angle_of(i, j) / 120) + (3 if k >= inner else 0)
        named.setdefault(f"Piece{n + 1}", {})[(i, j, k)] = c
    return parts(**named)


def lava_boulder():
    vox = {}
    ellipsoid(vox, (0, 0, 8), (8, 8, 8), lambda i, j, k: DI_ROCK if wave(i, j, k, .5) > -.4 else DI_ROCK_DARK)
    for (i, j, k) in list(vox):
        if abs(math.sin(i * .5 + math.sin(k * .6) * 1.4) + math.cos(j * .55 + k * .3)) < .2:
            vox[(i, j, k)] = DI_LAVA_GLOW
    return pieces(vox, 8)


def ice_block():
    vox = {}
    box(vox, -6, 5, -5, 4, 0, 14, lambda i, j, k: DI_ICE_LIGHT if wave(i, j, k, .5) > .9 else DI_ICE)
    for (i, j, k) in list(vox):  # chipped corners, snow on top
        d = (i in (-6, 5)) + (j in (-5, 4)) + (k in (0, 14))
        if d >= 2 and wave(i, j, k, .9) > .2 or d == 3:
            del vox[(i, j, k)]
        elif k == 14 or k == 13 and wave(i, j, 0) > .8:
            vox[(i, j, k)] = DI_SNOW
    for p in [p for p in vox if all((p[0] + d[0], p[1] + d[1], p[2] + d[2]) in vox for d in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)))]:
        vox[p] = DI_ICE
    core = {p for p in vox if -5 <= p[0] <= 4 and -4 <= p[1] <= 3 and 1 <= p[2] <= 12}
    for p in core:  # hollow: the enemy stands inside
        vox.pop(p)
    return pieces(vox, 7)


def air_bubble():
    skin, shine = {}, {}
    ellipsoid(skin, (0, 0, 9), (9, 9, 9), lambda i, j, k: DI_BUBBLE)
    for p in list(skin):
        if ((p[0] + .5) ** 2 + (p[1] + .5) ** 2 + (p[2] - 8.5) ** 2) < 7.6 ** 2:
            del skin[p]
    for (i, j, k) in list(skin):  # light spots
        if j < 0 and (-6 <= i <= -3 and 12 <= k <= 15 or i in (-6, -7) and 9 <= k <= 11 or 4 <= i <= 5 and 3 <= k <= 4):
            shine[(i, j - 1, k)] = DI_WHITE
    return parts(Skin=skin, Shine=shine)


ROLES = [
    ("MetroHead", metro_head, MID), ("MetroCar", metro_car, MID), ("MetroTunnel", metro_tunnel, MID), ("Ufo", ufo, MID),
    ("LavaBoulder", lava_boulder, MID), ("IceBlock", ice_block, MID), ("AirBubble", air_bubble, MID),
]
