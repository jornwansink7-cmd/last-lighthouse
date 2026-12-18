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
import json, math, os, random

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

# A house you can walk into, two rooms. `face` = +1 when the street (and door) is north, -1 south.
def house(rnd,name,x,z,face,loot):
    w,d=rnd.choice([(20,16),(22,16),(18,14),(24,18)]); h=10; t=0.8
    col=rnd.choice(WALLS); ruined=rnd.random()<0.3
    p=[part("Floor",(w,0.4,d),(x,0.2,z),c(95,80,62),WOODPLANKS)]
    zf=z+face*(d/2-t/2); zb=z-face*(d/2-t/2)
    door=x+rnd.choice([-1,1])*w/5
    wins=[hh for hh in [(x-w/2+3.5,3,3,6.5),(x+w/2-3.5,3,3,6.5)] if abs(hh[0]-door)>4.5]
    p+=wall("Front","x",zf,x-w/2,x+w/2,h,t,col,[(door,4.5,0,7.5)]+wins)
    p+=wall("Back","x",zb,x-w/2,x+w/2,h,t,col,[(x,4,3,6.5)])
    p+=wall("West","z",x-w/2+t/2,z-d/2+t,z+d/2-t,h,t,col,[(z,4,3,6.5)])
    p+=wall("East","z",x+w/2-t/2,z-d/2+t,z+d/2-t,h,t,col,[] if rnd.random()<0.5 else [(z,4,3,6.5)])
    p+=wall("Inner","z",x,z-d/2+t,z+d/2-t,h,0.5,c(190,185,170),[(z-face*(d/4),4,0,7.5)],material=PLASTIC)
    roof=rnd.choice(ROOFS)
    if ruined:
        p.append(part("RoofHalf",(w/2+0.6,0.8,d+1),(x-w/4,h+0.4,z),roof,SLATE))
        p.append(part("Rubble",(5,1.2,4),(x+w/4,0.8,z+face*2),GREY,COBBLE,turn=rnd.uniform(0,90)))
        p.append(part("FallenBeam",(9,0.8,0.8),(x+w/4,1.6,z),WOOD_D,WOOD,turn=rnd.uniform(-40,40),tilt=12))
    else:
        p.append(part("Roof",(w+1.2,0.8,d+1.2),(x,h+0.4,z),roof,SLATE))
        p.append(part("Chimney",(2,4,2),(x+w/2-3,h+2,z-face*2),GREY_D,BRICK))
    left,right=x-w/4,x+w/4
    p.append(part("Table",(4,2.6,2.6),(left,1.5,z),WOODC,WOOD))
    p.append(part("Couch",(6,2.4,2.4),(left,1.4,z-face*(d/2-2.5)),rnd.choice([BLUE,RED,c(90,110,70)]),FABRIC))
    p.append(part("Bed",(4.5,1.6,7),(right,1,z-face*(d/2-4.5)),c(170,160,150),FABRIC))
    p.append(part("Cupboard",(5,6,1.6),(right,3.2,z+face*(d/2-1.8)),WOOD_D,WOOD))
    loot.append(part("Crate",(2.6,2.6,2.6),(right+rnd.uniform(-1.5,1.5),1.7,z+face*1.5),WOODC,WOOD))
    if rnd.random()<0.3: loot.append(part("Pile",(3,1.4,3),(left+1,1.1,z+face*3.5),GREY_D,CORRODED))
    return model(name,p)

