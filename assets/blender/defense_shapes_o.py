# Set O: what belongs to the own attacks of the sixteen big bosses (Config/BossSpecials, drawn by
# match/client/BossSpecialFx). The palette is that of DefenseM, so its texture fits these models too.
# Front is -Y (Roblox -Z); feet on Z 0. What turns or hangs is placed by its middle or its top there.
import math

from defense_shapes_a import parts
from defense_shapes_m import TURN, ball, body, mix, up
from voxel_kit import COLORS, box, tube

globals().update(COLORS)

SMALL = 0.2
MID = 0.4
BIG = 0.5


def ring_points(outer, inner):
    n = math.ceil(outer) + 1
    for i in range(-n, n):
        for j in range(-n, n):
            d = math.hypot(i + .5, j + .5)
            if inner < d <= outer:
                yield i, j, math.atan2(j + .5, i + .5) % TURN, d


# --- Magnet (Mecha-Kolos): a horseshoe magnet over its head and scrap that flies in --------------------
def magnet_horseshoe():
    v = {}
    for i, k, a, d in ring_points(11, 6):  # the bend is on top
        if k >= 0:
            for j in range(-2, 3):
                v[(i, j, k + 12)] = FX_VEIN if abs(j) < 2 else FX_EMBER
    for side in (-11, 6):
        for i in range(side, side + 5):
            for j in range(-2, 3):
                for k in range(0, 12):
                    v[(i, j, k)] = (FX_STEEL_LIGHT if j < 2 else FX_STEEL) if k < 5 else (FX_VEIN if abs(j) < 2 else FX_EMBER)
        for j in range(-2, 3):
            for i in range(side, side + 5):
                v[(i, j, 5)] = FX_STEEL_DARK
    for i in range(-5, 5):  # a spark between the poles
        k = 2 + (abs(i) % 3)
        v[(i, 0, k)] = v[(i, 0, k + 1)] = FX_PURPLE_GLOW
    return parts(Body=v)


def magnet_gear():
    v = {}
    for i, k, a, d in ring_points(5.4, 1.4):
        tooth = math.cos(a * 8) > -.1
        if d <= 4 or tooth:
            for j in (-1, 0):
                v[(i, j, k)] = FX_STEEL_LIGHT if 2 < d <= 3 else (FX_STEEL if d <= 4 else FX_STEEL_DARK)
    return body(v)


def magnet_bolt():
    v = {}
    box(v, -2, 1, -2, 1, 6, 8, FX_STEEL_LIGHT)
    box(v, -1, 0, -3, 2, 6, 8, FX_STEEL)
    for k in range(0, 6):
        box(v, -1, 0, -1, 0, k, k, FX_STEEL if k % 2 else FX_STEEL_DARK)
    for i in (-2, 1):
        for k in (1, 3, 5):
            v[(i, -1, k)] = v[(i, 0, k)] = FX_IRON
    return parts(Body=v)


def magnet_plate():
    v = {}
    for i in range(-5, 5):
        for k in range(0, 8):
            if (i, k) not in ((-5, 0), (4, 7), (4, 6), (3, 7), (-5, 1), (2, 0)):
                bend = 1 if i > 1 else 0
                v[(i, bend, k)] = FX_RUST if (i * 3 + k * 5) % 11 < 3 else (FX_YELLOW if (i + k) % 6 < 3 and k > 3 else FX_IRON_LIGHT)
                v[(i, bend + 1, k)] = FX_IRON
    return parts(Body=v)


