# Generates the Defense maps with a hill and a moat: src/world/DefenseMaps/<LocationId>.model.json
# Run: python tools/generate_defense_maps.py            (Blender's python.exe works too)
# All ten locations come from here (tools/generate_defense_maps.ps1 is the old generator).
#
# Layout (Roblox: +Z is the front, where most enemies come from; LAND makes what lies there):
#   the lighthouse stands at HILL_CENTER on a round hill of terraces (0.5 studs a step) with a flat
#   top; round the hill runs a moat (INNER..OUTER studs from the centre) that enemies only cross
#   over the bridges. match/server/EnemyRoute reads Map.Moat (attributes Center, InnerRadius,
#   OuterRadius; Map.Moat.Bridges = one part per bridge, its centre on the ring).
#   Map.PlayerSpawn       where players start (DefenseMatchService moves the place's spawn there)
#   Map.Lighthouse        copied from src/world/Defense.model.json, raised onto the hill
#   Map.WaveBell          copied from src/world/WaveBell.model.json, raised onto the hill
#   Map.EnemySpawns       three at the front edge, the others where HOLES says
#   Map.Lava / Map.Water  what fills the moat (hurts / slows players), if anything
#   Map.Lanterns          LanternGlow parts, coloured by the theme
# The ground is a grid of 2-stud columns merged per row (voxel look). Later the Blender models of
# assets/blender/defense_shapes_*.py are laid over it; these parts stay for collisions.
import random, copy, json, math, os, sys

sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import check_maps                   # the sizes of the voxel models

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORLD = os.path.join(ROOT, "src", "world")
OUT = os.path.join(WORLD, "DefenseMaps")

PLASTIC=256; SMOOTH=272; NEON=288; WOOD=512; PLANKS=528; SLATE=800; BASALT=788; CRACKED_LAVA=804
CONCRETE=816; COBBLE=880; ROCK=896; DIAMOND=1056; METAL=1088; GRASS=1280; SAND=1296; GROUND=1360
GLASS=1568; ASPHALT=1376; FOIL=1040; MUD=1344; MARBLE_MAT=784
ICE=1536; SNOW=1328; GLACIER=1552; LIMESTONE=820; SANDSTONE=912
CYLINDER=2; BALL=0

def c(r,g,b): return [r/255,g/255,b/255]
GHOST={"CanCollide":False,"CanQuery":False,"CanTouch":False,"CastShadow":False}

HILL_CENTER=(0.0,-30.0)
INNER=40          # hill edge
OUTER=52          # field edge of the moat
GROUND_Y=0.2      # top of the field
STEP=0.5          # terrace height
STEPS=10          # terraces up to the top: hill top at GROUND_Y + STEPS*STEP
HILL_TOP=GROUND_Y+STEPS*STEP
RISE=HILL_TOP-GROUND_Y   # how much the lighthouse and bell are raised
CELL=2
# The maps are designed in "design" coordinates (a field of x -122..122, z -96..92) and then spread
# out: everything beyond the moat moves SPREAD times as far from it, per axis (spread_xz), so the
# field gets bigger while the hill, the moat and the bridges stay the same.
SPREAD=1.5
def spread_xz(x,z):
    def axis(v,c):
        d=v-c
        return v if abs(d)<=OUTER else c+math.copysign(OUTER+(abs(d)-OUTER)*SPREAD,d)
    return axis(x,HILL_CENTER[0]),axis(z,HILL_CENTER[1])
FIELD_X=(int(spread_xz(-122,0)[0]),int(spread_xz(122,0)[0])); FIELD_Z=(int(spread_xz(0,-96)[1]),int(spread_xz(0,92)[1]))
BRIDGE_WIDTH=10

