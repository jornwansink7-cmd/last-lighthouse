# The twelve weapons and the keeper's hands (first person, in the hand of others, smithy, menus).
# Real-looking guns, repaired by the ghost smith: copper rivets, rope and a tiny lighthouse.
# The grip point is the origin, the muzzle points to -Y. Here (i, f, u) = sideways (+ is the left of
# the player), forwards, up. Keep everything below u = 10, or it hides the crosshair while aiming
# (the sniper has a scope overlay instead). Voxels in W_TIER_GLOW become `BodyGlow`: the game gives
# those parts the colour of the tier.
import math

import voxel_kit as kit

globals().update(kit.COLORS)

VOXEL = 0.04
TIER = W_TIER_GLOW


# --- Tools -----------------------------------------------------------------------------------------
def col(fn, i, f, u):
    return fn(i, f, u) if callable(fn) else fn


def bar(v, w, f0, f1, u0, u1, fn, bevel=0, ci=0):
    """A bar of 2w wide; bevel 1 rounds the upper edges, 2 also the lower ones."""
    for f in range(f0, f1 + 1):
        for u in range(u0, u1 + 1):
            for i in range(ci - w, ci + w):
                edge = i in (ci - w, ci + w - 1)
                if edge and (bevel and u == u1 or bevel > 1 and u == u0):
                    continue
                v[(i, -f, u)] = col(fn, i, f, u)


def rod(v, f0, f1, cu, r, fn, ci=0.0):
    """A round bar along the barrel."""
    for f in range(f0, f1 + 1):
        for i in range(math.floor(ci - r), math.ceil(ci + r)):
            for u in range(math.floor(cu - r), math.ceil(cu + r)):
                if (i + .5 - ci) ** 2 + (u + .5 - cu) ** 2 <= r * r:
                    v[(i, -f, u)] = col(fn, i, f, u)


def bore(v, f1, cu, r, depth=2, ci=0.0):
    """The dark hole of a muzzle that ends at f1."""
    hole = {}
    rod(hole, f1 - depth, f1, cu, r, W_HOLE, ci)
    for (i, j, u) in hole:
        if j == -(f1 - depth):
            v[(i, j, u)] = W_HOLE
        else:
            v.pop((i, j, u), None)


def tint(v, c, f0, f1, u0, u1, sides=(-1, 1)):
    """Colours the outside of the left and/or right side."""
    for f in range(f0, f1 + 1):
        for u in range(u0, u1 + 1):
            row = [i for (i, j, k) in v_row(v, f, u)]
            if row:
                for s in sides:
                    v[(max(row) if s > 0 else min(row), -f, u)] = c


def v_row(v, f, u):
    return [(i, -f, u) for i in range(-12, 12) if (i, -f, u) in v]


def top(v, c, f0, f1, w=1):
    """Colours the upper side, 2w wide."""
    for f in range(f0, f1 + 1):
        for i in range(-w, w):
            us = [u for u in range(-25, 20) if (i, -f, u) in v]
            if us:
                v[(i, -f, max(us))] = c


def shade(light, mid, dark, u0, u1):
    return lambda i, f, u: light if u == u1 else (dark if u == u0 else mid)


def steel(u0, u1):
    return shade(W_STEEL_LIGHT, W_STEEL, W_STEEL_DARK, u0, u1)


def black(u0, u1):
    return shade(W_BLACK_LIGHT, W_BLACK, W_BLACK_DARK, u0, u1)


def wood(i, f, u):
    """Grain along the weapon."""
    n = math.sin(u * 1.9 + math.sin(f * .22) * 1.4 + abs(i + .5) * .8)
    return W_WOOD_LIGHT if n > .55 else (W_WOOD_DARK if n < -.72 else W_WOOD)


def rope(i, f, u):
    return (W_ROPE_LIGHT, W_ROPE, W_ROPE_DARK)[(u * 2 + f + i) % 3]


def rope_round(i, f, u):
    return (W_ROPE_LIGHT, W_ROPE, W_ROPE_DARK)[(f * 2 + u + i) % 3]


def copper(i, f, u):
    return W_COPPER_LIGHT if (f + u) % 7 == 0 else W_COPPER


