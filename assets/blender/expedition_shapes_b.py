# The enemies of Schrootexpeditie area 2, the industrial factory: Fabrieksarbeider (Walker),
# Schroothond (Runner), Lasser (Spitter), Gasvatzombie (Exploder), Bewaker (ShieldBearer) and
# Heftruckreus (Giant). Same rules as expedition_shapes_a.py (front = -j, +i = the enemy's left,
# k up, joints in voxels); the colours come from voxel_kit.STORY_COLORS["ExpeditionB"].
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
    return FB_SKIN_DARK if n == 0 else (FB_SKIN_LIGHT if n > 7 else FB_SKIN_MID)


def oily(base, dark):
    return lambda i, j, k: FB_OIL if (i * 7 + j * 3 + k * 5) % 23 == 0 else (dark if (i + k) % 9 == 0 else base)


# --- Walker: Fabrieksarbeider ----------------------------------------------------------------------
def factory_worker():
    """A factory worker in blue overalls, a dented hard hat and ear defenders, a lunchbox in one hand."""
    suit = oily(FB_OVERALL, FB_OVERALL_DARK)
    parts = {}
    leg = {}
    box(leg, 1, 6, -3, 2, 3, 13, suit)
    box(leg, 1, 6, -6, 2, 0, 3, FB_BOOT)
    box(leg, 1, 6, -6, -4, 3, 3, FB_STEELCAP)
    both(parts, "Leg", leg, (3.5, 0, 14))
    torso = {}
    box(torso, -7, 6, -4, 3, 14, 30, suit)
    box(torso, -8, 7, -5, 4, 17, 18, FB_BELT)
    box(torso, -4, 3, -5, -5, 20, 27, suit)  # bib
    box(torso, 1, 3, -6, -6, 24, 26, FB_BADGE)  # ID card
    torso[(2, -7, 25)] = FB_BADGE_PHOTO
    for i in (-4, 3):
        box(torso, i, i, -5, -5, 27, 30, FB_OVERALL_DARK)
    box(torso, -7, 6, 4, 4, 22, 25, FB_HIVIS)  # reflective band on the back
    for i, j, k in ((5, -5, 21), (-6, -5, 16), (4, 4, 27), (-3, -5, 28)):
        torso[(i, j, k)] = FB_OIL
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    box(head, -5, 4, -6, 4, 31, 39, skin)
    box(head, -4, 3, -7, -7, 31, 33, FB_MOUTH)
    for i in (-2, 1):
        head[(i, -7, 33)] = FB_TOOTH
    for k in range(39, 44):  # hard hat with a brim and a dent
        disc(head, 6.6 if k == 39 else 5.6, k, k, lambda i, j, kk: FB_HELMET_DARK if (i + j) % 7 == 0 else FB_HELMET, (0, -1))
    box(head, -5, 4, -9, -7, 39, 39, FB_HELMET)
    head.pop((2, -6, 43), None)
    head.pop((3, -6, 43), None)
    for s in (-1, 1):  # ear defenders
        x0 = 5 if s > 0 else -7
        box(head, x0, x0 + 1, -3, 1, 34, 38, FB_EARMUFF)
        box(head, x0, x0 + 1, -1, -1, 39, 40, FB_EARMUFF)
    eyes = eye_boxes((-4, -3, 2, 3), -7, -7, 36, 37)
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    left = {}
    box(left, 7, 11, -12, 2, 25, 30, suit)
    box(left, 8, 10, -16, -13, 26, 28, FB_GLOVE)
    for i in (7, 9, 11):
        box(left, i, i, -20, -17, 26, 26, skin)
    parts["LeftArm"] = (left, (9, 0, 28))
    right = {}
    box(right, -12, -8, -3, 2, 18, 30, suit)
    box(right, -11, -9, -3, 1, 15, 17, FB_GLOVE)
    box(right, -13, -7, -4, 1, 8, 13, FB_LUNCHBOX)  # lunchbox
    box(right, -13, -7, -4, 1, 12, 13, FB_LUNCHBOX_DARK)
    box(right, -11, -9, -2, -1, 14, 14, FB_STEEL_DARK)
    parts["RightArm"] = (right, (-10, 0, 28))
    return parts