# The yard around a house: low fence on three sides with a gate, a hedge at the back, a tree.
def garden(rnd,name,x,z,face,lot_w,lot_d,loot):
    p=[]; fz=z+face*lot_d/2; gate=x+rnd.choice([-1,1])*4
    for i,(a,b) in enumerate([(x-lot_w/2,gate-1.5),(gate+1.5,x+lot_w/2)]):
        if rnd.random()<0.85: p.append(part(f"FenceFront{i}",(b-a,1.8,0.3),((a+b)/2,0.9,fz),WHITE if rnd.random()<0.5 else WOOD_D,WOODPLANKS))
    hedge=rnd.choice([0,1])
    for i,sx in enumerate((x-lot_w/2,x+lot_w/2)):
        if i==hedge: p.append(part("Hedge",(1.6,2.6,lot_d*0.7),(sx,1.3,z-face*lot_d*0.15),HEDGE,GRASS))
        elif rnd.random()<0.8: p.append(part(f"FenceSide{i}",(0.3,1.8,lot_d),(sx,0.9,z),WOOD_D,WOODPLANKS))
    tx=x+rnd.choice([-1,1])*(lot_w/2-3.5); tz=z+face*(lot_d/2-4.5)
    p.append(part("TreeTrunk",(1.4,9,1.4),(tx,4.5,tz),TRUNK,WOOD))
    if rnd.random()<0.6:
        p.append(part("TreeLeaves",(7,5,7),(tx,10,tz),LEAF,GRASS))
        p.append(part("TreeTop",(4.5,3,4.5),(tx,13.5,tz),LEAF,GRASS))
    else:
        p.append(part("Branch",(5,0.7,0.7),(tx+1.5,8,tz),TRUNK,WOOD,turn=rnd.uniform(0,180),tilt=25))
    p.append(part("Mailbox",(0.8,3.4,0.8),(gate+2.5,1.7,fz-face*0.8),GREY_D,METAL))
    p.append(part("TrashCan",(1.6,2.4,1.6),(gate-3,1.2,fz-face*1.2),c(60,80,60),METAL))
    if rnd.random()<0.3: loot.append(part("Pile",(3,1.4,3),(x+rnd.uniform(-lot_w/3,lot_w/3),0.7,fz-face*3),GREY_D,CORRODED))
    return model(name,p)

def wreck(rnd,loot,x,z,turn):
    col=rnd.choice([RUST,BURNT,c(90,30,30),c(50,70,100),c(150,150,140)])
    loot.append(part("Wreck",(4.6,2.4,8.6),(x,1.3,z),col,CORRODED,turn=turn))

def street_lamp(name,x,z,working,lean=0):
    post=part(f"{name}Post",(0.6,9,0.6),(x,4.5,z),GREY_D,METAL,tilt=lean)
    if lean: return [post]
    head=part(f"{name}Lamp",(1.6,0.8,1.6),(x,9.2,z),WARM if working else GREY_D,NEON if working else METAL,
              props={"CanCollide":False},children=[light(34,0.9,WARM)] if working else None)
    return [post,head]

