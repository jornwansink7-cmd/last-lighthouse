# Generates the new Story maps: src/world/StoryMaps/<name>.model.json
# Run: python tools/generate_story_maps.py           (Blender's python.exe works too)
#      python tools/generate_story_maps.py Stage1     (only these maps)
# Stages that are not here yet still come from tools/generate_story_maps.ps1 (the old generator).
#
# What StoryMatchService and StoryObjectives read from a map (Roblox: +Z is north, the route
# runs from the harbour in the south to the goal in the north):
#   Map.StartSpawn                   where players start
#   Map.Boat.Hull                    "Wegvaren" once the clue is found
#   Map.Zones.<Zone>.Trigger/Spawns  walking into Trigger sends the group of StoryStages encounters
#   Map.Search.<step id>             what a search step needs (see Config/StorySearch)
#   Map.Lanterns                     LanternGlow parts, coloured by the theme
# The ground is a grid of 2-stud columns in steps of 0.5, merged per row (voxel look).
import json, math, os, random, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "src", "world", "StoryMaps")

PLASTIC=256; SMOOTH=272; NEON=288; WOOD=512; PLANKS=528; SLATE=800; CONCRETE=816; COBBLE=880
ROCK=896; METAL=1088; FABRIC=1312; GRASS=1280; SAND=1296; GROUND=1360; GLASS=1568; MUD=1344
CYLINDER=2; BALL=0
FRONT_FACE=5  # NormalId.Front

def c(r,g,b): return [r/255,g/255,b/255]
SAND_C=c(204,186,138); SAND_WET=c(170,150,108); GRASS_C=c(92,116,70); GRASS_DRY=c(128,132,82)
PATH_C=c(150,126,92); WOOD_C=c(112,80,54); WOOD_DARK=c(72,52,36); STONE=c(112,110,114)
ROOF_C=c(126,64,52); ROOF_B=c(62,86,104); WALL_C=c(196,184,160); WALL_B=c(150,170,176)
SEA_C=c(30,150,150); SEA_DEEP=c(10,80,85); WARM=c(255,200,120); TURQ=c(90,230,220)
RUST=c(140,80,50); NET_C=c(90,110,80); RED=c(170,50,40)

GHOST={"CanCollide":False,"CanQuery":False,"CanTouch":False,"CastShadow":False}
HIDDEN=dict(GHOST,Transparency=1)

# ---------------------------------------------------------------------------------------------
# Building blocks (same JSON as tools/generate_defense_maps.py)

def rot_y(turn):
    a=math.radians(turn); ca,sa=math.cos(a),math.sin(a)
    return [[ca,0,sa],[0,1,0],[-sa,0,ca]]

