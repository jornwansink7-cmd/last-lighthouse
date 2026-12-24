# Generates the Schrootexpeditie maps in src/world/ExpeditionMaps/ (grey blocks).
# Run: python tools/generate_expedition_maps.py
# Each map is a Model with (see expedition/server/ExpeditionMatchService):
#   StartSpawn              where players start (its front looks into the map)
#   Loot/<kind>             parts with a search prompt; kind = a key of Config/Expeditions.loot
#   Spawns/<parts>          where roaming groups appear
#   Boss/Spawn              where the area's boss waits (optional)
#   Extraction/Beacon       "Boot roepen"
#   Extraction/Zone         stand in here when the boat is there (invisible)
#   Extraction/Boat         hidden until the boat arrives
#   Lanterns/<parts>        lights (coloured by the theme)
#   PoisonClouds/<parts>    toxic pools that hurt players (match/server/HazardService)
# Roblox: +X east, +Z north. The sea is in the north.
# Areas 1 and 2 are in tools/expedition_outskirts.py and expedition_factory.py and use voxel models (Map.Props).
import json, math, os, random, sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode=True
from expedition_outskirts import outskirts
from expedition_factory import factory

PLASTIC=256; SMOOTH=272; WOOD=512; WOODPLANKS=528; SLATE=800; CONCRETE=816; BRICK=848; COBBLE=880; CORRODED=1040
DIAMOND=1056; METAL=1088; GRASS=1280; NEON=288; ASPHALT=1376; FABRIC=1312; GROUND=1360
def c(r,g,b): return [r/255,g/255,b/255]
GREY=c(120,120,124); GREY_D=c(70,70,76); GREY_L=c(165,165,168); ROAD=c(48,50,56); WALK=c(118,116,110); GRASSC=c(58,76,48)
RUST=c(140,82,50); BURNT=c(45,40,38); WOODC=c(110,80,52); WOOD_D=c(72,54,38); WARM=c(255,190,100); RED=c(200,55,45)
WATER=c(35,60,95); WHITE=c(222,220,212); HEDGE=c(48,70,40); LEAF=c(70,95,52); TRUNK=c(80,60,42); BLUE=c(60,80,120)
SHOP=c(200,195,185)
WALLS=[c(150,120,100),c(160,150,135),c(120,110,105),c(140,100,85),c(175,170,160)]
ROOFS=[c(90,50,45),c(60,62,70),c(80,70,60)]
HIDDEN={"Transparency":1,"CanCollide":False,"CanQuery":False,"CanTouch":False}
GHOST={"CanCollide":False,"CanQuery":False,"CanTouch":False}

def part(name,size,pos,color,material=PLASTIC,props=None,children=None,turn=0,tilt=0):
    a=math.radians(turn); b=math.radians(tilt)
    ca,sa,cb,sb=math.cos(a),math.sin(a),math.cos(b),math.sin(b)
    rot=[[ca,sa*sb,sa*cb],[0,cb,-sb],[-sa,ca*sb,ca*cb]] # turn around Y, then tilt around the part's own X
    p={"Name":name,"ClassName":"Part","Properties":{"Anchored":True,"Size":[round(v,3) for v in size],
        "CFrame":{"CFrame":{"position":[round(v,3) for v in pos],"orientation":[[round(v,4) for v in r] for r in rot]}},
        "Color":color,"Material":{"Enum":material},"TopSurface":{"Enum":0},"BottomSurface":{"Enum":0}}}
    if props: p["Properties"].update(props)
    if children: p["Children"]=children
    return p
def light(rng,bright,color): return {"Name":"Light","ClassName":"PointLight","Properties":{"Range":rng,"Brightness":bright,"Color":color,"Shadows":False}}
def model(name,children): return {"Name":name,"ClassName":"Model","Children":children}
def folder(name,children): return {"Name":name,"ClassName":"Folder","Children":children}

