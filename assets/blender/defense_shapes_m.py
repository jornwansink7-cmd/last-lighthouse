# Set M: everything that is shot, sprayed, swung or sent over the ground by enemies and bosses, in every
# mode (match/client/BlockFxController and BossLaserController; which attack uses what: Config/BlockFx).
# Own palette voxel_kit.STORY_COLORS["DefenseM"]. Flies towards -Y; Roblox x = -i.
#   Shot<What>   what a Spuger spits. Turns round its own middle.
#   Spray<What>  one drop of a stream, about 2 studs.
#   Beam<What>   10 studs of a beam (Y -5..5).   Swing<What>  a blade or arm from Y 0 to -length.
#   Wave<What>   5 studs of a shockwave that runs towards +Y; 2 studs high.
#   Pool<What>   a puddle with a radius of 6 studs; Bubbles goes up and down.
#   Blast*, Splash, Flame, Charge   small pieces.
# Parts called Tint, TintLight and TintDark get the colour of the attack in the game.
import math

from defense_shapes_a import parts
from island_shapes_a import wave
from voxel_kit import COLORS, box, ellipsoid, rng, tube

globals().update(COLORS)

SHOT = 0.2
DROP = 0.25
WAVE = 0.4
TURN = 2 * math.pi


def up(*voxes):
    """Shifts all together so that the lowest voxel is at k 0 (parts() drops what is below)."""
    low = min(k for v in voxes for (_, _, k) in v)
    return [{(i, j, k - low): c for (i, j, k), c in v.items()} for v in voxes]


def body(v):
    return parts(Body=up(v)[0])


def ball(v, at, r, fn, keep=None):
    ellipsoid(v, at, (r, r, r) if not isinstance(r, tuple) else r, fn if callable(fn) else (lambda *_: fn), keep)


def mix(light, mid, dark, size=1.0):
    return lambda i, j, k: light if wave(i, j, k, size) > 1 else (dark if wave(i, j, k, size) < -1.1 else mid)


# --- Shots -------------------------------------------------------------------------------------------
def shot_slime():
    v = {}
    ball(v, (0, 0, 0), (4, 5, 4), mix(FX_SLIME_LIGHT, FX_SLIME, FX_SLIME_DARK))
    ball(v, (1, 5, 1), 2.4, FX_SLIME)
    ball(v, (-1, 8, 0), 1.4, FX_SLIME_DARK)
    for i, k in ((-2, 2), (1, 2)):  # eyes
        box(v, i, i + 1, -5, -4, k - 1, k, FX_WHITE)
        v[(i, -5, k - 1)] = FX_BLACK
    return body(v)


def shot_plasma():
    v = {}
    box(v, -1, 0, -7, 6, -1, 0, FX_CYAN_GLOW)
    for j in (-5, -1, 3):  # rings round the bolt
        for i in range(-4, 4):
            for k in range(-4, 4):
                if 2.6 < math.hypot(i + .5, k + .5) < 4:
                    v[(i, j, k)] = v[(i, j + 1, k)] = FX_STEEL if (i + k) % 3 else FX_STEEL_LIGHT
        for i, k in ((-2, 0), (1, 0), (0, 1), (0, -2)):
            v[(i, j, k)] = FX_STEEL_DARK
    return body(v)


def shot_magma():
    v = {}
    ball(v, (0, 0, 0), 5, lambda i, j, k: FX_LAVA_GLOW if abs(wave(i, j, k, 1.2)) < .55 else (FX_BASALT if wave(j, k, i) > 0 else FX_BASALT_DARK))
    for i, j, k, n in ((0, 5, 1, 5), (-3, 4, -1, 3), (2, 4, 2, 4), (1, 4, -3, 3)):
        box(v, i, i, j, j + n, k, k, FX_FIRE_GLOW)
    return body(v)


def shot_moon():
    v = {}
    ball(v, (0, 0, 0), (5, 4.5, 4.5), mix(FX_MOON_LIGHT, FX_MOON, FX_MOON_DARK))
    for at in ((0, -4, 1), (3, 0, 3), (-4, 1, 0), (0, 3, -3)):  # craters full of alien slime
        for p in list(v):
            if math.dist(p, at) < 1.9:
                v[p] = FX_ALIEN_GLOW
    ball(v, (0, 6, 0), 1.6, FX_SLIME)
    return body(v)


def shot_snow():
    v = {}
    ball(v, (0, 0, 0), 5, mix(FX_WHITE, FX_SNOW, FX_SNOW_DARK))
    for i, j, k in ((3, -3, 3), (-4, 2, 2), (2, 3, -4), (-3, -3, -3)):  # splinters of ice
        for n in range(4):
            v[(i + round(i / 4 * n), j + round(j / 4 * n), k + round(k / 4 * n))] = FX_ICE if n < 3 else FX_ICE_LIGHT
    return body(v)


def shot_ink():
    v = {}
    ball(v, (0, -1, 0), (4, 5, 4), mix(FX_INK_LIGHT, FX_INK, FX_INK_DARK))
    for i, k in ((-3, 0), (2, 1), (0, -3), (0, 3), (-2, -2)):  # tentacles of ink behind it
        for n in range(6):
            v[(i, 3 + n, k + round(math.sin(n + i)))] = FX_INK if n < 4 else FX_INK_LIGHT
    for i in (-2, 1):
        v[(i, -5, 1)] = FX_PURPLE_GLOW
    return body(v)


