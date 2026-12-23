# The lobby island: the wizard tower on the cliff (upgrade 13, in place of the old cliff cannon). A round
# stone tower with a purple pointed roof behind the old battery wall, with the wizard at a lectern in
# front of the door (lobby/client/Wizard), and the collapsed tower before it is restored.
# Colours: those of IslandC plus a few purples and glows (set IslandH has its own texture).
# Front is -Y (the sea), Roblox x = -i, Roblox z = +j: the door and the wizard look at +Y (the stairs).
import math

import voxel_kit as kit
from island_shapes_a import old_wood, tube, wave, weeds
from island_shapes_b import make_old
from island_shapes_c import battery, rubble
from voxel_kit import box, ellipsoid, hang

globals().update(kit.COLORS)

STONE = 0.4  # same voxel as the battery, so the stairs of the cliff still fit
WIZARD = 0.1
ORIGIN = (0, 0, 0)

TOWER = (0, -6)  # middle of the tower (i, j)
RADIUS = 8.5
WALL_TOP = 56
ROOF_TOP = 90


def parts(**named):
    return {name: ({p: c for p, c in vox.items() if p[2] >= 0}, ORIGIN) for name, vox in named.items()}


def tower_stone(i, j, k):
    course = k // 3
    a = math.atan2(j - TOWER[1], i - TOWER[0])
    block = int((a + math.pi) * 6 + course * 1.5) % 4
    if k % 3 == 0:
        return SM_SEAM
    return (SM_STONE_LIGHT, SM_STONE, SM_STONE, SM_STONE_DARK)[block]


def radius_at(k):
    return RADIUS - k * .02


def closed_wall(base):
    """The battery has an opening for the gun at the front: the tower closes it."""
    for i in range(-21, 21):
        for j in range(-21, 4):
            r = math.hypot(i + .5, j + .5)
            if 17.2 < r <= 20.5 and abs(i + .5) < 6:
                box(base, i, i, j, j, 2, 6, tower_stone)


def tower_body(vox, top=WALL_TOP, broken=None):
    ci, cj = TOWER
    for k in range(2, top + 1):
        r = radius_at(k)
        for i in range(-11, 11):
            for j in range(-17, 5):
                d = math.hypot(i + .5 - ci, j + .5 - cj)
                if r - 2 < d <= r:
                    if broken and broken(i, j, k):
                        continue
                    vox[(i, j, k)] = tower_stone(i, j, k)


def windows(vox, glow):
    ci, cj = TOWER
    for angle in (0, 90, 180, 270, 45, 225):
        a = math.radians(angle)
        for k0 in ((20, 36) if angle % 90 == 0 else (28,)):
            for k in range(k0, k0 + 7):
                for w in (-1, 0, 1):
                    if k == k0 + 6 and w != 0:
                        continue  # a pointed arch
                    r = radius_at(k) - .5
                    i = round(ci + math.cos(a) * r - math.sin(a) * w)
                    j = round(cj + math.sin(a) * r + math.cos(a) * w)
                    if j > 0 and abs(i) <= 2 and k < 14:
                        continue
                    vox[(i, j, k)] = glow
            r = radius_at(k0) + .3  # a little stone sill
            for w in (-2, -1, 0, 1, 2):
                vox[(round(ci + math.cos(a) * r - math.sin(a) * w), round(cj + math.sin(a) * r + math.cos(a) * w), k0 - 1)] = SM_STONE_LIGHT


def balcony(vox):
    ci, cj = TOWER
    for i in range(-13, 13):
        for j in range(-19, 7):
            d = math.hypot(i + .5 - ci, j + .5 - cj)
            if radius_at(46) - 1 < d <= 10.6:
                vox[(i, j, 46)] = SM_STONE_DARK
                if d > 9.6:
                    vox[(i, j, 47)] = SM_IRON_DARK
                    if (i + j) % 3 == 0:
                        box(vox, i, i, j, j, 48, 49, SM_IRON_DARK)
                    vox[(i, j, 50)] = SM_IRON_DARK
            if radius_at(45) - 1 < d <= 10 and (i * 3 + j) % 4 == 0:
                vox[(i, j, 45)] = SM_STONE  # corbels under the balcony


