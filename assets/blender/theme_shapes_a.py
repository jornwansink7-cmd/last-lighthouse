# Own enemies of the first three Defense locations: Neon, Volcano and Moon (block 3a).
# Same rules as enemy_shapes.py. Voxels in a glowing colour (voxel_kit.GLOWING) are split off into a
# part "<Part>Glow" by build_enemies.py; a part can have one glowing colour.
import math

import voxel_kit as kit
from voxel_kit import box, cracks, ellipsoid, front_of, hang, limb, mirror, paint, planks, ramp, rng, speckle

globals().update(kit.COLORS)

VOXEL = 0.125
BIG = 0.375


def both(parts, name, vox, joint):
    """Adds Left<name> (given, +X) and its mirror image Right<name>."""
    parts["Left" + name] = (vox, joint)
    parts["Right" + name] = (mirror(vox), (-joint[0], joint[1], joint[2]))


def eye_boxes(columns, j0, j1, k0, k1):
    eyes = {}
    for i in columns:
        box(eyes, i, i, j0, j1, k0, k1, EYE)
    return eyes


# --- Neon --------------------------------------------------------------------------------------
def neon_zombie():
    """Half zombie, half robot: steel right side, a glowing core, arms stretched out."""
    flesh = ramp([(10, ZOMBIE_DARK), (26, ZOMBIE_MID), (99, ZOMBIE_LIGHT)])
    steel = ramp([(8, STEEL_DEEP), (20, STEEL_DARK), (99, STEEL_MID)], .05)
    parts = {}
    left = {}
    box(left, 1, 5, -3, 2, 0, 13, flesh)
    box(left, 1, 5, -3, 2, 7, 13, NAVY)
    for i in range(1, 6):
        hang(left, i, -3, 7, 1 + i % 3, NAVY)
    box(left, 1, 5, -5, 2, 0, 1, LEATHER)
    parts["LeftLeg"] = (left, (3, 0, 14))
    right = {}
    box(right, -5, -2, -2, 1, 2, 13, steel)
    box(right, -6, -2, -5, 2, 0, 1, STEEL_LIGHT)
    box(right, -6, -1, -3, 2, 6, 8, STEEL_LIGHT)  # knee
    box(right, -5, -3, -4, -4, 7, 7, NEON_CYAN)
    parts["RightLeg"] = (right, (-3, 0, 14))
    torso = {}
    box(torso, 0, 7, -4, 3, 14, 29, flesh)
    box(torso, -8, -1, -4, 3, 14, 29, steel)
    for i in range(0, 8):  # torn shirt on the flesh side
        for j in range(-4, 4):
            for k in range(18 + (i * 3 + j * 5) % 4, 30):
                torso[(i, j, k)] = NEON_SHIRT if k % 5 else NAVY
    box(torso, -8, 7, -4, 3, 14, 15, STEEL_DEEP)
    box(torso, -4, 2, -5, -5, 20, 26, STEEL_DEEP)  # core
    box(torso, -3, 1, -5, -5, 21, 25, NEON_CYAN)
    box(torso, -2, 0, -5, -5, 22, 24, STEEL_DEEP)
    torso[(-1, -5, 23)] = NEON_CYAN
    for k in (17, 18, 27, 28):
        box(torso, -8, -5, -5, -5, k, k, STEEL_LIGHT)
    box(torso, -7, -6, 4, 5, 18, 28, STEEL_DARK)  # battery on the back
    box(torso, -3, 2, 4, 5, 18, 27, STEEL_DARK)
    box(torso, -1, 0, 6, 6, 19, 26, NEON_CYAN)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    box(head, 0, 5, -6, 4, 30, 41, flesh)
    box(head, -6, -1, -6, 4, 30, 41, steel)
    box(head, -6, 5, -6, 4, 41, 41, ZOMBIE_DARK)
    for j in range(-6, 5):  # mohawk
        box(head, -1, 0, j, j, 42, 43 + (2 if j % 3 else 1), NEON_PINK)
    box(head, -4, 3, -7, -7, 32, 33, MOUTH)
    for i in (-4, -2, 0, 2):
        head[(i, -7, 33)] = BONE if i >= 0 else STEEL_LIGHT
    box(head, -5, -1, -7, -7, 35, 38, STEEL_DEEP)
    box(head, 1, 4, -7, -7, 38, 38, ZOMBIE_DARK)
    box(head, -7, -7, -2, 1, 34, 37, STEEL_LIGHT)  # ear plate
    box(head, -8, -8, -1, 0, 35, 42, STEEL_DARK)  # antenna
    eyes = {}
    box(eyes, -4, -2, -8, -8, 36, 37, EYE)
    box(eyes, 2, 3, -7, -7, 36, 37, EYE)
    parts["Head"] = (head, (0, 0, 30))
    parts["Eyes"] = (eyes, (0, 0, 30))
    arm = {}
    box(arm, 8, 11, -3, 1, 24, 28, NEON_SHIRT)
    box(arm, 8, 11, -11, -3, 24, 27, lambda i, j, k: NEON_SHIRT if j > -7 + i % 2 else ZOMBIE_LIGHT)
    box(arm, 8, 11, -15, -12, 24, 27, ZOMBIE_MID)
    for i in (8, 10, 11):
        box(arm, i, i, -18, -16, 25 + i % 2, 25 + i % 2, ZOMBIE_LIGHT)
    parts["LeftArm"] = (arm, (9.5, 0, 27))
    claw = {}
    box(claw, -12, -9, -2, 2, 23, 29, STEEL_LIGHT)
    box(claw, -11, -10, -12, -3, 25, 26, STEEL_DARK)
    box(claw, -12, -9, -9, -6, 24, 27, STEEL_MID)
    box(claw, -12, -9, -8, -8, 24, 27, NEON_CYAN)
    box(claw, -12, -9, -14, -13, 24, 27, STEEL_LIGHT)
    for i, k in ((-13, 24), (-13, 27), (-8, 25), (-8, 28)):
        box(claw, i, i, -19, -14, k, k, STEEL_LIGHT)
    parts["RightArm"] = (claw, (-10.5, 0, 27))
    return parts