def shot_venom():
    v = {}
    for n in range(12):  # a drop: thick in front, thin behind
        r = (2, 3.2, 3.8, 3.8, 3.4, 3, 2.4, 2, 1.6, 1.2, .9, .8)[n]
        for i in range(-4, 4):
            for k in range(-4, 4):
                if math.hypot(i + .5, k + .5) < r:
                    v[(i, n - 5, k)] = FX_VENOM_LIGHT if k > 1 and i < 0 else (FX_VENOM if n % 4 else FX_VENOM_DARK)
    for i in (-2, 1):  # two fangs
        box(v, i, i, -8, -5, 0, 0, FX_BONE)
    return body(v)


def shot_potion():
    v = {}
    ball(v, (0, -1, 0), 4.6, lambda i, j, k: FX_POTION_GLOW if k < 1 else FX_GLASS)
    box(v, -2, 1, 3, 6, -2, 1, FX_GLASS)
    box(v, -3, 2, 5, 5, -3, 2, FX_GLASS_DARK)
    box(v, -1, 0, 7, 8, -1, 0, FX_CORK)
    box(v, -5, -5, -3, 0, -2, 1, FX_BONE)  # the label
    v[(-5, -2, 0)] = v[(-5, -1, -1)] = FX_BLACK
    return body(v)


def shot_thorn():
    v = {}
    ball(v, (0, 0, 0), (3.4, 5, 3.4), lambda i, j, k: FX_LEAF_LIGHT if (i + k) % 4 == 0 else FX_LEAF)
    for n in range(12):
        a, j = n * 2.4, -4 + n * .75
        for r in range(3, 6):
            v[(round(math.cos(a) * r), round(j), round(math.sin(a) * r))] = FX_THORN if r < 5 else FX_BONE
    box(v, -1, 0, -7, -5, -1, 0, FX_BONE)
    for i, k in ((-3, 0), (2, 0), (0, 2)):
        box(v, i, i, 5, 7, k, k, FX_LEAF_DARK)
    return body(v)


def shot_bolt():
    v = {}
    path = [(-2, -8), (-2, -6), (1, -4), (1, -2), (-2, 0), (-2, 2), (1, 4), (1, 6), (-1, 8)]
    for (a, b), (c, d) in zip(path, path[1:]):
        for n in range(4):
            i, j = round(a + (c - a) * n / 3), round(b + (d - b) * n / 3)
            box(v, i, i + 1, j, j, -1, 0, FX_BOLT_GLOW)
    for i, j, k in ((-3, -4, 2), (3, 1, 1), (-4, 5, -2)):  # wisps of cloud
        ball(v, (i, j, k), 1.6, FX_CLOUD)
    return body(v)


def shot_eye():
    v = {}
    ball(v, (0, 0, 0), 4.6, lambda i, j, k: FX_VEIN if j > 0 and (i * 3 + k * 5) % 7 == 0 else FX_WHITE)
    for (i, j, k) in list(v):
        d = math.hypot(i + .5, k + .5)
        if j < -2 and d < 2.8:
            v[(i, j, k)] = FX_BLACK if d < 1.3 else FX_PURPLE_GLOW
    for n in range(7):  # the nerve behind it
        box(v, -1 + round(math.sin(n)), round(math.sin(n)), 4 + n, 4 + n, -1, 0, FX_VEIN if n % 2 else FX_VOID)
    return body(v)


def shot_net():
    v = {}
    for i in range(-7, 8):
        for k in range(-7, 8):
            if math.hypot(i, k) < 7.6 and (i % 3 == 0 or k % 3 == 0):
                j = round((i * i + k * k) / 16)  # bulges forward
                v[(i, j - 2, k)] = FX_ROPE if (i + k) % 2 else FX_ROPE_DARK
    for n in range(8):  # weights
        a = n / 8 * TURN
        ball(v, (math.cos(a) * 7, 2, math.sin(a) * 7), 1.3, FX_STEEL_DARK)
    return body(v)