def roof():
    ci, cj = TOWER
    vox = {}
    for k in range(WALL_TOP + 1, ROOF_TOP):
        t = (k - WALL_TOP) / (ROOF_TOP - WALL_TOP)
        r = 10.4 * (1 - t) ** 1.15 + .4
        bend = 2.2 * t * t  # the tip leans a little, like a wizard hat
        for i in range(-12, 12):
            for j in range(-19, 7):
                d = math.hypot(i + .5 - ci + bend, j + .5 - cj)
                if r - 1.6 < d <= r:
                    a = math.degrees(math.atan2(j + .5 - cj, i + .5 - ci + bend))
                    if k in (WALL_TOP + 1, WALL_TOP + 2):
                        c = IH_ROBE_DARK
                    elif (k - WALL_TOP) % 9 == 4 and int(a + 180) % 30 < 6:
                        c = SM_BRASS  # little gold stars
                    else:
                        c = IH_ROBE if int(a + 400) // 30 % 2 else IH_ROBE_LIGHT
                    vox[(i, j, k)] = c
    tip = (round(ci - 2.2), cj, ROOF_TOP)
    ellipsoid(vox, tip, (1.2, 1.2, 1.2), lambda i, j, k: SM_BRASS)
    # a crescent moon on the tip
    for n in range(14):
        a = math.radians(40 + n * 20)
        for rr in (2.6, 3.2):
            vox[(round(tip[0] + math.cos(a) * rr), tip[1], round(tip[2] + 4 + math.sin(a) * rr))] = SM_BRASS
    return vox


def door(vox):
    _, cj = TOWER
    front = round(cj + RADIUS) - 1
    for k in range(2, 14):
        for i in range(-3, 3):
            if k > 11 and abs(i + .5) > 3.5 - (k - 11) * 1.2:
                continue
            for j in range(front - 1, front + 1):
                vox[(i, j, k)] = SM_TIMBER_DARK if i in (-3, 2) or k == 13 else (SM_TIMBER if i % 2 else SM_TIMBER_LIGHT)
    vox[(1, front + 1, 7)] = SM_BRASS  # knob
    for i in range(-4, 4):  # a stone arch
        vox[(i, front + 1, 14)] = SM_STONE_LIGHT
    box(vox, -5, 4, front + 1, front + 3, 1, 1, SM_STONE_LIGHT)  # a step


def runes(vox, glow):
    """A glowing ring with signs on the ground in front of the door, where the wizard stands."""
    ci, cj = 0, 13
    for n in range(96):
        a = n * math.tau / 96
        for r in (6.2, 4.4):
            vox[(round(ci + math.cos(a) * r), round(cj + math.sin(a) * r), 2)] = glow
    for n in range(8):  # signs between the two rings
        a = n * math.tau / 8
        x, y = ci + math.cos(a) * 5.3, cj + math.sin(a) * 5.3
        vox[(round(x), round(y), 2)] = glow
        vox[(round(x + math.cos(a + 1.6)), round(y + math.sin(a + 1.6)), 2)] = glow


def lectern():
    vox = {}
    box(vox, -1, 0, 18, 19, 2, 6, SM_TIMBER_DARK)
    box(vox, -3, 2, 17, 20, 2, 2, SM_TIMBER)
    for k in range(7, 10):  # slanted top towards the wizard
        box(vox, -3, 2, 16 + (k - 7), 17 + (k - 7), k, k, SM_TIMBER)
    box(vox, -3, 2, 17, 19, 10, 10, IL_WHITE)  # an open book
    vox[(-1, 18, 10)] = SM_TIMBER_DARK
    vox[(0, 18, 10)] = SM_TIMBER_DARK
    return vox


def orb():
    vox = {}
    ellipsoid(vox, (6, 18, 11), (1.6, 1.6, 1.6), lambda i, j, k: IH_ORB_GLOW)
    box(vox, 5, 6, 17, 18, 2, 8, SM_IRON_DARK)  # a little iron stand
    for n in range(8):
        a = n * math.tau / 8
        vox[(round(5.5 + math.cos(a) * 1.6), round(17.5 + math.sin(a) * 1.6), 9)] = SM_BRASS
    return vox