def outskirts():
    rnd=random.Random(11)
    world=[]; loot=[]; houses=[]; gardens=[]; props=[]; lanterns=[]
    # Ground: the town ends at walls in the east, south and west, at the quay and the sea in the north.
    world.append(part("Ground",(330,4,300),(0,-2,-5),GRASSC,GRASS))
    world.append(part("Sea",(500,2,200),(0,-2.5,240),WATER,SMOOTH,props={"Transparency":0.25,**GHOST}))
    world.append(part("SeaFloor",(500,2,200),(0,-6,240),c(30,40,50),GROUND))
    for i,(size,pos) in enumerate([((330,7,3),(0,3.5,-155)),((3,7,300),(-165,3.5,-5)),((3,7,300),(165,3.5,-5))]):
        world.append(part(f"EdgeWall{i}",size,pos,GREY,CONCRETE))
    NS=[-75,0,75]; EW=[-70,10,80]
    for i,x in enumerate(NS):
        z0,z1=(-150,128) if x==0 else (-120,128)
        world.append(part(f"RoadNS{i}",(14,0.2,z1-z0),(x,0.1,(z0+z1)/2),ROAD,ASPHALT))
        for s in (-1,1): world.append(part(f"WalkNS{i}_{s}",(3,0.5,z1-z0),(x+s*8.5,0.25,(z0+z1)/2),WALK,CONCRETE))
    for i,z in enumerate(EW):
        world.append(part(f"RoadEW{i}",(300,0.2,14),(0,0.12,z),ROAD,ASPHALT))
        for s in (-1,1): world.append(part(f"WalkEW{i}_{s}",(300,0.5,3),(0,0.26,z+s*8.5),WALK,CONCRETE))
    for i,z in enumerate(range(-140,125,12)): world.append(part(f"LineNS{i}",(0.4,0.05,5),(0,0.23,z),WHITE,SMOOTH,props=GHOST))
    for i in range(16):
        x=rnd.choice(NS)+rnd.uniform(-5,5); z=rnd.uniform(-140,120)
        world.append(part(f"Crack{i}",(rnd.uniform(1,3),0.06,rnd.uniform(4,9)),(x,0.24,z),c(30,30,34),SMOOTH,props=GHOST,turn=rnd.uniform(0,180)))
    world.append(part("Quay",(330,3,22),(0,-1.4,140),GREY,CONCRETE))
    for i,x in enumerate(range(-150,151,25)): world.append(part(f"Bollard{i}",(1,1.4,1),(x,0.8,149.5),GREY_D,METAL))

    # Houses: lots of 30 deep along the east-west streets, two per block side.
    blocks=[(-150,-75),(-75,0),(0,75),(75,150)]
    rows=[(-70,+1),(-70,-1),(10,+1),(10,-1),(80,+1),(80,-1)] # (street z, side: +1 = lot south of it)
    n=0
    for bx0,bx1 in blocks:
        for street,side in rows:
            lotc=street-side*22.5 # lot centre (lots are 25 deep)
            if bx0==-150 and street==80 and side==-1: continue # supermarket
            if bx0==75 and lotc>-70 and lotc<10: continue # gas station
            for lx in (bx0+23.75,bx1-23.75):
                face=+1 if side==+1 else -1 # door towards the street
                n+=1
                houses.append(house(rnd,f"House{n}",lx,lotc-face*3,face,loot))
                gardens.append(garden(rnd,f"Garden{n}",lx,lotc,face,25.5,25,loot))

    # Supermarket (north-west) with the best loot, guarded by the boss.
    sx,sz,sw,sd,sh=-112,108,46,30,13
    front=sz-sd/2+0.5
    sm=[part("Floor",(sw,0.4,sd),(sx,0.2,sz),c(150,150,145),DIAMOND)]
    sm+=wall("Front","x",front,sx-sw/2,sx+sw/2,sh,1,SHOP,[(sx,8,0,8),(sx-14,10,2,9),(sx+14,10,2,9)],material=CONCRETE)
    sm+=wall("Back","x",sz+sd/2-0.5,sx-sw/2,sx+sw/2,sh,1,SHOP,[(sx+16,4,0,7.5)],material=CONCRETE)
    sm+=wall("West","z",sx-sw/2+0.5,sz-sd/2+1,sz+sd/2-1,sh,1,SHOP,material=CONCRETE)
    sm+=wall("East","z",sx+sw/2-0.5,sz-sd/2+1,sz+sd/2-1,sh,1,SHOP,material=CONCRETE)
    sm.append(part("Roof",(sw+1,1,sd+1),(sx,sh+0.5,sz),GREY_D,CONCRETE))
    sm.append(part("Sign",(22,3,0.6),(sx,sh-1.5,front-0.8),c(180,40,40),SMOOTH))
    sm.append(part("SignLight",(16,1.4,0.1),(sx,sh-1.5,front-1.15),c(240,230,200),NEON,props={"Transparency":0.2,"CanCollide":False}))
    for i,dx in enumerate((-15,-7,1,9)): sm.append(part(f"Shelf{i}",(3,6,18),(sx+dx,3.2,sz+3),c(110,110,115),METAL))
    for i,dx in enumerate((-14,-5)): sm.append(part(f"Checkout{i}",(5,3,2),(sx+dx,1.7,front+4),c(90,90,95),METAL))
    sm.append(part("Freezer",(14,4,3),(sx+11,2.2,sz+sd/2-2.5),c(170,190,200),METAL))
    for dx,dz in [(-11,6),(-3,-2),(5,9),(13,0),(18,-6)]:
        loot.append(part("Crate",(2.6,2.6,2.6),(sx+dx,1.7,sz+dz),WOODC,WOOD))
    for dx in (-20,20): loot.append(part("Safe",(3.4,4,3),(sx+dx,2.2,sz+sd/2-3),c(60,65,70),DIAMOND))
    for i in range(5): sm.append(part(f"Trolley{i}",(1.6,2.2,2.4),(sx-20+i*9+rnd.uniform(-2,2),1.1,front-3.5),GREY_L,METAL,turn=rnd.uniform(0,90)))
    wreck(rnd,loot,sx-14,front-14,90); wreck(rnd,loot,sx+16,front-13,80)
    boss=[part("Spawn",(4,1,4),(sx,0.5,front-10),RED,NEON,props=HIDDEN,turn=180)]

    # Gas station (east, between the two middle streets).
    gx,gz=112,-30
    gs=[part("Forecourt",(50,0.3,44),(gx,0.15,gz),c(90,90,92),CONCRETE),
        part("Canopy",(26,1.2,16),(gx-6,9,gz),c(210,210,205),METAL),
        part("CanopyStripe",(26.2,0.6,16.2),(gx-6,8.4,gz),RED,SMOOTH)]
    for i,(dx,dz) in enumerate([(-17,-6),(-17,6),(5,-6),(5,6)]): gs.append(part(f"Pillar{i}",(1,8.4,1),(gx+dx,4.2,gz+dz),GREY_L,METAL))
    for i,dx in enumerate((-12,-1)): gs.append(part(f"Pump{i}",(1.6,3.6,2.4),(gx+dx,1.8,gz),c(200,60,50),METAL))
    gs+=wall("ShopFront","z",gx+14,gz-10,gz+10,9,0.8,SHOP,[(gz,4,0,7.5),(gz-6,4,2.5,6.5)],material=CONCRETE)
    gs+=wall("ShopBack","z",gx+24,gz-10,gz+10,9,0.8,SHOP,material=CONCRETE)
    gs+=wall("ShopNorth","x",gz+10,gx+14.4,gx+23.6,9,0.8,SHOP,material=CONCRETE)
    gs+=wall("ShopSouth","x",gz-10,gx+14.4,gx+23.6,9,0.8,SHOP,material=CONCRETE)
    gs.append(part("ShopRoof",(11,0.8,21),(gx+19,9.4,gz),GREY_D,CONCRETE))
    gs.append(part("Counter",(2,3,6),(gx+21,1.6,gz+4),c(120,90,70),WOOD))
    loot.append(part("Crate",(2.6,2.6,2.6),(gx+19,1.7,gz-5),WOODC,WOOD))
    loot.append(part("Crate",(2.6,2.6,2.6),(gx+21,1.7,gz-7.5),WOODC,WOOD))
    loot.append(part("Pile",(3,1.4,3),(gx-20,0.9,gz+15),GREY_D,CORRODED))
    wreck(rnd,loot,gx-12,gz+5,0)

    # Wrecked cars on the streets (all searchable), barricades, dumpsters, a police car.
    for x,z,turn in [(-3,-120,8),(4,-48,-12),(-40,-66,85),(30,-73,95),(-78,-30,170),(78,40,10),(3,35,-6),(-120,12,90),
                     (50,83,80),(-4,95,4),(-60,78,100),(120,8,92)]:
        wreck(rnd,loot,x,z,turn)
    for i,(x,z,turn) in enumerate([(-78,-58,0),(-72,-58,0),(72,100,0),(78,100,0),(37,10,90),(43,10,90)]):
        props.append(part(f"Barrier{i}",(6,2.2,1.4),(x,1.1,z),GREY_L,CONCRETE,turn=turn))
    props.append(model("PoliceCar",[part("Body",(4.6,2.4,8.6),(-8,1.3,14),c(230,230,230),SMOOTH,turn=70),
        part("Lights",(3,0.5,0.8),(-8,2.75,14),c(60,80,200),NEON,turn=70,props={"CanCollide":False})]))
    for i in range(8):
        x=rnd.choice(NS)+rnd.choice([-1,1])*rnd.uniform(4,6); z=rnd.uniform(-140,125)
        loot.append(part("Pile",(3,1.4,3),(x,0.9,z),GREY_D,CORRODED))
    for i in range(6):
        x=rnd.choice([-1,1])*rnd.uniform(15,140); z=rnd.choice(EW)+rnd.choice([-1,1])*11.5
        props.append(part(f"Dumpster{i}",(5,3.4,3),(x,1.7,z),c(50,80,60),METAL))

    # Street lamps: about two in three still work.
    k=0
    for x in NS:
        for z in range(-130,125,40):
            k+=1; lanterns+=street_lamp(f"L{k}",x+9.5,z+5,rnd.random()<0.65,0 if rnd.random()<0.85 else rnd.choice([-20,20]))
    for z in EW:
        for x in range(-140,141,45):
            if abs(x)<15: continue
            k+=1; lanterns+=street_lamp(f"L{k}",x,z+9.5,rnd.random()<0.65)

    spawns=[part(f"Spawn{n}",(2,1,2),(x,0.6,z),RED,NEON,props=HIDDEN) for n,(x,z) in enumerate(
        [(-150,-130),(150,-130),(-150,-40),(150,-40),(-150,40),(150,40),(-145,125),(145,125),(-110,-140),(110,-140),
         (-38,-95),(38,-95),(-38,45),(38,45),(0,122),(110,60)])]
    ex=60
    extraction=[part("Beacon",(1.2,5,1.2),(ex+14,2.6,136),RED,NEON,children=[light(22,1.2,RED)]),
                part("BeaconBase",(3,1,3),(ex+14,0.6,136),GREY_D,METAL),
                part("Jetty",(10,1,24),(ex,-0.6,162),WOODC,WOODPLANKS),
                part("Zone",(12,10,24),(ex,4,162),c(90,200,120),SMOOTH,props=HIDDEN),
                model("Boat",[part("Hull",(10,3,22),(ex+11,-0.5,164),WHITE,SMOOTH),part("Deck",(8.4,0.4,20),(ex+11,1.2,164),WOODC,WOODPLANKS),
                              part("Cabin",(5,5,6),(ex+11,4,169),WHITE,SMOOTH),part("Gangway",(4,0.4,6),(ex+5,0.3,162),WOODC,WOODPLANKS)])]
    return "Outskirts",model("Outskirts",[model("Island",world),folder("Houses",houses),folder("Gardens",gardens),
        model("Supermarket",sm),model("GasStation",gs),folder("Props",props),folder("Loot",loot),folder("Spawns",spawns),
        folder("Lanterns",lanterns),folder("Boss",boss),model("Extraction",extraction),
        part("StartSpawn",(8,1,8),(0,0.5,-140),GREY_L,SMOOTH,props=HIDDEN,turn=180)])