def grip(v, fn, w=3, low=-11, depth=6, cap=None):
    """The pistol grip around the origin, leaning back."""
    for u in range(low, 2):
        back = (1 - u) // 4
        for f in range(-4 - back, -4 - back + depth):
            for i in range(-w, w):
                corner = i in (-w, w - 1) and f in (-4 - back, -5 - back + depth)
                if not corner:
                    v[(i, -f, u)] = cap if cap is not None and u <= low + 1 else col(fn, i, f, u)


def trigger(v, guard, f0=3, f1=9, low=-5):
    bar(v, 1, f0, f1, low, low, guard)
    bar(v, 1, f1, f1, low, 0, guard)
    bar(v, 1, f0 + 2, f0 + 2, -3, 0, W_COPPER)


def rivets(v, points, sides=(-1, 1)):
    for f, u in points:
        tint(v, W_COPPER_LIGHT, f, f, u, u, sides)


def lighthouse(v, f, u, high=5):
    """The mark of the smith on both sides: a lighthouse of 3 wide."""
    rows = (W_LAMP, W_WHITE, W_RED, W_WHITE, W_RED)[:high]
    for n, c in enumerate(rows):
        half = 0 if n == 0 else 1
        tint(v, c, f - half, f + half, u + high - 1 - n, u + high - 1 - n)


def magazine(v, f0, f1, u0, low, fn, curve=0.0, w=2, foot=None):
    """Goes down from u0 to low and bends forwards."""
    for n, u in enumerate(range(u0, low - 1, -1)):
        shift = round(curve * n * n / 10)
        bar(v, w, f0 + shift, f1 + shift, u, u, foot if foot is not None and u <= low + 1 else fn)


def ribbed(light, mid, dark, step=3):
    return lambda i, f, u: dark if f % step == 0 else (light if u > 0 else mid)


def stock(v, back, front, fn, w=2, high=(5, 4), low=(-1, -8), plate=None):
    """A shoulder stock: gets deeper to the back."""
    for f in range(back, front + 1):
        t = (front - f) / (front - back)
        u1, u0 = round(high[0] + (high[1] - high[0]) * t), round(low[0] + (low[1] - low[0]) * t)
        bar(v, w, f, f, u0, u1, plate if plate is not None and f < back + 2 else fn, 2)


def done(v, muzzle_f, cu, **parts):
    print("# muzzle v3(0, %.2f, %.2f)" % (cu * VOXEL, -(muzzle_f + 1) * VOXEL))
    result = {"Body": (v, (0, 0, 0))}
    result.update(parts)
    return result


# --- The weapons -----------------------------------------------------------------------------------
def pistol():
    v = {}
    grip(v, rope, cap=W_COPPER)
    bar(v, 3, -5, 14, 0, 2, black(0, 2))
    trigger(v, W_BLACK)
    bar(v, 3, -6, 18, 3, 7, steel(3, 7), 1)
    for f in range(-5, 0, 2):
        tint(v, W_STEEL_DARK, f, f, 3, 6)
    bar(v, 1, 5, 9, 7, 7, W_COPPER, ci=-1)  # chamber
    rod(v, 19, 21, 5, 1.6, copper)
    bore(v, 21, 5, 1)
    for i in (-2, 1):
        v[(i, 5, 8)] = W_BLACK
        v[(i, 4, 8)] = W_BLACK
    v[(-1, -17, 8)] = v[(0, -17, 8)] = W_COPPER_LIGHT
    tint(v, TIER, 5, 18, 4, 5)
    top(v, TIER, 11, 15)
    lighthouse(v, 2, 3, 4)
    rivets(v, [(-3, 1), (12, 1)])
    return done(v, 21, 5)


def revolver():
    v = {}
    grip(v, wood, cap=W_COPPER, depth=7)
    bar(v, 2, -5, 10, 0, 7, steel(0, 7), 1)
    trigger(v, W_COPPER)
    bar(v, 1, -8, -5, 5, 7, W_STEEL_DARK)  # hammer
    bar(v, 1, -8, -7, 8, 8, W_STEEL_LIGHT)

    def drum(i, f, u):
        a = math.degrees(math.atan2(u + .5 - 4, i + .5)) % 60
        return W_COPPER_DARK if 22 < a < 38 and f > 3 else copper(i, f, u)
    rod(v, 1, 9, 4, 4.6, drum)
    rod(v, 5, 6, 4, 4.7, lambda i, f, u: TIER)
    rod(v, 10, 27, 6, 2.1, steel(4, 7))
    bar(v, 1, 10, 24, 1, 4, W_STEEL_DARK)
    bar(v, 1, 2, 27, 8, 8, W_BLACK)
    top(v, TIER, 11, 23)
    tint(v, TIER, 12, 24, 2, 2)
    bar(v, 1, 25, 26, 9, 9, W_COPPER_LIGHT)
    rod(v, 26, 27, 6, 2.6, copper)
    bore(v, 27, 6, 1.5, 3)
    lighthouse(v, -2, 1)
    return done(v, 27, 6)


