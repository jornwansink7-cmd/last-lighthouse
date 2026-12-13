# Builds a set of voxel enemies: Enemies (enemy_shapes.py) or ThemesA (theme_shapes_a.py).
#   blender -b --factory-startup --python assets/blender/build_enemies.py -- <set> [--render <folder>] [--export]
# --theme <map> shows the set in a location's colours (only for --render).
# --render writes preview pictures (one sheet with the front and one with the back of every enemy).
# --export writes assets/models/enemies/<set>.fbx (all enemies in a row, objects named
# <Enemy>_<Part>) and <set>_parts.json (sizes and joints in studs, for Config/EnemyMeshes). With
# THEME_TEXTURES the FBX also has a small cube Theme_<map> per location, only to get its palette
# into Roblox. Enemies_texture.png (the palette) is always written; nothing else is changed.
import importlib
import json
import math
import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
import theme_colors  # noqa: E402
import voxel_kit as kit  # noqa: E402

SETS = {"Enemies": "enemy_shapes", "ThemesA": "theme_shapes_a"}
args = sys.argv[sys.argv.index("--") + 1:]
SET = args[0]
shapes = importlib.import_module(SETS[SET])
GLOW = {"Eyes", "Fuse", "Lantern", "Cross", "Drips", "ShieldCracks"}

MODELS = os.path.join(os.path.dirname(HERE), "models", "enemies")
SPACING, GIANT_SPACING = 6, 10
TILE = 480


