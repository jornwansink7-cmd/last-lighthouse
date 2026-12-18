# Generates the Defense maps with a hill and a moat: src/world/DefenseMaps/<LocationId>.model.json
# Run: python tools/generate_defense_maps.py            (Blender's python.exe works too)
# All ten locations come from here (tools/generate_defense_maps.ps1 is the old generator).
#
# Layout (Roblox: +Z towards the sea, where the enemies come from):
#   the lighthouse stands at HILL_CENTER on a round hill of terraces (0.5 studs a step) with a flat
#   top; round the hill runs a moat (INNER..OUTER studs from the centre) that enemies only cross
#   over the bridges. match/server/EnemyRoute reads Map.Moat (attributes Center, InnerRadius,
#   OuterRadius; Map.Moat.Bridges = one part per bridge, its centre on the ring).
#   Map.PlayerSpawn       where players start (DefenseMatchService moves the place's spawn there)
#   Map.Lighthouse        copied from src/world/Defense.model.json, raised onto the hill
#   Map.WaveBell          copied from src/world/WaveBell.model.json, raised onto the hill
#   Map.EnemySpawns       three in the sea (z 130), two on the flanks (x +-95)
#   Map.Lava / Map.Water  what fills the moat (hurts / slows players), if anything
#   Map.Lanterns          LanternGlow parts, coloured by the theme
# The ground is a grid of 2-stud columns merged per row (voxel look). Later the Blender models of
# assets/blender/defense_shapes_*.py are laid over it; these parts stay for collisions.
import copy, json, math, os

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
FIELD_X=(-122,122); FIELD_Z=(-96,92)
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
    return raise_all(light_house,RISE)

def wave_bell():
    bell=load("WaveBell.model.json"); bell["Name"]="WaveBell"
    return raise_all(bell,RISE)

def enemy_spawns():
    hidden={"Transparency":1,"CanCollide":False,"CanQuery":False,"CanTouch":False}
    sea=[part(f"Spawn{i+1}",(4,1,4),(x,3.2,130),c(255,80,80),props=hidden) for i,x in enumerate((-50,0,50))]
    cliffs=[part(n,(4,1,4),(x,3.2,30),c(255,80,80),props=hidden) for n,x in (("CliffLeft",-95),("CliffRight",95))]
    return folder("EnemySpawns",[folder("Sea",sea),folder("Cliffs",cliffs)])

def hill_r(x,z): return math.hypot(x-HILL_CENTER[0],z-HILL_CENTER[1])

def top_at(x,z,moat_floor):
    r=hill_r(x,z)
    if r>OUTER: return GROUND_Y
    if r>INNER: return moat_floor
    return GROUND_Y+STEP*min(STEPS,int(INNER-r)+1)

def ground_grid(moat_floor,colors,bottom=-12):
    """Columns of CELL studs merged along X per row: (name, x0, x1, z, top). `colors(top, x, z)` -> (rgb, material)."""
    parts=[]; n=0
    z=FIELD_Z[0]
    while z<FIELD_Z[1]:
        zc=z+CELL/2; x=FIELD_X[0]; run=None
        while x<=FIELD_X[1]:
            if x<FIELD_X[1]:
                xc=x+CELL/2; top=top_at(xc,zc,moat_floor); col=colors(top,xc,zc)
                key=(top,tuple(col[0]),col[1])
            else: key=None
            if run and key==run[0]: run[2]=x+CELL
            else:
                if run:
                    (top,rgb,mat),x0,x1=run
                    n+=1
                    kind="Hill" if top>GROUND_Y+0.01 else ("MoatFloor" if top<GROUND_Y-0.01 else "Field")
                    parts.append(part(kind,(x1-x0,top-bottom,CELL),((x0+x1)/2,(top+bottom)/2,zc),list(rgb),mat))
                run=[key,x,x+CELL] if key else None
            x+=CELL
        z+=CELL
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

