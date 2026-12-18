# The enemies of Schrootexpeditie area 3, the military research complex: Soldaat (Walker), Waakhond
# (Runner), Drone (Flyer), Vlammenwerper (Spitter), Mijnzombie (Exploder), Oproeragent (ShieldBearer),
# Legerarts (Healer) and Pantserreus (Giant). Same rules as expedition_shapes_a.py; the colours come
# from voxel_kit.STORY_COLORS["ExpeditionC"].
import math

import voxel_kit as kit
from story_shapes_a1 import ring_y
from theme_shapes_a import both, eye_boxes
from theme_shapes_a2 import CRACKS, disc, shield_cracks
from voxel_kit import box, ellipsoid, front_of, hang, tube

globals().update(kit.COLORS)

VOXEL = 0.125
BIG = 0.375


def skin(i, j, k):
    n = (i * 5 + j * 3 + k * 7) % 13
    return MC_SKIN_DARK if n == 0 else (MC_SKIN_LIGHT if n > 7 else MC_SKIN_MID)


def camo(i, j, k):
    n = math.sin(i / 2.3 + math.sin(k / 2.1)) + math.sin((j - k) / 2.7 + 1)
    return MC_CAMO_DARK if n > .8 else (MC_CAMO_TAN if n < -.9 else MC_CAMO)


def soldier_legs(parts, boot=None):
    leg = {}
    box(leg, 1, 6, -3, 2, 3, 13, camo)
    box(leg, 1, 6, -6, 2, 0, 3, boot or MC_BOOT)
    box(leg, 1, 6, -4, -4, 8, 10, MC_STRAP)  # knee pad
    both(parts, "Leg", leg, (3.5, 0, 14))


def zombie_head(parts, helmet=True, mask=False):
    head = {}
    box(head, -5, 4, -6, 4, 31, 39, skin)
    box(head, -4, 3, -7, -7, 31, 33, MC_MOUTH)
    for i in (-2, 1):
        head[(i, -7, 33)] = MC_TOOTH
    if helmet:
        for k in range(38, 44):
            disc(head, 6.6 if k == 38 else 6 - max(0, k - 41) * .8, k, k, lambda i, j, kk: MC_NET if (i + j + kk) % 4 == 0 else MC_HELMET, (0, -1))
    if mask:
        box(head, -4, 3, -8, -7, 31, 35, MC_MASK)
        disc(head, 1.6, 31, 33, MC_MASK_FILTER, (0, -9))
    eyes = eye_boxes((-4, -3, 2, 3), -7, -7, 36, 37)
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))


# --- Walker: Soldaat -------------------------------------------------------------------------------
def soldier():
    """A soldier in camouflage with a netted helmet, a vest with pouches and a broken rifle."""
    parts = {}
    soldier_legs(parts)
    torso = {}
    box(torso, -7, 6, -4, 3, 14, 30, camo)
    box(torso, -8, 7, -5, 4, 18, 29, MC_VEST)
    for i in (-6, -3, 1, 4):  # pouches
        box(torso, i, i + 1, -6, -6, 19, 21, MC_POUCH)
    box(torso, -8, 7, -5, 4, 14, 15, MC_STRAP)
    box(torso, 3, 5, -6, -6, 25, 27, MC_PATCH)  # flag patch
    box(torso, -4, 3, 4, 7, 18, 27, MC_POUCH)  # backpack
    box(torso, -3, 2, 4, 7, 28, 29, MC_BEDROLL)
    parts["Torso"] = (torso, (0, 0, 14))
    zombie_head(parts)
    left = {}
    box(left, 7, 11, -12, 2, 25, 30, camo)
    box(left, 8, 10, -16, -13, 26, 28, skin)
    for i in (7, 9, 11):
        box(left, i, i, -20, -17, 26, 26, skin)
    parts["LeftArm"] = (left, (9, 0, 28))
    right = {}
    box(right, -12, -8, -3, 2, 18, 30, camo)
    box(right, -11, -9, -3, 1, 15, 17, skin)
    box(right, -11, -10, -12, 6, 13, 14, MC_GUN)  # broken rifle held low
    box(right, -11, -10, 2, 6, 11, 12, MC_GUN_WOOD)
    box(right, -11, -10, -6, -4, 10, 12, MC_GUN)
    parts["RightArm"] = (right, (-10, 0, 28))
    return parts


