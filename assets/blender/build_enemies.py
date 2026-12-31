# Builds a set of voxel enemies: Enemies (enemy_shapes.py), ThemesA (Neon, Volcano, Moon), ThemesB
# (Polar, Underwater, Desert), ThemesC (Ghost, Jungle), ThemesD (Cloud, Abyss), StoryA (Story stages 1-5), StoryB (6-10), StoryC (11-14) BossA, BossB and BossC (bosses of Defense locations 1-5, 6-10 and of Story), BossSpecial (level 5 of every Defense location), Smithy and Chests (lobby), Weapons (and hands), IslandA, IslandB, IslandC to IslandJ (lobby island), each with its own palette; see SETS below.
#   blender -b --factory-startup --python assets/blender/build_enemies.py -- <set> [--render <folder>] [--export]
# --render writes preview pictures (one sheet with the front and one with the back of every enemy).
# --export writes assets/models/enemies/<set>.fbx (all enemies in a row, objects named
# <Enemy>_<Part>) and <set>_parts.json (sizes and joints in studs, for Config/EnemyMeshes).
# Enemies_texture.png (the palette; Story sets: <set>_texture.png) is always written; nothing else is changed.
import importlib
import json
import math
import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
import voxel_kit as kit  # noqa: E402

SETS = {"Enemies": ["enemy_shapes"], "ThemesA": ["theme_shapes_a", "theme_shapes_a2"],
        "ThemesB": ["theme_shapes_b_polar", "theme_shapes_b_sea", "theme_shapes_b_desert"],
        "ThemesC": ["theme_shapes_c_ghost", "theme_shapes_c_jungle"],
        "ThemesD": ["theme_shapes_d_cloud", "theme_shapes_d_abyss"],
        "StoryA": ["story_shapes_a1", "story_shapes_a2"],
        "StoryB": ["story_shapes_b1", "story_shapes_b2"],
        "StoryC": ["story_shapes_c1", "story_shapes_c2"],
        "ExpeditionA": ["expedition_shapes_a"],
        "ExpeditionB": ["expedition_shapes_b"],
        "ExpeditionC": ["expedition_shapes_c"],
        "BossA": ["boss_shapes_a1", "boss_shapes_a2"],
        "BossB": ["boss_shapes_b1", "boss_shapes_b2"],
        "BossC": ["boss_shapes_c1"],
        "BossExpA": ["boss_shapes_exp_a"],
        "BossExpB": ["boss_shapes_exp_b"],
        "BossExpC": ["boss_shapes_exp_c"],
        "BossSpecial": ["boss_shapes_s1", "boss_shapes_s2"],
        "Smithy": ["smithy_shapes"], "Chests": ["chest_shapes"], "Weapons": ["weapon_shapes"],
        "IslandA": ["island_shapes_a"], "IslandB": ["island_shapes_b"], "IslandC": ["island_shapes_c"], "IslandD": ["island_shapes_d"], "IslandE": ["island_shapes_e"], "IslandF": ["island_shapes_f"], "IslandG": ["island_shapes_g"], "IslandH": ["island_shapes_h"], "IslandI": ["island_shapes_i"], "IslandJ": ["island_shapes_j"], "IslandK": ["island_shapes_k"], "IslandL": ["island_shapes_l", "island_shapes_l_finds", "island_shapes_l_isles"], "IslandM": ["island_shapes_m"], "IslandN": ["island_shapes_n"], "Keeper": ["keeper_shapes"],
        "DefenseA": ["defense_shapes_a"], "DefenseB": ["defense_shapes_b"], "DefenseC": ["defense_shapes_c"], "DefenseD": ["defense_shapes_d"], "DefenseE": ["defense_shapes_e"], "DefenseF": ["defense_shapes_f"], "DefenseG": ["defense_shapes_g"], "DefenseH": ["defense_shapes_h"], "DefenseI": ["defense_shapes_i"], "DefenseJ": ["defense_shapes_j"], "DefenseK": ["defense_shapes_k"], "DefenseL": ["defense_shapes_l"], "DefenseM": ["defense_shapes_m"], "DefenseN": ["defense_shapes_n"], "DefenseO": ["defense_shapes_o"], "StoryMapA": ["story_map_shapes_a"], "StoryMapB": ["story_map_shapes_b"], "StoryMapC": ["story_map_shapes_c"], "StoryMapD": ["story_map_shapes_d"], "StoryMapE": ["story_map_shapes_e"], "StoryMapF": ["story_map_shapes_f"], "StoryMapG": ["story_map_shapes_g"], "StoryMapH": ["story_map_shapes_h"], "StoryMapI": ["story_map_shapes_i"], "StoryMapJ": ["story_map_shapes_j"], "StoryMapK": ["story_map_shapes_k"], "ExpMapD": ["expedition_map_shapes_d"], "ExpMapE": ["expedition_map_shapes_e"], "ExpMapA": ["expedition_map_shapes_a"], "ExpMapB": ["expedition_map_shapes_b"], "ExpMapC": ["expedition_map_shapes_c"],
        "Attachments": ["attachment_shapes"], "AttachPreview": ["attachment_preview"]}