def side():
    vox = {}
    # a cauldron with a green brew
    for i in range(-14, -7):
        for j in range(6, 13):
            for k in range(2, 8):
                d = math.hypot(i + 10.5, j - 9.5)
                if d <= 3.4 and (d > 2.4 or k == 2):
                    vox[(i, j, k)] = SM_IRON_DARK if k < 7 else SM_IRON
                elif d <= 2.4 and k == 6:
                    vox[(i, j, k)] = IC_DIAL_GLOW
    for i, j in ((-13, 7), (-8, 12), (-13, 12)):
        box(vox, i, i, j, j, 1, 2, SM_IRON_DARK)
    # crystals growing out of the deck
    for (i, j, h, c) in ((10, 6, 7, IH_MAGIC_GLOW), (12, 8, 5, IH_ORB_GLOW), (9, 9, 4, IH_MAGIC_GLOW), (-12, -2, 6, IH_ORB_GLOW)):
        for k in range(2, 2 + h):
            w = 1 if k < 2 + h - 2 else 0
            box(vox, i - w, i, j - w, j, k, k, c)
    # a pile of books and a scroll
    for n, c in enumerate((IL_RED, IB_NAVY, SM_LEATHER, IL_PURPLE, IL_RED_DARK)):
        box(vox, 8 - n % 2, 12 - n % 2, 13, 15, 2 + n, 2 + n, c)
    tube(vox, [(11, 17, 2.5, .8), (14, 15, 2.5, .8)], lambda i, j, k: IB_SAIL)
    # two banners on the tower
    for s in (-1, 1):
        i = 5 * s
        box(vox, i - 2, i + 1, 2, 2, 42, 43, SM_BRASS)
        for k in range(26, 42):
            for d in range(-2, 2):
                if k < 28 and abs(d + .5) > (k - 25) * .7:
                    continue
                vox[(i + d, 3, k)] = SM_BRASS if k in (29, 40) else IH_ROBE
    return vox


def wizard_tower():
    base = battery(False)
    closed_wall(base)
    tower = {}
    tower_body(tower)
    balcony(tower)
    glow = {}
    windows(glow, IH_MAGIC_GLOW)
    runes(glow, IH_RUNE_GLOW)
    for p in glow:
        tower.pop(p, None)
    dr = {}
    door(dr)
    for p in dr:
        tower.pop(p, None)
    return parts(Base=base, Tower=tower, Roof=roof(), Door=dr, Magic=glow, Lectern=lectern(), Orb=orb(), Side=side())


