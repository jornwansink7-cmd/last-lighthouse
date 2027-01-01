# Which models on the maps (Story, Defense, expedition) really float, or stand in each other or in the rock, voxel by voxel (from the project folder):
#   blender -b --factory-startup --python assets/blender/check_map_voxels.py -- [Stage6 MoonBase Factory ...]
# tools/check_maps.py finds the pairs with boxes, this looks at the voxels in them.
import sys, io, glob, os, re, importlib, contextlib
sys.dont_write_bytecode = True
sys.path[:0] = ['assets/blender', 'tools']
import voxel_kit as kit
import check_maps as rough

stages = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
MODELS = {}
SETS = {'StoryMaps': ('story_map_shapes_', 'StoryMap'), 'DefenseMaps': ('defense_shapes_', 'Defense'), 'ExpeditionMaps': ('expedition_map_shapes_', 'ExpMap')}


def load(kind, wanted):
    prefix, palette = SETS[kind]
    for path in sorted(glob.glob(f'assets/blender/{prefix}?.py')):
        name = os.path.basename(path)[:-3]
        if not any((kind, role) not in MODELS for role in wanted):
            return
        kit.use_story_palette(palette + name[-1].upper())
        for role, make, v in importlib.import_module(name).ROLES:
            if role not in wanted or (kind, role) in MODELS:
                continue
            kit.reseed(20)
            cells = {(-i, k, j) for voxels, _ in make().values() for (i, j, k) in voxels}
            low = [min(c[a] for c in cells) for a in range(3)]
            MODELS[kind, role] = ({tuple(c[a] - low[a] for a in range(3)) for c in cells}, v, rough.SIZES[role][0])


def world(t, cell):
    _, v, low = MODELS[kind, t['role']]
    p = [(low[a] + (cell[a] + .5) * v) * t['scale'][a] for a in range(3)]
    return [t['pos'][a] + sum(t['r'][a][b] * p[b] for b in range(3)) for a in range(3)]


def inside(t, w):
    cells, v, low = MODELS[kind, t['role']]
    d = [w[a] - t['pos'][a] for a in range(3)]
    p = [sum(t['r'][b][a] * d[b] for b in range(3)) / t['scale'][a] for a in range(3)]
    return tuple(int((p[a] - low[a]) // v) for a in range(3)) in cells


for stage in stages or [f[:-11] for k in rough.KINDS for f in sorted(os.listdir('src/world/' + k))]:
    kind = rough.kind_of(stage)
    with contextlib.redirect_stdout(io.StringIO()):
        things, pairs, at = rough.check(stage)
    load(kind, {t['role'] for t in things})
    print(f'## {stage}: {len(things)} things')
    label = lambda t: f"{t['role']} ({t['x']:.0f}, {t['y0']:.0f}, {t['z']:.0f})"
    for a, b in pairs:
        if (kind, a['role']) not in MODELS or (kind, b['role']) not in MODELS:
            continue
        if len(MODELS[kind, a['role']][0]) * MODELS[kind, a['role']][1] ** 3 > len(MODELS[kind, b['role']][0]) * MODELS[kind, b['role']][1] ** 3:
            a, b = b, a
        cells = MODELS[kind, a['role']][0]
        hit = sum(inside(b, world(a, c)) for c in cells)
        if hit / len(cells) > .02:
            print(f"##   {hit / len(cells):4.0%} of {label(a)} in {label(b)}  {a['path']} - {b['path']}")
    for t in things:
        if (kind, t['role']) not in MODELS:
            continue
        cells, v, _ = MODELS[kind, t['role']]
        deep, gap = 0, 9e9
        for c in cells:
            if c[1] * v * t['scale'][1] < .6:
                x, y, z = world(t, c)
                gap = min([gap] + [y - v / 2 - q[3] for q in at(x, z) if q[3] <= t['y0'] + 1.5])
        if gap > .6:
            print(f"##   floats {gap:.1f}  {label(t)}  {t['path']}")
        for c in cells:
            x, y, z = world(t, c)
            if y > t['y0'] + 1:
                deep += any(q[2] < y < q[3] for q in at(x, z))
        if deep / len(cells) > .06:
            print(f"##   {deep / len(cells):4.0%} of {label(t)} in the ground or a block  {t['path']}")