def material(img, name, glow):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    tex.interpolation = "Closest"
    nt.links.new(tex.outputs[0], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = .6
    if glow:
        nt.links.new(tex.outputs[0], bsdf.inputs["Emission Color"])
        bsdf.inputs["Emission Strength"].default_value = 1.5
    return mat


def split_glow(parts):
    """Moves the voxels in a glowing colour to their own part <Part>Glow."""
    glowing = {kit.COLORS[name] for name in kit.GLOWING}
    result = {}
    for name, (vox, joint) in parts.items():
        glow = {p: c for p, c in vox.items() if c in glowing}
        if not glow or name in GLOW:
            result[name] = (vox, joint)
            continue
        # one glowing colour per part; a second one becomes part of the first
        colors = sorted(set(glow.values()), key=lambda c: -sum(1 for v in glow.values() if v == c))
        assert len(colors) == 1 or name == "Head", f"{name}: more than one glowing colour"
        result[name] = ({p: c for p, c in vox.items() if p not in glow}, joint)
        for n, c in enumerate(colors):
            result[name + "Glow" + ("" if n == 0 else str(n + 1))] = ({p: v for p, v in glow.items() if v == c}, joint)
    return result


def theme_cubes():
    """One small cube per location that carries its palette texture."""
    coll = bpy.data.collections.new("Themes")
    bpy.context.scene.collection.children.link(coll)
    for n, theme in enumerate(theme_colors.THEMES):
        img = kit.save_palette(os.path.join(MODELS, "themes", theme + ".png"), theme_colors.palette(theme), theme)
        kit.make_object("Theme_" + theme, {(0, 0, 0): n}, (0, 0, 0), 1, (n * 2, 6, 0), material(img, theme, False), coll)
    coll.hide_render = True


def build():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    img = kit.save_palette(os.path.join(MODELS, "Enemies_texture.png"))
    if "--theme" in args:  # preview only: the set in the colours of a location
        theme = args[args.index("--theme") + 1]
        img = kit.save_palette(os.path.join(MODELS, "themes", theme + ".png"), theme_colors.palette(theme), theme)
    plain, glow = material(img, "Enemies", False), material(img, "EnemiesGlow", True)
    info, x = {}, 0.0
    for n, (role, make, voxel) in enumerate(shapes.ROLES):
        kit.reseed(20 + n)
        parts = split_glow(make())
        x += GIANT_SPACING if role.endswith("Giant") else SPACING
        coll = bpy.data.collections.new(role)
        bpy.context.scene.collection.children.link(coll)
        lowest = min(k for vox, _ in parts.values() for (_, _, k) in vox)
        info[role] = {"x": x, "parts": {}}
        total = 0
        for part, (vox, joint) in parts.items():
            is_glow = part in GLOW or part.endswith("Glow")
            _, tris = kit.make_object(f"{role}_{part}", vox, joint, voxel, (x, 0, -lowest * voxel), glow if is_glow else plain, coll)
            total += tris
            lo = [min(p[a] for p in vox) * voxel for a in range(3)]
            hi = [(max(p[a] for p in vox) + 1) * voxel for a in range(3)]
            up = -lowest * voxel
            # Roblox: x = -Blender x (the body faces -Z there), y = up, z = Blender y
            info[role]["parts"][part] = {
                "size": [hi[0] - lo[0], hi[2] - lo[2], hi[1] - lo[1]],
                "center": [-(lo[0] + hi[0]) / 2, (lo[2] + hi[2]) / 2 + up, (lo[1] + hi[1]) / 2],
                "joint": [-joint[0] * voxel, joint[2] * voxel + up, joint[1] * voxel],
                "color": kit.PALETTE[next(iter(vox.values()))][1] if is_glow else None,
            }
        points = [p for vox, _ in parts.values() for p in vox]
        dims = [(max(p[a] for p in points) + 1 - min(p[a] for p in points)) * voxel for a in range(3)]
        print("# %-13s tris %5d  parts %2d  width %.1f  height %.1f  depth %.1f" % (role, total, len(parts), dims[0], dims[2], dims[1]))
    return info


def render(folder, info):
    scene = bpy.context.scene
    for ob in bpy.data.objects:
        if ob.name.endswith("ShieldCracks"):
            ob.hide_render = True  # only shows after a hit
    world = bpy.data.worlds.new("Preview")
    scene.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (.10, .13, .22, 1)
    for rot, energy, color in (((50, 0, -35), 3.0, (1, .96, .9)), ((65, 0, 140), 1.5, (.5, .7, 1))):
        sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
        sun.data.energy, sun.data.color = energy, color
        sun.rotation_euler = [math.radians(a) for a in rot]
        scene.collection.objects.link(sun)
    cam = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    cam.data.type = "ORTHO"
    scene.collection.objects.link(cam)
    scene.camera = cam
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x = scene.render.resolution_y = TILE
    target = bpy.data.objects.new("Target", None)
    scene.collection.objects.link(target)
    track = cam.constraints.new("TRACK_TO")
    track.target = target
    track.track_axis, track.up_axis = "TRACK_NEGATIVE_Z", "UP_Y"
    for view, angle in (("front", 30), ("back", 205)):
        rows = (len(shapes.ROLES) + 3) // 4
        sheet = [0.0] * (TILE * 4 * TILE * rows * 4)
        for n, (role, _, _) in enumerate(shapes.ROLES):
            parts = info[role]["parts"].values()
            top = max(p["center"][1] + p["size"][1] / 2 for p in parts)
            wide = 2 * max(abs(p["center"][a]) + p["size"][a] / 2 for p in parts for a in (0, 2))
            cam.data.ortho_scale = max(top, wide) * 1.15
            target.location = (info[role]["x"], 0, top / 2)
            for other, _, _ in shapes.ROLES:
                bpy.data.collections[other].hide_render = other != role
            a = math.radians(angle)
            cam.location = (info[role]["x"] + math.sin(a) * 40, -math.cos(a) * 40, top / 2 + 12)
            path = os.path.join(folder, f"{role}_{view}.png")
            scene.render.filepath = path
            bpy.ops.render.render(write_still=True)
            img = bpy.data.images.load(path)
            px = list(img.pixels)
            ox, oy = (n % 4) * TILE, (rows - 1 - n // 4) * TILE
            for y in range(TILE):
                start = ((oy + y) * TILE * 4 + ox) * 4
                sheet[start:start + TILE * 4] = px[y * TILE * 4:(y + 1) * TILE * 4]
        out = bpy.data.images.new("Sheet", TILE * 4, TILE * rows)
        out.pixels = sheet
        out.filepath_raw = os.path.join(folder, f"sheet_{view}.png")
        out.file_format = "PNG"
        out.save()


def export(info):
    with open(os.path.join(MODELS, SET + "_parts.json"), "w") as f:
        json.dump(info, f, indent=1)
    for ob in bpy.context.scene.objects:
        ob.select_set(ob.type == "MESH")
    bpy.ops.export_scene.fbx(
        filepath=os.path.join(MODELS, SET + ".fbx"),
        use_selection=True,
        object_types={"MESH"},
        global_scale=0.01,  # Studio reads the FBX centimetres as studs
        path_mode="COPY",
        embed_textures=True,
        mesh_smooth_type="FACE",
        bake_anim=False,
    )
    print("# exported")


data = build()
if getattr(shapes, "THEME_TEXTURES", False):
    theme_cubes()
if "--export" in args:
    export(data)
if "--render" in args:
    render(args[args.index("--render") + 1], data)