def neon_drone():
    """A combat drone with four rotors and one big lens."""
    body = {}
    box(body, -5, 4, -5, 5, 5, 10, STEEL_DARK)
    box(body, -4, 3, -6, 6, 6, 9, STEEL_MID)
    box(body, -3, 2, -3, 4, 11, 12, STEEL_LIGHT)
    box(body, -6, 5, -2, 2, 7, 8, NEON_PINK)
    box(body, -3, 2, -8, -6, 5, 10, STEEL_DEEP)  # lens housing
    box(body, -1, 0, -2, 2, 13, 13, STEEL_DEEP)
    body[(1, 3, 13)] = STEEL_LIGHT
    box(body, 1, 1, 3, 3, 13, 16, STEEL_LIGHT)  # antenna
    box(body, -1, 0, -10, 0, 2, 3, STEEL_DEEP)  # gun under the belly
    box(body, -2, 1, -3, 2, 3, 4, STEEL_DARK)
    for s in (1, -1):
        for d in (-1, 1):
            for n in range(5, 12):
                i = n if s > 0 else -n - 1
                j = d * (n - 2) - (d < 0)
                box(body, i, i, j - 1, j, 8, 9, STEEL_DARK)
            i, j = (11 if s > 0 else -13), (9 if d > 0 else -11)
            box(body, i, i + 1, j, j + 1, 7, 11, STEEL_LIGHT)
    eyes = {}
    for i in range(-2, 2):
        for k in range(6, 10):
            if not (i in (-2, 1) and k in (6, 9)):
                eyes[(i, -9, k)] = EYE
    parts = {"Body": (body, (0, 0, 8)), "Eyes": (eyes, (0, 0, 8))}
    for side, s in (("Left", 1), ("Right", -1)):
        for end, d in (("Front", -1), ("Back", 1)):
            rotor = {}
            ci, cj = (12 if s > 0 else -12), (10 if d > 0 else -10)
            box(rotor, ci - 7, ci + 6, cj - 1, cj, 12, 12, STEEL_LIGHT)
            box(rotor, ci - 1, ci, cj - 7, cj + 6, 12, 12, STEEL_LIGHT)
            for a in (-7, 6):
                box(rotor, ci + a, ci + a, cj - 1, cj, 12, 12, NEON_CYAN)
                box(rotor, ci - 1, ci, cj + a, cj + a, 12, 12, NEON_CYAN)
            parts[f"{side}{end}Rotor"] = (rotor, (ci, cj, 12))
    return parts


def neon_spitter():
    """A walking screen with a laser barrel for a mouth."""
    parts = {}
    leg = {}
    box(leg, 2, 4, -1, 1, 2, 12, STEEL_DARK)
    box(leg, 1, 5, -2, 2, 6, 8, STEEL_MID)
    box(leg, 1, 5, -4, 2, 0, 1, STEEL_LIGHT)
    box(leg, 2, 4, -3, -3, 7, 7, NEON_PINK)
    both(parts, "Leg", leg, (3, 0, 12))
    torso = {}
    box(torso, -6, 5, -3, 3, 12, 14, STEEL_DEEP)
    box(torso, -5, 4, -4, 3, 14, 22, STEEL_MID)
    box(torso, -3, 2, -5, -5, 15, 20, STEEL_DEEP)
    for n, k in enumerate((16, 18, 20)):
        box(torso, -2, 1 - n, -6 + 1, -5, k, k, NEON_CYAN)
    box(torso, -3, 2, 4, 6, 13, 22, STEEL_DARK)  # power tank
    box(torso, -2, 1, 7, 7, 14, 21, NEON_CYAN)
    box(torso, -2, 1, -2, 1, 23, 24, STEEL_DEEP)
    parts["Torso"] = (torso, (0, 0, 12))
    head = {}
    box(head, -9, 8, -5, 5, 25, 38, STEEL_DARK)
    box(head, -8, 7, -6, -6, 26, 37, STEEL_DEEP)  # screen
    box(head, -9, 8, -7, -6, 25, 25, STEEL_LIGHT)
    box(head, -9, 8, -7, -6, 38, 38, STEEL_LIGHT)
    for i in (-9, 8):
        box(head, i, i, -7, -6, 25, 38, STEEL_LIGHT)
    box(head, -6, 5, 6, 8, 27, 36, STEEL_MID)
    for k in range(28, 36, 2):
        box(head, -5, 4, 9, 9, k, k, STEEL_DEEP)
    for a, i in ((39, -5), (40, -6), (41, -7), (39, 4), (40, 5), (41, 6), (42, 7)):  # aerials
        box(head, i, i, 0, 0, a, a, STEEL_LIGHT)
    box(head, -3, 2, -10, -7, 26, 31, STEEL_MID)  # barrel
    box(head, -2, 1, -14, -11, 27, 30, STEEL_LIGHT)
    box(head, -1, 0, -15, -15, 28, 29, NEON_PINK)
    box(head, -3, 2, -11, -11, 26, 31, NEON_PINK)
    box(head, -2, 1, -11, -11, 27, 30, STEEL_LIGHT)
    eyes = eye_boxes((-7, -6, -5, 4, 5, 6), -7, -7, 33, 35)
    for p in ((-5, -7, 35), (4, -7, 35)):
        del eyes[p]
    parts["Head"] = (head, (0, 0, 24))
    parts["Eyes"] = (eyes, (0, 0, 24))
    arm = {}
    box(arm, 6, 8, -2, 1, 19, 22, STEEL_LIGHT)
    limb(arm, 7, 8, -1, 0, 18, 8, STEEL_DARK, slope=.3)
    box(arm, 6, 9, -5, -1, 8, 10, STEEL_MID)
    for i in (6, 9):
        box(arm, i, i, -7, -4, 6, 8, STEEL_LIGHT)
    both(parts, "Arm", arm, (7, 0, 21))
    return parts


