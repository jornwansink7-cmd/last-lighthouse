# The island from above for the menu of the ghost fisherman: the real layout of Config/LobbyModels on the
# ground of tools/island_ground.py, with the first so many upgrades restored. Writes Map<n>.png (scenes.py
# turns it into the background Island<n>) and map.json: where every upgrade is in the picture, 0..1
# (UiImages.island.at is based on it).
#   blender -b --factory-startup --python assets/ui/island_map.py -- <out folder> <upgrades bought>
import sys,os,re,json,math,random
import bpy,numpy as np
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view
sys.dont_write_bytecode=True
ROOT=os.path.abspath("."); sys.path[:0]=[ROOT+"/assets/blender",ROOT+"/tools"]
import product_icons as P, island_ground as G
args=sys.argv[sys.argv.index("--")+1:]; OUT=args[0]; BOUGHT=int(args[1]) if len(args)>1 else 6
ORDER="Harbor Smithy Workbench Boathouse Garden CliffCannon LighthouseLamp PotionHut RadioTower Arsenal KeeperHouse Campfire TrophyHall Lighthouse".split()
STAGE={n:i+1 for i,n in enumerate(ORDER)}; STAGE["PathsAndStairs"]=4
src=open("src/shared/Config/LobbyModels.luau",encoding="utf8").read()
where={}
for s in "Smithy IslandA IslandB IslandC IslandD IslandE IslandF IslandG IslandH IslandK".split():
    for role in json.load(open(f"assets/models/lobby/{s}_parts.json")): where.setdefault(role,"lobby/"+s)
for ob in list(bpy.data.objects): bpy.data.objects.remove(ob)
def put(role,x,y,z,turn=0,scale=1):
    P.model(where[role],role,(-x,z,y),scale,turn)
def num(t): return [float(a) for a in t.split(",")]
def done(spot): return STAGE.get(spot,99)<=BOUGHT
BIG=1.1  # the buildings a little larger than life
def placed(px,py,pz,turn,item):
    m=re.search(r'model = "(\w+)"',item).group(1); o=re.search(r"offset = v\(([^)]*)\)",item); t=re.search(r"turn = (-?[\d.]+)",item)
    ox,oy,oz=num(o.group(1)) if o else (0,0,0); a=math.radians(turn)
    s=1 if m.startswith(("Harbor","Motorboat","Boat","Sail","Sunken","Lighthouse","Lamp","Stairs")) else BIG
    put(m,px+ox*math.cos(a)+oz*math.sin(a),py+oy,pz-ox*math.sin(a)+oz*math.cos(a),turn+(float(t.group(1)) if t else 0),s)
at={}
body=src[src.index("\tspots = {"):src.index("} :: { [string]: Spot }")]
for m in re.finditer(r"\n\t\t(\w+) = \{(.*?)\n\t\t\},",body,re.S):
    name,t=m.groups(); px,py,pz=num(re.search(r"position = v\(([^)]*)\)",t).group(1)); tt=re.search(r"\n\t\t\tturn = ([\d.]+)",t); turn=float(tt.group(1)) if tt else 0
    at[name]=(px,py,pz)
    if name=="PathsAndStairs":
        new=done(name); strip,stairs=("PathNew","Stairs") if new else ("PathOld","StairsRuin")
        for x0,z0,x1,z1,n in ((0,-63,0,-39,3),(27,27,60,30,4),(27,-27,75,-39,6)):
            for k in range(n):
                f=(k+.5)/n; put(strip,x0+(x1-x0)*f,-.1+k%3*.02,z0+(z1-z0)*f,math.degrees(math.atan2(x1-x0,z1-z0)))
        put(stairs,60,0,36.8); put(stairs,60,4,44.8); continue
    part=re.search((r"restored" if done(name) else r"broken")+r" = (\{[^\n]*\}|\{.*?\n\t\t\t\}),?(?=\n|$)",t,re.S).group(1)
    for item in re.findall(r"\{ (model = [^{}]*) \}",part): placed(px,py,pz,turn,item)
    if name=="Lighthouse" and False: pass
ring=src[src.index("square = {"):]
for m in re.finditer(r'\{ spot = "(\w+)", kind = "(\w+)", at = (-?[\d.]+)(?:, r = ([\d.]+))? \}',ring):
    spot,kind,a,r=m.groups(); a=float(a); r=float(r or 0); new=done(spot); x,z=math.sin(math.radians(a))*r,math.cos(math.radians(a))*r
    role={"Plaza":"PlazaNew" if new else "PlazaOld","Ring":"RingNew" if new else "RingOld","Planter":"PlanterNew" if new else "PlanterOld","Bench":"BenchNew" if new else "BenchOld","Lamp":"LanternNew" if new else "LanternOld"}[kind]
    put(role,x,.05,z,a+(180 if kind in("Bench","Planter") else 0) if kind!="Plaza" else a)
    if kind=="Planter": put("Tree" if new else "TreeDead",x,1,z,a,.7)
