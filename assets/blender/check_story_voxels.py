# Which models on the Story maps really stand in each other or in the rock, voxel by voxel (from the project folder):
#   blender -b --factory-startup --python assets/blender/check_story_voxels.py -- [Stage6 ...]
# tools/check_story_maps.py finds the pairs with boxes, this looks at the voxels in them.
import sys, io, glob, os, re, importlib, contextlib
sys.dont_write_bytecode = True
sys.path[:0] = ['assets/blender', 'tools']
import voxel_kit as kit
import check_story_maps as rough

stages = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
MODELS = {}
for path in sorted(glob.glob('assets/blender/story_map_shapes_*.py')):
    name = os.path.basename(path)[:-3]
    if not re.fullmatch(r'story_map_shapes_[a-z]', name):
        continue
    letter = name[-1].upper()
    kit.use_story_palette('StoryMap' + letter)
    for role, make, v in importlib.import_module(name).ROLES:
        if role not in rough.SIZES:
            continue
        kit.reseed(20)
        cells = {(-i, k, j) for voxels, _ in make().values() for (i, j, k) in voxels}
        low = [min(c[a] for c in cells) for a in range(3)]
        MODELS[role] = ({tuple(c[a] - low[a] for a in range(3)) for c in cells}, v, rough.SIZES[role][0])


def world(t, cell):
    _, v, low = MODELS[t['role']]
    p = [(low[a] + (cell[a] + .5) * v) * t['scale'][a] for a in range(3)]
    return [t['pos'][a] + sum(t['r'][a][b] * p[b] for b in range(3)) for a in range(3)]


def inside(t, w):
    cells, v, low = MODELS[t['role']]
    d = [w[a] - t['pos'][a] for a in range(3)]
    p = [sum(t['r'][b][a] * d[b] for b in range(3)) / t['scale'][a] for a in range(3)]
    return tuple(int((p[a] - low[a]) // v) for a in range(3)) in cells


for stage in stages or [f'Stage{n}' for n in range(1, 16)]:
    with contextlib.redirect_stdout(io.StringIO()):
        things, pairs, at = rough.check(stage)
    print(f'## {stage}')
    label = lambda t: f"{t['role']} ({t['x']:.0f}, {t['y0']:.0f}, {t['z']:.0f})"
    for a, b in pairs:
        if a['role'] not in MODELS or b['role'] not in MODELS:
            continue
        if len(MODELS[a['role']][0]) * MODELS[a['role']][1] ** 3 > len(MODELS[b['role']][0]) * MODELS[b['role']][1] ** 3:
            a, b = b, a
        cells = MODELS[a['role']][0]
        hit = sum(inside(b, world(a, c)) for c in cells)
        if hit / len(cells) > .02:
            print(f"##   {hit / len(cells):4.0%} of {label(a)} in {label(b)}  {a['path']} - {b['path']}")
    for t in things:
        if t['role'] not in MODELS:
            continue
        cells, v, _ = MODELS[t['role']]
        deep = 0
        for c in cells:
            x, y, z = world(t, c)
            if y > t['y0'] + 1:
                deep += any(q[2] < y < q[3] for q in at(x, z))
        if deep / len(cells) > .06:
            print(f"##   {deep / len(cells):4.0%} of {label(t)} in the ground or a block  {t['path']}")
