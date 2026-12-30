# The Robux shop on the island: the shop boat at the beach, the otter who runs it (lobby/client/ShopBoat),
# the board with the names of supporters, and the pets that walk behind their owner (common/client/
# PetController). Same colours as IslandL, so its texture fits (Config/Finds.texture).
# Front is -Y, Roblox x = -i, a model stands on its lowest voxel.
import math

import voxel_kit as kit
from island_shapes_a import hull, rope, tube, wave
from island_shapes_b import crate, hanging_lantern, ring
from voxel_kit import box, ellipsoid, hang

globals().update(kit.COLORS)

BOAT = 0.4
BOARD = 0.3
FINE = 0.1
ORIGIN = (0, 0, 0)

DECK = 5  # top of the deck; the water comes to k 5
HEART = ("0110110", "1111111", "1111111", "0111110", "0011100", "0001000")


def still(**named):
    return {name: (vox, ORIGIN) for name, vox in named.items()}


def timber(i, j, k):
    return SM_TIMBER_LIGHT if (i + j * 2 + k * 3) % 11 == 0 else SM_TIMBER


def picture(vox, rows, i, j, k, c):
    """A flat drawing facing -Y; i, k = its top left (seen from the front i goes up to the right)."""
    for row, line in enumerate(rows):
        for col, on in enumerate(line):
            if on == "1":
                vox[(i + col, j, k - row)] = c


