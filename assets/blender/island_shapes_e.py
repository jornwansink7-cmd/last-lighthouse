# The lobby island, block 5: the square around the lighthouse. A slice of the square (30 degrees, from
# radius 16.6 to 38.6) is restored with the upgrade of the building behind it; the ring around the
# lighthouse comes with the lighthouse. Also benches and planters (the tree in it is Tree / TreeDead of
# IslandA). The origin of a slice and of the ring is the middle of the square; a slice points to +Y
# (Roblox +Z), so `turn` in Config/LobbyModels is its compass angle. Only colours of IslandC, so the
# texture of IslandB fits. Front is -Y, Roblox x = -i.
import math

import voxel_kit as kit
from island_shapes_a import old_wood, wave
from island_shapes_b import parts
from smithy_shapes import timber
from voxel_kit import box

globals().update(kit.COLORS)

SQUARE = 0.5
BENCH = 0.2
PLANTER = 0.3

INNER, OUTER = 16.6, 38.6  # studs: a slice
RING_IN, RING_OUT = 10.0, 17.0  # the ring around the lighthouse
HALF = 16  # degrees each side of a slice: a little overlap, so there are no gaps between slices


def mix(*n):
    """A number from 0 to 1 that is always the same for the same stone."""
    x = math.sin(sum(v * (12.9898 + 7.233 * i) for i, v in enumerate(n))) * 43758.5453
    return x - math.floor(x)


def polar(i, j):
    """Radius in studs and compass angle in degrees of the middle of voxel (i, j); 0 = +Y."""
    x, y = (i + .5) * SQUARE, (j + .5) * SQUARE
    return math.hypot(x, y), math.degrees(math.atan2(-x, y)) % 360  # Roblox x = -i


BANDS = [(16.6, 19.6, 36), (19.6, 22.6, 48), (22.6, 25.4, 48), (25.4, 26.6, 0), (26.6, 29.6, 60),
         (29.6, 32.6, 72), (32.6, 35.6, 72), (35.6, 36.6, 0), (36.6, 38.6, 96)]  # rings of stones: from, to, stones around (0 = an inlay)


def stone_at(r, a):
    """(band, stone, seam?) of the square at radius r and angle a."""
    for n, (r0, r1, count) in enumerate(BANDS):
        if r0 <= r < r1:
            if count == 0:
                return n, math.floor(a / 5) % 6, False  # pieces of the inlay, so a ruin can lose some
            step = 360 / count
            s = (a + (step / 2 if n % 2 else 0)) / step
            seam = r - r0 < SQUARE * .9 or (s - math.floor(s)) * step * math.radians(1) * r < SQUARE * .9
            return n, math.floor(s) % count % 12, seam  # % 12: every slice is the same
    return None


def square_colour(n, s, seam):
    if BANDS[n][2] == 0:
        return SM_BRICK if n == 3 else SM_SLATE_DARK
    if n == len(BANDS) - 1:  # the border
        return SM_SEAM if seam else (SM_SLATE, SM_SLATE_LIGHT, SM_SLATE)[s % 3]
    if seam:
        return SM_SEAM
    return (SM_STONE_LIGHT, SM_STONE, SM_STONE_LIGHT, SM_STONE_DARK, SM_STONE_LIGHT)[(s * 7 + n * 3) % 5]


def slice_cells():
    n = math.ceil(OUTER / SQUARE) + 1
    for i in range(-n, n):
        for j in range(0, n):
            r, a = polar(i, j)
            d = (a + 180) % 360 - 180
            if INNER <= r < OUTER and abs(d) <= HALF:
                yield i, j, r, a


def plaza_new():
    vox = {}
    for i, j, r, a in slice_cells():
        hit = stone_at(r, a)
        if hit:
            vox[(i, j, 0)] = square_colour(*hit)
    return parts(Floor=vox)


def plaza_old(seed):
    """The same stones, but a third is gone (grass shows), others are cracked, mossy or pushed up."""
    floor, gear = {}, {}
    for i, j, r, a in slice_cells():
        hit = stone_at(r, a)
        if not hit:
            continue
        n, s, seam = hit
        luck = mix(n, s, seed)
        edge = r > OUTER - 2.5 or r < INNER + 1.5
        if luck < (.5 if edge else .32) or (seam and mix(i, j, seed) < .35):
            if mix(i, j, seed, 3) < .06:
                gear[(i, j, 1)] = (SM_MOSS_LIGHT, IL_DRY, SM_MOSS)[(i + j) % 3]  # a weed in the gap
            continue
        colour = square_colour(n, s, seam)
        if colour in (SM_STONE_LIGHT, SM_STONE, SM_STONE_DARK, SM_SLATE, SM_SLATE_LIGHT):
            w = wave(i * 2, j * 2, seed)
            if w > 1.3:
                colour = SM_MOSS_DARK if w > 1.9 else SM_MOSS
            elif luck > .9:
                colour = SM_STONE_DARK if (i + j) % 2 else SM_SEAM  # a crack
        floor[(i, j, 0)] = colour
        if .82 < luck < .86 and not seam:  # pushed up by roots
            gear[(i, j, 1)] = colour
    return parts(Floor=floor, Gear=gear)


# --- The ring around the lighthouse: a compass rose in the lighthouse colours -----------------------------
def rose(r, a):
    for n in range(8):
        d = abs((a - n * 45 + 180) % 360 - 180)
        width = (RING_OUT - .8 - r) / (RING_OUT - RING_IN) * (26 if n % 2 == 0 else 15)
        if d < width:
            return IL_RED if n % 2 == 0 else IL_WHITE
    return None


