# Pictures of an expedition map with its voxel models on it, without Studio (from the project folder):
#   blender -b --factory-startup --python assets/blender/expedition_map_preview.py -- <map> <folder> '[["name",[camera x,y,z],[look at x,y,z]], ...]'
import bpy,json,sys,os,math
from mathutils import Matrix,Vector
sys.dont_write_bytecode=True
sys.path.insert(0,'assets/blender')
import voxel_kit as kit
a=sys.argv[sys.argv.index('--')+1:]; MAP,out,views=a[0],a[1],json.loads(a[2])
kit.use_story_palette({'Outskirts':'ExpMapA','Factory':'ExpMapB','Military':'ExpMapC'}[MAP]) # each starts with the colours of the one before
import expedition_map_shapes_a
if MAP!='Outskirts': import expedition_map_shapes_b
if MAP=='Military': import expedition_map_shapes_c
ROLES=expedition_map_shapes_a.ROLES+(expedition_map_shapes_b.ROLES if MAP!='Outskirts' else [])+(expedition_map_shapes_c.ROLES if MAP=='Military' else [])
for o in list(bpy.data.objects): bpy.data.objects.remove(o,do_unlink=True)
img=kit.save_palette(os.path.join(out,'pal.png'),name='pal')
def mat(name,col=None,glow=False,tex=False):
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; b=next(n for n in nt.nodes if n.type=='BSDF_PRINCIPLED'); b.inputs['Roughness'].default_value=.8
    if tex:
        t=nt.nodes.new('ShaderNodeTexImage'); t.image=img; t.interpolation='Closest'; nt.links.new(t.outputs[0],b.inputs['Base Color'])
        if glow: nt.links.new(t.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=2
    else:
        c=[((v+.055)/1.055)**2.4 if v>.04 else v/12.9 for v in col]; b.inputs['Base Color'].default_value=(*c,1)
        if glow: b.inputs['Emission Color'].default_value=(*c,1); b.inputs['Emission Strength'].default_value=4
    return m
plain,gl=mat('p',tex=True),mat('g',glow=True,tex=True)
hidden=bpy.data.collections.new('src'); glowing={kit.COLORS[n] for n in kit.GLOWING}; src={}
for n,(role,make,v) in enumerate(ROLES):
    kit.reseed(20+n); ps=make(); low=min(k for vx,_ in ps.values() for (_,_,k) in vx); src[role]=[]
    for name,(vx,j) in ps.items():
        for g in (0,1):
            q={p:c for p,c in vx.items() if (c in glowing)==bool(g)}
            if q:
                o,_=kit.make_object(f'{role}_{name}{g}',q,j,v,(0,0,-low*v),gl if g else plain,hidden); src[role].append((o.data,o.matrix_world.copy() if False else Matrix.Translation(o.location)))
M=Matrix(((-1,0,0,0),(0,0,1,0),(0,1,0,0),(0,0,0,1)))
def cf(p,dy=0):
    c=p['Properties']['CFrame']['CFrame']; r=c['orientation']; t=c['position']
    m=Matrix([[*r[i],t[i]] for i in range(3)]+[[0,0,0,1]]); m=m@Matrix.Translation((0,dy,0)); return M@m@M.inverted()
scene=bpy.context.scene; mats={}
bpy.ops.mesh.primitive_cube_add(size=1); cube=bpy.context.object.data; cube.materials.append(None); bpy.data.objects.remove(bpy.context.object)
def box(p):
    pr=p['Properties']
    if pr.get('Transparency',0)>=1: return
    col=tuple(pr['Color']); glow=pr['Material']['Enum']==288; key=(col,glow)
    if key not in mats: mats[key]=mat('b',col,glow)
    o=bpy.data.objects.new('b',cube); s=pr['Size']; o.matrix_world=cf(p)@Matrix.Diagonal((s[0],s[2],s[1],1)); o.material_slots[0].link='OBJECT'; o.material_slots[0].material=mats[key]; scene.collection.objects.link(o)
def put(role,m):
    for d,loc in src[role]:
        o=bpy.data.objects.new(role,d); o.matrix_world=m@loc; scene.collection.objects.link(o)
mp=json.load(open('src/world/ExpeditionMaps/'+MAP+'.model.json')); kids={c['Name']:c for c in mp['Children']}
for p in kids['Island']['Children']: box(p)
for p in kids['Props']['Children']: put(p['Name'],cf(p))
for p in kids['Loot']['Children']: put(p['Children'][0]['Properties']['Value'],cf(p,-p['Properties']['Size'][1]/2))
nl=0
for p in kids.get('PoisonClouds',{'Children':[]})['Children']: box(p)
for p in kids['Lanterns']['Children']:
    box(p); l=bpy.data.lights.new('l','POINT'); l.energy=9000; l.color=(1,.7,.4); l.use_shadow=False; o=bpy.data.objects.new('l',l); o.matrix_world=cf(p,-1); scene.collection.objects.link(o)
for p in kids['Extraction']['Children']:
    if p['Name']=='Beacon': put('FlarePost',cf(p,-2.75))
    elif p['Name']=='Boat': put('RescueBoat',cf(p['Children'][0]))
    else: box(p)
w=bpy.data.worlds.new('w'); scene.world=w; w.use_nodes=True; next(n for n in w.node_tree.nodes if n.type=='BACKGROUND').inputs[0].default_value=(.16,.2,.32,1)
s=bpy.data.objects.new('s',bpy.data.lights.new('s','SUN')); s.data.energy=2.2; s.data.color=(.85,.9,1); s.rotation_euler=(.9,0,.7); scene.collection.objects.link(s)
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); cam.data.clip_end=2000; cam.data.lens=26; scene.collection.objects.link(cam); scene.camera=cam
scene.render.resolution_x,scene.render.resolution_y=1280,760; scene.view_settings.view_transform='Standard'
for n,(name,p,t) in enumerate(views):
    P,T=M@Vector(p),M@Vector(t); cam.location=P; cam.rotation_euler=(T-P).to_track_quat('-Z','Y').to_euler(); scene.render.filepath=os.path.join(out,f'view_{name}.png'); bpy.ops.render.render(write_still=True)
print('done')