def bridges(angles,deck,deck_mat,rail,rail_mat,moat_floor):
    out=[]; decor=[]
    length=OUTER-INNER+8; mid=(INNER+OUTER)/2
    for i,a in enumerate(angles):
        dx,dz=math.sin(math.radians(a)),math.cos(math.radians(a))
        cx,cz=HILL_CENTER[0]+dx*mid,HILL_CENTER[1]+dz*mid
        inside=[]  # rails and posts: hidden with the bridge block when its model loads
        for s in (-1,1):
            px,pz=cx+dz*s*(BRIDGE_WIDTH/2+0.4),cz-dx*s*(BRIDGE_WIDTH/2+0.4)
            inside.append(part("Rail",(0.8,1.2,length-6),(px,GROUND_Y+0.85,pz),rail,rail_mat,turn=a))
            for k in (-1,1):
                ex,ez=px+dx*k*(length/2-3),pz+dz*k*(length/2-3)
                inside.append(part("Post",(1.4,2.6,1.4),(ex,GROUND_Y+1.3,ez),rail,rail_mat,turn=a))
            # pillars under the bridge
            decor.append(part(f"Pillar{i+1}",(1.6,abs(moat_floor)+0.5,1.6),(px-dx*0,moat_floor/2,pz),rail,rail_mat,turn=a))
        out.append(part(f"Bridge{i+1}",(BRIDGE_WIDTH,1,length),(cx,GROUND_Y+0.25-0.5,cz),deck,deck_mat,children=inside,turn=a))
    return out,decor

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
    y=height/2
    return model("Walls",[
        part("WallLeft",(20,height,250),(-132,y,25),color,material),
        part("WallRight",(20,height,250),(132,y,25),color,material),
        part("WallBack",(284,height,14),(0,y,-103),color,material),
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

def sea(color,material,props=None):
    return part("Sea",(260,4,150),(0,GROUND_Y-2,FIELD_Z[1]+75),color,material,props)

ON_FIELD=lambda x,z: top_at(x,z,-4)
LANTERN_POINTS=[(-18,4),(18,4),(-26,-48),(26,-48),(-60,40),(60,40),(-90,-20),(90,-20)]

# ---------------------------------------------------------------------------------------------
# 1 Neon-vuurtoren: a dark harbour of metal plates with neon lines, a moat of glowing water (slows
# you), one bridge at the front.
def neon():
    PLATE=c(38,40,52); PLATE_L=c(52,56,72); HILLC=c(46,50,66); HILL_EDGE=c(64,70,92); FLOOR=c(20,22,30)
    CYAN=c(60,230,255); PINK=c(255,70,200)
    def colors(top,x,z):
        if top<GROUND_Y-0.01: return (FLOOR,METAL)
        if top>GROUND_Y+0.01:
            return (HILL_EDGE if int(round((top-GROUND_Y)/STEP))%2==0 else HILLC, METAL)
        return (PLATE_L if int(z//8)%2==0 else PLATE, METAL)
    floor=-4
    ground=ground_grid(floor,colors)
    water=moat_fill(-1.2,"Water",c(40,170,220),NEON,dict(GHOST,Transparency=0.35),bottom=floor)
    br,br_decor=bridges([0],c(70,74,92),METAL,CYAN,NEON,floor)
    decor=[]
    # neon lines on the field, rings round the hill
    for i,x in enumerate((-80,-40,40,80)):
        decor.append(part(f"Line{i}",(0.6,0.06,150),(x,GROUND_Y+0.03,15),CYAN if i%2 else PINK,NEON,GHOST))
    for i,r in enumerate((INNER-0.6,OUTER+0.6)):
        for k in range(36):
            a=math.radians(k*10+5)
            decor.append(part(f"Ring{i}_{k}",(0.6,0.12,2*r*math.sin(math.radians(5))+0.2),
                (HILL_CENTER[0]+math.sin(a)*r,(GROUND_Y+STEP if i==0 else GROUND_Y)+0.06,HILL_CENTER[1]+math.cos(a)*r),CYAN,NEON,GHOST,turn=k*10+5))
    # skyline behind the walls
    for i,(x,z,w,h) in enumerate([(-150,-60,24,70),(-150,0,20,50),(-150,60,26,90),(150,-40,22,80),(150,30,24,60),(150,90,20,45),(-70,-125,30,65),(0,-130,26,95),(70,-125,30,55)]):
        decor.append(part(f"Tower{i}",(w,h,w),(x,h/2,z),c(28,30,42),METAL,GHOST))
        for k in range(int(h//12)):
            decor.append(part(f"Window{i}_{k}",(w+0.2,0.6,w+0.2),(x,8+k*12,z),PINK if (i+k)%3==0 else CYAN,NEON,GHOST))
    props=[]
    for i,(x,z,t) in enumerate([(-45,70,0),(45,70,180),(-95,-40,90),(92,45,270)]):
        props.append(prop("NeonCrates",x,z,t,[part("Crates",(6,5.5,3.5),(x,GROUND_Y+2.75,z),c(70,74,92),METAL,turn=t)]))
    for i,(x,z,t) in enumerate([(-100,60,60),(100,-60,240)]):
        props.append(prop("NeonSign",x,z,t,[part("SignBoard",(12,6,1),(x,GROUND_Y+11,z),c(40,42,56),METAL,turn=t),
            part("SignLegs",(10,8,1),(x,GROUND_Y+4,z),c(40,42,56),METAL,dict(GHOST,Transparency=1),turn=t)]))
    lh=lighthouse(c(225,228,240),c(60,230,255))
    return [lh,wave_bell(),enemy_spawns(),player_spawn(),moat_info(br),folder("Props",props),
        model("Ground",ground+[sea(c(15,30,55),SMOOTH,{"Transparency":0.1})]),folder("Water",water),
        model("Decor",br_decor+decor),model("Lanterns",lanterns(LANTERN_POINTS,c(50,52,64),ON_FIELD_HILL)),walls(c(30,32,44),METAL,18)]

# ---------------------------------------------------------------------------------------------
# 2 Vulkaanvuurtoren: black basalt, the moat is lava (burns you), two stone bridges.
def volcano():
    BAS=c(42,36,38); BAS_L=c(70,60,58); HILLC=c(56,48,48); FLOOR=c(90,30,15)
    LAVA=c(255,110,30); LAVA_D=c(230,70,20)
    def colors(top,x,z):
        if top<GROUND_Y-0.01: return (FLOOR,CRACKED_LAVA)
        if top>GROUND_Y+0.01: return (HILLC if int(round((top-GROUND_Y)/STEP))%2 else BAS_L, BASALT)
        return (BAS_L if int(z//6)%5==0 else BAS, BASALT)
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
    return [lh,wave_bell(),enemy_spawns(),player_spawn(),moat_info(br),folder("Props",props),
        model("Ground",ground+[sea(c(160,50,20),CRACKED_LAVA)]),folder("Lava",lava),
        model("Decor",br_decor+decor),model("Lanterns",lanterns(LANTERN_POINTS,c(50,45,45),ON_FIELD_HILL)),walls(BAS,BASALT,18)]

# ---------------------------------------------------------------------------------------------
# 3 Maanbasis: pale dust, the moat is a deep empty trench (low gravity: jump out), two bridges.
def moon():
    DUST=c(150,150,160); DUST_D=c(125,125,135); RIM=c(175,175,185); FLOOR=c(70,70,80)
    GLASSC=c(170,220,255); PANEL=c(220,222,228); EARTH=c(60,120,220)
    def colors(top,x,z):
        if top<GROUND_Y-0.01: return (FLOOR,SLATE)
        if top>GROUND_Y+0.01: return (RIM if int(round((top-GROUND_Y)/STEP))%2 else DUST, SLATE)
        return (DUST_D if int(z//6)%4==0 else DUST, SLATE)
    floor=-9
    ground=ground_grid(floor,colors,bottom=-14)
    br,br_decor=bridges([-70,70],PANEL,METAL,c(110,115,125),METAL,floor)
    decor=[]
    for i,(x,z,r) in enumerate([(-80,60,12),(70,75,9),(-60,-70,8),(85,-55,10),(30,120,7),(-100,10,6)]):
        decor.append(cylinder(f"CraterRim{i}",1.4,r,(x,GROUND_Y,z),RIM,SLATE))
        decor.append(cylinder(f"CraterFloor{i}",1.5,r-2.5,(x,GROUND_Y-0.05,z),FLOOR,SLATE))
    props=[]
    for i,(x,z,t) in enumerate([(-95,-60,60),(95,-75,300)]):  # habitats (9 studs round, like the model)
        props.append(prop("MoonDome",x,z,t,[ball("Dome",18,(x,GROUND_Y,z),GLASSC,GLASS,{"Transparency":0.35}),
            cylinder("DomeBase",1,9.5,(x,GROUND_Y+0.5,z),PANEL,METAL)]))
    props.append(prop("MoonDish",22,-48,200,[part("DishPost",(1.2,8,1.2),(22,HILL_TOP+4,-48),PANEL,METAL),
        cylinder("Dish",0.6,4,(22,HILL_TOP+8.4,-48),PANEL,METAL,{"CanCollide":False})],y=HILL_TOP))
    for i,(x,z,t) in enumerate([(-30,95,20),(105,40,130),(-110,-20,250)]):
        props.append(prop("MoonRock",x,z,t,[part("Rock",(7,3.4,5.5),(x,GROUND_Y+1.7,z),DUST_D,SLATE,turn=t)]))
    props.append(prop("Rover",60,100,35,[part("Rover",(8,7,9),(60,GROUND_Y+3.5,100),PANEL,METAL,turn=35)]))
    sky=[ball("Earth",60,(-120,220,420),EARTH,SMOOTH,GHOST),ball("EarthCloud",61,(-118,222,418),c(240,245,255),SMOOTH,dict(GHOST,Transparency=0.6))]
    lh=lighthouse(c(225,225,230),c(120,125,135))
    return [lh,wave_bell(),enemy_spawns(),player_spawn(),moat_info(br),folder("Props",props),
        model("Ground",ground+[sea(DUST,SLATE)]),
        model("Decor",br_decor+decor),model("Sky",sky),model("Lanterns",lanterns(LANTERN_POINTS,c(110,115,125),ON_FIELD_HILL)),walls(DUST_D,SLATE,18)]

def box_prop(kind,x,z,turn,size,color,material,solid=True,y=None):
    """A prop with one block of `size` (its feet at the marker) as placeholder and collision."""
    y=GROUND_Y if y is None else y
    props=None if solid else dict(GHOST)
    return prop(kind,x,z,turn,[part(kind+"Block",size,(x,y+size[1]/2,z),color,material,props,turn=turn)],y=y)

def roll_dome(radius,from_z,to_z,glass,rib):
    """Half a tube over the field from flat panels (a ball is invisible from inside)."""
    out=[]; count=10; step=180/count
    width=round(2*radius*math.tan(math.radians(step/2))+0.5,2); mid=(from_z+to_z)/2
    for i in range(count):
        a=step*(i+0.5); x=radius*math.cos(math.radians(a)); y=radius*math.sin(math.radians(a))
        out.append(part(f"Glass{i+1}",(width,0.6,to_z-from_z),(x,y,mid),glass,SMOOTH,dict(GHOST,Transparency=0.7),roll=a+90))
        for z in (from_z,mid,to_z):
            out.append(part(f"Rib{i+1}",(width,2.5,3),(x,y,z),rib,METAL,dict(GHOST),roll=a+90))
    return out

def in_rect(x,z,rects):
    return any(x0<=x<=x1 and z0<=z<=z1 for x0,x1,z0,z1 in rects)

# ---------------------------------------------------------------------------------------------
# 4 Poolvuurtoren: snow with slippery ice fields (material Ice), a moat of freezing water (slows
# you), two wooden bridges; igloos, pines and icebergs in the frozen sea.
def polar():
    SNOWC=c(236,242,248); SNOW_D=c(205,215,228); ICEC=c(160,210,236); FLOOR=c(60,110,150)
    ICE_RECTS=[(-34,34,58,90),(-96,-58,-4,40),(58,96,-4,40)]
    def colors(top,x,z):
        if top<GROUND_Y-0.01: return (FLOOR,GLACIER)
        if top>GROUND_Y+0.01: return (SNOW_D if int(round((top-GROUND_Y)/STEP))%2 else SNOWC, SNOW)
        if in_rect(x,z,ICE_RECTS): return (ICEC,ICE)
        return (SNOW_D if int(z//8)%3==0 else SNOWC, SNOW)
    floor=-4
    ground=ground_grid(floor,colors)
    water=moat_fill(-1.2,"Water",c(120,190,230),SMOOTH,dict(GHOST,Transparency=0.3),bottom=floor)
    br,br_decor=bridges([-50,50],c(122,86,52),WOOD,c(78,54,32),WOOD,floor)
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
    return [lh,wave_bell(),enemy_spawns(),player_spawn(),moat_info(br),folder("Props",props),
        model("Ground",ground+[sea(c(200,225,240),GLACIER)]),folder("Water",water),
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
    floor=-5
    ground=ground_grid(floor,colors)
    water=moat_fill(-1.0,"Water",c(40,120,170),SMOOTH,dict(GHOST,Transparency=0.35),bottom=floor)
    for i,(w,d,x,z) in enumerate([(30,30,-90,60),(30,30,90,60)]):
        water.append(part(f"Pool{i+1}",(w,0.6,d),(x,GROUND_Y+0.1,z),c(60,150,200),SMOOTH,dict(GHOST,Transparency=0.35,Attributes={"SlowWater":True})))
    br,br_decor=bridges([-60,0,60],c(62,90,102),METAL,c(176,138,58),METAL,floor)
    props=[]
    for i,(x,z) in enumerate([(-70,20),(72,15),(-45,-70),(60,-72),(-100,110),(105,115),(-30,88),(34,90)]):
        props.append(box_prop("Coral" if i%2 else "CoralB",x,z,i*41,(3,7,3),c(224,96,138),SMOOTH))
    for i,(x,z) in enumerate([(-108,-10),(-104,30),(108,-6),(104,32),(-80,-88),(82,-86)]):
        props.append(box_prop("Kelp",x,z,i*53,(3,14,2),c(62,138,74),SMOOTH,solid=False))
    for i,(x,z,t) in enumerate([(-112,80,60),(112,82,300)]):
        props.append(box_prop("Clam",x,z,t,(8,3,7),c(200,168,200),SMOOTH))
    whale=[part("WhaleBody",(30,26,80),(-210,110,120),c(40,60,80),SMOOTH,GHOST),
           part("WhaleTail",(46,5,18),(-210,114,70),c(40,60,80),SMOOTH,GHOST)]
    lh=lighthouse(c(200,215,215),c(40,130,140))
    return [lh,wave_bell(),enemy_spawns(),player_spawn(),moat_info(br),folder("Props",props),
        model("Ground",ground+[sea(c(30,50,70),SAND)]),folder("Water",water),
        model("Decor",br_decor+whale),model("Dome",roll_dome(140,-95,145,c(120,200,230),c(60,80,90))),
        model("Lanterns",lanterns(LANTERN_POINTS,c(62,90,102),ON_FIELD_HILL)),walls(REEF,ROCK,10)]

# ---------------------------------------------------------------------------------------------
# 6 Woestijnvuurtoren: sand and sandstone, the moat is quicksand (slows), three stone bridges;
# obelisks, ruins, an oasis with palms and pyramids far away. Sandstorms: DefenseLocations.
def desert():
    SANDC=c(222,196,140); SAND_D=c(200,172,118); STONE=c(210,180,122); STONE_D=c(166,138,86); QUICK=c(170,130,80)
    def colors(top,x,z):
        if top<GROUND_Y-0.01: return (STONE_D,SANDSTONE)
        if top>GROUND_Y+0.01: return (STONE if int(round((top-GROUND_Y)/STEP))%2 else STONE_D, SANDSTONE)
        return (SAND_D if int(z//7)%4==0 else SANDC, SAND)
    floor=-4
    ground=ground_grid(floor,colors)
    water=moat_fill(-0.8,"Water",QUICK,SAND,dict(GHOST),bottom=floor)
    br,br_decor=bridges([-80,0,80],STONE,SANDSTONE,STONE_D,SANDSTONE,floor)
    props=[]
    for i,(x,z) in enumerate([(-28,80),(28,80),(-75,-5),(75,-8)]):
        props.append(box_prop("Obelisk",x,z,0,(4,20,4),STONE,SANDSTONE))
    for i,(x,z) in enumerate([(-45,55),(45,58),(-100,40),(98,48)]):
        props.append(box_prop("Column",x,z,i*67,(6,9,6),STONE,SANDSTONE))
    oasis=[part("OasisWater",(28,0.2,20),(88,GROUND_Y+0.05,-62),c(60,170,180),NEON,GHOST)]
    for i,(x,z) in enumerate([(72,-70),(104,-55),(92,-80),(100,-38),(-96,-70)]):
        props.append(box_prop("Palm",x,z,i*71,(1.6,13,1.6),c(138,106,64),WOOD))
    for i,(x,z,t) in enumerate([(0,320,0),(-170,270,30),(165,280,-20)]):
        layers=[part(f"Layer{k+1}",(110-k*20,10,110-k*20),(x,GROUND_Y+5+k*10,z),STONE if k%2 else STONE_D,SANDSTONE,dict(GHOST),turn=t) for k in range(6)]
        props.append(prop("Pyramid",x,z,t,layers))
    lh=lighthouse(c(215,190,140),c(50,130,140))
    return [lh,wave_bell(),enemy_spawns(),player_spawn(),moat_info(br),folder("Props",props),
        model("Ground",ground+[sea(SANDC,SAND),part("FarSand",(900,0.2,500),(0,0.02,395),SANDC,SAND,GHOST)]),folder("Water",water),
        model("Decor",br_decor+oasis),model("Lanterns",lanterns(LANTERN_POINTS,STONE_D,ON_FIELD_HILL)),walls(STONE_D,SANDSTONE,16)]

# ---------------------------------------------------------------------------------------------
# 7 Spookvuurtoren: a dark graveyard (everyone has a flashlight), the moat is black swamp water
# (slows) with mist, three rotten bridges; rows of graves, a crypt, dead trees and pumpkins.
def ghost():
    GRASSC=c(52,64,50); GRASS_D=c(42,52,42); HILLC=c(60,62,64); HILL_D=c(48,50,54); FLOOR=c(20,24,22)
    MIST=c(140,200,170)
    def colors(top,x,z):
        if top<GROUND_Y-0.01: return (FLOOR,GROUND)
        if top>GROUND_Y+0.01: return (HILLC if int(round((top-GROUND_Y)/STEP))%2 else HILL_D, SLATE)
        if abs(x)<7 and z>OUTER+HILL_CENTER[1]: return (c(62,50,40),GROUND)  # the path to the bridge
        return (GRASS_D if int(z//6)%3==0 else GRASSC, GRASS)
    floor=-4
    ground=ground_grid(floor,colors)
    water=moat_fill(-1.2,"Water",c(30,44,40),SMOOTH,dict(GHOST,Transparency=0.15),bottom=floor)
    mist=[part(f"Mist{k}",(14,0.6,14),(HILL_CENTER[0]+math.sin(math.radians(k*30))*46,0.1,HILL_CENTER[1]+math.cos(math.radians(k*30))*46),
               MIST,NEON,dict(GHOST,Transparency=0.85),turn=k*30) for k in range(12)]
    br,br_decor=bridges([-90,0,90],c(94,80,70),WOOD,c(58,48,40),WOOD,floor)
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
    moon=[ball("PaleMoon",90,(180,320,800),c(220,230,210),NEON,GHOST)]
    lh=lighthouse(c(95,100,105),c(45,70,65))
    return [lh,wave_bell(),enemy_spawns(),player_spawn(),moat_info(br),folder("Props",props),
        model("Ground",ground+[sea(c(20,26,30),SMOOTH)]),folder("Water",water),
        model("Decor",br_decor+mist),model("Sky",moon),model("Lanterns",lanterns([(-22,-6),(22,-6)],c(40,40,44),ON_FIELD_HILL)),walls(c(48,50,54),SLATE,14)]

# ---------------------------------------------------------------------------------------------
# 8 Jungletempel: a clearing in the jungle, the moat is a poison swamp (Map.PoisonClouds: hurts
# players), three bridges (one at the back); big trees, totems, ferns, and the temple far away.
def jungle():
    FLOORC=c(70,100,52); FLOOR_D=c(58,84,44); HILLC=c(138,138,110); HILL_D=c(100,104,78); POISON=c(140,230,60)
    def colors(top,x,z):
        if top<GROUND_Y-0.01: return (c(50,60,30),MUD)
        if top>GROUND_Y+0.01: return (HILLC if int(round((top-GROUND_Y)/STEP))%2 else HILL_D, COBBLE)
        return (FLOOR_D if int(z//6)%3==0 else FLOORC, GRASS)
    floor=-4
    ground=ground_grid(floor,colors)
    poison=moat_fill(-1.2,"Poison",POISON,NEON,dict(GHOST,Transparency=0.45),bottom=floor)
    for k in range(0,len(poison),8): poison[k]["Children"]=[light(26,0.6,POISON)]
    br,br_decor=bridges([-35,35,150],c(106,74,46),WOOD,c(176,148,102),WOOD,floor)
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
    return [lh,wave_bell(),enemy_spawns(),player_spawn(),moat_info(br),folder("Props",props),
        model("Ground",ground+[sea(FLOORC,GRASS),part("FarJungle",(700,0.2,400),(0,0.02,345),FLOOR_D,GRASS,GHOST)]),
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
    br,br_decor=bridges([-45,45,-135,135],MARBLE,MARBLE_MAT,c(216,174,64),METAL,floor)
    props=[]
    for i,(x,z,broken) in enumerate([(-36,48,0),(36,48,0),(-36,78,1),(36,78,0),(-70,100,1),(70,100,0),(-78,-15,0),(78,-20,1),(-100,40,1),(100,45,0)]):
        kind="MarbleColumnB" if broken else "MarbleColumn"
        props.append(box_prop(kind,x,z,i*31,(3.5,13 if not broken else 8,3.5),MARBLE,MARBLE_MAT))
    for i,(x,z,t) in enumerate([(0,90,0),(-90,-70,60),(92,-66,-60)]):
        props.append(prop("MarbleArch",x,z,t,[part("ArchLeft",(2.5,11,2),(x-math.cos(math.radians(t))*6.5,GROUND_Y+5.5,z+math.sin(math.radians(t))*6.5),MARBLE,MARBLE_MAT,turn=t),
            part("ArchRight",(2.5,11,2),(x+math.cos(math.radians(t))*6.5,GROUND_Y+5.5,z-math.sin(math.radians(t))*6.5),MARBLE,MARBLE_MAT,turn=t)]))
    for i,(x,y,z,t) in enumerate([(-190,-10,60,20),(195,0,110,100),(-60,-14,220,0),(80,-8,260,60),(-150,30,280,140),(0,-16,-170,0),(210,40,-40,80)]):
        props.append(box_prop("CloudPuff",x,z,t,(90,30,46),CLOUD,SMOOTH,solid=False,y=y))
    for i,(x,y,z,t) in enumerate([(-170,60,170,0),(160,75,210,90),(30,105,320,40)]):
        props.append(box_prop("FloatingIslet",x,z,t,(40,40,40),c(150,145,135),SLATE,solid=False,y=y))
    lh=lighthouse(c(235,235,245),c(90,130,215))
    return [lh,wave_bell(),enemy_spawns(),player_spawn(),moat_info(br),folder("Props",props),
        model("Ground",ground+[part("CloudSea",(1800,0.2,1800),(0,-2,25),c(208,216,230),SMOOTH,GHOST)]),folder("Water",water),
        model("Decor",br_decor),model("Lanterns",lanterns(LANTERN_POINTS,MARBLE_S,ON_FIELD_HILL)),walls(CLOUD,SMOOTH,9)]

# ---------------------------------------------------------------------------------------------
# 10 De Afgrond: black stone with glowing cracks (dark, ghosts: DefenseLocations), the moat is a rift
# of void energy (Map.Lava: hurts), four stone bridges; crystals, spires and torn rocks in the air.
def abyss():
    VOID=c(42,36,52); VOID_D=c(26,22,34); VOID_L=c(60,52,74); RIFT=c(180,90,255)
    def colors(top,x,z):
        if top<GROUND_Y-0.01: return (c(60,20,90),NEON)
        if top>GROUND_Y+0.01: return (VOID if int(round((top-GROUND_Y)/STEP))%2 else VOID_L, BASALT)
        return (VOID_D if int(z//6)%3==0 else VOID, SLATE)
    floor=-5
    ground=ground_grid(floor,colors)
    rift=moat_fill(-1.8,"Lava",RIFT,NEON,dict(GHOST,Transparency=0.4),bottom=floor)
    for k in range(0,len(rift),8): rift[k]["Children"]=[light(30,0.8,RIFT)]
    br,br_decor=bridges([0,90,-90,180],VOID_L,BASALT,VOID_D,BASALT,floor)
    props=[]
    for i,(x,z) in enumerate([(-60,40),(62,48),(-95,90),(98,95),(-65,-62),(70,-65),(-30,95),(30,92)]):
        props.append(box_prop("Crystal" if i%2 else "CrystalB",x,z,i*43,(4,7,3),RIFT,NEON))
    for i,(x,z) in enumerate([(-100,40),(102,30),(-40,85),(42,80),(-110,-60),(108,-58)]):
        props.append(box_prop("Spire",x,z,i*57,(4.5,19,4.5),VOID,BASALT))
    for i,(x,y,z,t) in enumerate([(-120,75,190,0),(110,60,170,90),(20,110,260,30)]):
        props.append(box_prop("TornRock",x,z,t,(46,40,46),VOID,BASALT,solid=False,y=y))
    sky=[part("Rift",(10,150,2),(0,110,420),RIFT,NEON,GHOST),part("RiftLeft",(5,90,2),(-9,100,421),c(255,60,90),NEON,GHOST),
         part("RiftRight",(5,100,2),(9,125,421),c(255,60,90),NEON,GHOST)]
    lh=lighthouse(c(50,45,60),c(120,50,190))
    return [lh,wave_bell(),enemy_spawns(),player_spawn(),moat_info(br),folder("Props",props),
        model("Ground",ground+[part("Void",(1800,0.2,1800),(0,-3,25),c(8,5,14),SMOOTH,GHOST)]),folder("Lava",rift),
        model("Decor",br_decor),model("Sky",sky),model("Lanterns",lanterns([(-22,-6),(22,-6)],VOID_D,ON_FIELD_HILL)),walls(VOID_D,BASALT,20)]

def ON_FIELD_HILL(x,z):
    t=top_at(x,z,-4)
    return t if t>=GROUND_Y else GROUND_Y

MAPS={"NeonLighthouse":neon,"VolcanoLighthouse":volcano,"MoonBase":moon,
      "PolarLighthouse":polar,"UnderwaterDome":underwater,"DesertLighthouse":desert,
      "GhostLighthouse":ghost,"JungleTemple":jungle,
      "CloudIsland":clouds,"TheAbyss":abyss}

if __name__=="__main__":
    import sys
    only=sys.argv[1:]
    for name,build in MAPS.items():
        if only and name not in only: continue
        children=build()
        n=sum(1 for _ in json.dumps(children).split('"ClassName": "Part"'))-1
        with open(os.path.join(OUT,name+".model.json"),"w",encoding="utf-8",newline="\n") as f:
            json.dump({"ClassName":"Model","Children":children},f,separators=(",",":"))
            f.write("\n")
        print(name,"parts",json.dumps(children).count('"ClassName": "Part"'))