# --- The boat: its long side with the counter lies along the beach ------------------------------------
def shop_boat():
    def paint(i, j, k, edge):
        if edge:
            return SM_BRASS
        return SM_COPPER if k < 3 else (IL_WHITE if k == 7 else (IB_NAVY_DARK if k < 5 else IB_NAVY))
    long = hull(54, 24, 9, paint, 6)
    body = {(-j - 1, i, k): c for (i, j, k), c in long.items()}  # the bow points to +i
    for i in range(-26, 24):  # deck
        for j in range(-11, 11):
            if (i, j, DECK) not in body and (i, j, 1) in body:
                body[(i, j, DECK)] = SM_TIMBER_DARK if j % 4 == 0 else SM_TIMBER_LIGHT
    for n in range(5):  # tyres and buoys along the side
        i = -20 + n * 9
        ring(body, i, -13, 5, 2, lambda a, n=n: (IL_RED if a // 3 % 2 else IL_WHITE) if n % 2 else SM_COAL)
    house = {}
    box(house, -20, 11, -9, -6, DECK + 1, 14, lambda i, j, k: SM_TIMBER_DARK if k in (6, 14) else timber(i, j, k))  # counter
    box(house, -19, 10, -10, -10, 8, 12, lambda i, j, k: IL_RED if (i + 40) // 3 % 2 else IL_WHITE)
    box(house, -21, 12, -11, -5, 15, 15, SM_TIMBER_LIGHT)
    box(house, -20, 11, 8, 9, DECK + 1, 29, lambda i, j, k: SM_TIMBER_DARK if i % 6 == 0 else timber(i, j, k))  # back wall
    for i in (-21, 12):
        for j in (-10, 9):
            box(house, i, i, j, j, DECK + 1, 30, SM_TIMBER_DARK)
    for k in (14, 21):
        box(house, -18, 9, 5, 7, k, k, SM_TIMBER_LIGHT)
    box(house, -9, 0, -3, 4, DECK + 1, 9, lambda i, j, k: SM_TIMBER_DARK if i in (-9, 0) or k == 9 else timber(i, j, k))  # the otter stands on it
    cloth = {}
    for j in range(-15, 12):
        k = 30 + round((j + 15) * 6 / 26)
        box(cloth, -23, 14, j, j, k, k, lambda i, j, k: IL_RED if (i + 40) // 4 % 2 else IL_WHITE)
    for i in range(-23, 15):
        cloth[(i, -16, 29)] = IL_RED if (i + 40) // 4 % 2 else IL_WHITE
        if i % 4 in (1, 2):
            cloth[(i, -16, 28)] = cloth[(i, -16, 29)]
    goods = {}
    # Counter: a tank with a little kraken, a bucket with a crab, a present
    box(goods, -19, -13, -10, -6, 16, 21, FI_GLASS)
    box(goods, -19, -13, -10, -6, 16, 16, FI_SAND)
    box(goods, -19, -13, -10, -6, 22, 22, SM_BRASS)
    box(goods, -17, -15, -11, -11, 18, 20, FI_CAP)
    for i in (-18, -16, -14):
        goods[(i, -11, 17)] = FI_CAP_DARK
    goods[(-17, -11, 19)] = goods[(-15, -11, 19)] = IL_WHITE
    box(goods, 3, 6, -10, -7, 16, 19, lambda i, j, k: SM_IRON if k == 19 else SM_IRON_LIGHT)
    box(goods, 3, 6, -10, -7, 20, 21, FI_ORANGE)
    for i in (2, 7):
        box(goods, i, i, -10, -9, 21, 22, FI_ORANGE_DARK)
    goods[(4, -10, 22)] = goods[(5, -10, 22)] = SM_COAL
    box(goods, 9, 12, -9, -6, 16, 19, IL_BLUE)
    box(goods, 10, 11, -10, -5, 16, 20, IL_YELLOW)
    # Shelves: folded flags, tins and lamps in all colours
    tints = (IL_RED, IB_NAVY, FI_GOLD, IL_LEAF, IL_PURPLE, IB_ORANGE, IL_PINK, FI_WATER)
    for n, i in enumerate(range(-17, 9, 4)):
        box(goods, i, i + 2, 5, 7, 15, 17 + n % 2, tints[n % 8])
        box(goods, i, i + 2, 5, 7, 22, 23 + (n + 1) % 2 * 2, tints[(n + 3) % 8])
        goods[(i + 1, 5, 18 + n % 2)] = SM_BRASS
    # Fore deck: crates, barrels of rope and a mast with a string of flags to the awning
    crate(goods, 16, -4, DECK + 1, 4)
    crate(goods, 16, 2, DECK + 1, 4, SM_TIMBER, SM_TIMBER_DARK)
    crate(goods, 17, -1, DECK + 6, 3)
    mast = {}
    box(mast, 15, 16, 7, 8, DECK + 1, 52, timber)
    box(mast, 15, 16, 7, 8, 53, 53, SM_BRASS)
    for i in range(3, 15):  # a flag with a present on it
        for k in range(42, 51):
            mast[(i, 7 + (i // 3) % 2, k)] = IB_NAVY
    for i in range(6, 12):
        for k in range(44, 48):
            mast[(i, 6 + (i // 3) % 2, k)] = IL_YELLOW if i in (8, 9) else IL_RED
    for i in (7, 8, 9, 10):
        mast[(i, 6 + (i // 3) % 2, 48)] = IL_YELLOW
    tube(mast, [(15, 7, 40, .5), (-22, 7, 37, .5)], rope)
    for n in range(6):
        i = 10 - n * 6
        k = 40 - round((15 - i) * 3 / 37)
        for w in range(3):
            box(mast, i - 2 + w, i + 2 - w, 7, 7, k - 1 - w, k - 1 - w, tints[n])
    hanging_lantern(mast, -19, -13, 29)
    hanging_lantern(mast, 10, -13, 29)
    return still(Body=body, House=house, Awning=cloth, Goods=goods, Mast=mast)


# --- The board with names ------------------------------------------------------------------------------
def support_board():
    frame, sheet = {}, {}
    for i in (-14, 12):
        box(frame, i, i + 1, 0, 1, 0, 26, SM_TIMBER_DARK)
        box(frame, i - 1, i + 2, -1, 2, 0, 1, lambda i, j, k: SM_STONE if (i + j) % 2 else SM_STONE_LIGHT)
    box(frame, -12, 11, 0, 1, 5, 25, timber)
    for k in (5, 25):
        box(frame, -12, 11, -1, -1, k, k, SM_BRASS)
    for i in (-12, 11):
        box(frame, i, i, -1, -1, 5, 25, SM_BRASS)
    box(sheet, -11, 10, -1, -1, 6, 24, FI_PAPER)  # the names go here (SurfaceGui)
    for n in range(4):  # a little roof
        box(frame, -17 + n * 4, 16 - n * 4, -4 + n, 5 - n, 27 + n, 27 + n, IL_RED_DARK if n % 2 else IL_RED)
    heart = {}
    picture(heart, HEART, -4, -4, 36, IL_RED)
    picture(heart, HEART, -4, -3, 36, IL_RED_DARK)
    box(frame, -1, 0, -3, -2, 29, 31, SM_BRASS)
    for i in (-15, 14):
        box(frame, i, i, -3, 0, 22, 22, SM_IRON_DARK)
        hanging_lantern(frame, i, -3, 21)
    for n, i in enumerate((-10, -6, 5, 9)):  # flowers at its feet
        box(frame, i, i, -2, -2, 0, 1 + n % 2, IL_LEAF)
        frame[(i, -2, 2 + n % 2)] = (IL_YELLOW, IL_PINK, IL_WHITE, IL_PURPLE)[n]
    return still(Frame=frame, Sheet=sheet, Heart=heart)


# --- Shared bits of the animals --------------------------------------------------------------------------
def eye(vox, i, k, j=None, big=True):
    """An eye on the front-most voxels: dark with a white spark. i is the left column, seen on +i."""
    front = min(p[1] for p in vox if p[0] == i and p[2] == k) if j is None else j
    w = 1 if big else 0
    box(vox, i, i + w, front, front, k, k + 1 + w, SM_COAL)
    vox[(i + w, front, k + 1 + w)] = IL_WHITE


def scarf(vox, center, r, k, c, dark):
    """A scarf round a neck with its end hanging down in front."""
    ci, cj = center
    for i in range(math.floor(ci - r - 1), math.ceil(ci + r + 1)):
        for j in range(math.floor(cj - r - 1), math.ceil(cj + r + 1)):
            d = math.hypot(i + .5 - ci, j + .5 - cj)
            if r - 1.6 <= d <= r + .3:
                vox[(i, j, k)] = c
                vox[(i, j, k + 1)] = dark if (i + j) % 4 == 0 else c
    front = round(cj - r - .5)
    box(vox, 1, 2, front - 1, front - 1, k - 3, k, c)
    box(vox, 1, 2, front - 1, front - 1, k - 3, k - 3, dark)


def sailor_hat(vox, center, k):
    ci, cj = center
    for i in range(-5, 5):
        for j in range(-5, 5):
            d = math.hypot(i + .5, j + .5)
            if d < 3.6:
                vox[(i + ci, j + cj, k)] = IB_NAVY
                vox[(i + ci, j + cj, k + 1)] = IL_WHITE
            if d < 4.4:
                vox[(i + ci, j + cj, k + 2)] = IL_WHITE
            if d < 2.6:
                vox[(i + ci, j + cj, k + 3)] = IL_SHADE
    vox[(ci, cj - 4, k)] = SM_BRASS


# --- The otter ---------------------------------------------------------------------------------------------
def fur(i, j, k):
    return FI_LEATHER if wave(i, j, k) > 1 else (FI_LEATHER_DARK if wave(i, j, k) < -1.8 else FI_COAT)


def shop_otter():
    body = {}
    ellipsoid(body, (0, 0, 12), (6.5, 5.5, 12), fur)
    for (i, j, k) in list(body):  # a light belly under a striped shirt and a navy waistcoat
        if k > 5 and k < 20:
            body[(i, j, k)] = IB_NAVY if abs(i + .5) > 3 or j > 0 else (IL_WHITE if k // 2 % 2 else IL_BLUE)
        elif j < -1 and abs(i + .5) < 4:
            body[(i, j, k)] = FI_COAT_LIGHT
    for k in (8, 12, 16):
        for i in (-5, 4):
            q = [p[1] for p in body if p[0] == i and p[2] == k]
            if q:
                body[(i, min(q), k)] = SM_BRASS
    for s in (-1, 1):
        ellipsoid(body, (3.5 * s, -3, 1), (2.6, 4, 1.4), lambda i, j, k: FI_LEATHER_DARK)
    tube(body, [(0, 4, 3, 2.4), (0, 10, 2, 2), (3, 15, 2, 1.4)], fur)
    head = {}
    ellipsoid(head, (0, -1, 27), (7, 6, 5.6), fur)
    ellipsoid(head, (0, -5.5, 25.4), (4.4, 3, 2.8), lambda i, j, k: FI_COAT_LIGHT)
    box(head, -2, 1, -9, -8, 26, 27, SM_COAL)
    for s in (-1, 1):
        ellipsoid(head, (6.4 * s, 0, 30), (1.7, 1.2, 1.7), lambda i, j, k: FI_LEATHER_DARK)
    eye(head, 3, 28)
    eye(head, -5, 28)
    sailor_hat(head, (0, 0), 32)
    arms = {}
    for s, name in ((1, "LeftArm"), (-1, "RightArm")):
        arm = {}
        tube(arm, [(6.4 * s, 0, 18, 2), (8.4 * s, -3, 13, 1.8)], lambda i, j, k: IB_NAVY if k > 13 else fur(i, j, k))
        tube(arm, [(8.4 * s, -3, 13, 1.7), (6.4 * s, -8, 13, 1.7)], fur)
        arms[name] = (arm, (6 * s, 0, 18))
    present = arms["LeftArm"][0]  # he holds up a small present
    box(present, 4, 8, -12, -8, 15, 18, IL_RED)
    box(present, 6, 6, -12, -8, 15, 19, IL_YELLOW)
    return {"Body": (body, (0, 0, 2)), "Head": (head, (0, 0, 22)), **arms}


# --- The pets ------------------------------------------------------------------------------------------------
def pet_crab():
    shell = lambda i, j, k: FI_ORANGE_DARK if k < 4 or wave(i, j, k) < -1.5 else FI_ORANGE
    body = {}
    ellipsoid(body, (0, 0, 5.5), (7, 5, 3.6), shell)
    for i in (-4, 0, 3):
        for (a, j, k) in list(body):
            if a == i and j == 1 and k > 7:
                body[(a, j, k)] = FI_SAND
    for s in (-1, 1):  # eyes on stalks
        i = 2 if s > 0 else -4
        box(body, i, i + 1, -4, -3, 8, 10, FI_ORANGE)
        box(body, i, i + 1, -5, -3, 11, 13, IL_WHITE)
        box(body, i, i + 1, -5, -5, 11, 12, SM_COAL)
    box(body, -2, 1, -5, -5, 5, 5, FI_ORANGE_DARK)  # a smile
    body[(-3, -5, 6)] = body[(2, -5, 6)] = FI_ORANGE_DARK
    sailor_hat(body, (0, 1), 9)
    result = {"Body": (body, (0, 0, 5))}
    for s, side in ((1, "Left"), (-1, "Right")):
        legs, claw = {}, {}
        for n, j in enumerate((-2, 1, 4)):
            tube(legs, [(6 * s, j * .8, 5, 1), (9 * s, j * 1.2, 5, 1), (10.5 * s, j * 1.4, .5, 1)], lambda i, j, k: FI_ORANGE_DARK)
        legs = {p: c for p, c in legs.items() if p[2] >= 0}
        tube(claw, [(6 * s, -3, 5, 1), (9 * s, -6, 6, 1)], shell)
        ellipsoid(claw, (9.5 * s, -8.5, 7.5), (2.4, 3.2, 3), shell)
        for p in [p for p in claw if p[1] < -9 and p[2] == 7]:  # the gap of the pincer
            del claw[p]
        result[side + "Legs"] = (legs, (6 * s, 0, 5))
        result[side + "Claw"] = (claw, (6 * s, -3, 5))
    return result


def pet_seagull():
    white = lambda i, j, k: IL_SHADE if wave(i, j, k) < -1.4 else IL_WHITE
    body = {}
    ellipsoid(body, (0, 1, 8), (4.6, 6.4, 4.4), white)
    tube(body, [(0, 6, 8, 2), (0, 10, 8.6, 1.2)], lambda i, j, k: FI_ROCK_DARK if j > 8 else IL_WHITE)
    legs = {}
    result = {}
    for s, side in ((1, "Left"), (-1, "Right")):
        i = 1 if s > 0 else -3
        leg = {}
        box(leg, i, i, 0, 0, 0, 4, IL_YELLOW)
        box(leg, i - 1, i + 1, -3, -1, 0, 0, IL_YELLOW)
        result[side + "Leg"] = (leg, (i + .5, 0, 4))
        wing = {}
        ellipsoid(wing, (5 * s, 2, 9), (1.3, 5.6, 3.4), lambda i, j, k: FI_ROCK_DARK if j > 5 else FI_SILVER)
        for p in wing:
            body.pop(p, None)
        result[side + "Wing"] = (wing, (4.4 * s, 1, 11))
    head = {}
    ellipsoid(head, (0, -4, 15), (3.8, 3.8, 3.8), white)
    tube(head, [(0, -3, 10, 2.6), (0, -4, 13, 2.8)], white)
    box(head, -1, 0, -11, -8, 14, 15, IL_YELLOW)
    box(head, -1, 0, -12, -11, 13, 14, IB_ORANGE)
    eye(head, 2, 16, big=False)
    eye(head, -3, 16, big=False)
    scarf(head, (0, -3.5), 3.8, 10, IL_RED, IL_RED_DARK)
    result["Body"] = (body, (0, 0, 6))
    result["Head"] = (head, (0, -3, 11))
    return result


def pet_kraken():
    skin = lambda i, j, k: FI_CAP_DARK if wave(i, j, k) < -1.5 else (FI_CAP_SPOT if wave(i, j, k) > 2 else FI_CAP)
    body = {}
    ellipsoid(body, (0, 1, 14), (6.4, 6, 7), skin)
    ellipsoid(body, (0, 0, 8), (5, 5, 3), skin)
    for i in (2, -5):
        box(body, i, i + 2, -6, -5, 11, 14, IL_WHITE)
        box(body, i + (0 if i > 0 else 1), i + (1 if i > 0 else 2), -6, -6, 11, 13, SM_COAL)
    box(body, -1, 0, -6, -5, 9, 9, FI_CAP_DARK)
    # a captain's hat
    for i in range(-6, 6):
        for j in range(-6, 7):
            d = math.hypot(i + .5, j - .5)
            if d < 4.6:
                body[(i, j, 20)] = IB_NAVY_DARK
                body[(i, j, 21)] = SM_BRASS if d > 3.6 else IB_NAVY
            if d < 5.4:
                body[(i, j, 22)] = IB_NAVY
            if d < 3:
                body[(i, j, 23)] = IB_NAVY
    box(body, -3, 2, -6, -4, 20, 20, SM_COAL)
    box(body, -1, 0, -5, -5, 21, 22, SM_BRASS)
    result = {"Body": (body, (0, 0, 10))}
    for name, turn in (("ArmsA", 0), ("ArmsB", math.pi / 4)):
        arms = {}
        for n in range(4):
            a = turn + n * math.pi / 2 + math.pi / 8
            c, s = math.cos(a), math.sin(a)
            tube(arms, [(3 * c, 3 * s, 8, 1.5), (5.5 * c, 5.5 * s, 4, 1.3), (7 * c, 7 * s, 1, 1), (9 * c, 9 * s, 2.5, 1)],
                 lambda i, j, k: FI_CAP_SPOT if k < 2 else FI_CAP)
        result[name] = ({p: c for p, c in arms.items() if p not in body}, (0, 0, 8))
    return result


def pet_owl():
    down = lambda i, j, k: FI_COAT_DARK if wave(i, j, k) < -1.2 else (FI_COAT_LIGHT if wave(i, j, k) > 1.6 else FI_COAT)
    body, head = {}, {}
    ellipsoid(body, (0, 0, 7), (5.4, 4.8, 6.6), down)
    for (i, j, k) in list(body):  # a speckled chest
        if j < -1 and abs(i + .5) < 4 and k < 12:
            body[(i, j, k)] = FI_COAT_DARK if (i + 20) % 3 == 0 and k % 3 == 0 else FI_PAPER
    for i in (-3, 1):
        box(body, i, i + 1, -4, -2, 0, 0, IL_YELLOW)
    ellipsoid(head, (0, 0, 16), (6, 5, 4.8), down)
    for s in (-1, 1):
        c = 2.7 * s
        for i in range(-6, 6):  # big round eyes
            for k in range(12, 20):
                d = math.hypot(i + .5 - c, k + .5 - 16.4)
                if d < 2.8:
                    box(head, i, i, -5, -3, k, k, FI_PAPER if d > 2 else (IL_YELLOW if d > 1.2 else SM_COAL))
        tube(head, [(4 * s, 0, 19, 1.4), (5.4 * s, 0, 22, .95)], lambda i, j, k: FI_COAT_DARK)
    box(head, -1, 0, -6, -6, 14, 15, IB_ORANGE)
    scarf(head, (0, 0), 5, 11, IB_NAVY, IB_NAVY_DARK)
    result = {"Body": (body, (0, 0, 3)), "Head": (head, (0, 0, 12))}
    for s, side in ((1, "Left"), (-1, "Right")):
        wing = {}
        ellipsoid(wing, (5.8 * s, .5, 7.5), (1.2, 4, 5.4), lambda i, j, k: FI_COAT_DARK if k % 3 == 0 else FI_LEATHER)
        for p in wing:
            body.pop(p, None)
        result[side + "Wing"] = (wing, (5 * s, 0, 12))
    lamp = result["LeftWing"][0]  # a keeper's lantern under his wing
    hanging_lantern(lamp, 8, -3, 8)
    return result


def pet_dragon():
    scales = lambda i, j, k: FI_GOLD_DARK if wave(i, j, k) < -1.4 else (FI_GOLD_LIGHT if wave(i, j, k) > 1.6 else FI_GOLD)
    body, head, tail = {}, {}, {}
    ellipsoid(body, (0, 1, 7), (4.8, 6, 5), scales)
    for (i, j, k) in list(body):
        if k < 6 and abs(i + .5) < 3:
            body[(i, j, k)] = IL_RED if k % 2 else IL_RED_DARK
    for n in range(4):  # spikes on his back
        box(body, -1, 0, -2 + n * 2, -2 + n * 2, 11, 13 - n % 2, IL_RED)
    tube(tail, [(0, 6, 7, 2.6), (0, 11, 5, 2), (2, 15, 6, 1.4), (3, 18, 9, 1)], scales)
    box(tail, 1, 4, 18, 19, 9, 12, IL_RED)
    tube(head, [(0, -3, 10, 2.6), (0, -5, 14, 2.6)], scales)
    ellipsoid(head, (0, -7, 18), (4.6, 4.6, 4), scales)
    ellipsoid(head, (0, -11, 16.6), (3, 3, 2.2), scales)
    for s in (-1, 1):
        head[(1 if s > 0 else -2, -14, 17)] = SM_COAL
        tube(head, [(3 * s, -5, 21, 1.2), (4.4 * s, -2, 25, .95)], lambda i, j, k: FI_PAPER)
    eye(head, 3, 18, j=-11)
    eye(head, -4, 18, j=-11)
    result = {"Head": (head, (0, -3, 11)), "Tail": (tail, (0, 6, 7))}
    for s, side in ((1, "Left"), (-1, "Right")):
        legs, wing = {}, {}
        for j in (-3, 4):
            tube(legs, [(3.4 * s, j, 4, 1.7), (3.8 * s, j - 1, .8, 1.7)], scales)
        result[side + "Legs"] = ({p: c for p, c in legs.items() if p[2] >= 0}, (3.4 * s, 0, 4))
        for n in range(11):  # a wing of skin between golden fingers
            for m in range(9 - n // 2):
                k = 11 + n // 2 + (1 if m == 0 else 0)
                x = (4 + n) if s > 0 else -(5 + n)
                wing[(x, -1 + m, k)] = FI_GOLD_DARK if m == 0 or m % 4 == 3 else IL_RED
        result[side + "Wing"] = (wing, (4 * s, 1, 11))
    result["Body"] = (body, (0, 0, 5))
    return result


ROLES = [("ShopBoat", shop_boat, BOAT), ("SupportBoard", support_board, BOARD), ("ShopOtter", shop_otter, FINE),
         ("PetCrab", pet_crab, FINE), ("PetSeagull", pet_seagull, FINE), ("PetKraken", pet_kraken, FINE),
         ("PetOwl", pet_owl, FINE), ("PetDragon", pet_dragon, FINE)]