# A straight wall from a to b (along X or Z) with holes: (centre along the wall, width, bottom, top).
def wall(name,axis,fixed,a,b,h,t,color,holes=(),material=BRICK):
    parts=[]; cuts=sorted(holes); edges=[a]
    for cen,w,_,_ in cuts: edges+=[cen-w/2,cen+w/2]
    edges.append(b)
    def put(n,lo,hi,y0,y1):
        if hi-lo<0.05 or y1-y0<0.05: return
        mid=(lo+hi)/2; size=(hi-lo,y1-y0,t) if axis=="x" else (t,y1-y0,hi-lo)
        pos=(mid,(y0+y1)/2,fixed) if axis=="x" else (fixed,(y0+y1)/2,mid)
        parts.append(part(n,size,pos,color,material))
    for i in range(0,len(edges),2): put(f"{name}{i//2}",edges[i],edges[i+1],0,h)
    for k,(cen,w,y0,y1) in enumerate(cuts):
        put(f"{name}Below{k}",cen-w/2,cen+w/2,0,y0)
        put(f"{name}Above{k}",cen-w/2,cen+w/2,y1,h)
    return parts

def wreck(rnd,loot,x,z,turn):
    col=rnd.choice([RUST,BURNT,c(90,30,30),c(50,70,100),c(150,150,140)])
    loot.append(part("Wreck",(4.6,2.4,8.6),(x,1.3,z),col,CORRODED,turn=turn))

def street_lamp(name,x,z,working,lean=0):
    post=part(f"{name}Post",(0.6,9,0.6),(x,4.5,z),GREY_D,METAL,tilt=lean)
    if lean: return [post]
    head=part(f"{name}Lamp",(1.6,0.8,1.6),(x,9.2,z),WARM if working else GREY_D,NEON if working else METAL,
              props={"CanCollide":False},children=[light(34,0.9,WARM)] if working else None)
    return [post,head]

# ---------------------------------------------------------------- shared by the last grey map
TOXIC=c(120,200,40); YELLOW=c(220,170,40); SODIUM=c(255,170,80); STEEL=c(105,110,118); STEEL_D=c(62,66,72)

