# The seven attachments (Config/Attachments.slots), small add-ons that sit on every weapon. Same
# palette and voxel size as weapon_shapes, so the weapon texture fits. The origin is the point that
# touches the weapon (Config/AttachmentMounts gives that point per weapon). (i, f, u) as in
# weapon_shapes: sideways (+ = left of the player), forwards (-Y), up. Voxels in W_TIER_GLOW become
# `BodyGlow`: the game gives them the colour of the rarity, glowing from tier B.
import weapon_shapes as w
from weapon_shapes import bar, rod, bore, copper, steel, black

import voxel_kit as kit

globals().update(kit.COLORS)

VOXEL = w.VOXEL
GLOW = W_TIER_GLOW


def done(v):
    return {"Body": (v, (0, 0, 0))}


def sight():
    """A reflex sight: an open copper ring you look through while aiming. The game puts the middle of
    its hole (u 3.5 from the origin) exactly on the crosshair line, so it frames the crosshair."""
    v = {}
    bar(v, 2, -3, 3, 0, 0, black(0, 0))
    for f in (-3, 3):
        v[(-2, -f, 0)] = v[(1, -f, 0)] = GLOW
    for f in (-1, 0):
        for i in range(-4, 4):
            for u in range(1, 7):
                hole = -3 <= i <= 2 and 2 <= u <= 5
                if not hole and not (i in (-4, 3) and u in (1, 6)):
                    v[(i, -f, u)] = W_BLACK if u == 1 else copper(i, f, u)
    for i in (-1, 0):
        v[(i, 0, 6)] = v[(i, 1, 6)] = GLOW
    v[(-4, 0, 3)] = v[(3, 0, 3)] = W_RED  # little lamps on the sides
    return done(v)


def barrel():
    """A suppressor screwed on the muzzle: from the origin forwards."""
    v = {}
    rod(v, 0, 1, 0, 1.3, W_STEEL_DARK)
    rod(v, 2, 11, 0, 2.2, steel(-2, 1))
    rod(v, 5, 6, 0, 2.4, lambda i, f, u: GLOW)
    for f in (3, 9):
        rod(v, f, f, 0, 2.3, copper)
    bore(v, 11, 0, 1)
    return done(v)


def magazine():
    """An extension under the magazine: a copper-bound box from the origin down."""
    v = {}
    bar(v, 2, -2, 3, -4, -1, black(-4, -1))
    bar(v, 2, -2, 3, -5, -5, W_COPPER_DARK)
    for f in (-2, 3):
        for u in (-4, -3, -2):
            v[(-2, -f, u)] = v[(1, -f, u)] = W_COPPER
    for u in (-3, -2):
        v[(-3, 0, u)] = v[(2, 0, u)] = GLOW
        v[(-3, -1, u)] = v[(2, -1, u)] = GLOW
    return done(v)


def foregrip():
    """A vertical grip under the barrel: a rail plate and a round handle with rope."""
    v = {}
    bar(v, 1, -2, 2, -1, -1, W_BLACK_DARK)
    rod_v = {}
    for u in range(-9, -1):
        for f in range(-1, 2):
            for i in range(-1, 1):
                rod_v[(i, -f, u)] = w.rope_round(i, f, u) if -8 <= u <= -3 else W_BLACK
    v.update(rod_v)
    for f in range(-1, 2):
        for i in (-2, 1):
            v[(i, -f, -5)] = GLOW
    bar(v, 1, -1, 1, -10, -10, W_COPPER)
    return done(v)


def rear_grip():
    """A rubber backstrap on the back of the pistol grip: from the origin backwards (+Y)."""
    v = {}
    for f in (-1, -2):
        for u in range(-4, 4):
            for i in range(-3, 3):
                if f == -2 and i in (-3, 2) and u in (-4, 3):
                    continue
                v[(i, -f, u)] = W_COPPER if u in (-4, 3) else (W_BLACK_DARK if u % 2 else W_BLACK)
    for u in (-1, 0):
        for i in range(-3, 3):
            v[(i, 2, u)] = GLOW
    return done(v)


def stock():
    """A recoil pad at the back: from the origin backwards (+Y), a rubber plate in a copper frame."""
    v = {}
    for f in (-1, -2, -3):
        for u in range(-4, 4):
            for i in range(-2, 2):
                back = f == -3
                rim = i in (-2, 1) or u in (-4, 3)
                v[(i, -f, u)] = (W_COPPER if rim else W_BLACK_DARK) if back else (GLOW if f == -2 and rim else W_BLACK)
    return done(v)


def laser():
    """A laser box on the left side of the barrel: from the origin to the left (+i), red lens at the front."""
    v = {}
    for f in range(-2, 5):
        for u in (-1, 0):
            for i in (0, 1, 2):
                v[(i, -f, u)] = W_BLACK_LIGHT if u == 0 else W_BLACK
    for f in range(-1, 3):
        v[(2, -f, 0)] = GLOW
    v[(1, -5, -1)] = v[(1, -5, 0)] = W_RED
    v[(2, -5, 0)] = W_RED
    v[(1, 3, 0)] = W_COPPER_LIGHT  # switch at the back
    return done(v)


ROLES = [("AttachmentSight", sight, VOXEL), ("AttachmentBarrel", barrel, VOXEL), ("AttachmentMagazine", magazine, VOXEL),
         ("AttachmentForegrip", foregrip, VOXEL), ("AttachmentRearGrip", rear_grip, VOXEL), ("AttachmentStock", stock, VOXEL),
         ("AttachmentLaser", laser, VOXEL)]