def shot_ghost():
    v = {}
    ball(v, (0, -1, 1), (3.6, 4, 3.6), FX_GHOST_WHITE)
    box(v, -2, 1, -4, 0, -4, -2, FX_GHOST_WHITE)  # the jaw of a skull
    for i in (-3, 1):
        box(v, i, i + 1, -5, -4, 1, 2, FX_GHOST_GLOW)
    box(v, -1, 0, -5, -4, -1, -1, FX_BLACK)
    for i in (-2, 0):
        v[(i, -4, -3)] = FX_BLACK
    for i, k in ((-2, 1), (0, 2), (1, 0), (-1, -1)):  # it burns
        for n in range(5):
            v[(i, 3 + n, k + n // 2)] = FX_GHOST_GLOW
    return body(v)


def shot_cannon():
    v = {}
    ball(v, (0, 0, 0), 4.7, mix(FX_IRON_LIGHT, FX_IRON, FX_IRON_DARK))
    for i in range(-5, 5):
        for k in range(-5, 5):
            if (i, 0, k) in v and math.hypot(i + .5, k + .5) > 3.6:
                v[(i, 0, k)] = FX_IRON_LIGHT
    box(v, -1, 0, 4, 5, -1, 0, FX_ROPE)
    box(v, -1, 0, 6, 7, -1, 0, FX_FIRE_GLOW)
    return body(v)


def shot_harpoon():
    v = {}
    box(v, -1, 0, -6, 8, -1, 0, lambda i, j, k: FX_STEEL if j % 5 else FX_STEEL_DARK)
    for n in range(4):  # the head
        box(v, -1 - n, n, -9 + n, -9 + n, -1, 0, FX_STEEL_LIGHT)
    for i in (-4, 3):
        box(v, i, i, -5, -4, -1, 0, FX_STEEL)
    for j in (-2, 2, 6):  # coils full of electricity
        for i, k in ((-2, 0), (1, 0), (-2, -1), (1, -1), (-1, 1), (0, 1), (-1, -2), (0, -2)):
            v[(i, j, k)] = FX_CYAN_GLOW
    return body(v)


def shot_pot():
    v = {}
    for k in range(8):
        w = 3 + k // 3
        for i in range(-w, w):
            for j in range(-w, w):
                if max(abs(i + .5), abs(j + .5)) + min(abs(i + .5), abs(j + .5)) * .5 < w + .6:
                    v[(i, j, k)] = FX_CLAY_LIGHT if k == 7 else (FX_CLAY if k % 3 else FX_CLAY_DARK)
    box(v, -3, 2, -3, 2, 7, 7, FX_SOIL)
    box(v, 0, 0, 0, 0, 8, 11, FX_LEAF_DARK)
    for i, j in ((-2, 0), (2, 0), (0, 2), (0, -2)):
        v[(i, j, 9)] = v[(i // 2, j // 2, 8)] = FX_LEAF_LIGHT
        box(v, min(0, i), max(0, i), min(0, j), max(0, j), 12, 12, FX_PETAL)
    v[(0, 0, 13)] = v[(0, 0, 12)] = FX_YELLOW
    return body(v)


def shot_weld():
    v = {}
    box(v, -1, 0, 0, 9, -1, 0, lambda i, j, k: FX_STEEL if j < 5 else FX_RUST)
    ball(v, (0, -2, 0), 2.7, FX_WELD_GLOW)
    for n in range(8):  # sparks round the tip
        a = n * 2.4
        for r in range(2, 4 + n % 3):
            v[(round(math.cos(a) * r), -3 - n % 3, round(math.sin(a) * r))] = FX_WELD_GLOW
    ball(v, (0, 1, 0), 2, FX_BASALT_DARK, lambda i, j, k: j >= 1)
    return body(v)


def shot_fire():
    v = {}
    for n in range(14):
        r = (2, 3.2, 4, 4.2, 4, 3.6, 3.4, 3, 2.6, 2.2, 1.8, 1.4, 1, .8)[n]
        sway = math.sin(n * .8) * n / 9
        for i in range(-6, 6):
            for k in range(-6, 6):
                d = math.hypot(i + .5 - sway, k + .5)
                if d < r:
                    v[(i, n - 6, k)] = FX_YELLOW_GLOW if d < r * .5 and n < 5 else (FX_FIRE_GLOW if d < r * .85 or n % 3 == 0 else FX_EMBER)
    return body(v)


# --- Drops of a stream ----------------------------------------------------------------------------------
def spray_fire():
    v = {}
    for k in range(9):
        r = (2, 3, 3.6, 3.6, 3, 2.6, 2, 1.4, .8)[k]
        for i in range(-4, 4):
            for j in range(-4, 4):
                d = math.hypot(i + .5 - (k > 5), j + .5)
                if d < r:
                    v[(i, j, k)] = FX_YELLOW_GLOW if d < r * .55 else (FX_FIRE_GLOW if (i + j + k) % 3 else FX_EMBER)
    return body(v)


def spray_water():
    v = {}
    ball(v, (0, 0, 0), (3.6, 4, 3.4), mix(FX_WATER_LIGHT, FX_WATER, FX_WATER_DARK))
    for i, j, k in ((-4, 1, 3), (3, -3, 3), (4, 3, -1), (-2, 4, -3)):
        box(v, i, i + 1, j, j + 1, k, k + 1, FX_FOAM)
    ball(v, (-1, -2, 3), 1.4, FX_FOAM)
    return body(v)


def spray_toxic():
    v = {}
    ball(v, (0, 0, 0), 3.4, mix(FX_VENOM_LIGHT, FX_VENOM, FX_VENOM_DARK))
    for at, r in (((3, 2, 2), 1.8), ((-3, -2, 3), 1.4), ((0, 3, -3), 1.5)):
        ball(v, at, r, FX_TOXIC_GLOW)
    return body(v)


def spray_frost():
    v = {}
    for axis in range(3):  # a star of ice with side branches
        for n in range(-5, 6):
            p = [0, 0, 0]
            p[axis] = n
            v[tuple(p)] = FX_ICE_LIGHT if abs(n) > 3 else FX_ICE
            if abs(n) == 3:
                for other in range(3):
                    if other != axis:
                        for s in (-1, 1):
                            q = list(p)
                            q[other] = s
                            v[tuple(q)] = FX_WHITE
    ball(v, (.5, .5, .5), 2, FX_SNOW)
    return body(v)


def spray_ink():
    v = {}
    ball(v, (0, 0, 0), (3.8, 3.4, 3), mix(FX_INK_LIGHT, FX_INK, FX_INK_DARK))
    for i, j, k in ((3, 0, 2), (-4, 2, 1), (0, -4, -1), (1, 3, 3)):
        ball(v, (i, j, k), 1.5, FX_INK)
    return body(v)


def spray_spark():
    v = {}
    ball(v, (0, 0, 0), 1.7, FX_CYAN_GLOW)
    for n in range(7):  # jagged arms
        a, b = n * 2.4, math.sin(n * 1.7)
        i = j = k = 0.0
        for s in range(4):
            i, j, k = i + math.cos(a + (s % 2) * .9) * 1.2, j + math.sin(a + (s % 2) * .9) * 1.2, k + b
            v[(round(i), round(j), round(k))] = FX_CYAN_GLOW if s < 3 else FX_WHITE
    return body(v)


def spray_ghost():
    v = {}
    ball(v, (0, 0, 2), (3.2, 3, 3.4), FX_GHOST_WHITE)
    for i in range(-3, 3):  # a ragged hem
        for j in range(-3, 3):
            if math.hypot(i + .5, j + .5) < 3.2:
                for k in range(-3 + (i * 2 + j) % 3, 2):
                    v[(i, j, k)] = FX_GHOST_WHITE if k > -1 else FX_GHOST_GLOW
    for i in (-2, 1):
        box(v, i, i, -4, -3, 2, 3, FX_BLACK)
    return body(v)


def spray_void():
    v = {}
    ball(v, (0, 0, 0), 3.4, mix(FX_VOID_LIGHT, FX_VOID, FX_VOID_DARK))
    for n in range(6):
        a = n / 6 * TURN
        for r in range(3, 6):
            v[(round(math.cos(a) * r), round(math.sin(a) * r), (n % 3) - 1)] = FX_PURPLE_GLOW if r < 5 else FX_VOID_DARK
    return body(v)


# --- Beams (coloured by the game) --------------------------------------------------------------------------
def beam_laser():
    core, shell = {}, {}
    box(core, -1, 0, -20, 19, -1, 0, TINT_COLOR)
    for j in range(-20, 20):  # two ribbons that wind round it
        a = (j + 20) / 40 * TURN * 2
        for turn in (0, math.pi):
            i, k = round(math.cos(a + turn) * 3 - .5), round(math.sin(a + turn) * 3 - .5)
            box(shell, i, i + 1, j, j, k, k + 1, TINT_COLOR)
    core, shell = up(core, shell)
    return parts(TintLight=core, Tint=shell)


def beam_bolt():
    core, forks = {}, {}
    points = [(0, -20), (3, -15), (-2, -11), (2, -6), (-3, -1), (3, 4), (0, 9), (3, 13), (0, 19)]
    for (a, b), (c, d) in zip(points, points[1:]):
        for j in range(b, d + 1):
            t = (j - b) / (d - b)
            i, k = round(a + (c - a) * t), round(math.sin(j * .7) * 1.5)
            box(core, i - 1, i, j, j, k - 1, k, TINT_COLOR)
    for j0, si, sk in ((-14, 1, 1), (-5, -1, 1), (3, 1, -1), (12, -1, -1)):  # side branches
        for n in range(6):
            i, k = si * (1 + n), sk * (n - (n % 3 == 2))
            box(forks, i, i, j0 + n // 2, j0 + n // 2 + 1, k, k, TINT_COLOR)
    core, forks = up(core, forks)
    return parts(TintLight=core, Tint=forks)


def beam_sun():
    core, shell = {}, {}
    box(core, -2, 1, -20, 19, -2, 1, TINT_COLOR)
    for j0 in range(-18, 20, 8):  # crowns of rays
        for i in range(-5, 5):
            for k in range(-5, 5):
                d = math.hypot(i + .5, k + .5)
                a = math.atan2(k + .5, i + .5) / TURN * 8 % 1
                if 2.5 < d < (5.2 if .25 < a < .75 else 3.6):
                    shell[(i, j0, k)] = TINT_COLOR
    core, shell = up(core, shell)
    return parts(TintLight=core, Tint=shell)


def beam_jewel():
    core, shell = {}, {}
    box(core, -1, 0, -20, 19, -1, 0, TINT_COLOR)
    for n, j0 in enumerate(range(-18, 18, 6)):  # cut stones strung on the light
        for j in range(j0, j0 + 5):
            r = 3.6 - abs(j - j0 - 2) * 1.1
            for i in range(-4, 4):
                for k in range(-4, 4):
                    if abs(i + .5) + abs(k + .5) < r and max(abs(i + .5), abs(k + .5)) > .6:
                        shell[(i, j, k)] = TINT_COLOR
    core, shell = up(core, shell)
    return parts(TintLight=core, Tint=shell)


def beam_shadow():
    core, shell, dark = {}, {}, {}
    box(core, -1, 0, -20, 19, -1, 0, TINT_COLOR)
    for j in range(-20, 20):  # torn strips of darkness
        for turn in range(3):
            a = (j + 20) / 40 * TURN + turn * TURN / 3
            r = 2.5 + (1.5 if (j + turn * 3) % 7 < 3 else 0)
            i, k = round(math.cos(a) * r - .5), round(math.sin(a) * r - .5)
            box(dark if (j + turn) % 5 else shell, i, i + 1, j, j, k, k + 1, TINT_COLOR)
    core, shell, dark = up(core, shell, dark)
    return parts(TintLight=core, Tint=shell, TintDark=dark)


def star():
    """At both ends of a beam, and what charges at the eyes: a ball with spikes."""
    core, spikes = {}, {}
    ball(core, (0, 0, 0), 2.6, TINT_COLOR)
    for x in (-1, 0, 1):
        for y in (-1, 0, 1):
            for z in (-1, 0, 1):
                n = abs(x) + abs(y) + abs(z)
                if n in (1, 3):
                    for s in range(2, 6 if n == 1 else 4):
                        w = 1 if s < 4 and n == 1 else 0
                        box(spikes, x * s - w, x * s, y * s - w, y * s, z * s - w, z * s, TINT_COLOR)
    spikes = {p: c for p, c in spikes.items() if p not in core}
    core, spikes = up(core, spikes)
    return parts(TintLight=core, Tint=spikes)


def flame():
    """Jumps up from the strip that hurts."""
    v, core = {}, {}
    for k in range(8):
        r = (1.6, 2.2, 2.6, 2.4, 1.9, 1.5, 1, .8)[k]
        for i in range(-3, 3):
            for j in range(-3, 3):
                d = math.hypot(i + .5 - (k in (4, 5)), j + .5)
                if d < r:
                    (core if d < 1 and k < 5 else v)[(i, j, k)] = TINT_COLOR
    return parts(Tint=v, TintLight=core)


def splash():
    v = {}
    ball(v, (0, 0, 0), (2.4, 2.4, 1.8), TINT_COLOR)
    for i, j, k in ((2, 1, 1), (-3, 0, 1), (0, -3, 0), (1, 2, -1)):
        v[(i, j, k)] = v[(i, j, k + 1)] = TINT_COLOR
    return parts(TintDark=up(v)[0])


# --- Swings: from the boss (Y 0) to the tip (-Y); moves towards +i ---------------------------------------------
def swing_sabre():
    """30 studs, voxel 0.5: the ghost of a pirate sabre."""
    v = {}
    box(v, -2, 1, -8, 0, -2, 1, lambda i, j, k: FX_LEATHER if j % 3 else FX_LEATHER_DARK)
    for i in range(-5, 5):  # the guard
        for k in range(-4, 4):
            if math.hypot(i + .5, (k + .5) * 1.2) < 5:
                box(v, i, i, -10, -9, k, k, FX_GOLD if math.hypot(i, k) < 4 else FX_GOLD_DARK)
    for j in range(-59, -10):
        t = (-11 - j) / 48
        bend = round(math.sin(t * 2.2) * -5 + t * 7)
        w = 3 if t < .8 else max(0, round(3 - (t - .8) * 16))
        for i in range(-w, w + 1):
            for k in ((-1, 0) if i < w else (-1,)):
                v[(i + bend, j, k)] = FX_GHOST_GLOW if i == w else (FX_STEEL_DARK if i == -w else (FX_STEEL_LIGHT if (j + i) % 9 < 2 else FX_GHOST_WHITE))
    return body(v)


def swing_ball():
    """32 studs: a wrecking ball on a chain."""
    v = {}
    for n, j in enumerate(range(-3, -51, -4)):
        flat = n % 2 == 0
        for a in range(-2, 2):
            for b in range(-3, 3):
                if a in (-2, 1) or b in (-3, 2):
                    box(v, a if flat else 0, a if flat else 1, j + b, j + b, 0 if flat else a, 1 if flat else a, FX_IRON_LIGHT if (a + b) % 3 == 0 else FX_IRON)
    box(v, -2, 1, -53, -51, -2, 1, FX_RUST)
    ball(v, (0, -58, 0), 5, lambda i, j, k: FX_RUST if wave(i, j, k) > 1.3 else (FX_IRON_LIGHT if k > 3 else (FX_IRON_DARK if k < -2 else FX_IRON)))
    for i in range(-6, 6):  # a yellow band
        for k in range(-6, 6):
            if (i, -58, k) in v and math.hypot(i + .5, k + .5) > 3.8:
                v[(i, -58, k)] = v[(i, -59, k)] = FX_YELLOW if (i + k) % 4 < 2 else FX_BLACK
    return body(v)


def swing_claw():
    """34 studs: the grab of a crane on its arm."""
    v = {}
    for i in (-3, 2):
        for k in (-3, 2):
            box(v, i, i, -48, 0, k, k, FX_YELLOW)
    for j in range(-48, 0):  # lattice
        s = abs(j % 12 - 6)
        i = min(2, -3 + s)
        for k in (-3, 2):
            v[(i, j, k)] = FX_YELLOW_DARK
            v[(k, j, i)] = FX_YELLOW_DARK
    box(v, -4, 3, -53, -49, -4, 3, lambda i, j, k: FX_IRON if j % 2 else FX_IRON_LIGHT)
    for n in range(5):  # five fingers
        a = n / 5 * TURN + .3
        for s in range(15):
            r = 3 + math.sin(s / 14 * math.pi * .85) * 4.2 if s < 13 else 2
            i, k = round(math.cos(a) * r), round(math.sin(a) * min(r, 4.4))
            box(v, i - 1, i, -54 - s, -54 - s, k - 1, k, FX_STEEL_LIGHT if s > 11 else (FX_RUST if s % 5 == 0 else FX_STEEL))
    return body(v)


def swing_scythe():
    """80 studs, voxel 1: a scythe of darkness; the blade is at the end."""
    v = {}
    box(v, -1, 0, -72, 0, -1, 0, lambda i, j, k: FX_VOID_LIGHT if j % 9 == 0 else (FX_VOID_DARK if j % 2 else FX_VOID))
    for j in (-6, -30):
        box(v, -2, 1, j - 2, j, -2, 1, FX_GOLD_DARK)
    ball(v, (0, -72, 0), 2.6, FX_BONE)
    for i in (-2, 1):
        v[(i, -75, 0)] = FX_PURPLE_GLOW
    for n in range(26):  # the blade trails behind the shaft, so that it never points where it does not hurt yet
        t = n / 25
        i, j = -round(n * .65), -79 + round(t * t * 20)
        w = max(1, round(6 * (1 - t) + 1))
        for d in range(w):
            v[(i, j + d, 0)] = v[(i, j + d, -1)] = FX_PURPLE_GLOW if d == w - 1 else (FX_VOID_LIGHT if d == 0 else FX_STEEL_DARK)
    return body(v)


def swing_tail():
    """45 studs: the tail of a moray, thinner towards the fin."""
    v = {}

    def skin(i, j, k):
        if k < -1:
            return FX_BELLY
        return FX_EEL_SPOT if wave(i, j, k, .8) > 1.2 else (FX_EEL_DARK if wave(i, j, k) < -1.2 else FX_EEL)

    tube(v, [(0, 0, 0, 4.4), (2, -20, 0, 4), (0, -42, 0, 3.4), (-3, -62, 0, 2.6), (0, -78, 0, 1.8)], skin)
    for j in range(-86, -4):  # fin along the back and round the tip
        near = [p for p in ((i, j, k) for i in range(-6, 6) for k in range(5, -3, -1)) if p in v]
        if near:
            i, _, k = near[len(near) // 2]
            top = max(p[2] for p in near)
            for h in range(1, 3 + (j % 4 == 0)):
                v[(i, j, top + h)] = FX_YELLOW if h > 1 else FX_EEL_SPOT
    for j in range(-89, -76):
        w = 5 - abs(j + 82) // 2
        for i in range(-w, w):
            v[(i, j, 0)] = FX_YELLOW if abs(i) > w - 2 else FX_EEL_SPOT
    return body(v)


def swing_vine():
    """45 studs: two vines wound round each other, with thorns and leaves, a jaw at the end."""
    v = {}
    for j in range(-78, 1):
        thick = 2.3 - (-j) / 78 * .8
        for turn, c in ((0, FX_LEAF), (math.pi, FX_LEAF_DARK)):
            a = j * .22 + turn
            ball(v, (math.cos(a) * 2.2, j, math.sin(a) * 1.8), (thick, 1, thick), c)
    for n, j in enumerate(range(-74, -4, 7)):
        s = 1 if n % 2 else -1
        box(v, min(3 * s, 6 * s), max(3 * s, 6 * s), j, j, 0, 0, FX_THORN)
        box(v, min(-3 * s, -7 * s), max(-3 * s, -7 * s), j + 2, j + 4, 1, 1, FX_LEAF_LIGHT)
    ball(v, (0, -83, 0), (5, 6, 4.4), lambda i, j, k: FX_VENOM_LIGHT if (i * 3 + j) % 7 == 0 else FX_PETAL, lambda i, j, k: abs(k + .5) > 1 or j > -82)
    for i in range(-4, 5, 2):  # teeth
        v[(i, -86, 1)] = v[(i, -86, -2)] = FX_BONE
        v[(i, -85, 0)] = FX_BONE
    return body(v)


# --- Shockwaves: 5 studs wide (i -6..5), front at +Y -------------------------------------------------------------
def crest(top, fn, depth=7):
    """A breaking wave: steep in front, sloping behind; `top(i)` = height at column i."""
    v = {}
    for i in range(-6, 6):
        h = top(i)
        for j in range(-depth, 2):
            for k in range(0, max(1, round(h * (1 if j > -2 else 1 - (-1 - j) / depth)))):
                v[(i, j, k)] = fn(i, j, k, h)
    return v


def wave_rock():
    v = {}
    for n, (i, j, w, h) in enumerate(((-5, 0, 2, 5), (-2, -1, 2, 3), (1, 0, 2, 6), (4, -1, 2, 4), (-4, -4, 2, 2), (0, -5, 2, 2), (3, -5, 1, 3))):
        for k in range(h):  # slabs of ground that tilt outwards
            box(v, i - w + 1 + n % 2, i + w - 1, j + k // 2 - 1, j + k // 2 + 1, k, k, FX_ROCK_LIGHT if k == h - 1 else (FX_ROCK if (k + n) % 3 else FX_ROCK_DARK))
    for i in range(-6, 6):
        box(v, i, i, -3 + i % 2, 1 - i % 3, 0, 0, FX_SOIL)
    return body(v)


def wave_water():
    v = crest(lambda i: 4 + (math.sin(i * 1.05) > 0), lambda i, j, k, h: FX_WATER_LIGHT if j > -1 else (FX_WATER if (i + k) % 4 else FX_WATER_DARK))
    for i in range(-6, 6):  # foam that curls over
        h = 4 + (math.sin(i * 1.05) > 0)
        box(v, i, i, 0, 2 + i % 2, h - 1, h, FX_FOAM)
    return body(v)


def wave_fire():
    v = crest(lambda i: 2, lambda i, j, k, h: FX_LAVA_GLOW if wave(i, j, k) > .3 else FX_EMBER)
    for n, i in enumerate((-5, -3, -1, 1, 3, 5)):
        h = 4 + n * 2 % 3
        box(v, i - 1, i, -1, 0, 1, h - 1, FX_FIRE_GLOW)
        box(v, i - (n % 2), i - (n % 2), -1, -1, h, h + 1, FX_YELLOW_GLOW)
    return body(v)


def wave_ice():
    v = {}
    for i, j, h, lean in ((-5, 0, 6, 1), (-3, -2, 4, 0), (-1, 0, 5, 1), (2, 0, 7, 1), (4, -2, 4, 0), (0, -5, 3, 0), (-4, -5, 2, 0)):
        for k in range(h):
            w = 1 if k < h - 2 else 0
            s = k * lean // 3
            box(v, i - w, i, j + s - w, j + s, k, k, FX_ICE_LIGHT if k > h - 2 else (FX_ICE if (i + k) % 3 else FX_ICE_DARK))
    for i in range(-6, 6):
        box(v, i, i, -4, i % 3 - 1, 0, 0, FX_SNOW)
    return body(v)


def wave_sand():
    v = crest(lambda i: 3.4 + math.sin(i * .9) * 1.2, lambda i, j, k, h: FX_SAND_LIGHT if k >= h - 1.4 else (FX_SAND if (i + j) % 5 else FX_SAND_DARK), 8)
    for i, j, k in ((-4, 2, 4), (0, 1, 5), (3, 2, 4), (5, 1, 5)):  # grains thrown up
        v[(i, j, k)] = v[(i, j, k + 1)] = FX_SAND_DARK
    return body(v)


def wave_ghost():
    v = {}
    for n, i in enumerate((-4, 0, 4)):  # three spirits side by side with their arms out
        h = 5 + n % 2
        ball(v, (i, 0, h - 1), (1.9, 1.9, 2), FX_GHOST_WHITE)
        for k in range(0, h):
            box(v, i - 1, i, -1 - (h - k) // 2, 0 - (h - k) // 3, k, k, FX_GHOST_GLOW if k < 2 else FX_GHOST_WHITE)
        for x in (-1, 0):
            v[(i + x * 1, 1, h - 1)] = FX_BLACK
        box(v, i - 2, i + 1, 1, 2, 2, 2, FX_GHOST_WHITE)
    box(v, -6, 5, -4, -1, 0, 0, FX_GHOST_GLOW)
    return body(v)


def wave_toxic():
    v = crest(lambda i: 3 + (i % 5 == 0), lambda i, j, k, h: FX_VENOM_LIGHT if j > 0 else (FX_VENOM if (i + j) % 4 else FX_VENOM_DARK))
    for i, j, k, r in ((-4, -1, 3, 1.7), (0, 0, 4, 1.3), (4, -1, 3, 1.8), (-1, -4, 1, 1.4)):
        ball(v, (i, j, k), r, FX_TOXIC_GLOW)
    return body(v)


def wave_spark():
    v = {}
    box(v, -6, 5, -2, 0, 0, 0, lambda i, j, k: FX_CYAN_GLOW if j == -1 else FX_STEEL_DARK)
    for i, h in ((-5, 6), (-2, 4), (1, 7), (4, 5)):
        x = i
        for k in range(1, h):
            box(v, x, x, -1, 0, k, k, FX_CYAN_GLOW)
            if k % 2 == 0:
                x += 1 if (k // 2 + i) % 2 else -1
                box(v, x, x, -1, 0, k, k, FX_CYAN_GLOW)
        v[(x, 0, h)] = FX_WHITE
    return body(v)


def wave_void():
    v = crest(lambda i: 2 + (i % 4 == 0), lambda i, j, k, h: FX_VOID_LIGHT if j > 0 else (FX_VOID if (i + j) % 3 else FX_VOID_DARK))
    for i, h in ((-4, 6), (0, 5), (4, 7)):  # claws that reach out of it
        for k in range(2, h):
            box(v, i - 1, i, k // 2 - 2, k // 2 - 1, k, k, FX_VOID_DARK if k < h - 1 else FX_PURPLE_GLOW)
    return body(v)


def wave_pulse():
    """The healing ring: little crosses over a green band (as high as it is thin)."""
    v = {}
    box(v, -6, 5, -1, 0, 0, 0, lambda i, j, k: FX_HEAL_GLOW if i % 3 else FX_HEAL)
    for i in (-4, 2):
        box(v, i, i + 1, 0, 0, 1, 5, FX_HEAL_GLOW)
        box(v, i - 1, i + 2, 0, 0, 2, 3, FX_HEAL_GLOW)
    return body(v)


# --- Puddles: radius 12 voxels of 0.5 -------------------------------------------------------------------------------
def pool(edge, deep, mid, light, bubble):
    v, bubbles = {}, {}
    for i in range(-12, 12):
        for j in range(-12, 12):
            d = math.hypot(i + .5, j + .5)
            if d <= 12:
                v[(i, j, 0)] = edge if d > 10.8 else (light if wave(i, j, 0) > 1.2 else (deep if d < 6 + wave(i, j, 3) else mid))
    for n in range(9):
        a, r = n * 2.4, 2.5 + n * .9
        ball(bubbles, (math.cos(a) * r, math.sin(a) * r, 1), (1 + n % 2, 1 + n % 2, 1.2), bubble, lambda i, j, k: k >= 1)
    return {"Body": (v, (0, 0, 0)), "Bubbles": (bubbles, (0, 0, 0))}


def pool_void():
    made = pool(FX_VOID_LIGHT, FX_VOID_DARK, FX_VOID, FX_VOID_LIGHT, FX_VOID_LIGHT)
    v = made["Body"][0]
    for n in range(5):  # glowing cracks from the middle
        a = n / 5 * TURN
        for s in range(11):
            v[(round(math.cos(a + math.sin(s) * .25) * s), round(math.sin(a + math.sin(s) * .25) * s), 0)] = FX_PURPLE_GLOW
    return made


# --- Pieces of a blast -------------------------------------------------------------------------------------------------
def blast_flame():
    v = {}
    ball(v, (0, 0, 0), 2.7, lambda i, j, k: FX_YELLOW_GLOW if (i + j + k) % 4 == 0 else FX_FIRE_GLOW)
    ball(v, (2, 1, 2), 1.6, FX_EMBER)
    ball(v, (-2, -1, 1), 1.4, FX_FIRE_GLOW)
    return body(v)


def blast_rock():
    v = {}
    ball(v, (0, 0, 0), (2.6, 2, 2.2), lambda i, j, k: FX_FIRE_GLOW if (i * 2 + j * 3 + k) % 9 == 0 else (FX_BASALT if (i + k) % 2 else FX_BASALT_DARK))
    return body(v)


def blast_smoke():
    v = {}
    for at, r in (((0, 0, 0), 3), ((3, 1, 1), 2), ((-2, 2, 2), 2.2), ((0, -2, 3), 1.8)):
        ball(v, at, r, TINT_COLOR)
    return parts(TintDark=up(v)[0])


ROLES = [
    ("ShotSlime", shot_slime, SHOT), ("ShotPlasma", shot_plasma, SHOT), ("ShotMagma", shot_magma, SHOT), ("ShotMoon", shot_moon, SHOT),
    ("ShotSnow", shot_snow, SHOT), ("ShotInk", shot_ink, SHOT), ("ShotVenom", shot_venom, SHOT), ("ShotPotion", shot_potion, SHOT),
    ("ShotThorn", shot_thorn, SHOT), ("ShotBolt", shot_bolt, SHOT), ("ShotEye", shot_eye, SHOT), ("ShotNet", shot_net, SHOT),
    ("ShotGhost", shot_ghost, SHOT), ("ShotCannon", shot_cannon, SHOT), ("ShotHarpoon", shot_harpoon, SHOT), ("ShotPot", shot_pot, SHOT),
    ("ShotWeld", shot_weld, SHOT), ("ShotFire", shot_fire, SHOT),
    ("SprayFire", spray_fire, DROP), ("SprayWater", spray_water, DROP), ("SprayToxic", spray_toxic, DROP), ("SprayFrost", spray_frost, DROP),
    ("SprayInk", spray_ink, DROP), ("SpraySpark", spray_spark, DROP), ("SprayGhost", spray_ghost, DROP), ("SprayVoid", spray_void, DROP),
    ("BeamLaser", beam_laser, DROP), ("BeamBolt", beam_bolt, DROP), ("BeamSun", beam_sun, DROP), ("BeamJewel", beam_jewel, DROP), ("BeamShadow", beam_shadow, DROP),
    ("FxStar", star, DROP), ("FxFlame", flame, DROP), ("FxSplash", splash, DROP),
    ("SwingSabre", swing_sabre, .5), ("SwingBall", swing_ball, .5), ("SwingClaw", swing_claw, .5), ("SwingScythe", swing_scythe, 1.0),
    ("SwingTail", swing_tail, .5), ("SwingVine", swing_vine, .5),
    ("WaveRock", wave_rock, WAVE), ("WaveWater", wave_water, WAVE), ("WaveFire", wave_fire, WAVE), ("WaveIce", wave_ice, WAVE), ("WaveSand", wave_sand, WAVE),
    ("WaveGhost", wave_ghost, WAVE), ("WaveToxic", wave_toxic, WAVE), ("WaveSpark", wave_spark, WAVE), ("WaveVoid", wave_void, WAVE), ("WavePulse", wave_pulse, WAVE),
    ("PoolWater", lambda: pool(FX_FOAM, FX_WATER_DARK, FX_WATER, FX_WATER_LIGHT, FX_FOAM), .5),
    ("PoolToxic", lambda: pool(FX_VENOM_LIGHT, FX_VENOM_DARK, FX_VENOM, FX_VENOM_LIGHT, lambda i, j, k: FX_TOXIC_GLOW if k > 1 else FX_VENOM_LIGHT), .5), ("PoolVoid", pool_void, .5),
    ("BlastFlame", blast_flame, DROP), ("BlastRock", blast_rock, DROP), ("BlastSmoke", blast_smoke, DROP),
]
