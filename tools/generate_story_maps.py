# Generates the new Story maps: src/world/StoryMaps/<name>.model.json
# Run: python tools/generate_story_maps.py           (Blender's python.exe works too)
#      python tools/generate_story_maps.py Stage1     (only these maps)
# Stages 6-10 are in tools/story_stages_b.py, stages 11-15 in tools/story_stages_c.py.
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
sys.path.insert(0, os.path.join(ROOT, "assets", "blender"))
sys.dont_write_bytecode = True
from story_buildings_plan import PLANS, FLOOR, WALL, LAMP, door_lamp, footprint  # floor plans, shared with the voxel models

PLASTIC=256; SMOOTH=272; NEON=288; WOOD=512; PLANKS=528; SLATE=800; CONCRETE=816; COBBLE=880
ROCK=896; METAL=1088; MUD_M=1344; FABRIC=1312; GRASS=1280; SAND=1296; ICE=1536; SNOW=1328; BRICK=848; GROUND=1360; GLASS=1568; MUD=1344; GLACIER=1552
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

def looks(model_id):
    """Child of a part: it is drawn as this model of blocks (Config/BlockModels), wherever it goes."""
    return {"Name":"Blocks","ClassName":"StringValue","Properties":{"Value":model_id}}

def dress(model_id,x,y,z,turn=0,scale=None):
    """Inside a block model: lay this voxel model (set StoryMapD, assets/blender/story_map_shapes_d.py)
    with its feet here and its front to `turn`. story/client/StoryMapModelsController hides the blocks
    next to it, except the glowing cubes, once the model has loaded. `scale` (x, y, z) stretches it."""
    r=rot_y(turn+180)
    kids=[{"Name":"Scale","ClassName":"Vector3Value","Properties":{"Value":[round(v,3) for v in scale]}}] if scale else []
    return {"Name":model_id,"ClassName":"CFrameValue","Properties":{"Value":{"CFrame":{
        "position":[round(v,3) for v in (x,y,z)],"orientation":[[round(v,5) for v in row] for row in r]}}},"Children":kids}

def dressed(model_id,f): return dress(model_id,f.x,f.y,f.z,f.turn)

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
    m={"chest":chest,"cupboard":cupboard,"drawer":drawer,"crate":crate,"barrel":barrel}[kind](name,f)
    look=kind.capitalize()
    if kind=="cupboard" and int(abs(f.x)+abs(f.z))%2: look="CupboardBlue"
    m["Children"].append(dressed(look,f)); return m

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

def building(name,plan_id,f,wall=WALL_C,roof=ROOF_C,containers=None,prefix="",glow=1):
    """A furnished building from a floor plan of assets/blender/story_buildings_plan.py; the voxel model
    of that name lies over these blocks. containers: (kind, local x, local z, turn).
    glow: how bright its lamps are (1 = normal)."""
    p=PLANS[plan_id]; w,d,h=p.w,p.d,p.h; parts=[]
    def box(n,b,col,mat):
        x0,x1,y0,y1,z0,z1=b
        parts.append(f.part(n,(x1-x0,y1-y0,z1-z0),((x0+x1)/2,(y0+y1)/2,(z0+z1)/2),col,mat))
    box("Floor",(-w/2,w/2,0,FLOOR,-d/2,d/2),WOOD_C,PLANKS)
    for b in p.outer(): box("Wall",b,wall,SLATE)
    for b in p.inside(): box("InnerWall",b,wall,SMOOTH)
    for kind,x,z,turn in p.furniture: box(kind.capitalize(),footprint(kind,x,z,turn),WOOD_DARK,WOOD)
    a,b=p.ceiling; whole=b==w/2                 # else the right end of the roof came down
    if p.upper: box("Upper",(a,b,h,h+p.upper,-d/2,d/2),wall,SLATE)     # a closed floor on top
    else: box("Ceiling",(a,b,h,h+.5,-d/2,d/2),WOOD_DARK,WOOD)
    base=h+p.upper; x0,x1=a-1,b+1 if whole else b
    run=d/2+1; angle=math.degrees(math.atan2(p.rise,run)); slab=math.hypot(run,p.rise)
    for s in (-1,1):
        parts.append(f.part("Roof",(x1-x0,0.8,slab),((x0+x1)/2,base+p.rise/2-.4,s*run/2),roof,SLATE,tilt=s*angle))
        if s<0 or whole:
            for i in range(4):
                gd=d*(1-(i+.5)/4)
                parts.append(f.part("Gable",(.5,p.rise*.8/4,gd),(s*(w/2-.25),base+p.rise*.8/4*(i+.5),0),wall,SLATE))
    dx,dy,dz=door_lamp(p)
    parts.append(f.part("LanternGlow",(0.8,0.8,0.8),(dx,dy,d/2+dz),WARM,NEON,props=GHOST,children=[light(10,0.3*glow,WARM)]))
    # named Lantern: the theme does not colour it, inside it is always warm
    parts.append(f.part("Lantern",(0.7,0.7,0.7),(LAMP[0],h+LAMP[1],LAMP[2]),WARM,NEON,props=GHOST,children=[light(15,0.8*glow,WARM)]))
    parts.append(dressed(plan_id,f))
    boxes=[container(kind,f"{prefix}{kind.capitalize()}{i+1}",Frame(*f.at(lx,FLOOR,lz),f.turn+turn)) for i,(kind,lx,lz,turn) in enumerate(containers or [])]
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
    """`height(x, z)` -> top (None = no ground); `look(top, x, z)` -> (name, rgb, material).
    `bottom`: a number, or a function (x, z) for a layer that hangs over rooms (mines, sewers)."""
    low=bottom if callable(bottom) else (lambda x,z: bottom)
    x0,x1,z0,z1=bounds; rects=Rects()
    z=z0
    while z<z1:
        x=x0; run=None
        while x<=x1:
            key=None
            if x<x1:
                xc,zc=x+cell/2,z+cell/2; top=height(xc,zc)
                if top is not None:
                    top=round(top*2)/2; name,rgb,mat=look(top,xc,zc)
                    assert top>low(xc,zc), f"ground at ({xc}, {zc}): top {top} lies under its bottom {low(xc,zc)}"   # give a lower `bottom`
                    key=(top,name,tuple(rgb),mat,low(xc,zc))
            if run and key==run[0]: run[2]=x+cell
            else:
                if run: rects.add(run[0],run[1],run[2],z,z+cell)
                run=[key,x,x+cell] if key else None
            x+=cell
        z+=cell
    parts=[]
    for (top,name,rgb,mat,under),a,b,za,zb in rects.all():
        parts.append(part(name,(b-a,top-under,zb-za),((a+b)/2,(top+under)/2,(za+zb)/2),list(rgb),mat))
    return parts

def sea(size=1400,solid=True,hole=None,floor=-12):
    """solid=False: you walk under the surface (diving) instead of on it.
    hole = (x0, x1, z0, z1): no sea there (rooms under the ground)."""
    if hole:
        x0,x1,z0,z1=hole; s=size/2; out=[]
        for a,b,q,w in ((-s,x0,-s,s),(x1,s,-s,s),(x0,x1,-s,z0),(x0,x1,z1,s)):
            out.append(part("Sea",(b-a,1,w-q),((a+b)/2,-3.5,(q+w)/2),SEA_C,GLASS,{"Transparency":0.25,"CanQuery":False,"CanCollide":solid}))
            out.append(part("SeaFloor",(b-a,1,w-q),((a+b)/2,-12,(q+w)/2),SEA_DEEP,NEON,{"CanQuery":False}))
        return out
    return [part("Sea",(size,1,size),(0,-3.5,0),SEA_C,GLASS,{"Transparency":0.25,"CanQuery":False,"CanCollide":solid}),
            part("SeaFloor",(size,1,size),(0,floor,0),SEA_DEEP,NEON,{"CanQuery":False})]

def lantern(name,x,y,z,color,bright=1.6):
    return model(name,[part("Post",(0.6,6,0.6),(x,y+3,z),WOOD_DARK,WOOD),
                       part("LanternGlow",(1.4,1.4,1.4),(x,y+6.6,z),color,NEON,GHOST,[light(22,bright,color)]),
                       dress("StoryLantern",x,y,z)])

def pier(length,y,z,x=0.0):
    """A pier along Z, 8 studs wide, its deck round height y; voxel pieces of 4 studs, piles every 8."""
    deck=part("Pier",(8,1,length),(x,y,z),WOOD_C,PLANKS); south=z-length/2; out=[deck]
    n=0; d=0.0
    while d<length-1e-6:
        at=min(d+2,length-2); piles=n%2==0                      # the last piece overlaps a little when it does not fit
        zz=south+at
        if piles:
            for s in (-1,1): out.append(part("Post",(0.9,6,0.9),(x+s*3.5,y-3,zz),WOOD_DARK,WOOD))
        # the overlap would flicker: every other piece lies a hair lower
        out.append(dress("PierPiles" if piles else "PierDeck",x,y-0.5-(5 if piles else 0)-0.02*(n%2),zz,0))
        d+=4; n+=1
    return model("PierModel",out)

def boat(x,y,z,turn=0):
    f=Frame(x,y,z,turn)
    return model("Boat",[f.part("Hull",(6,2.4,14),(0,0,0),WOOD_DARK,PLANKS),
                         f.part("Seat",(6,0.4,1.4),(0,1.3,0),WOOD_C,WOOD),
                         f.part("Mast",(0.6,8,0.6),(0,4.6,4),WOOD_C,WOOD),
                         f.part("Lantern",(1,1,1),(0,9,4),WARM,NEON,props=GHOST,children=[light(20,1.5,WARM)]),
                         dress("StoryBoat",x,y-1.2,z,turn)])