def neon_giant():
    """A battle mech: cockpit head, rocket shoulders, a claw and a hammer (big voxels)."""
    parts = {}
    leg = {}
    box(leg, 2, 5, -2, 2, 3, 13, STEEL_DARK)
    box(leg, 1, 6, -5, 3, 0, 2, STEEL_MID)
    box(leg, 1, 6, -6, -6, 0, 1, STEEL_LIGHT)
    box(leg, 1, 6, -3, 2, 6, 9, STEEL_MID)
    box(leg, 2, 5, -4, -4, 7, 8, NEON_CYAN)
    both(parts, "Leg", leg, (3.5, 0, 13))
    torso = {}
    box(torso, -6, 5, -3, 3, 14, 17, STEEL_DEEP)
    box(torso, -8, 7, -5, 4, 18, 32, STEEL_MID)
    box(torso, -7, 6, -6, -6, 20, 31, STEEL_DARK)
    box(torso, -3, 2, -7, -7, 23, 28, STEEL_DEEP)
    for i in range(-2, 2):
        for k in range(24, 28):
            torso[(i, -8, k)] = NEON_PINK
    for i in (-7, -6, 5, 6):
        box(torso, i, i, -7, -7, 21, 29, STEEL_LIGHT)
    box(torso, -5, 4, 5, 8, 20, 31, STEEL_DARK)  # reactor on the back
    for k in (22, 25, 28):
        box(torso, -4, 3, 9, 9, k, k, NEON_PINK)
    for i in (-4, 3):
        box(torso, i, i + 0, 6, 7, 32, 37, STEEL_DEEP)  # exhausts
    box(torso, -8, 7, -5, 4, 18, 18, STEEL_LIGHT)
    parts["Torso"] = (torso, (0, 0, 15))
    head = {}
    box(head, -4, 3, -5, 2, 33, 40, STEEL_MID)
    box(head, -5, 4, -6, 1, 39, 40, STEEL_LIGHT)
    box(head, -4, 3, -6, -6, 35, 38, STEEL_DEEP)
    box(head, -3, 2, -6, -6, 33, 34, STEEL_LIGHT)
    box(head, -1, 0, -6, 2, 41, 43, NEON_CYAN)  # crest
    for i in (-5, 4):
        box(head, i, i, -2, 0, 35, 42, STEEL_DARK)
    parts["Head"] = (head, (0, -1, 33))
    eyes = {}
    box(eyes, -4, 3, -7, -7, 36, 37, EYE)
    parts["Eyes"] = (eyes, (0, -1, 33))
    for name, s in (("LeftArm", 1), ("RightArm", -1)):
        arm = {}
        box(arm, 9, 13, -5, 4, 27, 33, STEEL_LIGHT)
        box(arm, 9, 13, -6, -6, 28, 32, STEEL_DARK)
        for i in (10, 12):  # rockets in the shoulder
            for k in (29, 31):
                arm[(i, -7, k)] = RED
        box(arm, 10, 12, -2, 1, 18, 26, STEEL_DARK)
        box(arm, 9, 13, -4, 2, 11, 18, STEEL_MID)
        box(arm, 9, 13, -5, 3, 15, 15, NEON_CYAN)
        if s > 0:  # claw
            box(arm, 9, 13, -4, 2, 9, 10, STEEL_DEEP)
            for i, j in ((9, -4), (13, -4), (9, 1), (13, 1)):
                box(arm, i, i, j, j + 1, 4, 8, STEEL_LIGHT)
            joint = (11, 0, 30)
        else:  # hammer
            box(arm, 8, 14, -6, 4, 4, 10, STEEL_LIGHT)
            box(arm, 7, 15, -5, 3, 5, 9, STEEL_DARK)
            arm = mirror(arm)
            joint = (-11, 0, 30)
        parts[name] = (arm, joint)
    return parts


# --- Volcano -------------------------------------------------------------------------------------
def rock(jitter=.25):
    return ramp([(8, ROCK_DARK), (24, ROCK_MID), (99, ROCK_LIGHT)], jitter)