# --- FireFlight (Vulkaandraak): a strip of ground on fire, 12 wide and 5 deep ------------------------
def ground_fire(seed):
    def make():
        v, flames = {}, {}
        for i in range(-15, 15):
            for j in range(-7, 7):
                if (i / 15) ** 2 + (j / 7.5) ** 2 < 1.05 + .15 * math.sin(i * 2.1 + seed):
                    crack = abs(math.sin(i * .7 + seed) + math.cos(j * .9 + i * .3)) < .45
                    v[(i, j, 0)] = FX_LAVA_GLOW if crack else (FX_BASALT if (i + j) % 5 else FX_BASALT_DARK)
        for n in range(9):
            i0, j0 = -12 + n * 3, round(3.4 * math.sin(n * 2.4 + seed))
            tall = 7 + round(4 * abs(math.sin(n * 1.9 + seed * 2)))
            for k in range(1, tall):
                t = k / tall
                r = 1.9 * (1 - t) ** .7 + .35
                lean = round(math.sin(k * .7 + n + seed) * 1.3 * t)
                for i in range(-3, 3):
                    for j in range(-3, 3):
                        d = math.hypot(i + .5, j + .5)
                        if d <= r + .35:
                            flames[(i0 + i + lean, j0 + j, k)] = FX_YELLOW_GLOW if t < .3 and j < 0 and d < 1.8 else (FX_FIRE_GLOW if t < .7 else FX_EMBER)
        return parts(Body=v, Flames=flames)
    return make


# --- ZeroGravity (Kraterwurm): where the ground still holds you; radius 5 ----------------------------
def safe_ring():
    v = {}
    for i, j, a, d in ring_points(12.5, 10):
        v[(i, j, 0)] = FX_MOON if int(a / TURN * 24) % 2 else FX_MOON_LIGHT
        if d < 11.2:
            v[(i, j, 1)] = FX_WELD_GLOW
        elif int(a / TURN * 24) % 6 == 0:
            v[(i, j, 1)] = FX_MOON_DARK
    for n in range(4):  # clamps that hold on to the ground
        a = n / 4 * TURN + TURN / 8
        ci, cj = math.cos(a) * 11.4, math.sin(a) * 11.4
        for k in range(0, 7):
            r = 2.2 - k * .2
            for i in range(-3, 3):
                for j in range(-3, 3):
                    if abs(i + .5) < r and abs(j + .5) < r:
                        v[(round(ci) + i, round(cj) + j, k)] = FX_WELD_GLOW if k == 5 else (FX_STEEL if k < 5 else FX_STEEL_LIGHT)
    return parts(Body=v)


def safe_arrow():
    v = {}
    for k in range(0, 7):  # the point is below
        box(v, -k - 1, k, -1, 0, k, k, FX_WELD_GLOW)
    box(v, -3, 2, -1, 0, 7, 13, FX_WELD_GLOW)
    edge = {}
    for (i, j, k) in v:
        for di, dk in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            p = (i + di, j, k + dk)
            if p not in v:
                edge[p] = FX_MOON_LIGHT
    v.update(edge)
    return body(v)


# --- Freeze (IJsmammoet) ------------------------------------------------------------------------------------
def snow_flake():
    v = {}
    for n in range(6):
        a = n / 6 * TURN
        for s in range(0, 7):
            i, k = round(math.cos(a) * s), round(math.sin(a) * s)
            v[(i, 0, k)] = FX_WHITE if s < 5 else FX_ICE_LIGHT
            if s in (3, 5):
                for turn in (.7, -.7):
                    v[(round(math.cos(a) * s + math.cos(a + turn) * 1.6), 0, round(math.sin(a) * s + math.sin(a + turn) * 1.6))] = FX_ICE_LIGHT
    return body(v)


def ice_prison():
    v = {}
    tint = mix(FX_ICE_LIGHT, FX_ICE, FX_ICE_DARK)
    for n in range(11):  # crystals in a circle, bent inwards; the player stands in the middle
        a = n / 11 * TURN + .2
        tall = 10 + (n * 7) % 9
        lean = .09
        for k in range(0, tall):
            r = 2.1 if k < tall * .6 else 2.1 * (1 - (k - tall * .6) / (tall * .42))
            ci, cj = math.cos(a) * (8 - k * lean), math.sin(a) * (8 - k * lean)
            for i in range(-3, 3):
                for j in range(-3, 3):
                    if abs(i + .5) + abs(j + .5) <= r * 1.35:
                        v[(round(ci) + i, round(cj) + j, k)] = tint(i + n * 3, j, k)
    for i, j, a, d in ring_points(11, 5.5):  # snow round its feet
        if d < 8.5 + 2 * math.sin(a * 5):
            v.setdefault((i, j, 0), FX_SNOW)
    return parts(Body=v)