def zone(name,center,size,spawns,turn=0):
    return model(name,[hidden("Trigger",size,center,turn),
                       model("Spawns",[hidden(f"Spawn{i+1}",(2,1,2),p) for i,p in enumerate(spawns)])])

def shade(rgb,k): return [min(1,max(0,v*k)) for v in rgb]

def rock(name,x,y,z,s,rng,color=None):
    """A boulder of straight blocks: three layers that get smaller, with lumps on the sides."""
    r=[rng.random() for _ in range(18)]   # (always 18: what comes after it on the map keeps its place)
    snap=lambda v: max(1,round(v*2)/2); color=color or STONE; out=[]; bottom=y-0.5
    w,d=snap(s*(0.85+0.3*r[0])),snap(s*(0.75+0.3*r[1])); h=snap(s*0.38)
    def block(k,bw,bh,bd,bx,by,bz): out.append(part(name,(bw,bh,bd),(x+bx,bottom+by+bh/2,z+bz),shade(color,k),ROCK))
    block(0.92,w,h,d,0,0,0)
    block(1.0,snap(w*0.75),snap(h*0.8),snap(d*0.8),(r[2]-0.5)*w*0.2,h,(r[3]-0.5)*d*0.2)
    block(1.1,snap(w*0.4),snap(h*0.5),snap(d*0.45),(r[4]-0.5)*w*0.3,h+snap(h*0.8),(r[5]-0.5)*d*0.3)
    for k in range(2):
        side=-1 if r[6+k]<0.5 else 1
        if k: block(0.84,snap(w*0.4),snap(h*0.7),snap(d*0.35),(r[8]-0.5)*w*0.5,0,side*d*0.55)
        else: block(1.04,snap(w*0.35),snap(h*0.55),snap(d*0.45),side*w*0.55,0,(r[9]-0.5)*d*0.5)
    style="BoulderA" if int(abs(x)+abs(z))%2 else "BoulderB"
    return [model(name,out+[dress(style,x,bottom,z,(x*31+z*17)%360,(w/5.6,h*2.1/3.2,d/5))])]

def crags(bounds,height,look,skip=None,seed=1,cell=2,least=3,every=6.0,deepest=1.5,far=None):
    """Blocks that stick out of the steep sides of `ground`, so a cliff is not a flat wall. Looks only:
    you cannot stand on them. `skip(x, z)`: no blocks there (a stair); `every`: studs of wall per block;
    `far(x, z)` True: the outside of an island, seen from far away: fewer and bigger blocks."""
    rng=random.Random(seed); x0,x1,z0,z1=bounds; out=[]
    def top(x,z):
        h=height(x,z); return None if h is None else round(h*2)/2
    z=z0+cell/2
    while z<z1:
        x=x0+cell/2
        while x<x1:
            here=top(x,z)
            if here is not None and not (skip and skip(x,z)):
                for dx,dz in ((1,0),(-1,0),(0,1),(0,-1)):
                    nx,nz=x+dx*cell,z+dz*cell; low=top(nx,nz); out_there=low is None or (far and far(nx,nz))
                    low=-3 if low is None else low; drop=here-low
                    if drop<least or (skip and skip(nx,nz)): continue
                    size=2.0 if out_there else 1.0
                    for _ in range(int(drop*cell/(every*size*size)+rng.random())):
                        w=rng.choice((2,2,3,4))*size; h=min(rng.choice((1.5,2,2.5,3.5))*size,drop-0.5); d=rng.choice((0.5,1,deepest))*size
                        y=low+h/2+round(rng.uniform(0,drop-h-0.5)*2)/2; slide=rng.choice((-0.5,0,0.5))
                        name,rgb,mat=look(here,x,z)
                        pos=(x+dx*(cell/2+d/2-0.2)+abs(dz)*slide,y,z+dz*(cell/2+d/2-0.2)+abs(dx)*slide)
                        out.append(part("Crag",(d+0.4,h,w) if dx else (w,h,d+0.4),pos,shade(rgb,rng.choice((0.84,0.92,1.06,1.14))),mat,dict(GHOST)))
            x+=cell
        z+=cell
    return out

def campfire(x,y,z,r):
    """A ring of stones with crossed logs; the glow comes from the map."""
    out=[]
    for i in range(9):
        a=math.radians(i*40+7); s=(1.1,0.8,1.3)[i%3]
        out.append(part("FireStone",(s,0.6+0.2*(i%2),s*0.8),(x+math.sin(a)*r,y+0.35,z+math.cos(a)*r),shade(STONE,(0.8,1,1.15)[i%3]),ROCK,turn=i*40+7))
    for t in (20,80,140): out.append(part("Log",(0.5,0.5,r*1.5),(x,y+0.35+t/400,z),WOOD_C if t==80 else WOOD_DARK,WOOD,GHOST,turn=t))
    return [model("Campfire",out+[dress("Campfire",x,y,z,0,(r/2,)*3)])]

def bedroll(x,y,z,turn,color):
    f=Frame(x,y,z,turn)
    return [model("Bedroll",[f.part("Bedroll",(2.4,0.4,5),(0,0.2,0),shade(color,0.8),FABRIC),f.part("Blanket",(2.6,0.3,3.2),(0,0.5,0.8),color,FABRIC,GHOST),
            f.part("Fold",(2.6,0.2,0.6),(0,0.7,-0.6),shade(color,1.3),FABRIC,GHOST),f.part("Pillow",(1.8,0.4,0.9),(0,0.6,-1.8),c(214,204,182),FABRIC,GHOST),
            dressed("BedrollRed" if color[0]>color[1] else "BedrollGreen",f)])]

def boards(f,width,length,top,color,rng,every=2.4):
    """Loose boards on a wooden floor (local Z = the way you walk): some stick out, no two alike."""
    out=[]; z=-length/2+every/2
    while z<length/2:
        w=width+rng.choice((-0.6,0,0.4,0.8)); h=rng.choice((0.12,0.16,0.2))
        out.append(f.part("Board",(w,h,rng.choice((0.8,1,1.3))),(rng.choice((-0.2,0,0.2)),top+h/2-0.04,z+rng.uniform(-0.4,0.4)),shade(color,rng.choice((0.78,0.88,1.1,1.2))),WOOD,GHOST))
        z+=every
    return out

def walkway(f,width,length,top):
    """The voxel planks over a walk along the local Z of f: pieces of about 4 studs, piles under every other."""
    n=max(1,round(length/4)); step=length/n; out=[]
    for i in range(n):
        piles=i%2==0; x,_,z=f.at(0,0,-length/2+(i+0.5)*step)
        out.append(dress("WalkPiles" if piles else "WalkPlain",x,top-0.65-(4 if piles else 0),z,f.turn,(width/5,1,step/4)))
    return out

def deck(x,z,top,size,turn=0):
    return dress("WalkDeck",x,top-0.72,z,turn,(size/9,1,size/9))

def housings(children):
    """A lamp of voxels round every loose light inside a building (Parts "InsideLight")."""
    out=[]
    for ch in children:
        kids=ch.get("Children",[])
        for p in kids:
            if p["Name"]=="InsideLight":
                x,y,z=p["Properties"]["CFrame"]["CFrame"]["position"]
                out.append(model("CeilingLamp",[dress("CeilingLamp",x,y-0.8,z)]))
        if ch["ClassName"]!="Part": out+=housings(kids)
    return out

def table(f,w,d,top,color=None):
    """A wooden table: a top with a rim, four legs, a map and a mug."""
    col=color or WOOD_C; out=[f.part("Table",(w,0.4,d),(0,top-0.2,0),col,WOOD),f.part("TableRim",(w-0.6,0.4,d-0.6),(0,top-0.5,0),shade(col,0.8),WOOD,GHOST)]
    out+=[f.part("TableLeg",(0.4,top-0.4,0.4),(a*(w/2-0.4),(top-0.4)/2,b*(d/2-0.4)),shade(col,0.7),WOOD) for a in (-1,1) for b in (-1,1)]
    return [model("Table",out+[dress("MapTable",f.x,f.y,f.z,f.turn,(w/5,top/2.8,d/2.4)),f.part("Chart",(w*0.4,0.08,d*0.6),(-w*0.15,top+0.04,0),c(206,190,146),SMOOTH,GHOST),f.part("ChartSea",(w*0.2,0.08,d*0.3),(-w*0.15,top+0.08,0.1),c(96,140,140),SMOOTH,GHOST),
                f.part("Mug",(0.4,0.5,0.4),(w*0.3,top+0.25,0),c(150,70,60),SMOOTH,GHOST)])]

PALMS=[("PalmTall",13,3.5),("PalmBent",11,5.5)]  # height and bend, as in story_map_shapes_d.py

def palm(x,y,z,rng):
    rng.uniform(-12,12); rng.uniform(11,15)                     # (keeps what comes after it on the map in place)
    for k in range(6): rng.uniform(-10,10)
    name,h,lean=PALMS[int(abs(x)*3+abs(z))%2]; f=Frame(x,y-0.3,z,(x*37+z*53)%360); parts=[]
    for i in range(5):
        parts.append(f.part("Trunk",(1.2,h/5,1.2),(0,(i+0.5)*h/5,-lean*((i+0.5)/5)**1.7),c(120,92,62),WOOD))
    for k in range(6):
        a=math.radians(k*60)
        parts.append(f.part("Leaf",(1.6,0.3,6),(math.sin(a)*2.6,h-0.3,-lean+math.cos(a)*2.6),c(70,120,60),GRASS,GHOST,turn=k*60,tilt=18))
    return [model("Palm",parts+[dressed(name,f)])]