def compact_smg():
    v = {}
    grip(v, rope, low=-10)
    magazine(v, -6, -2, -11, -20, black(-20, -11), foot=W_COPPER)
    bar(v, 3, -9, 15, 1, 8, black(1, 8), 1)
    bar(v, 3, -9, 15, 1, 2, W_STEEL_DARK)
    trigger(v, W_BLACK)
    for f in range(-20, -9):  # wire stock
        for i in (-3, 2):
            v[(i, -f, 5)] = W_STEEL
    bar(v, 3, -21, -20, -3, 6, W_STEEL_DARK)
    bar(v, 2, -21, -20, -1, 3, W_STEEL)
    rod(v, 16, 18, 5, 2.4, copper)
    rod(v, 19, 23, 5, 1.6, steel(3, 6))
    bore(v, 23, 5, 1)
    bar(v, 1, 5, 7, 9, 9, W_COPPER)  # cocking handle
    bar(v, 1, 13, 13, 9, 9, W_STEEL_LIGHT)
    for i in (-2, 1):
        v[(i, 7, 9)] = W_STEEL_LIGHT
    for f in range(9, 15, 2):
        tint(v, W_HOLE, f, f, 6, 6)
    tint(v, TIER, -3, 14, 4, 4)
    top(v, TIER, -4, 3)
    lighthouse(v, -6, 3, 4)
    rivets(v, [(-8, 1), (0, 1), (8, 1), (14, 1)])
    return done(v, 23, 5)


def heavy_smg():
    v = {}
    grip(v, black(-11, 1))
    bar(v, 3, -6, 17, 0, 6, black(0, 6), 1)
    bar(v, 3, -6, 17, 0, 1, W_STEEL_DARK)
    trigger(v, W_BLACK)
    bar(v, 4, 18, 33, 0, 5, ribbed(W_BLACK_LIGHT, W_BLACK, W_BLACK_DARK, 4), 2)
    rod(v, 4, 33, 7.5, 1.5, steel(6, 8))
    rod(v, 31, 33, 7.5, 2, copper)
    magazine(v, 10, 14, -1, -16, ribbed(W_STEEL, W_STEEL, W_STEEL_DARK, 2), curve=.22, foot=W_COPPER)
    rod(v, 34, 40, 3, 1.6, steel(1, 4))
    rod(v, 38, 40, 3, 2.1, copper)
    bore(v, 40, 3, 1)
    stock(v, -24, -7, black(-8, 5), plate=W_COPPER_DARK, low=(0, -8))
    for f in range(-19, -11):  # a hole in the stock
        bar(v, 2, f, f, -2 + (f < -14) * -1, 1, W_BLACK)
        for u in range(-2, 1):
            for i in range(-2, 2):
                v.pop((i, -f, u), None)
    bar(v, 2, -4, -2, 7, 8, W_STEEL_DARK)  # rear sight
    for i in (-2, 1):
        v[(i, 3, 9)] = W_STEEL_LIGHT
    for i in (-2, 1):
        v[(i, -30, 9)] = W_STEEL_LIGHT
    tint(v, TIER, -2, 16, 4, 4)
    tint(v, TIER, 20, 31, 3, 3)
    top(v, TIER, 8, 28)
    lighthouse(v, -4, 1)
    rivets(v, [(1, 0), (8, 0), (16, 0)])
    return done(v, 40, 3)