# --- Grab (Kraken) -------------------------------------------------------------------------------------------
def tentacle_segment():  # 4 wide, 2.4 high, suckers in front
    v = {}
    skin = mix(FX_INK_LIGHT, FX_INK, FX_INK_DARK)
    for k in range(0, 7):
        r = 5 if 1 <= k <= 5 else 4.4
        for i in range(-6, 6):
            for j in range(-6, 6):
                if math.hypot(i + .5, j + .5) <= r:
                    v[(i, j, k)] = FX_BELLY if j <= -4 and abs(i + .5) < 3 else skin(i, j, k)
    for i0 in (-3, 1):  # two suckers
        for i in range(0, 2):
            for k in range(2, 5):
                v[(i0 + i, -6, k)] = FX_PETAL
        v[(i0, -6, 3)] = v[(i0 + 1, -6, 3)] = FX_INK_DARK
    for i, k in ((-4, 1), (3, 5), (0, 3)):  # warts on its back
        v[(i, 4 if i else 5, k)] = FX_INK_LIGHT
    return parts(Body=v)


def tentacle_tip():  # curls forwards, 3 wide and 4 high
    v = {}
    skin = mix(FX_INK_LIGHT, FX_INK, FX_INK_DARK)
    tube(v, [(0, 0, 2, 3.4), (0, 0, 5, 3), (0, -2, 8, 2.5), (0, -5, 9.5, 2), (0, -8, 8, 1.6), (0, -8.5, 5.5, 1.2), (0, -6.5, 4.5, .9)], skin)
    for k, j in ((2, -4), (5, -4)):
        for i in (-2, 1):
            v[(i, j, k)] = FX_PETAL
    return parts(Body=v)


def tentacle_hole():  # broken ground where it comes up, radius 5
    v = {}
    for i, j, a, d in ring_points(9, 0):
        v[(i, j, 0)] = FX_INK_DARK if d < 6 else FX_ROCK_DARK
    for n in range(12):
        a = n / 12 * TURN
        ball(v, (math.cos(a) * 9, math.sin(a) * 9, 1), (1.8 + n % 3 * .5, 1.8 + n % 2 * .6, 1.6 + n % 4 * .5), mix(FX_ROCK_LIGHT, FX_ROCK, FX_ROCK_DARK), lambda i, j, k: k >= 0)
    for n in range(7):  # foam
        a = n * 2.4
        ball(v, (math.cos(a) * 5.6, math.sin(a) * 5.6, 1), 1.3, FX_FOAM, lambda i, j, k: k >= 0)
    return parts(Body=v)


# --- Gaze (Zandfarao): the eye of the pharaoh, 8 wide ---------------------------------------------------
def gaze_eye():
    v = {}
    for i in range(-10, 10):
        half = 4.6 * math.sqrt(max(0, 1 - ((i + .5) / 10) ** 2))
        for k in range(-6, 6):
            d = abs(k + .5)
            if d <= half:
                r = math.hypot(i + .5, k + .5)
                v[(i, 0, k)] = FX_BLACK if r < 1.6 else (FX_YELLOW_GLOW if r < 3.7 else FX_WHITE)
                v[(i, 1, k)] = FX_GOLD_DARK
            elif d <= half + 1.5:
                v[(i, -1, k)] = v[(i, 0, k)] = v[(i, 1, k)] = FX_GOLD if k > 0 else FX_GOLD_DARK
    for i in range(-11, 12):  # brow
        k = 8 + round(1.8 * math.cos(i / 7))
        for d in range(0, 2):
            v[(i, -1, k + d)] = v[(i, 0, k + d)] = FX_WATER_DARK if d == 0 else FX_GOLD
    for k in range(-13, -5):  # the line and the curl under the eye
        box(v, -2, 0, -1, 0, k, k, FX_GOLD)
    for n in range(12):
        a = n * .48
        i, k = 4 + n * .5, -6 - n * .45
        if n > 7:
            i, k = 8 + math.cos(a * 2.6) * 2, -11 + math.sin(a * 2.6) * 2
        box(v, round(i), round(i) + 1, -1, 0, round(k), round(k) + 1, FX_GOLD)
    return body(v)


