# Schrootexpeditie area 2, "Industriële fabriek" (run through tools/generate_expedition_maps.py).
# An overgrown factory cut in two by a canal of toxic waste with four crossings. West: machine hall (half
# its roof is gone), boiler house with the big chimney, the railway that runs into the assembly hall, and the
# warehouse with the vault, where the boss waits. East: silos, tanks and the container yard. The harbour
# crane and the boat are on the quay in the north.
#
# Buildings come from assets/blender/factory_plan.py; blocks and models work as in expedition_outskirts.py
# (whose scrap, plants and street things are used here too).
import math, random
from expedition_outskirts import (part,light,model,folder,hidden,wall,prop,Frame,path_dist,along,c,Site,merge,simple,building_blocks,doors_of,walk_graph,model_value,fitted,plan_of,
    bump,clamp,smooth,noise,BLOCKS,LOOT_MODEL,LOOT_COLOR,LOOT_SIZE,GHOST,NEON,WOOD,PLANKS,CONCRETE,COBBLE,METAL,GRASS,GROUND,GLASS,SMOOTH,ASPHALT,
    ROAD_C,LINE_C,CRACK_C,WALK_C,WALK_D,G1,G2,G3,MUD_C,WOOD_C,WOOD_D,GREY,GREY_D,RUST,RED,WATER,QUAY_Z,EDGE_X,EDGE_S,SEA_Z,FLOOR)
import factory_plan  # adds the buildings to PLANS

SLAB=c(118,116,110); SLAB_D=c(98,97,93); BALLAST=c(104,98,90); BANK=c(86,90,66); TOXIC=c(118,175,40); SODIUM=c(255,180,95); YELLOW=c(214,168,52); BRICK_C=c(140,84,66)
ROAD=6.0
MAIN=[(0,-156),(0,-132),(2,-116),(6,-96),(4,-74),(2,-56),(6,-30)]
NORTH=[(6,-30),(20,0),(34,28),(36,70),(26,100),(14,128)]
MID=[(6,-30),(-50,-27),(-130,-27)]
WEST=[(2,-116),(-50,-110),(-124,-114),(-134,-70),(-130,-27),(-139,20),(-140,80),(-128,110),(-112,128)]
SOUTH=[(2,-116),(40,-122),(92,-126),(138,-128)]
E1=[(4,-74),(40,-62),(69,-48),(90,-38),(106,-36),(110,0),(112,24)]
E2=[(33,26),(53,24),(84,18),(112,24)]
E3=[(112,24),(112,128)]
E4=[(138,-128),(128,-98),(116,-64),(106,-36)]
QUAY=[(-146,128),(143.3,128)]
ROADS=[MAIN,NORTH,MID,WEST,SOUTH,E1,E2,E3,E4,QUAY]
CANAL=[(156,-101),(112,-94),(80,-66),(58,-30),(50,8),(56,48),(72,84),(72,QUAY_Z+2)]
CROSSINGS=[(69,-48,E1),(52.7,24,E2),(128.3,-97,E4)]
TRACK=[(-148,-14),(-70,-14),(-36,-6),(-14,14),(-8,30),(-8,42)]
EX=-20                         # where the boat comes

def road_dist(x,z): return min(path_dist(x,z,r) for r in ROADS)
def base(x,z):
    h=bump(x,z,-92,78,62,3.5)+bump(x,z,-60,-100,34,3)+bump(x,z,96,-112,30,2)+bump(x,z,20,-100,18,2)
    return 1+h*smooth((QUAY_Z+2-z)/20)*smooth((z+150)/20)

def legs(*places,h,t=1.0): return [((t,h,t),(x,h/2,z),RUST,METAL,True) for x,z in places]
def box(w,h,d,col,mat=METAL,y=0): return ((w,h,d),(0,y+h/2,0),col,mat,True)
def round_tower(r,h,col,mat):
    s=r*1.75; return [((s,h,s*.62),(0,h/2,0),col,mat,True),((s*.62,h,s),(0,h/2,0),col,mat,True)]