def pump_shotgun():
    v = {}
    grip(v, wood, depth=7, low=-9)
    stock(v, -32, -5, wood, w=3, plate=W_BLACK, low=(-2, -10))
    for f in range(-22, -15):  # rope around the stock
        for (i, j, u) in [p for p in v if p[1] == -f]:
            v[(i, j, u)] = rope_round(i, f, u)
    bar(v, 3, -7, 14, -1, 8, steel(-1, 8), 1)
    trigger(v, W_BLACK, low=-6)
    rod(v, 15, 48, 6, 1.9, steel(4, 7))
    rod(v, 15, 44, 2, 1.8, black(0, 3))
    for f in (17, 43):
        rod(v, f, f + 1, 6, 2.4, copper)
        rod(v, f, f + 1, 2, 2.4, copper)
    bar(v, 4, 20, 34, -1, 4, lambda i, f, u: W_WOOD_DARK if f % 3 == 0 else wood(i, f, u), 2)
    bar(v, 1, 46, 46, 8, 8, W_COPPER_LIGHT)
    bore(v, 48, 6, 1.5, 4)
    for n in range(4):  # spare shells on the left
        bar(v, 1, -3 + n * 4, -1 + n * 4, 1, 5, W_RED, ci=4)
        bar(v, 1, -3 + n * 4, -1 + n * 4, 0, 1, W_COPPER_LIGHT, ci=4)
    tint(v, W_HOLE, 2, 9, 4, 6, (-1,))
    tint(v, TIER, -5, 13, 7, 7)
    top(v, TIER, -5, 12)
    top(v, TIER, 22, 40)
    tint(v, TIER, 21, 33, 2, 2)
    lighthouse(v, -5, 0)
    return done(v, 48, 6)


def grenade_launcher():
    v = {}
    grip(v, wood, depth=7, low=-9, cap=W_COPPER_DARK)
    stock(v, -30, -5, wood, w=3, plate=W_COPPER_DARK, low=(-2, -10))
    for f in range(-14, -9):
        for (i, j, u) in [p for p in v if p[1] == -f]:
            v[(i, j, u)] = rope_round(i, f, u)
    bar(v, 3, -6, 8, -1, 7, steel(-1, 7), 1)
    trigger(v, W_COPPER, low=-6)
    rod(v, 8, 31, 4, 4.7, copper)
    for f in (8, 19, 30):
        rod(v, f, f + 1, 4, 5.1, W_STEEL_DARK)
    for f in (12, 25):
        rod(v, f, f + 1, 4, 4.9, TIER)
    bore(v, 31, 4, 3.6, 6)
    bar(v, 3, 10, 23, -4, -1, wood, 2)
    for f in (10, 23):
        bar(v, 3, f, f, -4, -1, W_COPPER_DARK, 2)
    bar(v, 1, 6, 6, 8, 9, W_STEEL_LIGHT)
    for i in (-2, 1):
        v[(i, -6, 9)] = W_STEEL_LIGHT
    bar(v, 1, 30, 30, 9, 9, W_LAMP)
    tint(v, TIER, -4, 6, 6, 6)
    top(v, TIER, -5, 3)
    lighthouse(v, 0, 0)
    rivets(v, [(-4, 0), (-4, 4), (5, 0), (5, 4)])
    return done(v, 31, 4)


def storm_rifle():
    v = {}
    grip(v, wood, depth=6)
    stock(v, -32, -7, wood, plate=W_STEEL_DARK, high=(5, 2), low=(0, -8))
    bar(v, 3, -7, 17, 0, 5, steel(0, 5))
    bar(v, 3, -7, 14, 6, 7, lambda i, f, u: W_STEEL_DARK if f % 4 == 0 else W_STEEL, 1)
    trigger(v, W_STEEL_DARK)
    magazine(v, 8, 13, -1, -17, ribbed(W_STEEL, W_STEEL_DARK, W_BLACK, 3), curve=.32, foot=W_COPPER_DARK)
    bar(v, 3, 18, 31, 0, 4, wood, 2)
    bar(v, 2, 18, 30, 5, 8, lambda i, f, u: W_HOLE if u == 7 and f % 4 == 1 and i in (-2, 1) else wood(i, f, u), 1)
    for f in (18, 31):
        bar(v, 3, f, f, 0, 5, W_COPPER, 2)
    rod(v, 31, 45, 3.5, 1.6, black(2, 4))
    rod(v, 31, 37, 7, 1.2, W_STEEL)
    bar(v, 1, 38, 39, 2, 9, W_BLACK)  # front sight
    v[(-1, -38, 9)] = v[(0, -38, 9)] = W_LAMP
    rod(v, 42, 45, 3.5, 2.1, copper)
    bore(v, 45, 3.5, 1)
    bar(v, 2, 13, 15, 8, 8, W_BLACK)  # rear sight
    for i in (-2, 1):
        v[(i, -13, 9)] = W_BLACK
    bar(v, 1, 5, 7, 4, 4, W_COPPER_LIGHT, ci=-4)  # cocking handle
    tint(v, TIER, -1, 17, 3, 3)
    tint(v, TIER, 20, 29, 2, 2)
    top(v, TIER, -6, 11)
    lighthouse(v, -4, 0)
    rivets(v, [(1, 1), (6, 1), (15, 1)])
    return done(v, 45, 3.5)


