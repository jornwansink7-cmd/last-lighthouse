# Pictures of a Story map with the voxel models of one set on it (the rest as blocks), without Studio (from the project folder):
#   blender -b --factory-startup --python assets/blender/story_map_preview.py -- <map> <folder> '[["name",[camera x,y,z],[look at x,y,z]], ...]' [set]
import bpy,json,sys,os,math
from mathutils import Matrix,Vector
sys.dont_write_bytecode=True
sys.path.insert(0,'assets/blender')
import voxel_kit as kit
a=sys.argv[sys.argv.index('--')+1:]; MAP,out,views=a[0],a[1],json.loads(a[2])
SET=a[3] if len(a)>3 else 'StoryMapD'; kit.use_story_palette(SET)
import importlib
ROLES=importlib.import_module('story_map_shapes_'+SET[-1].lower()).ROLES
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
import re
LOOKS={n:(i,float(b),[float(q) for q in f.split(',')]) for n,i,b,f in re.findall(r'\n\t(\w+) = \{[^\n]*?mesh = \{ id = "(\w+)", bottom = ([\d.]+), fit = Vector3.new\(([^)]*)\)',open('src/shared/Config/BlockModels.luau').read())}
def look_of(x):
    for k in x.get('Children',[]):
        if k['Name']=='Blocks' and k['Properties']['Value'] in LOOKS and LOOKS[k['Properties']['Value']][0] in src: return LOOKS[k['Properties']['Value']]
mp=json.load(open('src/world/StoryMaps/'+MAP+'.model.json'))
def walk(x,inside=False):
    kids=x.get('Children',[]); mine=[k for k in kids if k['ClassName']=='CFrameValue' and k['Name'] in src]
    for k in mine:
        s=next((q['Properties']['Value'] for q in k.get('Children',[]) if q['Name']=='Scale'),(1,1,1))
        put(k['Name'],cf({'Properties':{'CFrame':k['Properties']['Value']}})@Matrix.Diagonal((s[0],s[2],s[1],1)))
    dressed=inside or bool(mine)
    if x['ClassName']=='Part':
        glow=x['Name'] in ('LanternGlow','Lantern')
        if x['Name'] in src and x['Properties'].get('Transparency')==1: put(x['Name'],cf(x)); dressed=True
        elif look_of(x):
            i,b,f=look_of(x); s=[p/q for p,q in zip(x['Properties']['Size'],f)]; put(i,cf(x,-b*s[1])@Matrix.Diagonal((s[0],s[2],s[1],1)))
        elif glow or not dressed: box(x)
        if glow:
            l=bpy.data.lights.new('l','POINT'); l.energy=6000 if x["Properties"]["Size"][0]>1 else 500; l.color=(1,.7,.4); l.use_shadow=False; o=bpy.data.objects.new('l',l); o.matrix_world=cf(x,-1); scene.collection.objects.link(o)
    for k in kids:
        if k['ClassName']!='CFrameValue': walk(k,dressed)
for k in mp['Children']: walk(k)
w=bpy.data.worlds.new('w'); scene.world=w; w.use_nodes=True; next(n for n in w.node_tree.nodes if n.type=='BACKGROUND').inputs[0].default_value=(.16,.2,.32,1)
s=bpy.data.objects.new('s',bpy.data.lights.new('s','SUN')); s.data.energy=2.2; s.data.color=(.85,.9,1); s.rotation_euler=(.9,0,.7); scene.collection.objects.link(s)
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); cam.data.clip_end=2000; cam.data.lens=26; scene.collection.objects.link(cam); scene.camera=cam
scene.render.resolution_x,scene.render.resolution_y=1280,760; scene.view_settings.view_transform='Standard'
for n,(name,p,t) in enumerate(views):
    P,T=M@Vector(p),M@Vector(t); cam.location=P; cam.rotation_euler=(T-P).to_track_quat('-Z','Y').to_euler(); scene.render.filepath=os.path.join(out,f'view_{name}.png'); bpy.ops.render.render(write_still=True)
print('done')