BLOCKS=dict(BLOCKS,**{
    "ContainerRed":simple(box(9,8.5,20,c(160,60,45))),"ContainerBlue":simple(box(9,8.5,20,c(50,90,140))),"ContainerGrey":simple(box(9,8.5,20,c(110,130,140))),
    "Chimney":simple(*round_tower(6,72,BRICK_C,CONCRETE)),
    "HarbourCrane":simple(*legs((-9,-8),(9,-8),(-9,8),(9,8),h=24,t=2),((22,2,20),(0,24,0),YELLOW,METAL,True),((10,8,14),(0,31,-4),YELLOW,METAL,True),((6,3,24),(0,38,13),YELLOW,METAL,False),((6,3,24),(0,50,36),YELLOW,METAL,False)),
    "Silos":simple(*[((10,40,9),(x,20,0),c(200,198,186),METAL,True) for x in (-13,0,13)]),
    "GasTank":simple(box(7,8,17,c(196,192,180),METAL,2),((7,2,12),(0,1,0),GREY,CONCRETE,True)),
    "PipeRack":simple(*legs((-3,-10.5),(3,-10.5),(-3,0),(3,0),(-3,10.5),(3,10.5),h=10),((6,2,24),(0,11,0),GREY,METAL,True)),
    "Conveyor":simple(*legs((-1.75,-6),(1.75,-6),h=5),*legs((-1.75,3),(1.75,3),h=9),*legs((-1.75,12),(1.75,12),h=14),*[((4,1.5,5.6),(0,2.2+n*2.8,-11.2+n*5.6),YELLOW,METAL,True) for n in range(5)]),
    "CoalHeap":simple(((13,2,12),(0,1,0),c(48,48,54),GROUND,True),((8,4,8),(0,2,0),c(48,48,54),GROUND,True)),
    "FreightWagon":simple(box(8,10,20,BRICK_C,METAL,1)),"TankWagon":simple(box(7,9,20,c(200,196,186),METAL,1)),"ShuntLoco":simple(((7,7,9.5),(0,4.5,3.8),c(60,96,72),METAL,True),((7,10.5,7),(0,6.2,-4.5),c(60,96,72),METAL,True)),
    "Rails":simple(((.5,.5,8),(-2.4,.25,0),RUST,METAL,False),((.5,.5,8),(2.4,.25,0),RUST,METAL,False),((7,.25,1),(0,.12,-2),WOOD_D,WOOD,False),((7,.25,1),(0,.12,2),WOOD_D,WOOD,False)),
    "RailBuffer":simple(((8,3.5,1.5),(0,1.75,0),RED,METAL,True)),
    "ToxicBarrels":simple(((4,3,3),(-.25,1.5,-.5),YELLOW,METAL,True)),"ToxicPipe":simple(((7,6,2),(0,3,-1),GREY,CONCRETE,True),((4,4,4),(0,3,2),RUST,METAL,True)),
    "FenceChain":simple(((10,8,.4),(0,4,0),GREY,METAL,True)),
    "FactoryGate":simple(((3,12,3),(-11,6,0),BRICK_C,CONCRETE,True),((3,12,3),(11,6,0),BRICK_C,CONCRETE,True),((20,3,1),(0,13,0),GREY_D,METAL,True)),
    "FloodLight":simple(((1.2,14,1.2),(0,7,0),GREY_D,METAL,True),((4.5,1.3,1),(0,14,.5),GREY_D,METAL,False)),"FloodLightBroken":simple(((1.2,11,1.2),(0,5.5,0),GREY_D,METAL,True)),
    "CableSpool":simple(box(4.6,3.3,4.6,WOOD_C,WOOD)),"PalletStack":simple(box(4.4,4.5,4,WOOD_C,WOOD)),"BridgeRail":simple(box(12,3.5,.6,YELLOW)),
})
WRECK_SIZE={"ForkliftWreck":(4,6,7),"TruckWreck":(6,7,15)}