def ring_cells():
    n = math.ceil(RING_OUT / SQUARE) + 1
    for i in range(-n, n):
        for j in range(-n, n):
            r, a = polar(i, j)
            if RING_IN <= r < RING_OUT:
                yield i, j, r, a


def ring_colour(i, j, r, a):
    if r > RING_OUT - 1.1:
        return SM_SLATE_DARK if (math.floor(a / 7.5)) % 2 else SM_SLATE
    if abs(r - (RING_OUT - 1.6)) < .3:
        return IL_YELLOW
    return rose(r, a) or (SM_STONE_LIGHT if (i + j) % 7 else SM_STONE)


def ring_new():
    return parts(Floor={(i, j, 0): ring_colour(i, j, r, a) for i, j, r, a in ring_cells()})


def ring_old():
    floor, gear = {}, {}
    for i, j, r, a in ring_cells():
        stone = (math.floor(r / 1.5), math.floor(a / 9))
        luck = mix(*stone, 7)
        if luck < .3:
            continue
        colour = ring_colour(i, j, r, a)
        colour = {IL_RED: IL_RED_DARK, IL_WHITE: IL_SHADE, IL_YELLOW: IL_OLD_DARK}.get(colour, colour)
        if wave(i * 2, j * 2, 5) > 1.4:
            colour = SM_MOSS
        floor[(i, j, 0)] = colour
        if luck > .93:
            gear[(i, j, 1)] = colour
    return parts(Floor=floor, Gear=gear)


# --- Bench: wooden seat and back on stone feet, 5 studs long; it faces -Y (the middle of the square) --------
def bench(old):
    feet, wood = {}, {}
    plank = old_wood if old else timber
    for i0 in (-11, 8):
        box(feet, i0, i0 + 3, -4, 3, 0, 6, lambda i, j, k: SM_STONE_DARK if k == 0 or j in (-4, 3) else SM_STONE)
    for n, j0 in enumerate((-4, -2, 0, 2)):  # seat slats
        for i in range(-13, 13):
            if old and n in (1, 2) and -3 < i < 6:
                continue  # broken out of the middle
            sag = 1 if old and n == 3 and i > 4 else 0
            box(wood, i, i, j0, j0 + 1, 7 - sag, 7 - sag, plank)
    for k0 in (10, 13, 16):  # back
        for i in range(-13, 13):
            if old and (k0 == 13 or (k0 == 16 and i < -2)):
                continue
            box(wood, i, i, 3, 3, k0, k0 + 1, plank)
    for i0 in (-11, 10):
        box(feet, i0, i0 + 1, 3, 4, 7, 17, SM_RUST if old else SM_IRON_DARK)  # posts of the back
    if old:
        for i, j, k in ((-12, -4, 6), (9, 2, 8), (0, 3, 11)):
            wood[(i, j, k)] = SM_MOSS
        box(wood, 2, 9, -7, -6, 0, 0, plank)  # a slat on the ground
    return parts(Feet=feet, Seat=wood)


# --- Planter: a stone box with earth; Tree / TreeDead of IslandA stands in it (Config/LobbyModels) -----------
def planter(old):
    box_ = {}
    soil = {}
    for i in range(-7, 7):
        for j in range(-7, 7):
            rim = i in (-7, 6) or j in (-7, 6)
            for k in range(0, 5):
                if old and i > 2 and j < -3 and k > 1:
                    continue  # a broken corner
                if rim or k == 0:
                    box_[(i, j, k)] = SM_STONE_LIGHT if k == 4 else (SM_STONE if (i + j + k) % 4 else SM_STONE_DARK)
                    if old and wave(i * 3, j * 3, k) > 1.5:
                        box_[(i, j, k)] = SM_MOSS
            if not rim:
                soil[(i, j, 3)] = (IL_DRY if (i * j) % 3 else IL_DRY_LIGHT) if old else (IB_SOIL if (i + j) % 3 else IB_SOIL_LIGHT)
    if old:
        for i, j in ((-5, 4), (3, 2), (-2, -5), (4, -1)):
            soil[(i, j, 4)] = IL_DRY_LIGHT
        box(soil, 4, 6, -8, -7, 0, 0, SM_STONE)  # pieces of the broken corner
        soil[(7, -6, 0)] = SM_STONE_DARK
    else:
        for n in range(16):  # flowers along the rim
            a = n * math.tau / 16
            i, j = round(math.cos(a) * 4.6), round(math.sin(a) * 4.6)
            soil[(i, j, 4)] = (IL_PINK, IL_YELLOW, IL_WHITE, IL_LEAF_LIGHT)[n % 4]
    return parts(Planter=box_, Soil=soil)


ROLES = [
    ("PlazaNew", plaza_new, SQUARE), ("PlazaOld", lambda: plaza_old(1), SQUARE), ("PlazaOldB", lambda: plaza_old(2), SQUARE),
    ("RingNew", ring_new, SQUARE), ("RingOld", ring_old, SQUARE),
    ("BenchNew", lambda: bench(False), BENCH), ("BenchOld", lambda: bench(True), BENCH),
    ("PlanterNew", lambda: planter(False), PLANTER), ("PlanterOld", lambda: planter(True), PLANTER),
]