# --- Runner: Waakhond ------------------------------------------------------------------------------
def guard_dog():
    """A military dog in a tactical vest with a spiked collar, its muzzle torn."""
    def fur(i, j, k):
        n = (i * 5 + j * 3 + k * 7) % 11
        if k > 15 and abs(i + .5) < 3:
            return MC_FUR_BLACK  # black saddle
        return MC_FUR_DARK if n < 2 else (MC_FUR_LIGHT if n > 7 else MC_FUR)

    body = {}
    ellipsoid(body, (0, 3, 13), (5, 9, 5), fur)
    ellipsoid(body, (0, -6, 14), (5.6, 5, 6), fur)
    box(body, -6, 5, -6, 6, 12, 18, lambda i, j, k: MC_VEST if (j + k) % 6 else MC_STRAP)  # vest
    box(body, -2, 1, -3, 1, 19, 19, MC_PATCH)
    head = {}
    ellipsoid(head, (0, -13, 18), (4.2, 4.6, 4.2), fur)
    for n in range(6):
        half = 3 - n // 3
        box(head, -half, half - 1, -17 - n, -17 - n, 14, 18 - n // 3, MC_FUR if n < 3 else MC_FUR_DARK)
    box(head, -1, 0, -23, -23, 17, 17, MC_NOSE)
    box(head, -2, 1, -22, -17, 13, 13, MC_MOUTH)
    for i in (-2, 1):
        box(head, i, i, -21, -21, 13, 14, MC_TOOTH)
    for s in (-1, 1):  # pointed ears
        x = 2 if s > 0 else -3
        for n in range(5):
            box(head, x, x, -12, -12 + (n < 3), 21 + n, 21 + n, MC_FUR_BLACK)
    ring_y(head, (0, 14), 3, 4.6, -9, -8, MC_COLLAR)
    for a in range(0, 360, 60):  # spikes
        head[(round(math.cos(math.radians(a)) * 5), -9, round(14 + math.sin(math.radians(a)) * 5))] = MC_STEEL_LIGHT
    eyes = {}
    for i in (-3, 2):
        eyes[(i, -17, 19)] = EYE
        eyes[(i, -17, 20)] = EYE
    parts = {"Body": (body, (0, 0, 11)), "Head": (head, (0, -9, 15)), "Eyes": (eyes, (0, -9, 15))}
    fore = {}
    tube(fore, [(4, -7, 11, 1.8), (4, -8, 6, 1.4), (4, -9, 1.5, 1.2)], fur)
    box(fore, 3, 5, -11, -8, 0, 1, MC_FUR_BLACK)
    both(parts, "FrontLeg", fore, (4, -7, 11))
    hind = {}
    ellipsoid(hind, (4, 8, 11), (2.4, 3.6, 3.8), fur)
    tube(hind, [(4, 9, 8, 1.5), (4, 11, 4, 1.2), (4, 10, 1.5, 1.2)], fur)
    box(hind, 3, 5, 7, 10, 0, 1, MC_FUR_BLACK)
    both(parts, "BackLeg", hind, (4, 8, 12))
    tail = {}
    tube(tail, [(0, 11, 16, 1.3), (0, 15, 18, 1), (0, 18, 17, .8)], lambda i, j, k: MC_FUR_DARK)
    parts["Tail"] = (tail, (0, 11, 16))
    return parts


# --- Flyer: Drone ----------------------------------------------------------------------------------
def drone():
    """An army quadcopter in olive paint with a camera eye and a grenade hanging underneath."""
    body = {}
    box(body, -5, 4, -6, 5, 5, 10, MC_DRONE)
    box(body, -4, 3, -7, 6, 6, 9, MC_DRONE_DARK)
    box(body, -3, 2, -4, 3, 11, 11, MC_DRONE)
    box(body, 1, 1, 2, 2, 12, 16, MC_STEEL_LIGHT)  # antenna
    box(body, -2, 1, -9, -7, 5, 8, MC_STEEL_DARK)  # camera housing
    disc(body, 1.6, 0, 3, MC_GRENADE, (0, 0))  # grenade under the belly
    box(body, -1, 0, -1, 0, 4, 4, MC_STEEL_DARK)
    box(body, -2, 1, -2, 1, 4, 4, MC_STEEL_DARK)
    for s in (1, -1):
        for d in (-1, 1):
            for n in range(5, 12):
                i = n if s > 0 else -n - 1
                j = d * (n - 2) - (d < 0)
                box(body, i, i, j - 1, j, 8, 9, MC_DRONE_DARK)
            i, j = (11 if s > 0 else -13), (9 if d > 0 else -11)
            box(body, i, i + 1, j, j + 1, 7, 11, MC_STEEL_LIGHT)
    eyes = {}
    for i in range(-2, 2):
        for k in range(5, 9):
            if not (i in (-2, 1) and k in (5, 8)):
                eyes[(i, -10, k)] = MC_CAMERA_GLOW
    parts = {"Body": (body, (0, 0, 8)), "Eyes": (eyes, (0, 0, 8))}
    for side, s in (("Left", 1), ("Right", -1)):
        for end, d in (("Front", -1), ("Back", 1)):
            rotor = {}
            ci, cj = (12 if s > 0 else -12), (10 if d > 0 else -10)
            for a in range(-6, 6):
                rotor[(ci + a, cj, 12)] = MC_ROTOR
                rotor[(ci, cj + a, 12)] = MC_ROTOR
            parts[f"{side}{end}Rotor"] = (rotor, (ci, cj, 12))
    return parts


# --- Spitter: Vlammenwerper ------------------------------------------------------------------------
def flamethrower():
    """A soldier in a scorched fireproof suit and gas mask, fuel tanks on his back, a burning nozzle."""
    suit = lambda i, j, k: MC_SOOT if (i * 7 + j * 3 + k * 5) % 13 == 0 else (MC_SUIT_DARK if (i + k) % 7 == 0 else MC_SUIT)
    parts = {}
    leg = {}
    box(leg, 1, 6, -3, 2, 3, 13, suit)
    box(leg, 1, 6, -6, 2, 0, 3, MC_BOOT)
    both(parts, "Leg", leg, (3.5, 0, 14))
    torso = {}
    box(torso, -7, 6, -4, 3, 14, 30, suit)
    box(torso, -8, 7, -5, 4, 15, 16, MC_STRAP)
    for x in (-4, 3):  # fuel tanks
        for k in range(14, 32):
            for i in range(x - 2, x + 2):
                for j in range(4, 8):
                    if math.hypot(i - x + .5, j - 5.5) < 2.3:
                        torso[(i, j, k)] = MC_TANK if k not in (17, 28) else MC_TANK_BAND
    tube(torso, [(3, 6, 15, .8), (-6, 4, 14, .8), (-10, 0, 18, .8)], lambda i, j, k: MC_HOSE)
    parts["Torso"] = (torso, (0, 0, 14))
    zombie_head(parts, helmet=False, mask=True)
    hood = {}
    box(hood, -6, 5, -6, 5, 37, 41, suit)
    box(hood, -6, -6, -5, 5, 31, 37, suit)
    box(hood, 5, 5, -5, 5, 31, 37, suit)
    box(hood, -6, 5, 5, 5, 31, 37, suit)
    head, joint = parts["Head"]
    head.update(hood)
    left = {}
    box(left, 7, 11, -8, 2, 22, 30, suit)
    box(left, 8, 10, -11, -9, 20, 24, MC_GLOVE)
    parts["LeftArm"] = (left, (9, 0, 28))
    right = {}
    tube(right, [(-10, 0, 28, 2.2), (-11, -6, 26, 2), (-11, -10, 26, 1.8)], suit)
    box(right, -12, -10, -13, -11, 25, 27, MC_GLOVE)
    box(right, -12, -10, -26, -12, 25, 26, MC_GUN)  # flamethrower lance
    box(right, -13, -9, -28, -27, 24, 27, MC_STEEL_DARK)
    box(right, -12, -10, -30, -29, 25, 26, MC_FLAME_GLOW)
    right[(-11, -31, 26)] = MC_FLAME_GLOW
    parts["RightArm"] = (right, (-10, 0, 28))
    return parts


# --- Exploder: Mijnzombie --------------------------------------------------------------------------
def mine_zombie():
    """A bloated zombie with an anti-tank mine strapped to his chest; the blinking light is the fuse."""
    def flesh(i, j, k):
        n = (i * 7 + j * 3 + k * 5) % 17
        return MC_BLOAT_DARK if n == 0 else (MC_BLOAT_LIGHT if n < 4 else MC_BLOAT)

    body = {}
    ellipsoid(body, (0, 0, 15), (9.5, 8.5, 10), flesh)
    for (i, j, k) in list(body):  # torn uniform on top
        if k > 18 and (i * 3 + k) % 5:
            body[(i, j, k)] = camo(i, j, k)
    ellipsoid(body, (0, -1, 26), (5.5, 5.5, 5), skin)
    front = front_of(body)
    for i in range(-5, 5):  # the mine: a flat round disc on the belly
        for k in range(9, 19):
            if math.hypot(i + .5, k - 14) < 5:
                j = front.get((i, k))
                if j is not None:
                    body[(i, j - 1, k)] = MC_MINE_DARK if math.hypot(i + .5, k - 14) > 4 else MC_MINE
                    body[(i, j - 2, k)] = MC_MINE
    for i in range(-10, 10):  # straps round the body
        for k in (12, 16):
            j = front.get((i, k))
            if j is not None:
                body[(i, j, k)] = MC_STRAP
    for i in (-2, 1):
        body[(i, front[(i, 25)], 25)] = MC_MOUTH
    eyes = {}
    for i in (-2, 1):
        eyes[(i, front[(i, 28)] - 1, 28)] = EYE
    fuse = {}
    j = front[(0, 14)] - 3
    box(fuse, -1, 0, j, j, 13, 14, MC_FUSE_GLOW)
    parts = {"Body": (body, (0, 0, 8)), "Eyes": (eyes, (0, 0, 8)), "Fuse": (fuse, (0, j, 14))}
    leg = {}
    box(leg, 2, 6, -2, 2, 2, 8, camo)
    box(leg, 1, 7, -5, 2, 0, 2, MC_BOOT)
    both(parts, "Leg", leg, (4, 0, 8))
    arm = {}
    tube(arm, [(9, 0, 19, 2.4), (13, -3, 15, 2.2), (13, -8, 13, 2)], lambda i, j, k: skin(i, j, k) if k < 16 else camo(i, j, k))
    for i in (11, 13, 15):
        box(arm, i, i, -12, -10, 12, 13, skin)
    both(parts, "Arm", arm, (9, 0, 19))
    return parts


# --- ShieldBearer: Oproeragent ---------------------------------------------------------------------
def riot_soldier():
    """A military policeman in black armour behind a ballistic shield with a view port."""
    armour = lambda i, j, k: MC_ARMOUR_LIGHT if (i + k) % 11 == 0 else MC_ARMOUR
    parts = {}
    soldier_legs(parts)
    torso = {}
    box(torso, -7, 6, -4, 3, 14, 30, camo)
    box(torso, -8, 7, -5, 4, 16, 30, armour)
    box(torso, -8, 7, -6, -6, 23, 24, MC_MP_WHITE)
    parts["Torso"] = (torso, (0, 0, 14))
    zombie_head(parts, helmet=False)
    head, joint = parts["Head"]
    for k in range(36, 44):
        disc(head, 6.4 if k < 43 else 5, k, k, MC_ARMOUR, (0, -1))
    for i in range(-6, 6):
        for k in range(38, 42):
            head[(i, -8, k)] = MC_VISOR
    left = {}
    box(left, 7, 11, -8, 2, 24, 30, armour)
    box(left, 8, 10, -11, -9, 24, 27, MC_GLOVE)
    parts["LeftArm"] = (left, (9, 0, 28))
    right = {}
    box(right, -12, -8, -3, 2, 18, 30, armour)
    box(right, -11, -9, -2, 1, 15, 17, MC_GLOVE)
    box(right, -11, -10, -2, -1, 3, 16, MC_GUN)
    parts["RightArm"] = (right, (-10, 0, 28))
    shield = {}
    for i in range(-12, 12):
        for k in range(1, 36):
            if i in (-12, 11) or k in (1, 35):
                c = MC_SHIELD_DARK
            elif 26 < k < 31 and -6 < i < 5:
                c = MC_SHIELD_GLASS  # view port
            elif 12 < k < 16:
                c = MC_MP_WHITE if (i + 13) % 4 else MC_SHIELD_DARK
            else:
                c = MC_SHIELD if (i * 5 + k * 3) % 19 else MC_SHIELD_DARK
            box(shield, i, i, -14, -13, k, k, c)
    for i, k in ((-6, 9), (4, 20), (5, 21), (-8, 26)):  # bullet dents
        shield[(i, -15, k)] = MC_STEEL_LIGHT
    parts["Shield"] = (shield, (0, -10, 17))
    parts["ShieldCracks"] = (shield_cracks(shield, CRACKS), (0, -10, 17))
    return parts


# --- Healer: Legerarts -----------------------------------------------------------------------------
def medic():
    """An army doctor in a blood-stained white coat over his fatigues, a green cross that glows."""
    coat = lambda i, j, k: MC_BLOOD if (i * 7 + j * 3 + k * 5) % 19 == 0 else (MC_COAT_DARK if (i + k) % 9 == 0 else MC_COAT)
    torso = {}
    for side in (1, -1):  # legs as part of the floating body
        x0 = 1 if side > 0 else -7
        box(torso, x0, x0 + 5, -3, 2, 3, 13, camo)
        box(torso, x0, x0 + 5, -6, 2, 0, 3, MC_BOOT)
    box(torso, -7, 6, -4, 3, 14, 30, camo)
    box(torso, -8, 7, -5, 4, 10, 30, coat)  # long coat
    box(torso, -1, 0, -5, -5, 10, 30, MC_COAT_DARK)
    box(torso, 7, 7, -4, 3, 26, 28, MC_MEDIC_BAND)  # red cross armband
    box(torso, -6, 5, 4, 7, 16, 26, MC_POUCH)  # medic bag on the back
    parts = {"Torso": (torso, (0, 0, 14))}
    cross = {}
    box(cross, -1, 0, -6, -6, 20, 27, MC_CROSS_GLOW)
    box(cross, -3, 2, -6, -6, 23, 24, MC_CROSS_GLOW)
    parts["Cross"] = (cross, (0, 0, 14))
    zombie_head(parts, helmet=False)
    head, joint = parts["Head"]
    box(head, -4, 3, -8, -7, 31, 34, MC_MASK_SURGICAL)  # surgical mask
    box(head, -5, 4, -6, 4, 40, 40, MC_HAIR)
    left = {}
    box(left, 7, 11, -8, 2, 22, 30, coat)
    box(left, 8, 10, -11, -9, 21, 24, MC_GLOVE_LATEX)
    parts["LeftArm"] = (left, (9, 0, 28))
    right = {}
    box(right, -12, -8, -3, 2, 18, 30, coat)
    box(right, -11, -9, -3, 1, 15, 17, MC_GLOVE_LATEX)
    box(right, -11, -10, -12, -4, 15, 16, MC_SYRINGE)  # a big syringe
    box(right, -11, -10, -14, -13, 15, 16, MC_CROSS_GLOW)
    parts["RightArm"] = (right, (-10, 0, 28))
    return parts


# --- Giant: Pantserreus ----------------------------------------------------------------------------
def armour_giant():
    """A huge soldier in a bomb-disposal suit: thick plates, a dark visor and enormous padded arms."""
    plate = lambda i, j, k: MC_SOOT if (i * 3 + j * 5 + k * 7) % 31 == 0 else (MC_EOD_DARK if k % 6 == 0 or (i + k) % 13 == 0 else MC_EOD)
    parts = {}
    leg = {}
    box(leg, 2, 8, -3, 3, 3, 14, plate)
    box(leg, 1, 9, -7, 4, 0, 3, MC_BOOT)
    box(leg, 2, 8, -4, -4, 7, 10, MC_EOD_DARK)
    both(parts, "Leg", leg, (5, 0, 15))
    torso = {}
    box(torso, -10, 9, -5, 5, 15, 32, plate)
    box(torso, -11, 10, -7, -6, 17, 31, plate)  # chest plate
    box(torso, -3, 2, -8, -8, 22, 27, MC_EOD_DARK)
    box(torso, -11, 10, -6, 6, 32, 34, MC_EOD_DARK)  # collar
    box(torso, -6, 5, 6, 9, 18, 30, MC_POUCH)  # radio pack
    box(torso, 3, 3, 9, 9, 31, 38, MC_STEEL_DARK)  # aerial
    box(torso, -8, -7, -8, -8, 28, 29, MC_WARN_GLOW)  # status light
    parts["Torso"] = (torso, (0, 0, 15))
    head = {}
    box(head, -6, 5, -7, 4, 34, 44, plate)  # big helmet
    box(head, -5, 4, -8, -8, 36, 42, MC_VISOR)
    box(head, -6, 5, -8, -8, 35, 35, MC_EOD_DARK)
    eyes = eye_boxes((-4, -3, 2, 3), -9, -9, 39, 39)
    parts["Head"] = (head, (0, -1, 34))
    parts["Eyes"] = (eyes, (0, -1, 34))
    arm = {}
    box(arm, 10, 16, -4, 4, 19, 33, plate)
    box(arm, 10, 17, -5, 5, 12, 18, MC_GLOVE)
    both(parts, "Arm", arm, (13, 0, 31))
    return parts


ROLES = [
    ("Soldier", soldier, VOXEL), ("GuardDog", guard_dog, VOXEL), ("ArmyDrone", drone, VOXEL), ("Flamethrower", flamethrower, VOXEL),
    ("MineZombie", mine_zombie, VOXEL), ("RiotSoldier", riot_soldier, VOXEL), ("ArmyMedic", medic, VOXEL), ("ArmourGiant", armour_giant, BIG),
]