def gaze_ray():  # a pointed ray upwards, 4 studs
    v = {}
    for k in range(0, 16):
        half = 2 if k < 5 else (1 if k < 11 else 0)
        box(v, -half, half, -1, -1, k, k, FX_YELLOW_GLOW)
        box(v, -half, half, 0, 0, k, k, FX_GOLD)
    return parts(Body=v)


# --- SoulLight (Spookwachter): radius 9 --------------------------------------------------------------------
def soul_ring():
    v = {}
    for i, j, a, d in ring_points(18.4, 16):
        v[(i, j, 0)] = FX_GHOST_GLOW if d > 17.2 else FX_GHOST_WHITE
    for i, j, a, d in ring_points(15, 14):  # runes
        if int(a / TURN * 40) % 5 in (0, 1):
            v[(i, j, 0)] = FX_GHOST_GLOW
    for n in range(12):  # little grave candles
        a = n / 12 * TURN
        i0, j0 = round(math.cos(a) * 17), round(math.sin(a) * 17)
        tall = 2 + n % 3
        box(v, i0 - 1, i0, j0 - 1, j0, 0, tall, FX_BONE)
        box(v, i0 - 1, i0, j0 - 1, j0, tall + 1, tall + 2, FX_GHOST_GLOW)
        v[(i0, j0, tall + 3)] = FX_GHOST_GLOW
    return parts(Body=v)


def soul_wisp():  # a little ghost, 2 studs
    v = {}
    for k in range(0, 11):
        r = (1, 1.6, 2, 2.4, 2.8, 3.1, 3.3, 3.3, 3, 2.4, 1.4)[k]
        shift = round(math.sin(k * .8) * (1.4 if k < 5 else 0))
        for i in range(-4, 4):
            for j in range(-4, 4):
                if math.hypot(i + .5, j + .5) <= r:
                    v[(i + shift, j, k)] = FX_GHOST_WHITE
    for i in (-2, 1):
        for k in (6, 7):
            v[(i, -3, k)] = FX_BLACK
            v.pop((i, -4, k), None)
    v[(-1, -3, 4)] = v[(0, -3, 4)] = FX_BLACK
    for k in (0, 1, 2):
        for p in [p for p in v if p[2] == k]:
            v[p] = FX_GHOST_GLOW
    return parts(Body=v)