def wizard_tower_ruin():
    base = battery(True)
    tower = {}
    top = lambda i, j: 18 + 7 * math.sin(i * .5 + 1) + 5 * math.sin(j * .7) + (8 if j < -8 else 0)
    tower_body(tower, 40, lambda i, j, k: k > top(i, j) or (j > 0 and abs(i) <= 2 and k < 14))
    # a doorway without a door, a hole in the side
    for p in [p for p in tower if p[0] < -6 and 8 < p[2] < 16]:
        del tower[p]
    # the roof lies broken on the deck, faded and torn
    fallen = {}
    for n in range(26):
        r = 7 * (1 - n / 26) + .5
        for a in range(0, 360, 10):
            if a % 70 < 12:
                continue  # torn
            x = 9 + n * .55 + math.cos(math.radians(a)) * r * .3
            y = 6 + math.sin(math.radians(a)) * r
            z = 2 + r * (1 + math.cos(math.radians(a))) * .5
            fallen[(round(x), round(y), round(z))] = IH_ROBE_DARK if (n + a // 30) % 3 else SM_MOSS
    junk = {}
    rubble(junk, 30, 14, 14, 2)
    box(junk, -3, 2, 12, 15, 2, 3, old_wood)  # the broken lectern
    tube(junk, [(-1, 15, 3, .8), (3, 19, 2, .8)], old_wood)
    for n in range(8):
        junk[(-6 + n * 2, 17 - n % 3, 2)] = (IB_GLASS, IL_PURPLE)[n % 2]  # broken bottles
    weeds(junk, 30, 18, 18, 2)
    make_old(tower, 1.4)
    make_old(junk)
    return parts(Base=base, Tower=tower, Roof=fallen, Junk=junk)


# --- The wizard --------------------------------------------------------------------------------------
def robe(i, j, k):
    if k in (20, 21):
        return SM_BRASS  # belt
    if (i * 3 + k * 2 + j) % 23 == 0:
        return SM_BRASS  # a few stars on the robe
    return IH_ROBE_DARK if k < 3 else (IH_ROBE_LIGHT if i > 2 else IH_ROBE)


def wizard():
    body = {}
    for k in range(0, 30):  # a robe like a bell, wider at the bottom
        r = 5.4 - k * .08
        for i in range(-7, 7):
            for j in range(-7, 7):
                if math.hypot(i + .5, (j + .5) * 1.15) <= r:
                    body[(i, j, k)] = robe(i, j, k)
    box(body, -5, 4, -1, 2, 28, 30, IH_ROBE_DARK)  # shoulders
    for k in (24, 26):
        j = min(j for (i, j, kk) in body if i == 0 and kk == k)
        body[(0, j, k)] = SM_BRASS  # a clasp

    head = {}
    ellipsoid(head, (0, 0, 35), (3.4, 3.4, 3.8), lambda i, j, k: IH_SKIN if k > 33 or j > -2 else IH_SKIN_DARK)
    # a long white beard down over the chest, and eyebrows
    for k in range(20, 35):
        w = 3.4 - (34 - k) * .17 if k > 26 else 1.6 - (26 - k) * .2
        for i in range(-4, 4):
            if abs(i + .5) <= w:
                head[(i, -4 if k < 31 else -3, k)] = IH_BEARD if (i + k) % 4 else IH_BEARD_DARK
                if k < 31:
                    head[(i, -3, k)] = IH_BEARD
    for i in (-2, 1):
        head[(i, -4, 36)] = SM_COAL  # eyes
        box(head, i - 1, i + 1, -4, -4, 37, 37, IH_BEARD)
    head[(0, -4, 35)] = IH_SKIN_DARK  # nose
    head[(-1, -4, 35)] = IH_SKIN_DARK
    # a pointed hat with a wide brim, the tip bent backwards
    for i in range(-7, 7):
        for j in range(-7, 7):
            if math.hypot(i + .5, j + .5) <= 6.4:
                head[(i, j, 38)] = IH_ROBE_DARK
    for k in range(39, 56):
        t = (k - 39) / 17
        r = 4 * (1 - t) + .5
        back = 3.5 * t * t
        for i in range(-5, 5):
            for j in range(-5, 9):
                if math.hypot(i + .5, j + .5 - back) <= r:
                    head[(i, j, k)] = SM_BRASS if k in (40, 41) else (IH_ROBE if (i + j) % 7 else SM_BRASS)

    arms = {}
    for s, name in ((1, "LeftArm"), (-1, "RightArm")):
        arm = {}
        tube(arm, [(5 * s, 0, 28, 1.6), (6 * s, -3, 20, 2.0)], lambda i, j, k: IH_ROBE)  # a wide sleeve
        ellipsoid(arm, (6 * s, -4, 18), (1.2, 1.2, 1.2), lambda i, j, k: IH_SKIN)  # the hand
        if s < 0:  # the right hand holds a staff with a glowing stone
            box(arm, -7, -6, -5, -4, 2, 42, lambda i, j, k: SM_TIMBER_DARK if k % 6 == 0 else SM_TIMBER)
            for n in range(6):  # a curled top
                a = n * math.pi / 5
                arm[(round(-6.5 + math.cos(a) * 1.8), -4, round(43 + math.sin(a) * 1.8))] = SM_TIMBER_DARK
            ellipsoid(arm, (-6.5, -4.5, 44), (1.1, 1.1, 1.1), lambda i, j, k: IH_ORB_GLOW)
        arms[name] = (arm, (5 * s, 0, 28))
    result = {"Body": (body, (0, 0, 14)), "Head": (head, (0, 0, 31))}
    result.update(arms)
    return result


ROLES = [("WizardTowerRuin", wizard_tower_ruin, STONE), ("WizardTower", wizard_tower, STONE), ("Wizard", wizard, WIZARD)]
