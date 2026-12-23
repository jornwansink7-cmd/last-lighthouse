# The lobby island: the Kraaienmarkt (upgrade 8, in place of the old garden). A market stall full of
# shiny parts with the crow trader on a perch on the counter (lobby/client/CrowTrader), and the
# collapsed stall before it is restored. Same colours as IslandC, so ISLAND_B_TEXTURE fits.
# Front is -Y (towards the square), Roblox x = -i, a model stands on its lowest voxel.
import math

import voxel_kit as kit
from island_shapes_a import old_wood, patches, tube, wave, weeds
from island_shapes_b import crate, hanging_lantern, make_old, ring
from voxel_kit import box, ellipsoid, hang

globals().update(kit.COLORS)

FINE = 0.3
CROW = 0.1
ORIGIN = (0, 0, 0)

PERCH_TOP = 18  # the crow stands on k 19 of the stall (5.7 studs); LobbyModels.crow.offset follows this


def parts(**named):
    return {name: ({p: c for p, c in vox.items() if p[2] >= 0}, ORIGIN) for name, vox in named.items()}


def planks(i, j, k):
    return SM_TIMBER_DARK if k % 4 == 0 else (SM_TIMBER_LIGHT if (i // 3 + j) % 5 == 0 else SM_TIMBER)


def pavement(i, j, k):
    if (i + j // 4 * 2) % 6 == 0 or j % 4 == 0:
        return SM_STONE_DARK
    return SM_STONE_LIGHT if (i // 3 + j // 4) % 3 == 0 else SM_STONE


def stripes(i, j, k):
    return IL_RED if (i + 40) // 4 % 2 else IL_WHITE


def awning_k(j):
    return 31 + round((j + 17) * 5 / 28)


def gear(vox, i, j, k, r, c=SM_BRASS):
    """A cog lying on its side."""
    for n in range(20):
        a = n * math.tau / 20
        rr = r + (.8 if n % 2 else 0)
        vox[(round(i + math.cos(a) * rr), round(j + math.sin(a) * rr), k)] = c
    vox[(i, j, k)] = SM_IRON_DARK


def stall_frame(vox):
    for i in (-17, 15):  # four posts
        for j in (-14, 8):
            box(vox, i, i + 1, j, j + 1, 1, awning_k(j) - 1, SM_TIMBER_DARK)
    box(vox, -16, 15, -12, -9, 1, 10, planks)  # the counter, its front in stripes
    box(vox, -15, 14, -13, -13, 2, 9, stripes)
    box(vox, -17, 16, -14, -8, 11, 11, SM_TIMBER_LIGHT)
    box(vox, -16, 15, 9, 9, 1, 30, planks)  # back wall
    for k in (9, 16, 23):  # shelves
        box(vox, -15, 14, 6, 8, k, k, SM_TIMBER_LIGHT)


def awning():
    cloth = {}
    for j in range(-17, 11):
        box(cloth, -19, 18, j, j, awning_k(j), awning_k(j), stripes)
    for i in range(-19, 19):  # scalloped hem
        cloth[(i, -18, 30)] = stripes(i, 0, 0)
        if i % 4 in (1, 2):
            cloth[(i, -18, 29)] = stripes(i, 0, 0)
    return cloth


def goods():
    vox = {}
    for n, (i, r) in enumerate(((-12, 2), (-6, 1.4), (8, 2.4), (13, 1.2))):  # cogs on the counter
        gear(vox, i, -11, 12 + n % 2, r, SM_BRASS if n % 2 == 0 else SM_COPPER)
    tube(vox, [(4, -12, 13, 1), (10, -9, 13.5, 1)], lambda i, j, k: SM_BRASS)  # a spyglass
    box(vox, 9, 10, -10, -9, 13, 14, IB_GLASS)
    box(vox, -10, -8, -12, -10, 12, 12, SM_BRASS)  # a heap of coins
    box(vox, -9, -9, -11, -11, 13, 13, SM_BRASS)
    # scales: the trader weighs your parts
    box(vox, 3, 3, -9, -9, 12, 19, SM_IRON_DARK)
    box(vox, -1, 7, -9, -9, 19, 19, SM_IRON_DARK)
    for i in (-1, 7):
        hang(vox, i, -9, 18, 3, SM_IRON)
        box(vox, i - 1, i + 1, -10, -8, 15, 15, SM_BRASS)
    # on the shelves: jars that glow, lamps, a sight and a coil of wire
    jars = (IC_DIAL_GLOW, SM_EMBER_GLOW, IB_GLASS, IL_LANTERN_GLOW)
    for n, k in enumerate((10, 17, 24)):
        for m, i in enumerate(range(-13, 13, 5)):
            kind = (n * 3 + m) % 4
            if kind == 0:
                box(vox, i, i + 1, 6, 7, k, k + 2, jars[(n + m) % 4])
                box(vox, i, i + 1, 6, 7, k + 3, k + 3, SM_TIMBER_DARK)
            elif kind == 1:
                gear(vox, i + 1, 7, k, 1.2, SM_IRON_LIGHT)
            elif kind == 2:
                ring(vox, i + 1, 7, k + 2, 1.6, lambda n: SM_BRASS, axis="j")
            else:
                box(vox, i, i + 2, 6, 7, k, k + 1, SM_IRON)
                box(vox, i + 1, i + 1, 6, 6, k + 2, k + 2, SM_COPPER)
    # trinkets hanging from the front of the awning: keys, spoons and little bells
    for n, i in enumerate((-15, -10, -5, 5, 10, 15)):
        length = 3 + n % 3
        hang(vox, i, -17, 28, length, SM_IRON_DARK)
        c = (SM_BRASS, IL_WHITE, SM_COPPER)[n % 3]
        box(vox, i, i, -17, -17, 28 - length - 1, 28 - length, c)
    hanging_lantern(vox, -18, -16, 29)
    hanging_lantern(vox, 17, -16, 29)
    return vox


def perch():
    vox = {}
    box(vox, 0, 0, -10, -10, 12, PERCH_TOP - 1, SM_TIMBER_DARK)
    box(vox, -3, 3, -10, -10, PERCH_TOP, PERCH_TOP, SM_TIMBER)
    box(vox, -1, 1, -11, -9, 12, 12, SM_TIMBER_DARK)
    return vox


def nest():
    """On top of the awning, at the back: a nest of twigs full of stolen shiny things."""
    vox = {}
    top = awning_k(4) + 1
    twig = lambda i, j, k: (IL_DRY, SM_TIMBER_DARK, IL_DRY_LIGHT)[(i * 3 + j * 5 + k) % 3]
    ellipsoid(vox, (7, 3, top + 1.2), (5.5, 4.5, 2.2), twig, keep=lambda i, j, k: math.hypot(i + .5 - 7, j + .5 - 3) > 3 or k <= top)
    for n, (i, j) in enumerate(((6, 2), (8, 4), (7, 3), (5, 4))):
        vox[(i, j, top + 1)] = (SM_BRASS, IB_GLASS, SM_IRON_LIGHT, IL_RED)[n]
    return vox


def side():
    vox = {}
    crate(vox, 18, -7, 1, 5)
    crate(vox, 18, 0, 1, 5, SM_TIMBER, SM_TIMBER_DARK)
    crate(vox, 19, -5, 7, 4)
    for n in range(9):  # bolts and scrap on top of the crates
        vox[(19 + n % 3, -4 + n // 3, 12)] = (SM_IRON, SM_RUST, SM_IRON_LIGHT)[n % 3]
    # a heap of scrap: Schroot the players bring
    ellipsoid(vox, (-22, -2, 1), (4.5, 5, 3.6), lambda i, j, k: SM_RUST if wave(i, j, k) > .8 else (SM_IRON if (i + k) % 3 else SM_IRON_DARK))
    gear(vox, -22, -3, 4, 1.8, SM_IRON_LIGHT)
    tube(vox, [(-25, 1, 3, .8), (-19, 3, 6, .8)], lambda i, j, k: SM_RUST_LIGHT)
    # the sign: a crow and a cog
    box(vox, -21, -21, -19, -19, 1, 22, SM_TIMBER_DARK)
    box(vox, -27, -15, -20, -20, 15, 23, SM_TIMBER_LIGHT)
    for (i, k) in ((-25, 18), (-24, 18), (-24, 19), (-23, 19), (-23, 18), (-22, 18), (-24, 20), (-25, 20), (-26, 20)):
        vox[(i, -21, k)] = SM_COAL
    for n in range(12):
        a = n * math.tau / 12
        vox[(round(-18 + math.cos(a) * 1.8), -21, round(19 + math.sin(a) * 1.8))] = SM_BRASS
    return vox


def market_stall():
    ground, stall = {}, {}
    box(ground, -26, 23, -22, 12, 0, 0, pavement)
    stall_frame(stall)
    return parts(Ground=ground, Stall=stall, Awning=awning(), Goods=goods(), Perch=perch(), Nest=nest(), Side=side())


def market_stall_ruin():
    ground, stall, cloth, junk = {}, {}, {}, {}
    box(ground, -26, 23, -22, 12, 0, 0, lambda i, j, k: SM_MOSS if wave(i, j, 0, .7) > .6 else pavement(i, j, k))
    for p in [p for p in ground if wave(p[0], p[1], 2, .5) < -1.6]:
        del ground[p]
    full = {}
    stall_frame(full)
    for (i, j, k), c in full.items():
        if j >= 8 and k > 14 + (i * 7) % 6:  # the back wall fell half down
            continue
        if j < -12 and k > 6 and i % 7 in (2, 3):  # holes in the counter front
            continue
        if j <= -13 and i > 14 and k > 9:  # one front post broke off
            continue
        if j <= -13 and i < -15 and k > 18:
            continue
        stall[(i, j, k)] = c
    tube(stall, [(15, -13, 10, .9), (22, -12, 1, .9)], old_wood)  # the broken post lies on the ground
    # the awning tore off its front posts: it hangs from the back, lies on the counter and drapes to the ground
    def fallen(j):
        if j >= -8:
            return 12 + round((j + 8) * 9 / 18)
        return max(1, 12 - round((-8 - j) * 1.4))
    for j in range(-17, 11):
        for i in range(-19, 13 - (j + 17) // 5):
            if wave(i, j, 0, .8) < -1.7:
                continue
            cloth[(i, j, fallen(j))] = stripes(i, j, 0)
            if j < -8 and fallen(j) > 1 and fallen(j - 1) < fallen(j) - 1:
                for k in range(fallen(j - 1), fallen(j)):
                    cloth[(i, j, k)] = stripes(i, j, 0)
    # crates broken open, jars in pieces, weeds
    crate(junk, 18, -7, 1, 5)
    for p in [p for p in junk if p[2] > 3 and (p[0] + p[2]) % 3 == 0]:
        del junk[p]
    box(junk, 18, 23, 1, 4, 1, 1, old_wood)
    for n in range(10):
        junk[(-12 + n * 3, -14 - n % 3, 1)] = (IB_GLASS, SM_IRON_DARK)[n % 2]
    weeds(junk, 26, 24, 18)
    make_old(stall)
    make_old(cloth, moss=1.9)
    make_old(junk)
    for p, c in list(cloth.items()):
        if c == IL_WHITE:
            cloth[p] = IL_SHADE
    return parts(Ground=ground, Stall=stall, Awning=cloth, Junk=junk)


# --- The crow trader --------------------------------------------------------------------------------
def feathers(i, j, k):
    if (i * 2 + k) % 5 == 0:
        return SM_COAL_LIGHT
    return SM_COAL


def crow_trader():
    body = {}
    ellipsoid(body, (0, .5, 13), (5, 6, 7), feathers)
    for (i, j, k) in list(body):  # the waistcoat over his chest
        if j < -1 and 8 <= k <= 18 and -5 < i < 4:
            body[(i, j, k)] = IB_NAVY
    for k in (10, 13, 16):  # brass buttons on the front-most voxel
        j = min(j for (i, j, kk) in body if i == 0 and kk == k)
        body[(0, j, k)] = SM_BRASS
    for (i, j, k) in list(body):
        if j < -1 and k == 18 and abs(i) <= 4:
            body[(i, j, k)] = IB_NAVY_DARK
    for s in (-1, 1):  # legs and toes
        tube(body, [(2 * s, 0, 7, .8), (2 * s, -1, 1, .7)], lambda i, j, k: SM_IRON_DARK)
        for d in (-1, 0, 1):
            box(body, 2 * s + d, 2 * s + d, -4, -1, 0, 0, SM_IRON_DARK)
        box(body, 2 * s, 2 * s, 0, 1, 0, 0, SM_IRON_DARK)
    for d in range(-2, 3):  # a fanned tail
        tube(body, [(d * .6, 5, 9, 1.2), (d * 1.6, 12, 4, 1)], feathers)
    body[(-3, -5, 13)] = SM_BRASS  # the chain of his pocket watch
    body[(-2, -5, 14)] = SM_BRASS

    head = {}
    ellipsoid(head, (0, -2, 23), (4, 4.5, 4.2), feathers)
    beak = lambda i, j, k: SM_IRON if k > 22 else SM_IRON_DARK
    for n in range(7):  # a long, pointed beak
        w = 2 if n < 2 else (1 if n < 5 else 0)
        box(head, -w, w - 1 if w else 0, -7 - n, -7 - n, 22 - (1 if n < 4 else 0), 23 if n < 5 else 22, beak)
    # a monocle on his right eye (Roblox right = -i) and a little top hat with a red band
    for (i, k) in ((-3, 23), (-3, 24), (-3, 25), (-2, 26), (-1, 25), (-1, 24), (-1, 23), (-2, 22)):
        head[(i, -7, k)] = SM_BRASS
    hang(head, -3, -6, 22, 4, SM_BRASS)
    for k in range(26, 31):
        for i in range(-3, 3):
            for j in range(-5, 1):
                if math.hypot(i + .5, j + 2) <= 2.6:
                    head[(i, j, k)] = IL_RED if k == 27 else SM_COAL
    for i in range(-5, 5):
        for j in range(-7, 3):
            if math.hypot(i + .5, j + 2) <= 3.8:
                head[(i, j, 26)] = SM_COAL
    eyes = {(1, -6, 24): SM_EMBER_GLOW, (-2, -7, 24): SM_EMBER_GLOW}
    for p in eyes:
        head.pop(p, None)

    wings = {}
    for s, name in ((1, "LeftWing"), (-1, "RightWing")):
        wing = {}
        ellipsoid(wing, (5.2 * s, 1.5, 13), (1.4, 5, 6.5), feathers)
        for d in range(3):  # long feathers at the tips
            tube(wing, [(5.4 * s, 3 + d * 1.5, 9, .9), (5.8 * s, 5 + d * 2, 5, .8)], lambda i, j, k: SM_COAL_LIGHT)
        for p in wing:
            body.pop(p, None)
        wings[name] = (wing, (5 * s, 0, 18))
    result = {"Body": (body, (0, 0, 8)), "Head": (head, (0, -1, 19)), "Eyes": (eyes, (0, -1, 19))}
    result.update(wings)
    return result


ROLES = [("MarketStallRuin", market_stall_ruin, FINE), ("MarketStall", market_stall, FINE), ("CrowTrader", crow_trader, CROW)]