def part(name,size,pos,color,material=PLASTIC,props=None,children=None,turn=0,tilt=0,roll=0):
    a,b,r=math.radians(turn),math.radians(tilt),math.radians(roll)
    ca,sa,cb,sb,cr,sr=math.cos(a),math.sin(a),math.cos(b),math.sin(b),math.cos(r),math.sin(r)
    Ry=[[ca,0,sa],[0,1,0],[-sa,0,ca]]; Rx=[[1,0,0],[0,cb,-sb],[0,sb,cb]]; Rz=[[cr,-sr,0],[sr,cr,0],[0,0,1]]
    mul=lambda A,B:[[sum(A[i][k]*B[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
    rot=mul(mul(Ry,Rx),Rz)
    p={"Name":name,"ClassName":"Part","Properties":{"Anchored":True,"Size":[round(v,3) for v in size],
        "CFrame":{"CFrame":{"position":[round(v,3) for v in pos],"orientation":[[round(v,5) for v in row] for row in rot]}},
        "Color":color,"Material":{"Enum":material},"TopSurface":{"Enum":0},"BottomSurface":{"Enum":0}}}
    if props: p["Properties"].update(props)
    if children: p["Children"]=children
    return p

def cylinder(name,height,radius,pos,color,material=PLASTIC,props=None):
    return part(name,(height,radius*2,radius*2),pos,color,material,dict({"Shape":{"Enum":CYLINDER}},**(props or {})),roll=90)

def ball(name,d,pos,color,material=PLASTIC,props=None):
    return part(name,(d,d,d),pos,color,material,dict({"Shape":{"Enum":BALL}},**(props or {})))

def light(rng,bright,color): return {"Name":"Light","ClassName":"PointLight","Properties":{"Range":rng,"Brightness":bright,"Color":color,"Shadows":False}}
def model(name,children): return {"Name":name,"ClassName":"Model","Children":children}
def folder(name,children): return {"Name":name,"ClassName":"Folder","Children":children}
def hidden(name,size,pos,turn=0): return part(name,size,pos,c(255,80,80),props=HIDDEN,turn=turn)

def sign_text(text,size=60):
    return {"Name":"Text","ClassName":"SurfaceGui","Properties":{"Face":{"Enum":FRONT_FACE},"SizingMode":{"Enum":1},
        "PixelsPerStud":size,"LightInfluence":0.3},"Children":[{"Name":"Label","ClassName":"TextLabel","Properties":{
        "Text":text,"TextScaled":True,"BackgroundTransparency":1,"TextColor3":c(245,235,210),
        "Size":{"UDim2":[[1,0],[1,0]]}}}]}

class Frame:
    """A local frame: position (x, y, z) and a turn; local +Z faces `turn` (0 = north)."""
    def __init__(self,x,y,z,turn=0): self.x,self.y,self.z,self.turn=x,y,z,turn; self.r=rot_y(turn)
    def at(self,lx,ly,lz):
        r=self.r
        return (self.x+r[0][0]*lx+r[0][2]*lz, self.y+ly, self.z+r[2][0]*lx+r[2][2]*lz)
    def part(self,name,size,local,color,material=PLASTIC,props=None,children=None,tilt=0,roll=0,turn=0):
        return part(name,size,self.at(*local),color,material,props,children,turn=self.turn+turn,tilt=tilt,roll=roll)

# ---------------------------------------------------------------------------------------------
# Containers (search kind "containers"): Body plus a Lid (chests, round the Hinge's X axis) or a
# Door (cupboards, round the Hinge's Y axis). The front faces local +Z; Util.swing opens them.

def chest(name,f,w=3.0,h=1.6,d=2.0,color=WOOD_C):
    return model(name,[
        f.part("Body",(w,h,d),(0,h/2,0),color,WOOD),
        f.part("Lid",(w+0.1,0.5,d+0.1),(0,h+0.25,0),WOOD_DARK,WOOD),
        f.part("Band",(w+0.15,0.2,0.3),(0,h*0.6,d/2+0.02),RUST,METAL,props=GHOST),
        f.part("Hinge",(w,0.2,0.2),(0,h+0.25,-d/2),c(255,80,80),props=HIDDEN),
    ])

def cupboard(name,f,w=3.0,h=5.0,d=1.6,color=WOOD_C):
    return model(name,[
        f.part("Body",(w,h,d),(0,h/2,0),color,WOOD),
        f.part("Door",(w-0.2,h-0.3,0.2),(0,h/2,d/2+0.1),WOOD_DARK,WOOD),
        f.part("Knob",(0.25,0.25,0.25),(-w/2+0.4,h/2,d/2+0.3),RUST,METAL,props=GHOST),
        f.part("Hinge",(0.2,h,0.2),(w/2-0.1,h/2,d/2+0.1),c(255,80,80),props=HIDDEN),
    ])

def drawer(name,f):
    return model(name,[
        f.part("Body",(3,2.6,1.6),(0,1.3,0),c(130,96,66),WOOD),
        f.part("Door",(2.8,2.3,0.2),(0,1.3,0.9),WOOD_DARK,WOOD),
        f.part("Hinge",(0.2,2.3,0.2),(1.4,1.3,0.9),c(255,80,80),props=HIDDEN),
    ])

def crate(name,f,s=2.4):
    return model(name,[
        f.part("Body",(s,s-0.4,s),(0,(s-0.4)/2,0),c(150,118,74),WOOD),
        f.part("Lid",(s+0.1,0.4,s+0.1),(0,s-0.2,0),c(120,92,58),PLANKS),
        f.part("Hinge",(s,0.2,0.2),(0,s-0.2,-s/2),c(255,80,80),props=HIDDEN),
    ])

def barrel(name,f):
    return model(name,[
        cylinder("Body",3,1.1,f.at(0,1.5,0),c(110,76,48),WOOD),
        f.part("Lid",(2.0,0.3,2.0),(0,3.15,0),WOOD_DARK,WOOD),
        f.part("Hinge",(2,0.2,0.2),(0,3.15,-1.0),c(255,80,80),props=HIDDEN),
    ])

def container(kind,name,f):
    return {"chest":chest,"cupboard":cupboard,"drawer":drawer,"crate":crate,"barrel":barrel}[kind](name,f)

# ---------------------------------------------------------------------------------------------
# A house you can walk into: floor, four walls (a door gap in the front, local +Z), windows, a
# pitched roof. `inside` = list of (kind, local x, local z, turn) containers along the walls.

def house(name,f,w,d,wall=WALL_C,roof=ROOF_C,h=9.0,containers=None,prefix="",lamp=True):
    t=1.0; gap=5.0
    parts=[f.part("Floor",(w,0.4,d),(0,0.2,0),WOOD_C,PLANKS)]
    # back and sides
    parts.append(f.part("WallBack",(w,h,t),(0,h/2,-d/2+t/2),wall,SLATE))
    for side in (-1,1):
        x=side*(w/2-t/2)
        parts.append(f.part("WallSide",(t,h,d),(x,h/2,0),wall,SLATE))
        parts.append(f.part("Window",(0.3,2.2,2.6),(x+side*0.4,h*0.55,-d/6),c(250,210,130),NEON,props=GHOST))
    # front with a door gap
    side_len=(w-gap)/2
    for side in (-1,1):
        parts.append(f.part("WallFront",(side_len,h,t),(side*(gap/2+side_len/2),h/2,d/2-t/2),wall,SLATE))
    parts.append(f.part("Lintel",(gap,h-7.5,t),(0,h-(h-7.5)/2,d/2-t/2),wall,SLATE))
    parts.append(f.part("DoorFrame",(gap+0.6,0.5,t+0.3),(0,7.25,d/2-t/2),WOOD_DARK,WOOD))
    # roof: two tilted slabs and gables
    run=w/2+1.2; slope=math.radians(28); slab=run/math.cos(slope)
    for side in (-1,1):
        parts.append(f.part("Roof",(slab,0.8,d+2),(side*run/2,h+math.tan(slope)*run/2,0),roof,SLATE,roll=-side*28))
    for zside in (-1,1):
        steps=4
        for i in range(steps):
            gw=w*(1-(i+0.5)/steps); gh=math.tan(slope)*(w/2)/steps
            parts.append(f.part("Gable",(gw,gh,t),(0,h+gh*(i+0.5),zside*(d/2-t/2)),wall,SLATE))
    if lamp:
        parts.append(f.part("LanternGlow",(0.8,0.8,0.8),(gap/2+1,6.5,d/2+0.6),WARM,NEON,props=GHOST,children=[light(14,0.8,WARM)]))
    boxes=[]
    for i,(kind,lx,lz,turn) in enumerate(containers or []):
        boxes.append(container(kind,f"{prefix}{kind.capitalize()}{i+1}",Frame(*f.at(lx,0.4,lz),f.turn+turn)))
    return model(name,parts),boxes

# ---------------------------------------------------------------------------------------------
# Ground: a height function -> merged columns.

class Rects:
    def __init__(self): self.open={}; self.done=[]
    def add(self,key,x0,x1,z0,z1):
        k=(key,x0,x1); r=self.open.get(k)
        if r and abs(r[4]-z0)<1e-6: r[4]=z1
        else:
            if r: self.done.append(r)
            self.open[k]=[key,x0,x1,z0,z1]
    def all(self): return self.done+list(self.open.values())

def ground(bounds,height,look,cell=2,bottom=-10):
    """`height(x, z)` -> top (None = no ground); `look(top, x, z)` -> (name, rgb, material)."""
    x0,x1,z0,z1=bounds; rects=Rects()
    z=z0
    while z<z1:
        x=x0; run=None
        while x<=x1:
            key=None
            if x<x1:
                xc,zc=x+cell/2,z+cell/2; top=height(xc,zc)
                if top is not None:
                    top=round(top*2)/2; name,rgb,mat=look(top,xc,zc); key=(top,name,tuple(rgb),mat)
            if run and key==run[0]: run[2]=x+cell
            else:
                if run: rects.add(run[0],run[1],run[2],z,z+cell)
                run=[key,x,x+cell] if key else None
            x+=cell
        z+=cell
    parts=[]
    for (top,name,rgb,mat),a,b,za,zb in rects.all():
        parts.append(part(name,(b-a,top-bottom,zb-za),((a+b)/2,(top+bottom)/2,(za+zb)/2),list(rgb),mat))
    return parts

def sea(size=1400):
    return [part("Sea",(size,1,size),(0,-3.5,0),SEA_C,GLASS,{"Transparency":0.25,"CanQuery":False}),
            part("SeaFloor",(size,1,size),(0,-12,0),SEA_DEEP,NEON,{"CanQuery":False})]

def lantern(name,x,y,z,color):
    return model(name,[part("Post",(0.6,6,0.6),(x,y+3,z),WOOD_DARK,WOOD),
                       part("LanternGlow",(1.4,1.4,1.4),(x,y+6.6,z),color,NEON,GHOST,[light(22,1.6,color)])])

def boat(x,y,z,turn=0):
    f=Frame(x,y,z,turn)
    return model("Boat",[f.part("Hull",(6,2.4,14),(0,0,0),WOOD_DARK,PLANKS),
                         f.part("Seat",(6,0.4,1.4),(0,1.3,0),WOOD_C,WOOD),
                         f.part("Mast",(0.6,8,0.6),(0,4.6,4),WOOD_C,WOOD),
                         f.part("Lantern",(1,1,1),(0,9,4),WARM,NEON,props=GHOST,children=[light(20,1.5,WARM)])])

def zone(name,center,size,spawns,turn=0):
    return model(name,[hidden("Trigger",size,center,turn),
                       model("Spawns",[hidden(f"Spawn{i+1}",(2,1,2),p) for i,p in enumerate(spawns)])])

def rock(name,x,y,z,s,rng):
    parts=[]
    for i in range(3):
        w=s*rng.uniform(0.6,1.0); h=s*rng.uniform(0.4,0.8)
        parts.append(part(name,(w,h,s*rng.uniform(0.6,1.0)),(x+rng.uniform(-s/3,s/3),y+h/2-0.3,z+rng.uniform(-s/3,s/3)),STONE,ROCK,turn=rng.uniform(0,90)))
    return parts

def palm(x,y,z,rng):
    parts=[]; lean=rng.uniform(-12,12); h=rng.uniform(11,15)
    for i in range(5):
        parts.append(part("Trunk",(1.1-i*0.08,h/5,1.1-i*0.08),(x+math.sin(math.radians(lean))*i*h/5,y+h/10+i*h/5,z),c(120,92,62),WOOD))
    top=(x+math.sin(math.radians(lean))*h,y+h,z)
    for k in range(6):
        a=k*60+rng.uniform(-10,10)
        parts.append(part("Leaf",(1.6,0.3,6),(top[0]+math.sin(math.radians(a))*2.6,top[1]-0.5,top[2]+math.cos(math.radians(a))*2.6),c(70,120,60),GRASS,GHOST,turn=a,tilt=18))
    return parts

def write(name,children):
    os.makedirs(OUT,exist_ok=True)
    with open(os.path.join(OUT,name+".model.json"),"w",encoding="utf-8",newline="\n") as f:
        json.dump({"ClassName":"Model","Children":children},f,separators=(",",":"))
        f.write("\n")
    print(name,"parts",json.dumps(children,separators=(",",":")).count("\"ClassName\":\"Part\""))

def seg_dist(px,pz,a,b):
    ax,az=a; bx,bz=b; dx,dz=bx-ax,bz-az; l=dx*dx+dz*dz
    t=0 if l==0 else max(0,min(1,((px-ax)*dx+(pz-az)*dz)/l))
    return math.hypot(px-ax-t*dx,pz-az-t*dz)

def path_dist(px,pz,points):
    return min(seg_dist(px,pz,points[i],points[i+1]) for i in range(len(points)-1))

def along(points,spacing):
    """Points every `spacing` studs along a polyline, with the direction there."""
    out=[]; carry=0
    for i in range(len(points)-1):
        (ax,az),(bx,bz)=points[i],points[i+1]; l=math.hypot(bx-ax,bz-az); d=carry
        while d<l:
            t=d/l; out.append((ax+(bx-ax)*t,az+(bz-az)*t,(bx-ax)/l,(bz-az)/l)); d+=spacing
        carry=d-l
    return out

# ---------------------------------------------------------------------------------------------
# Stage 1: Krabbeneiland. From the harbour in the south a sandy path winds through the dunes to a
# fishing village; behind the village the harbour master's house stands on a high dune.
#   step Village       open cupboards and chests in the village (two hold diary pages)
#   step Harbourmaster beat the crabs at his house (Zone4), then search his house (the sea chart)

def stage1():
    rng=random.Random(11)
    PATH=[(0,-160),(0,-140),(-22,-114),(-34,-82),(-14,-50),(18,-28),(16,0),(0,24),(0,58),(14,92),(30,112),(38,128)]
    VILLAGE=(0,60); VILLAGE_R=44; VILLAGE_TOP=2.0
    RISE=(38,140); RISE_R=16; RISE_TOP=5.5

    def edge(x,z):
        a=math.atan2(x,z/1.2)
        return 140+14*math.sin(3*a+0.4)+7*math.sin(7*a+1.3)+4*math.sin(11*a)
    def dune(x,z):
        return (2.0*math.sin(x/19+0.7)*math.cos(z/23)+1.0*math.sin((x+z)/15)+0.8*math.cos((x-2*z)/31)+0.4)
    def height(x,z):
        q=math.hypot(x,z/1.2)/edge(x,z)
        if q>1.14: return None
        if q>1: return 0.6-(q-1)*26          # beach under the sea
        base=0.6+min(1,(1-q)/0.12)*1.4       # beach up to the grass
        dv=math.hypot(x-VILLAGE[0],z-VILLAGE[1]); dr=math.hypot(x-RISE[0],z-RISE[1])
        if dr<RISE_R: return RISE_TOP
        rise=max(0,RISE_TOP*(1-(dr-RISE_R)/26)) if dr<RISE_R+26 else 0
        if dv<VILLAGE_R: return max(VILLAGE_TOP,rise)
        flat=max(base,VILLAGE_TOP*max(0,1-(dv-VILLAGE_R)/14))
        dp=path_dist(x,z,PATH)
        dunes=max(0,dune(x,z))*min(1,max(0,(dp-5)/10))*min(1,(1-q)/0.2)
        return max(flat+dunes,rise,base if dp<5 else 0)
    def look(top,x,z):
        q=math.hypot(x,z/1.2)/edge(x,z)
        if q>0.97 or top<1.2: return ("Sand",SAND_WET if top<0.3 else SAND_C,SAND)
        if path_dist(x,z,PATH)<3.2: return ("Path",PATH_C,GROUND)
        if math.hypot(x-VILLAGE[0],z-VILLAGE[1])<20: return ("Square",c(160,150,130),COBBLE)
        if top>3.2: return ("Dune",SAND_C,SAND)
        return ("Grass",GRASS_DRY if top>2.6 else GRASS_C,GRASS)
    def top_at(x,z): return round((height(x,z) or 0)*2)/2

    island=ground((-184,184,-200,192),height,look,cell=4)
    island+=sea()

    # harbour: a pier from the beach, the boat beside it
    pier=[part("Pier",(8,1,34),(0,0.9,-170),WOOD_C,PLANKS)]
    for z in range(-185,-154,8):
        for x in (-3.6,3.6): pier.append(part("Post",(0.9,6,0.9),(x,-2.2,z),WOOD_DARK,WOOD))
    for i,(x,z) in enumerate([(-26,-152),(30,-146)]):
        pier.append(part("Rowboat",(4,1.4,9),(x,top_at(x,z)+0.4,z),c(80,110,140),PLANKS,turn=rng.uniform(-40,40),roll=12))

    # the village: six houses round a square, crates and barrels outside
    buildings=[]; boxes=[]
    houses=[
        ("House1",(-27,38),90,12,10,[("cupboard",-3.6,-3.2,0),("chest",3.0,-3.0,0),("drawer",-5.0,1.0,90)]),
        ("House2",(-29,72),90,12,10,[("cupboard",2.5,-3.2,0),("chest",-4.6,0.5,90)]),
        ("House3",(27,36),-90,12,10,[("drawer",-3.0,-3.2,0),("cupboard",4.8,0.0,-90)]),
        ("House4",(29,72),-90,12,10,[("chest",-2.6,-3.0,0),("cupboard",3.2,-3.2,0)]),
        ("House5",(-14,96),180,12,10,[("cupboard",-3.2,-3.2,0),("drawer",3.0,-3.2,0)]),
        ("NetShed",(-38,10),45,10,8,[("crate",-2.4,-1.8,0),("barrel",2.6,-2.0,0)]),
    ]
    for i,(name,(x,z),turn,w,d,inside) in enumerate(houses):
        style=i%2
        m,b=house(name,Frame(x,top_at(x,z),z,turn),w,d,WALL_C if style==0 else WALL_B,ROOF_C if style==0 else ROOF_B,containers=inside,prefix=f"{name}")
        buildings.append(m); boxes+=b
    for i,(kind,x,z,turn) in enumerate([("crate",-8,48,20),("barrel",9,46,0),("crate",12,74,-15),("barrel",-10,76,0)]):
        boxes.append(container(kind,f"Square{kind.capitalize()}{i+1}",Frame(x,top_at(x,z),z,turn)))
    # village dressing: a well, drying racks with nets, a dead fire
    deco=[]
    deco+=[cylinder("Well",2.4,2.4,(0,VILLAGE_TOP+1.2,60),STONE,COBBLE),part("WellRoof",(6,0.6,6),(0,VILLAGE_TOP+6,60),ROOF_C,SLATE,turn=45)]
    for x in (-2.2,2.2): deco.append(part("WellPost",(0.5,4.4,0.5),(x,VILLAGE_TOP+3.8,60),WOOD_DARK,WOOD))
    for (x,z,t) in [(-14,28,10),(16,90,-20),(-20,58,80)]:
        f=Frame(x,top_at(x,z),z,t)
        deco+=[f.part("RackPost",(0.4,4,0.4),(-3,2,0),WOOD_DARK,WOOD),f.part("RackPost",(0.4,4,0.4),(3,2,0),WOOD_DARK,WOOD),
               f.part("Rack",(6.4,0.3,0.3),(0,3.9,0),WOOD_DARK,WOOD),f.part("Net",(6,2.6,0.15),(0,2.5,0),NET_C,FABRIC,props={"Transparency":0.3})]
    for (x,z) in [(-30,-130),(34,-100),(-56,-20),(52,-60),(-60,40),(58,20),(-50,110),(66,90),(-30,150),(70,150),(5,-90),(-40,-50)]:
        island+=palm(x,top_at(x,z),z,rng)
    for (x,z,s) in [(-70,-90,7),(62,-120,6),(-80,60,8),(80,40,7),(-60,150,6),(15,170,7),(70,-10,5),(-75,0,6)]:
        island+=rock("Rock",x,top_at(x,z),z,s,rng)

    # the harbour master's house on the high dune
    hm,hb=house("HarbourmasterHouse",Frame(RISE[0],RISE_TOP,RISE[1],180),14,12,c(170,160,150),c(70,70,90),
                containers=[("chest",-4.2,-3.6,0),("cupboard",0.0,-4.0,0),("drawer",4.6,-3.6,0),("chest",-5.2,1.6,90)],prefix="Harbourmaster")
    buildings.append(hm)
    deco+=[part("Flagpole",(0.4,14,0.4),(RISE[0]+9,RISE_TOP+7,RISE[1]+6),WOOD_DARK,WOOD),
           part("Flag",(3.6,2.2,0.15),(RISE[0]+10.9,RISE_TOP+12.6,RISE[1]+6),RED,FABRIC)]

    # lanterns along the path, alternating sides
    lanterns=[]
    for i,(x,z,dx,dz) in enumerate(along(PATH,24)):
        side=-1 if i%2==0 else 1; lx,lz=x-dz*5*side,z+dx*5*side
        lanterns.append(lantern(f"Lantern{i+1}",lx,top_at(lx,lz),lz,WARM if i%2==0 else TURQ))

    def spawns(points): return [(x,top_at(x,z)+1,z) for x,z in points]
    zones=[
        zone("Zone1",(-28,6,-96),(50,14,18),spawns([(-55,-70),(-2,-70),(-60,-100)]),turn=-25),
        zone("Zone2",(10,8,-18),(50,14,18),spawns([(45,-5),(-20,5),(40,-40)])),
        zone("Zone3",(0,8,24),(60,14,16),spawns([(-35,50),(35,55),(0,100)])),
        zone("Zone4",(26,10,104),(50,16,22),spawns([(60,130),(20,150),(55,105)]),turn=-30),
    ]

    village_boxes=[b for b in boxes]
    search=[folder("Village",[folder("Containers",village_boxes)]),
            folder("Harbourmaster",[folder("Containers",hb)])]

    write("Stage1",[
        model("Island",island),
        model("Harbor",pier),
        boat(9,-1.6,-178),
        model("Decor",deco),
        model("Buildings",buildings),
        model("Lanterns",lanterns),
        model("Zones",zones),
        folder("Search",search),
        hidden("StartSpawn",(6,1,6),(0,2,-162),turn=180),  # turn 180: players look north, up the path
    ])

# ---------------------------------------------------------------------------------------------
# SearchTest (Studio only, Studio.storySearchTest): one station per way of searching, with a sign.
# West column from south to north: A B C D E F G1, east column from north to south: G2 G3 H1 H2 I
# J K, and Zone1 (step L) at the end, by the start.

def search_test():
    rng=random.Random(5)
    G=0.5
    POND=(40,140,9); PIT=(40,100)
    def height(x,z):
        if math.hypot(x-POND[0],z-POND[1])<POND[2]: return -2.5
        px,pz=PIT
        if abs(x-px)<7 and abs(z-pz)<7:
            if x<px-3: return max(-7.5,G-(z-(pz-7))*1.2)  # stairs down on the west side
            return -7.5
        return G
    def look(top,x,z):
        if top<0: return ("Floor",c(90,90,96),CONCRETE)
        return ("Ground",SAND_C if (int(x//10)+int(z//10))%2==0 else c(190,172,128),SAND)
    floor=ground((-90,90,-130,200),height,look)
    floor+=sea()
    parts=[]; search=[]

    def sign(text,x,z,turn):
        f=Frame(x,G,z,turn)
        return [f.part("SignPost",(0.4,5,0.4),(0,2.5,0),WOOD_DARK,WOOD),
                f.part("Sign",(7,2.6,0.3),(0,5.4,0),WOOD_C,WOOD,children=[sign_text(text)])]
    def spawns(points): return model("Spawns",[hidden(f"Spawn{i+1}",(2,1,2),(x,G+1,z)) for i,(x,z) in enumerate(points)])

    W,E=-40,40
    # A containers
    z=-70; parts+=sign("A: kasten",W+10,z-10,180)
    search.append(folder("A",[folder("Containers",[container(k,f"{k.capitalize()}{i+1}",Frame(W-6+i*4,G,z,180)) for i,k in enumerate(["cupboard","chest","drawer","crate"])]),spawns([(W-20,z)])]))
    # B dig
    z=-35; parts+=sign("B: detector",W+18,z-10,180)
    search.append(folder("B",[folder("Areas",[hidden("Area",(24,2,18),(W,G+1,z))]),spawns([(W-25,z)])]))
    # C debris in a doorway
    z=0; parts+=sign("C: puin",W+14,z-10,180)
    wall=[part("Wall",(6,8,1),(W-6,G+4,z),WALL_C,SLATE),part("Wall",(6,8,1),(W+6,G+4,z),WALL_C,SLATE),part("Wall",(6,2,1),(W,G+7,z),WALL_C,SLATE)]
    parts+=wall
    search.append(folder("C",[folder("Debris",[part("Plank",(6,1,1.2),(W,G+0.5+i*1.6,z),WOOD_C,PLANKS,turn=rng.uniform(-6,6)) for i in range(3)]),spawns([(W-25,z)])]))
    # D lock on a door
    z=35; parts+=sign("D: slot",W+14,z-10,180)
    parts+=[part("Wall",(6,8,1),(W-6,G+4,z),WALL_C,SLATE),part("Wall",(6,8,1),(W+6,G+4,z),WALL_C,SLATE),part("Wall",(18,2,1),(W,G+7,z),WALL_C,SLATE)]
    f=Frame(W,G,z,180)
    search.append(folder("D",[folder("Locks",[model("Gate",[f.part("Door",(5.8,6,0.4),(0,3,0),WOOD_DARK,PLANKS),
        f.part("Lock",(0.8,1,0.6),(-2,3,0.4),RUST,METAL),f.part("Hinge",(0.2,6,0.2),(2.9,3,0),c(255,80,80),props=HIDDEN)])]),
        spawns([(W-25,z),(W+25,z)])]))
    # E marks in a dark shed
    z=70; parts+=sign("E: zaklamp",W+16,z-12,180)
    shed=Frame(W,G,z,180)
    parts+=[shed.part("Wall",(14,8,1),(0,4,-6),WALL_B,SLATE),shed.part("Wall",(1,8,12),(-7,4,0),WALL_B,SLATE),shed.part("Wall",(1,8,12),(7,4,0),WALL_B,SLATE),
            shed.part("Roof",(16,1,14),(0,8.5,0),ROOF_B,SLATE)]
    marks=[shed.part(f"Mark{i+1}",(1.2,1.2,0.1),l,c(255,255,255),props=GHOST,turn=t) for i,(l,t) in enumerate([((-3,3,-5.4),0),((3,5,-5.4),0),((-6.4,2.5,2),90),((6.4,4,-2),-90)])]
    search.append(folder("E",[folder("Marks",marks),shed.part("Reveal",(1.6,1,1.2),(0,0.5,-3),c(150,118,74),WOOD),spawns([(W-25,z)])]))
    # F two trails
    z=105; parts+=sign("F: sporen",W+18,z-12,180)
    trails=[]
    for t,pts in enumerate([[(W-6,z-6),(W-18,z+4),(W-12,z+18),(W-24,z+28)],[(W+6,z-6),(W+16,z+6),(W+8,z+20),(W+20,z+28)]]):
        ch=[hidden(f"P{i+1}",(1,1,1),(x,G+0.5,zz)) for i,(x,zz) in enumerate(pts[:-1])]
        ex,ez=pts[-1]; ch.append(part("End",(1.6,1.2,1.2),(ex,G+0.6,ez),c(110,90,70),FABRIC))
        trails.append(folder(f"Trail{t+1}",ch))
    search.append(folder("F",[folder("Trails",trails),spawns([(W-30,z)])]))
    # G1 levers
    z=150; parts+=sign("G: hendels",W+16,z-10,180)
    levers=[part(n,(0.4,3,0.4),(W-6+i*6,G+1.5,z),c(180,60,50),METAL) for i,n in enumerate(["Anker","Vis","Ster"])]
    for i in range(3): parts.append(part("LeverBase",(1.2,0.6,1.2),(W-6+i*6,G+0.3,z),STONE,METAL))
    search.append(folder("G1",[folder("Levers",levers),part("Hint",(6,3,0.3),(W,G+4,z+6),c(220,205,170),WOOD,turn=180),spawns([(W-25,z)])]))
    # G2 safe with a code written on one of three notes
    z=180; parts+=sign("G: kluis",E-16,z-10,180)
    sf=Frame(E,G,z,180)
    search.append(folder("G2",[model("Safe",[sf.part("Body",(3,3,2.4),(0,1.5,0),c(70,72,80),METAL),sf.part("Door",(2.6,2.6,0.25),(0,1.5,1.3),c(90,94,104),METAL),
        sf.part("Hinge",(0.2,2.6,0.2),(1.3,1.5,1.3),c(255,80,80),props=HIDDEN)]),
        folder("CodeSpots",[part(f"Note{i+1}",(2.4,1.6,0.2),p,c(230,220,190),SMOOTH,turn=t) for i,(p,t) in enumerate([((E-20,G+3,z+8),180),((E+18,G+3,z-6),180),((E-6,G+3,z-28),0)])]),
        spawns([(E+25,z)])]))
    parts+=[part("NoteBoard",(3,4,0.3),(E-20,G+2,z+8.3),WOOD_C,WOOD),part("NoteBoard",(3,4,0.3),(E+18,G+2,z-5.7),WOOD_C,WOOD),part("NoteBoard",(3,4,0.3),(E-6,G+2,z-28.3),WOOD_C,WOOD)]
    # G3 switches
    z=150-25; parts+=sign("G: schakelaars",E+16,z+10,0)
    search.append(folder("G3",[folder("Switches",[part(f"Switch{i+1}",(1,1.4,0.4),(E-8+i*8,G+3,z),c(200,60,50),NEON) for i in range(3)]),spawns([(E+25,z)])]))
    for i in range(3): parts.append(part("SwitchPost",(0.6,3,0.6),(E-8+i*8,G+1.5,z-0.5),STONE,METAL))
    # H1 fishing at the pond
    parts+=sign("H: hengelen",POND[0]+12,POND[1]+8,0)
    parts.append(part("PondWater",(POND[2]*2,2.8,POND[2]*2),(POND[0],-1.2,POND[1]),SEA_C,GLASS,dict(GHOST,Transparency=0.3)))
    search.append(folder("H1",[folder("Spots",[part(f"Spot{i+1}",(0.6,0.6,0.6),(POND[0]+dx,0.2,POND[1]+dz),RED,PLASTIC,props=GHOST) for i,(dx,dz) in enumerate([(-6,0),(6,0)])]),spawns([(E+25,POND[1])])]))
    # H2 diving in the pit (stairs on the south side)
    px,pz=PIT; parts+=sign("H: duiken",px+12,pz-10,180)
    parts.append(part("PitWater",(14,8,14),(px,-3.5,pz),SEA_C,GLASS,dict(GHOST,Transparency=0.35)))
    search.append(folder("H2",[folder("Deep",[hidden("Deep",(14,8,14),(px,-4,pz))]),
        folder("Items",[part(f"Item{i+1}",(1.2,1,1.2),(px+dx,-7,pz+dz),c(200,170,60),METAL) for i,(dx,dz) in enumerate([(-4,4),(4,5),(0,1)])]),spawns([(E+25,pz)])]))
    # I radio
    z=70; parts+=sign("I: radio",E+14,z-8,180)
    parts.append(part("Table",(4,0.4,2.4),(E,G+2.6,z),WOOD_C,WOOD))
    for dx in (-1.7,1.7):
        for dz in (-1,1): parts.append(part("Leg",(0.3,2.6,0.3),(E+dx,G+1.3,z+dz),WOOD_DARK,WOOD))
    search.append(folder("I",[model("Radio",[part("Body",(2,1.2,1),(E,G+3.4,z),c(60,70,60),METAL),part("Antenna",(0.1,2,0.1),(E+0.7,G+5,z),c(40,40,40),METAL,props=GHOST)]),spawns([(E+25,z)])]))
    # J carry three parts to the crate
    z=35; parts+=sign("J: dragen",E+16,z-8,180)
    parts.append(part("Cart",(5,2,4),(E,G+1,z),WOOD_C,PLANKS))
    search.append(folder("J",[folder("Items",[part(n,(1.4,1.2,1.4),p,c(170,120,70),WOOD) for n,p in [("Kist met lampen",(E-24,G+0.6,z+14)),("Accu",(E+22,G+0.6,z-12)),("Spoel",(E-14,G+0.6,z-20))]]),
        hidden("Goal",(9,8,8),(E,G+4,z)),spawns([(E+28,z+20)])]))
    # K defend at the flare
    z=0; parts+=sign("K: standhouden",E+16,z-10,180)
    parts+=[part("FlarePost",(0.6,6,0.6),(E,G+3,z),WOOD_DARK,WOOD),part("Flare",(0.9,0.9,0.9),(E,G+6.4,z),RED,NEON,GHOST,[light(18,2,RED)])]
    search.append(folder("K",[hidden("Zone",(18,10,18),(E,G+5,z)),spawns([(E+30,z+10),(E-30,z-10),(E+20,z-30)])]))
    # L / Zone1: the last group, by the start
    zones=[zone("Zone1",(E,G+6,-40),(30,12,14),[(E+30,G+1,-60),(E-25,G+1,-70),(E,G+1,-80)])]
    parts+=sign("L: versla de groep",E+10,-30,180)

    lanterns=[lantern(f"Lantern{i+1}",x,G,z,WARM if i%2==0 else TURQ) for i,(x,z) in enumerate([(0,-90),(0,-40),(0,10),(0,60),(0,110),(0,160)])]
    write("SearchTest",[
        model("Ground",floor),
        model("Stations",parts),
        model("Lanterns",lanterns),
        model("Zones",zones),
        folder("Search",search),
        boat(0,-1.6,-118),
        part("Jetty",(8,1,16),(0,0.9,-112),WOOD_C,PLANKS),
        hidden("StartSpawn",(6,1,6),(0,2,-100),turn=180),
    ])

MAPS={"Stage1":stage1,"SearchTest":search_test}

if __name__=="__main__":
    wanted=sys.argv[1:] or list(MAPS)
    for name in wanted: MAPS[name]()