def nav(nodes,links,floor,fly=None,narrow=(),reach=None):
    """Map.Nav for match/server/WalkGraph: nodes {name: (x, z)} or (x, z, floor), links "a-b-c, d-e".
    `narrow`: nodes on stairs and walkways that are too small for giants and bosses."""
    joined={n:[] for n in nodes}
    for chain in links.split(","):
        names=chain.strip().split("-")
        for a,b in zip(names,names[1:]): joined[a].append(b)
    parts=[]
    for n,p in nodes.items():
        y=p[2] if len(p)>2 else floor(p[0],p[1])
        h=hidden(n,(1,1,1),(p[0],y+3.5,p[1])); h["Children"]=[{"Name":"Links","ClassName":"StringValue","Properties":{"Value":",".join(joined[n])}}]
        if n in narrow: h["Children"].append({"Name":"Narrow","ClassName":"BoolValue","Properties":{"Value":True}})
        parts.append(h)
    if reach: parts.append({"Name":"Reach","ClassName":"NumberValue","Properties":{"Value":reach}})
    if fly: parts.append({"Name":"FlyHeight","ClassName":"NumberValue","Properties":{"Value":fly}})
    return folder("Nav",parts)

def write(name,children):
    lamps=housings(children)
    if lamps: children=children+[model("Lamps",lamps)]
    os.makedirs(OUT,exist_ok=True)
    # first beside the maps folder, then swapped in: `rojo serve` must never read a half-written map
    target=os.path.join(OUT,name+".model.json"); temp=os.path.join(os.path.dirname(OUT),name+".tmp")
    with open(temp,"w",encoding="utf-8",newline="\n") as f:
        json.dump({"ClassName":"Model","Children":children},f,separators=(",",":"))
        f.write("\n")
    os.replace(temp,target)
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
    VILLAGE=(0,60); VILLAGE_R=51; VILLAGE_TOP=2.0; SHED=(-38,10)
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
        if math.hypot(x-SHED[0],z-SHED[1])<12: return VILLAGE_TOP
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
    harbour=[pier(34,0.9,-170)]
    for i,(x,z) in enumerate([(-26,-152),(30,-146)]):
        t=rng.uniform(-40,40); y=top_at(x,z)
        harbour.append(model("Rowboat",[part("Rowboat",(4,1.4,9),(x,y+0.4,z),c(80,110,140),PLANKS,turn=t,roll=12),dress("BeachRowboat",x,y-.2,z,t)]))

    # the village: six houses round a square, crates and barrels outside
    buildings=[]; boxes=[]
    houses=[
        ("House1","FisherHouse",(-27,38),90,[("cupboard",-0.9,-4.6,0),("chest",-4.8,-4.2,0),("drawer",-6.1,0.2,90)]),
        ("House2","FisherHouseBlue",(-29,72),90,[("cupboard",-0.5,-4.6,0),("chest",4.5,-4.3,0)]),
        ("House3","FisherHouse",(27,36),-90,[("drawer",-6.1,0.2,90),("cupboard",-0.9,-4.6,0)]),
        ("House4","FisherHouseRuin",(29,72),-90,[("chest",-2.8,-4.3,0),("cupboard",2.5,-4.6,0)]),
        ("House5","FisherHouseBlue",(-14,96),180,[("cupboard",-0.5,-4.6,0),("drawer",4.5,-4.5,0)]),
        ("NetShed","NetShed",SHED,45,[("crate",4,-3.6,0),("barrel",1,-3.8,0)]),
    ]
    for i,(name,plan_id,(x,z),turn,inside) in enumerate(houses):
        style=i%2
        m,b=building(name,plan_id,Frame(x,top_at(x,z),z,turn),WALL_C if style==0 else WALL_B,ROOF_C if style==0 else ROOF_B,containers=inside,prefix=name)
        buildings.append(m); boxes+=b
    for i,(kind,x,z,turn) in enumerate([("crate",-8,48,20),("barrel",9,46,0),("crate",12,74,-15),("barrel",-10,76,0)]):
        boxes.append(container(kind,f"Square{kind.capitalize()}{i+1}",Frame(x,top_at(x,z),z,turn)))
    # village dressing: a well, drying racks with nets, a dead fire
    deco=[]
    deco.append(model("Well",[cylinder("Well",2.4,2.4,(0,VILLAGE_TOP+1.2,60),STONE,COBBLE),part("WellRoof",(6,0.6,6),(0,VILLAGE_TOP+6,60),ROOF_C,SLATE,turn=45)]
        +[part("WellPost",(0.5,4.4,0.5),(x,VILLAGE_TOP+3.8,60),WOOD_DARK,WOOD) for x in (-2.2,2.2)]+[dress("VillageWell",0,VILLAGE_TOP,60)]))
    for (x,z,t) in [(-14,28,10),(16,90,-20),(-20,55,80)]:
        f=Frame(x,top_at(x,z),z,t)
        deco.append(model("DryingRack",[f.part("RackPost",(0.4,4,0.4),(-3,2,0),WOOD_DARK,WOOD),f.part("RackPost",(0.4,4,0.4),(3,2,0),WOOD_DARK,WOOD),
               f.part("Rack",(6.4,0.3,0.3),(0,3.9,0),WOOD_DARK,WOOD),f.part("Net",(6,2.6,0.15),(0,2.5,0),NET_C,FABRIC,props={"Transparency":0.3}),dressed("DryingRack",f)]))
    for (x,z) in [(-30,-130),(34,-100),(-56,-20),(52,-60),(-60,40),(58,20),(-50,110),(66,90),(-30,150),(70,150),(5,-90),(-40,-50)]:
        island+=palm(x,top_at(x,z),z,rng)
    for (x,z,s) in [(-70,-90,7),(62,-120,6),(-80,60,8),(80,40,7),(-60,150,6),(15,170,7),(70,-10,5),(-75,0,6)]:
        island+=rock("Rock",x,top_at(x,z),z,s,rng)

    # the harbour master's house on the high dune
    hm,hb=building("HarbourmasterHouse","HarbourMaster",Frame(RISE[0],RISE_TOP,RISE[1],180),c(170,160,150),c(70,70,90),
                   containers=[("chest",-4.5,-5.8,0),("cupboard",0.5,-6.0,0),("drawer",7.9,4.4,-90),("chest",-7.8,2.6,90)],prefix="Harbourmaster")
    buildings.append(hm)
    x,z=RISE[0]+13,RISE[1]+6
    deco.append(model("Flag",[part("Flagpole",(0.4,14,0.4),(x,RISE_TOP+7,z),WOOD_DARK,WOOD),
           part("Flag",(3.6,2.2,0.15),(x+1.9,RISE_TOP+12.6,z),RED,FABRIC),dress("HavenFlag",x,RISE_TOP,z)]))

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
        model("Harbor",harbour),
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
        pier(16,0.9,-112),
        hidden("StartSpawn",(6,1,6),(0,2,-100),turn=180),
    ])

# ---------------------------------------------------------------------------------------------
# Props: voxel models (Config/StoryMapModels) laid over blocks by story/client/StoryMapModelsController.
# A marker part named after the model stands at the model's feet; `face` is the compass direction the
# model's front looks at (0 = north). The blocks inside are the placeholder and stay for collisions.

WALL_PROPS={"Transparency":1,"CanQuery":False,"CanTouch":False,"CastShadow":False}

def prop(model_id,x,y,z,face,blocks):
    """blocks: function(Frame) -> parts, built in the model's own frame (local +Z = the front)."""
    f=Frame(x,y,z,face)
    return part(model_id,(1,1,1),(x,y,z),c(255,80,80),props=HIDDEN,turn=face+180,children=blocks(f))

def wall(name,size,pos,turn=0):
    """An invisible wall: you cannot walk through it, bullets pass."""
    return part(name,size,pos,c(255,80,80),props=WALL_PROPS,turn=turn)

def nest_blocks(f):
    return [f.part("Nest",(4.4,1.4,4.4),(0,0.7,0),c(120,96,60),GRASS),
            ball("Egg",1.0,f.at(-0.6,1.6,0.3),c(230,226,210),SMOOTH),ball("Egg",1.0,f.at(0.6,1.6,-0.2),c(220,216,200),SMOOTH)]

def shed_blocks(w,d,h,wall_c,roof_c):
    """A shed you can walk into, its door gap in the front (local +Z)."""
    def blocks(f):
        m,_=house("Shed",f,w,d,wall_c,roof_c,h=h,lamp=False)
        return m["Children"]
    return blocks

# ---------------------------------------------------------------------------------------------
# Stage 2: Meeuwenrots. From a small beach a zigzag path climbs four ledges up the cliff; ramps at
# the ends lead to the next ledge. On top stands the radio hut. Gulls attack from the air.
#   step Parts  carry three radio parts (each lies at one of several spots) into the hut
#   step Radio  tune the radio in the hut (the clue)