# A big hall: tall walls, roller doors (holes), a row of high windows, a roof and hanging lamps.
# doors = list of (side, centre along that side, width); side = "S", "N", "W" or "E".
def hall(name,x,z,w,d,h,doors,col,lanterns,lamp_rows=2):
    t=1.2; p=[part("Floor",(w,0.4,d),(x,0.2,z),c(92,92,90),CONCRETE)]
    holes={"S":[],"N":[],"W":[],"E":[]}
    for side,cen,width in doors: holes[side].append((cen,width,0,min(h-3,12)))
    for side in ("W","E"):
        span=d-2*t; n=int(span//14)
        for i in range(n): holes[side].append((z-span/2+14*(i+0.5),6,h-6,h-2.5))
    p+=wall("South","x",z-d/2+t/2,x-w/2,x+w/2,h,t,col,holes["S"],material=METAL)
    p+=wall("North","x",z+d/2-t/2,x-w/2,x+w/2,h,t,col,holes["N"],material=METAL)
    p+=wall("West","z",x-w/2+t/2,z-d/2+t,z+d/2-t,h,t,col,holes["W"],material=METAL)
    p+=wall("East","z",x+w/2-t/2,z-d/2+t,z+d/2-t,h,t,col,holes["E"],material=METAL)
    p.append(part("Roof",(w+1,1,d+1),(x,h+0.5,z),STEEL_D,CORRODED))
    for i in range(int(d//12)): p.append(part(f"Beam{i}",(w-2,1,1),(x,h-0.6,z-d/2+6+12*i),STEEL,METAL))
    for r in range(lamp_rows):
        lx=x-w/4+r*(w/2) if lamp_rows==2 else x
        for j in range(int(d//28)):
            lz=z-d/2+14+28*j
            lanterns.append(part(f"{name}Lamp{r}_{j}",(2.4,0.6,2.4),(lx,h-1.6,lz),SODIUM,NEON,props={"CanCollide":False},children=[light(40,0.8,SODIUM)]))
    return p

def ramp_to(name,x,z0,z1,top,width=5):
    run=z1-z0; length=math.hypot(run,top); ang=math.degrees(math.atan2(top,run))
    return part(name,(width,0.6,length),(x,top/2,(z0+z1)/2),STEEL,DIAMOND,tilt=-ang)

# ---------------------------------------------------------------- Area 3: Militair onderzoekscomplex
OLIVE=c(85,95,62); OLIVE_D=c(58,66,44); SAND=c(170,150,105); CAMO=[c(85,95,62),c(110,100,70),c(60,66,46)]
LABWHITE=c(120,128,130); COLDLIGHT=c(200,230,255); LABGLOW=c(90,255,140)

def military():
    rnd=random.Random(37)
    world=[]; loot=[]; buildings=[]; props=[]; lanterns=[]; toxic=[]
    # Ground with a hole for the underground lab (x -35..35, z 20..80) and its ramp (x -8..8, z -10..20).
    for i,(x0,x1,z0,z1) in enumerate([(-165,165,-160,-10),(-165,165,80,150),(-165,-35,-10,80),(35,165,-10,80),(-35,-8,-10,20),(8,35,-10,20)]):
        world.append(part(f"Ground{i}",(x1-x0,4,z1-z0),((x0+x1)/2,-2,(z0+z1)/2),c(78,82,64),GROUND))
    world.append(part("Sea",(500,2,200),(0,-2.5,240),WATER,SMOOTH,props={"Transparency":0.25,**GHOST}))
    world.append(part("SeaFloor",(500,2,200),(0,-6,240),c(30,40,50),GROUND))
    world.append(part("Quay",(330,3,22),(0,-1.4,140),GREY,CONCRETE))
    for i,x in enumerate(range(-150,151,25)): world.append(part(f"Bollard{i}",(1,1.4,1),(x,0.8,149.5),GREY_D,METAL))
    # Fence with barbed wire and watchtowers in the corners.
    for i,(size,pos) in enumerate([((330,9,1),(0,4.5,-155)),((1,9,300),(-165,4.5,-5)),((1,9,300),(165,4.5,-5))]):
        world.append(part(f"Fence{i}",size,pos,c(120,125,120),METAL,props={"Transparency":0.55}))
        wire=(size[0],1,size[2]) ; world.append(part(f"Wire{i}",wire,(pos[0],9.5,pos[2]),c(70,72,70),METAL,props={"Transparency":0.3}))
    for i,(x,z) in enumerate([(-150,-140),(150,-140),(-150,120),(150,120),(-60,-140),(60,-140)]):
        t=[part("Leg0",(1,16,1),(x-3,8,z-3),WOOD_D,WOOD),part("Leg1",(1,16,1),(x+3,8,z-3),WOOD_D,WOOD),
           part("Leg2",(1,16,1),(x-3,8,z+3),WOOD_D,WOOD),part("Leg3",(1,16,1),(x+3,8,z+3),WOOD_D,WOOD),
           part("Deck",(8,0.6,8),(x,16,z),WOODC,WOODPLANKS),part("Roof",(9,0.6,9),(x,22,z),OLIVE_D,CORRODED)]
        for j,(dx,dz,w,d) in enumerate([(0,-4,8,0.4),(0,4,8,0.4),(-4,0,0.4,8),(4,0,0.4,8)]):
            t.append(part(f"Rail{j}",(max(w,0.4),2.4,max(d,0.4)),(x+dx,17.5,z+dz),WOOD_D,WOOD))
        if rnd.random()<0.7:
            lanterns.append(part(f"Search{i}",(1.6,1.6,2.4),(x,18.6,z),COLDLIGHT,NEON,props={"CanCollide":False},children=[light(55,1,COLDLIGHT)]))
        loot.append(part("Crate",(2.6,2.6,2.6),(x,17.6,z+1.5),OLIVE,WOOD))
        props.append(model(f"Watchtower{i}",t))
    world.append(part("RoadMain",(14,0.2,140),(0,0.1,-80),ROAD,ASPHALT))
    world.append(part("RoadRing",(300,0.2,12),(0,0.12,-60),ROAD,ASPHALT))
    world.append(part("RoadNorth",(12,0.2,60),(-100,0.1,110),ROAD,ASPHALT))
    world.append(part("RoadNorthRing",(260,0.2,12),(0,0.12,95),ROAD,ASPHALT))
    for s in (-1,1): world.append(part(f"GatePost{s}",(2,11,2),(s*9,5.5,-155),c(200,60,50),METAL))
    world.append(part("GateBar",(16,0.6,0.6),(4,6,-157),c(220,220,220),METAL,turn=0,tilt=0))

    # Barracks (west): four long buildings you can walk into, bunks and lockers inside.
    for n,z in enumerate((-115,-85,-35,-5)):
        x=-115
        b=hall(f"K{n}",x,z,34,14,9,[("N",x+8,4),("S",x-8,4)],rnd.choice(CAMO),lanterns,lamp_rows=1)
        for k,dx in enumerate((-13,-6,6,13)):
            b.append(part(f"Bunk{k}",(4,4.2,6),(x+dx,2.3,z+3),c(90,95,80),METAL))
            b.append(part(f"Mattress{k}",(3.6,0.5,5.6),(x+dx,4.5,z+3),c(150,150,130),FABRIC))
        for k,dx in enumerate((-12,-4,4,12)): b.append(part(f"Locker{k}",(3,6,1.4),(x+dx,3.2,z-5.6),c(80,90,80),METAL))
        loot.append(part("Crate",(2.6,2.6,2.6),(x+rnd.uniform(-10,10),1.7,z-2),OLIVE,WOOD))
        if rnd.random()<0.6: loot.append(part("Pile",(3,1.4,3),(x+rnd.uniform(-12,12),1.1,z+1),GREY_D,CORRODED))
        buildings.append(model(f"Barracks{n}",b))

    # Hangar (east) with a wrecked plane.
    hx,hz=110,-40
    hg=hall("H",hx,hz,56,60,16,[("W",hz,22),("N",hx,10)],c(95,100,92),lanterns)
    hg.append(part("PlaneBody",(5,5,26),(hx+4,3,hz+2),c(110,115,105),METAL,turn=8))
    hg.append(part("PlaneWing",(30,0.8,6),(hx+4,3.8,hz),c(100,105,95),METAL,turn=8))
    hg.append(part("PlaneTail",(0.8,6,4),(hx+6,6,hz+14),c(100,105,95),METAL,turn=8))
    loot.append(part("Wreck",(5,3,8),(hx+4,1.6,hz-10),c(110,115,105),CORRODED,turn=8))
    for k in range(6): loot.append(part("Crate",(2.6,2.6,2.6),(hx+rnd.uniform(-22,22),1.7,hz+rnd.uniform(-25,25)),OLIVE,WOOD))
    for k in range(4): loot.append(part("Pile",(3,1.4,3),(hx+rnd.uniform(-22,22),1.1,hz+rnd.uniform(-25,25)),GREY_D,CORRODED))
    hg.append(part("ToolWall",(1,6,20),(hx+26,4,hz+10),c(80,70,60),WOOD))
    buildings.append(model("Hangar",hg))

    # Helipad (north-east) with a crashed helicopter.
    px,pz=110,60
    props.append(part("Helipad",(30,0.3,30),(px,0.15,pz),c(90,92,90),CONCRETE))
    for k,(dx,dz,w,d) in enumerate([(-5,0,1.6,12),(5,0,1.6,12),(0,0,10,1.6)]):
        props.append(part(f"H{k}",(w,0.05,d),(px+dx,0.33,pz+dz),c(230,230,220),SMOOTH,props=GHOST))
    props.append(part("HeliBody",(6,5,12),(px+4,2.5,pz+2),OLIVE_D,METAL,turn=30,tilt=8))
    props.append(part("HeliTail",(1.4,1.4,12),(px+10,3,pz+12),OLIVE_D,METAL,turn=30))
    props.append(part("HeliRotor",(20,0.3,1),(px+3,5.6,pz+1),c(40,40,40),METAL,turn=70))
    loot.append(part("Wreck",(5,3,8),(px-6,1.6,pz-6),OLIVE,CORRODED,turn=-20))

    # Sandbag walls, tank traps, jeeps and trucks (searchable), ammo crates, a radar dish.
    for k,(x,z,w,turn) in enumerate([(-20,-30,14,0),(20,-30,14,0),(-50,10,12,90),(50,10,12,90),(-60,-75,10,0),(60,-75,10,0),
                                     (-30,105,12,0),(40,110,12,0),(-140,40,14,90),(140,-110,12,0)]):
        props.append(part(f"Sandbags{k}",(w,2.6,2.4),(x,1.3,z),SAND,FABRIC,turn=turn))
    for k in range(10):
        x,z=rnd.uniform(-140,140),rnd.uniform(-130,120)
        if abs(x)<40 and -15<z<85: continue
        for a in (0,60,120): props.append(part(f"Trap{k}_{a}",(0.8,0.8,5),(x,1.6,z),c(60,60,62),METAL,turn=a,tilt=35))
    for x,z,turn in [(-25,-95,10),(28,-110,80),(-80,-60,90),(75,-58,0),(-60,60,20),(-110,95,80),(60,120,95),(140,0,10),(-140,-30,0),(20,60,40)]:
        loot.append(part("Wreck",(4.8,3,8),(x,1.6,z),rnd.choice([OLIVE,OLIVE_D,SAND]),CORRODED,turn=turn))
    for k in range(36):
        x,z=rnd.choice([-1,1])*rnd.uniform(12,150),rnd.uniform(-140,125)
        if abs(x)<40 and -15<z<85: x+=rnd.choice([-1,1])*50
        loot.append(part("Pile" if k%2 else "Crate",(3,1.4,3) if k%2 else (2.6,2.6,2.6),(x,0.9 if k%2 else 1.4,z),GREY_D if k%2 else OLIVE,CORRODED if k%2 else WOOD))
    props.append(part("RadarPost",(2,14,2),(-110,7,60),GREY_D,METAL))
    props.append(part("RadarDish",(12,8,1),(-110,15,60),c(190,195,190),METAL,turn=30,tilt=-25))
    props.append(part("CommsHut",(10,7,10),(-110,3.5,48),OLIVE_D,CONCRETE))

    # The underground lab: a ramp down, a bunker of 70 x 60 with tanks, cages, computers and the vault.
    floor=-12
    world.append(part("RampRoad",(16,0.6,math.hypot(30,12)),(0,-6,5),ROAD,ASPHALT,tilt=math.degrees(math.atan2(12,30))))
    for s in (-1,1): world.append(part(f"RampWall{s}",(1,12,30),(s*8.5,-6,5),c(110,112,108),CONCRETE))
    for s in (-1,1): world.append(part(f"RampRail{s}",(0.5,1.2,30),(s*8.5,0.6,5),c(220,190,40),METAL))
    lab=[part("Floor",(70,1,60),(0,floor-0.5,50),c(92,98,100),CONCRETE),
         part("Ceiling",(70,1,60),(0,-0.5,50),c(60,64,66),CONCRETE)]
    lab+=[p for p in wall("LabSouth","x",20.5,-35,35,12,1,LABWHITE,[(0,16,0,10)],material=CONCRETE)]
    lab+=wall("LabNorth","x",79.5,-35,35,12,1,LABWHITE,material=CONCRETE)
    lab+=wall("LabWest","z",-34.5,21,79,12,1,LABWHITE,material=CONCRETE)
    lab+=wall("LabEast","z",34.5,21,79,12,1,LABWHITE,material=CONCRETE)
    for p in lab[2:]:
        cf=p["Properties"]["CFrame"]["CFrame"]["position"]; cf[1]+=floor
    for k,dx in enumerate((-26,-16,16,26)):  # specimen tanks
        lab.append(part(f"TankBase{k}",(5,1,5),(dx,floor+0.5,40),c(80,85,90),METAL))
        lab.append(part(f"Tank{k}",(4,7,4),(dx,floor+4.5,40),LABGLOW,NEON,props={"Transparency":0.55,"CanCollide":True}))
        lab.append(part(f"Specimen{k}",(1.6,3.6,1.6),(dx,floor+4.4,40),c(60,80,50),SMOOTH))
        lab.append(part(f"TankTop{k}",(5,1,5),(dx,floor+8.5,40),c(80,85,90),METAL))
        if k%2==0: lanterns.append(part(f"TankLight{k}",(0.6,0.6,0.6),(dx,floor+9.2,40),LABGLOW,NEON,props={"CanCollide":False},children=[light(20,0.4,LABGLOW)]))
    for k,(dx,dz) in enumerate([(-22,58),(-10,30),(10,30),(22,58)]):
        lab.append(part(f"LabTable{k}",(8,3,4),(dx,floor+1.5,dz),c(95,100,105),METAL))
        lab.append(part(f"Screen{k}",(3,2,0.4),(dx,floor+4,dz+1.5),c(30,60,70),NEON,props={"Transparency":0.2}))
        loot.append(part("Crate",(2.6,2.6,2.6),(dx+rnd.choice([-5,5]),floor+1.3,dz),OLIVE,WOOD))
    for k,dz in enumerate((30,46,62)):  # cages along the west wall, one broken open
        lab.append(part(f"Cage{k}",(8,7,10),(-29,floor+3.5,dz),c(110,115,120),METAL,props={"Transparency":0.65}))
    lab.append(part("CageDoor",(0.4,7,5),(-24,floor+3.5,46),c(110,115,120),METAL,turn=40,props={"Transparency":0.4}))
    vx,vz=0,72  # the vault at the back
    lab+=[p for p in wall("VaultWall","x",vz-5,-12,12,10,1,c(60,64,70),[(0,5,0,7.5)],material=DIAMOND)]
    for p in lab[-3:]:
        cf=p["Properties"]["CFrame"]["CFrame"]["position"]; cf[1]+=floor
    lab.append(part("VaultDoor",(5.5,6,0.8),(4.5,floor+3.4,vz-8),c(150,150,155),DIAMOND,turn=-60))
    for dx in (-8,8): loot.append(part("Safe",(3.4,4,3),(vx+dx,floor+2,vz+2),c(60,65,70),DIAMOND))
    loot.append(part("Crate",(2.6,2.6,2.6),(vx,floor+1.3,vz+3),OLIVE,WOOD))
    for k,(dx,dz,w,d) in enumerate([(-6,48,10,6),(20,45,8,8)]):
        toxic.append(part(f"Spill{k}",(w,0.5,d),(dx,floor+0.25,dz),TOXIC,NEON,props={"Transparency":0.25,**GHOST}))
    for j in range(2):
        for k in range(2):
            lanterns.append(part(f"LabLamp{j}{k}",(6,0.4,1.2),(-16+32*j,-1.4,35+25*k),COLDLIGHT,NEON,props={"CanCollide":False},children=[light(30,0.3,COLDLIGHT)]))
    lanterns.append(part("AlarmLamp",(1.2,1.2,1.2),(10,-2,21.5),RED,NEON,props={"CanCollide":False},children=[light(20,1.2,RED)]))
    world.append(part("LabSign",(18,2.5,0.6),(0,8.5,-10.5),c(200,60,50),SMOOTH))
    for s in (-1,1): world.append(part(f"LabSignPost{s}",(0.6,10,0.6),(s*8.6,5,-10.5),GREY_D,METAL))
    buildings.append(model("Lab",lab))
    boss=[part("Spawn",(4,1,4),(0,0.5,-26),RED,NEON,props=HIDDEN,turn=180)]

    # Floodlights on poles: about two in three still work.
    n=0
    for x,z in [(-18,-130),(18,-130),(-18,-90),(18,-50),(-30,-20),(30,-20),(-90,-60),(90,-60),(-140,-60),(140,-60),
                (-60,95),(60,95),(-130,95),(130,95),(-100,130),(-20,125),(80,30),(-80,30)]:
        n+=1; working=rnd.random()<0.68
        lanterns.append(part(f"Pole{n}",(0.8,14,0.8),(x,7,z),GREY_D,METAL))
        lanterns.append(part(f"Flood{n}",(3,1.2,1.6),(x,14.4,z),COLDLIGHT if working else GREY_D,NEON if working else METAL,
                             props={"CanCollide":False},children=[light(45,0.9,COLDLIGHT)] if working else None))

    spawns=[part(f"Spawn{n}",(2,1,2),(x,0.6,z),RED,NEON,props=HIDDEN) for n,(x,z) in enumerate(
        [(-155,-145),(155,-145),(-155,-80),(155,-80),(-155,10),(155,10),(-155,125),(155,125),(-80,-145),(80,-145),
         (-70,-20),(70,-20),(-60,60),(60,60),(0,120),(140,100)])]
    ex=-100
    extraction=[part("Beacon",(1.2,5,1.2),(ex+16,2.6,136),RED,NEON,children=[light(22,1.2,RED)]),
                part("BeaconBase",(3,1,3),(ex+16,0.6,136),GREY_D,METAL),
                part("Jetty",(10,1,24),(ex,-0.6,162),WOODC,WOODPLANKS),
                part("Zone",(12,10,24),(ex,4,162),c(90,200,120),SMOOTH,props=HIDDEN),
                model("Boat",[part("Hull",(10,3,22),(ex+11,-0.5,164),WHITE,SMOOTH),part("Deck",(8.4,0.4,20),(ex+11,1.2,164),WOODC,WOODPLANKS),
                              part("Cabin",(5,5,6),(ex+11,4,169),WHITE,SMOOTH),part("Gangway",(4,0.4,6),(ex+5,0.3,162),WOODC,WOODPLANKS)])]
    return "Military",model("Military",[model("Island",world),folder("Buildings",buildings),folder("Props",props),folder("Loot",loot),
        folder("Spawns",spawns),folder("Lanterns",lanterns),folder("PoisonClouds",toxic),folder("Boss",boss),model("Extraction",extraction),
        part("StartSpawn",(8,1,8),(0,0.5,-140),GREY_L,SMOOTH,props=HIDDEN,turn=180)])

out=os.path.join(os.path.dirname(__file__),"..","src","world","ExpeditionMaps")
os.makedirs(out,exist_ok=True)
def count(node): return 1+sum(count(ch) for ch in node.get("Children",[]))
BUILD={"Outskirts":outskirts,"Factory":factory,"Military":military}
for name,m in [BUILD[n]() for n in sys.argv[1:] or BUILD]: # names = only these maps
    m.pop("Name") # Rojo takes the name from the file
    # beside the maps folder first, then swapped in: `rojo serve` must never read a half-written map
    temp=os.path.join(out,"..",name+".tmp")
    with open(temp,"w",newline="\n") as f: json.dump(m,f,separators=(",",":")) if name!="Military" else json.dump(m,f,indent=1)
    os.replace(temp,os.path.join(out,name+".model.json"))
    kinds={}
    for ch in m["Children"]:
        if ch["Name"]=="Loot":
            for p in ch["Children"]: kinds[p["Name"]]=kinds.get(p["Name"],0)+1
    print(name,"instances",count(m),"loot",kinds)