def service_rifle():
    v = {}
    grip(v, black(-11, 1))
    rod(v, -24, -8, 4, 1.7, steel(2, 5))
    stock(v, -27, -14, black(-7, 6), plate=W_COPPER_DARK, high=(6, 5), low=(1, -7))
    bar(v, 3, -8, 15, 0, 7, black(0, 7), 1)
    trigger(v, W_BLACK)
    for f in (-5, 9):  # carry handle
        bar(v, 1, f, f + 1, 8, 8, W_STEEL_DARK)
    bar(v, 1, -6, 11, 9, 9, W_STEEL)
    magazine(v, 8, 13, -1, -15, ribbed(W_STEEL_LIGHT, W_STEEL, W_STEEL_DARK, 2), curve=.12, foot=W_COPPER)
    rod(v, 16, 31, 3.5, 3.9, lambda i, f, u: W_BLACK_DARK if f % 3 == 0 else W_BLACK_LIGHT if u > 4 else W_BLACK)
    for f in (16, 31):
        rod(v, f, f, 3.5, 4.2, copper)
    rod(v, 32, 43, 3.5, 1.6, steel(2, 4))
    for n in range(4):  # front sight post
        bar(v, 1, 33 + n // 2, 36 - n // 2, 5 + n, 5 + n, W_BLACK)
    v[(-1, -34, 9)] = v[(0, -34, 9)] = W_LAMP
    rod(v, 40, 43, 3.5, 2.1, W_STEEL_DARK)
    bore(v, 43, 3.5, 1)
    for f in range(24, 28):  # rope around the hand guard
        rod(v, f, f, 3.5, 4.2, rope_round)
    tint(v, TIER, -1, 14, 5, 5)
    tint(v, TIER, 17, 23, 3, 3)
    top(v, TIER, -5, 10)
    tint(v, W_HOLE, 4, 8, 3, 3, (-1,))
    lighthouse(v, -5, 1)
    rivets(v, [(0, 1), (6, 1), (14, 1)])
    return done(v, 43, 3.5)


def battle_rifle():
    v = {}
    sand = lambda i, f, u: W_SAND_LIGHT if u > 6 else W_SAND
    grip(v, black(-11, 1))
    stock(v, -28, -8, lambda i, f, u: W_SAND_DARK if u < 0 else W_SAND, w=3, plate=W_BLACK, high=(6, 7), low=(0, -7))
    bar(v, 3, -17, -15, -6, 6, W_SAND_DARK, 2)
    bar(v, 3, -8, 28, 3, 7, sand, 1)
    bar(v, 3, -7, 16, -1, 2, lambda i, f, u: W_SAND_DARK if u == -1 else W_SAND)
    trigger(v, W_BLACK, low=-6)
    bar(v, 1, -7, 28, 8, 8, lambda i, f, u: W_BLACK if f % 2 else W_STEEL_DARK)  # rail
    magazine(v, 7, 14, -2, -16, ribbed(W_BLACK_LIGHT, W_BLACK, W_BLACK_DARK, 2), curve=.1, foot=W_COPPER)
    bar(v, 3, 17, 28, 0, 2, black(0, 2), 2)
    bar(v, 1, 21, 23, -9, -1, rope)  # fore grip
    bar(v, 1, 20, 24, -10, -10, W_COPPER)
    rod(v, 29, 42, 4.5, 1.8, black(3, 5))
    rod(v, 37, 42, 4.5, 2.3, lambda i, f, u: W_HOLE if f % 2 and u in (4, 5) and abs(i + .5) > 1.4 else W_STEEL_DARK)
    bore(v, 42, 4.5, 1)
    for f in (-4, 26):
        for i in (-2, 1):
            v[(i, -f, 9)] = v[(i, -f, 8)] = W_BLACK
    for f in range(18, 27, 3):
        tint(v, W_HOLE, f, f + 1, 5, 5)
    bar(v, 1, 10, 12, 5, 5, W_COPPER_LIGHT, ci=4)
    tint(v, TIER, 0, 9, 4, 4)
    tint(v, TIER, 14, 28, 3, 3)
    tint(v, TIER, -26, -19, 2, 2)
    top(v, TIER, 0, 20)
    lighthouse(v, -5, 2)
    rivets(v, [(-4, 0), (3, 0), (15, 0), (12, 6)])
    return done(v, 42, 4.5)


def sniper_rifle():
    v = {}
    green = lambda i, f, u: (W_GREEN_LIGHT, W_GREEN, W_GREEN, W_GREEN_DARK)[int(2 + 1.9 * math.sin(f * .45 + u * .6) * math.cos(u * .5 - f * .2 + 1)) % 4]
    grip(v, green, depth=7)
    stock(v, -34, -6, green, w=3, plate=W_BLACK, high=(4, 5), low=(-1, -9))
    for f in range(-16, -10):  # thumb hole
        for u in range(-4, 1):
            for i in range(-3, 3):
                v.pop((i, -f, u), None)
    for f in range(-28, -20):  # cheek rest of rope
        bar(v, 3, f, f, 4, 7, rope_round, 1)
    bar(v, 3, -7, 30, -1, 3, green, 2)
    bar(v, 3, -7, 19, 4, 6, black(4, 6), 1)
    trigger(v, W_BLACK, low=-6)
    magazine(v, 8, 15, -2, -8, black(-8, -2), foot=W_COPPER)
    rod(v, 20, 57, 4, 1.8, steel(2, 5))
    for f in range(31, 50, 4):
        rod(v, f, f, 4, 2.1, W_STEEL_DARK)
    rod(v, 52, 57, 4, 2.6, lambda i, f, u: W_HOLE if f in (53, 55) and abs(i + .5) > 1.4 else copper(i, f, u))
    bore(v, 57, 4, 1.2)
    rod(v, -6, 18, 11, 2.2, black(9, 12))  # scope
    rod(v, -7, -3, 11, 3.1, W_BLACK)
    rod(v, 13, 20, 11, 3.6, W_BLACK)
    for f in (-3, 13):
        rod(v, f, f, 11, 3.6 if f > 0 else 3.1, copper)
    rod(v, 20, 20, 11, 2.7, lambda i, f, u: W_GLASS_LIGHT if i + u > 12 else W_GLASS)
    rod(v, -7, -7, 11, 2.2, lambda i, f, u: W_GLASS_LIGHT if i + u > 12 else W_GLASS)
    bar(v, 1, 4, 6, 13, 14, W_COPPER)
    for f in (0, 10):
        bar(v, 2, f, f + 1, 7, 10, W_STEEL_DARK)
        rod(v, f, f + 1, 11, 2.6, W_STEEL)
    for i in (-3, 2):  # folded legs
        for f in range(24, 44):
            v[(i, -f, -1 - (f > 30))] = v[(i, -f, -2 - (f > 30))] = W_STEEL_DARK
    tint(v, TIER, 0, 18, 5, 5)
    tint(v, TIER, -6, 28, 1, 1)
    rod(v, 7, 8, 11, 2.5, TIER)
    rod(v, 50, 51, 4, 2.3, TIER)
    rivets(v, [(-5, 5), (20, 3), (29, 3), (14, -1)])
    lighthouse(v, -3, -1, 4)
    for n in range(4):  # bolt on the right
        v[(-4 - n, 2, 4 - n // 2)] = v[(-4 - n, 1, 4 - n // 2)] = W_STEEL_LIGHT
    bar(v, 1, -3, -1, 1, 3, W_COPPER_LIGHT, ci=-8)
    return done(v, 57, 4)


def light_machine_gun():
    v = {}
    grip(v, rope)
    stock(v, -28, -5, black(-8, 5), w=3, plate=W_COPPER_DARK, low=(-2, -8))
    bar(v, 4, -6, 22, -2, 6, steel(-2, 6))
    bar(v, 4, -4, 18, 7, 8, lambda i, f, u: W_BLACK if f % 5 else W_BLACK_DARK, 1)
    trigger(v, W_BLACK, low=-7)
    for f in range(8, 19):  # ammunition box, a little to the left
        for u in range(-13, -2):
            for i in range(-3, 7):
                rim = u in (-13, -3) or i in (-3, 6) and f in (8, 18)
                v[(i, -f, u)] = W_GREEN_DARK if rim else (W_GREEN_LIGHT if u > -6 else W_GREEN)
    bar(v, 1, 12, 14, -9, -6, W_COPPER_LIGHT, ci=7)
    for n, (i, u) in enumerate(((6, -2), (6, -1), (6, 0), (6, 1), (5, 2), (5, 3), (4, 4))):  # the belt
        for f in range(9, 18):
            v[(i, -f, u)] = W_COPPER_LIGHT if n % 2 == 0 and f < 15 else (W_COPPER if n % 2 == 0 else W_BLACK)
    rod(v, 23, 36, 3, 2.9, lambda i, f, u: W_HOLE if f % 4 == 1 and abs(i + .5) > 1.5 else W_STEEL_DARK)
    rod(v, 37, 47, 3, 1.8, black(1, 4))
    rod(v, 44, 47, 3, 2.5, copper)
    bore(v, 47, 3, 1.3)
    rod(v, 35, 37, 3, 3.2, copper)
    for i in (-4, 3):  # folded legs
        for f in range(22, 42):
            v[(i, -f, -1)] = v[(i, -f, 0)] = W_STEEL
        bar(v, 1, 20, 22, -1, 0, W_COPPER_DARK, ci=i + (1 if i > 0 else 0))
    bar(v, 1, 20, 21, 7, 8, W_STEEL_DARK, ci=-2)  # carry handle
    bar(v, 1, 29, 30, 5, 8, W_STEEL_DARK, ci=-2)
    bar(v, 1, 20, 30, 9, 9, rope_round, ci=-2)
    bar(v, 1, 41, 41, 5, 8, W_BLACK)
    tint(v, TIER, -3, 8, 5, 5)
    tint(v, TIER, -3, 21, 5, 5, (-1,))
    top(v, TIER, -3, 17, 1)
    tint(v, TIER, -4, 7, 0, 0)
    rod(v, 40, 40, 3, 2.3, TIER)
    lighthouse(v, -4, 0, 4)
    rivets(v, [(0, -2), (6, -2), (20, -2)])
    return done(v, 47, 3)


def minigun():
    v = {}
    cu = 2.5
    grip(v, rope, low=-12)
    rod(v, -14, -9, cu, 5.2, black(-3, 7))
    rod(v, -15, -14, cu, 3.4, copper)
    rod(v, -9, 12, cu, 6.7, lambda i, f, u: W_BLACK_LIGHT if u > 6 else W_BLACK)
    for f in (-9, 11):
        rod(v, f, f + 1, cu, 7, copper)
    for a in range(0, 360, 45):  # rivets on the rear ring
        v[(math.floor(6 * math.cos(math.radians(a + 22))), 9, math.floor(cu + 6 * math.sin(math.radians(a + 22))))] = W_COPPER_LIGHT
    for f in range(-5, 9):  # cooling slits
        if f % 3 == 0:
            for (i, j, u) in [p for p in v if p[1] == -f and p[2] in (4, 5, 6)]:
                if abs(i + .5) > 4:
                    v[(i, j, u)] = W_HOLE
    bar(v, 1, -5, 6, 9, 9, TIER)
    tint(v, TIER, -7, 9, 2, 3)
    tint(v, TIER, -7, 9, -1, -1)
    for f in range(-2, 7):  # feed on the left
        for u in range(-7, 0):
            for i in range(5, 10):
                v[(i, -f, u)] = W_GREEN if 0 < f < 5 else W_GREEN_DARK
    for n in range(7):
        for f in range(-1, 6):
            v[(9 - n // 3, -f, n)] = W_COPPER_LIGHT if n % 2 else W_BLACK
            v[(8 - n // 3, -f, n)] = W_COPPER
    bar(v, 2, -13, -13, 7, 7, W_LAMP)
    barrels = {}
    rod(barrels, 13, 38, cu, 1.6, W_STEEL_DARK)
    for n in range(6):
        a = math.radians(30 + n * 60)
        ci, cb = 4 * math.cos(a), cu + 4 * math.sin(a)
        rod(barrels, 13, 42, cb, 1.35, lambda i, f, u: W_STEEL_LIGHT if f > 39 else W_STEEL, ci)
        for p in [(math.floor(ci), -42, math.floor(cb)), (math.floor(ci), -41, math.floor(cb))]:
            barrels[p] = W_HOLE
    for f in (21, 36):
        rod(barrels, f, f + 1, cu, 5.8, copper)
        rod(barrels, f, f + 1, cu, 4.6, W_STEEL_DARK)
    rod(barrels, 28, 29, cu, 5.6, TIER)
    return done(v, 42, cu, Barrels=(barrels, (0, 0, cu)))


# --- The hands of the keeper: leather gloves without finger tips, sleeves of his blue coat ---------
def glove(i, f, u):
    return W_LEATHER_LIGHT if (i * 3 + f * 5 + u * 7) % 11 == 0 else W_LEATHER


def sleeve_shape(length):
    """Runs back from the wrist (0, 0, 0)."""
    v = {}
    bar(v, 5, -3, 0, -5, 4, lambda i, f, u: W_CUFF if f > -3 else W_GOLD, 2)
    for f in range(-length, -3):
        fold = (f * 3 + length) % 17 < 2
        bar(v, 5, f, f, -5, 4, lambda i, f, u: W_COAT_DARK if fold or u < -3 else (W_COAT_LIGHT if u == 4 else W_COAT), 2)
    for f in (-8, -12):  # buttons
        v[(4, -f, 1)] = v[(-5, -f, 1)] = W_GOLD
    return v


def hands():
    right = {}
    for u in range(-9, 2):  # a fist around the grip, leaning back with it
        back = (1 - u) // 4
        for f in range(-7 - back, 4 - back):
            for i in range(-5, 5):
                front = f > -1 - back
                if i in (-5, 4) and f in (-7 - back, 3 - back):
                    continue
                if front and u % 3 == 0:
                    right[(i, -f, u)] = W_SKIN_DARK  # between the fingers
                else:
                    right[(i, -f, u)] = W_SKIN if front else glove(i, f, u)
    for f in range(-6, 6):  # thumb along the left side
        for u in (0, 1, 2):
            right[(4, -f, u)] = right[(3, -f, u)] = W_SKIN if f > 0 else W_LEATHER
    bar(right, 5, -10, -7, -7, 1, W_LEATHER_DARK, 2)

    left = {}  # an open hand from below; its palm is at u = 0
    bar(left, 5, -5, 5, -4, -1, glove, 2)
    for n, f in enumerate((-4, -1, 2, 5)):
        for i, high in ((-6, 3), (5, 2)):
            if i > 0 and n > 1:
                continue  # only the thumb on the left
            for u in range(-3, high + 1):
                left[(i, -f, u)] = left[(i, -f + 1, u)] = W_SKIN if u > -1 else W_LEATHER
                if u == high:
                    left[(i, -f, u)] = left[(i, -f + 1, u)] = W_SKIN_LIGHT
    bar(left, 4, -9, -6, -5, -1, W_LEATHER_DARK, 2)
    return {"RightHand": (right, (0, 0, 0)), "RightSleeve": (sleeve_shape(34), (0, 0, 0)),
            "LeftHand": (left, (0, 0, 0)), "LeftSleeve": (sleeve_shape(46), (0, 0, 0))}


ROLES = [("Pistol", pistol, VOXEL), ("Revolver", revolver, VOXEL), ("CompactSMG", compact_smg, VOXEL), ("HeavySMG", heavy_smg, VOXEL),
         ("PumpShotgun", pump_shotgun, VOXEL), ("GrenadeLauncher", grenade_launcher, VOXEL), ("StormRifle", storm_rifle, VOXEL),
         ("ServiceRifle", service_rifle, VOXEL), ("BattleRifle", battle_rifle, VOXEL), ("SniperRifle", sniper_rifle, VOXEL),
         ("LightMachineGun", light_machine_gun, VOXEL), ("Minigun", minigun, VOXEL), ("Hands", hands, VOXEL)]