# --- Runner: Schroothond ---------------------------------------------------------------------------
def scrap_hound():
    """A robot dog welded from scrap: rusty plates, springs for knees, one glowing red eye."""
    def plate(i, j, k):
        if j % 4 == 0 and k % 4 == 0:
            return FB_RIVET
        n = (i * 5 + j * 3 + k * 7) % 23
        if j % 4 == 0:
            return FB_STEEL_DARK  # seams between the plates
        return FB_RUST if n < 3 or ((j // 4) + i) % 5 == 0 else FB_STEEL

    body = {}
    box(body, -4, 3, -6, 9, 10, 17, plate)
    box(body, -5, 4, -9, -4, 9, 18, plate)  # chest
    box(body, -2, 1, -3, 7, 18, 18, FB_STEEL_DARK)  # spine
    for j in (-1, 3, 7):
        box(body, -2, 1, j, j, 19, 19, FB_RIVET)
    for i, j in ((4, 2), (-5, 5)):  # holes where cables hang out
        for k in (12, 13):
            body[(i, j, k)] = FB_CABLE
    hang(body, 4, 2, 11, 3, FB_CABLE)
    hang(body, -5, 5, 11, 4, FB_CABLE_RED)
    head = {}
    box(head, -3, 2, -17, -10, 14, 20, plate)
    box(head, -2, 1, -23, -18, 13, 17, plate)  # snout
    box(head, -2, 1, -23, -18, 12, 12, FB_STEEL_DARK)  # jaw
    for i in (-2, 1):
        box(head, i, i, -23, -19, 13, 13, FB_TOOTH_METAL)
    for s in (-1, 1):  # sheet-metal ears
        x = 2 if s > 0 else -3
        box(head, x, x, -12, -11, 21, 24, FB_RUST)
    box(head, 2, 2, -16, -15, 17, 18, FB_STEEL_DARK)  # empty socket on the right of its face
    eyes = {}
    box(eyes, -3, -3, -17, -17, 17, 18, FB_EYE_GLOW)  # the one eye glows
    parts = {"Body": (body, (0, 0, 11)), "Head": (head, (0, -9, 15)), "Eyes": (eyes, (0, -9, 15))}
    fore = {}
    box(fore, 3, 4, -8, -7, 6, 10, plate)
    for k in range(2, 6):  # spring
        fore[(3 + k % 2, -8, k)] = FB_SPRING
        fore[(4 - k % 2, -7, k)] = FB_SPRING
    box(fore, 2, 5, -10, -6, 0, 1, FB_STEEL_DARK)
    both(parts, "FrontLeg", fore, (4, -7, 11))
    hind = {}
    box(hind, 3, 5, 6, 10, 8, 13, plate)
    box(hind, 3, 4, 8, 9, 4, 7, plate)
    for k in range(2, 4):
        hind[(3, 9, k)] = FB_SPRING
        hind[(4, 8, k)] = FB_SPRING
    box(hind, 2, 5, 6, 10, 0, 1, FB_STEEL_DARK)
    both(parts, "BackLeg", hind, (4, 8, 12))
    tail = {}
    tube(tail, [(0, 10, 16, 1.2), (0, 13, 19, 1), (0, 15, 21, 1)], lambda i, j, k: FB_STEEL_DARK)  # exhaust pipe
    box(tail, -1, 0, 15, 16, 22, 22, FB_SOOT)
    parts["Tail"] = (tail, (0, 10, 16))
    return parts


# --- Spitter: Lasser -------------------------------------------------------------------------------
def welder():
    """A welder in a leather apron behind a dark mask; gas bottles on his back, a burning torch in hand."""
    shirt = oily(FB_SHIRT, FB_SHIRT_DARK)
    parts = {}
    leg = {}
    box(leg, 1, 6, -3, 2, 3, 13, lambda i, j, k: FB_JEANS if (i + k) % 8 else FB_JEANS_DARK)
    box(leg, 1, 6, -6, 2, 0, 3, FB_BOOT)
    both(parts, "Leg", leg, (3.5, 0, 14))
    torso = {}
    box(torso, -7, 6, -4, 3, 14, 30, shirt)
    for k in range(11, 29):  # leather apron, wider at the bottom
        half = 6 if k < 22 else 5
        box(torso, -half - 1, half, -5, -5, k, k, FB_LEATHER if (k * 3) % 7 else FB_LEATHER_DARK)
    for (i, k) in ((-3, 15), (2, 18), (4, 13), (-5, 21)):  # burn holes
        torso[(i, -5, k)] = FB_SOOT
    for x in (-4, 3):  # two gas bottles on his back
        for k in range(14, 33):
            for i in range(x - 2, x + 2):
                for j in range(4, 8):
                    if math.hypot(i - x + .5, j - 5.5) < 2.3:
                        torso[(i, j, k)] = (FB_BOTTLE_RED if x < 0 else FB_BOTTLE_BLUE) if k < 31 else FB_STEEL_DARK
    box(torso, -7, 6, 3, 3, 18, 19, FB_BELT)
    tube(torso, [(-4, 6, 33, .8), (-8, 4, 32, .8), (-10, 0, 28, .8)], lambda i, j, k: FB_CABLE)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    box(head, -5, 4, -6, 4, 31, 39, skin)
    box(head, -5, 4, -6, 4, 40, 40, FB_HAIR)
    box(head, -6, 5, -8, -7, 31, 40, FB_MASK)  # welding mask
    box(head, -6, 5, -8, 4, 40, 41, FB_MASK)
    box(head, -4, 3, -9, -9, 35, 36, FB_LENS)  # dark lens
    box(head, -6, -6, -7, 3, 32, 39, FB_MASK)
    box(head, 5, 5, -7, 3, 32, 39, FB_MASK)
    eyes = eye_boxes((-3, 2), -10, -10, 35, 35)
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    left = {}
    box(left, 7, 11, -3, 2, 18, 30, shirt)
    box(left, 7, 11, -4, 3, 14, 19, FB_GLOVE_LEATHER)  # big welding gloves
    parts["LeftArm"] = (left, (9, 0, 28))
    right = {}
    tube(right, [(-10, 0, 28, 2.2), (-11, -6, 26, 2), (-11, -10, 26, 1.8)], lambda i, j, k: FB_SHIRT)
    box(right, -13, -9, -14, -10, 24, 28, FB_GLOVE_LEATHER)
    box(right, -11, -11, -24, -13, 26, 27, FB_STEEL)  # torch
    box(right, -12, -10, -18, -16, 25, 28, FB_STEEL_DARK)
    box(right, -12, -10, -27, -25, 25, 28, FB_SPARK_GLOW)  # flame
    right[(-11, -28, 26)] = FB_SPARK_GLOW
    parts["RightArm"] = (right, (-10, 0, 28))
    return parts


# --- Exploder: Gasvatzombie ------------------------------------------------------------------------
def barrel_zombie():
    """A zombie stuck in a yellow gas barrel with a hazard sign; the hissing valve on top is the fuse."""
    def barrel(i, j, k):
        if k in (6, 13, 20):
            return FB_BARREL_DARK
        return FB_BARREL if (i * 3 + k * 5) % 19 else FB_RUST

    body = {}
    disc(body, 7.6, 3, 22, barrel, (0, 0))
    disc(body, 8, 6, 6, FB_BARREL_DARK, (0, 0))
    disc(body, 8, 20, 20, FB_BARREL_DARK, (0, 0))
    front = front_of(body)
    for i in range(-3, 3):  # hazard sign: a black flame on a red diamond
        for k in range(10, 17):
            if abs(i + .5) + abs(k - 13) < 4:
                j = front.get((i, k))
                if j is not None:
                    body[(i, j - 1, k)] = FB_SIGN_BLACK if abs(i + .5) + abs(k - 13) < 1.6 else FB_SIGN_RED
    for (i, k) in ((5, 9), (6, 10), (-6, 16), (4, 18)):  # dents
        j = front.get((i, k))
        if j is not None:
            body[(i, j, k)] = FB_BARREL_DARK
    head = {}  # the head pokes out of the top
    box(head, -4, 3, -4, 3, 23, 29, skin)
    box(head, -3, 2, -5, -5, 23, 24, FB_MOUTH)
    for i in (-2, 1):
        head[(i, -5, 25)] = FB_TOOTH
    for i, j, k in ((-4, -2, 27), (3, 1, 26), (-1, 3, 28)):
        head[(i, j, k)] = FB_GAS_SKIN
    body.update(head)
    eyes = eye_boxes((-3, 1), -5, -5, 27, 27)
    fuse = {}
    box(fuse, 4, 5, 2, 3, 23, 25, FB_STEEL_DARK)  # valve with a hissing green glow
    box(fuse, 3, 6, 1, 4, 26, 26, FB_STEEL)
    box(fuse, 4, 5, 2, 3, 27, 28, FB_GAS_GLOW)
    fuse[(5, 2, 29)] = FB_GAS_GLOW
    parts = {"Body": (body, (0, 0, 8)), "Eyes": (eyes, (0, 0, 8)), "Fuse": (fuse, (5, 3, 23))}
    leg = {}
    box(leg, 2, 5, -2, 2, 0, 3, skin)
    box(leg, 1, 6, -4, 2, 0, 1, FB_BOOT)
    both(parts, "Leg", leg, (4, 0, 4))
    arm = {}
    tube(arm, [(7, 0, 17, 1.8), (11, -3, 14, 1.6), (12, -8, 12, 1.5)], skin)
    for i in (10, 12, 14):
        box(arm, i, i, -11, -9, 11, 12, FB_GAS_SKIN)
    both(parts, "Arm", arm, (7, 0, 17))
    return parts


# --- ShieldBearer: Bewaker -------------------------------------------------------------------------
def guard():
    """A night guard in a grey uniform and cap, a torch on his belt, behind a riveted steel plate."""
    uni = lambda i, j, k: FB_GUARD_DARK if (i + k) % 11 == 0 else FB_GUARD
    parts = {}
    leg = {}
    box(leg, 1, 6, -3, 2, 3, 13, uni)
    box(leg, 1, 6, -6, 2, 0, 3, FB_BOOT)
    both(parts, "Leg", leg, (3.5, 0, 14))
    torso = {}
    box(torso, -7, 6, -4, 3, 14, 30, uni)
    box(torso, -8, 7, -5, 4, 14, 15, FB_BELT)
    box(torso, 4, 6, -6, -5, 10, 15, FB_STEEL_DARK)  # torch on the belt
    box(torso, 4, 6, -6, -6, 10, 10, FB_TORCH_GLOW)
    box(torso, 2, 4, -5, -5, 26, 28, FB_BADGE)
    box(torso, -6, -3, -5, -5, 26, 27, FB_GUARD_DARK)  # pocket
    box(torso, -7, -7, -4, 3, 22, 30, FB_GUARD_STRIPE)
    box(torso, 6, 6, -4, 3, 22, 30, FB_GUARD_STRIPE)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    box(head, -5, 4, -6, 4, 31, 39, skin)
    box(head, -3, 2, -7, -7, 31, 32, FB_MOUTH)
    box(head, -5, 4, -7, -6, 30, 31, FB_HAIR)  # stubble
    for k in range(39, 43):  # peaked cap
        disc(head, 5.8, k, k, FB_GUARD_DARK, (0, 0))
    box(head, -5, 4, -10, -7, 39, 39, FB_VISOR_BLACK)
    box(head, -1, 0, -7, -7, 41, 41, FB_BADGE)
    eyes = eye_boxes((-4, -3, 2, 3), -7, -7, 35, 36)
    parts["Head"] = (head, (0, 0, 31))
    parts["Eyes"] = (eyes, (0, 0, 31))
    left = {}
    box(left, 7, 11, -8, 2, 24, 30, uni)
    box(left, 8, 10, -11, -9, 24, 27, FB_GLOVE)
    parts["LeftArm"] = (left, (9, 0, 28))
    right = {}
    box(right, -12, -8, -3, 2, 18, 30, uni)
    box(right, -11, -9, -2, 1, 15, 17, FB_GLOVE)
    box(right, -11, -10, -2, -1, 3, 16, FB_BATON)  # nightstick
    parts["RightArm"] = (right, (-10, 0, 28))
    shield = {}
    for i in range(-12, 12):
        for k in range(1, 36):
            if i in (-12, 11) or k in (1, 35):
                c = FB_PLATE_DARK
            elif k < 7:
                c = FB_HAZARD_YELLOW if ((i + k) // 2) % 2 else FB_SIGN_BLACK  # hazard stripes at the bottom
            elif (i in (-10, 9)) and k % 6 == 3:
                c = FB_RIVET
            elif 26 < k < 31 and -4 < i < 3:
                c = FB_PLATE_DARK  # eye slit
            else:
                c = FB_PLATE if (i * 5 + k * 3) % 17 else FB_RUST
            box(shield, i, i, -14, -13, k, k, c)
    for i, k in ((-7, 12), (5, 20), (6, 21), (-3, 31)):  # weld seams
        shield[(i, -15, k)] = FB_SOOT
    parts["Shield"] = (shield, (0, -10, 17))
    parts["ShieldCracks"] = (shield_cracks(shield, CRACKS), (0, -10, 17))
    return parts


# --- Giant: Heftruckreus ---------------------------------------------------------------------------
def forklift_giant():
    """A huge zombie grown into the seat of a forklift: wheels for feet, the mast and forks in front."""
    paint = lambda i, j, k: FB_RUST if (i * 3 + j * 5 + k * 7) % 29 == 0 else (FB_FORK_YELLOW_DARK if (i + k) % 8 == 0 else FB_FORK_YELLOW)
    parts = {}
    leg = {}  # each "leg" is a wheel under the chassis, seen from the side as a rounded block
    for j in range(-6, 6):
        for k in range(0, 8):
            if math.hypot(j + .5, (k - 3.5) * 1.5) < 6.4:
                box(leg, 3, 9, j, j, k, k, FB_TIRE)
    box(leg, 9, 9, -2, 1, 2, 5, FB_STEEL)  # hub
    leg[(9, -1, 4)] = FB_RUST
    both(parts, "Leg", leg, (6, 0, 8))
    torso = {}
    box(torso, -10, 9, -6, 8, 8, 15, paint)  # chassis
    box(torso, -10, 9, 7, 12, 8, 20, FB_COUNTERWEIGHT)  # counterweight at the back
    box(torso, -9, 8, -5, 6, 16, 17, FB_SEAT)
    box(torso, -7, 6, -4, 3, 16, 32, skin)  # the zombie in the seat
    box(torso, -8, 7, -5, 4, 16, 24, lambda i, j, k: FB_OVERALL if (i + k) % 7 else FB_OVERALL_DARK)
    box(torso, -8, 7, 5, 6, 17, 30, FB_SEAT)
    for i in (-11, 10):  # roll cage
        box(torso, i, i, -7, -7, 16, 40, FB_STEEL_DARK)
        box(torso, i, i, 7, 7, 16, 40, FB_STEEL_DARK)
    box(torso, -11, 10, -7, 7, 40, 40, FB_STEEL_DARK)
    for i in (-6, 5):  # mast in front
        box(torso, i, i + 1, -9, -8, 8, 38, FB_STEEL)
    box(torso, -6, 6, -9, -8, 22, 23, FB_STEEL_DARK)
    box(torso, -6, 6, -9, -8, 29, 29, FB_STEEL_DARK)
    for i in (-5, 4):  # forks, with a broken pallet still on them
        box(torso, i, i + 1, -20, -10, 9, 9, FB_STEEL_DARK)
        box(torso, i, i + 1, -10, -10, 9, 15, FB_STEEL_DARK)
    box(torso, -6, 6, -18, -11, 10, 10, FB_PALLET)
    box(torso, -2, 1, -18, -15, 11, 12, FB_PALLET)
    box(torso, -9, -8, 8, 9, 21, 23, FB_WARN_GLOW)  # warning light on the cage
    hang(torso, 3, -9, 30, 5, FB_CABLE)
    parts["Torso"] = (torso, (0, 0, 8))
    head = {}
    box(head, -5, 4, -6, 3, 33, 41, skin)
    box(head, -4, 3, -7, -7, 33, 35, FB_MOUTH)
    for i in (-3, -1, 1, 2):
        head[(i, -7, 35)] = FB_TOOTH
    for k in range(41, 44):  # hard hat
        disc(head, 5.8 if k == 41 else 5, k, k, FB_HELMET, (0, -1))
    eyes = eye_boxes((-4, -3, 2, 3), -7, -7, 38, 38)
    parts["Head"] = (head, (0, -1, 33))
    parts["Eyes"] = (eyes, (0, -1, 33))
    arm = {}
    box(arm, 7, 11, -3, 3, 20, 31, lambda i, j, k: FB_OVERALL if k > 26 else skin(i, j, k))
    box(arm, 7, 12, -4, 4, 14, 19, FB_GLOVE)  # big fists
    both(parts, "Arm", arm, (9, 0, 29))
    return parts


ROLES = [
    ("FactoryWorker", factory_worker, VOXEL), ("ScrapHound", scrap_hound, VOXEL), ("Welder", welder, VOXEL),
    ("BarrelZombie", barrel_zombie, VOXEL), ("FactoryGuard", guard, VOXEL), ("ForkliftGiant", forklift_giant, BIG),
]