def lava_zombie():
    """A charred zombie with glowing cracks and burning hair."""
    parts = {}
    leg = {}
    box(leg, 1, 6, -3, 2, 0, 13, rock())
    for i in range(1, 7):
        for j in range(-3, 3):
            for k in range(8 + (i * 2 + j * 3) % 4, 14):
                leg[(i, j, k)] = EMBER_CLOTH
    cracks(leg, LAVA_GLOW, 3, 9, lambda i, j, k: k < 9)
    both(parts, "Leg", leg, (3.5, 0, 14))
    torso = {}
    box(torso, -8, 7, -4, 3, 14, 29, rock())
    for i in range(-8, 8):  # burnt shirt
        for j in range(-4, 4):
            for k in range(22 + (i * 5 + j * 3) % 5, 30):
                torso[(i, j, k)] = EMBER_CLOTH
    box(torso, -2, 1, -5, -5, 20, 25, ROCK_DARK)
    box(torso, -1, 0, -5, -5, 21, 24, LAVA_GLOW)
    cracks(torso, LAVA_GLOW, 9, 12, lambda i, j, k: k < 24)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    box(head, -6, 5, -6, 4, 30, 40, rock())
    box(head, -4, 3, -7, -7, 31, 33, ROCK_DARK)
    box(head, -3, 2, -7, -7, 31, 33, LAVA_GLOW)
    for i in (-3, 0, 2):
        head[(i, -7, 33)] = ROCK_DARK
    head[(-1, -7, 31)] = ROCK_DARK
    box(head, -5, -1, -7, -7, 38, 39, ROCK_DARK)  # brows
    box(head, 0, 4, -7, -7, 38, 39, ROCK_DARK)
    cracks(head, LAVA_GLOW, 4, 7, lambda i, j, k: j > -6)
    for i in range(-5, 5):  # flames
        for j in range(-4, 4):
            h = (i * 7 + j * 11) % 5
            if abs(i + .5) + abs(j + .5) < 8:
                box(head, i, i, j, j, 41, 41 + h, LAVA_GLOW)
    eyes = eye_boxes((-5, -4, -3, 2, 3, 4), -7, -7, 35, 36)
    eyes[(-5, -7, 37)] = eyes[(4, -7, 37)] = EYE
    parts["Head"] = (head, (0, 0, 30))
    parts["Eyes"] = (eyes, (0, 0, 30))
    arm = {}
    box(arm, 8, 12, -3, 2, 24, 29, EMBER_CLOTH)
    box(arm, 8, 11, -12, -4, 24, 28, rock())
    box(arm, 8, 12, -17, -12, 23, 28, ROCK_LIGHT)
    cracks(arm, LAVA_GLOW, 5, 9, lambda i, j, k: j < -3)
    for i in (8, 10, 12):
        box(arm, i, i, -19, -18, 24, 25, ROCK_DARK)
    both(parts, "Arm", arm, (10, 0, 27))
    return parts


def fire_bird():
    """A burning bird of prey: dark body, wings that turn into flames."""
    feather = ramp([(6, EMBER), (9, RED), (99, ROCK_MID)], .1)
    body = {}
    ellipsoid(body, (0, 0, 8), (4, 8, 4), feather)
    for j in range(-5, 6, 2):
        body[(0 if j % 4 else -1, j, 12)] = LAVA_GLOW
    for i in (-2, 1):  # claws
        box(body, i, i, -2, -1, 1, 4, BRASS)
        box(body, i, i, -4, -1, 1, 1, BRASS)
    head = {}
    ellipsoid(head, (0, -9, 11), (3.4, 4, 3.6), ramp([(10, RED), (99, ROCK_MID)], .1))
    box(head, -1, 0, -16, -12, 10, 11, BRASS)
    box(head, -1, 0, -16, -15, 8, 9, BRASS)
    for j, h in ((-10, 2), (-8, 4), (-6, 3)):  # crest
        box(head, -1, 0, j, j + 1, 14, 14 + h, LAVA_GLOW)
    eyes = {}
    for i in (-4, 2):
        box(eyes, i, i + 1, -12, -11, 11, 12, EYE)
        for p in list(eyes):
            head.pop(p, None)
    parts = {"Body": (body, (0, 0, 8)), "Head": (head, (0, -6, 10)), "Eyes": (eyes, (0, -6, 10))}
    wing = {}
    for n in range(3, 20):
        front = -5 + int(n * .15) + (n > 14) * (n - 14)
        rear = 4 + (n * 5) % 4 - max(0, n - 12) // 2
        up = n // 4
        for j in range(front, rear + 1):
            t = (j - front) / max(1, rear - front) + n / 30
            c = ROCK_MID if t < .45 else (RED if t < .7 else LAVA_GLOW)
            wing[(n, j, 8 + up)] = c
            if j <= front + 1:
                wing[(n, j, 9 + up)] = ROCK_DARK
    both(parts, "Wing", wing, (3.5, 0, 9))
    tail = {}
    for i, n in ((-3, 8), (-2, 11), (-1, 14), (0, 14), (1, 10), (2, 9)):
        box(tail, i, i, 7, 7 + n, 7, 8, lambda a, j, k, n=n: RED if j < 10 + n % 3 else LAVA_GLOW)
    parts["Tail"] = (tail, (0, 7, 8))
    return parts


