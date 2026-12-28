# Defense maps, set J: what the enemies arrive in on the last five maps (Config/Arrivals,
# defense/client/ArrivalController). Own palette voxel_kit.STORY_COLORS["DefenseJ"]. Front is -Y,
# Roblox x = -i, a model stands on its lowest voxel. Part names the client moves: Ring1..8 of the
# whirlwind; Finger1..5 of the hand (hinge at HINGE_R, HINGE_K); WheelA/WheelB and Horses of the coach;
# LidTop/LidBottom and Iris of the eye; Bolt of the storm cloud.
import math

from defense_shapes_a import angle_of, disc, parts, polar
from island_shapes_a import wave
from voxel_kit import COLORS, box, ellipsoid

globals().update(COLORS)

MID = 0.5


def blob(vox, x, y, z, r, colour):
    """A small cube of about r voxels round (x, y, z)."""
    a, b, c = math.floor(x), math.floor(y), math.floor(z)
    box(vox, a - r, a + r - 1, b - r, b + r - 1, c - r, c + r - 1, colour)


# --- Desert: the whirlwind, 25 studs high ---------------------------------------------------------------------
def whirlwind():
    named = {}
    for n in range(8):
        ring = {}
        for k in range(n * 6, n * 6 + 6):
            r = 4 + (k / 48) ** 1.5 * 15
            for i in range(-22, 22):
                for j in range(-22, 22):
                    d = math.hypot(i + .5, j + .5)
                    if not r - 1.6 < d < r + .4:
                        continue
                    a = angle_of(i, j) + k * 9  # three arms that wind upwards
                    if a % 120 < 74 - (k % 6) * 4:
                        ring[(i, j, k)] = DJ_SAND_LIGHT if a % 120 < 16 else (DJ_SAND_DARK if wave(i, j, k, .5) > .7 else DJ_SAND)
        for m in range(3):  # stones and planks that fly along
            x, y = polar(n * 47 + m * 120, 6 + n * 2.1)
            blob(ring, x, y, n * 6 + 3, 1, DJ_WOOD if (n + m) % 3 == 0 else DJ_STONE)
        named[f"Ring{n + 1}"] = ring
    return parts(**named)


# --- Graveyard: a hand out of the ground, and the ghost coach ---------------------------------------------------
HINGE_R, HINGE_K = 8, 20  # voxels: 4 studs from the middle, 10 studs up


def ghost_hand():
    arm = {}
    for k in range(0, 15):  # two bones and rags round the wrist
        for i in (-4, 1):
            box(arm, i + (k > 11), i + 2 - (k > 11), -2, 1, k, k, DJ_BONE_DARK if k % 5 == 0 else DJ_BONE)
    disc(arm, 8, 11, 6, lambda i, j, k: DJ_RAG_DARK if (i * 3 + j) % 4 == 0 else DJ_RAG, 3)
    for n in range(9):
        x, y = polar(n * 40, 5.4)
        box(arm, math.floor(x), math.floor(x), math.floor(y), math.floor(y), 8 - (n * 7) % 5, 8, DJ_RAG_DARK)
    for k in range(14, 20):
        disc(arm, k, k, (4, 5.5, 7, 8, 8.6, 8.6)[k - 14], lambda i, j, kk: DJ_BONE_DARK if (i + 20) % 4 == 0 or kk == 14 else DJ_BONE)
    disc(arm, 19, 19, 5, lambda i, j, k: DJ_GHOST_GLOW)
    named = {"Arm": arm}
    for n in range(5):
        finger = {}
        long = 1 if n else .8
        for step in range(0, 46):  # out, up and curled over the palm
            t = step / 45
            bend = math.radians(20 + 125 * t)
            r = HINGE_R + math.sin(bend) * 4.2 - 1.4 - (max(0, t - .55) * 7)
            z = HINGE_K - 1 + t * 17 * long
            x, y = polar(n * 72 - 90, r)
            joint = min(abs(t - .36), abs(t - .7)) < .04
            blob(finger, x, y, z, 2 if joint or t < .08 else 1, DJ_BONE_DARK if joint else DJ_BONE)
        x, y = polar(n * 72 - 90, HINGE_R - 1.2)
        blob(finger, x, y, HINGE_K - 1 + 17 * long + 1, 1, DJ_GHOST_GLOW)
        named[f"Finger{n + 1}"] = finger
    return parts(**named)


def wheel(vox, i0, k0, r):
    for j in (-9, 8):
        for i in range(-r, r):
            for k in range(-r, r):
                d = math.hypot(i + .5, k + .5)
                a = math.degrees(math.atan2(k + .5, i + .5)) % 45
                if r - 1.8 < d < r or d < 1.6 or d < r and (a < 9 or a > 36) and d > 1:
                    vox[(i0 + i, j, k0 + k)] = DJ_GOLD if d < 1.6 else DJ_BLACK_LIGHT