def part(name,size,pos,color,material=PLASTIC,props=None,children=None,turn=0,tilt=0,roll=0):
    a,b,r=math.radians(turn),math.radians(tilt),math.radians(roll)
    # yaw (Y) * pitch (X) * roll (Z)
    ca,sa,cb,sb,cr,sr=math.cos(a),math.sin(a),math.cos(b),math.sin(b),math.cos(r),math.sin(r)
    Ry=[[ca,0,sa],[0,1,0],[-sa,0,ca]]; Rx=[[1,0,0],[0,cb,-sb],[0,sb,cb]]; Rz=[[cr,-sr,0],[sr,cr,0],[0,0,1]]
    mul=lambda A,B:[[sum(A[i][k]*B[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
    rot=mul(mul(Ry,Rx),Rz)
    p={"Name":name,"ClassName":"Part","Properties":{"Anchored":True,"Size":[round(v,3) for v in size],
        "CFrame":{"CFrame":{"position":[round(v,3) for v in pos],"orientation":[[round(v,5) for v in row] for row in rot]}},
        "Color":color,"Material":{"Enum":material},"TopSurface":{"Enum":0},"BottomSurface":{"Enum":0}}}
    if props:
        props=dict(props); attributes=props.pop("Attributes",None)
        p["Properties"].update(props)
        if attributes: p["Attributes"]=attributes
    if children: p["Children"]=children
    return p

def cylinder(name,height,radius,pos,color,material=PLASTIC,props=None,children=None):
    # Roblox cylinders lie along X; roll 90 degrees to stand them up.
    return part(name,(height,radius*2,radius*2),pos,color,material,dict({"Shape":{"Enum":CYLINDER}},**(props or {})),children,roll=90)

def ball(name,d,pos,color,material=PLASTIC,props=None):
    return part(name,(d,d,d),pos,color,material,dict({"Shape":{"Enum":BALL}},**(props or {})))

def cloud(name,x,y,z,w,h,d,color,seed=0,props=None):
    """A voxel cloud: a flat body with lumps of blocks on top and at the sides."""
    r=random.Random(seed*7919+13); look=dict(GHOST,**(props or {})); u=min(w,d)/8
    shade=lambda k: [max(0,min(1,v+k)) for v in color]
    boxes=[((w*0.8,h*0.42,d*0.8),(0,-h*0.12,0),0),((w,h*0.26,d*0.55),(0,-h*0.2,0),-0.03),((w*0.58,h*0.3,d),(w*0.05,-h*0.24,0),-0.05),
           ((w*0.42,h*0.42,d*0.5),(w*r.uniform(-0.18,-0.05),h*0.26,d*r.uniform(-0.1,0.1)),0.02),((w*0.3,h*0.3,d*0.38),(w*r.uniform(0.12,0.24),h*0.2,d*r.uniform(-0.15,0.15)),0.01)]
    snap=lambda v: round(v/u)*u or u
    return model(name,[part("Cloud",(snap(a),max(u,b),snap(e)),(x+ox,y+oy,z+oz),shade(k),SMOOTH,look) for (a,b,e),(ox,oy,oz),k in boxes])

def globe(name,x,y,z,d,cell,color_at):
    """A ball of voxels far away, seen along z: one bar per cell, as deep as the ball is there."""
    n=int(d/2/cell); out=[]
    for i in range(-n,n+1):
        for j in range(-n,n+1):
            a=(d/2)**2-(i*cell)**2-(j*cell)**2
            if a<=0: continue
            deep=max(cell,round(math.sqrt(a)*2/cell)*cell)
            out.append(part(name,(cell,cell,deep),(x+i*cell,y+j*cell,z),*color_at(i,j,n),GHOST))
    return [model(name,out)]

def crater(i,x,z,r,rim,floor):
    """A crater of blocks: a flat dark floor in rows and an uneven ring of stones round it."""
    rng=random.Random(100+i); out=[]
    k=-r+1
    while k<r:
        w=round(math.sqrt(max(0,(r-1)**2-k*k)))*2
        if w>0: out.append(part("CraterFloor",(w,0.3,2),(x,GROUND_Y,z+k),floor,SLATE))
        k+=2
    n=round(math.pi*2*r/2.4)
    for k in range(n):
        a=k/n*360+rng.uniform(-3,3); w=rng.choice((2.5,3,3)); h=rng.choice((0.8,1.2,1.6))
        out.append(part("CraterRim",(w,h,rng.choice((1.5,2,2.5))),(x+math.sin(math.radians(a))*(r-0.5),GROUND_Y,z+math.cos(math.radians(a))*(r-0.5)),
            rim if rng.random()<0.7 else [v*0.88 for v in rim],SLATE,turn=a+rng.uniform(-12,12)))
    return model(f"Crater{i}",out)

def moat_top(children):
    """Voxels on what is in the moat. Water gets one thin plate that the players see moving
    (common/client/SeaController); lava, poison and the void get crusts and hot blocks. Looks only."""
    liquid=next((ch for ch in children if ch["Name"] in ("Water","Lava","PoisonClouds")),None)
    first=next((p for p in liquid["Children"] if p["Name"] in ("Water","Lava","Poison")),None) if liquid else None
    if not first: return
    props=first["Properties"]; y=props["CFrame"]["CFrame"]["position"][1]+props["Size"][1]/2; color=props["Color"]
    x0,z0=HILL_CENTER
    if first["Name"]=="Water":
        children.append(model("MoatTop",[part("WaterTop",(OUTER*2+2,0.1,OUTER*2+2),(x0,y+0.02,z0),[v*0.7 for v in color],SMOOTH,dict(GHOST,Transparency=0.4))]))
        return
    rng=random.Random(77); out=[]
    dark=[v*0.25 for v in color]; deep=[v*0.6 for v in color]; hot=[min(1,v*0.6+0.4) for v in color]
    for k in range(84):
        a=k/84*360+rng.uniform(-2,2); r=rng.uniform(INNER+2,OUTER-2); w,d=rng.choice(((3,2),(4,2),(2,2),(5,3),(3,3),(1.5,1.5)))
        kind=k%3
        out.append(part(("Crust","Deep","Hot")[kind],(w,(0.5,0.3,0.6)[kind],d),(x0+math.sin(math.radians(a))*r,y+(0.1,0.05,0)[kind],z0+math.cos(math.radians(a))*r),
            (dark,deep,hot)[kind],BASALT if kind==0 else NEON,GHOST,turn=round(a/45)*45))
    children.append(model("MoatTop",out))

def light(rng,bright,color): return {"Name":"Light","ClassName":"PointLight","Properties":{"Range":rng,"Brightness":bright,"Color":color,"Shadows":False}}
def model(name,children): return {"Name":name,"ClassName":"Model","Children":children}
def folder(name,children,attributes=None):
    f={"Name":name,"ClassName":"Folder","Children":children}
    if attributes: f["Attributes"]=attributes
    return f

def load(name):
    with open(os.path.join(WORLD,name),encoding="utf-8-sig") as f: return json.load(f)

def raise_all(node,dy):
    cf=node.get("Properties",{}).get("CFrame")
    if cf: cf["CFrame"]["position"][1]=round(cf["CFrame"]["position"][1]+dy,3)
    for child in node.get("Children",[]): raise_all(child,dy)
    return node

def lighthouse(tower,stripe):
    base=load("Defense.model.json")
    light_house=copy.deepcopy(next(ch for ch in base["Children"] if ch["Name"]=="Lighthouse"))
    for ch in light_house["Children"]:
        if ch["Name"]=="Tower": ch["Properties"]["Color"]=tower
        if ch["Name"] in ("StripeLow","StripeHigh"): ch["Properties"]["Color"]=stripe
        if ch["Name"]=="Lamp":  # the only part that stays visible under the model: a block
            ch["Properties"]["Shape"]={"Enum":1}; h,w,d=ch["Properties"]["Size"]; ch["Properties"]["Size"]=[h,round(w*0.8,2),round(d*0.8,2)]
    return raise_all(light_house,RISE)

def wave_bell():
    bell=load("WaveBell.model.json"); bell["Name"]="WaveBell"
    return raise_all(bell,RISE)

FRONT=88  # (design z) just inside the front edge of the field

def enemy_spawns(front=None,sides=None,drop=None,rise=0,splash=None):
    # sides=[]: no spawn points at the sides (the holes of HOLES take their place)
    """Spawn points along the front edge (or `front`) and at the sides, so the enemies come from
    where you look. With `drop` they appear that many studs higher and fall down (EnemyService,
    NumberValue DropHeight). With `rise` they climb out of the ground there with a splash of colour
    `splash` (match/server/EnemyArrival, NumberValue RiseChance, Color3Value RiseColor)."""
    hidden={"Transparency":1,"CanCollide":False,"CanQuery":False,"CanTouch":False}
    front=[(-50,FRONT),(0,FRONT),(50,FRONT)] if front is None else front
    sides=[(-100,80),(100,80)] if sides is None else sides
    front_points=[part(f"Spawn{i+1}",(4,1,4),(x,3.2,z),c(255,80,80),props=hidden) for i,(x,z) in enumerate(front)]
    cliffs=[part(f"Cliff{i+1}",(4,1,4),(x,3.2,z),c(255,80,80),props=hidden) for i,(x,z) in enumerate(sides)]
    children=[folder("Front",front_points),folder("Cliffs",cliffs)]
    if drop: children.append({"Name":"DropHeight","ClassName":"NumberValue","Properties":{"Value":drop}})
    if rise: children.append({"Name":"RiseChance","ClassName":"NumberValue","Properties":{"Value":rise}})
    if splash: children.append({"Name":"RiseColor","ClassName":"Color3Value","Properties":{"Value":splash}})
    return folder("EnemySpawns",children)

def hill_r(x,z): return math.hypot(x-HILL_CENTER[0],z-HILL_CENTER[1])

# ---------------------------------------------------------------------------------------------
# Shape per map (SHAPES below, set by the main loop before each build):
#   field  "rect" (the whole field), "round" (the back is half an ellipse), "long" (narrower,
#          sides at long_x), "octagon" (the back corners cut off by `cut` studs)
#   hill   "terraces" (0.5 a stud up to `top`), "mesa" (a cliff of `cliff` studs at the edge, then
#          terraces), "ziggurat" (tiers of `tier` studs every `width` studs: a temple), "pit" (the
#          lighthouse stands `top` studs below the field, in a crater)
#   Mesa and ziggurat get a ramp (0.5 a stud) where enemies come across (the gaps of the first pass).
SHAPE={"field":"rect","hill":"terraces","top":5.0}
HILL_GAPS=[]  # (compass angle, width) of the first pass, for the ramps

def set_shape(spec):
    global STEPS,HILL_TOP,RISE
    SHAPE.clear(); SHAPE.update({"field":"rect","hill":"terraces","top":5.0}); SHAPE.update(spec or {})
    top=SHAPE["top"]
    HILL_TOP=GROUND_Y-top if SHAPE["hill"]=="pit" else GROUND_Y+top
    STEPS=int(round(top/STEP)); RISE=HILL_TOP-GROUND_Y

def field_out(x,z):
    """How far (x, z) lies outside the field shape (negative = inside). What lies in front: LAND."""
    fx=FIELD_X[1]; z0=FIELD_Z[0]; kind=SHAPE["field"]
    if kind=="long": fx=SHAPE.get("long_x",122)
    d=max(abs(x)-fx,z0-z)
    if kind=="round":
        cz=SHAPE.get("round_z",10.0)
        if z<cz:
            a,b=fx,cz-z0
            e=math.hypot(x/a,(z-cz)/b)
            d=max(d,(e-1)*min(a,b))
    elif kind=="octagon":
        cut=SHAPE.get("cut",70)
        d=max(d,(abs(x)-fx+z0-z+cut)/math.sqrt(2))
    return d

def field_half_x():
    return SHAPE.get("long_x",122) if SHAPE["field"]=="long" else FIELD_X[1]

def in_hill_gap(x,z,margin=2):
    dx,dz=x-HILL_CENTER[0],z-HILL_CENTER[1]
    for a,w in HILL_GAPS:
        ux,uz=math.sin(math.radians(a)),math.cos(math.radians(a))
        if dx*ux+dz*uz>0 and abs(dx*uz-dz*ux)<w/2+margin: return True
    return False

def hill_height(x,z,r):
    """Height above the field of the hill at radius r (< INNER)."""
    d=INNER-r; top=SHAPE["top"]; kind=SHAPE["hill"]
    ramp=STEP*min(STEPS,int(d)+1)
    if kind=="pit": return -ramp
    if kind=="mesa":
        cliff=SHAPE.get("cliff",3.0)
        h=min(top,cliff+STEP*int(d/2))
        return min(h,ramp) if in_hill_gap(x,z) else h
    if kind=="ziggurat":
        tier,width=SHAPE.get("tier",2.0),SHAPE.get("width",4)
        h=min(top,tier*(int(d/width)+1))
        return min(h,ramp) if in_hill_gap(x,z) else h
    return ramp

# Low bumps on the field (0, 0.5 or 1 stud) and paths, set per map by build() (see LOOK below):
# never near the moat, the field edge, a prop, a lantern or decoration on the ground.
BUMPS={"on":False,"clear":[],"paths":[],"seed":0}

def noise(x,z,scale,seed=0):
    """Smooth value noise in 0..1."""
    def h(i,j):
        n=(i*374761393+j*668265263+seed*1442695041)&0xffffffff
        n=((n^(n>>13))*1274126177)&0xffffffff
        return (n&0xffff)/0xffff
    fx,fz=x/scale,z/scale; i,j=math.floor(fx),math.floor(fz); u,v=fx-i,fz-j
    u,v=u*u*(3-2*u),v*v*(3-2*v)
    a=h(i,j)+(h(i+1,j)-h(i,j))*u; b=h(i,j+1)+(h(i+1,j+1)-h(i,j+1))*u
    return a+(b-a)*v

def on_path(x,z):
    for (ax,az,bx,bz,w) in BUMPS["paths"]:
        dx,dz=bx-ax,bz-az; L=dx*dx+dz*dz
        t=max(0,min(1,((x-ax)*dx+(z-az)*dz)/L)) if L>0 else 0
        if math.hypot(x-(ax+dx*t),z-(az+dz*t))<=w/2: return True
    return False

def bump(x,z):
    if not BUMPS["on"] or on_path(x,z): return 0
    if hill_r(x,z)<OUTER+6 or field_out(x,z)>-6 or z>FIELD_Z[1]-4: return 0
    for (cx,cz,r) in BUMPS["clear"]:
        if (x-cx)**2+(z-cz)**2<r*r: return 0
    n=noise(x,z,26,BUMPS["seed"])
    return STEP*(2 if n>0.78 else (1 if n>0.62 else 0))

# What lies between the hill and the field (set per map by its build function, see ring()):
#   moat   a ditch of water, lava or void (moat_floor), crossed over bridges
#   rim    a wall between radius `from` and `to` of `height` studs (Maan: crater rim, Pool: ice
#          wall), only open at the gaps; the rest of the band is field
#   open   flat field (Spook: the iron fence stands on it)
#   trench a dry ditch (moat_floor) filled up to the field at the gaps (Woestijn)
RING={"kind":"moat","gaps":[]}

def ring(kind,gaps=(),**extra):
    """Sets RING; gaps = [(compass angle, width)] where enemies get across."""
    RING.clear(); RING.update(kind=kind,gaps=list(gaps),**extra)

def in_gap(x,z,margin=0):
    dx,dz=x-HILL_CENTER[0],z-HILL_CENTER[1]
    for a,w in RING["gaps"]:
        ux,uz=math.sin(math.radians(a)),math.cos(math.radians(a))
        if dx*ux+dz*uz>0 and abs(dx*uz-dz*ux)<w/2+margin: return True
    return False

def top_at(x,z,moat_floor):
    r=hill_r(x,z)
    if r>OUTER: return GROUND_Y+bump(x,z)
    if r>INNER:
        kind=RING["kind"]
        if kind=="moat": return moat_floor
        if kind=="trench": return GROUND_Y if in_gap(x,z) else moat_floor
        if kind=="rim" and RING["from"]<=r<=RING["to"] and not in_gap(x,z):
            rough=RING.get("rough",0)
            return GROUND_Y+RING["height"]+STEP*round(noise(x,z,5,9)*rough*2-rough)
        return GROUND_Y
    return GROUND_Y+hill_height(x,z,r)

class Rects:
    """Collects row runs (key, x0, x1, z0, z1) and merges equal runs of consecutive rows."""
    def __init__(self): self.open={}; self.done=[]
    def add(self,key,x0,x1,z0,z1):
        k=(key,x0,x1); r=self.open.get(k)
        if r and abs(r[4]-z0)<1e-6: r[4]=z1
        else:
            if r: self.done.append(r)
            self.open[k]=[key,x0,x1,z0,z1]
    def all(self): return self.done+list(self.open.values())

def ground_grid(moat_floor,colors,bottom=-12):
    """Columns of CELL studs merged along X per row: (name, x0, x1, z, top). `colors(top, x, z)` -> (rgb, material)."""
    rects=Rects()
    ring_walls=Rects()  # a wall round the hill: its own parts on flat ground, so a voxel model can take their place
    def ring_wall(x,z):
        r=hill_r(x,z)
        return RING["kind"]=="rim" and r>INNER and RING["from"]<=r<=RING["to"] and not in_gap(x,z)
    z=FIELD_Z[0]
    while z<FIELD_Z[1]:
        zc=z+CELL/2; x=FIELD_X[0]; run=None
        while x<=FIELD_X[1]:
            if x<FIELD_X[1]:
                xc=x+CELL/2; top=top_at(xc,zc,moat_floor); col=colors(top,xc,zc)
                if BUMPS.get("path_color") and hill_r(xc,zc)>OUTER and on_path(xc,zc): col=BUMPS["path_color"]
                elif top>GROUND_Y+0.01 and hill_r(xc,zc)>OUTER and BUMPS.get("bump_color"): col=BUMPS["bump_color"](top,xc,zc)
                if ring_wall(xc,zc):
                    ring_walls.add((top,tuple(col[0]),col[1]),x,x+CELL,z,z+CELL)
                    top=GROUND_Y; col=colors(top,xc,zc)
                key=(top,tuple(col[0]),col[1])
            else: key=None
            if run and key==run[0]: run[2]=x+CELL
            else:
                if run: rects.add(run[0],run[1],run[2],z,z+CELL)
                run=[key,x,x+CELL] if key else None
            x+=CELL
        z+=CELL
    parts=[]
    for (top,rgb,mat),x0,x1,z0,z1 in rects.all():
        xm,zm=(x0+x1)/2,(z0+z1)/2
        far=min(hill_r(xx,zz) for xx in (x0,x1) for zz in (z0,z1))
        near=max(hill_r(xx,zz) for xx in (x0,x1) for zz in (z0,z1))
        kind="Field" if top>GROUND_Y+0.01 and far>OUTER else "Hill" if (top>GROUND_Y+0.01 or near<INNER) else ("MoatFloor" if top<GROUND_Y-0.01 else "Field")
        parts.append(part(kind,(x1-x0,top-bottom,z1-z0),(xm,(top+bottom)/2,zm),list(rgb),mat))
    for (top,rgb,mat),x0,x1,z0,z1 in ring_walls.all():
        parts.append(part("RingWall",(x1-x0,top-GROUND_Y+0.5,z1-z0),((x0+x1)/2,(top+GROUND_Y-0.5)/2,(z0+z1)/2),list(rgb),mat))
    return parts

def moat_fill(surface,name,color,material,props,cell=CELL,bottom=None):
    """Rows of liquid over the moat band (from the moat floor up to `surface`)."""
    parts=[]
    z=FIELD_Z[0]
    while z<FIELD_Z[1]:
        zc=z+cell/2; dz=zc-HILL_CENTER[1]
        if abs(dz)<OUTER:
            ho=math.sqrt(OUTER**2-dz**2); hi=math.sqrt(INNER**2-dz**2) if abs(dz)<INNER else None
            spans=[(-ho,-hi),(hi,ho)] if hi is not None else [(-ho,ho)]
            for a,b in spans:
                a=math.floor(a/cell)*cell; b=math.ceil(b/cell)*cell
                parts.append(part(name,(b-a,surface-bottom,cell),((a+b)/2+HILL_CENTER[0],(surface+bottom)/2,zc),color,material,dict(props)))
        z+=cell
    return parts

def bridges(angles,deck,deck_mat,rail,rail_mat,moat_floor,models=None,width=None):
    """A bridge per compass angle (0 = the front). `models`: per bridge its own model id
    (StringValue Model, see DefenseMapModelsController); `width` narrower bridges (De Afgrond).
    Sets the gaps of RING."""
    out=[]; decor=[]
    BW=width or BRIDGE_WIDTH
    length=OUTER-INNER+8; mid=(INNER+OUTER)/2
    RING["gaps"]=[(a,BW) for a in angles]
    for i,a in enumerate(angles):
        dx,dz=math.sin(math.radians(a)),math.cos(math.radians(a))
        cx,cz=HILL_CENTER[0]+dx*mid,HILL_CENTER[1]+dz*mid
        inside=[]  # rails and posts: hidden with the bridge block when its model loads
        for s in (-1,1):
            px,pz=cx+dz*s*(BW/2+0.4),cz-dx*s*(BW/2+0.4)
            inside.append(part("Rail",(0.8,1.2,length-6),(px,GROUND_Y+0.85,pz),rail,rail_mat,turn=a))
            for k in (-1,1):
                ex,ez=px+dx*k*(length/2-3),pz+dz*k*(length/2-3)
                inside.append(part("Post",(1.4,2.6,1.4),(ex,GROUND_Y+1.3,ez),rail,rail_mat,turn=a))
            # pillars under the bridge
            decor.append(part(f"Pillar{i+1}",(1.6,abs(moat_floor)+0.5,1.6),(px-dx*0,moat_floor/2,pz),rail,rail_mat,turn=a))
        own=[{"Name":"Model","ClassName":"StringValue","Properties":{"Value":models[i]}}] if models and models[i] else []
        out.append(part(f"Bridge{i+1}",(BW,1,length),(cx,GROUND_Y+0.25-0.5,cz),deck,deck_mat,children=inside+own,turn=a))
    return out,decor

def gaps(angles,width=BRIDGE_WIDTH,model_id=None):
    """Openings in a wall, fence or trench (no bridge): invisible markers in Map.Moat.Bridges for
    EnemyRoute, with an optional model on them (a gate). Sets the gaps of RING."""
    out=[]; length=OUTER-INNER+8; mid=(INNER+OUTER)/2
    RING["gaps"]=[(a,width) for a in angles]
    hidden={"Transparency":1,"CanCollide":False,"CanQuery":False,"CanTouch":False}
    for i,a in enumerate(angles):
        dx,dz=math.sin(math.radians(a)),math.cos(math.radians(a))
        r=RING.get("at",mid)
        own=[{"Name":"Model","ClassName":"StringValue","Properties":{"Value":model_id}}] if model_id else []
        # the marker's centre lies bridgeDepth - 0.5 above the ground, so a model stands on the ground
        out.append(part(f"Gap{i+1}",(width,1,length),(HILL_CENTER[0]+dx*r,GROUND_Y+1.5,HILL_CENTER[1]+dz*r),c(255,80,80),PLASTIC,hidden,own,turn=a))
    return out

def ring_parts(radius,step,make,skip=0):
    """Calls make(x, z, turn, i) every `step` studs along a circle round the hill, except in the gaps
    (plus `skip` studs either side)."""
    out=[]; n=int(2*math.pi*radius/step)
    for i in range(n):
        a=360*(i+0.5)/n
        x,z=HILL_CENTER[0]+math.sin(math.radians(a))*radius,HILL_CENTER[1]+math.cos(math.radians(a))*radius
        if in_gap(x,z,skip): continue
        out+=make(x,z,a,i)
    return out

def prop(model_id,x,z,turn,placeholders,y=None):
    """A marker for a voxel model of Config/DefenseMapModels (its feet at the marker); the blocks
    inside are what you see until the model has loaded, and they keep colliding after."""
    y=GROUND_Y if y is None else y
    return part(model_id,(1,0.2,1),(x,y,z),c(255,80,80),PLASTIC,
                {"Transparency":1,"CanCollide":False,"CanQuery":False,"CanTouch":False},placeholders,turn=turn)

def lanterns(points,post,y_of):
    out=[]
    for i,(x,z) in enumerate(points):
        y=y_of(x,z)
        out.append(model(f"Lantern{i+1}",[
            part("Post",(0.8,7,0.8),(x,y+3.5,z),post,METAL),
            part("LanternGlow",(1.6,1.6,1.6),(x,y+7.4,z),c(255,200,120),NEON,{"CanCollide":False},[light(26,1.6,c(255,200,120))]),
        ]))
    return out

def walls(color,material,height):
    """Invisible walls round the field (the border of build() is what you see); shots pass through."""
    hidden={"Transparency":1,"CanQuery":False,"CastShadow":False}
    x1=field_half_x(); x0=-x1; z0,z1=FIELD_Z; w=x1-x0+8; mz=(z0+z1)/2; d=z1-z0+8
    return model("Walls",[
        part("WallLeft",(4,80,d),(x0-2,40,mz),color,material,hidden),
        part("WallRight",(4,80,d),(x1+2,40,mz),color,material,hidden),
        part("WallBack",(w,80,4),(0,40,z0-2),color,material,hidden),
        part("WallFront",(w,80,4),(0,40,z1+2),color,material,hidden),
    ])

def moat_info(bridge_parts):
    cx,cz=HILL_CENTER
    # Values, not attributes: Rojo's live sync drops attributes.
    values=[{"Name":"Center","ClassName":"Vector3Value","Properties":{"Value":[cx,GROUND_Y,cz]}},
            {"Name":"InnerRadius","ClassName":"NumberValue","Properties":{"Value":INNER}},
            {"Name":"OuterRadius","ClassName":"NumberValue","Properties":{"Value":OUTER}}]
    return folder("Moat",[folder("Bridges",bridge_parts)]+values)

def player_spawn():
    return part("PlayerSpawn",(6,1,6),(0,HILL_TOP+0.5,-4),c(255,255,255),PLASTIC,
                {"Transparency":1,"CanCollide":False,"CanQuery":False,"CanTouch":False},turn=180)

def tone(x,z,colors,seed=0,cell=8,scale=22):
    """One of `colors` per patch of `cell` studs: broad patches with ragged edges, so the ground has depth."""
    n=noise(x//cell*cell,z//cell*cell,scale,seed)*0.75+noise(x//cell*cell,z//cell*cell,6,seed+3)*0.25
    return colors[min(len(colors)-1,max(0,int((n-0.2)/0.6*len(colors))))]

ON_FIELD=lambda x,z: top_at(x,z,-4)
LANTERN_POINTS=[(-18,4),(18,4),(-26,-48),(26,-48),(-60,40),(60,40),(-90,-20),(90,-20)]

# ---------------------------------------------------------------------------------------------
# 1 Neon-vuurtoren: a dark harbour of metal plates with neon lines, a moat of glowing water (slows
# you), one bridge at the front.
def neon():
    PLATES=[c(118,125,146),c(136,143,164),c(154,161,182),c(172,180,200)]; HILLC=c(128,136,160); HILL_EDGE=c(178,188,214); FLOOR=c(20,22,30)
    CYAN=c(14,62,74); PINK=c(70,20,58)  # very dark: Neon material glows hard at night anyway
    def colors(top,x,z):
        if top<GROUND_Y-0.01: return (FLOOR,METAL)
        if top>GROUND_Y+0.01:
            return (HILL_EDGE if int(round((top-GROUND_Y)/STEP))%2==0 else HILLC, METAL)
        return (tone(x,z,PLATES,3), METAL)
    floor=-4
    ground=ground_grid(floor,colors)
    water=moat_fill(-1.2,"Water",c(30,105,140),SMOOTH,dict(GHOST,Transparency=0.3),bottom=floor)  # no Neon: it lit up the whole hill
    br,br_decor=bridges([0],c(70,74,92),METAL,CYAN,NEON,floor)
    decor=[]
    # neon lines on the field, rings round the hill
    for i,x in enumerate((-80,-40,40,80)):
        decor.append(part(f"Line{i}",(0.6,0.06,150),(x,GROUND_Y+0.03,15),CYAN if i%2 else PINK,NEON,GHOST))
    for i,r in enumerate((INNER-0.6,OUTER+0.6)):
        for k in range(36):
            a=math.radians(k*10+5)
            decor.append(part(f"Ring{i}_{k}",(0.6,0.12,2*r*math.sin(math.radians(5))+0.2),
                (HILL_CENTER[0]+math.sin(a)*r,(top_at(HILL_CENTER[0]+math.sin(a)*r,HILL_CENTER[1]+math.cos(a)*r,floor) if i==0 else GROUND_Y)+0.06,HILL_CENTER[1]+math.cos(a)*r),CYAN,NEON,GHOST,turn=k*10+5))
    # the skyline is the border of LOOK (city blocks with neon windows)
    props=[]
    for i,(x,z,t) in enumerate([(-45,70,0),(45,70,180),(-95,-40,90),(92,45,270)]):
        props.append(prop("NeonCrates",x,z,t,[part("Crates",(6,5.5,3.5),(x,GROUND_Y+2.75,z),c(70,74,92),METAL,turn=t)]))
    for i,(x,z,t) in enumerate([(-100,60,60),(100,-60,240)]):
        props.append(prop("NeonSign",x,z,t,[part("SignBoard",(12,6,1),(x,GROUND_Y+11,z),c(40,42,56),METAL,turn=t),
            part("SignLegs",(10,8,1),(x,GROUND_Y+4,z),c(40,42,56),METAL,dict(GHOST,Transparency=1),turn=t)]))
    lh=lighthouse(c(225,228,240),c(40,150,170))
    return [lh,wave_bell(),enemy_spawns(sides=[],rise=0.25,splash=c(80,200,230)),player_spawn(),moat_info(br),folder("Props",props),
        model("Ground",ground),folder("Water",water),
        model("Decor",br_decor+decor),model("Lanterns",lanterns(LANTERN_POINTS,c(50,52,64),ON_FIELD_HILL)),walls(c(30,32,44),METAL,18)]

# ---------------------------------------------------------------------------------------------
# 2 Vulkaanvuurtoren: black basalt, the moat is lava (burns you), two stone bridges.
def volcano():
    BAS=c(104,90,88); BAS_L=c(158,138,128); HILLC=c(140,120,114); ASH=[c(118,102,98),c(138,119,112),c(158,136,126),c(178,156,144)]; FLOOR=c(90,30,15)
    LAVA=c(255,110,30); LAVA_D=c(230,70,20)
    def colors(top,x,z):
        if top<GROUND_Y-0.01: return (FLOOR,CRACKED_LAVA)
        if top>GROUND_Y+0.01: return (HILLC if int(round((top-GROUND_Y)/STEP))%2 else BAS_L, BASALT)
        return (tone(x,z,ASH,5), BASALT)
    floor=-4
    ground=ground_grid(floor,colors)
    lava=moat_fill(-1.5,"Lava",LAVA,NEON,dict(GHOST,Attributes={"Lava":True}),bottom=floor)
    for k in range(0,len(lava),6): lava[k]["Children"]=[light(40,1.2,LAVA)]
    br,br_decor=bridges([-40,40],BAS_L,ROCK,BAS,BASALT,floor)
    decor=[
        part("VolcanoBase",(220,40,120),(0,20,320),BAS,BASALT,GHOST),
        part("VolcanoMiddle",(150,40,90),(0,60,325),BAS,BASALT,GHOST),
        part("VolcanoTop",(90,30,60),(0,95,330),BAS_L,ROCK,GHOST),
        part("Crater",(60,2,40),(0,111,330),LAVA,NEON,GHOST),
        part("LavaFallLeft",(10,90,2),(-20,50,274),LAVA_D,NEON,GHOST),
        part("LavaFallRight",(8,70,2),(28,40,274),LAVA_D,NEON,GHOST),
    ]
    props=[]
    sizes={"LavaRock":(10.5,8.5,9.5),"LavaRockB":(7.5,5.5,6),"Obsidian":(5,8,4)}
    for i,(kind,x,z) in enumerate([("LavaRock",-90,60),("LavaRockB",88,70),("Obsidian",-75,-70),("LavaRock",78,-65),("LavaRockB",30,110),
                                    ("LavaRockB",-35,115),("Obsidian",-105,0),("LavaRock",104,10)]):
        w,h,d=sizes[kind]
        props.append(prop(kind,x,z,i*23,[part("Rock",(w*0.8,h*0.9,d*0.8),(x,GROUND_Y+h*0.45,z),BAS_L,ROCK,turn=i*23)]))
    lh=lighthouse(c(60,55,55),c(200,70,40))
    return [lh,wave_bell(),enemy_spawns(sides=[],rise=0.35,splash=c(255,120,40)),player_spawn(),moat_info(br),folder("Props",props),
        model("Ground",ground),folder("Lava",lava),
        model("Decor",br_decor+decor),model("Lanterns",lanterns(LANTERN_POINTS,c(50,45,45),ON_FIELD_HILL)),walls(BAS,BASALT,18)]

# ---------------------------------------------------------------------------------------------
# 3 Maanbasis: pale dust, the moat is a deep empty trench (low gravity: jump out), two bridges.
def moon():
    DUST=c(150,150,160); DUST_D=c(125,125,135); RIM=c(175,175,185); FLOOR=c(70,70,80)
    GLASSC=c(170,220,255); PANEL=c(220,222,228); EARTH=c(60,120,220)
    def colors(top,x,z):
        if top<GROUND_Y-0.01: return (FLOOR,SLATE)
        if top>GROUND_Y+2 and INNER<hill_r(x,z)<=OUTER: return (DUST_D if noise(x,z,4,5)>0.5 else c(110,110,120), ROCK)  # the crater rim
        if top>GROUND_Y+0.01: return (RIM if int(round((top-GROUND_Y)/STEP))%2 else DUST, SLATE)
        if in_gap(x,z) and INNER<hill_r(x,z)<=OUTER+2: return (c(120,120,130),SLATE)  # the passes
        return (DUST_D if int(z//6)%4==0 else DUST, SLATE)
    floor=-9
    ring("rim",**{"from":INNER,"to":OUTER,"height":4,"rough":1})
    passes=gaps([-70,70],width=12)
    ground=ground_grid(floor,colors,bottom=-14)
    br,br_decor=passes,[]
    decor=[]
    for i,(x,z,r) in enumerate([(-80,60,12),(70,75,9),(-60,-70,8),(85,-55,10),(30,120,7),(-100,10,6)]):
        decor.append(crater(i,x,z,r,RIM,FLOOR))
    props=[]
    for i,(x,z,t) in enumerate([(-95,-60,60),(95,-75,300)]):  # habitats (9 studs round, like the model)
        props.append(prop("MoonDome",x,z,t,[ball("Dome",18,(x,GROUND_Y,z),GLASSC,GLASS,{"Transparency":0.35}),
            cylinder("DomeBase",1,9.5,(x,GROUND_Y+0.5,z),PANEL,METAL)]))
    props.append(prop("MoonDish",22,-48,200,[part("DishPost",(1.2,8,1.2),(22,HILL_TOP+4,-48),PANEL,METAL),
        cylinder("Dish",0.6,4,(22,HILL_TOP+8.4,-48),PANEL,METAL,{"CanCollide":False})],y=HILL_TOP))
    for i,(x,z,t) in enumerate([(-30,95,20),(105,40,130),(-110,-20,250)]):
        props.append(prop("MoonRock",x,z,t,[part("Rock",(7,3.4,5.5),(x,GROUND_Y+1.7,z),DUST_D,SLATE,turn=t)]))
    props.append(prop("Rover",60,100,35,[part("Rover",(8,7,9),(60,GROUND_Y+3.5,100),PANEL,METAL,turn=35)]))
    def earth(i,j,n):
        if noise(i+40,j*2.4,3.4,9)>0.66: return (c(150,158,172),NEON)
        if abs(j)>=n-1: return (c(140,152,164),NEON)
        return (c(44,104,54) if noise(i+20,j+20,3.6,4)>0.5 else (c(30,72,142) if (i+j)%3 else c(24,60,124)),NEON)
    sky=globe("Earth",-120,220,420,62,4.5,earth)
    lh=lighthouse(c(225,225,230),c(120,125,135))
    return [lh,wave_bell(),enemy_spawns(sides=[],rise=0.3,splash=c(190,190,205)),player_spawn(),moat_info(br),folder("Props",props),
        model("Ground",ground),
        model("Decor",br_decor+decor),model("Sky",sky),model("Lanterns",lanterns(LANTERN_POINTS,c(110,115,125),ON_FIELD_HILL)),walls(DUST_D,SLATE,18)]

def box_prop(kind,x,z,turn,size,color,material,solid=True,y=None):
    """A prop with one block of `size` (its feet at the marker) as placeholder and collision."""
    y=GROUND_Y if y is None else y
    props=None if solid else dict(GHOST)
    return prop(kind,x,z,turn,[part(kind+"Block",size,(x,y+size[1]/2,z),color,material,props,turn=turn)],y=y)

def roll_dome(radius,from_z,to_z,glass,rib):
    """Half a tube over the field from flat panes that climb in steps, with a frame of metal beams."""
    out=[]; cell=14; mid=(from_z+to_z)/2; length=to_z-from_z
    top=lambda x: math.floor(math.sqrt(max(0,radius**2-x*x))/cell)*cell
    n=int(radius//cell); rings=[from_z+length*k/4 for k in range(5)]
    pane=dict(GHOST,Transparency=0.72)
    def add(size,pos,k):
        w,h,_=size
        out.append(part(f"Glass{k}",(w,h,length),(pos[0],pos[1],mid),glass if k%2 else [v*0.86 for v in glass],SMOOTH,pane))
        for z in rings: out.append(part(f"Rib{k}",(max(w,2),max(h,2),3),(pos[0],pos[1],z),rib,METAL,GHOST))
    k=0
    for i in range(-n,n):
        x=(i+0.5)*cell; y=top(max(abs(i*cell),abs((i+1)*cell))); k+=1
        add((cell,0.6,0),(x,y),k)
        inner=(i+1)*cell if i<0 else i*cell  # where this pane meets the next one towards the middle
        nxt=top(max(abs((i+1)*cell),abs((i+2)*cell))) if i<0 and i+1<0 else (top(max(abs((i-1)*cell),abs(i*cell))) if i>0 else y)
        if nxt>y:
            k+=1; add((0.6,nxt-y,0),(inner,(y+nxt)/2),k)
            out.append(part("Beam",(1.6,1.6,length),(inner,nxt,mid),rib,METAL,GHOST))
    side=top(n*cell)
    for sx in (-1,1):
        k+=1
        if side>0: add((0.6,side,0),(sx*n*cell,side/2),k)
    return out

def in_rect(x,z,rects):
    return any(x0<=x<=x1 and z0<=z<=z1 for x0,x1,z0,z1 in rects)

# ---------------------------------------------------------------------------------------------
# 4 Poolvuurtoren: snow with slippery ice fields (material Ice), a moat of freezing water (slows
# you), two wooden bridges; igloos, pines, a frozen lake and the wall of a glacier in front.
def polar():
    SNOWC=c(236,242,248); SNOW_D=c(205,215,228); ICEC=c(160,210,236); FLOOR=c(60,110,150)
    ICE_RECTS=[(-34,34,58,90),(-96,-58,-4,40),(58,96,-4,40)]
    def colors(top,x,z):
        if top<GROUND_Y-0.01: return (FLOOR,GLACIER)
        if top>GROUND_Y+2 and INNER<hill_r(x,z)<=OUTER:  # the ice wall
            return ((c(150,205,235),c(190,228,246),c(120,180,220))[int(noise(x,z,3,4)*3)%3], GLACIER)
        if top>GROUND_Y+0.01: return (SNOW_D if int(round((top-GROUND_Y)/STEP))%2 else SNOWC, SNOW)
        if in_rect(x,z,ICE_RECTS): return (ICEC,ICE)
        return (SNOW_D if int(z//8)%3==0 else SNOWC, SNOW)
    floor=-4
    ring("rim",**{"from":INNER+3,"to":OUTER-3,"height":7,"rough":3})
    br=gaps([-50,50],width=12); br_decor=[]
    ground=ground_grid(floor,colors)
    water=[]
    props=[]
    for i,(x,z,t) in enumerate([(-98,-62,40),(98,-58,320)]):
        props.append(prop("Igloo",x,z,t,[ball("Dome",15,(x,GROUND_Y,z),SNOWC,SNOW),part("Tunnel",(4,3.5,4),(x,GROUND_Y+1.75,z),SNOWC,SNOW,turn=t)]))
    for i,(x,z,t) in enumerate([(-40,80,10),(46,84,200),(-108,66,90),(112,70,30)]):
        props.append(box_prop("IceSpike",x,z,t,(4,10,4),ICEC,GLACIER))
    for i,(x,z) in enumerate([(-112,-30),(-104,10),(110,-20),(106,20),(-60,-88),(60,-90),(-20,-92),(25,-90)]):
        props.append(box_prop("SnowPine",x,z,i*37,(2,12,2),c(46,90,66),WOOD))
    for i,(x,z,t) in enumerate([(-80,200,20),(50,230,140),(120,180,260)]):
        props.append(box_prop("Iceberg",x,z,t,(50,50,34),ICEC,GLACIER,solid=False,y=GROUND_Y-2))
    lh=lighthouse(c(235,238,242),c(190,40,45))
    return [lh,wave_bell(),enemy_spawns(sides=[],rise=0.3,splash=c(210,240,255)),player_spawn(),moat_info(br),folder("Props",props),
        model("Ground",ground),folder("Water",water),
        model("Decor",br_decor),model("Lanterns",lanterns(LANTERN_POINTS,c(70,74,84),ON_FIELD_HILL)),walls(c(170,205,230),GLACIER,16)]

# ---------------------------------------------------------------------------------------------
# 5 Onderwaterkoepel: the sea floor under a glass dome; the moat is a deep trench of water (slows),
# leaking pools on the field slow too (Map.Water), three metal bridges; coral, kelp and clams.
def underwater():
    SANDC=c(180,160,120); SAND_D=c(150,132,100); REEF=c(90,82,96); REEF_L=c(120,108,124); FLOOR=c(40,50,70)
    def colors(top,x,z):
        if top<GROUND_Y-0.01: return (FLOOR,ROCK)
        if top>GROUND_Y+0.01: return (REEF if int(round((top-GROUND_Y)/STEP))%2 else REEF_L, ROCK)
        return (SAND_D if int(z//6)%4==0 else SANDC, SAND)
    floor=-8
    ground=ground_grid(floor,colors)
    water=moat_fill(-1.0,"Water",c(40,120,170),SMOOTH,dict(GHOST,Transparency=0.35),bottom=floor)
    for i,(w,d,x,z) in enumerate([(30,30,-90,60),(30,30,90,60)]):
        water.append(part("Shallows",(w,0.6,d),(x,GROUND_Y+0.1,z),c(60,150,200),SMOOTH,dict(GHOST,Transparency=0.35,Attributes={"SlowWater":True})))
    br,br_decor=bridges([-60,0,60],c(62,90,102),METAL,c(176,138,58),METAL,floor)
    props=[]
    for i,(x,z) in enumerate([(-70,20),(72,15),(-45,-70),(60,-72),(-100,110),(105,115),(-30,88),(34,90)]):
        props.append(box_prop("Coral" if i%2 else "CoralB",x,z,i*41,(3,7,3),c(224,96,138),SMOOTH))
    for i,(x,z) in enumerate([(-108,-10),(-104,30),(108,-6),(104,32),(-80,-88),(82,-86)]):
        props.append(box_prop("Kelp",x,z,i*53,(3,14,2),c(62,138,74),SMOOTH,solid=False))
    for i,(x,z,t) in enumerate([(-112,80,60),(112,82,300)]):
        props.append(box_prop("Clam",x,z,t,(8,3,7),c(200,168,200),SMOOTH))
    WHALE=c(40,60,80); BELLY=c(96,118,134); wx,wy,wz=-210,110,120
    whale=[model("Whale",[part("Whale",size,(wx+x,wy+y,wz+z),color,SMOOTH,GHOST,turn=turn) for size,(x,y,z),color,turn in [
        ((26,22,46),(0,0,4),WHALE,0),((30,15,34),(0,1,8),WHALE,0),((22,24,26),(0,1,6),WHALE,0),((20,16,20),(0,-1,34),WHALE,0),((22,6,38),(0,-10,18),BELLY,0),
        ((16,5,14),(0,-8,42),BELLY,0),((18,14,18),(0,1,-26),WHALE,0),((11,9,16),(0,2,-42),WHALE,0),((6,5,12),(0,3,-54),WHALE,0),
        ((18,3,8),(-10,4,-62),WHALE,25),((18,3,8),(10,4,-62),WHALE,-25),((20,3,9),(-20,-7,18),WHALE,30),((20,3,9),(20,-7,18),WHALE,-30),((3,7,8),(0,14,-8),WHALE,0),
        ((1,2,2),(-13.4,1,30),c(230,240,245),0),((1,2,2),(13.4,1,30),c(230,240,245),0)]])]
    lh=lighthouse(c(200,215,215),c(40,130,140))
    return [lh,wave_bell(),enemy_spawns(sides=[],rise=0.35,splash=c(215,195,150)),player_spawn(),moat_info(br),folder("Props",props),
        model("Ground",ground),folder("Water",water),
        model("Decor",br_decor+whale),model("Dome",roll_dome(FIELD_X[1]+20,FIELD_Z[0]+1,FIELD_Z[1]+60,c(120,200,230),c(60,80,90))),
        model("Lanterns",lanterns(LANTERN_POINTS,c(62,90,102),ON_FIELD_HILL)),walls(REEF,ROCK,10)]

# ---------------------------------------------------------------------------------------------
# 6 Woestijnvuurtoren: sand and sandstone, the moat is quicksand (slows), three stone bridges;
# obelisks, ruins, an oasis with palms and pyramids far away. Sandstorms: DefenseLocations.
def desert():
    SANDC=c(222,196,140); SAND_D=c(200,172,118); STONE=c(210,180,122); STONE_D=c(166,138,86); QUICK=c(170,130,80)
    def colors(top,x,z):
        if top<GROUND_Y-0.01: return (c(176,150,104),SAND)  # the trench floor
        if top>GROUND_Y+0.01: return (STONE if int(round((top-GROUND_Y)/STEP))%2 else STONE_D, SANDSTONE)
        return (SAND_D if int(z//7)%4==0 else SANDC, SAND)
    floor=-3
    ring("trench")
    br=gaps([-80,0,80],width=12)
    ground=ground_grid(floor,colors)
    water=[]
    BAG=c(186,160,110); BAG_D=c(160,136,92)
    def bags(x,z,a,i):
        y0=top_at(x,z,floor) if hill_r(x,z)<INNER else GROUND_Y  # on the edge of the mesa
        return [part("Sandbags",(2.2,1.1,1.2),(x,y0+0.55,z),BAG if i%2 else BAG_D,SAND,turn=a+90),
                part("Sandbags",(2.2,1.0,1.2),(x,y0+1.55,z),BAG_D if i%2 else BAG,SAND,turn=a+90)] if i%3 else \
               [part("Sandbags",(2.2,1.1,1.2),(x,y0+0.55,z),BAG,SAND,turn=a+90)]
    br_decor=ring_parts(OUTER+1,2.2,bags,skip=1)+ring_parts(INNER-0.6,2.2,bags,skip=1)
    for i,(a,w) in enumerate(RING["gaps"]):  # wooden steps down into the trench at both sides of each entrance
        for s_ in (-1,1):
            ox,oz=math.sin(math.radians(a)),math.cos(math.radians(a)); px,pz=oz*s_,-ox*s_
            r=(INNER+OUTER)/2; x=HILL_CENTER[0]+ox*r+px*(w/2+0.6); z=HILL_CENTER[1]+oz*r+pz*(w/2+0.6)
            br_decor.append(part("TrenchPlank",(0.6,abs(floor)+GROUND_Y,OUTER-INNER),(x,(floor+GROUND_Y)/2,z),c(120,90,60),WOOD,turn=a))
    props=[]
    for i,(x,z) in enumerate([(-28,80),(28,80),(-75,-5),(75,-8)]):
        props.append(box_prop("Obelisk",x,z,0,(4,20,4),STONE,SANDSTONE))
    for i,(x,z) in enumerate([(-45,55),(45,58),(-100,40),(98,48)]):
        props.append(box_prop("Column",x,z,i*67,(6,9,6),STONE,SANDSTONE))
    oasis=[part("Shallows",(28,0.2,20),(88,GROUND_Y+0.05,-62),c(50,140,155),SMOOTH,GHOST)]
    for i,(x,z) in enumerate([(72,-70),(104,-55),(92,-80),(100,-38),(-96,-70)]):
        props.append(box_prop("Palm",x,z,i*71,(1.6,13,1.6),c(138,106,64),WOOD))
    for i,(x,z,t) in enumerate([(0,320,0),(-170,270,30),(165,280,-20)]):
        layers=[part(f"Layer{k+1}",(110-k*20,10,110-k*20),(x,GROUND_Y+5+k*10,z),STONE if k%2 else STONE_D,SANDSTONE,dict(GHOST),turn=t) for k in range(6)]
        props.append(prop("Pyramid",x,z,t,layers))
    lh=lighthouse(c(215,190,140),c(50,130,140))
    return [lh,wave_bell(),enemy_spawns(sides=[],rise=0.35,splash=c(230,200,140)),player_spawn(),moat_info(br),folder("Props",props),
        model("Ground",ground),folder("Water",water),
        model("Decor",br_decor+oasis),model("Lanterns",lanterns(LANTERN_POINTS,STONE_D,ON_FIELD_HILL)),walls(STONE_D,SANDSTONE,16)]

# ---------------------------------------------------------------------------------------------
# 7 Spookvuurtoren: a dark graveyard (everyone has a flashlight), the moat is black swamp water
# (slows) with mist, three rotten bridges; rows of graves, a crypt, dead trees and pumpkins.
def ghost():
    GRASS_=[c(70,88,64),c(84,104,74),c(98,120,84),c(108,112,84)]; HILLC=c(116,120,124); HILL_D=c(94,98,104); FLOOR=c(20,24,22)
    MIST=c(140,200,170)
    def colors(top,x,z):
        if top<GROUND_Y-0.01: return (FLOOR,GROUND)
        if top>GROUND_Y+0.01: return (HILLC if int(round((top-GROUND_Y)/STEP))%2 else HILL_D, SLATE)

        return (tone(x,z,GRASS_,19), GRASS)
    floor=-4
    ring("open",at=47)
    br=gaps([-60,60],width=10,model_id="GraveGate")
    ground=ground_grid(floor,colors)
    water=[]
    mist=[part(f"Mist{k}",(14,0.6,14),(HILL_CENTER[0]+math.sin(math.radians(k*30))*46,GROUND_Y+0.4,HILL_CENTER[1]+math.cos(math.radians(k*30))*46),
               MIST,NEON,dict(GHOST,Transparency=0.94),turn=k*30) for k in range(12)]
    IRON=c(30,30,34)
    def railing(x,z,a,i):
        out=[part("FenceBar",(0.3,5.5 if i%4 else 6.5,0.3),(x,GROUND_Y+(2.75 if i%4 else 3.25),z),IRON,METAL,GHOST)]
        if i%2==0:
            out.append(part("FenceRail",(1.8,0.25,0.25),(x,GROUND_Y+4.6,z),IRON,METAL,GHOST,turn=a+90))
            out.append(part("FenceRail",(1.8,0.25,0.25),(x,GROUND_Y+1.2,z),IRON,METAL,GHOST,turn=a+90))
        return out
    def block(x,z,a,i):  # what you bump into: invisible, shots pass through
        return [part("FenceWall",(3.2,7,0.6),(x,GROUND_Y+3.5,z),IRON,METAL,{"Transparency":1,"CanQuery":False,"CastShadow":False},turn=a+90)]
    br_decor=ring_parts(47,0.9,railing,skip=0.2)+ring_parts(47,3,block,skip=0.4)
    props=[]
    n=0
    for z in (60,74,88):
        for x in (-92,-76,-60,-44,-28,28,44,60,76,92):
            n+=1
            props.append(box_prop("TombCross" if n%3==0 else "Tombstone",x+(n*7%5)-2,z,(n*13)%11-5,(3,4.5,1),c(110,114,118),SLATE))
    props.append(box_prop("Crypt",-90,-62,90,(25,15,19),c(70,74,78),SLATE))
    for i,(x,z) in enumerate([(-108,20),(106,8),(82,-70),(-40,-90),(112,70),(-112,76)]):
        props.append(box_prop("DeadTree",x,z,i*61,(2,14,2),c(94,80,70),WOOD))
    for i,(x,z) in enumerate([(-20,96),(18,92),(-104,-30),(100,-40),(70,30)]):
        props.append(box_prop("Pumpkin",x,z,i*47+180,(4,4,4),c(210,112,30),SMOOTH))
    moon=globe("PaleMoon",180,320,800,90,7,lambda i,j,n: (c(178,190,172) if noise(i+30,j+30,2.6,3)>0.62 else (c(220,230,210) if (i*3+j)%4 else c(208,219,199)),NEON))
    lh=lighthouse(c(95,100,105),c(45,70,65))
    return [lh,wave_bell(),enemy_spawns(sides=[],rise=0.3,splash=c(120,255,190)),player_spawn(),moat_info(br),folder("Props",props),
        model("Ground",ground),folder("Water",water),
        model("Decor",br_decor+mist),model("Sky",moon),model("Lanterns",lanterns([(-22,-6),(22,-6)],c(40,40,44),ON_FIELD_HILL)),walls(c(48,50,54),SLATE,14)]

# ---------------------------------------------------------------------------------------------
# 8 Jungletempel: a clearing in the jungle, the moat is a poison swamp (Map.PoisonClouds: hurts
# players), three bridges (one at the back); big trees, totems, ferns, and the temple far away.
def jungle():
    FLOORS=[c(74,108,54),c(88,126,62),c(102,142,70),c(112,134,72)]; HILLC=c(138,138,110); HILL_D=c(100,104,78); POISON=c(140,230,60)
    def colors(top,x,z):
        if top<GROUND_Y-0.01: return (c(50,60,30),MUD)
        if top>GROUND_Y+0.01: return (HILLC if int(round((top-GROUND_Y)/STEP))%2 else HILL_D, COBBLE)
        return (tone(x,z,FLOORS,23), GRASS)
    floor=-4
    ground=ground_grid(floor,colors)
    poison=moat_fill(-1.2,"Poison",POISON,NEON,dict(GHOST,Transparency=0.45),bottom=floor)
    for k in range(0,len(poison),8): poison[k]["Children"]=[light(26,0.6,POISON)]
    br,br_decor=bridges([-30,65],c(106,74,46),WOOD,c(176,148,102),WOOD,floor,models=["LogBridge","RopeBridge"])
    props=[]
    for i,(x,z) in enumerate([(-100,10),(102,15),(-80,-75),(82,-78),(-108,80),(110,84),(-60,72),(62,70)]):
        props.append(prop("JungleTree",x,z,i*41,[part("Trunk",(4,30,4),(x,GROUND_Y+15,z),c(106,74,46),WOOD,turn=i*41),
            part("Crown",(22,8,22),(x,GROUND_Y+32,z),c(58,122,50),GRASS,dict(GHOST),turn=i*41)]))
    for i,(x,z) in enumerate([(-32,72),(32,72),(-75,-20),(75,-22)]):
        props.append(box_prop("Totem",x,z,0,(5,13,4),c(138,138,110),COBBLE))
    for i,(x,z) in enumerate([(-20,86),(22,84),(-92,40),(90,44),(-48,-88),(50,-90),(0,70),(-110,-40),(108,-44)]):
        props.append(box_prop("Fern",x,z,i*29,(6,2,6),c(94,162,68),GRASS,solid=False))
    for i,(x,z) in enumerate([(-70,40),(68,42),(-30,-92)]):
        props.append(box_prop("MossRock",x,z,i*73,(6.5,3.5,5),HILLC,COBBLE))
    temple=[part(f"Step{k+1}",(144-k*20,12,100-k*14),(0,GROUND_Y+6+k*12,250),HILLC if k%2 else HILL_D,COBBLE,dict(GHOST)) for k in range(6)]
    props.append(prop("TempleBack",0,250,180,temple))
    lh=lighthouse(c(135,140,110),c(70,120,60))
    return [lh,wave_bell(),enemy_spawns(sides=[],rise=0.3,splash=c(95,75,50)),player_spawn(),moat_info(br),folder("Props",props),
        model("Ground",ground),
        folder("PoisonClouds",poison),
        model("Decor",br_decor),model("Lanterns",lanterns(LANTERN_POINTS,c(106,74,46),ON_FIELD_HILL)),walls(HILL_D,COBBLE,18)]

# ---------------------------------------------------------------------------------------------
# 9 Wolkeneiland: a marble island above the clouds (lightning: DefenseLocations storm), the moat is
# thick cloud (slows), four marble bridges; columns, arches, and islets floating in the sky.
def clouds():
    GRASSC=c(112,190,92); GRASS_D=c(96,170,80); MARBLE=c(238,234,228); MARBLE_S=c(200,194,186); CLOUD=c(240,244,250)
    def colors(top,x,z):
        if top<GROUND_Y-0.01: return (c(190,200,215),SMOOTH)
        if top>GROUND_Y+0.01: return (MARBLE if int(round((top-GROUND_Y)/STEP))%2 else MARBLE_S, MARBLE_MAT)
        return (GRASS_D if int(z//6)%3==0 else GRASSC, GRASS)
    floor=-4
    ground=ground_grid(floor,colors)
    water=moat_fill(-1.0,"Water",CLOUD,SMOOTH,dict(GHOST,Transparency=0.2),bottom=floor)
    br,br_decor=bridges([0,-120,120],MARBLE,MARBLE_MAT,c(216,174,64),METAL,floor)
    props=[]
    for i,(x,z,broken) in enumerate([(-36,48,0),(36,48,0),(-36,78,1),(36,78,0),(-70,100,1),(70,100,0),(-78,-15,0),(78,-20,1),(-100,40,1),(100,45,0)]):
        kind="MarbleColumnB" if broken else "MarbleColumn"
        props.append(box_prop(kind,x,z,i*31,(3.5,13 if not broken else 8,3.5),MARBLE,MARBLE_MAT))
    for i,(x,z,t) in enumerate([(0,90,0),(-90,-70,60),(92,-66,-60)]):
        props.append(prop("MarbleArch",x,z,t,[part("ArchLeft",(2.5,11,2),(x-math.cos(math.radians(t))*6.5,GROUND_Y+5.5,z+math.sin(math.radians(t))*6.5),MARBLE,MARBLE_MAT,turn=t),
            part("ArchRight",(2.5,11,2),(x+math.cos(math.radians(t))*6.5,GROUND_Y+5.5,z-math.sin(math.radians(t))*6.5),MARBLE,MARBLE_MAT,turn=t)]))
    for i,(x,y,z,t) in enumerate([(-200,-30,60,20),(205,-20,110,100),(-60,-40,230,0),(80,-30,260,60),(-150,30,280,140),(0,-40,-180,0),(215,40,-40,80)]):
        props.append(box_prop("CloudPuff",x,z,t,(90,30,46),CLOUD,SMOOTH,solid=False,y=y))
    for i,(x,y,z,t) in enumerate([(-170,60,170,0),(160,75,210,90),(30,105,320,40)]):
        props.append(box_prop("FloatingIslet",x,z,t,(40,40,40),c(150,145,135),SLATE,solid=False,y=y))
    # enemies fall out of little clouds over the edge of the island
    front=[(-60,80),(0,84),(60,80)]; sides=[(-108,30),(108,30),(-95,70),(95,70)]
    puffs=[]
    for i,(x,z) in enumerate(front+sides):
        puffs.append(cloud(f"SpawnCloud{i+1}",x,GROUND_Y+46,z,20,9,13,c(238,241,250),seed=i,props={"Transparency":0.08}))
    cloud_floor=[]
    for i in range(46):  # a sea of clouds far below the island
        a=i*137.5; r=60+(i*53)%230
        x,z=math.sin(math.radians(a))*r,math.cos(math.radians(a))*r-10
        d=40+(i*29)%45
        cloud_floor.append(cloud(f"CloudBank{i+1}",x,-95-(i*17)%30,z,d*1.3,d*0.75,d*(0.8+(i%4)*0.12),c(232,237,247) if i%3 else c(214,223,237),seed=50+i))
    lh=lighthouse(c(235,235,245),c(90,130,215))
    return [lh,wave_bell(),enemy_spawns(front,sides,drop=44),player_spawn(),moat_info(br),folder("Props",props),
        model("Ground",ground+island_rim(GRASSC,c(122,92,62),c(150,145,135),c(118,112,104))),folder("Water",water),
        model("Decor",br_decor+puffs+cloud_floor),model("Lanterns",lanterns(LANTERN_POINTS,MARBLE_S,ON_FIELD_HILL)),walls(CLOUD,SMOOTH,9)]

# ---------------------------------------------------------------------------------------------
# 10 De Afgrond: black stone with glowing cracks (dark, ghosts: DefenseLocations), the moat is a rift
# of void energy (Map.Lava: hurts), four stone bridges; crystals, spires and torn rocks in the air.
def abyss():
    VOID=c(96,82,124); VOID_D=c(58,50,76); VOID_L=c(126,110,158); FLOORS=[c(76,65,100),c(90,77,117),c(105,90,135),c(120,103,152)]; RIFT=c(180,90,255)
    def colors(top,x,z):
        if top<GROUND_Y-0.01: return (c(60,20,90),NEON)
        if top>GROUND_Y+0.01: return (VOID if int(round((top-GROUND_Y)/STEP))%2 else VOID_L, BASALT)
        return (tone(x,z,FLOORS,37), SLATE)
    floor=-5
    ground=ground_grid(floor,colors)
    rift=moat_fill(-1.8,"Lava",RIFT,NEON,dict(GHOST,Transparency=0.4),bottom=floor)
    for k in range(0,len(rift),8): rift[k]["Children"]=[light(30,0.8,RIFT)]
    br,br_decor=bridges([-30,30],VOID_L,BASALT,VOID_D,BASALT,floor,models=["VoidPath","VoidPath"],width=5)
    props=[]
    for i,(x,z) in enumerate([(-60,40),(62,48),(-95,90),(98,95),(-65,-62),(70,-65),(-30,95),(30,92)]):
        props.append(box_prop("Crystal" if i%2 else "CrystalB",x,z,i*43,(4,7,3),RIFT,NEON))
    for i,(x,z) in enumerate([(-100,40),(102,30),(-40,85),(42,80),(-110,-60),(108,-58)]):
        props.append(box_prop("Spire",x,z,i*57,(4.5,19,4.5),VOID,BASALT))
    for i,(x,y,z,t) in enumerate([(-150,95,190,0),(140,85,170,90),(20,120,260,30)]):
        props.append(box_prop("TornRock",x,z,t,(46,40,46),VOID,BASALT,solid=False,y=y))
    sky=[part("Rift",(10,150,2),(0,110,420),RIFT,NEON,GHOST),part("RiftLeft",(5,90,2),(-9,100,421),c(255,60,90),NEON,GHOST),
         part("RiftRight",(5,100,2),(9,125,421),c(255,60,90),NEON,GHOST)]
    # enemies fall out of the rifts of HOLES (they appear in the rift and drop to the ground)
    lh=lighthouse(c(50,45,60),c(120,50,190))
    return [lh,wave_bell(),enemy_spawns([],[],drop=14),player_spawn(),moat_info(br),folder("Props",props),
        model("Ground",ground),folder("Lava",rift),
        model("Decor",br_decor),model("Sky",sky),model("Lanterns",lanterns([(-22,-6),(22,-6)],VOID_D,ON_FIELD_HILL)),walls(VOID_D,BASALT,20)]

def island_inside(x,z):
    """How far (studs) a point lies inside the floating island (negative = outside): the field
    rectangle plus a ragged fringe of 3-15 studs."""
    d=min(x-FIELD_X[0],FIELD_X[1]-x,z-FIELD_Z[0],FIELD_Z[1]-z)
    return d+3+12*noise(x,z,14,31)

def island_rim(grass,dirt,rock,rock_d):
    """Wolkeneiland: the ragged grass edge round the field and the rocky underside, narrowing in
    layers down to a point (it floats above the clouds)."""
    out=[]; cell=6
    top=Rects()
    for zc in range(FIELD_Z[0]-18,FIELD_Z[1]+18,cell):
        run=None
        for xc in range(FIELD_X[0]-18,FIELD_X[1]+18+cell,cell):
            x,z=xc+cell/2,zc+cell/2
            inside_rect=FIELD_X[0]<=xc and xc+cell<=FIELD_X[1] and FIELD_Z[0]<=zc and zc+cell<=FIELD_Z[1]
            key="g" if xc<FIELD_X[1]+18 and not inside_rect and island_inside(x,z)>0 else None
            if run and key==run[0]: run[2]=xc+cell
            else:
                if run: top.add(run[0],run[1],run[2],zc,zc+cell)
                run=[key,xc,xc+cell] if key else None
    for _,x0,x1,z0,z1 in top.all():
        out.append(part("IslandEdge",(x1-x0,1,z1-z0),((x0+x1)/2,GROUND_Y-0.5,(z0+z1)/2),grass,GRASS,{"CastShadow":False}))
        out.append(part("IslandEdgeDirt",(x1-x0,11,z1-z0),((x0+x1)/2,GROUND_Y-6.5,(z0+z1)/2),dirt,GROUND,GHOST))
    # underside: layers of 7 studs, each one ~13 studs smaller all round
    cell=12; y=-12; layer=0
    while True:
        shrink=layer*10
        rects=Rects(); count=0
        for zc in range(FIELD_Z[0]-16,FIELD_Z[1]+16,cell):
            run=None
            for xc in range(FIELD_X[0]-16,FIELD_X[1]+16+cell,cell):
                x,z=xc+cell/2,zc+cell/2
                key=None
                if xc<FIELD_X[1]+16 and island_inside(x,z)-shrink*(0.85+0.3*noise(x,z,9,layer))>0:
                    key=tuple(rock if layer%2 else rock_d)
                if run and key==run[0]: run[2]=xc+cell
                else:
                    if run: rects.add(run[0],run[1],run[2],zc,zc+cell); count+=1
                    run=[key,xc,xc+cell] if key else None
        if count==0: break
        for rgb,x0,x1,z0,z1 in rects.all():
            out.append(part("Underside",(x1-x0,7,z1-z0),((x0+x1)/2,y-3.5,(z0+z1)/2),list(rgb),SLATE,GHOST))
        y-=7; layer+=1
    return out

def fence_pieces():
    """(x, z, turn, length) of each piece of the graveyard fence: just inside the edge of the field,
    along the cut corners of an octagon too."""
    x0,x1=FIELD_X[0]+3,FIELD_X[1]-3; z0,z1=FIELD_Z[0]+3,FIELD_Z[1]-0.5
    cut=SHAPE.get("cut",70)+6 if SHAPE["field"]=="octagon" else 0
    line=[(x0,z1),(x0,z0+cut),(x0+cut,z0),(x1-cut,z0),(x1,z0+cut),(x1,z1),(x0,z1)]; out=[]
    for (ax,az),(bx,bz) in zip(line,line[1:]):
        L=math.hypot(bx-ax,bz-az); n=round(L/12)
        for k in range(n):
            t=(k+0.5)/n; out.append((ax+(bx-ax)*t,az+(bz-az)*t,math.degrees(math.atan2(az-bz,bx-ax))%180,L/n))
    return out

def fence():
    """An iron graveyard fence round the field: one model per piece, its first part in the middle."""
    out=[]; iron=c(30,30,34)
    for x,z,turn,L in fence_pieces():
        ux,uz=math.cos(math.radians(turn)),-math.sin(math.radians(turn))
        out.append(model("FencePiece",[part("FenceRail",(L,0.3,0.3),(x,GROUND_Y+y,z),iron,METAL,GHOST,turn=turn) for y in (3.4,1.2)]+
            [part("FencePost",(0.4,4,0.4),(x+ux*q*4,GROUND_Y+2,z+uz*q*4),iron,METAL,GHOST,turn=turn) for q in (-1,0,1)]))
    return out

def ON_FIELD_HILL(x,z):
    t=top_at(x,z,-4)
    return t if (t>=GROUND_Y or hill_r(x,z)<INNER) else GROUND_Y

# ---------------------------------------------------------------------------------------------
# The border round the field: instead of flat walls, a themed rim of voxel columns (cells of BCELL)
# that rises away from the field (sides and back); in front lies the land of LAND.
# Invisible walls (walls()) keep everyone on the field. LOOK per map: field bumps, path colour and
# the border: "terrain" (noisy slopes in coloured layers) or "blocks" (a city of blocks).
BCELL=6
BORDER_X=(FIELD_X[1],FIELD_X[1]+52); BORDER_BACK=(FIELD_Z[0],FIELD_Z[0]-54); BORDER_FRONT=FIELD_Z[1]+118

def border_height(x,z,look):
    d=max(field_out(x,z),0)
    closed=look.get("closed")
    if closed: d=max(d,z-FIELD_Z[1]-2)  # a pit: the wall runs round the front too
    front=z>FIELD_Z[1] and not closed
    if d<=0 and not front: return None
    flat=look.get("terrace")                                               # (x, z, radius, height): a flat spot, for the pool of the waterfall
    if flat and math.hypot(x-flat[0],z-flat[1])<flat[2]: return flat[3]
    rise,top_h,rough=look.get("rise",0.55),look.get("height",22),look.get("rough",8)
    n=noise(x,z,look.get("scale",18),look.get("seed",1))
    low=look.get("low",0.55)
    h=min(top_h,rise*d+2)*(low+(1-low)*n)+rough*noise(x,z,7,look.get("seed",1)+5)
    q=look.get("quant",2.0)
    if front:  # the land in front, running up into the border at the sides
        f=z-FIELD_Z[1]; side=field_out(x,z)
        land=LAND[look["land"]](x,z,f)
        if side>0: land=max(land,h*min(1,side/20))
        return round(land/STEP)*STEP if land<4 else round(land/q)*q
    return max(q,round(h/q)*q)

# What lies in front of the field instead of a sea: height at (x, z), `f` studs from the edge.
# Flat ground first (GROUND_Y), land in the middle, and at the end a ridge that closes the view.
# Below 0 = a pool or a chasm (look["low_color"]). The models on it: LAND_PROPS.
def ease(v,a,b):
    t=max(0,min(1,(v-a)/(b-a))); return t*t*(3-2*t)

def land_lava(x,z,f):
    n=noise(x,z,17,51)
    if 8<f<74 and n>0.64: return -1.0                                    # lava pools
    return GROUND_Y+ease(f,6,20)*max(0,(0.62-n))*7+ease(f,58,104)*(22+9*noise(x,z,15,52))

MOON_CRATERS=[(-120,44,24),(-40,30,14),(38,52,28),(122,36,20),(-165,86,18),(96,88,16),(-30,84,15)]
def land_craters(x,z,f):
    h=GROUND_Y+ease(f,8,24)*2*noise(x,z,13,53)+ease(f,66,110)*(16+8*noise(x,z,14,54))
    for cx,cf,r in MOON_CRATERS:
        d=math.hypot(x-cx,f-cf)
        if d<r-3: return -4.0 if d<r-7 else -2.0
        if d<r+7: h=max(h,GROUND_Y+3.5*(1-abs(d-r)/7)+1.5*noise(x,z,5,55))
    return h

def land_glacier(x,z,f):
    wall=40+18*noise(x,0,34,56)+5*noise(x,0,9,57)                        # a frozen lake, then the ice wall
    if f<wall: return GROUND_Y+(1.0 if f>10 and noise(x,z,15,58)>0.68 else 0)
    if noise(x+z*0.35,0,8,59)>0.74 and f<wall+30: return 3.0             # crevasses
    return 20+12*noise(x,z,22,60)+ease(f,wall,wall+46)*8

def land_reef(x,z,f):
    edge=34+9*noise(x,0,25,61); far=edge+26+9*noise(x,0,21,62)
    if f<edge: return GROUND_Y+ease(f,6,18)*max(0,noise(x,z,11,63)-0.4)*8
    if f<far: return -9.0                                                # the chasm
    return 7+ease(f,far,far+30)*(12+9*noise(x,z,13,64))

def land_dunes(x,z,f):
    bend=14*math.sin(x/47)+7*math.sin(x/19+1)
    wave_=(math.sin((f+bend)/9.5)+1)/2                                   # ridges across the view
    return GROUND_Y+ease(f,4,30)*(1+wave_**1.5*7*(0.5+noise(x,z,40,65)))+ease(f,60,110)*(12+5*noise(x,z,30,66))

def land_graves(x,z,f):
    return GROUND_Y+ease(f,20,64)*(4+3*noise(x,z,20,67))+ease(f,62,108)*(13+8*noise(x,z,17,68))

def land_jungle(x,z,f):
    return GROUND_Y+ease(f,4,16)*(1+3*noise(x,z,12,69))+ease(f,24,70)*(15+13*noise(x,z,16,70))

LAND={"lava":land_lava,"craters":land_craters,"glacier":land_glacier,"reef":land_reef,"dunes":land_dunes,
      "graves":land_graves,"jungle":land_jungle}

# The models in front of the field: (model, x, studs from the edge, turn). Set DefenseH and a few of the
# other sets. They stand outside the walls: no collision, and nothing shows until the model has loaded.
def rows(kinds,xs,fs,turn=0,jitter=3):
    out=[]
    for i,f in enumerate(fs):
        for k,x in enumerate(xs):
            n=(i*7+k*13)%11
            out.append((kinds[(i*3+k)%len(kinds)],x+n%jitter-1,f+n%2,turn+n-5))
    return out
LAND_PROPS={
    "NeonLighthouse":[("MetroTrack",x,13,0) for x in range(-204,205,24)]+[("MetroStation",0,27,0),("MetroTunnel",-202,13,0),("MetroTunnel",202,13,0)],
    "VolcanoLighthouse":[("LavaCone",-78,34,0),("LavaCone",64,46,70),("LavaCone",150,30,140),("LavaCone",-160,48,200),
        ("BasaltColumns",-30,20,0),("BasaltColumns",28,24,90),("BasaltColumns",110,18,40),("BasaltColumns",-120,20,160),("BasaltColumns",0,62,30),
        ("CharredTree",-52,14,0),("CharredTree",46,12,80),("CharredTree",88,32,150),("CharredTree",-100,40,220),("CharredTree",-8,38,300)],
    "MoonBase":[("SatelliteWreck",-84,26,30),("SatelliteWreck",150,58,200),("MoonArch",0,70,0),("MoonArch",-120,74,30),
        ("MoonRock",-10,16,20),("MoonRock",76,20,130),("MoonRock",-64,56,250),("MoonRock",92,62,40),("MoonAntenna",-150,20,0)],
    "PolarLighthouse":[("FrozenShip",44,30,20),("GlacierTooth",-40,48,0),("GlacierTooth",100,46,60),("GlacierTooth",-104,48,120),("GlacierTooth",-6,54,200),
        ("GlacierTooth",146,42,250),("IceSpike",-70,44,0),("IceSpike",14,46,40),("IceSpike",78,48,100),("IceSpike",-136,18,170),("Igloo",-150,14,160)],
    "UnderwaterDome":[("SubmarineWreck",-46,22,25),("GiantCoral",20,20,0),("GiantCoral",96,24,80),("GiantCoral",-110,20,150),("GiantCoral",50,84,30),("GiantCoral",-70,86,90),
        ("TubeSponge",-6,14,0),("TubeSponge",64,14,60),("TubeSponge",-82,26,120),("TubeSponge",130,16,200),("TubeSponge",0,80,30),
        ("Kelp",40,26,0),("Kelp",-20,28,50),("Kelp",112,30,100),("Kelp",-134,26,10),("Coral",80,12,0),("CoralB",-64,12,0),("Coral",-30,10,0)],
    "DesertLighthouse":[("BuriedPharaoh",-58,40,8),("RuinWall",34,20,10),("RuinWall",92,30,160),("RuinWall",-112,24,200),
        ("Column",10,30,0),("Column",60,40,0),("Column",-20,22,0),("Obelisk",120,46,0),("Palm",-84,18,0),("Palm",74,14,90)],
    "GhostLighthouse":rows(["Tombstone","Tombstone","TombCross"],[-128,-112,-96,-80,-44,-28,28,44,80,96,112,128],[16,30,44])+
        [("Mausoleum",-62,34,0),("Mausoleum",62,40,0),("AngelStatue",-14,20,0),("AngelStatue",14,20,0),("AngelStatue",140,30,340),
         ("TwistedTree",-90,56,0),("TwistedTree",-36,60,70),("TwistedTree",0,54,140),("TwistedTree",38,62,210),("TwistedTree",92,56,280),
         ("TwistedTree",136,58,30),("TwistedTree",-138,54,100),("TwistedTree",-150,18,170),("Crypt",-108,72,180)],
    "JungleTemple":[("GiantTree",-96,12,0),("GiantTree",-48,16,70),("GiantTree",0,13,140),("GiantTree",50,16,210),("GiantTree",98,12,280),("GiantTree",-24,42,30),("GiantTree",74,44,100),("GiantTree",-76,46,190),
        ("JungleTree",24,28,0),("JungleTree",-116,34,60),("JungleTree",122,36,120),("Fern",-70,8,0),("Fern",-22,8,40),("Fern",26,8,80),("Fern",76,8,120),("Totem",-14,24,0),("Totem",14,24,0)],
}

def land_props(name,look):
    ghost={"Transparency":1,"CanCollide":False,"CanQuery":False,"CanTouch":False}
    out=[]
    for kind,x,f,turn in LAND_PROPS.get(name,[]):
        z=FIELD_Z[1]+f
        y=GROUND_Y
        if look["kind"]!="blocks":  # the lowest ground under it, or it floats on a slope
            here=border_height(x,z,look)
            y=max(here-2.5,min(border_height(x+dx,z+dz,look) for dx in (-4,0,4) for dz in (-4,0,4)))
        out.append(prop(kind,x,z,turn,[part("Block",(4,4,4),(x,y+2,z),c(120,120,130),PLASTIC,ghost)],y=y))
    return out

def border(look):
    out=[]; deco=[]
    if look["kind"]=="none": return out,deco
    layers=look["layers"]  # [(rgb, material)], low to high
    bottom=-10
    def cell_color(x,z,h):
        if h<0: return look["low_color"]
        if h<4 and z>FIELD_Z[1]: return look["land_color"](x,z,h)
        if look.get("stream") and look["stream"](x,z): return look["stream_color"]
        i=min(len(layers)-1,int(h/look.get("height",22)*len(layers)))
        if look.get("mix"): i=min(len(layers)-1,max(0,i+(1 if noise(x,z,5,9)>0.7 else 0)))
        return layers[i]
    if look["kind"]=="blocks":
        size=12
        STREET=36  # studs of street with the metro track in front of the city
        out.append(part("Street",(BORDER_X[1]*2,10,STREET+8),(0,GROUND_Y-5,FIELD_Z[1]+(STREET+8)/2),c(128,135,156),METAL))
        for zc in range(BORDER_BACK[1],FIELD_Z[1]+STREET+62,size):
            for xc in range(-BORDER_X[1],BORDER_X[1],size):
                x,z=xc+size/2,zc+size/2
                inside=abs(x)<BORDER_X[0]+size/2 and BORDER_BACK[0]<z<FIELD_Z[1]
                if inside or abs(x)>BORDER_X[1]: continue
                if FIELD_Z[1]-size/2<z<FIELD_Z[1]+STREET: continue
                n=noise(x,z,1.3,look.get("seed",1))
                h=8+round(n*44/4)*4
                if z>FIELD_Z[1]: h=8+round(h*(0.6+0.5*ease(z-FIELD_Z[1],STREET,STREET+50))/4)*4
                rgb,mat=layers[int(n*len(layers))%len(layers)]
                out.append(part("Block",(size-0.4,h-bottom,size-0.4),(x,(h+bottom)/2,z),rgb,mat))
                for k in range(int(h//9)):
                    if noise(x+k*13,z,0.7,3)>0.6:
                        glow=look["glow"][(int(x)+k)%len(look["glow"])]
                        deco.append(part("Window",(size-0.2,0.6,size-0.2),(x,6+k*9,z),glow,NEON,GHOST))
        return out,deco
    # terrain: rows along X merged when height and colour match, then equal rows merged
    rects=Rects()
    for zc in range(BORDER_BACK[1],look.get("front",BORDER_FRONT),BCELL):
        z=zc+BCELL/2; run=None
        xs=list(range(-BORDER_X[1],BORDER_X[1]+BCELL,BCELL))
        for xc in xs:
            x=xc+BCELL/2
            h=border_height(x,z,look) if xc<BORDER_X[1] else None
            key=None
            if h is not None:
                rgb,mat=cell_color(x,z,h); key=(h,tuple(rgb),mat)
            if run and key==run[0]: run[2]=xc+BCELL
            else:
                if run: rects.add(run[0],run[1],run[2],zc,zc+BCELL)
                run=[key,xc,xc+BCELL] if key else None
    for (hh,rgb,mat),x0,x1,z0,z1 in rects.all():
        out.append(part("Rim",(x1-x0,hh-bottom,z1-z0),((x0+x1)/2,(hh+bottom)/2,(z0+z1)/2),list(rgb),mat))
    return out,deco

def border_props(look):
    """Voxel props on the rim (markers at the rim top; ghost placeholder blocks)."""
    props=[]
    for i,(kind,size,color,mat) in enumerate(look.get("props",[])):
        for j in range(look.get("per_prop",4)):
            k=i*7+j
            side=-1 if k%3==0 else 1
            if k%3==2:  # on the back rim
                x=-100*SPREAD+((k*37)%int(200*SPREAD)); z=FIELD_Z[0]-8-((k*13)%20)
            else:
                x=side*(FIELD_X[1]+6+((k*11)%18)); z=FIELD_Z[0]+16+((k*53)%int(FIELD_Z[1]-FIELD_Z[0]+60))
            h=border_height(x,z,look)
            if h is None: continue
            y=h
            props.append(box_prop(kind,x,z,(k*47)%360,size,color,mat,solid=False,y=y))
    return props

# Trees: only the trunk has to stand well, the leaves may hang over a slope.
TRUNK={"SnowPine":1.5,"Palm":2,"DeadTree":2,"JungleTree":3,"GiantTree":5,"TwistedTree":3,"CharredTree":2,"Kelp":2,"Fern":2.5}

def ground_of(x,z,look):
    """The top of the border or the land at (x, z) as it is built (cells of BCELL); None on the field."""
    cx=math.floor((x+BORDER_X[1])/BCELL)*BCELL-BORDER_X[1]+BCELL/2; cz=math.floor((z-BORDER_BACK[1])/BCELL)*BCELL+BORDER_BACK[1]+BCELL/2
    return border_height(cx,cz,look)

def settle(props,look,taken,field=False):
    """Puts every prop on a flat spot near its place: what stands on the field off the slopes round it,
    what stands on the rim or the land with its feet on the lowest ground under it. `field`: these belong
    on the field, also when the slope has swallowed them."""
    if look["kind"]!="terrain": return props
    known=check_maps.sizes("DefenseMaps"); rails=[piece[:2] for piece in fence_pieces()] if look.get("fence") else []
    for p in props:
        if p["Name"] not in known: continue
        (ax,_,az),(bx,_,bz)=known[p["Name"]]; x0,y0,z0=center(p)
        q=p["Properties"]["CFrame"]["CFrame"]["orientation"]; hx,hz=(bx-ax)/2,(bz-az)/2; mx,mz=(ax+bx)/2,(az+bz)/2
        if p["Name"] in TRUNK: hx=hz=TRUNK[p["Name"]]; mx=mz=0
        r=math.hypot(hx,hz)
        feet=[(q[0][0]*(mx+u*hx)+q[0][2]*(mz+v*hz),q[2][0]*(mx+u*hx)+q[2][2]*(mz+v*hz)) for u in (-1,-.5,0,.5,1) for v in (-1,-.5,0,.5,1)]
        on_field=z0<=FIELD_Z[1] if field else ground_of(x0,z0,look) is None; best=None
        for k in range(0,15):
            if best and best[0]<=k*2: break
            for n in range(max(1,k*6)):
                a=2*math.pi*n/max(1,k*6); x,z=x0+math.cos(a)*k*2,z0+math.sin(a)*k*2
                tops=[ground_of(x+dx,z+dz,look) for dx,dz in feet]
                cost=k*2
                if on_field:
                    cost+=sum(t is not None and t>GROUND_Y+0.3 for t in tops)*8
                    if k and hill_r(x,z)<OUTER+r+4: cost+=60
                else:
                    if ground_of(x,z,look) is None: continue
                    tops=[GROUND_Y if t is None else t for t in tops]; spread=max(tops)-min(tops)
                    cost+=spread*5+(60 if min(tops)<0 else 0)
                if any(math.hypot(x-a_,z-b_)<r+4 for a_,b_ in rails): cost+=40
                cost+=sum(60 for tx,tz,tr in taken if math.hypot(x-tx,z-tz)<(r+tr)*0.8)*(1 if k or not on_field else 0)
                if best is None or cost<best[0]: best=(cost,x,z,y0 if on_field else min(tops))
        _,x,z,y=best
        for part_ in _parts(p):
            pos=part_["Properties"]["CFrame"]["CFrame"]["position"]
            for axis,d in enumerate((x-x0,y-y0,z-z0)): pos[axis]=round(pos[axis]+d,3)
        taken.append((x,z,r))
    return props

def bridge_paths(children,width):
    """Paths from the outer end of each bridge straight out to the field edge."""
    moat=next(ch for ch in children if ch["Name"]=="Moat")
    bridges_=next(ch for ch in moat["Children"] if ch["Name"]=="Bridges")["Children"]
    out=[]
    for b in bridges_:
        x,_,z=b["Properties"]["CFrame"]["CFrame"]["position"]
        dx,dz=x-HILL_CENTER[0],z-HILL_CENTER[1]; L=math.hypot(dx,dz); dx,dz=dx/L,dz/L
        ax,az=HILL_CENTER[0]+dx*(OUTER-1),HILL_CENTER[1]+dz*(OUTER-1)
        out.append((ax,az,ax+dx*200,az+dz*200,width))
    return out

def keep_clear(children):
    """Places on the field where no bump may grow: props, lanterns and flat decoration."""
    out=[]
    def walk(node,skip):
        if node.get("Name") in ("Ground","Moat","Water","Lava","PoisonClouds","Lighthouse","WaveBell","EnemySpawns","Walls","Sky","MoatTop") or node.get("Name","").startswith("CloudBank"): return
        p=node.get("Properties",{})
        if node.get("ClassName")=="Part" and "Size" in p:
            x,y,z=p["CFrame"]["CFrame"]["position"]; sz=p["Size"]
            if FIELD_X[0]<x<FIELD_X[1] and FIELD_Z[0]<z<FIELD_Z[1] and y-max(sz)/2<GROUND_Y+2:
                out.append((x,z,min(22,max(sz[0],sz[2])/2+4)))
        for ch in node.get("Children",[]): walk(ch,skip)
    for ch in children: walk(ch,False)
    return out

LOOK={
    "NeonLighthouse":{"kind":"blocks","seed":3,"layers":[(c(84,90,116),METAL),(c(102,109,138),METAL),(c(70,75,98),METAL)],
        "glow":[c(16,60,72),c(66,20,56),c(72,56,22)]},
    "VolcanoLighthouse":{"kind":"terrain","land":"lava","low_color":(c(236,92,26),NEON),"land_color":lambda x,z,h: (tone(x,z,[c(118,102,98),c(138,119,112),c(158,136,126),c(178,156,144)],5),BASALT),
        "seed":5,"height":30,"rough":7,"bumps":True,"path":(c(94,79,76),BASALT),
        "layers":[(c(124,106,100),BASALT),(c(146,126,118),BASALT),(c(168,146,134),ROCK),(c(112,96,92),BASALT)],
        "stream":lambda x,z: (int((z+400)//6)%11==0 and abs(x)>FIELD_X[1]+4) or (int((x+400)//6)%13==0 and z<FIELD_Z[0]-4),"stream_color":(c(255,110,30),NEON),
        "props":[("LavaRock",(8,7,8),c(70,60,58),ROCK),("Obsidian",(4,7,3.5),c(30,26,40),BASALT)]},
    "MoonBase":{"kind":"terrain","land":"craters","low_color":(c(92,92,104),SLATE),"land_color":lambda x,z,h: (tone(x,z,[c(128,128,138),c(146,146,156),c(164,164,174)],7),SLATE),
        "seed":7,"height":20,"rough":6,"scale":14,"bumps":True,"path":(c(120,120,130),SLATE),
        "layers":[(c(125,125,135),SLATE),(c(150,150,160),SLATE),(c(175,175,185),SLATE)],
        "props":[("MoonRock",(7,3.4,5.5),c(125,125,135),SLATE)]},
    "PolarLighthouse":{"kind":"terrain","land":"glacier","low_color":(c(120,180,220),GLACIER),"land_color":lambda x,z,h: (c(236,242,248),SNOW) if h>GROUND_Y+0.3 else tone(x,z,[(c(150,204,232),ICE),(c(172,218,240),ICE),(c(220,232,242),SNOW),(c(236,242,248),SNOW)],11),
        "seed":11,"bump_layers":(1,2),"height":24,"rough":6,"bumps":True,"path":(c(200,212,226),SNOW),
        "layers":[(c(150,190,220),GLACIER),(c(220,232,242),SNOW),(c(245,248,252),SNOW)],
        "props":[("SnowPine",(4,12,4),c(40,90,70),GRASS),("IceSpike",(3,9,3),c(160,210,240),GLACIER),("Igloo",(9,5,9),c(235,242,250),SNOW)]},
    "UnderwaterDome":{"kind":"terrain","land":"reef","low_color":(c(22,40,66),ROCK),"land_color":lambda x,z,h: (tone(x,z,[c(150,132,100),c(180,160,120),c(196,176,128)],13),SAND),
        "seed":13,"bump_layers":(0,0),"height":20,"rough":8,"mix":True,"bumps":True,"path":(c(210,190,140),SAND),
        "layers":[(c(196,176,128),SAND),(c(120,110,104),ROCK),(c(230,110,120),SMOOTH),(c(240,150,70),SMOOTH),(c(150,90,200),SMOOTH)],
        "props":[("Coral",(5,6,5),c(230,110,120),SMOOTH),("CoralB",(5,5,5),c(240,150,70),SMOOTH),("Kelp",(2,12,2),c(60,140,70),GRASS),("Clam",(4,2.5,4),c(200,190,210),SMOOTH)]},
    "DesertLighthouse":{"kind":"terrain","land":"dunes","low_color":(c(200,172,118),SAND),"land_color":lambda x,z,h: (tone(x,z,[c(206,176,120),c(222,192,132),c(234,206,146)],17),SAND),
        "seed":17,"bump_layers":(1,2),"height":18,"rough":3,"scale":30,"quant":1.0,"bumps":True,"path":(c(176,150,110),SANDSTONE),
        "layers":[(c(222,190,128),SAND),(c(232,202,140),SAND),(c(240,214,156),SAND)],
        "props":[("Palm",(3,14,3),c(120,90,50),WOOD),("Column",(3,10,3),c(214,190,140),SANDSTONE)]},
    "GhostLighthouse":{"kind":"terrain","land":"graves","low_color":(c(40,48,38),GRASS),"land_color":lambda x,z,h: (tone(x,z,[c(70,88,64),c(84,104,74),c(98,120,84)],19),GRASS),
        "seed":19,"height":18,"rough":5,"bumps":True,"path":(c(124,106,82),GROUND),"fence":True,
        "layers":[(c(86,106,76),GRASS),(c(74,92,68),GRASS),(c(100,102,106),SLATE)],
        "props":[("Tombstone",(3,4,1.2),c(110,110,116),SLATE),("TombCross",(2.5,5,1),c(100,100,106),SLATE),("DeadTree",(6,14,6),c(60,50,44),WOOD)]},
    "CloudIsland":{"kind":"none","seed":29,"bumps":True,"path":(c(232,228,222),MARBLE_MAT),"bump_layers":(0,1),
        "layers":[(c(112,190,92),GRASS),(c(96,170,80),GRASS)]},
    "TheAbyss":{"kind":"terrain","closed":True,"front":int(FIELD_Z[1]+54),"seed":37,"height":56,"rise":3.2,"low":0.8,"rough":5,"scale":12,"bumps":True,
        "path":(c(60,51,80),SLATE),"bump_layers":(0,2),
        "layers":[(c(98,84,126),BASALT),(c(80,68,104),BASALT),(c(116,100,146),SLATE),(c(66,56,88),BASALT)],
        "stream":lambda x,z: noise(x,z,5,41)>0.82,"stream_color":(c(150,70,230),NEON),
        "props":[("Crystal",(4,7,3),c(180,90,255),NEON),("Spire",(4.5,19,4.5),c(42,36,52),BASALT)],"per_prop":5},
    "JungleTemple":{"kind":"terrain","land":"jungle","terrace":(10,-118,12,12),"low_color":(c(60,84,44),GRASS),"land_color":lambda x,z,h: (tone(x,z,[c(74,108,54),c(88,126,62),c(102,142,70)],23),GRASS),
        "seed":23,"height":34,"rough":8,"rise":0.8,"bumps":True,"path":(c(112,84,56),MUD),
        "layers":[(c(92,134,66),GRASS),(c(78,118,56),GRASS),(c(64,102,50),GRASS),(c(108,118,94),COBBLE)],
        "props":[("JungleTree",(8,18,8),c(46,90,40),GRASS),("Fern",(4,3,4),c(70,140,60),GRASS),("MossRock",(6,4,6),c(80,96,70),COBBLE)],"per_prop":7},
}

# Field shape and hill per map (see set_shape): the lighthouse stands on a concrete platform (Neon),
# a volcano cone, in a crater (Maan), on a low ice floe (Pool), a mesa (Woestijn, De Afgrond), a low
# mound (Spook), a stepped temple (Jungle) or a marble platform (Wolken).
SHAPES={
    "NeonLighthouse":{"field":"rect","hill":"mesa","top":5.0,"cliff":3.0},
    "VolcanoLighthouse":{"field":"round","hill":"terraces","top":6.0},
    "MoonBase":{"field":"octagon","cut":80,"hill":"pit","top":3.0},
    "PolarLighthouse":{"field":"round","hill":"terraces","top":2.0},
    "UnderwaterDome":{"field":"round","hill":"terraces","top":5.0},
    "DesertLighthouse":{"field":"long","long_x":118,"hill":"mesa","top":6.0,"cliff":4.0},
    "GhostLighthouse":{"field":"octagon","cut":60,"hill":"terraces","top":2.5},
    "JungleTemple":{"field":"long","long_x":118,"hill":"ziggurat","top":6.0,"tier":2.0,"width":3},
    "CloudIsland":{"field":"rect","hill":"mesa","top":6.0,"cliff":2.0},
    "TheAbyss":{"field":"octagon","cut":60,"hill":"mesa","top":6.0,"cliff":4.0},
}

MAPS={"NeonLighthouse":neon,"VolcanoLighthouse":volcano,"MoonBase":moon,
      "PolarLighthouse":polar,"UnderwaterDome":underwater,"DesertLighthouse":desert,
      "GhostLighthouse":ghost,"JungleTemple":jungle,
      "CloudIsland":clouds,"TheAbyss":abyss}


# ---------------------------------------------------------------------------------------------
# Extra decoration (voxel set DefenseE, assets/blender/defense_shapes_e.py): per map a few models
# with a wish spot (x, z, turn, height above the ground). place_decor() shifts a model a little
# when it would stand on a prop, lantern, bridge path or the moat, and skips it when no spot is
# free. Footprints (studs: width, height, depth) are the collision blocks; `air` = floats (no
# collision).
DECOR_SIZE={
    "NeonScaffold":(18.5,18,5),"NeonVending":(3.5,6.5,2.5),"NeonBarrier":(14,3.5,3.5),
    "MineScaffold":(9,23.5,9),"MineCart":(6,5.5,14),"LavaVent":(9,6,9),
    "MoonAntenna":(6,22.5,5),"MoonContainer":(14,10,5.5),"MoonLander":(11.5,15,11.5),
    "FishingHut":(11.5,12.5,8.5),"Sled":(4,5.5,15),
    "DivingBell":(7,20,7),"SeaPipes":(20,9,8.5),"Anchor":(16.5,12.5,6),
    "MarketStall":(12,10.5,8),"DesertTent":(18,7.5,9.5),"PotCart":(6,6.5,12.5),
    "GhostWell":(8,12.5,6),"Coffins":(10.5,4,11),
    "BambooScaffold":(15.5,14.5,5.5),"StiltHut":(11,18,10),"Canoe":(5.5,2,15),
    "Balloon":(22,35,22,"air"),"Windmill":(13.5,21,7),"Fountain":(10,8,10),
    "ChainPillar":(12.5,18,12),"BrokenScaffold":(10,13.5,5),"CagePost":(9.5,17.5,4.5),
}
DECOR={
    "NeonLighthouse":[("NeonScaffold",-80,70,0),("NeonScaffold",88,-70,90),("NeonVending",-30,62,180),("NeonVending",104,20,270),("NeonVending",-106,-10,90),("NeonBarrier",30,58,0),
        ("NeonBarrier",-60,-78,0),("NeonBarrier",72,40,30)],
    "VolcanoLighthouse":[("MineScaffold",-92,62,0),("MineScaffold",92,-70,0),("MineCart",-72,-62,0),("MineCart",62,72,90),
        ("MineCart",106,10,0),("LavaVent",40,80,0),("LavaVent",-104,-12,0),("LavaVent",-40,-82,0)],
    "MoonBase":[("MoonAntenna",-96,70,0),("MoonAntenna",96,-62,0),("MoonContainer",72,66,200),("MoonContainer",-82,-76,90),
        ("MoonLander",40,80,30),("MoonLander",-62,34,0)],
    "PolarLighthouse":[("FishingHut",-96,56,90),("FishingHut",96,-52,270),
        ("Sled",60,62,30),("Sled",-60,-76,0)],
    "UnderwaterDome":[("DivingBell",-92,60,0),("DivingBell",92,-62,0),("SeaPipes",72,76,0),("SeaPipes",-86,-72,90),
        ("Anchor",40,80,20),("Anchor",-50,72,0),("Anchor",104,20,0)],
    "DesertLighthouse":[("MarketStall",-80,66,180),("MarketStall",86,62,200),("DesertTent",96,-52,270),("DesertTent",-96,-46,90),
        ("PotCart",40,76,30),("PotCart",-50,62,0)],
    "GhostLighthouse":[("GhostWell",-92,56,0),("GhostWell",82,-72,0),("Coffins",60,66,20),("Coffins",-60,-76,0),("Coffins",102,10,90)],
    "JungleTemple":[("BambooScaffold",-86,66,0),("BambooScaffold",92,-66,90),("StiltHut",92,62,200),("StiltHut",-96,-52,90),
        ("Canoe",40,80,30),("Canoe",-52,-82,0)],
    "CloudIsland":[("Balloon",-92,40,0,30),("Balloon",92,-30,0,38),("Balloon",30,150,0,22),("Windmill",-82,-62,0),
        ("Windmill",86,56,200),("Fountain",50,66,0),("Fountain",-56,60,0)],
    "TheAbyss":[("ChainPillar",-82,60,0),("ChainPillar",82,60,0),("ChainPillar",-92,-52,0),("ChainPillar",92,-52,0),
        ("BrokenScaffold",-40,76,0),("BrokenScaffold",102,0,90),("CagePost",62,-76,0),("CagePost",-102,16,90)],
}

# ---------------------------------------------------------------------------------------------
# Where enemies come out of the ground (voxel set DefenseF): per map a model, wish spots (design
# coordinates, like DECOR) and how they come out: "rise" = climb up out of it with a splash of
# `splash` (EnemyArrival.rise), "walk" = just walk out (bushes; the rifts of De Afgrond: they fall
# out, Map.EnemySpawns.DropHeight). `r` = radius kept free; `slow` = a pad of Map.Water on it.
# Every map its own pattern (block 3): manholes along the streets, lava cracks in an arc, pods
# scattered, ice holes near the frozen lake, vents round the middle, quicksand on the long sides.
HOLES={
    "NeonLighthouse":{"model":"SewerManhole","mode":"rise","splash":c(60,140,90),"r":5,
        "spots":[(-96,40),(96,40),(-60,82),(60,82),(-104,-30),(104,-30)]},
    "VolcanoLighthouse":{"model":"LavaCrack","mode":"rise","splash":c(255,120,40),"r":6,
        "spots":[(-100,30),(100,30),(-80,70),(80,70),(-30,88),(30,88)]},
    "MoonBase":{"model":"CrashPod","mode":"rise","splash":c(190,190,205),"r":5,
        "spots":[(-90,60),(90,60),(-110,0),(110,-10),(-40,80),(70,20)]},
    "PolarLighthouse":{"model":"IceHole","mode":"rise","splash":c(210,240,255),"r":6,
        "spots":[(-80,84),(80,84),(-30,90),(30,90),(-104,40),(104,40)]},
    "UnderwaterDome":{"model":"BubbleVent","mode":"rise","splash":c(220,245,255),"r":4,
        "spots":[(-60,60),(60,60),(-100,10),(100,10),(0,86),(-90,-40),(90,-40)]},
    "DesertLighthouse":{"model":"SandSwirl","mode":"rise","splash":c(230,200,140),"r":5,"slow":c(190,160,110),
        "spots":[(-80,70),(80,70),(-86,20),(86,10),(-30,86),(30,86)]},
    "GhostLighthouse":{"model":"OpenGrave","mode":"rise","splash":c(120,255,190),"r":6,"spots":[(-92,74),(92,74),(-104,8),(104,2),(-70,-60),(72,-62)]},
    "JungleTemple":{"model":"JungleBush","mode":"walk","r":5,"spots":[(-80,74),(80,74),(-88,20),(88,10),(-40,88),(46,86),(-80,-60),(82,-62)]},
    "TheAbyss":{"model":"VoidRift","mode":"walk","r":4,"lift":7,"spots":[(-60,86),(0,90),(60,86),(-104,40),(104,40),(-96,-30),(96,-30)]},
}

def place_holes(name,children,decor):
    """The spawn holes of HOLES: a marker in Map.Props (the model) and a spawn point in
    Map.EnemySpawns.Holes, shifted off whatever is already there."""
    spec=HOLES.get(name)
    if not spec: return []
    taken=keep_clear(children+[folder("Decor",decor)])
    paths=bridge_paths(children,9)
    def seg_dist(x,z,a):
        ax,az,bx,bz,_=a; dx,dz=bx-ax,bz-az; L2=dx*dx+dz*dz
        t=max(0,min(1,((x-ax)*dx+(z-az)*dz)/L2)); return math.hypot(x-ax-dx*t,z-az-dz*t)
    r=spec["r"]
    def free(x,z):
        if field_out(x,z)>-(r+4) or z>FIELD_Z[1]-r-2: return False
        if hill_r(x,z)<OUTER+r+12: return False
        if any(math.hypot(x-tx,z-tz)<r+tr for (tx,tz,tr) in taken): return False
        if any(seg_dist(x,z,p)<r+p[4]/2 for p in paths): return False
        return True
    hidden={"Transparency":1,"CanCollide":False,"CanQuery":False,"CanTouch":False}
    markers=[]; points=[]; pads=[]
    for n,(x0,z0) in enumerate(spec["spots"]):
        x0,z0=spread_xz(x0,z0); spot=None
        for ringno in range(0,8):
            for k in range(max(1,ringno*6)):
                a=2*math.pi*k/max(1,ringno*6)
                x,z=x0+math.cos(a)*ringno*4,z0+math.sin(a)*ringno*4
                if free(x,z): spot=(x,z); break
            if spot: break
        if not spot:
            print("  hole skipped",x0,z0); continue
        x,z=spot; turn=(n*67)%360; y=GROUND_Y+spec.get("lift",0)
        look=[part("Hole",(r*1.6,0.2,r*1.6),(x,GROUND_Y+0.1,z),c(20,20,24),PLASTIC,dict(GHOST),turn=turn)]
        markers.append(prop(spec["model"],x,z,turn,look,y=y))
        points.append(part(f"Hole{n+1}",(4,1,4),(x,GROUND_Y+3,z),c(255,80,80),PLASTIC,hidden))
        if spec.get("slow"):
            pads.append(part("Quicksand",(r*1.8,0.4,r*1.8),(x,GROUND_Y+0.1,z),spec["slow"],SAND,dict(GHOST,Transparency=1),turn=turn))
        taken.append((x,z,r+2))
    values=[{"Name":"Mode","ClassName":"StringValue","Properties":{"Value":spec["mode"]}}]
    if spec.get("splash"): values.append({"Name":"Splash","ClassName":"Color3Value","Properties":{"Value":spec["splash"]}})
    spawns=next(ch for ch in children if ch["Name"]=="EnemySpawns")
    spawns["Children"].append(folder("Holes",points+values))
    if pads:
        water=next((ch for ch in children if ch["Name"]=="Water"),None)
        if water is None: water=folder("Water",[]); children.append(water)
        water["Children"]+=pads
    return markers

# One big landmark per map far behind the field (voxel set DefenseG, assets/blender/defense_shapes_g.py):
# (model, x, studs behind the back edge of the field, turn, height or None = on the border there).
# Their blocks are invisible (they stand outside the walls), so nothing shows until the model loads.
# (model, x, studs behind the field, turn, y; None = on top of the border). The volcano is wider than the
# border is deep: sunk behind it, or it floats.
LANDMARKS={
    "NeonLighthouse":("NeonHighrise",-40,40,180,None),
    "VolcanoLighthouse":("VolcanoPeak",30,60,180,10),
    "MoonBase":("MoonRocket",-50,36,200,None),
    "PolarLighthouse":("IceArch",20,34,180,None),
    "UnderwaterDome":("Shipwreck",40,30,160,None),
    "DesertLighthouse":("SandGate",0,30,180,None),
    "GhostLighthouse":("RuinedChurch",-30,32,190,None),
    "JungleTemple":("Waterfall",10,26,180,12),
    "CloudIsland":("SkyTemple",-20,70,180,46),
    "TheAbyss":("SkullRock",0,34,180,None),
}

def landmark(name,look):
    spec=LANDMARKS.get(name)
    if not spec: return []
    model_id,x,back,turn,y=spec
    z=FIELD_Z[0]-back
    if y is None: y=(border_height(x,z,look) or 0) if look else 0  # the height of the terrain border there
    ghost={"Transparency":1,"CanCollide":False,"CanQuery":False,"CanTouch":False}
    return [prop(model_id,x,z,turn,[part("Block",(20,20,20),(x,y+10,z),c(120,120,130),PLASTIC,ghost)],y=y)]

RIGID_SKIP=("Lighthouse","WaveBell","PlayerSpawn","Moat","Ground","Walls","Dome")

def _parts(node):
    if node.get("ClassName")=="Part": yield node
    for ch in node.get("Children",[]): yield from _parts(ch)

def move_rigid(node):
    """Moves a node and everything in it as one piece to where spread_xz sends its first part."""
    first=next(_parts(node),None)
    if not first: return
    x,_,z=first["Properties"]["CFrame"]["CFrame"]["position"]
    nx,nz=spread_xz(x,z)
    if abs(nx-x)<1e-6 and abs(nz-z)<1e-6: return
    for p in _parts(node):
        pos=p["Properties"]["CFrame"]["CFrame"]["position"]
        pos[0]=round(pos[0]+nx-x,3); pos[2]=round(pos[2]+nz-z,3)

def spread_map(children):
    """Design coordinates -> world: every prop, lantern, spawn and piece of decoration beyond the
    moat moves out (spread_xz); the ground, the hill, the moat and the walls are already built at
    world size."""
    for top in children:
        if top["Name"] in RIGID_SKIP: continue
        stack=list(top.get("Children",[]))
        while stack:
            ch=stack.pop()
            if ch.get("ClassName")=="Folder": stack+=ch.get("Children",[])
            elif ch.get("ClassName") in ("Part","Model"): move_rigid(ch)
    return children

def show_water(children):
    """Makes the water of the moat easier to see: a little lighter, barely transparent, and a ring of
    foam along both edges (Decor, so the foam does not slow anyone)."""
    water=next((ch for ch in children if ch["Name"]=="Water"),None)
    if not water: return
    rings=[]; surface=None; foam=None
    for p in water["Children"]:
        if p["Name"]!="Water": continue
        props=p["Properties"]
        props["Color"]=[min(1,v*0.8+0.2*1) for v in props["Color"]]
        props["Transparency"]=min(props.get("Transparency",0),0.12)
        top=props["CFrame"]["CFrame"]["position"][1]+props["Size"][1]/2
        surface=top if surface is None else max(surface,top)
        foam=[min(1,v*0.35+0.65) for v in props["Color"]]
    if surface is None: return
    for i,r in enumerate((INNER+0.7,OUTER-0.7)):
        for k in range(48):
            a=math.radians(k*7.5+3.75)
            rings.append(part(f"Foam{i}_{k}",(1.4,0.1,2*r*math.sin(math.radians(3.75))+0.4),
                (HILL_CENTER[0]+math.sin(a)*r,surface+0.05,HILL_CENTER[1]+math.cos(a)*r),foam,SMOOTH,dict(GHOST,Transparency=0.15),turn=k*7.5+3.75))
    children.append(model("Foam",rings))

def place_decor(name,children):
    """The decoration props of this map: markers with collision blocks, shifted off whatever is
    already there (see DECOR)."""
    taken=[(x,z,r) for (x,z,r) in keep_clear(children)]
    paths=bridge_paths(children,9)
    def seg_dist(x,z,a):
        ax,az,bx,bz,_=a; dx,dz=bx-ax,bz-az; L2=dx*dx+dz*dz
        t=max(0,min(1,((x-ax)*dx+(z-az)*dz)/L2)); return math.hypot(x-ax-dx*t,z-az-dz*t)
    out=[]
    for item in DECOR.get(name,[]):
        kind,x0,z0,turn=item[:4]; lift=item[4] if len(item)>4 else 0
        x0,z0=spread_xz(x0,z0)
        size=DECOR_SIZE[kind]; w,h,d=size[:3]; flag=size[3] if len(size)>3 else None
        r=math.hypot(w,d)/2
        def free(x,z):
            if flag=="air": return True
            if field_out(x,z)>-r or z>FIELD_Z[1]-r: return False
            if hill_r(x,z)<OUTER+r+4: return False
            if any(math.hypot(x-tx,z-tz)<r+tr-2 for (tx,tz,tr) in taken): return False
            if any(seg_dist(x,z,pth)<r+pth[4]/2 for pth in paths): return False
            return True
        spot=None
        for ring in range(0,7):
            for k in range(max(1,ring*6)):
                a=2*math.pi*k/max(1,ring*6)
                x,z=x0+math.cos(a)*ring*4,z0+math.sin(a)*ring*4
                if free(x,z): spot=(x,z); break
            if spot: break
        if not spot:
            print("  skipped",kind,x0,z0); continue
        x,z=spot
        y=GROUND_Y+lift
        ghost={"Transparency":1,"CanCollide":False,"CanQuery":False,"CanTouch":False}
        if flag=="air":
            blocks=[part("Block",(w,h,d),(x,y+h/2,z),c(200,200,210),PLASTIC,ghost,turn=turn)]
        else:
            blocks=[part("Block",(w*0.8,h,d*0.8),(x,y+h/2,z),c(120,110,100),PLASTIC,turn=turn)]
        out.append(prop(kind,x,z,turn,blocks,y=y))
        taken.append((x,z,r))
    return out

# ---------------------------------------------------------------------------------------------
# Far away and in the sky (voxel set DefenseN, assets/blender/defense_shapes_n.py): the last step moves
# the blocks of these things into markers in Map.Scenery, like Map.Props but without shadows. A marker may
# have a NumberValue Scale.
CITY=48       # studs of a CityBlock model
CLOUD_BANK=85 # width of a CloudBank model
CRATER=10     # radius of a Crater model

def center(p): return p["Properties"]["CFrame"]["CFrame"]["position"]

def scenery(name,children):
    named={ch["Name"]:ch for ch in children}; out=[]
    def pull(group,test):
        got=[ch for ch in named[group]["Children"] if test(ch["Name"])] if group in named else []
        if got: named[group]["Children"]=[ch for ch in named[group]["Children"] if not test(ch["Name"])]
        return got
    def put(kind,x,y,z,turn,blocks,scale=None):
        marker=prop(kind,x,z,turn,blocks,y=y)
        if scale: marker["Children"]=blocks+[{"Name":"Scale","ClassName":"NumberValue","Properties":{"Value":round(scale,3)}}]
        out.append(marker)
    def to_field(x,z): return math.degrees(math.atan2(x,z-HILL_CENTER[1]))  # its front (-Z) towards the lighthouse

    mountain=pull("Decor",lambda n: n.startswith(("Volcano","LavaFall")) or n=="Crater")
    if mountain:
        x,_,z=center(mountain[0]); put("VolcanoFront",x,0,z,0,mountain)
    for i,bank in enumerate(pull("Decor",lambda n: n.startswith("CloudBank"))):
        first,wide=bank["Children"][0],bank["Children"][1]; x,y,z=center(first); w=wide["Properties"]["Size"][0]
        put("CloudBank"+"ABC"[i%3],x,y-w*0.2,z,i*77%360,[bank],w/CLOUD_BANK)
    for i,puff in enumerate(pull("Decor",lambda n: n.startswith("SpawnCloud"))):
        x,y,z=center(puff["Children"][0]); put("DropCloud",x,y-4,z,i*90,[puff])
    for animal in pull("Decor",lambda n: n=="Whale"):
        x,y,z=center(animal["Children"][0]); put("Whale",x,y-14,z,180,[animal])
    for i,hole in enumerate(pull("Decor",lambda n: n.startswith("Crater"))):
        rims=[center(p) for p in hole["Children"] if p["Name"]=="CraterRim"]
        x,z=sum(p[0] for p in rims)/len(rims),sum(p[2] for p in rims)/len(rims)
        if z>FIELD_Z[1]: continue                       # the land there has its own craters
        r=sum(math.hypot(p[0]-x,p[2]-z) for p in rims)/len(rims)+0.5
        put("Crater"+"AB"[i%2],x,GROUND_Y,z,i*50,[hole],r/CRATER)
    for kind,wide in (("Earth",60),("PaleMoon",90)):
        for globe_ in pull("Sky",lambda n: n==kind):
            ps=[center(p) for p in globe_["Children"]]
            x,y,z=(sum(p[k] for p in ps)/len(ps) for k in range(3)); put(kind,x,y-wide/2,z,to_field(x,z),[globe_])
    crack=pull("Sky",lambda n: n.startswith("Rift"))
    if crack:
        x,y,z=center(crack[0]); put("SkyRift",x,y-crack[0]["Properties"]["Size"][1]/2-6,z,0,crack)
    arches={}
    for p in pull("Dome",lambda n: n.startswith("Rib")): arches.setdefault(center(p)[2],[]).append(p)
    for z,ribs in arches.items(): put("DomeRib",0,0,z,0,ribs)
    if name=="NeonLighthouse":
        blocks=pull("Border",lambda n: n in ("Block","Window"))
        xs=sorted({center(p)[0] for p in blocks}); zs=sorted({center(p)[2] for p in blocks})
        x0,x1=xs[0]-6+CITY/2,xs[-1]+6-CITY/2; back=zs[0]-6+CITY/2; front=FIELD_Z[1]+36+CITY/2
        spots=[(x0+(x1-x0)*n/8,back,180) for n in range(9)]+[(x0+(x1-x0)*n/8,front,0) for n in range(9)]
        near,far=back+CITY,FIELD_Z[1]-CITY/2+4
        spots+=[(x,near+(far-near)*n/4,t) for n in range(5) for x,t in ((x0,-90),(x1,90))]
        groups=[[] for _ in spots]
        for p in blocks:
            x,_,z=center(p)
            groups[min(range(len(spots)),key=lambda k: max(abs(spots[k][0]-x),abs(spots[k][1]-z)))].append(p)
        tower=next((center(p) for p in named["Props"]["Children"] if p["Name"]=="NeonHighrise"),None)
        under=min(range(9),key=lambda k: abs(spots[k][0]-tower[0])) if tower else None
        if tower: spots[under]=(tower[0],back,180)  # the tower stands on a low block
        for k,((x,z,t),got) in enumerate(zip(spots,groups)): put("CityBlock"+("Low" if k==under else "ABCD"[(k*7+k//4)%4]),x,GROUND_Y-0.1,z,t,got)
    if "Fence" in named:
        for piece,(x,z,turn,_) in zip(pull("Fence",lambda n: True),fence_pieces()): put("GraveRail",x,GROUND_Y,z,turn,[piece])
    children[:]=[ch for ch in children if ch["Name"] not in ("Sky","Fence") or ch["Children"]]
    if out: children.append(folder("Scenery",out))

if __name__=="__main__":
    import sys
    only=sys.argv[1:]
    for name,build in MAPS.items():
        if only and name not in only: continue
        look=LOOK.get(name)
        BUMPS.update(on=False,clear=[],paths=[],seed=0,path_color=None,bump_color=None)
        set_shape(SHAPES.get(name)); HILL_GAPS[:]=[]
        ring("moat")
        def built():
            """The map in world size, the props of the build function on flat spots."""
            made=spread_map(build()); spots=[]
            for hole in next((ch["Children"] for ch in made if ch["Name"]=="Decor"),[]):
                if hole["Name"].startswith("Crater") and hole.get("Children"):
                    ps=[center(p) for p in hole["Children"]]; xs,zs=[p[0] for p in ps],[p[2] for p in ps]
                    spots.append(((min(xs)+max(xs))/2,(min(zs)+max(zs))/2,(max(xs)-min(xs))/2))
            if look: settle(next(ch for ch in made if ch["Name"]=="Props")["Children"],look,spots,True)
            return made,spots
        children,_=built()
        HILL_GAPS[:]=list(RING["gaps"])
        if not look: show_water(children); moat_top(children)
        decor=place_decor(name,children)
        if look:
            # second pass: now that props and bridges are known, grow bumps and paths round them
            holes=place_holes(name,children,decor)  # (first pass: only to keep bumps off the holes)
            BUMPS.update(on=bool(look.get("bumps")),clear=keep_clear(children+[folder("Decor",decor+holes)]),paths=bridge_paths(children,7),
                         seed=look.get("seed",0),path_color=look.get("path"),
                         bump_color=(lambda lay,idx: (lambda top,x,z: lay[idx[0] if top<GROUND_Y+STEP*1.5 else idx[1]]))(look["layers"],look.get("bump_layers",(0,1))) if look.get("bumps") else None)
            ring("moat")
            children,spots=built()
            show_water(children); moat_top(children)
            rim,glow=border(look)
            extra=[model("Border",rim+glow)]
            if look.get("fence"):
                extra.append(model("Fence",fence()))
            props=next(ch for ch in children if ch["Name"]=="Props")
            peak=landmark(name,look); spots+=[(*center(p)[::2],34) for p in peak]
            props["Children"]+=decor+place_holes(name,children,decor)+peak+settle(land_props(name,look)+border_props(look),look,spots)
            children+=extra
        scenery(name,children)
        n=sum(1 for _ in json.dumps(children).split('"ClassName": "Part"'))-1
        with open(os.path.join(OUT,name+".model.json"),"w",encoding="utf-8",newline="\n") as f:
            f.write(json.dumps({"ClassName":"Model","Children":children},separators=(",",":"))+"\n")  # in one go: Rojo reads along
        print(name,"parts",json.dumps(children).count('"ClassName": "Part"'))
