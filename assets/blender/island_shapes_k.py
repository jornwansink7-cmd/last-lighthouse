# The lobby island: the Drankenhut (upgrade 8), a crooked hut with a bubbling cauldron and shelves full
# of bottles, the frog who brews behind the cauldron (lobby/client/FrogBrewer), and the collapsed hut
# before it is restored. Same colours as IslandH, so ISLAND_H_TEXTURE fits.
# Front is -Y (towards the lane), Roblox x = -i, a model stands on its lowest voxel.
import math

import voxel_kit as kit
from island_shapes_a import old_wood, tube, wave, weeds
from island_shapes_b import crate, hanging_lantern, make_old, ring
from voxel_kit import box, ellipsoid, hang

globals().update(kit.COLORS)

HUT = 0.4
FROG = 0.1
ORIGIN = (0, 0, 0)

CAULDRON = (0, -17)  # its middle (i, j); the brew is on k 7
WALL_TOP = 15
DRINKS = (IL_LEAF, SM_BRASS, IL_BLUE, IL_RED, IL_PINK)  # the five potions


def parts(**named):
    return {name: ({p: c for p, c in vox.items() if p[2] >= 0}, ORIGIN) for name, vox in named.items()}


def stone(i, j, k):
    return (SM_STONE_LIGHT, SM_STONE, SM_STONE_DARK, SM_STONE)[(i // 3 + j // 3 * 2 + k) % 4]


def timber(i, j, k):
    return SM_TIMBER_LIGHT if (i + j * 2 + k * 3) % 11 == 0 else SM_TIMBER


def shingle(i, j, k):
    if k % 3 == 0:
        return IH_ROBE_DARK
    return IH_ROBE_LIGHT if (i // 3 + j // 3 + k // 3) % 4 == 0 else IH_ROBE


def bottle(vox, i, j, k, c, big=False):
    """A little flask with a cork; big = two voxels wide."""
    if big:
        box(vox, i, i + 1, j, j + 1, k, k + 1, c)
        vox[(i, j, k + 1)] = IB_GLASS
        vox[(i, j, k + 2)] = IB_GLASS
        vox[(i, j, k + 3)] = SM_TIMBER_LIGHT
    else:
        vox[(i, j, k)] = c
        vox[(i, j, k + 1)] = IB_GLASS
        vox[(i, j, k + 2)] = SM_TIMBER_LIGHT


def walls(vox, top=WALL_TOP, broken=None):
    for k in range(1, top + 1):
        for i in range(-11, 11):
            for j in range(-4, 14):
                if not (i in (-11, 10) or j in (-4, 13)):
                    continue
                if broken and broken(i, j, k):
                    continue
                post = (i in (-11, -10, 9, 10) and j in (-4, -3, 12, 13)) or k in (1, 8, top) or (i + 11) % 7 == 0
                c = SM_TIMBER_DARK if post else (IB_SAIL_DARK if wave(i, j, k) > .7 else SM_PLASTER)
                vox[(i, j, k)] = stone(i, j, k) if k < 3 else c


def bend(k):
    """How far the roof leans to the side: crooked, more so near the top."""
    t = max(0, (k - WALL_TOP) / 24)
    return 7 * t * t


def roof():
    vox = {}
    for k in range(WALL_TOP + 1, WALL_TOP + 27):
        n = k - WALL_TOP - 1
        w, d = 13.5 - n * .5, 11.5 - n * .42
        if w < .6:
            break
        shift = bend(k)
        for i in range(-16, 26):
            for j in range(-10, 20):
                x, y = abs(i + .5 - shift), abs(j + .5 - 5)
                if x <= w and y <= d and (x > w - 2 or y > d - 2 or n == 0):
                    vox[(i, j, k)] = SM_MOSS if wave(i, j, k) > 1.25 else shingle(i, j, k)
    k = max(p[2] for p in vox)  # a crooked tip with a brass ball
    i = round(bend(k))
    tube(vox, [(i, 5, k, 1.2), (i + 3, 5, k + 3, .8), (i + 5, 5, k + 2, .7)], lambda *p: IH_ROBE_DARK)
    box(vox, i + 5, i + 6, 4, 5, k, k + 1, SM_BRASS)
    for i in range(-15, 16):  # a ragged edge at the front
        if (i * 5) % 3:
            hang(vox, i, -7, WALL_TOP, 1 + (i * 7) % 3 // 2, IH_ROBE_DARK)
    return vox


def chimney():
    vox = {}
    for k in range(12, 36):
        i = -9 - (1 if k > 24 else 0)
        box(vox, i - 2, i + 1, 7, 10, k, k, lambda a, b, c: SM_BRICK_DARK if (a + b + c) % 4 == 0 else (SM_BRICK_LIGHT if (a + c * 2) % 5 == 0 else SM_BRICK))
    box(vox, -13, -8, 6, 11, 35, 36, SM_STONE_DARK)
    box(vox, -11, -10, 8, 9, 37, 39, SM_COPPER)
    return vox


def front():
    """The door with a round window, a big round window with green light, a shelf with bottles under it."""
    vox = {}
    box(vox, 4, 9, -5, -5, 1, 13, SM_TIMBER_DARK)
    box(vox, 5, 8, -6, -5, 1, 12, lambda i, j, k: IH_ROBE if i % 2 else IH_ROBE_LIGHT)
    for (i, k) in ((6, 9), (7, 9), (6, 10), (7, 10)):
        vox[(i, -6, k)] = IH_MAGIC_GLOW
    vox[(5, -7, 6)] = SM_BRASS
    for i in range(-9, 1):
        for k in range(4, 14):
            r = math.hypot(i + 4.5, k + .5 - 9)
            if r <= 3.3:
                vox[(i, -5, k)] = SM_TIMBER_DARK if i == -5 or k == 8 else IC_DIAL_GLOW
            elif r <= 4.4:
                vox[(i, -5, k)] = SM_TIMBER_DARK
                vox[(i, -6, k)] = SM_TIMBER
    box(vox, -10, 0, -7, -5, 3, 3, SM_TIMBER_LIGHT)
    for n, i in enumerate((-10, -8, -6, -3, -1)):
        bottle(vox, i, -7, 4, DRINKS[n], n % 2 == 1)
    return vox


def garland():
    """Bottles on strings under the front edge of the roof, and two lanterns."""
    vox = {}
    for n, i in enumerate((-11, -8, 2, 11)):
        length = 2 + (n * 5) % 3
        hang(vox, i, -7, 15, length, IL_ROPE_DARK)
        c = DRINKS[(n * 2) % 5]
        box(vox, i, i, -7, -7, 15 - length - 2, 15 - length - 1, c)
        vox[(i, -7, 15 - length)] = IB_GLASS
    hanging_lantern(vox, -14, -6, 15)
    hanging_lantern(vox, 13, -6, 15)
    return vox


def cauldron(vox, broken=False):
    ci, cj = CAULDRON
    for k in range(1, 9):
        r = (3.2, 4.0, 4.5, 4.7, 4.6, 4.2, 3.9, 4.6)[k - 1]
        for i in range(-6, 6):
            for j in range(-6, 6):
                d = math.hypot(i + .5, j + .5)
                if d <= r and (k < 3 or d > r - 1.5):
                    c = SM_IRON_LIGHT if k == 8 else (SM_COAL if (i * 3 + j + k) % 9 else SM_COAL_LIGHT)
                    vox[(ci + i, cj + j, k)] = c
    for s in (-1, 1):  # handles with rings
        box(vox, ci + (5 if s > 0 else -6), ci + (5 if s > 0 else -6), cj - 1, cj, 5, 6, SM_BRASS)


def brew():
    vox = {}
    ci, cj = CAULDRON
    for i in range(-4, 4):
        for j in range(-4, 4):
            if math.hypot(i + .5, j + .5) <= 3.4:
                vox[(ci + i, cj + j, 7)] = IH_MAGIC_GLOW
    for i, j in ((-2, -1), (1, 1), (2, -2)):  # bubbles
        vox[(ci + i, cj + j, 8)] = IH_RUNE_GLOW
    return vox


def fire():
    vox = {}
    ci, cj = CAULDRON
    for n in range(10):  # a ring of stones and glowing logs around the foot
        a = n * math.tau / 10
        i, j = round(ci + math.cos(a) * 5.4), round(cj + math.sin(a) * 5.4)
        box(vox, i - 1, i, j - 1, j, 0, 1 if n % 2 else 0, stone)
    for n in range(5):
        a = n * math.tau / 5 + .4
        i, j = round(ci + math.cos(a) * 3.8), round(cj + math.sin(a) * 3.8)
        box(vox, i, i, j, j, 0, 0, SM_EMBER_GLOW)
        vox[(i, j, 1)] = SM_TIMBER_DARK
    return vox


def stand(vox):
    """The crate the frog stands on."""
    box(vox, -4, 3, -13, -7, 0, 3, lambda i, j, k: SM_TIMBER_DARK if k in (0, 3) and (i in (-4, 3) or j in (-13, -7)) else timber(i, j, k))


def rack(vox):
    """A free standing rack with bottles next to the hut."""
    for j in (-6, 5):
        box(vox, 14, 17, j, j, 0, 16, SM_TIMBER_DARK)
    box(vox, 14, 14, -5, 4, 1, 15, SM_TIMBER)
    for n, k in enumerate((3, 7, 11)):
        box(vox, 14, 17, -5, 4, k, k, SM_TIMBER_LIGHT)
        for m in range(4):
            c = DRINKS[(n * 2 + m) % 5]
            bottle(vox, 16, -5 + m * 3 - (n % 2), k + 1, c, (n + m) % 2 == 0) if not (n % 2 and m == 0) else None
    box(vox, 13, 18, -7, 6, 17, 17, IH_ROBE_DARK)


def side(vox):
    crate(vox, -18, -4, 0, 4)
    crate(vox, -17, 2, 0, 5, SM_TIMBER, SM_TIMBER_DARK)
    for n, (i, j) in enumerate(((-17, -3), (-15, -1), (-16, 4), (-14, 6))):
        bottle(vox, i, j, 5 if n < 2 else 6, DRINKS[(n * 3 + 1) % 5], n % 2 == 0)
    # toadstools, big and small
    for (i, j, h, r) in ((-15, -11, 5, 3.2), (-19, -9, 3, 2.2), (15, -11, 4, 2.6), (13, 11, 3, 2.2)):
        box(vox, i, i + 1, j, j + 1, 0, h, IL_WHITE)
        ellipsoid(vox, (i + 1, j + 1, h + 1), (r, r, 2.4), lambda a, b, c: IL_WHITE if (a * 5 + b * 3 + c) % 7 == 0 else IL_RED, keep=lambda a, b, c: c > h)
    # the sign: a flask on a post
    box(vox, -11, -11, -18, -18, 0, 13, SM_TIMBER_DARK)
    box(vox, -15, -8, -19, -19, 8, 15, SM_TIMBER_LIGHT)
    for (i, k) in ((-13, 9), (-12, 9), (-11, 9), (-10, 9), (-13, 10), (-12, 10), (-11, 10), (-10, 10), (-12, 11), (-11, 11)):
        vox[(i, -20, k)] = IL_PINK if k > 9 else IH_ROBE
    for (i, k) in ((-12, 12), (-11, 12), (-12, 13), (-11, 13)):
        vox[(i, -20, k)] = SM_TIMBER if k == 13 else IB_GLASS


def potion_hut():
    base, house, rest = {}, {}, {}
    box(base, -12, 11, -5, 14, 0, 0, stone)
    box(base, 3, 9, -9, -6, 0, 0, stone)
    walls(house)
    fr = front()
    for p in fr:
        house.pop(p, None)
    stand(rest)
    rack(rest)
    side(rest)
    pot = {}
    cauldron(pot)
    pot.update(brew())
    ro, ch = roof(), chimney()
    for p in ch:
        ro.pop(p, None)
        house.pop(p, None)
    return parts(Base=base, House=house, Front=fr, Roof=ro, Chimney=ch, Garland=garland(), Cauldron=pot, Fire=fire(), Side=rest)


def potion_hut_ruin():
    base, house, junk = {}, {}, {}
    box(base, -12, 11, -5, 14, 0, 0, stone)
    top = lambda i, j: 7 + 4 * math.sin(i * .6) + 3 * math.sin(j * .8 + 1) + (5 if j > 10 else 0)
    walls(house, WALL_TOP, lambda i, j, k: k > top(i, j) or (j == -4 and 4 <= i <= 9))
    # the roof slid off to one side
    fallen = {}
    for (i, j, k), c in roof().items():
        if (i + j * 2 + k) % 9 < 2 or k > WALL_TOP + 20:
            continue
        x, z = i * .75 - (k - WALL_TOP) * .5, (k - WALL_TOP) * .55 + i * .45
        p = (round(x) - 7, j - 2, max(1, round(z) + 7))
        fallen[p] = SM_MOSS if wave(*p) > .9 else (IH_ROBE_DARK if (i + k) % 4 else SM_TIMBER_DARK)
    # the cauldron lies on its side in front, empty
    pot = {}
    cauldron(pot)
    for (i, j, k), c in pot.items():
        junk[(k + 1, j, round(i + 4.5))] = SM_RUST if (i + j + k) % 3 == 0 else (SM_RUST_LIGHT if (i + k) % 5 == 0 else c)
    box(junk, -9, -3, -13, -9, 1, 2, old_wood)
    box(junk, 13, 17, -5, 3, 1, 2, old_wood)
    for n in range(12):  # broken bottles
        junk[(-14 + n * 2 + n % 3, -8 - (n * 5) % 9, 1)] = (IB_GLASS, IH_ROBE_LIGHT, IL_LEAF_DARK)[n % 3]
    weeds(junk, 34, 17, 14, 0)
    make_old(house, 1.0)
    return parts(Base=base, House=house, Roof=fallen, Junk=junk)


# --- The frog ----------------------------------------------------------------------------------------
def skin(i, j, k):
    if (i * 7 + j * 5 + k * 3) % 29 == 0:
        return IL_LEAF_DARK
    return IL_LEAF_LIGHT if k > 26 else IL_LEAF


def frog_brewer():
    body = {}
    for s in (-1, 1):  # folded legs with long toes
        ellipsoid(body, (6.5 * s, 1, 4), (3.6, 5, 4), skin)
        for d in (-2, 0, 2):
            tube(body, [(6.5 * s, -2, 1, 1), (6.5 * s + d, -7, .5, .8)], lambda i, j, k: IL_LEAF_DARK)
    ellipsoid(body, (0, 1, 10), (7.4, 6.6, 9), skin)
    for (i, j, k) in list(body):  # his belly, and a leather apron over it
        if j < -2 and abs(i + .5) < 5.5 and 3 < k < 17:
            body[(i, j, k)] = SM_LEATHER if k < 13 else IL_LEAF_LIGHT
    for (i, j, k) in list(body):
        if j < -2 and k == 13 and abs(i + .5) < 5.5:
            body[(i, j, k)] = SM_LEATHER_DARK
    for i, c in ((-3, IL_PINK), (1, SM_BRASS)):  # two small flasks in the pocket
        j = min(q[1] for q in body if q[0] == i and q[2] == 8)
        box(body, i, i + 1, j - 1, j - 1, 6, 9, c)
        body[(i, j - 1, 10)] = SM_TIMBER_LIGHT

    head = {}
    ellipsoid(head, (0, -1, 22), (8.6, 7.4, 5.4), skin)
    for (i, j, k) in list(head):  # light throat and one very wide mouth
        if j < -2 and k < 20:
            head[(i, j, k)] = IL_LEAF_LIGHT
    front = {}
    for (i, j, k) in head:
        front[(i, k)] = min(j, front.get((i, k), 99))
    for i in range(-8, 8):
        k = 20 + (1 if abs(i + .5) > 5 else 0)
        if (i, k) in front:
            head[(i, front[(i, k)], k)] = IL_LEAF_DARK
    for i in (-2, 1):  # nostrils
        if (i, 23) in front:
            head[(i, front[(i, 23)], 23)] = IL_LEAF_DARK
    eyes = {}
    for s in (-1, 1):  # eyes on top of his head
        ellipsoid(head, (4.6 * s, -2, 27), (3, 3, 3.2), skin)
        x = 4 if s > 0 else -6
        box(eyes, x, x + 1, -6, -5, 26, 28, IL_WHITE)
        box(eyes, x, x + 1, -6, -6, 26, 27, SM_COAL)
    for p in eyes:
        head.pop(p, None)
    # brass goggles pushed up between his eyes, and a leather strap around his head
    for (i, j, k) in list(head):
        if k == 25 and math.hypot(i + .5, j + 1.5) > 5:
            head[(i, j, k)] = SM_LEATHER_DARK
    for x in (-2, 1):
        ring(head, x, -7, 26, 1.4, lambda n: SM_BRASS, axis="j")
        head[(x, -7, 26)] = IB_GLASS

    left, right = {}, {}
    tube(left, [(7, -1, 15, 1.8), (9, -5, 11, 1.6), (6, -9, 13, 1.5)], skin)
    ellipsoid(left, (6, -10, 14), (2, 2, 1.6), lambda i, j, k: IL_LEAF_DARK)
    box(left, 5, 6, -12, -11, 13, 16, IL_PINK)  # a flask ready to be filled
    box(left, 5, 5, -12, -12, 17, 18, IB_GLASS)
    tube(right, [(-7, -1, 15, 1.8), (-8, -6, 17, 1.6), (-4, -10, 21, 1.5)], skin)
    ellipsoid(right, (-4, -11, 22), (2, 2, 1.8), lambda i, j, k: IL_LEAF_DARK)
    tube(right, [(-5, -7, 25, .9), (0, -30, 14, .9)], lambda i, j, k: SM_TIMBER_LIGHT if (j + k) % 5 else SM_TIMBER)  # a long wooden spoon in the brew
    return {"Body": (body, (0, 0, 2)), "Head": (head, (0, 0, 17)), "Eyes": (eyes, (0, 0, 17)),
            "LeftArm": (left, (7, 0, 15)), "RightArm": (right, (-7, 0, 15))}


ROLES = [("PotionHutRuin", potion_hut_ruin, HUT), ("PotionHut", potion_hut, HUT), ("FrogBrewer", frog_brewer, FROG)]
