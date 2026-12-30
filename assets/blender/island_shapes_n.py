# The opening film (lobby/client/IntroController): the boat that breaks in the storm, the waves, the ghost
# hands that take the others, lightning and the wreckage on the beach. Same colours as IslandL, so its
# texture fits (Config/Finds.texture). Front is -Y, Roblox x = -i, a model stands on its lowest voxel.
import math

import voxel_kit as kit
from boss_shapes_b1 import loft
from island_shapes_a import hull, tube, wave
from island_shapes_b import crate, ring
from voxel_kit import box, ellipsoid

globals().update(kit.COLORS)

BOAT = 0.25
WAVE = 1.0
HAND = 0.4
BOLT = 1.5
DRIFT = 0.2
ORIGIN = (0, 0, 0)

DECK = 9  # the deck of the boat: people stand on k 10


def timber(i, j, k):
    return SM_TIMBER_LIGHT if (i + j * 2 + k * 3) % 11 == 0 else SM_TIMBER


def deck_wood(i, j, k):
    if i % 4 == 0:
        return SM_TIMBER_DARK
    return SM_TIMBER_LIGHT if (i // 4 * 7 + j // 13) % 3 else SM_TIMBER


# --- The boat: two halves and a mast ------------------------------------------------------------------
def storm_boat():
    def paint(i, j, k, edge):
        if edge:
            return SM_TIMBER_DARK
        if k < 6:
            return IL_RED_DARK if k % 3 else SM_TIMBER_DARK
        if k in (13, 14):
            return IL_WHITE
        return IB_NAVY_DARK if (k + (j // 9)) % 4 == 0 else IB_NAVY
    whole = hull(116, 46, 18, paint, 8)
    shell = set(whole)
    for (i, j, k) in list(shell):  # walls two voxels thick, so that they do not look like paper
        inner = i + 1 if i < 0 else i - 1
        if k > 1 and (inner, j, k) not in whole and k < 18:
            whole[(inner, j, k)] = SM_TIMBER if k > DECK else SM_TIMBER_DARK
    for j in range(-52, 57):
        row = [i for (i, jj, k) in shell if jj == j and k == DECK]
        if row:
            for i in range(min(row) + 1, max(row)):
                whole[(i, j, DECK)] = whole[(i, j, DECK - 1)] = deck_wood(i, j, DECK)
    # the cabin at the stern
    for k in range(DECK + 1, 30):
        for i in range(-13, 13):
            for j in range(30, 50):
                if i in (-13, 12) or j in (30, 49):
                    window = 18 <= k <= 23 and (j == 30 and abs(i + .5) > 6 and abs(i + .5) < 11 or i in (-13, 12) and 35 <= j <= 44)
                    door = j == 30 and abs(i + .5) < 4 and k < 26
                    whole[(i, j, k)] = SM_WINDOW_GLOW if window else (SM_TIMBER_DARK if door else (IL_SHADE if k % 4 == 0 else IL_WHITE))
    for n, r in enumerate((3, 2, 1)):  # roof
        box(whole, -13 - r, 12 + r, 30 - r, 49 + r, 30 + n, 30 + n, IL_RED_DARK if n % 2 else IL_RED)
    # benches, a chest, a coil of rope and a barrel on the deck
    for j in (-20, 14):
        box(whole, -16, 15, j, j + 4, DECK + 4, DECK + 4, timber)
        for i in (-15, 13):
            box(whole, i, i + 1, j + 1, j + 3, DECK + 1, DECK + 3, SM_TIMBER_DARK)
    crate(whole, 10, 22, DECK + 1, 7)
    for r in (4, 3, 2):
        ring(whole, -11, 24, DECK + 5 - r, r, lambda n: IL_ROPE_DARK if n % 3 == 0 else IL_ROPE, "k")
    # the lantern on the bow
    box(whole, -1, 0, -50, -49, 24, 40, SM_IRON_DARK)
    box(whole, -3, 2, -52, -47, 41, 41, SM_IRON_DARK)
    box(whole, -2, 1, -51, -48, 36, 40, IL_LANTERN_GLOW)
    box(whole, -3, 2, -52, -47, 35, 35, SM_IRON_DARK)
    bow, stern = {}, {}
    for (i, j, k), c in whole.items():
        edge = round(math.sin(i * 1.7) * 2 + math.sin(k * 1.3 + i) * 2.4)  # splintered
        (bow if j < edge else stern)[(i, j, k)] = c
    for part, side in ((bow, -1), (stern, 1)):  # raw wood along the break
        for (i, j, k) in list(part):
            if (i, j - side, k) not in part and abs(j) < 6:
                part[(i, j, k)] = SM_TIMBER_LIGHT if (i + k) % 3 else IL_OLD_LIGHT
    mast = {}
    tube(mast, [(0, -6, DECK + 1, 2), (0, -6, 60, 1.6), (0, -6, 92, 1.2)], timber)
    tube(mast, [(-22, -9, 84, 1), (22, -9, 84, 1)], timber)
    tube(mast, [(-22, -9, 40, 1), (22, -9, 40, 1)], timber)
    for k in range(42, 83):  # the sail, bulging forwards and torn below
        belly = round(math.sin((k - 41) / 42 * math.pi) * 6)
        for i in range(-20, 20):
            if k < 48 + 4 * math.sin(i * 1.1) + 3 * math.sin(i * .37 + 2) and k > 42:
                continue
            c = IB_SAIL_DARK if (k % 11 == 0 or i % 13 == 0) else IB_SAIL
            if (i + .5) ** 2 + (k - 66) ** 2 < 80:
                c = IL_RED if (i + .5) ** 2 + (k - 66) ** 2 > 30 or abs(i + .5) < 2 else IB_SAIL
            mast[(i, -10 - belly, k)] = c
    box(mast, 0, 8, -6, -6, 93, 97, IL_RED)  # pennant
    box(mast, 9, 12, -6, -6, 94, 96, IL_RED_DARK)
    joint = (0, 0, 4)
    return {"Bow": (bow, joint), "Stern": (stern, joint), "Mast": (mast, (0, -6, DECK))}


# --- One tile of the sea: rows of them rise and fall ----------------------------------------------------
def wave_tile():
    v = {}
    for i in range(-4, 4):
        for j in range(-4, 4):
            top = 11 + (1 if math.sin(i * 1.4 + j * .5) + math.sin(j * 1.2 - i * .7) > .5 else 0)
            for k in range(0, top + 1):
                n = wave(i * 2, j * 2, k * 2)
                v[(i, j, k)] = FI_WATER_DARK if k < top - 1 or n < .3 else (FI_WATER if n < 2 else FI_WATER_LIGHT)
    return {"Water": (v, (0, 0, 11))}


def wave_foam():
    v = {}
    for i in range(-4, 4):
        for j in range(-4, 4):
            n = math.sin(i * 1.9 + 1) + math.sin(j * 1.5 + i * .8)
            if n > -.4:
                box(v, i, i, j, j, 0, 2 if n > .9 else 1, FI_FOAM if n > .3 else FI_CLOUD_SHADE)
    return {"Foam": (v, ORIGIN)}


# --- The hand of the ghost ship: palm up, somebody lies in it -----------------------------------------------
def ghost_hand():
    v = {}

    def flesh(i, j, k):
        n = wave(i, j, k)
        return FI_GHOST_DARK if n < -.6 else FI_GHOST
    loft(v, [(0, 0, 4, 5, 5), (14, 1, 5, 4.4, 4.4), (30, 0, 3, 4, 4), (38, 0, 1, 5, 4.4)], flesh, 3)  # arm
    for k in (6, 8, 20, 22):  # a torn sleeve and shackle
        ring(v, 0, 4, k, 6, lambda n: FI_SOUL_GLOW, "k")
    loft(v, [(38, 0, 0, 5.5, 5), (41, 0, -1, 9.5, 8.5), (44, 0, -1, 10, 9)], flesh, 3)  # palm
    for n, x in enumerate((-7.5, -2.6, 2.4, 7.2)):  # four fingers curl up in front
        long = (15, 18, 17, 14)[n]
        tube(v, [(x, -8, 42, 2.2), (x * 1.1, -15, 45, 2), (x * 1.08, -17, 45 + long * .55, 1.7), (x, -13.5, 45 + long, 1.2)], flesh)
        ellipsoid(v, (x, -13, 46 + long), (1.6, 1.6, 1.6), lambda i, j, k: FI_SOUL_GLOW)
    for a, b in (((9, 3, 42, 2.4), (15, 0, 48, 2)), ((15, 0, 48, 2), (14, -4, 56, 1.3))):  # thumb
        tube(v, [a, b], flesh)
    return {"Hand": (v, (0, 0, 0))}


def storm_bolt():
    """The client gives it its own colour (Config/Intro)."""
    v = {}
    points = [(0, 0, 0), (3, 0, 9), (-2, 1, 12), (3, 0, 24), (-3, -1, 27), (1, 0, 40), (-3, 0, 43), (2, 0, 60)]
    for a, b in zip(points, points[1:]):
        tube(v, [(*a, .6), (*b, .6)], lambda i, j, k: FI_SOUL_GLOW)
        tube(v, [(a[0] + 1, *a[1:], .6), (b[0] + 1, *b[1:], .6)], lambda i, j, k: FI_SOUL_GLOW)
    tube(v, [(-2, 1, 27, .6), (-8, 1, 19, .6), (-7, 1, 15, .6), (-12, 2, 8, .6)], lambda i, j, k: FI_SOUL_GLOW)
    tube(v, [(-3, 0, 43, .6), (6, -1, 35, .6), (5, -1, 31, .6)], lambda i, j, k: FI_SOUL_GLOW)
    return {"Core": (v, ORIGIN)}  # a name of a glowing part in build_enemies.py


# --- Wreckage: floats in the sea and lies on the beach -------------------------------------------------------
def drift_planks():
    v = {}
    for n, (x, long, skew) in enumerate(((-9, 26, 1), (-2, 32, -1), (5, 22, 2))):
        for j in range(-long // 2, long // 2):
            ragged = round(math.sin(j * 2.1 + n) * 1.5) if abs(j) > long // 2 - 3 else 0
            for i in range(x, x + 6 - abs(ragged)):
                paint = IB_NAVY if (i * 3 + j // 5) % 7 < 3 and n == 1 else timber(i, j, n)
                v[(i + round(j * skew / 14), j, 0)] = v[(i + round(j * skew / 14), j, 1)] = paint
    box(v, -11, 12, -5, -2, 2, 3, SM_TIMBER_DARK)
    for i in (-7, 0, 7):
        v[(i, -4, 4)] = SM_IRON_DARK
    tube(v, [(-6, 6, 2, .6), (0, 9, 3, .6), (8, 5, 2, .6), (12, 9, 1, .6)], lambda i, j, k: IL_ROPE)
    return {"Planks": (v, (0, 0, 1))}


def drift_barrel():
    v = {}
    for j in range(-11, 11):  # lying down
        r = 7.6 - abs(j + .5) ** 2 / 60
        for i in range(-8, 8):
            for k in range(0, 16):
                d = math.hypot(i + .5, k + .5 - 8)
                if d < r and (d > r - 1.6 or j in (-10, 9)):
                    hoop = j in (-9, -8, -3, 2, 7, 8)
                    v[(i, j, k)] = SM_IRON_DARK if hoop and d > r - 1.2 else (SM_TIMBER_DARK if (round(math.atan2(k - 8, i) * 5)) % 3 == 0 else timber(i, j, k))
    return {"Barrel": (v, (0, 0, 8))}


ROLES = [("StormBoat", storm_boat, BOAT), ("StormWave", wave_tile, WAVE), ("StormFoam", wave_foam, WAVE),
         ("GhostHand", ghost_hand, HAND), ("StormBolt", storm_bolt, BOLT), ("DriftPlanks", drift_planks, DRIFT),
         ("DriftBarrel", drift_barrel, DRIFT)]