def magma_spitter():
    """A walking volcano: the crater is its head, lava drips from a wide mouth."""
    parts = {}
    leg = {}
    box(leg, 2, 7, -3, 3, 0, 8, rock())
    box(leg, 2, 7, -5, -4, 0, 2, ROCK_DARK)
    cracks(leg, LAVA_GLOW, 3, 6)
    both(parts, "Leg", leg, (4.5, 0, 8))
    torso = {}
    ellipsoid(torso, (0, 0, 15), (10, 8, 9), rock(), lambda i, j, k: 7 <= k <= 22)
    cracks(torso, LAVA_GLOW, 14, 10)
    parts["Torso"] = (torso, (0, 0, 8))
    head = {}
    for k in range(22, 40):
        r = 9.5 - (k - 22) * .3
        for i in range(-10, 10):
            for j in range(-10, 10):
                d = math.hypot(i + .5, j + .5)
                edge = r + ((i * 3 + j * 5 + k) % 3 == 0) * .4
                if d <= edge and not (k > 38 and d < edge - 2.2):
                    head[(i, j, k)] = LAVA_GLOW if k == 38 and d < edge - 2.2 else rock()(i, j, k)
    for a in range(0, 360, 40):  # lava running down from the crater
        i, j = int(round(math.cos(math.radians(a)) * 5)), int(round(math.sin(math.radians(a)) * 5))
        run = 4 + (a // 40 * 3) % 6
        for k in range(38 - run, 40):
            for step in range(12):
                q = (int(round(math.cos(math.radians(a)) * (10 - step * .5) - .5)), int(round(math.sin(math.radians(a)) * (10 - step * .5) - .5)), k)
                if q in head:
                    head[q] = LAVA_GLOW
                    break
    front = front_of(head)
    for i in range(-5, 5):
        for k in range(24, 28):
            if (i, k) in front:
                tooth = (k == 27 and i % 2 == 0) or (k == 24 and i % 3 == 0)
                head[(i, front[(i, k)], k)] = ROCK_DARK if tooth else LAVA_GLOW
    for i, n in ((-3, 3), (1, 5), (3, 2)):
        hang(head, i, front[(i, 24)] - 1, 24, n, LAVA_GLOW)
    eyes = {}
    for i in (-6, -5, -4, 3, 4, 5):
        for k in (31, 32):
            j = front[(i, k)]
            head[(i, j, k)] = ROCK_DARK
            eyes[(i, j - 1, k)] = EYE
        head[(i, front[(i, 33)] - 1, 33)] = ROCK_DARK
    parts["Head"] = (head, (0, 0, 22))
    parts["Eyes"] = (eyes, (0, 0, 22))
    arm = {}
    box(arm, 10, 13, -3, 2, 15, 20, ROCK_LIGHT)
    box(arm, 11, 13, -5, 0, 9, 14, ROCK_MID)
    box(arm, 10, 14, -8, -1, 5, 9, rock())
    cracks(arm, LAVA_GLOW, 3, 7)
    both(parts, "Arm", arm, (11, 0, 18))
    return parts


def magma_giant():
    """Boulders held together by lava, with a smoking volcano on its back (big voxels)."""
    parts = {}
    leg = {}
    box(leg, 1, 6, -3, 3, 0, 5, rock())
    box(leg, 2, 5, -2, 2, 6, 7, LAVA_GLOW)
    box(leg, 1, 6, -3, 3, 8, 13, rock())
    box(leg, 1, 6, -5, -4, 0, 2, ROCK_DARK)
    both(parts, "Leg", leg, (3.5, 0, 14))
    torso = {}
    box(torso, -6, 5, -4, 4, 14, 18, rock())
    box(torso, -5, 4, -3, 3, 19, 19, LAVA_GLOW)
    ellipsoid(torso, (0, 0, 26), (10, 7, 8), rock(), lambda i, j, k: k >= 20)
    cracks(torso, LAVA_GLOW, 16, 14, lambda i, j, k: k > 19)
    for k in range(24, 38):  # volcano on the back
        r = 6 - (k - 24) * .28
        for i in range(-6, 6):
            for j in range(2, 14):
                d = math.hypot(i + .5, j + .5 - 7)
                if d <= r:
                    torso[(i, j, k)] = LAVA_GLOW if k >= 36 and d < r - 1 else rock()(i, j, k)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    box(head, -4, 3, -9, -2, 31, 38, rock())
    box(head, -5, 4, -10, -3, 37, 39, ROCK_DARK)
    box(head, -5, 4, -10, -3, 30, 32, ROCK_LIGHT)  # jaw
    box(head, -3, 2, -10, -10, 33, 33, LAVA_GLOW)
    for i in (-4, 0, 3):
        box(head, i, i, -10, -10, 33, 34, ROCK_LIGHT)
    for s in (-1, 1):  # horns
        for n, (a, k) in enumerate(((5, 37), (6, 38), (7, 39), (7, 40), (7, 41), (6, 42))):
            i = a if s > 0 else -a - 1
            box(head, i, i, -6, -5, k, k + 1, LAVA_GLOW if n > 3 else ROCK_DARK)
    parts["Head"] = (head, (0, -4, 31))
    eyes = {}
    for i in (-4, 1):
        box(eyes, i, i + 2, -10, -10, 35, 36, EYE)
    parts["Eyes"] = (eyes, (0, -4, 31))
    for name, s in (("LeftArm", 1), ("RightArm", -1)):
        arm = {}
        big = s < 0  # one huge fist
        box(arm, 9, 13, -4, 3, 27, 33, rock())
        box(arm, 10, 12, -2, 1, 25, 26, LAVA_GLOW)
        box(arm, 9, 13, -4, 2, 17, 24, rock())
        box(arm, 10, 12, -3, 1, 15, 16, LAVA_GLOW)
        if big:
            ellipsoid(arm, (11.5, -2, 9), (5.5, 6.5, 6), rock())
        else:
            box(arm, 9, 13, -5, 2, 7, 14, rock())
        for i, j in ((9, -4), (13, 1), (12, -4)):
            box(arm, i, i + 1, j, j + 1, 34, 35 + i % 3, ROCK_DARK)  # spikes on the shoulder
        if big:
            arm = mirror(arm)
        parts[name] = (arm, (11 * s, 0, 30))
    return parts


# --- Moon ----------------------------------------------------------------------------------------
def moon_zombie():
    """A lost astronaut: white suit, broken helmet, green face."""
    suit = ramp([(3, SUIT_DARK), (99, SUIT_LIGHT)], .05)
    parts = {}
    leg = {}
    box(leg, 1, 6, -3, 3, 0, 13, suit)
    box(leg, 1, 6, -5, 3, 0, 2, SUIT_DARK)
    box(leg, 1, 6, -4, 3, 7, 8, SUIT_MID)
    box(leg, 1, 6, -3, 3, 11, 11, ORANGE)
    both(parts, "Leg", leg, (3.5, 0, 14))
    parts["RightLeg"][0].update({p: ALIEN_MID for p in parts["RightLeg"][0] if 4 <= p[2] <= 6 and p[1] < 0 and p[0] < -3})  # torn knee
    torso = {}
    box(torso, -8, 7, -4, 4, 14, 29, suit)
    box(torso, -8, 7, -4, 4, 14, 15, SUIT_DARK)
    box(torso, -4, 3, -6, -5, 19, 25, SUIT_MID)  # chest unit
    box(torso, -3, 0, -7, -7, 22, 24, STEEL_DEEP)
    for i, c in ((-3, RED), (-1, BRASS), (1, ALIEN_LIGHT)):
        torso[(i, -7, 20)] = c
    box(torso, 2, 2, -7, -7, 22, 24, ORANGE)
    box(torso, -6, 5, 5, 8, 15, 29, SUIT_MID)  # life support pack
    box(torso, -5, 4, 9, 9, 17, 27, SUIT_DARK)
    box(torso, -4, -1, 10, 10, 19, 25, SUIT_LIGHT)
    for i in (-8, 7):
        hang(torso, i, -5, 27, 7, STEEL_DARK)  # loose hoses
    torso.update({(i, -4, k): ALIEN_DARK for i, k in ((4, 17), (5, 17), (5, 18), (6, 18), (5, 19))})
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    box(head, -5, 4, -5, 3, 30, 39, ramp([(34, ALIEN_MID), (99, ALIEN_LIGHT)]))  # face
    box(head, -7, 6, -7, 5, 30, 31, SUIT_MID)  # ring
    for i in range(-7, 7):  # helmet shell, open at the front
        for j in range(-7, 6):
            for k in range(32, 43):
                shell = i in (-7, 6) or j == 5 or k == 42
                corner = (i in (-7, 6)) + (j in (-7, 5)) + (k == 42)
                if shell and corner < 2:
                    head[(i, j, k)] = SUIT_LIGHT
    for i, j, k in [(6, j, k) for j in range(-7, 0) for k in range(36, 43)]:  # a piece is broken off
        if j + k < 38:
            head.pop((i, j, k), None)
    for i, k in ((-7, 33), (-7, 34), (-6, 33), (5, 33), (6, 34), (-6, 41), (-5, 41), (4, 32), (3, 32)):  # glass splinters
        head[(i, -7, k)] = DRIP
    box(head, -4, 3, -6, -6, 32, 33, MOUTH)
    for i in (-3, 0, 2):
        head[(i, -6, 33)] = BONE
    box(head, -4, -2, -6, -6, 38, 38, ALIEN_DARK)
    box(head, 1, 3, -6, -6, 38, 38, ALIEN_DARK)
    box(head, 7, 7, 0, 1, 34, 45, STEEL_DARK)
    head[(7, 0, 46)] = head[(7, 1, 46)] = RED
    eyes = eye_boxes((-4, -3, -2, 1, 2, 3), -6, -6, 35, 36)
    parts["Head"] = (head, (0, 0, 30))
    parts["Eyes"] = (eyes, (0, 0, 30))
    arm = {}
    box(arm, 8, 12, -3, 2, 23, 29, suit)
    box(arm, 8, 12, -13, -3, 24, 28, SUIT_LIGHT)
    box(arm, 8, 12, -8, -8, 24, 28, SUIT_MID)
    box(arm, 8, 12, -13, -13, 24, 28, ORANGE)
    box(arm, 8, 12, -17, -14, 24, 28, SUIT_DARK)
    for i in (8, 10, 12):
        box(arm, i, i, -19, -18, 25, 26, SUIT_DARK)
    both(parts, "Arm", arm, (10, 0, 27))
    return parts


def alien_drone():
    """A flying saucer with a little pilot under a glass dome."""
    body = {}
    for k, r in ((3, 4), (4, 6), (5, 8), (8, 8), (9, 6.5)):
        for i in range(-12, 12):
            for j in range(-12, 12):
                if math.hypot(i + .5, j + .5) <= r:
                    body[(i, j, k)] = STEEL_LIGHT if k > 6 else STEEL_MID
    for i in range(-3, 3):
        for j in range(-3, 3):
            if math.hypot(i + .5, j + .5) < 3:
                body[(i, j, 2)] = ALIEN_GLOW  # tractor beam
    for i in range(-5, 5):  # dome frame: ring and two ribs, so the pilot stays visible
        for j in range(-5, 5):
            d = math.hypot(i + .5, j + .5)
            if 4 < d <= 5.2:
                body[(i, j, 10)] = SUIT_LIGHT
    for k, r in ((11, 5), (12, 5), (13, 4.6), (14, 4), (15, 3)):
        for s in (-1, 1):
            i = int(round(s * r - .5))
            box(body, i, i, -1, 0, k, k, DRIP)
            box(body, -1, 0, int(round(r - .5)), int(round(r - .5)), k, k, DRIP)
    box(body, -3, 2, -2, 2, 16, 16, DRIP)
    head = {}  # the pilot
    box(head, -2, 1, -1, 1, 9, 10, ALIEN_DARK)
    box(head, -3, 2, -3, 1, 11, 14, ALIEN_LIGHT)
    box(head, -2, 1, -2, 1, 15, 15, ALIEN_LIGHT)
    box(head, -1, 0, -4, -4, 11, 11, MOUTH)
    eyes = {}
    for i in (-3, 1):
        box(eyes, i, i + 1, -4, -4, 12, 13, EYE)
    ring = {}
    for i in range(-14, 14):
        for j in range(-14, 14):
            d = math.hypot(i + .5, j + .5)
            if 7.5 < d <= 13.5:
                ring[(i, j, 6)] = STEEL_DARK
                if d <= 12.5:
                    ring[(i, j, 7)] = STEEL_MID
    for a in range(0, 360, 30):  # running lights
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        i, j = int(math.floor(c * 12.5)), int(math.floor(s * 12.5))
        box(ring, i, i, j, j, 6, 8, ALIEN_GLOW)
    return {"Body": (body, (0, 0, 7)), "Head": (head, (0, 0, 10)), "Eyes": (eyes, (0, 0, 10)), "Ring": (ring, (0, 0, 7))}


def crater_spitter():
    """A lump of moon rock on two legs: craters, three eyes and a trunk that spits."""
    stone = ramp([(10, MOON_DARK), (20, MOON_MID), (99, MOON_LIGHT)], .2)
    parts = {}
    leg = {}
    box(leg, 2, 6, -3, 2, 0, 10, stone)
    box(leg, 2, 6, -5, -4, 0, 1, MOON_DARK)
    leg[(2, -5, 0)] = leg[(4, -5, 0)] = leg[(6, -5, 0)] = ALIEN_LIGHT
    both(parts, "Leg", leg, (4, 0, 10))
    torso = {}
    ellipsoid(torso, (0, 0, 17), (9, 8, 9), stone, lambda i, j, k: k >= 9)
    head = {}
    ellipsoid(head, (0, -1, 30), (10, 9, 10), stone, lambda i, j, k: k >= 22)

    def crater(vox, i0, k0, r, back=False):
        front = {}
        for (i, j, k) in vox:
            if (i, k) not in front or (j > front[(i, k)] if back else j < front[(i, k)]):
                front[(i, k)] = j
        for i in range(i0 - r - 1, i0 + r + 1):
            for k in range(k0 - r - 1, k0 + r + 1):
                d = math.hypot(i + .5 - i0, k + .5 - k0)
                if (i, k) in front and d <= r + 1:
                    j = front[(i, k)]
                    if d <= r:
                        vox[(i, j, k)] = MOON_DARK
                        if d <= r - 1:
                            vox.pop((i, j, k))
                            vox[(i, j + (-1 if back else 1), k)] = ALIEN_DARK
                    else:
                        vox[(i, j, k)] = MOON_LIGHT
    for args in ((-4, 14, 2), (4, 18, 2), (3, 12, 1), (0, 17, 3, True), (5, 12, 2, True)):
        crater(torso, *args)
    for args in ((6, 36, 1), (-6, 26, 1), (-3, 33, 3, True), (4, 28, 2, True)):
        crater(head, *args)
    parts["Torso"] = (torso, (0, 0, 10))
    front = front_of(head)
    for n in range(11):  # trunk
        drop = n // 4
        wide = 2 if n < 8 else 3
        box(head, -wide, wide - 1, -11 - n, -10 - n, 25 - drop - (wide > 2), 28 - drop + (wide > 2), ALIEN_MID if n % 3 else ALIEN_DARK)
    box(head, -2, 1, -22, -22, 23, 26, MOUTH)
    eyes = {}
    for i0, k0, w in ((-7, 31, 3), (4, 31, 3), (-2, 34, 4)):
        for i in range(i0, i0 + w):
            for k in range(k0, k0 + 3):
                if (i, k) in front:
                    eyes[(i, front[(i, k)] - 1, k)] = EYE
    for s in (-1, 1):  # antennae
        i = 5 if s > 0 else -6
        box(head, i, i, 0, 0, 38, 43, ALIEN_DARK)
        box(head, i - (s < 0), i + (s > 0), -1, 0, 44, 45, ALIEN_GLOW)
    parts["Head"] = (head, (0, 0, 22))
    parts["Eyes"] = (eyes, (0, 0, 22))
    arm = {}
    box(arm, 9, 11, -2, 1, 18, 21, MOON_LIGHT)
    limb(arm, 9, 10, -2, 0, 17, 8, ALIEN_MID, slope=.4)
    for i in (8, 10, 11):
        box(arm, i, i, -8, -5, 8, 9, ALIEN_LIGHT)
    both(parts, "Arm", arm, (9.5, 0, 20))
    return parts


def space_giant():
    """A huge armoured astronaut with a gold visor, a jetpack and a flag (big voxels)."""
    parts = {}
    leg = {}
    box(leg, 1, 6, -3, 3, 0, 13, SUIT_LIGHT)
    box(leg, 1, 6, -5, 3, 0, 2, SUIT_DARK)
    box(leg, 1, 6, -4, 3, 6, 8, SUIT_MID)
    box(leg, 2, 5, -5, -5, 6, 8, ORANGE)
    box(leg, 1, 6, -3, 3, 11, 11, SUIT_DARK)
    both(parts, "Leg", leg, (3.5, 0, 14))
    torso = {}
    box(torso, -7, 6, -4, 4, 14, 17, SUIT_DARK)
    box(torso, -8, 7, -5, 4, 18, 32, SUIT_LIGHT)
    box(torso, -5, 4, -7, -6, 21, 28, SUIT_MID)
    box(torso, -4, 0, -8, -8, 24, 27, STEEL_DEEP)
    box(torso, -3, -1, -9, -9, 25, 26, ALIEN_GLOW)
    for i, c in ((2, RED), (3, BRASS)):
        box(torso, i, i, -8, -8, 24, 27, c)
    for i in (-4, -2, 0):
        torso[(i, -8, 22)] = ORANGE
    box(torso, -8, 7, -5, 4, 19, 19, ORANGE)
    for i0 in (-7, 2):  # jetpack
        box(torso, i0, i0 + 4, 5, 9, 18, 32, SUIT_MID)
        box(torso, i0 + 1, i0 + 3, 6, 8, 33, 34, ORANGE)
        box(torso, i0 + 1, i0 + 3, 6, 8, 16, 17, STEEL_DARK)
        box(torso, i0 + 1, i0 + 3, 6, 8, 14, 15, ALIEN_GLOW)
    box(torso, 0, 0, 6, 6, 28, 46, STEEL_LIGHT)  # flag
    for i in range(1, 9):
        for k in range(40, 46):
            if not (i > 6 and (i + k) % 3 == 0):
                torso[(i, 6, k)] = SUIT_LIGHT if k in (42, 43) else (ORANGE if k > 43 else STEEL_DARK)
    parts["Torso"] = (torso, (0, 0, 14))
    head = {}
    ellipsoid(head, (0, -2, 37), (7, 6.5, 6), lambda i, j, k: SUIT_LIGHT, lambda i, j, k: k >= 33)
    box(head, -6, 5, -7, 3, 32, 33, SUIT_DARK)
    front = front_of(head)
    for i in range(-5, 5):
        for k in range(35, 41):
            if (i, k) in front and not (i in (-5, 4) and k in (35, 40)):
                head[(i, front[(i, k)], k)] = VISOR_LIGHT if (i + k) % 9 < 2 else VISOR
    for i in (-8, 7):
        box(head, i, i, -3, -1, 35, 38, ORANGE)
    parts["Head"] = (head, (0, -1, 33))
    eyes = {}
    for i in (-4, -3, 2, 3):
        for k in (37, 38):
            eyes[(i, front[(i, k)] - 1, k)] = EYE
    parts["Eyes"] = (eyes, (0, -1, 33))
    for name, s in (("LeftArm", 1), ("RightArm", -1)):
        arm = {}
        box(arm, 9, 13, -4, 3, 26, 33, SUIT_LIGHT)
        box(arm, 9, 13, -5, 4, 31, 32, ORANGE)
        dj, _ = limb(arm, 9, 12, -3, 2, 25, 12, SUIT_MID, slope=.2)
        box(arm, 8, 13, -5 + dj, 3 + dj, 12, 13, SUIT_DARK)
        box(arm, 8, 13, -6 + dj, 2 + dj, 5, 11, SUIT_LIGHT)
        box(arm, 8, 13, -6 + dj, 2 + dj, 5, 6, SUIT_DARK)
        if s < 0:  # a moon rock in its right fist
            ellipsoid(arm, (11, -8 + dj, 7), (6, 5, 5.5), ramp([(5, MOON_DARK), (9, MOON_MID), (99, MOON_LIGHT)], .3))
            arm = mirror(arm)
        parts[name] = (arm, (11 * s, 0, 30))
    return parts


ROLES = [
    ("NeonZombie", neon_zombie, VOXEL), ("NeonDrone", neon_drone, VOXEL), ("NeonSpitter", neon_spitter, VOXEL), ("NeonGiant", neon_giant, BIG),
    ("LavaZombie", lava_zombie, VOXEL), ("FireBird", fire_bird, VOXEL), ("MagmaSpitter", magma_spitter, VOXEL), ("MagmaGiant", magma_giant, BIG),
    ("MoonZombie", moon_zombie, VOXEL), ("AlienDrone", alien_drone, VOXEL), ("CraterSpitter", crater_spitter, VOXEL), ("SpaceGiant", space_giant, BIG),
]
THEME_TEXTURES = True  # this export also carries the palettes of theme_colors.py