FOLDERS = {"Smithy": "lobby", "Chests": "lobby", "Weapons": "weapons", "IslandA": "lobby", "IslandB": "lobby", "IslandC": "lobby", "IslandD": "lobby", "IslandE": "lobby", "IslandF": "lobby", "IslandG": "lobby", "IslandH": "lobby", "IslandI": "lobby", "IslandJ": "lobby", "IslandK": "lobby", "IslandL": "lobby", "IslandM": "lobby", "IslandN": "lobby", "Keeper": "lobby", "DefenseA": "defense", "DefenseB": "defense", "DefenseC": "defense", "DefenseD": "defense", "DefenseE": "defense", "DefenseF": "defense", "DefenseG": "defense", "DefenseH": "defense", "DefenseI": "defense", "DefenseJ": "defense", "DefenseK": "defense", "DefenseL": "defense", "DefenseM": "defense", "DefenseN": "defense", "DefenseO": "defense", "StoryMapA": "story", "StoryMapB": "story", "StoryMapC": "story", "StoryMapD": "story", "StoryMapE": "story", "StoryMapF": "story", "StoryMapG": "story", "StoryMapH": "story", "StoryMapI": "story", "StoryMapJ": "story", "StoryMapK": "story", "ExpMapD": "expedition", "ExpMapE": "expedition", "ExpMapA": "expedition", "ExpMapB": "expedition", "ExpMapC": "expedition", "Attachments": "weapons", "AttachPreview": "weapons"}  # in assets/models; the others are enemies
args = sys.argv[sys.argv.index("--") + 1:]
SET = args[0]
if SET in kit.STORY_COLORS:
    kit.use_story_palette(SET)
TEXTURE = SET if SET in kit.STORY_COLORS else "Enemies"
ROLES = [role for module in SETS[SET] for role in importlib.import_module(module).ROLES]
GLOW = {"Core", "LeftVent", "RightVent", "Eyes", "Fuse", "Lantern", "Cross", "Drips", "ShieldCracks"}

MODELS = os.path.join(os.path.dirname(HERE), "models", FOLDERS.get(SET, "enemies"))
SPACING, GIANT_SPACING = 6, 10
BOSSES = SET.startswith("Boss") or SET in FOLDERS  # very big voxels, several glowing colours per part
if BOSSES:
    SPACING = 60
WEAPON_LIKE = ("Weapons", "Attachments", "AttachPreview")
TILE = 480 if "--large" not in args else 900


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


def bury_glow(vox, glowing):
    """Glow that lies inside a thick body becomes ordinary: nobody sees it and it costs triangles."""
    around = [(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)]
    plain = next((c for c in vox.values() if c not in glowing), None)
    if plain is not None:
        for p in [p for p, c in vox.items() if c in glowing and all(tuple(p[n] + d[n] for n in range(3)) in vox for d in around)]:
            vox[p] = plain