# ---------------------------------------------------------------- Area 2: Industriële fabriek
TOXIC=c(120,200,40); YELLOW=c(220,170,40); SODIUM=c(255,170,80); STEEL=c(105,110,118); STEEL_D=c(62,66,72)
CONTAINERS=[c(160,60,45),c(50,90,140),c(60,120,70),c(190,140,40),c(120,120,125),c(140,70,110)]

# A big factory hall: tall walls, roller doors (holes), a row of high windows, a roof and hanging lamps.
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

def factory():
    rnd=random.Random(23)
    world=[]; loot=[]; halls=[]; props=[]; lanterns=[]; toxic=[]
    world.append(part("Ground",(330,4,300),(0,-2,-5),c(70,70,72),CONCRETE))
    world.append(part("Sea",(500,2,200),(0,-2.5,240),WATER,SMOOTH,props={"Transparency":0.25,**GHOST}))
    world.append(part("SeaFloor",(500,2,200),(0,-6,240),c(30,40,50),GROUND))
    for i,(size,pos) in enumerate([((330,8,2),(0,4,-155)),((2,8,300),(-165,4,-5)),((2,8,300),(165,4,-5))]):
        world.append(part(f"Fence{i}",size,pos,STEEL_D,METAL,props={"Transparency":0.35}))
    world.append(part("Quay",(330,3,22),(0,-1.4,140),GREY,CONCRETE))
    for i,x in enumerate(range(-150,151,25)): world.append(part(f"Bollard{i}",(1,1.4,1),(x,0.8,149.5),GREY_D,METAL))
    # Roads: the main road from the gate to the quay and a ring between the halls.
    world.append(part("RoadMain",(16,0.2,290),(0,0.1,-5),ROAD,ASPHALT))
    world.append(part("RoadRing",(300,0.2,14),(0,0.12,30),ROAD,ASPHALT))
    world.append(part("RoadSouth",(300,0.2,12),(0,0.12,-118),ROAD,ASPHALT))
    for i,z in enumerate(range(-140,130,12)): world.append(part(f"LineMain{i}",(0.4,0.05,5),(0,0.23,z),YELLOW,SMOOTH,props=GHOST))
    for i in range(18):
        world.append(part(f"Stain{i}",(rnd.uniform(3,8),0.06,rnd.uniform(3,8)),(rnd.uniform(-150,150),0.06,rnd.uniform(-140,125)),c(40,42,40),SMOOTH,props=GHOST,turn=rnd.uniform(0,180)))
    # Gate in the south fence (where you start).
    for s in (-1,1): world.append(part(f"GatePost{s}",(2,10,2),(s*10,5,-153),YELLOW,METAL))
    world.append(part("GateSign",(22,2.5,0.6),(0,10,-153),STEEL_D,METAL))

    # Hall A (west): machine hall with presses and lathes.
    ax,az,aw,ad,ah=-95,-45,70,110,18
    a=hall("A",ax,az,aw,ad,ah,[("E",az-25,12),("E",az+30,12),("N",ax,10),("S",ax+10,10)],c(120,95,70),lanterns)
    for row,dx in enumerate((-18,0,18)):
        for k,dz in enumerate(range(-40,45,20)):
            if rnd.random()<0.15: continue
            mx,mz=ax+dx,az+dz
            a.append(part(f"Press{row}_{k}",(6,7,8),(mx,3.9,mz),rnd.choice([STEEL,c(70,90,110),c(110,60,45)]),METAL))
            a.append(part(f"PressHead{row}_{k}",(4,3,5),(mx,9,mz),STEEL_D,METAL))
            if rnd.random()<0.55: loot.append(part("Crate",(2.6,2.6,2.6),(mx+rnd.choice([-5,5]),1.7,mz+rnd.uniform(-3,3)),WOODC,WOOD))
            if rnd.random()<0.35: loot.append(part("Pile",(3,1.4,3),(mx+rnd.choice([-6,6]),1.1,mz+rnd.uniform(-6,6)),GREY_D,CORRODED))
    a.append(part("Crane",(aw-4,1.4,3),(ax,ah-3,az+10),YELLOW,METAL))
    a.append(part("CraneHook",(1.2,6,1.2),(ax+8,ah-7,az+10),STEEL_D,METAL))
    wreck_kind=lambda x,z,turn: loot.append(part("Wreck",(4.6,3,7),(x,1.6,z),rnd.choice([YELLOW,c(200,120,30),RUST]),CORRODED,turn=turn))
    wreck_kind(ax-26,az+45,10); wreck_kind(ax+27,az-48,95)
    halls.append(model("HallA",a))

    # Hall B (east): two long conveyor belts and a catwalk along the east wall.
    bx,bz,bw,bd,bh=95,-45,70,110,18
    b=hall("B",bx,bz,bw,bd,bh,[("W",bz-25,12),("W",bz+30,12),("N",bx-10,10),("S",bx,10)],c(85,100,110),lanterns)
    for i,dx in enumerate((-14,6)):
        b.append(part(f"Belt{i}",(4,2.6,84),(bx+dx,1.5,bz),c(40,40,42),FABRIC))
        b.append(part(f"BeltFrame{i}",(4.6,0.6,86),(bx+dx,2.9,bz),YELLOW,METAL))
        for k,dz in enumerate(range(-38,40,19)):
            if rnd.random()<0.6: loot.append(part("Crate",(2.6,2.6,2.6),(bx+dx,4.5,bz+dz),WOODC,WOOD))
        b.append(part(f"BeltMachine{i}",(8,8,8),(bx+dx,4.2,bz+47),c(70,90,110),METAL))
    cwx=bx+bw/2-4.5; cz0=bz-30
    b.append(ramp_to("CatwalkRamp",cwx,cz0-20,cz0,8))
    b.append(part("Catwalk",(5,0.6,70),(cwx,8,cz0+35),STEEL,DIAMOND))
    b.append(part("CatwalkRail",(0.3,2.4,70),(cwx-2.6,9.4,cz0+35),YELLOW,METAL))
    for dz in (8,30,52): loot.append(part("Crate",(2.6,2.6,2.6),(cwx+0.6,9.6,cz0+dz),WOODC,WOOD))
    loot.append(part("Pile",(3,1.4,3),(cwx,9,cz0+66),GREY_D,CORRODED))
    for i in range(7): loot.append(part("Pile",(3,1.4,3),(bx+rnd.uniform(-30,22),1.1,bz+rnd.uniform(-50,50)),GREY_D,CORRODED))
    wreck_kind(bx-24,bz-40,0); wreck_kind(bx-25,bz+20,180)
    halls.append(model("HallB",b))

    # Hall C (north-west): warehouse with the vault room. The boss waits on the forecourt in front of it.
    cx,cz,cw,cd,ch=-95,90,64,44,16
    door=cz-cd/2
    cc=hall("C",cx,cz,cw,cd,ch,[("S",cx,14),("E",cz+8,8)],c(130,125,115),lanterns,lamp_rows=1)
    for i,dx in enumerate((-22,-11,11,22)):
        cc.append(part(f"Rack{i}",(4,9,20),(cx+dx,4.7,cz-4),STEEL,METAL))
        for k in range(2):
            if rnd.random()<0.7: loot.append(part("Crate",(2.6,2.6,2.6),(cx+dx+rnd.choice([-3.5,3.5]),1.7,cz-12+k*12),WOODC,WOOD))
    vz=cz+cd/2-8 # vault room at the back
    cc+=wall("VaultWall","x",vz-6,cx-14,cx+14,10,1.2,STEEL_D,[(cx,5,0,7.5)],material=DIAMOND)
    cc+=wall("VaultWest","z",cx-14,vz-6,cz+cd/2-1.2,10,1.2,STEEL_D,material=DIAMOND)
    cc+=wall("VaultEast","z",cx+14,vz-6,cz+cd/2-1.2,10,1.2,STEEL_D,material=DIAMOND)
    cc.append(part("VaultRoof",(29,0.8,14),(cx,10.4,vz+1),STEEL_D,DIAMOND))
    cc.append(part("VaultDoor",(6,6,0.8),(cx+5.5,3.4,vz-8.5),c(150,150,155),DIAMOND,turn=-60))
    for dx in (-9,9): loot.append(part("Safe",(3.4,4,3),(cx+dx,2.2,vz+3),c(60,65,70),DIAMOND))
    loot.append(part("Crate",(2.6,2.6,2.6),(cx,1.7,vz+4),WOODC,WOOD))
    cc.append(part("Sign",(20,3,0.6),(cx,ch-2,door-0.9),c(60,70,90),SMOOTH))
    halls.append(model("HallC",cc))
    boss=[part("Spawn",(4,1,4),(cx,0.5,door-14),RED,NEON,props=HIDDEN,turn=180)]
    props.append(part("Forecourt",(40,0.3,26),(cx,0.15,door-12),c(85,85,82),CONCRETE))

    # Boiler house with the big chimney (middle).
    hx,hz=-28,-60
    bh2=hall("D",hx,hz,26,24,12,[("E",hz,6),("W",hz+5,6)],c(110,70,55),lanterns,lamp_rows=1)
    bh2.append(part("Boiler",(10,8,10),(hx,4.4,hz),RUST,CORRODED))
    bh2.append(part("Chimney",(7,70,7),(hx-6,35,hz+18),c(120,70,55),BRICK))
    bh2.append(part("ChimneyBand",(7.4,2,7.4),(hx-6,62,hz+18),c(230,230,230),SMOOTH))
    lanterns.append(part("ChimneyLamp",(1.4,1.4,1.4),(hx-6,70.7,hz+18),RED,NEON,props={"CanCollide":False},children=[light(30,1,RED)]))
    loot.append(part("Pile",(3,1.4,3),(hx+8,1.1,hz-6),GREY_D,CORRODED))
    loot.append(part("Crate",(2.6,2.6,2.6),(hx-8,1.7,hz-7),WOODC,WOOD))
    halls.append(model("BoilerHouse",bh2))

    # Container yard (north-east): stacks with alleys between them.
    k=0
    for row,z in enumerate((55,78,101)):
        for x in range(40,151,13):
            if rnd.random()<0.18: continue
            k+=1; col=rnd.choice(CONTAINERS)
            props.append(part(f"Container{k}",(9,8.5,20),(x,4.25,z),col,CORRODED))
            if rnd.random()<0.45: props.append(part(f"Container{k}Top",(9,8.5,20),(x,12.75,z+rnd.uniform(-1,1)),rnd.choice(CONTAINERS),CORRODED))
            if rnd.random()<0.35: loot.append(part("Crate",(2.6,2.6,2.6),(x+6.5,1.7,z+rnd.uniform(-7,7)),WOODC,WOOD))
    for i in range(10): loot.append(part("Pile",(3,1.4,3),(rnd.uniform(36,150),1,rnd.choice([44,66,89,112])),GREY_D,CORRODED))
    props.append(part("CraneTower",(4,40,4),(30,20,90),YELLOW,METAL))
    props.append(part("CraneArm",(60,3,3),(60,40,90),YELLOW,METAL))
    props.append(part("CraneCable",(0.6,20,0.6),(80,29,90),STEEL_D,METAL,props=GHOST))

    # Toxic pools (damage players, see HazardService) with leaking barrels around them.
    for i,(x,z,w,d) in enumerate([(-30,-5,22,14),(30,-80,18,24),(40,0,16,12),(-140,40,14,20),(-30,40,12,10),(140,20,16,10),(-120,-130,18,12)]):
        toxic.append(part(f"Pool{i}",(w,0.5,d),(x,0.25,z),TOXIC,NEON,props={"Transparency":0.25,**GHOST},turn=rnd.uniform(-20,20)))
        for j in range(3):
            ang=rnd.uniform(0,6.28)
            props.append(part(f"Barrel{i}_{j}",(2,3,2),(x+math.cos(ang)*(w/2+1.5),1.5,z+math.sin(ang)*(d/2+1.5)),rnd.choice([c(60,110,50),YELLOW,RUST]),METAL,
                              tilt=0 if rnd.random()<0.6 else 90,turn=rnd.uniform(0,180)))

    # Forklifts and trucks in the yard (searchable), pipes, piles of scrap.
    for x,z,turn in [(-8,-100,10),(10,10,-80),(-55,10,90),(55,-110,0),(-60,-120,30),(20,60,95),(-40,70,20),(140,-120,80),(-145,-10,0),(25,120,90)]:
        wreck_kind(x,z,turn)
    for i in range(14):
        loot.append(part("Pile",(3,1.4,3),(rnd.choice([-1,1])*rnd.uniform(12,55),0.9,rnd.uniform(-140,120)),GREY_D,CORRODED))
    for i,(x,z,length,turn) in enumerate([(-40,-30,40,0),(40,-30,40,0),(0,-140,20,90),(-150,100,30,0)]):
        props.append(part(f"Pipe{i}",(2.4,2.4,length),(x,6,z),STEEL,METAL,turn=turn))
        for j in (-1,1): props.append(part(f"PipeLeg{i}_{j}",(1,6,1),(x+(j*length/2.5 if turn==90 else 0),3,z+(0 if turn==90 else j*length/2.5)),STEEL_D,METAL))

    # Floodlights on poles: about two in three still work.
    n=0
    for x,z in [(-20,-130),(20,-130),(-20,-90),(20,-60),(-20,-20),(20,15),(-20,45),(20,75),(-20,110),(20,125),
                (-60,30),(-140,30),(60,30),(140,30),(-140,-120),(140,-120),(-60,60),(-130,60),(130,125),(90,125)]:
        n+=1; working=rnd.random()<0.68
        lanterns.append(part(f"Pole{n}",(0.8,14,0.8),(x,7,z),STEEL_D,METAL))
        lanterns.append(part(f"Flood{n}",(3,1.2,1.6),(x,14.4,z),SODIUM if working else STEEL_D,NEON if working else METAL,
                             props={"CanCollide":False},children=[light(45,0.9,SODIUM)] if working else None))

    spawns=[part(f"Spawn{n}",(2,1,2),(x,0.6,z),RED,NEON,props=HIDDEN) for n,(x,z) in enumerate(
        [(-155,-140),(155,-140),(-155,-80),(155,-80),(-155,10),(155,10),(-155,125),(155,125),(-60,-140),(60,-140),
         (-50,-80),(50,-80),(0,40),(-40,120),(160,60),(110,-10)])]
    ex=100
    extraction=[part("Beacon",(1.2,5,1.2),(ex-16,2.6,136),RED,NEON,children=[light(22,1.2,RED)]),
                part("BeaconBase",(3,1,3),(ex-16,0.6,136),GREY_D,METAL),
                part("Jetty",(10,1,24),(ex,-0.6,162),WOODC,WOODPLANKS),
                part("Zone",(12,10,24),(ex,4,162),c(90,200,120),SMOOTH,props=HIDDEN),
                model("Boat",[part("Hull",(10,3,22),(ex+11,-0.5,164),WHITE,SMOOTH),part("Deck",(8.4,0.4,20),(ex+11,1.2,164),WOODC,WOODPLANKS),
                              part("Cabin",(5,5,6),(ex+11,4,169),WHITE,SMOOTH),part("Gangway",(4,0.4,6),(ex+5,0.3,162),WOODC,WOODPLANKS)])]
    return "Factory",model("Factory",[model("Island",world),folder("Halls",halls),folder("Props",props),folder("Loot",loot),
        folder("Spawns",spawns),folder("Lanterns",lanterns),folder("PoisonClouds",toxic),folder("Boss",boss),model("Extraction",extraction),
        part("StartSpawn",(8,1,8),(0,0.5,-140),GREY_L,SMOOTH,props=HIDDEN,turn=180)])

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
for name,m in [outskirts(),factory(),military()]:
    m.pop("Name") # Rojo takes the name from the file
    json.dump(m,open(os.path.join(out,name+".model.json"),"w"),indent=1)
    kinds={}
    for ch in m["Children"]:
        if ch["Name"]=="Loot":
            for p in ch["Children"]: kinds[p["Name"]]=kinds.get(p["Name"],0)+1
    print(name,"instances",count(m),"loot",kinds)