def stage2():
    rng=random.Random(22)
    LEVELS=[1.5,13.5,25.5,37.5,49.5]   # 12 studs a ledge: players jump 7.2, so only the ramps lead up
    WALLS=[-102,-67,-32,3]
    RAMPS=[(x,z,z+25,LEVELS[i],LEVELS[i+1]) for i,(x,z) in enumerate([(-60,-115),(60,-80),(-60,-45),(60,-10)])]
    PATH=[(0,-138),(-30,-118),(-60,-112),(-60,-92),(60,-86),(60,-78),(60,-57),(-60,-50),(-60,-43),(-60,-22),(60,-15),(60,-8),(60,13),(30,40),(0,74)]
    HUT=(0,88)
    ROCK_C=c(118,108,98); ROCK_D=c(96,88,82); MOSS=c(96,112,72)

    def xmax(z):
        edge=76+4*math.sin(z/13+0.5)+2.5*math.sin(z/5.1)
        return edge-max(0,-118-z)*1.1 if z<-118 else edge   # the beach narrows into the sea
    def level(x,z):
        n=0
        for i,w in enumerate(WALLS):
            if z>w+2.5*math.sin(x/9+i)+1.5*math.sin(x/4.3+2*i): n=i+1
        return n
    def ramp(x,z):
        for rx,z0,z1,h0,h1 in RAMPS:
            if abs(x-rx)<4.5 and z0<=z<=z1: return h0+(h1-h0)*(z-z0)/(z1-z0)
        return None
    def height(x,z):
        if z<-168 or z>134 or abs(x)>xmax(z): return None
        r=ramp(x,z)
        if r is not None: return r
        n=level(x,z)
        if n==0:
            if z>-135: return 1.5
            return max(-8,1.5-(-135-z)*0.4)
        h=LEVELS[n]
        if abs(x)>xmax(z)-5: h+=1.5     # rim stones at the cliff edge
        return h
    def look(top,x,z):
        n=level(x,z)
        if n==0 and ramp(x,z) is None: return ("Sand",SAND_WET if top<0.6 else SAND_C,SAND)
        if path_dist(x,z,PATH)<3.2: return ("Path",PATH_C,GROUND)
        k=(math.sin(x*0.31+z*0.17)+math.sin(x*0.07-z*0.23))
        if k>0.9: return ("Moss",MOSS,GRASS)
        return ("Rock",ROCK_C if k>-0.6 else ROCK_D,ROCK)
    def top_at(x,z): return round((height(x,z) or 0)*2)/2

    cliff=ground((-84,84,-170,136),height,look,cell=2)
    cliff+=crags((-84,84,-170,136),height,look,seed=5,every=14,far=lambda x,z: height(x,z) is None,
                 skip=lambda x,z: ramp(x,z) is not None)
    cliff+=sea()
    # invisible walls right along the edge of the rock, so nobody gets down beside it
    walls=[]
    edge=[(xmax(z)-1.5,z) for z in range(-117,134,8)]+[(xmax(133)-1.5,133)]
    for s in (-1,1):
        for (ax,az),(bx,bz) in zip(edge,edge[1:]):
            l=math.hypot(bx-ax,bz-az)+1; turn=math.degrees(math.atan2(s*(bx-ax),bz-az))
            walls.append(wall("Wall",(1,96,l),(s*(ax+bx)/2,38,(az+bz)/2),turn))
        walls.append(wall("Wall",(20,96,1),(s*(edge[0][0]+9.5),38,-117)))   # from the rock out over the sea
        walls.append(wall("Wall",(2,96,60),(s*80.5,38,-145)))
    walls.append(wall("Wall",(170,96,2),(0,38,133)))

    # harbour: a short pier and the boat
    harbour=[pier(30,0.9,-152)]

    props=[]
    def blocky_wreck(f):
        return [f.part("Hull",(6,3,14),(0,1.2,0),WOOD_DARK,PLANKS,roll=14),f.part("Mast",(0.6,7,0.6),(0.6,4,2),WOOD_C,WOOD,roll=30)]
    props.append(prop("BeachWreck",-46,1.5,-124,70,blocky_wreck))
    NESTS=[(66,-94,200),(-66,-60,160),(68,-24,200),(-58,30,150),(52,62,240),(-36,110,180),(30,118,200)]
    for (x,z,face) in NESTS:
        props.append(prop("SeagullNest",x,top_at(x,z),z,face,nest_blocks))
    props.append(prop("RadioHut",HUT[0],LEVELS[4],HUT[1],180,shed_blocks(12,10,8,c(150,140,124),c(70,80,92))))
    def mast_blocks(f):
        out=[f.part("Mast",(0.8,26,0.8),(0,13,0),c(120,124,130),METAL)]
        for k in range(4): out.append(f.part("Bar",(3,0.3,0.3),(0,4+k*6,0),c(120,124,130),METAL))
        out.append(f.part("Light",(0.8,0.8,0.8),(0,26.6,0),RED,NEON,props=GHOST,children=[light(16,1.2,RED)]))
        return out
    props.append(prop("RadioMast",11,LEVELS[4],96,180,mast_blocks))

    deco=[]
    for (x,z,s) in [(30,-125,6),(-70,-140,5),(-20,-80,4),(30,-60,5),(-35,-28,4),(20,-5,5),(-45,60,6),(50,100,5),(65,40,4),(-65,95,5)]:
        deco+=rock("Rock",x,top_at(x,z),z,s,rng)
    # inside the hut: a table with the radio, a bench
    hut=Frame(HUT[0],LEVELS[4]+0.4,HUT[1],180)
    legs=[]
    for dx in (-2.2,2.2):
        for dz in (-4.1,-2.3): legs.append(hut.part("Leg",(0.3,2.6,0.3),(dx,1.3,dz),WOOD_DARK,WOOD))
    tx,ty,tz=hut.at(0,0,-3.2); bx,by,bz=hut.at(-3.5,0,1.5)
    deco+=[model("Table",legs+[hut.part("Table",(5,0.4,2.4),(0,2.6,-3.2),WOOD_C,WOOD),dress("PlainTable",tx,ty,tz,180)]),
           model("Bench",[hut.part("Bench",(4,1.2,1.6),(-3.5,0.6,1.5),WOOD_DARK,WOOD),dress("WoodBench",bx,by,bz,180)])]
    radio=model("Radio",[dress("ItemRadio",*hut.at(0,2.8,-3.4),0),hut.part("Body",(2.2,1.3,1.1),(0,3.45,-3.4),c(126,82,50),SMOOTH),
                         hut.part("Trim",(2.4,0.2,1.2),(0,4.15,-3.4),c(92,60,40),SMOOTH,props=GHOST),
                         hut.part("Trim",(2.4,0.2,1.2),(0,2.9,-3.4),c(92,60,40),SMOOTH,props=GHOST),
                         hut.part("Speaker",(0.9,0.9,0.1),(-0.55,3.5,-2.82),c(196,152,70),SMOOTH,props=GHOST),
                         hut.part("Speaker",(0.7,0.2,0.1),(-0.55,3.7,-2.76),c(58,46,38),SMOOTH,props=GHOST),
                         hut.part("Speaker",(0.7,0.2,0.1),(-0.55,3.3,-2.76),c(58,46,38),SMOOTH,props=GHOST),
                         hut.part("Knob",(0.25,0.25,0.2),(0.3,3.15,-2.8),c(196,152,70),SMOOTH,props=GHOST),
                         hut.part("Knob",(0.25,0.25,0.2),(0.8,3.15,-2.8),c(196,152,70),SMOOTH,props=GHOST),
                         hut.part("Handle",(1.2,0.15,0.2),(0,4.45,-3.4),c(196,152,70),SMOOTH,props=GHOST),
                         hut.part("Dial",(0.9,0.4,0.15),(0.55,3.65,-2.8),c(230,200,120),NEON,props=GHOST)])

    # the radio parts: each name has several spots, one is picked per match
    ITEMS=[("Antenne",(0.5,2.4,0.5),c(150,155,160),[(-50,36),(52,56),(-30,106)]),
           ("Accu",(1.6,1.2,1.2),c(60,60,66),[(50,-24),(-38,118),(40,112)]),
           ("Luidspreker",(1.4,1.4,1.0),c(110,80,60),[(-66,-56),(58,30),(-62,72)])]
    items=[]
    for name,size,color,spots in ITEMS:
        for (x,z) in spots:
            if any(math.hypot(x+2.5-nx,z-nz)<4 for nx,nz,_ in NESTS): raise SystemExit(f"Stage2: {name} at {x},{z} lies in a nest")
            items.append(part(name,size,(x+2.5,top_at(x+2.5,z)+size[1]/2,z),color,METAL,children=[looks(name)]))
    goal=hidden("Goal",(10,8,8),hut.at(0,4,0))

    lanterns=[]
    for i,(x,z,dx,dz) in enumerate(along(PATH,26)):
        side=-1 if i%2==0 else 1; lx,lz=x-dz*5*side,z+dx*5*side
        lanterns.append(lantern(f"Lantern{i+1}",lx,top_at(lx,lz),lz,WARM if i%2==0 else TURQ))

    def spawns(points): return [(x,top_at(x,z)+1,z) for x,z in points]
    zones=[
        zone("Zone1",(-10,LEVELS[1]+6,-86),(60,14,22),spawns([(55,-80),(40,-95),(70,-88)])),
        zone("Zone2",(10,LEVELS[2]+6,-50),(60,14,22),spawns([(-55,-58),(-40,-42),(-70,-48)])),
        zone("Zone3",(-10,LEVELS[3]+6,-15),(60,14,22),spawns([(55,-22),(40,-6),(70,-14)])),
        zone("Zone4",(45,LEVELS[4]+6,28),(40,14,24),spawns([(-40,60),(-10,110),(40,95)])),
    ]
    search=[folder("Parts",[folder("Items",items),goal,model("Spawns",[hidden(f"Spawn{i+1}",(2,1,2),p) for i,p in enumerate(spawns([(-60,112),(60,40),(0,125)]))])]),
            folder("Radio",[radio])]

    write("Stage2",[
        model("Cliff",cliff),
        model("Walls",walls),
        model("Harbor",harbour),
        boat(8,-1.6,-158),
        folder("Props",props),
        model("Decor",deco),
        model("Lanterns",lanterns),
        model("Zones",zones),
        folder("Search",search),
        hidden("StartSpawn",(6,1,6),(0,2,-142),turn=180),
    ])