n=0
items=src[src.index("\t\titems = {"):src.index("lanterns = {")]
for m in re.finditer(r"\{ ((?:before|after) = [^{}]*x = [^{}]*) \}",items):
    t=m.group(1); g=lambda k,d=None:(re.search(r"\b%s = \"?(-?[\w.]+)"%k,t) or [0,d])[1]
    st=float(g("stage",99)); role=g("after") if st<=BOUGHT else g("before")
    if not role or role not in where: continue
    x,z=float(g("x")),float(g("z")); top=G.ground(x,z)[1]; y=g("y"); y=float(y) if y else (top if top is not None else -3)-.25
    put(role,x,y,z,float(g("turn",0)),float(g("scale",1))); n+=1
rng=random.Random(3)
for k in range(900):
    x,z=rng.uniform(-110,110),rng.uniform(-110,110); kind,top=G.ground(x,z)
    if kind!="grass" or math.hypot(x,z)<43 or any(math.hypot(x-p[0],z-p[2])<15 for p in at.values() if p!=(0,0,0)) or abs(x)<6 and z<0: continue
    if k%5<4: put(("GrassGreen","GrassGreen","FlowersWarm","GrassGreen","GrassGreen","GrassGreen","FlowersCool","GrassGreen")[k%8],x,top,z,k*37,1.4)
    elif k%2: put(("Tree","Pine","Bush")[k%3],x,top-.2,z,k*41,rng.uniform(.8,1.1))
# Ground: every column a block
tones={"grass":("#5FA84C","#569C45","#69B355","#4F9340"),"sand":("#EBD196","#E0C283","#F2DCA6"),"rock":("#8C93A0","#7F8693","#989FAB"),"sea":("#2F86AE","#2A7CA4","#358FB6","#3C9AC0"),"shore":("#63BFD6","#59B5CE","#70CADF")}
mesh={}
def box(color,x0,x1,z0,z1,y0,y1):
    V,F=mesh.setdefault(color,([],[])); i=len(V)
    V+=[(-a,c,b) for a,b,c in((x0,y0,z0),(x1,y0,z0),(x1,y0,z1),(x0,y0,z1),(x0,y1,z0),(x1,y1,z0),(x1,y1,z1),(x0,y1,z1))]
    F+=[tuple(i+q for q in f) for f in((4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7))]
land=set()
for i,j,kind,top in G.cells():
    land.add((i//2,j//2)); x,z=i*2,j*2; c=rng.choice(tones["grass" if kind=="rock" and top>=7.5 and rng.random()<.85 else kind])
    box(c,x,x+2,z,z+2,-7,top)
for i in range(-90,90):
    for j in range(-90,90):
        near=any((i+a,j+b) in land for a in(-2,0,2) for b in(-2,0,2))
        box(rng.choice(tones["shore" if near else "sea"]),i*4,i*4+4,j*4,j*4+4,-4,-3+rng.choice((0,0,.25)))
for c,(V,F) in mesh.items():
    m=bpy.data.meshes.new("g"); m.from_pydata(V,[],F); m.materials.append(P.material(paint=c)); ob=bpy.data.objects.new("g",m); bpy.context.scene.collection.objects.link(ob)
sc=bpy.context.scene; w=bpy.data.worlds.new("W"); sc.world=w; w.use_nodes=True
b=next(q for q in w.node_tree.nodes if q.type=="BACKGROUND"); b.inputs[0].default_value=(.75,.82,1,1); b.inputs[1].default_value=.75
sun=bpy.data.objects.new("S",bpy.data.lights.new("S","SUN")); sun.data.energy=3.2; sun.data.color=(1,.95,.85); sun.rotation_euler=(math.radians(42),math.radians(-12),math.radians(38)); sc.collection.objects.link(sun)
cam=bpy.data.objects.new("C",bpy.data.cameras.new("C")); cam.data.type="ORTHO"; cam.data.ortho_scale=392; cam.data.clip_end=2000
up=math.radians(48); mid=Vector((54,-2,0)); d=Vector((0,-math.cos(up),math.sin(up))); cam.location=mid+d*600; cam.rotation_euler=d.to_track_quat("Z","Y").to_euler(); sc.collection.objects.link(cam); sc.camera=cam
sc.render.resolution_x,sc.render.resolution_y=1860,1050; sc.view_settings.view_transform="Standard"; sc.render.filepath=os.path.join(OUT,"Map%d.png"%BOUGHT)
bpy.context.view_layer.update()
json.dump({k:[round(q,4) for q in (lambda p:(p.x,1-p.y))(world_to_camera_view(sc,cam,Vector((-x,z,y))))] for k,(x,y,z) in at.items()},open(os.path.join(OUT,"map.json"),"w"))
bpy.ops.render.render(write_still=True); print("# nature",n,"objects",len(sc.objects))