def split_glow(parts):
    """Moves the voxels in a glowing colour to their own part <Part>Glow."""
    glowing = {kit.COLORS[name] for name in kit.GLOWING}
    result = {}
    for name, (vox, joint) in parts.items():
        if BOSSES:
            bury_glow(vox, glowing)
        glow = {p: c for p, c in vox.items() if c in glowing}
        if not glow or name in GLOW:
            result[name] = (vox, joint)
            continue
        # one glowing colour per part; a second one becomes part of the first
        colors = sorted(set(glow.values()), key=lambda c: -sum(1 for v in glow.values() if v == c))
        assert len(colors) == 1 or name == "Head" or BOSSES, f"{name}: more than one glowing colour"
        rest = {p: c for p, c in vox.items() if p not in glow}
        if rest:  # a flame is nothing but glow
            result[name] = (rest, joint)
        for n, c in enumerate(colors):
            result[name + "Glow" + ("" if n == 0 else str(n + 1))] = ({p: v for p, v in glow.items() if v == c}, joint)
    return result


def build():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    img = kit.save_palette(os.path.join(MODELS, TEXTURE + "_texture.png"), name=TEXTURE + "_texture")
    plain, glow = material(img, "Enemies", False), material(img, "EnemiesGlow", True)
    info, x = {}, 0.0
    for n, (role, make, voxel) in enumerate(ROLES):
        kit.reseed(20 + n)
        parts = split_glow(make())
        x += GIANT_SPACING if role.endswith("Giant") else SPACING
        coll = bpy.data.collections.new(role)
        bpy.context.scene.collection.children.link(coll)
        lowest = min(k for vox, _ in parts.values() for (_, _, k) in vox)
        info[role] = {"x": x, "parts": {}}
        total = 0
        for part, (vox, joint) in parts.items():
            is_glow = part in GLOW or part.rstrip("0123456789").endswith("Glow")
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
    reach = 90 if BOSSES else 40
    views = (("side", -70), ("back", 160)) if SET in WEAPON_LIKE else (("front", 30), ("back", 205))
    for view, angle in views:
        rows = (len(ROLES) + 3) // 4
        sheet = [0.0] * (TILE * 4 * TILE * rows * 4)
        for n, (role, _, _) in enumerate(ROLES):
            parts = info[role]["parts"].values()
            top = max(p["center"][1] + p["size"][1] / 2 for p in parts)
            wide = 2 * max(abs(p["center"][a]) + p["size"][a] / 2 for p in parts for a in (0, 2))
            cam.data.ortho_scale = max(top, wide * 1.1) * 1.15
            if BOSSES:  # long bodies: frame what the camera sees
                lo, hi = (f(f(p["center"][0] - p["size"][0] / 2, p["center"][0] + p["size"][0] / 2) for p in parts) for f in (min, max))
                cam.data.ortho_scale = max(top * 1.2, (hi - lo) * 1.15, wide * .75)
            middle = 0
            if SET in WEAPON_LIKE:  # long and lying down
                lo, hi = (f(f(p["center"][2] - p["size"][2] / 2, p["center"][2] + p["size"][2] / 2) for p in parts) for f in (min, max))
                middle = (lo + hi) / 2
                cam.data.ortho_scale = max(top * 1.4, (hi - lo) * 1.08)
            target.location = (info[role]["x"], middle, top / 2)
            for other, _, _ in ROLES:
                bpy.data.collections[other].hide_render = other != role
            a = math.radians(angle)
            cam.location = (info[role]["x"] + math.sin(a) * reach, middle - math.cos(a) * reach, top / 2 + reach * .3)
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
if "--export" in args:
    export(data)
if "--render" in args:
    render(args[args.index("--render") + 1], data)