def ghost_coach():
    body, wheels_a, wheels_b, horses = {}, {}, {}, {}
    box(body, -20, 9, -6, 5, 6, 7, DJ_BLACK_LIGHT)  # frame
    for k in range(8, 25):  # cabin, wider at the top
        out = 0 if k < 11 else (1 if k < 20 else 2)
        for i in range(-16 - out, 5 + out):
            for j in range(-6 - out, 6 + out):
                edge = i in (-16 - out, 4 + out) or j in (-6 - out, 5 + out)
                if edge or k in (8, 24):
                    body[(i, j, k)] = DJ_GOLD if k in (11, 20) and edge else (DJ_PURPLE if k > 20 else DJ_BLACK)
    for j in (-7, 6):  # windows, a door between them
        for i0 in (-14, -1):
            box(body, i0, i0 + 4, j, j, 13, 18, DJ_GHOST_GLOW)
            box(body, i0 + 2, i0 + 2, j, j, 13, 18, DJ_BLACK)
        for k in range(9, 20):
            box(body, -8, -3, j, j, k, k, DJ_PURPLE)
        box(body, -4, -4, j, j, 14, 14, DJ_GOLD)
    for n, k in enumerate((25, 26, 27)):
        box(body, -18 + n * 2, 6 - n * 2, -8 + n * 2, 7 - n * 2, k, k, DJ_BLACK_LIGHT if n else DJ_GOLD)
    for i in (-18, 6):
        for j in (-8, 7):
            box(body, i, i, j, j, 25, 29, DJ_GOLD)
    box(body, 7, 13, -5, 4, 12, 13, DJ_BLACK_LIGHT)  # seat of the driver
    box(body, 7, 8, -5, 4, 14, 18, DJ_PURPLE)
    box(body, 13, 15, -5, 4, 8, 11, DJ_BLACK)
    for j in (-8, 6):  # lanterns
        box(body, 8, 9, j, j + 1, 17, 20, DJ_GHOST_GLOW)
        box(body, 8, 9, j, j + 1, 21, 21, DJ_BLACK_LIGHT)
    box(body, 10, 36, -1, 0, 7, 7, DJ_WOOD)  # pole
    wheel(wheels_a, 8, 5, 5)
    wheel(wheels_b, -13, 7, 7)
    for side in (-6, 3):  # two ghost horses
        lo, hi = side - 1, side + 3
        box(horses, 19, 33, lo, hi, 9, 15, lambda i, j, k: DJ_GHOST_DARK if (i + k) % 5 == 0 else DJ_GHOST)
        for i, lift in ((19, 0), (22, 3), (29, 2), (32, 0)):
            for j in (lo, hi - 1):
                box(horses, i, i + 1, j, j + 1, 2 + lift, 8, DJ_GHOST)
                box(horses, i, i + 1, j, j + 1, 1 + lift, 1 + lift, DJ_GHOST_DARK)
        for n in range(8):
            box(horses, 31 + n // 2, 34 + n // 2, lo + 1, hi - 1, 14 + n, 14 + n, DJ_GHOST)
            box(horses, 29 + n // 2, 30 + n // 2, side + 1, side + 1, 15 + n, 16 + n, DJ_GHOST_GLOW)
        box(horses, 35, 41, lo + 1, hi - 1, 19, 22, DJ_GHOST)
        box(horses, 34, 36, lo + 1, hi - 1, 23, 23, DJ_GHOST_DARK)
        for j in (lo, hi):
            box(horses, 37, 37, j, j, 21, 21, DJ_GHOST_GLOW)
        for n in range(6):
            box(horses, 17 - n // 2, 18 - n // 2, side + 1, side + 1, 14 - n, 15 - n, DJ_GHOST_GLOW)
    return parts(Body=body, WheelA=wheels_a, WheelB=wheels_b, Horses=horses)


# --- Jungle: a liana of 40 studs out of the leaves ------------------------------------------------------------
def liana():
    rope, leaves = {}, {}
    for k in range(0, 80):
        x, y = math.sin(k * .22) * 1.1, math.cos(k * .17) * 1.1
        blob(rope, x, y, k + 1, 1, DJ_VINE_DARK if k % 7 < 2 else DJ_VINE)
        if k % 9 == 4:
            s = 1 if k % 2 else -1
            for n in range(4):
                box(leaves, math.floor(x) + s * (2 + n) - 1, math.floor(x) + s * (2 + n), math.floor(y) - 1, math.floor(y) + 1 - n // 2, k + n // 2, k + n // 2, DJ_LEAF_LIGHT if n > 1 else DJ_LEAF)
    box(rope, -2, 1, -2, 1, 0, 3, DJ_VINE_DARK)  # the knot
    for n in range(7):
        x, y = polar(n * 60, 8 if n else 0)
        ellipsoid(leaves, (round(x), round(y), 80 + (n % 3) * 2), (9, 9, 5), lambda i, j, k: DJ_LEAF_LIGHT if wave(i, j, k, .6) > .9 else (DJ_LEAF_DARK if k < 79 else DJ_LEAF))
    for n in range(4):
        x, y = polar(n * 90 + 30, 11)
        blob(leaves, x, y, 76, 1, DJ_FLOWER)
    return parts(Rope=rope, Leaves=leaves)


# --- Clouds: a thunder cloud with its lightning (Bolt hangs 38 studs below it) -----------------------------------
def storm_cloud():
    body, bolt = {}, {}
    for x, y, z, r in ((0, 0, 82, 9), (-10, 2, 80, 7), (10, -1, 80, 7), (-4, -6, 80, 7), (5, 6, 80, 7), (-15, 0, 78, 5), (16, 1, 78, 5), (2, -2, 87, 6)):
        ellipsoid(body, (x, y, z), (r, r, r * .72), lambda i, j, k: DJ_CLOUD_LIGHT if k > 84 else (DJ_CLOUD_DARK if k < 78 or wave(i, j, k, .5) > 1.1 else DJ_CLOUD))
    x = 0
    for k in range(77, -1, -1):
        x += (.62 if (k // 11) % 2 else -.62)
        i = math.floor(x)
        box(bolt, i - 1, i + 1, -1, 0, k, k, DJ_BOLT_GLOW)
        bolt[(i, 0, k)] = DJ_BOLT
        if k % 11 == 5 and k > 12:
            s = 1 if (k // 11) % 2 else -1
            for n in range(9):
                bolt[(i + s * (2 + n), -1, k - n)] = DJ_BOLT_GLOW
    return parts(Body=body, Bolt=bolt)


# --- Abyss: the big eye, 20 studs --------------------------------------------------------------------------------
def void_eye():
    ball, iris, top, bottom, tendrils = {}, {}, {}, {}, {}
    mid = 24

    def white(i, j, k):
        vein = abs(math.sin(math.atan2(k + .5 - mid, i + .5) * 6 + math.hypot(i, k - mid) * .3)) < .16
        return DJ_VEIN if vein else (DJ_EYE_DARK if j > 4 else DJ_EYE)

    ellipsoid(ball, (0, 0, mid), (17, 17, 17), white)
    for i in range(-11, 11):
        for k in range(-11, 11):
            d = math.hypot(i + .5, k + .5)
            if d > 10.5:
                continue
            j = -math.floor(math.sqrt(17.6 ** 2 - d * d)) - 1
            slit = abs(i + .5) < 2.6 - abs(k + .5) * .22 or d < 2
            for n in range(2):
                iris[(i, j + n, mid + k)] = DJ_BLACK if slit or d > 9.5 else (DJ_IRIS if (int(angle_of(i, k) / 12) + int(d / 3)) % 2 else DJ_IRIS_GLOW)
    for vox, sign in ((top, 1), (bottom, -1)):  # lids: half a shell each
        for i in range(-21, 21):
            for j in range(-21, 21):
                for k in range(-21, 21):
                    d = math.sqrt((i + .5) ** 2 + (j + .5) ** 2 + (k + .5) ** 2)
                    if 18.6 < d < 20.6 and (k + .5) * sign > 0 and j < 9:
                        rim = abs(k + .5) < 2
                        vox[(i, j, mid + k)] = DJ_LID_LIGHT if rim else (DJ_LID_DARK if wave(i, j, k, .5) > .7 else DJ_LID)
        for n in range(-4, 5):  # lashes: thorns
            x = n * 4
            y = -math.sqrt(max(0, 20 ** 2 - x * x))
            for m in range(5):
                box(vox, x, x + (m < 3), math.floor(y) - m, math.floor(y) - m, mid + sign * (1 + m // 2) - (sign < 0), mid + sign * (1 + m // 2) - (sign < 0), DJ_THORN)
    for n in range(8):  # arms of shadow behind it
        for step in range(40):
            t = step / 39
            a = n * 45 + math.sin(t * 5 + n) * 16
            r = 15 + t * 17
            x, z = math.cos(math.radians(a)) * r, math.sin(math.radians(a)) * r
            blob(tendrils, x, 9 + t * 4, mid + z, 2 if t < .5 else 1, DJ_LID_DARK if step % 5 else DJ_LID)
        blob(tendrils, x, 13, mid + z, 1, DJ_IRIS_GLOW)
    return parts(Ball=ball, Iris=iris, LidTop=top, LidBottom=bottom, Tendrils=tendrils)


ROLES = [
    ("Whirlwind", whirlwind, MID), ("GhostHand", ghost_hand, MID), ("GhostCoach", ghost_coach, MID),
    ("Liana", liana, MID), ("StormCloud", storm_cloud, MID), ("VoidEye", void_eye, MID),
]