# --- Boulders (Tempelgolem): a carved ball of 8 studs --------------------------------------------------
def temple_boulder():
    v = {}
    stone = mix(FX_ROCK_LIGHT, FX_ROCK, FX_ROCK, .6)
    R = 10
    for i in range(-R, R):
        for j in range(-R, R):
            for k in range(-R, R):
                p = (i + .5, j + .5, k + .5)
                d = math.sqrt(sum(c * c for c in p))
                if not R - 3.2 < d <= R:
                    continue
                groove = min(abs(abs(c) - 5) for c in p) < .6 and d > R - 1
                if groove:  # the lines between the blocks
                    v[(i, j, k)] = FX_ROCK_DARK
                    continue
                band = abs(p[0]) < 4 and d > R - 2.2
                v[(i, j, k)] = (FX_GOLD if band and (int(math.degrees(math.atan2(p[1], p[2])) // 18) % 2 == 0) and abs(p[0]) < 2 else stone(i, j, k))
                if not band and math.sin(i * .6 + 1) + math.sin(j * .5) + math.sin(k * .7 + 2) > 1.7:
                    v[(i, j, k)] = FX_LEAF if (i + j + k) % 4 else FX_LEAF_LIGHT
    return body(v)


# --- StormShield (Stormfeniks) --------------------------------------------------------------------------
def storm_bolt():  # 4 studs high
    v = {}
    path = [(3, 19), (0, 14), (2, 12), (-2, 7), (1, 6), (-2, 0)]
    for (i0, k0), (i1, k1) in zip(path, path[1:]):
        steps = max(abs(i1 - i0), abs(k1 - k0))
        for s in range(steps + 1):
            i, k = round(i0 + (i1 - i0) * s / steps), round(k0 + (k1 - k0) * s / steps)
            wide = 2 if k > 5 else 1
            box(v, i, i + wide, -1, 0, k, k, FX_BOLT_GLOW)
            v[(i, 0, k)] = FX_WHITE
    return parts(Body=v)


def storm_cloud():  # 4 wide
    v = {}
    for at, r in (((0, 0, 3), 3.6), ((-4, 0, 2), 2.7), ((4, 1, 2), 2.9), ((1, -2, 2), 2.6), ((-2, 2, 2), 2.5)):
        ball(v, at, r, lambda i, j, k: FX_CLOUD if k > 2 else FX_MOON, lambda i, j, k: k >= 0)
    return parts(Body=v)


# --- ShadowHunt (Schaduwkoning): a figure in rags; legs and arms hang from their top ------------------
def shadow_body():  # hips to hood, 4 studs
    v = {}
    for k in range(0, 13):
        w = 4 if k > 3 else 5
        for i in range(-w - 1, w + 1):
            for j in range(-3, 3):
                if k < 3 and (i * 2 + j) % 4 == k:
                    continue  # a ragged hem
                v[(i, j, k)] = FX_VOID_DARK if (i // 2 + k // 3) % 3 else FX_BLACK
    for k in range(12, 21):
        r = 4.4 if k < 18 else 4.4 - (k - 17) * 1.1
        for i in range(-5, 5):
            for j in range(-5, 5):
                if math.hypot(i + .5, j + .5) <= r:
                    v[(i, j, k)] = FX_BLACK if j < -2 and abs(i + .5) < 3 and 13 < k < 18 else FX_VOID_DARK
    for i in (-3, -2, 1, 2):
        v[(i, -5, 16)] = v[(i, -4, 16)] = FX_PURPLE_GLOW
    for i in (-3, 2):
        v[(i, -4, 17)] = v[(i, -5, 17)] = FX_PURPLE_GLOW
    for n in range(5):  # a crooked crown
        a = n / 5 * TURN
        for k in range(18, 21 + n % 2):
            v[(round(math.cos(a) * 3.6), round(math.sin(a) * 3.6), k)] = FX_VOID_LIGHT
    return parts(Body=v)


def shadow_leg():  # 2.4 studs
    v = {}
    box(v, -2, 1, -2, 1, 2, 11, lambda i, j, k: FX_BLACK if (i + k // 2) % 3 == 0 else FX_VOID_DARK)
    box(v, -2, 1, -4, 1, 0, 1, FX_BLACK)
    return parts(Body=v)


def shadow_arm():  # 2.6 studs, claws at the bottom
    v = {}
    box(v, -2, 1, -2, 1, 4, 12, lambda i, j, k: FX_BLACK if (i + k // 2) % 3 == 0 else FX_VOID_DARK)
    for i in (-2, 0, 1):
        for k in range(0, 4):
            v[(i, -1 - (3 - k) // 2, k)] = FX_VOID_LIGHT
    return parts(Body=v)


# --- LightsOut (Spookkapitein): what you still see in the dark, 7 wide ----------------------------------
def dark_eyes():
    v = {}
    for side in (-1, 1):
        for i in range(0, 7):
            top = 5 - i // 2  # angry: lower in the middle
            for k in range(1, 6):
                if k <= 7 - top and not (i in (0, 6) and k in (1, 5)):
                    x = side * (i + 3) - (1 if side < 0 else 0)
                    v[(x, 0, k + 2)] = FX_GHOST_GLOW
                    if i in (2, 3) and k in (2, 3):
                        v[(x, 0, k + 2)] = FX_WHITE
        for n in range(5):  # flames that rise from the outer corner
            for k in range(6 - n):
                x = side * (8 + n // 2) - (1 if side < 0 else 0)
                v[(x, 0, 6 + n + k // 2)] = FX_GHOST_WHITE
    for i in range(-7, 7):  # teeth
        if i % 3:
            box(v, i, i, 0, 0, 0 if abs(i) < 5 else 1, 1, FX_BONE)
    return parts(Body=v)


# --- SlimeFlood (Rioolreus) ----------------------------------------------------------------------------------
def slime_tile():  # 12 x 12, flat with bubbles
    v, bubbles = {}, {}
    for i in range(-12, 12):
        for j in range(-12, 12):
            w = math.sin(i / 24 * TURN) + math.cos(j / 24 * TURN) + .6 * math.sin((i + j) / 12 * TURN)  # fits the next tile
            v[(i, j, 0)] = FX_SLIME_LIGHT if w > 1.2 else (FX_SLIME_DARK if w < -1.1 else FX_SLIME)
    for n, (i, j, r) in enumerate(((-7, -4, 2.2), (5, 6, 1.7), (2, -8, 1.4), (-4, 8, 1.5), (9, -2, 1.2))):
        ball(bubbles, (i, j, 1), r, FX_VENOM_LIGHT if n % 2 else FX_SLIME_LIGHT, lambda i, j, k: k >= 0)
    return {"Body": (v, (0, 0, 0)), "Bubbles": (bubbles, (0, 0, 0))}


def slime_raft():  # 9 x 9, the deck is on top (4 high)
    v = {}
    for x in (-8, 7):  # barrels
        for y in (-7, 7):
            for j in range(-5, 5):
                for i in range(-3, 3):
                    for k in range(-3, 3):
                        if math.hypot(i + .5, k + .5) <= 3.1:
                            v[(x + i, y + j, k + 3)] = FX_IRON_DARK if j in (-4, 3) else (FX_RUST if (i + j + k) % 7 == 0 else FX_YELLOW_DARK)
    for i in range(-11, 11):
        for j in range(-11, 11):
            if (i + 11) % 4 != 3:  # gaps between the planks
                v[(i, j, 7)] = FX_CORK if ((i + 11) // 4) % 2 else FX_ROPE_DARK
            if j in (-8, -7, 6, 7):
                v[(i, j, 6)] = FX_LEATHER
    for x in (-11, 10):
        for j in range(-11, 11, 5):
            v[(x, j, 7)] = v[(x, j + 1, 7)] = FX_ROPE
    return parts(Body=v)


# --- TailSweep (Leviathan): lies along Y; 5 studs long, 3 high --------------------------------------------
def tail_segment():
    v = {}
    skin = mix(FX_WATER_LIGHT, FX_WATER, FX_WATER_DARK, .7)
    for j in range(-6, 7):
        r = 4 if abs(j) < 5 else 3.5
        for i in range(-5, 5):
            for k in range(-5, 5):
                if math.hypot(i + .5, k + .5) <= r:
                    v[(i, j, k)] = FX_BELLY if k < -1 else (FX_WATER_DARK if j % 6 == 0 else skin(i, j, k))
    for n in range(3):  # a fin on its back
        for k in range(0, 3 + (n == 1)):
            for j in range(-3 + k // 2, 3 - k // 2):
                v[(0, j, 4 + k)] = v[(-1, j, 4 + k)] = FX_CYAN_GLOW if k > 1 else FX_WATER_DARK
    return body(v)


def tail_fin():  # the end, 7 wide; points to -Y
    v = {}
    for j in range(-14, 5):
        r = max(.8, 2.6 - (4 - j) * .18)
        for i in range(-3, 3):
            for k in range(-3, 3):
                if math.hypot(i + .5, k + .5) <= r:
                    v[(i, j, k)] = FX_WATER if k >= 0 else FX_BELLY
    for i in range(-9, 9):
        d = abs(i + .5)
        for j in range(-15, 0):
            if -3 - d * 1.2 >= j >= -7 - d * .9 - (2 if d > 5 else 0):
                v[(i, j, 0)] = FX_CYAN_GLOW if (i + 9) % 4 == 0 else FX_WATER_LIGHT
                v[(i, j, -1)] = FX_WATER_DARK
    return body(v)


# --- Dynamite (De Sloper): 4 high ------------------------------------------------------------------------------
def dynamite():
    v = {}
    sticks = [(-6, -2), (-2, -2), (2, -2), (-4, 2), (0, 2)]
    for x, y in sticks:
        for k in range(0, 14):
            for i in range(0, 4):
                for j in range(0, 4):
                    if (i in (0, 3)) and (j in (0, 3)):
                        continue
                    v[(x + i, y + j, k)] = FX_ROPE if k in (0, 13) else (FX_VEIN if i < 2 or j > 1 else FX_EMBER)
    for p in list(v):  # two straps
        if p[2] in (3, 4, 10, 11):
            v[p] = FX_BLACK
    box(v, -4, 3, -4, -3, 4, 10, FX_IRON)  # a clock in front
    for i in range(-4, 4):
        for k in range(4, 11):
            if math.hypot(i + .5, k - 7) <= 3.3:
                v[(i, -5, k)] = FX_WHITE
    for i, k in ((0, 7), (0, 8), (0, 9), (1, 7), (2, 7), (-1, 7)):
        v[(i, -6, k)] = FX_BLACK
    for n in range(7):  # the fuse and its spark
        v[(-1 + round(math.sin(n) * 1.5), 2, 14 + n)] = FX_ROPE
    for d in ((0, 0, 0), (1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1)):
        v[(-1 + d[0], 2 + d[1], 21 + d[2])] = FX_FIRE_GLOW
    return parts(Body=v)


# --- StopWhistle (De Ploegbaas) -----------------------------------------------------------------------------------
def stop_light(lit):  # 4 wide, 8 high; `lit` = 0 the lower lamp (go), 1 the upper one (stop)
    def make():
        v, lamp = {}, {}
        box(v, -5, 4, -2, 2, 0, 19, lambda i, j, k: FX_IRON_LIGHT if j == -2 and (i in (-5, 4) or k in (0, 19)) else FX_IRON_DARK)
        for n, k0 in enumerate((5, 14)):
            for i in range(-4, 4):
                for k in range(-4, 4):
                    d = math.hypot(i + .5, k + .5)
                    if d <= 3.4:
                        if n == lit:
                            lamp[(i, -3, k0 + k)] = TINT_COLOR
                        else:
                            v[(i, -3, k0 + k)] = FX_BLACK
                    elif d <= 4.3 and k >= 0:  # a hood
                        for j in (-5, -4, -3):
                            v[(i, j, k0 + k)] = FX_IRON
        for i in range(-5, 5):
            for k in (20, 21):
                v[(i, 0, k)] = FX_YELLOW if (i + k) // 2 % 2 else FX_BLACK
        return parts(Body=v, Tint=lamp)
    return make


def whistle():  # 5 long
    v = {}
    for i, k, a, d in ring_points(6, 0):
        for j in range(-3, 3):
            if d > 4.4 or abs(j + .5) > 2:
                v[(i, j, k)] = FX_GOLD if k > -3 else FX_GOLD_DARK
    box(v, 0, 13, -3, 2, 2, 5, lambda i, j, k: FX_YELLOW if k == 5 else FX_GOLD)
    box(v, 4, 6, -3, 2, 4, 5, FX_BLACK)
    ball(v, (0, -3, 0), (2, 1.5, 2), FX_CORK)
    for n in range(8):  # its cord
        v[(-6 - n // 2, 0, 1 + round(math.sin(n) * 1.5))] = FX_VEIN
    return body(v)


# --- Infection (De Proefreus) --------------------------------------------------------------------------------------
def syringe():  # 5 high, the needle below
    v = {}
    box(v, 0, 0, 0, 0, 0, 6, FX_STEEL_LIGHT)
    for k in range(6, 20):
        for i in range(-3, 4):
            for j in range(-3, 4):
                d = math.hypot(i, j)
                if d <= (1.5 if k < 8 else 3.1):
                    if k < 8 or k > 18:
                        v[(i, j, k)] = FX_WHITE
                    elif d > 2.2:
                        v[(i, j, k)] = FX_GLASS if k > 15 or (k % 3 == 0 and i > 0) else FX_HEAL_GLOW
    box(v, -5, 5, -1, 1, 19, 19, FX_WHITE)
    box(v, -1, 1, -1, 1, 20, 24, FX_STEEL)
    box(v, -3, 3, -2, 2, 25, 25, FX_WHITE)
    box(v, 0, 0, -4, -4, 10, 14, FX_WHITE)  # a cross
    box(v, -1, 1, -4, -4, 12, 12, FX_WHITE)
    return parts(Body=v)


def microbe():  # 1.6 studs
    v = {}
    ball(v, (0, 0, 0), 3, lambda i, j, k: FX_VENOM_LIGHT if (i + j * 2 + k) % 5 == 0 else FX_VENOM)
    for d in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)):
        for n in (3, 4):
            v[tuple(c * n - (1 if c < 0 else 0) for c in d)] = FX_TOXIC_GLOW if n == 4 else FX_VENOM_DARK
    for i in (-2, 1):
        v[(i, -3, 1)] = FX_BLACK
    return body(v)


ROLES = [
    ("MagnetHorseshoe", magnet_horseshoe, MID), ("MagnetGear", magnet_gear, SMALL), ("MagnetBolt", magnet_bolt, SMALL), ("MagnetPlate", magnet_plate, SMALL),
    ("GroundFire", ground_fire(0), MID), ("GroundFireB", ground_fire(2.3), MID),
    ("SafeRing", safe_ring, MID), ("SafeArrow", safe_arrow, SMALL),
    ("SnowFlake", snow_flake, .12), ("IcePrison", ice_prison, MID),
    ("TentacleSegment", tentacle_segment, MID), ("TentacleTip", tentacle_tip, MID), ("TentacleHole", tentacle_hole, BIG),
    ("GazeEye", gaze_eye, MID), ("GazeRay", gaze_ray, .25),
    ("SoulRing", soul_ring, BIG), ("SoulWisp", soul_wisp, SMALL),
    ("TempleBoulder", temple_boulder, MID),
    ("StormBolt", storm_bolt, SMALL), ("StormCloud", storm_cloud, MID),
    ("ShadowBody", shadow_body, SMALL), ("ShadowLeg", shadow_leg, SMALL), ("ShadowArm", shadow_arm, SMALL),
    # the bosses of the Story and the Schrootexpeditie
    ("DarkEyes", dark_eyes, MID), ("SlimeTile", slime_tile, BIG), ("SlimeRaft", slime_raft, MID), ("TailSegment", tail_segment, MID), ("TailFin", tail_fin, MID),
    ("DynamiteBundle", dynamite, SMALL), ("StopLightRed", stop_light(1), MID), ("StopLightGreen", stop_light(0), MID), ("Whistle", whistle, MID),
    ("Syringe", syringe, SMALL), ("Microbe", microbe, SMALL),
]