# ---------------------------------------------------------------------------------------------
# Stage 3: Mangrovemoeras. A maze of narrow boardwalks over slow swamp water (Map.Water), with dead
# ends. From a junction three trails of wet footprints lead across the swamp; one is real (picked per
# match) and ends at a dropped bag. In the north stands a stilt house with its door nailed shut.
#   step Trail  follow the footprints, search where they end
#   step Door   shoot or pull away the planks in front of the stilt house door
#   step House  search the stilt house (the map with the cross)

def boardwalk(points,top=1.5,width=5,color=None):
    """Planks along a polyline on posts, a square at every corner."""
    out=[]; col=color or c(116,90,60); rng=random.Random(len(points)*31+int(points[0][0]*7+points[-1][1]))
    for i in range(len(points)-1):
        (ax,az),(bx,bz)=points[i],points[i+1]
        l=math.hypot(bx-ax,bz-az); turn=math.degrees(math.atan2(bx-ax,bz-az))
        walk=[part("Boardwalk",(width,0.6,l),((ax+bx)/2,top-0.3,(az+bz)/2),col,PLANKS,turn=turn)]
        if l>width+1: walk+=walkway(Frame((ax+bx)/2,0,(az+bz)/2,turn),width,l-width,top)
        walk+=boards(Frame((ax+bx)/2,0,(az+bz)/2,turn),width,max(1,l-width),top,col,rng)
        n=max(1,int(l//8))
        for k in range(n+1):
            t=k/n; x,z=ax+(bx-ax)*t,az+(bz-az)*t
            for s in (-1,1):
                ox,oz=math.cos(math.radians(turn))*s*(width/2-0.4),-math.sin(math.radians(turn))*s*(width/2-0.4)
                walk.append(part("Post",(0.6,4,0.6),(x+ox,top-2.4,z+oz),WOOD_DARK,WOOD))
                if 0<k<n: # the heads of the posts, looks only
                    walk.append(part("PostHead",(0.8,1.2 if (k+s)%3 else 1.8,0.8),(x+ox*1.12,top+0.3,z+oz*1.12),shade(WOOD_DARK,1.2),WOOD,GHOST,turn=turn))
        out.append(model("Walk",walk))
    for (x,z) in points:
        out.append(model("Corner",[part("Boardwalk",(width+0.6,0.6,width+0.6),(x,top-0.32,z),col,PLANKS),deck(x,z,top,width+0.6)]))
    return out

def mangrove_blocks(f):
    out=[]
    for k in range(5):
        a=k*72+20; r=2.2
        out.append(f.part("Root",(0.6,3.4,0.6),(math.sin(math.radians(a))*r,0.6,math.cos(math.radians(a))*r),c(84,66,48),WOOD,tilt=25,turn=a))
    out.append(f.part("Trunk",(1.4,9,1.4),(0,5.5,0),c(92,72,52),WOOD))
    out.append(f.part("Canopy",(9,3.2,9),(0,10.5,0),c(52,84,48),GRASS,props=GHOST))
    out.append(f.part("Canopy",(6,2.4,6),(1,12.6,-0.5),c(62,96,54),GRASS,props=GHOST))
    return out

def reeds_blocks(f):
    return [f.part("Reed",(0.3,3+i%3,0.3),(math.sin(i*2.4)*1.2,1.5+(i%3)/2,math.cos(i*2.4)*1.2),c(120,130,70),GRASS,props=GHOST) for i in range(7)]

def stage3():
    rng=random.Random(33)
    WATER_TOP=0.5; MUD=-1.5; WALK=1.5
    HOUSE=(0,96); HOUSE_TOP=3.5
    # boardwalks: the main way, the junction, three trails, dead ends, the way to the stilt house
    MAIN=[(0,-150),(0,-128),(-14,-112),(-8,-92)]
    JUNCTION=(-8,-92)
    WEST=[JUNCTION,(-34,-80),(-52,-58),(-46,-32),(-66,-12)]
    MIDDLE=[JUNCTION,(-4,-66),(14,-44),(4,-20),(10,6)]
    EAST=[JUNCTION,(22,-84),(46,-70),(54,-44),(70,-26)]
    NORTH=[(-66,-12),(-58,20),(-30,34),(10,6),(10,30),(-30,34)]
    TO_HOUSE=[(10,30),(26,52),(14,70),(0,80)]
    EAST_UP=[(70,-26),(62,8),(40,24),(26,52)]
    DEAD=[[(-52,-58),(-78,-66)],[(14,-44),(38,-34)],[(46,-70),(64,-96)],[(-30,34),(-56,58)],[(62,8),(84,26)]]
    ROUTES=[MAIN,WEST,MIDDLE,EAST,NORTH,TO_HOUSE,EAST_UP]+DEAD
    walks=[]
    for r in ROUTES: walks+=boardwalk(r,WALK)

    def edge(x,z):
        a=math.atan2(x,z/1.4)
        return 112+10*math.sin(3*a+1.1)+6*math.sin(5*a+0.3)
    def height(x,z):
        q=math.hypot(x,(z+10)/1.4)/edge(x,(z+10))
        if q>1.25: return None
        if q>1.0: return MUD+2.6+(q-1)*-40 if q<1.06 else -8   # a muddy bank, then open water
        bump=0.9*math.sin(x/7+z/11)+0.6*math.cos(x/13-z/5)
        islet=max(0,1.3+bump) if bump>0.7 else 0                # small muddy islets above the water
        return MUD+islet+0.3*math.sin(x/3.1)*math.cos(z/2.7)
    def look(top,x,z):
        if top>WATER_TOP-0.2: return ("Islet",c(78,74,50),GRASS)
        return ("Mud",c(62,52,38),MUD_M)
    swamp=ground((-150,150,-190,180),height,look,cell=4)
    swamp+=sea()
    water=[part("Swamp",(300,2.4,380),(0,WATER_TOP-1.2,-5),c(66,84,58),GLASS,{"Transparency":0.15,"CanCollide":False,"CanQuery":False,"CanTouch":False,"CastShadow":False})]

    props=[]; deco=[]
    def near_walk(x,z,d=6): return any(path_dist(x,z,r)<d for r in ROUTES)
    def near_boat(x,z,d): return math.hypot(x+6,z+160)<d
    placed=0; tries=0; trees=[]
    while placed<46 and tries<2000:
        tries+=1
        x,z=rng.uniform(-110,110),rng.uniform(-170,150)
        if math.hypot(x-HOUSE[0],z-HOUSE[1])<22 or near_walk(x,z,8) or near_boat(x,z,16) or any(math.hypot(x-a,z-b)<8 for a,b in trees) or height(x,z) is None or height(x,z)<-4: continue
        props.append(prop("Mangrove",x,MUD,z,rng.uniform(0,360),mangrove_blocks)); trees.append((x,z)); placed+=1
    for i in range(40):
        x,z=rng.uniform(-110,110),rng.uniform(-170,150)
        if near_walk(x,z,5) or near_boat(x,z,12) or height(x,z) is None or height(x,z)<-4: continue
        props.append(prop("Reeds",x,round(height(x,z)*2)/2-0.3,z,rng.uniform(0,360),reeds_blocks))

    # the stilt house on its platform, stairs up from the boardwalk
    hf=Frame(HOUSE[0],HOUSE_TOP,HOUSE[1],180)
    house_m,house_boxes=house("StiltHouse",hf,14,12,c(120,104,80),c(80,70,52),h=8,
        containers=[("chest",-4.4,-3.6,0),("cupboard",0.2,-4.2,0),("drawer",4.6,-3.6,0),("barrel",-4.8,2.4,0),("crate",4.6,2.6,0)],prefix="Stilt",lamp=False)
    def stilt_blocks(f):
        out=[f.part("Platform",(22,0.8,20),(0,-0.4,1),c(110,86,58),PLANKS)]
        for sx in (-10,10):
            for sz in (-8,10): out.append(f.part("Stilt",(1,6,1),(sx,-3.4,sz),WOOD_DARK,WOOD))
        # the house walls (local frame of the marker = the house frame)
        for p in house_m["Children"]:
            out.append(p)
        return out
    props.append(part("StiltHouse",(1,1,1),hf.at(0,-6.5,0),c(255,80,80),props=HIDDEN,turn=0,children=stilt_blocks(hf)))
    deco+=[model("Stair",[part("Stair",(5,0.4,1.4),(HOUSE[0],WALK+0.2+i*0.4,HOUSE[1]-16+i*1.4),c(110,86,58),PLANKS),dress("HangPlank",HOUSE[0],WALK+i*0.4,HOUSE[1]-16+i*1.4,0,(5/6,0.8,0.78))]) for i in range(5)]
    deco.append(part("LanternGlow",(0.8,0.8,0.8),(HOUSE[0]+3.8,HOUSE_TOP+5.6,HOUSE[1]-7.2),WARM,NEON,props=GHOST,children=[light(14,0.8,WARM)]))
    # planks nailed across the door (local +Z of the house frame is south: the door)
    door_planks=[hf.part(f"Plank{i+1}",(5.6,0.9,0.5),(0,1.2+i*1.9,6.4),c(140,110,70),PLANKS,roll=rng.uniform(-8,8),children=[looks("Plank")]) for i in range(3)]

    # the three trails and where they end (a dropped bag)
    def trail(points,end):
        ch=[hidden(f"P{i+1}",(1,1,1),(x,WALK,z)) for i,(x,z) in enumerate(points)]
        ex,ez=end; ch.append(part("End",(1.6,1.0,1.2),(ex,WALK+0.7,ez),c(110,90,60),FABRIC,children=[looks("Backpack")]))
        return ch
    trails=[folder("Trail1",trail(WEST[:-1],WEST[-1])),folder("Trail2",trail(MIDDLE[:-1],MIDDLE[-1])),folder("Trail3",trail(EAST[:-1],EAST[-1]))]
    for (x,z) in (WEST[-1],MIDDLE[-1],EAST[-1]):
        deco.append(model("Platform",[part("Platform",(9,0.6,9),(x,WALK-0.3,z),c(116,90,60),PLANKS),deck(x,z,WALK,9)]+boards(Frame(x,0,z,90),9,8,WALK,c(116,90,60),random.Random(int(x)))))

    lanterns=[]
    for i,(x,z) in enumerate([(0,-140),(-14,-112),(-8,-92),(-34,-80),(22,-84),(-4,-66),(-58,20),(10,30),(26,52),(62,8),(14,70)]):
        lanterns.append(lantern(f"Lantern{i+1}",x+3.8,WALK,z,WARM if i%2==0 else c(150,230,120)))
        deco.append(model("LanternDeck",[part("LanternDeck",(3.4,0.6,3.4),(x+4,WALK-0.3,z),c(116,90,60),PLANKS),dress("WalkPiles",x+4,WALK-4.67,z,0,(0.7,1,0.85))]))   # its own bit of deck on piles

    def spawns(points): return [(x,MUD+1,z) for x,z in points]
    zones=[
        zone("Zone1",(-8,6,-96),(30,12,24),spawns([(-40,-110),(30,-110),(-30,-70)])),
        zone("Zone2",(0,6,-40),(110,12,26),spawns([(-30,-50),(30,-20),(0,-10)])),
        zone("Zone3",(0,6,30),(130,12,20),spawns([(-50,50),(40,50),(-10,60)])),
        zone("Zone4",(10,7,62),(40,12,22),spawns([(-30,90),(30,100),(0,120)])),
    ]
    search=[folder("Trail",[folder("Trails",trails)]),
            folder("Door",[folder("Debris",door_planks),model("Spawns",[hidden(f"Spawn{i+1}",(2,1,2),p) for i,p in enumerate(spawns([(-30,110),(30,110)]))])]),
            folder("House",[folder("Containers",house_boxes)])]

    write("Stage3",[
        model("Swamp",swamp),
        folder("Water",water),
        {"Name":"Wade","ClassName":"BoolValue","Properties":{"Value":True}},   # enemies come straight through the mud (EnemyPath)
        model("Boardwalks",walks),
        boat(-6,0.3,-160),
        model("Walls",[wall("Wall",(2,40,360),(s*118,15,-10)) for s in (-1,1)]+[wall("Wall",(240,40,2),(0,15,z)) for z in (-182,162)]),
        folder("Props",props),
        model("Decor",deco),
        model("Lanterns",lanterns),
        model("Zones",zones),
        folder("Search",search),
        hidden("StartSpawn",(6,1,6),(0,WALK+1,-146),turn=180),
    ])

# ---------------------------------------------------------------------------------------------
# Stage 4: Scheepswrakbaai. A winding sandbank runs between four stranded wrecks you can walk into.
# Beside it lie deep gullies: the pages of a logbook were washed down there.
#   step Pages   dive for three logbook pages (each lies in one of two gullies, picked per match)
#   step Wrecks  open chests in the wrecks until you find the captain's logbook

def wreck_blocks(length,width,h,containers):
    """A hull standing in the sand, its long side along local X, an opening in the +Z side."""
    def blocks(f):
        t=1.0; gap=5.0; hull=c(84,62,44); dark=c(60,44,32)
        out=[f.part("Floor",(length,0.4,width),(0,0.2,0),c(110,84,58),PLANKS)]
        out.append(f.part("Side",(length,h,t),(0,h/2,-width/2+t/2),hull,PLANKS))
        side=(length-gap)/2
        for s in (-1,1):
            out.append(f.part("Side",(side,h,t),(s*(gap/2+side/2),h/2,width/2-t/2),hull,PLANKS))
        out.append(f.part("Side",(gap,h-6.5,t),(0,h-(h-6.5)/2,width/2-t/2),hull,PLANKS))
        out.append(f.part("Stern",(t,h,width),(-length/2+t/2,h/2,0),hull,PLANKS))
        # the bow: two slanted planks meeting in a point
        bow=math.hypot(width/2,4)
        for s in (-1,1):
            out.append(f.part("Bow",(bow,h,t),(length/2+2,h/2,s*width/4),hull,PLANKS,turn=s*math.degrees(math.atan2(width/2,4))))
        for k in range(3):
            out.append(f.part("Deck",(3,0.5,width-1),(-length/2+4+k*7.5,h-0.25,0),dark,PLANKS))
        out.append(f.part("Mast",(0.9,16,0.9),(length/6,8,0),dark,WOOD,roll=12))
        return out
    return blocks

def stage4():
    rng=random.Random(44)
    SAND_TOP=1.2; FLOOR=-12
    PATH=[(0,-150),(0,-122),(-18,-96),(-8,-62),(14,-30),(8,6),(-14,40),(-4,76),(10,104)]
    WRECKS=[("Wreck1",(28,-96),26,10),("Wreck2",(-36,-50),26,10),("Wreck3",(40,6),26,10),("Wreck4",(-38,70),26,10)]   # one model: same size
    GULLIES=[(-44,-128),(46,-50),(-46,12),(42,64)]
    def bank(x,z):
        d=path_dist(x,z,PATH)
        h=SAND_TOP if d<7 else SAND_TOP-(d-7)*0.35
        for _,(wx,wz),l,w in WRECKS:
            dw=max(abs(x-wx)-l/2-5,0)+max(abs(z-wz)-l/2-5,0)
            h=max(h,SAND_TOP if dw<=0 else SAND_TOP-dw*0.35)
        return max(h,-5.5)
    def height(x,z):
        if abs(x)>125 or z<-175 or z>135: return None
        h=bank(x,z)
        for gx,gz in GULLIES:
            dg=math.hypot(x-gx,z-gz)
            h=min(h,FLOOR+max(0,dg-8)*0.5)   # gentle enough to walk in and out
        h=min(h,-4.5+max(0,abs(x-9)-4.5,abs(z+160)-9)*0.5)   # the boat floats beside the pier
        return h
    def look(top,x,z):
        if top<-5: return ("SeaBed",c(150,136,100),SAND)
        if top<-2.5: return ("Shallow",SAND_WET,SAND)
        if path_dist(x,z,PATH)<2.5: return ("Track",c(186,168,124),SAND)
        return ("Sand",SAND_C,SAND)
    bay=ground((-126,126,-176,136),height,look,cell=2,bottom=FLOOR-3)
    bay+=sea(solid=False,floor=FLOOR-4)
    def top_at(x,z): return round((height(x,z) or 0)*2)/2

    props=[]; boxes=[]; deco=[]
    inside=[("chest",-8,-2.9,0),("crate",-2,-2.6,0),("barrel",5,-2.8,0),("chest",9,2.0,-90)]
    for name,(wx,wz),l,w in WRECKS:
        nx,nz=min(((x,z) for x,z in PATH),key=lambda p:math.hypot(p[0]-wx,p[1]-wz))
        face=math.degrees(math.atan2(nx-wx,nz-wz))
        f=Frame(wx,SAND_TOP-0.6,wz,face)
        props.append(part("Wreck",(1,1,1),(wx,SAND_TOP-0.6,wz),c(255,80,80),props=HIDDEN,turn=face+180,children=wreck_blocks(l,w,8,inside)(f)))
        for i,(kind,lx,lz,t) in enumerate(inside):
            boxes.append(container(kind,f"{name}{kind.capitalize()}{i+1}",Frame(*f.at(lx,0.4,lz),f.turn+t)))
    def bow_blocks(f):
        return [f.part("Hull",(5,7,12),(0,2.5,0),c(84,62,44),PLANKS,tilt=-35),f.part("Mast",(0.8,10,0.8),(0,6,-2),c(60,44,32),WOOD,tilt=-50)]
    for (x,z,face) in [(-90,-20,30),(95,-110,200),(85,90,120),(-80,110,300)]:
        props.append(prop("WreckBow",x,-6,z,face,bow_blocks))
    def anchor_blocks(f):
        return [f.part("Shank",(0.8,5,0.8),(0,2.5,0),c(70,66,62),METAL),f.part("Arm",(4,0.8,0.8),(0,0.6,0),c(70,66,62),METAL,roll=0),f.part("Ring",(1.6,0.4,1.6),(0,5.2,0),c(70,66,62),METAL)]
    for (x,z,face) in [(-20,-120,40),(22,40,150),(-30,100,250)]:
        props.append(prop("SeaAnchor",x,top_at(x,z),z,face,anchor_blocks))
    for (x,z,s) in [(-70,-80,6),(70,-140,5),(80,30,7),(-75,40,5),(30,120,6)]:
        deco+=rock("Rock",x,top_at(x,z),z,s,rng)

    # logbook pages under water: three pages, each in one of two gullies
    pages=[]
    for i,(a,b) in enumerate([(0,1),(1,2),(2,3)]):
        for g in (a,b):
            gx,gz=GULLIES[g]; ox,oz=(-3.8 if g==a else 3.8),rng.uniform(-4,4)   # two pages in one gully: each on its own side
            # its own light, so the glow in the deep is where the page is
            pages.append(part(f"Logboekbladzijde {i+1}",(1.4,0.3,1.0),(gx+ox,FLOOR+0.6,gz+oz),c(236,226,196),SMOOTH,children=[looks("Page"),light(16,1.2,c(150,230,255))]))
    deep=[hidden("Deep",(36,10,36),(gx,FLOOR+4.5,gz)) for gx,gz in GULLIES]

    lanterns=[]
    for i,(x,z,dx,dz) in enumerate(along(PATH,24)):
        side=-1 if i%2==0 and i>0 else 1; lx,lz=x-dz*5*side,z+dx*5*side
        lanterns.append(lantern(f"Lantern{i+1}",lx,top_at(lx,lz),lz,WARM if i%2==0 else TURQ))

    def spawns(points): return [(x,top_at(x,z)+1,z) for x,z in points]
    zones=[
        zone("Zone1",(-10,6,-100),(40,12,20),spawns([(20,-130),(-40,-80),(10,-70)])),
        zone("Zone2",(0,6,-45),(50,12,20),spawns([(30,-20),(-30,-30),(20,-70)])),
        zone("Zone3",(5,6,20),(50,12,20),spawns([(-30,40),(30,40),(-10,60)])),
        zone("Zone4",(-6,6,80),(50,12,20),spawns([(20,110),(-30,100),(15,80)])),
    ]
    search=[folder("Pages",[folder("Deep",deep),folder("Items",pages),model("Spawns",[hidden(f"Spawn{i+1}",(2,1,2),p) for i,p in enumerate(spawns([(46,-50),(-46,12),(42,64)]))])]),
            folder("Wrecks",[folder("Containers",boxes)])]
    write("Stage4",[
        model("Bay",bay),
        model("Walls",[wall("Wall",(2,40,320),(s*124,15,-20)) for s in (-1,1)]+[wall("Wall",(250,40,2),(0,15,z)) for z in (-176,134)]),
        boat(9,-1.6,-158),
        pier(20,0.9,-150),
        folder("Props",props),
        model("Decor",deco),
        model("Lanterns",lanterns),
        model("Zones",zones),
        folder("Search",search),
        hidden("StartSpawn",(6,1,6),(0,2.5,-140),turn=180),
    ])

# ---------------------------------------------------------------------------------------------
# Stage 5: Spookschipkust. A dark coast path past a graveyard and a ruined chapel to a stone quay
# where a ghost ship is moored. Marks only show in your flashlight; they lead to the key of the
# captain's cabin. Opening the cabin wakes the captain (the boss).
#   step Marks  find the marks with your flashlight (each mark has two spots), take the key
#   step Cabin  pick the lock of the cabin door on the ship
#   step Boss   defeat De Spookkapitein and his crew (Zone4 = inside the cabin)

def stage5():
    rng=random.Random(55)
    PATH=[(0,-150),(0,-128),(-12,-104),(4,-78),(-14,-50),(0,-20),(10,10),(-4,40),(14,70),(32,96),(44,112)]
    GRAVES=(-34,-30)
    CHAPEL=(-44,58)
    QUAY=(20,74,88,142); QUAY_TOP=2.5   # the quay runs up to the ship's side
    SHIP=(84,116); DECK=6               # 3.5 above the quay: enemies step up (Enemies.groundProbeHeight)
    STONE_D=c(70,72,78); GRASS_DARK=c(52,60,50); DIRT=c(78,66,54)
    def coast(z): return 34+10*math.sin(z/23+0.6)+4*math.sin(z/9)
    def height(x,z):
        if z<-172 or z>160 or x<-110 or x>140: return None
        cx=coast(z)
        if x>cx:                     # beach into the sea
            return max(-8,1.2-(x-cx)*0.25)
        if z<-140: return max(-8,1.2-(-140-z)*0.3)
        h=1.2+min(1,(cx-x)/10)*0.8
        if x<-70: h+=min(10,(-70-x)*0.6)             # rocky slope in the west
        if math.hypot(x-GRAVES[0],z-GRAVES[1])<26: h=max(h,3.0)
        if math.hypot(x-CHAPEL[0],z-CHAPEL[1])<16: h=max(h,3.0)
        return h+0.4*math.sin(x/6)*math.cos(z/7)
    def look(top,x,z):
        if x>coast(z) or z<-140: return ("Sand",c(120,112,96) if top>0 else c(96,90,78),SAND)
        if path_dist(x,z,PATH)<3: return ("Path",DIRT,GROUND)
        if top>4.5: return ("Rock",STONE_D,ROCK)
        return ("Grass",GRASS_DARK,GRASS)
    land=ground((-112,140,-174,162),height,look,cell=4)
    land+=crags((-112,140,-174,162),height,look,cell=4,least=2,every=16,seed=8)
    land+=sea()
    def top_at(x,z): return round((height(x,z) or 0)*2)/2

    # the quay: stone blocks on the water
    x0,x1,z0,z1=QUAY
    quay=[part("Quay",(x1-x0,6,z1-z0),((x0+x1)/2,QUAY_TOP-3,(z0+z1)/2),c(96,96,104),COBBLE)]
    for z in range(z0+6,z1,12):
        if abs(z-113)>8:
            iron=c(62,62,70)
            quay+=[model("Bollard",[dress("Bollard",x1-3,QUAY_TOP,z,0,(0.6,0.6,0.6)),part("Bollard",(1.2,1.6,1.2),(x1-3,QUAY_TOP+0.8,z),iron,METAL),part("BollardFoot",(1.8,0.4,1.8),(x1-3,QUAY_TOP+0.2,z),shade(iron,0.8),METAL,GHOST),
                   part("BollardHead",(1.8,0.5,1.8),(x1-3,QUAY_TOP+1.7,z),shade(iron,1.2),METAL,GHOST),part("Rope",(1.5,0.5,1.5),(x1-3,QUAY_TOP+1,z),c(168,140,92),FABRIC,GHOST)])]
    # rough stones along the edge of the quay
    quay+=crags((x0-4,x1+4,z0-4,z1+4),lambda x,z: QUAY_TOP if x0<x<x1 and z0<z<z1 else None,lambda top,x,z: ("Quay",c(96,96,104),COBBLE),
                skip=lambda x,z: z<z0+2,seed=6,every=5,deepest=0.5)
    quay+=[part("QuayStone",(1.5+(i%3),0.3,1.6),(x0+1+i*6.1,QUAY_TOP+0.05,z1-1),shade(c(96,96,104),(0.85,1.1,1.2)[i%3]),COBBLE,GHOST) for i in range(11)]
    for i,top in enumerate((1.6,0.6,-0.4)):  # broad steps from the beach up to the quay (south side)
        quay.append(part("QuayStep",(x1-x0,top+5,3),((x0+x1)/2,(top-5)/2,z0-1.5-i*3),c(90,90,98),COBBLE))
    for i,top in enumerate((3.7,4.9)):  # steps up to the deck for players
        quay.append(part("Step",(2,top-QUAY_TOP+1,10),(x1-3.5+i*2,(top+QUAY_TOP-1)/2,113),c(96,96,104),COBBLE))

    # the ghost ship (blocks under the GhostShip marker) and its cabin door
    sx,sz=SHIP; L,W=64,20
    def ship_blocks(f):
        hull=c(52,58,62); plank=c(70,76,78); out=[]
        out.append(part("Deck",(W,1,L),(sx,DECK-0.5,sz),plank,PLANKS))
        out.append(part("Hull",(W,10,L),(sx,DECK-6,sz),hull,PLANKS))   # from under the water up to the deck
        out.append(part("Side",(1,2,L),(sx+W/2-0.5,DECK+1,sz),hull,PLANKS))
        # no rail on the quay side (west): you and the enemies step aboard from the quay
        for s in (-1,1): out.append(part("End",(W,2,1),(sx,DECK+1,sz+s*(L/2-0.5)),hull,PLANKS))
        out.append(part("Bow",(W*0.7,6,8),(sx,DECK-1,sz+L/2+3),hull,PLANKS,tilt=-20))
        for k,mz in enumerate([sz+18,sz+2]):
            out.append(part("Mast",(1.2,30,1.2),(sx,DECK+15,mz),c(40,40,44),WOOD))
            out.append(part("Sail",(16,12,0.3),(sx,DECK+18,mz+0.8),c(150,170,160),FABRIC,{"Transparency":0.4,"CanCollide":False,"CanQuery":False,"CastShadow":False}))
        # the cabin at the stern, its door gap in the north wall
        cz0,cz1=sz-L/2+2,sz-L/2+14; cx0,cx1=sx-7,sx+7; h=7
        out.append(part("CabinWall",(14,h,1),(sx,DECK+h/2,cz0+0.5),hull,PLANKS))
        for s in (-1,1): out.append(part("CabinWall",(1,h,12),(sx+s*6.5,DECK+h/2,(cz0+cz1)/2),hull,PLANKS))
        for s in (-1,1): out.append(part("CabinWall",(4.5,h,1),(sx+s*4.75,DECK+h/2,cz1-0.5),hull,PLANKS))
        out.append(part("CabinWall",(5,h-6.5,1),(sx,DECK+h-(h-6.5)/2,cz1-0.5),hull,PLANKS))
        out.append(part("CabinRoof",(15,1,13),(sx,DECK+h+0.5,(cz0+cz1)/2),c(40,44,48),PLANKS))
        return out
    props=[part("GhostShip",(1,1,1),(sx,-4,sz),c(255,80,80),props=HIDDEN,turn=180,children=ship_blocks(None))]   # model: lowest voxel 4 under the waterline
    deco=[]
    cz1=sz-L/2+14
    df=Frame(sx,DECK,cz1-0.5,0)
    cabin_door=model("CabinDoor",[df.part("Door",(4.8,6.4,0.4),(0,3.2,0),c(40,46,50),PLANKS,children=[looks("ShipDoor")]),
        df.part("Lock",(0.8,1,0.6),(-1.6,3.2,0.45),c(150,140,90),METAL,children=[looks("Padlock")]),
        df.part("Hinge",(0.2,6.4,0.2),(2.4,3.2,0),c(255,80,80),props=HIDDEN)])
    ty,tz=DECK+2.6,cz1-7
    cabin=[part("TableLeg",(0.4,2.4,0.4),(sx+a*1.6,DECK+1.2,tz+b*0.8),c(48,38,30),WOOD) for a in (-1,1) for b in (-1,1)]
    cabin+=[part("Chart",(2.2,0.08,1.6),(sx-0.6,ty+0.24,tz),c(206,190,146),SMOOTH,GHOST),part("ChartSea",(1.2,0.08,0.9),(sx-0.7,ty+0.28,tz+0.1),c(96,140,140),SMOOTH,GHOST),
           part("Candle",(0.3,0.7,0.3),(sx+1.3,ty+0.5,tz-0.4),c(226,220,200),SMOOTH,GHOST),part("Flame",(0.2,0.3,0.2),(sx+1.3,ty+1,tz-0.4),c(120,255,170),NEON,GHOST)]
    cabin+=[part("CabinTable",(4,0.4,2.4),(sx,DECK+2.6,cz1-7),c(60,48,36),WOOD),dress("MapTable",sx,DECK,tz,180,(0.8,1,1))]
    deco+=[model("CabinTable",cabin),
           part("LanternGlow",(0.8,0.8,0.8),(sx+4,DECK+5,cz1-9),c(120,255,170),NEON,props=GHOST,children=[light(14,1,c(120,255,170))])]

    # graveyard and chapel
    def grave_blocks(f):
        return [f.part("Stone",(2.2,3,0.6),(0,1.5,0),c(110,112,116),SLATE),f.part("Mound",(2.4,0.5,4),(0,0.25,2.2),DIRT,GROUND)]
    graves=[]
    for i in range(18):
        a=rng.uniform(0,360); r=rng.uniform(6,22)
        x,z=GRAVES[0]+math.cos(math.radians(a))*r,GRAVES[1]+math.sin(math.radians(a))*r
        if path_dist(x,z,PATH)<5: continue
        face=rng.choice([80,90,100,270])
        if any(math.hypot(x-gx,z-gz)<4.5 for gx,gz in graves): continue      # not in another grave
        graves.append((x,z)); props.append(prop("Gravestone",x,top_at(x,z),z,face,grave_blocks))
    cf=Frame(CHAPEL[0],3.0,CHAPEL[1],90)
    def chapel_blocks(f):
        return [f.part("Wall",(16,9,1),(0,4.5,-7),STONE_D,SLATE),f.part("Wall",(1,7,14),(-8,3.5,0),STONE_D,SLATE),
                f.part("Wall",(1,4,14),(8,2,0),STONE_D,SLATE),f.part("Wall",(5,9,1),(-5.5,4.5,7),STONE_D,SLATE),
                f.part("Wall",(5,5,1),(5.5,2.5,7),STONE_D,SLATE),f.part("Altar",(4,2,2),(0,1,-5),c(90,90,96),SLATE)]
    props.append(prop("Chapel",CHAPEL[0],3.0,CHAPEL[1],90,chapel_blocks))
    def tree_blocks(f):
        return [f.part("Trunk",(1.2,9,1.2),(0,4.5,0),c(56,48,42),WOOD),f.part("Branch",(0.6,5,0.6),(1.4,7.5,0),c(56,48,42),WOOD,roll=-40),
                f.part("Branch",(0.6,4,0.6),(-1.2,8.2,0.4),c(56,48,42),WOOD,roll=35)]
    for (x,z) in [(-60,-90),(-50,-10),(-62,30),(-20,90),(-70,110),(-30,-130),(22,-60),(-8,20)]:
        props.append(prop("DeadTree",x,top_at(x,z),z,rng.uniform(0,360),tree_blocks))

    # marks: four marks, each on one of two standing stones along the path; the key at the chapel
    STONES=[[(-22,-100),(14,-84)],[(-24,-58),(10,-36)],[(18,4),(-16,30)],[(26,56),(-14,62)]]
    marks=[]
    for i,spots in enumerate(STONES):
        for (x,z) in spots:
            nx,nz=min(((px,pz) for px,pz in PATH),key=lambda p:math.hypot(p[0]-x,p[1]-z))
            face=math.degrees(math.atan2(nx-x,nz-z))
            f=Frame(x,top_at(x,z),z,face)
            grey=c(96,98,104)
            deco+=[model("Standing",[dressed("StandingStone",f),f.part("Standing",(2.4,4.5,1.2),(0,2.25,0),grey,SLATE),f.part("StandingFoot",(3,0.9,1.8),(0.1,0.4,0),shade(grey,0.85),SLATE,GHOST),
                   f.part("StandingTop",(1.6,0.7,1),(-0.2,4.7,0),shade(grey,1.1),SLATE,GHOST),f.part("StandingSide",(0.5,2,1),(1.35,1.7,0),shade(grey,0.92),SLATE,GHOST),
                   f.part("StandingSide",(0.4,1.4,0.9),(-1.3,3.1,0),shade(grey,1.08),SLATE,GHOST),f.part("Moss",(1.3,0.25,1.3),(0.5,4.45,0),c(88,110,66),GRASS,GHOST)])]
            marks.append(f.part(f"Mark{i+1}",(1.4,1.4,0.1),(0,2.8,0.66),c(150,255,210),NEON,props=GHOST,children=[looks("Mark")]))
    reveal=cf.part("Reveal",(1.2,0.4,0.6),(0,2.2,-5),c(200,180,90),METAL,children=[looks("Key")])

    lanterns=[]
    for i,(x,z) in enumerate([(4,-138),(-16,-96),(-10,-40),(14,11),(18,74),(40,104),(56,132)]):
        lanterns.append(lantern(f"Lantern{i+1}",x+4,top_at(x+4,z) if x<40 else QUAY_TOP,z,c(120,255,170)))

    def spawns(points): return [(x,top_at(x,z)+1,z) for x,z in points]
    zones=[
        zone("Zone1",(-4,7,-100),(50,14,20),spawns([(-40,-70),(30,-120),(20,-70)])),
        zone("Zone2",(-8,8,-40),(60,14,20),spawns([(-50,-10),(20,-10),(-40,-60)])),
        zone("Zone3",(6,8,40),(60,14,20),spawns([(-30,80),(30,70),(-20,10)])),
        zone("Zone4",(sx,DECK+3.5,cz1-6),(12,7,10),[(40,QUAY_TOP+1,124),(84,DECK+1,128),(84,DECK+1,142),(50,QUAY_TOP+1,136)]),
    ]
    search=[folder("Marks",[folder("Marks",marks),reveal]),
            folder("Cabin",[folder("Locks",[cabin_door]),model("Spawns",[hidden(f"Spawn{i+1}",(2,1,2),p) for i,p in enumerate([(84,DECK+1,130),(40,QUAY_TOP+1,130)])])]),
            folder("Boss",[])]
    write("Stage5",[
        model("Coast",land),
        model("Harbor",quay),
        model("Walls",[wall("Wall",(2,40,340),(-108,15,-5)),wall("Wall",(2,40,340),(118,15,-5)),wall("Wall",(230,40,2),(5,15,-172)),wall("Wall",(230,40,2),(5,15,158))]),
        boat(9,-1.6,-160),
        pier(20,0.9,-152),
        folder("Props",props),
        model("Decor",deco),
        model("Lanterns",lanterns),
        model("Zones",zones),
        folder("Search",search),
        hidden("StartSpawn",(6,1,6),(0,2.5,-142),turn=180),
    ])

MAPS={"Stage1":stage1,"Stage2":stage2,"Stage3":stage3,"Stage4":stage4,"Stage5":stage5,"SearchTest":search_test}

if __name__=="__main__":
    sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
    import story_stages_b   # stages 6-10 (it uses the building blocks above)
    MAPS.update(story_stages_b.MAPS)
    import story_stages_c   # stages 11-15
    MAPS.update(story_stages_c.MAPS)
    wanted=sys.argv[1:] or list(MAPS)
    for name in wanted: MAPS[name]()