def factory():
    rng=random.Random(41)
    props=[]; loot=[]; lanterns=[]; sites=[]; buildings=[]; blocks=[]; taken=[]
    # --- buildings and other big things ------------------------------------------------------------
    def add(model_id,x,z,face,y=None):
        p=plan_of(model_id); s=Site(x,z,face,p.w,p.d,base(x,z) if y is None else y); s.model,s.plan=model_id,p; buildings.append(s); sites.append(s); return s
    machine=add("MachineHall",-92,-70,90); boiler=add("BoilerHouse",-28,-58,90); hall=add("AssemblyHall",-8,60,180); store=add("Warehouse",-92,82,180)
    add("Office",-30,-130,0); add("GateHouse",15,-138,270); add("Workshop",48,-100,180)
    def big(model_id,x,z,face,w,d,y=None,nav=True):
        s=Site(x,z,face,w,d,base(x,z) if y is None else y); s.model=model_id; s.nav=nav; blocks.append(s); sites.append(s); return s
    big("Chimney",-46,-84,0,13,13); big("CoalHeap",-24,-88,20,17,14); big("PipeRack",-56,-62,90,8,24,None,False)
    big("Silos",134,-20,270,38,12); big("Conveyor",134,-56,0,5,28); big("CoalHeap",139,-79.5,90,12,17); big("GasTank",138,16,0,9,19); big("GasTank",125,14,0,9,19)
    big("HarbourCrane",112,132,0,22,20,1,False)
    colors=["ContainerRed","ContainerBlue","ContainerGrey"]; n=0; stacked=[]
    for x,z,t,up in ((90,40,0,1),(100.5,41,2,0),(124,42,-2,1),(133.7,41,0,1),(143.3,40,0,0),(143.3,64,1,1),(88,86,-4,0),(101,87,0,1),(124,88,0,0),(133.4,87,2,1),(143.3,86,0,1),(94,108,90,0),(136,110,90,1)):
        n+=1; s=big(colors[n%3],x,z,t+(180 if n%2 else 0),9,20,1); s.color=colors[n%3]
        if up: stacked.append((colors[(n+1+n//3)%3],x+rng.uniform(-.6,.6),z+rng.uniform(-1,1),t+rng.uniform(-5,5)))
    for n,(x,z,t) in enumerate(((94,64,90),(129,64,270),(-48,98,200),(70,-138.5,82))): add("ContainerOpenB" if n%2 else "ContainerOpen",x,z,t)
    track=along(TRACK,1)
    def on_track(d): x,z,dx,dz=track[d]; return x,z,math.degrees(math.atan2(dx,dz))
    for model_id,d,flip in (("FreightWagon",38,0),("TankWagon",76,0),("FreightWagon",100,180),("ShuntLoco",128,0)):
        x,z,face=on_track(d); s=big(model_id,x,z,face+flip,8,21); s.y=round(base(x,z)*2)/2; s.f.y=s.y
    yard=Site(-92,44,0,44,26,round(base(-92,82))); sites.append(yard)
    # nothing may stand on a road, in the canal or in something else
    solid=buildings+[b for b in blocks if b.nav]
    for i,a in enumerate(solid):
        for x,_,z in a.points(0):
            if road_dist(x,z)<ROAD: print("  ! on a road:",a.model,round(x),round(z)); break
            if path_dist(x,z,CANAL)<8: print("  ! in the canal:",a.model,round(x),round(z)); break
            if a.model[0:4] not in ("Frei","Tank","Shun") and a is not hall and path_dist(x,z,TRACK)<4: print("  ! on the track:",a.model); break
            q=[b.model for b in solid[:i] if b.dist(x,z)<.5]
            if q: print("  ! in",q,a.model,round(x),round(z)); break

    # --- the ground ----------------------------------------------------------------------------------
    def crossing(x,z): return z>QUAY_Z or min(path_dist(x,z,r) for r in (E1,E2,E4))<ROAD+1.5
    def shape(x,z):
        """(top, what)"""
        if z>SEA_Z: return None
        h=base(x,z); d=max(abs(x)-EDGE_X,EDGE_S-z)
        if d>0: return (h+min(13,2+d*.8+noise(x,z)*1.6),"wild")
        r=road_dist(x,z)
        if z>QUAY_Z and r>ROAD: return (1.0,"quay")
        q=path_dist(x,z,CANAL)
        if q<8 and not crossing(x,z): return (-3.0,"canal") if q<4 else (min(h,-3+(q-4)*1.0+.5),"bank")
        if r<ROAD: return (h,"road")
        green=noise(x*.7+20,z*.7)+noise(x*.33,z*.33-9)*.8
        near=sorted((s.dist(x,z),i) for i,s in enumerate(sites))[:2]
        level,what=h,"slab"
        if green>.75 and near[0][0]>4 and r>ROAD+3: level,what=h+.5+clamp((r-ROAD-3)/6)*max(0,noise(x,z))*.8,"grass"
        for q2,i in reversed(near):
            if q2<9: s=sites[i]; level=s.y+(level-s.y)*smooth((q2-s.margin)/6.5)
        if path_dist(x,z,TRACK)<4: return (level if near[0][0]<9 and sites[near[0][1]].model in ("AssemblyHall",) else h,"rail") if near else (h,"rail")
        return (level,what)
    yard.model="Yard"
    height={}; cells={}; kind_at={}
    for i in range(-84,84):
        for j in range(-84,76):
            x,z=i*2+1,j*2+1; s=shape(x,z)
            if s and s[1]=="wild": s=(shape(max(-164,min(164,x//4*4+2)),z//4*4+2) or s)[0],"wild"
            if not s: continue
            top,what=s; step=2 if what=="wild" else (1 if what in ("grass","bank") else .5)
            top=round(top/step)*step; height[(i,j)]=top; kind_at[(i,j)]=what
            blot=math.sin(x//8*2.1+z//8*1.7)+math.sin(x//8*.9-z//8*2.3)
            if what=="road":
                r=road_dist(x,z); key=("Road",CRACK_C,GRASS) if blot>1.55 else (("Line",YELLOW,ASPHALT) if r<1 and (i+j)//2%5<2 else ("Road",ROAD_C,ASPHALT))
            elif what=="rail": key=("Ballast",G3,GRASS) if blot>1.5 else ("Ballast",BALLAST,GROUND)
            elif what=="quay": key=("Quay",G3,GRASS) if blot>1.6 else ("Quay",WALK_D if blot<-1.2 else WALK_C,COBBLE)
            elif what=="canal": key=("Canal",c(70,84,44),GROUND)
            elif what=="bank": key=("Bank",BANK if blot<.8 else G3,GROUND)
            elif what=="wild": key=("Grass",G3,GRASS)
            elif what=="grass": key=("Grass",MUD_C,GROUND) if blot<-1.7 else ("Grass",G2 if blot>.9 else (G3 if blot<-.8 else G1),GRASS)
            else: key=("Slab",CRACK_C,GRASS) if blot>1.45 else ("Slab",SLAB_D if blot<-.9 else SLAB,CONCRETE)
            cells[(i,j)]=(top,key[0],tuple(key[1]),key[2])
    land=merge(cells,2,-5)
    print("  land by name",{q:sum(1 for p in land if p["Name"]==q) for q in {p["Name"] for p in land}})
    def top_at(x,z): return height.get((math.floor(x/2),math.floor(z/2)),1.0)
    def ground(x,z): return kind_at.get((math.floor(x/2),math.floor(z/2)))
    toxic=[]
    for n,((x0,z0),(x1,z1)) in enumerate(zip(CANAL,CANAL[1:])): # the banks hide what sticks out
        toxic.append(part("Toxic",(15,3.2,math.hypot(x1-x0,z1-z0)+6),((x0+x1)/2,-2.1-n%2*.03,(z0+z1)/2),TOXIC,NEON,{"Transparency":.2,**GHOST},[light(30,.7,TOXIC)],turn=math.degrees(math.atan2(x1-x0,z1-z0))))
    scum=[]; foam=random.Random(5) # lumps that drift on the waste (looks only, so not in PoisonClouds)
    for (x0,z0),(x1,z1) in zip(CANAL,CANAL[1:]):
        long=math.hypot(x1-x0,z1-z0); ux,uz=(x1-x0)/long,(z1-z0)/long
        for k in range(int(long/4)):
            a,b=foam.uniform(0,long),foam.uniform(-5,5); w=foam.choice((1,1.5,2,3)); dark=k%3==0
            scum.append(part("Scum",(w,.5 if dark else .7,foam.choice((1,1.5,2))),(x0+ux*a-uz*b,-.5,z0+uz*a+ux*b),[v*.35 for v in TOXIC] if dark else [min(1,v*.7+.3) for v in TOXIC],SMOOTH if dark else NEON,GHOST,fitted("ScumDark" if dark else "ScumFoam",(4,.6,1.5))))

    # --- placing things ------------------------------------------------------------------------------
    def put(model_id,x,z,face,y=None,radius=2.0):
        props.append(prop(model_id,x,top_at(x,z) if y is None else y,z,face,BLOCKS[model_id])); taken.append((x,z,radius))
    def add_loot(kind,x,y,z,turn,model_id=None):
        w,h,d=WRECK_SIZE.get(model_id) or LOOT_SIZE[kind]
        loot.append(part(kind,(w,h,d),(x,y+h/2,z),LOOT_COLOR[kind],WOOD if kind=="Crate" else METAL,turn=turn+180,children=[model_value(model_id or LOOT_MODEL[kind])])); taken.append((x,z,max(w,d)/2+.5))
    def free(x,z,r): return all(math.hypot(x-a,z-b)>r+q for a,b,q in taken) and all(s.dist(x,z)>r for s in buildings+blocks)
    outside=[] # wrecks: enemies walk round them
    for b in buildings:
        props.append(prop(b.model,b.x,b.y,b.z,b.face,building_blocks(b.model)))
        if getattr(b.plan,"decks",None): # stairs and walkway: more blocks of the same marker
            for x0,x1,y0,y1,z0,z1 in b.plan.decks:
                thin=z1-z0<.6 and y1-y0>2
                props[-1]["Children"].append(b.f.part("Rail" if thin else "Deck",(x1-x0,y1-y0,z1-z0),((x0+x1)/2,(y0+y1)/2,(z0+z1)/2),YELLOW if thin else GREY_D,METAL))
        for kind,x,z,turn in b.plan.loot:
            px,py,pz=b.f.at(x,FLOOR,z); add_loot(kind,px,py,pz,b.face+turn,"ForkliftWreck" if kind=="Wreck" else None)
            if kind=="Wreck": outside.append((loot[-1],b.face+turn,*WRECK_SIZE["ForkliftWreck"][::2]))
        for kind,x,y,z,turn in getattr(b.plan,"high",()): px,py,pz=b.f.at(x,y,z); add_loot(kind,px,py,pz,b.face+turn)
        for x,z in getattr(b.plan,"lamps",()): lanterns.append(b.f.part("LanternGlow",(2.6,.3,2.6),(x,b.plan.h-2.7,z),SODIUM,NEON,props=GHOST,children=[light(34,.8,SODIUM)])); px,py,pz=b.f.at(x,b.plan.h-2.85,z); props.append(prop("HangLamp",px,py,pz,b.face,lambda f:[]))
    for b in blocks: props.append(prop(b.model,b.x,b.y,b.z,b.face,BLOCKS[b.model]))
    for model_id,x,z,face in stacked: put(model_id,x,z,face,9.5,0)
    put("FactoryGate",0,-126,180,None,0); taken+=[(-11,-126,2),(11,-126,2)]
    for d in range(4,len(track)-4,8):
        x,z,face=on_track(d); put("Rails",x,z,face,None,3)
    put("Rails",-8,46,0,hall.y+FLOOR,0)
    buffer=Site(-8,52,180,8,3,hall.y)
    put("RailBuffer",-8,52,180,hall.y+FLOOR,0)
    for x,z,road in CROSSINGS: # railings on both sides of the canal crossings
        ax,az,dx,dz=min(along(road,1),key=lambda q:math.hypot(q[0]-x,q[1]-z)); face=math.degrees(math.atan2(dx,dz))
        for s in (-1,1): put("BridgeRail",ax+dz*s*6.6,az-dx*s*6.6,face+90,top_at(ax,az),5)
    for x in (66,78): put("BridgeRail",x,QUAY_Z+1.4,0,1,5)
    for x,z,face in ((46,-24,0),(66,56,0),(97,-70,0)): # pipes that empty into the canal
        ax,az=min(((p[0],p[1]) for p in along(CANAL,1)),key=lambda q:math.hypot(q[0]-x,q[1]-z)); d=math.hypot(ax-x,az-z)
        put("ToxicPipe",ax+(x-ax)/d*8,az+(z-az)/d*8,math.degrees(math.atan2(ax-x,az-z)),-1.5,4)
    for x in (-150+1,150-1):
        for z in range(-141,115,10): put("FenceChain",x,z,90 if x<0 else 270,min(top_at(x,z-4),top_at(x,z+4)),1)
    for x in range(-144,146,10): put("FenceChain",x,EDGE_S+1,0,min(top_at(x-4,EDGE_S+2),top_at(x+4,EDGE_S+2)),1)
    for x,z,t in ((-60,24,10),(-58,30,80),(-126,48,30),(-54,72,0),(30,-86,20),(18,92,10),(-60,-128,40),(84,-114,15),(120,-16,0)): put("PalletStack",x,z,t,None,3.2)
    for x,z,t in ((-120,40,0),(-64,46,0),(-56,8,0),(84,4,0),(122,-116,0),(-30,20,0),(38,-136,0)): put("CableSpool",x,z,t,None,3.2)
    for x,z,t in ((-4,-34,100),(24,-68,60),(-50,-33,95),(116,20,10),(-10,-119,85),(30,64,5)): put("RoadBlock",x,z,t,None,3)
    for x,z,t in ((-47.5,-122,180),(26,82,90),(64,-88,270)): put("Dumpster",x,z,t,None,3)

    # --- wrecks ----------------------------------------------------------------------------------------
    for model_id,x,z,t in (("TruckWreck",92,-138,95),("TruckWreck",114,-137,80),("TruckWreck",-132,-46,8),("TruckWreck",34,48,176),("TruckWreck",112,76,4),("TruckWreck",-60,-108,82),
                           ("ForkliftWreck",-72,38,40),("ForkliftWreck",-112,54,200),("ForkliftWreck",106,100,30),("ForkliftWreck",82,-24,120),("ForkliftWreck",-52,60,300)):
        add_loot("Wreck",x,min(top_at(x+q,z+r) for q in (-2,2) for r in (-3,3)),z,t,model_id); outside.append((loot[-1],t,WRECK_SIZE[model_id][0],WRECK_SIZE[model_id][2]))

    # --- flood lights, about two in three still work --------------------------------------------------
    n=0
    for road in ROADS:
        for x,z,dx,dz in along(road,38)[1 if road in (MAIN,) else 0:]:
            n+=1; side=1 if n%2 else -1; lx,lz=x+dz*side*8,z-dx*side*8
            if road_dist(lx,lz)<ROAD+1 or not free(lx,lz,1.5) or not EDGE_S+4<lz<SEA_Z-4 or abs(lx)>EDGE_X-4 or ground(lx,lz) in ("canal","bank","rail"): continue
            face=math.degrees(math.atan2(-dz*side,dx*side)); works=n%3!=0
            put("FloodLight" if works else "FloodLightBroken",lx,lz,face)
            if works:
                f=Frame(lx,top_at(lx,lz),lz,face)
                lanterns.append(f.part("LanternGlow",(4,1,.3),(0,14.1,1.1),SODIUM,NEON,props=GHOST,children=[light(54,.8,SODIUM)]+([{"Name":"Flicker","ClassName":"BoolValue","Properties":{"Value":True}}] if n%5<2 else [])))

    # --- more to search outside, then barrels and plants ------------------------------------------------
    def spot(r,low,high,test=lambda x,z: True):
        for _ in range(20000):
            x,z=rng.uniform(-EDGE_X+5,EDGE_X-5),rng.uniform(EDGE_S+7,SEA_Z-6)
            if low<=road_dist(x,z)<=high and free(x,z,r) and ground(x,z) not in ("canal","bank") and test(x,z): return x,z
        raise RuntimeError("no room")
    count=lambda kind: sum(1 for q in loot if q["Name"]==kind)
    apart=[]
    def spread(x,z):
        if any(math.hypot(x-a,z-b)<22 for a,b in apart): return False
        apart.append((x,z)); return True
    for x,z in ((-34,140),(8,139),(118,-78),(-140,-10)): add_loot("Crate",x,top_at(x,z),z,rng.uniform(0,90))
    while count("Crate")<29: x,z=spot(3,ROAD+2,40,spread); add_loot("Crate",x,top_at(x,z),z,rng.uniform(0,90))
    while count("Pile")<37: x,z=spot(3,ROAD+1,40,spread); add_loot("Pile",x,top_at(x,z),z,rng.uniform(0,360))
    by_canal=lambda x,z: 9<path_dist(x,z,CANAL)<15 and z<QUAY_Z
    for _ in range(12): x,z=spot(3,ROAD+1,60,by_canal); put("ToxicBarrels",x,z,rng.uniform(0,360),None,3)
    grass=lambda x,z: ground(x,z)=="grass"
    cracks=lambda x,z: ground(x,z) in ("grass","slab","rail") and z<QUAY_Z and yard.dist(x,z)>0
    for kind,total,gap,test in (("TreeBig",20,4.5,grass),("TreeDry",12,4,grass),("TreeDead",10,3,cracks),("Bush",38,2.5,cracks),("TallGrass",130,1,cracks)):
        for _ in range(total): x,z=spot(gap,ROAD+1,70,test); put(kind,x,z,rng.choice(range(0,360,15)),None,gap*.8)
    edge=[(-EDGE_X-7,z) for z in range(EDGE_S,146,14)]+[(EDGE_X+7,z) for z in range(EDGE_S,146,14) if abs(z+101)>8]+[(x,EDGE_S-7) for x in range(-144,150,14)]
    for n,(x,z) in enumerate(edge):
        x+=rng.uniform(-3,3); z+=rng.uniform(-3,3); put("TreeBig" if n%3 else "TreeDry",x,z,rng.uniform(0,360),top_at(x,z)-.5)
    for x in range(-140,141,28):
        if abs(x-EX)>16: put("Bollard",x,149,0)

    # --- the quay and the boat --------------------------------------------------------------------------
    beacon=(EX-9,138)
    boat=prop("RescueBoat",EX+10,-2,163,0,lambda f:[f.part("Hull",(9,3,22),(0,1.5,0),c(80,120,160),SMOOTH),f.part("Cabin",(6,5.5,6),(0,5.75,-5),c(226,224,214),SMOOTH)])
    extraction=[
        part("Beacon",(3,5.5,3),(beacon[0],top_at(*beacon)+2.75,beacon[1]),RED,METAL,turn=180,children=[light(24,1.2,RED),model_value("FlarePost")]),
        part("Jetty",(10,1,26),(EX,.5,164),WOOD_C,PLANKS,children=fitted("ExpJetty",(10,1,26),1)),
        *[part("Post",(1,7,1),(EX+sx*4.8,-1.5,z),WOOD_D,WOOD,children=fitted("ExpJettyPile",(1,6,1))) for sx in (-1,1) for z in (154,165,176)],
        hidden("Zone",(12,10,26),(EX,5.5,164)),
        model("Boat",[boat]),
    ]
    water=[part("Sea",(700,1,320),(0,-1,SEA_Z+160),WATER,GLASS,{"Transparency":.2,"CanQuery":False}),part("SeaFloor",(700,1,320),(0,-9,SEA_Z+160),c(20,40,52),GROUND,{"CanQuery":False})]
    x0,x1=EX-7,EX+16
    walls=[wall("Wall",(2,60,320),(-EDGE_X-1,25,0)),wall("Wall",(2,60,320),(EDGE_X+1,25,0)),wall("Wall",(320,60,2),(0,25,EDGE_S-1)),
           wall("Wall",(x0+EDGE_X,60,1),((x0-EDGE_X)/2,25,SEA_Z)),wall("Wall",(EDGE_X-x1,60,1),((x1+EDGE_X)/2,25,SEA_Z)),
           wall("Wall",(1,60,28),(x0,25,SEA_Z+13)),wall("Wall",(1,60,28),(x1,25,SEA_Z+13)),wall("Wall",(x1-x0,60,1),((x0+x1)/2,25,SEA_Z+26))]

    # --- enemies: where they come from and the ways they walk ----------------------------------------
    places=[(-144,128),(144,128),(30,128),(-140,60),(-140,-140),(140,-142),(-134,-70),(144,-6),(-60,-27),(-90,-112),(60,-124),(116,-64),(-40,-27),(24,8),(36,66),(-58,110),(112,50),(4,-80),(92,18),(-80,128)]
    spawns=[]
    for i,(x,z) in enumerate(places):
        assert all(b.dist(x,z)>2 for b in buildings+blocks) and ground(x,z)!="canal",("bad spawn",x,z)
        spawns.append(hidden(f"Spawn{i+1}",(2,1,2),(x,top_at(x,z)+.5,z)))
    nodes={}
    wrecks=[Site(p["Properties"]["CFrame"]["CFrame"]["position"][0],p["Properties"]["CFrame"]["CFrame"]["position"][2],t,w,d,0) for p,t,w,d in outside]
    def node(name,x,z,floor=None): nodes[name]=(x,z,top_at(x,z) if floor is None else floor)
    for r,road in enumerate(ROADS):
        for i,(x,z,_,_) in enumerate(along(road,18)):
            if z>EDGE_S and all(s.dist(x,z)>2 for s in wrecks) and all(math.hypot(x-p[0],z-p[1])>8 for p in nodes.values()): node(f"R{r}_{i}",x,z)
    solids=[b for b in blocks if b.nav]
    for gx in range(-138,139,19): # the open yards between the roads
        for gz in range(-136,150,19):
            if road_dist(gx,gz)>9 and ground(gx,gz) not in ("canal","bank",None) and all(b.dist(gx,gz)>2.5 for b in buildings+solids+wrecks): node(f"Y{gx+200}_{gz+200}",gx,gz)
    for x,z,_ in CROSSINGS: node(f"C{round(x)}",x,z)
    up=[(-29.0,-14.5,None),(-11,-13,8.5),(8,-12.3,8.5),(22,-12.3,8.5)]; hi=buildings.index(hall)
    for k,(lx,lz,y) in enumerate(up): p=hall.f.at(lx,0,lz); node(f"Up{k}",p[0],p[2],hall.y+(y or FLOOR))
    way=walk_graph(buildings,nodes,top_at,solids+wrecks+[buffer],True,apart={"Up0","Up1","Up2","Up3"},extra=[(f"H{hi}_room7","Up0"),("Up0","Up1"),("Up1","Up2"),("Up2","Up3")])
    print("  props",len(props),"land",len(land),"lamps",len(lanterns))
    return "Factory",model("Factory",[model("Island",land+water),model("Walls",walls),folder("Props",props),folder("Loot",loot),folder("Spawns",spawns),
        folder("Lanterns",lanterns),folder("PoisonClouds",toxic),model("Scum",scum),folder("Boss",[hidden("Spawn",(4,1,4),(-92,yard.y+.5,44),180)]),model("Extraction",extraction),way,
        hidden("StartSpawn",(8,1,8),(0,top_at(0,-140)+.5,-140),180)])
