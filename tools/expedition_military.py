# Schrootexpeditie area 3, "Militair onderzoekscomplex" (run through tools/generate_expedition_maps.py).
# An overgrown army base. In the middle a hill with the secret lab inside: a ramp leads down to its blast
# doors, and the boss waits on the square in front. South-west: barracks and headquarters, west: garage,
# north-west: the big radar on its hill. East: the runway with a cargo plane that broke in two, the hangar,
# the control tower and a helipad. The boat comes to the quay in the north.
#
# Buildings come from assets/blender/military_plan.py; blocks and models work as in expedition_factory.py.
import math, random
from expedition_outskirts import (part,light,model,folder,hidden,wall,prop,Frame,path_dist,along,c,Site,merge,simple,building_blocks,walk_graph,model_value,fitted,plan_of,
    bump,clamp,smooth,noise,LOOT_MODEL,LOOT_COLOR,LOOT_SIZE,GHOST,NEON,WOOD,PLANKS,CONCRETE,COBBLE,METAL,GRASS,GROUND,GLASS,SMOOTH,FABRIC,ASPHALT,
    ROAD_C,LINE_C,CRACK_C,WALK_C,WALK_D,G1,G2,G3,MUD_C,WOOD_C,WOOD_D,GREY,GREY_D,RUST,RED,WATER,QUAY_Z,EDGE_X,EDGE_S,SEA_Z,FLOOR)
from expedition_factory import BLOCKS,SLAB,SLAB_D,TOXIC,YELLOW,box,legs
import military_plan  # adds the buildings to PLANS

OLIVE=c(98,108,64); OLIVE_D=c(70,78,46); SAND=c(184,164,116); PLANE=c(142,152,144); COLD=c(205,228,255); LABGLOW=c(90,220,130)
ROAD=6.0
MAIN=[(0,-156),(0,-132),(-4,-112),(0,-90),(0,-62),(0,-26)]
CROSS=[(-130,-62),(-62,-58),(0,-60),(50,-54),(96,-52)]
WEST=[(-4,-112),(-50,-117),(-108,-117),(-130,-98),(-130,-62),(-129,0),(-118,42),(-78,62),(-70,98),(-72,128)]
SQUARE_W=[(0,-26),(-50,-13),(-129,-4)]
SQUARE_E=[(0,-26),(48,-14),(96,-10)]
SOUTH=[(-4,-112),(50,-119),(98,-119)]
NE=[(108,58),(114,92),(110,128)]
RADAR=[(-124,18),(-138,42),(-132,66)]
QUAY=[(-146,128),(146,128)]
RUNWAY=[(108,-128),(108,58)]; RUNWAY_R=13
ROADS=[MAIN,CROSS,WEST,SQUARE_W,SQUARE_E,SOUTH,NE,RADAR,QUAY]
PAD=(76,92,14)                 # helipad
EX=30                          # where the boat comes
LAB_Y=-4.0; HILL=14.0; RAMP=24 # floor of the lab, top of the hill above it, length of the way down

def road_dist(x,z): return min(min(path_dist(x,z,r) for r in ROADS),path_dist(x,z,RUNWAY)-RUNWAY_R+ROAD)
def base(x,z):
    h=bump(x,z,-116,88,44,8)+bump(x,z,-86,-90,56,2)+bump(x,z,44,-90,44,2)
    return 1+h*smooth((QUAY_Z+2-z)/16)*smooth((z+150)/20)

def tower_legs(f):
    out=[f.part("Leg",(1,16,1),(sx*3.5,8,sz*3.5),WOOD_D,WOOD) for sx in (-1,1) for sz in (-1,1)]
    return out+[f.part("Deck",(10,.6,10),(0,16.2,0),WOOD_C,PLANKS),f.part("Rail",(10,3,.5),(0,18,4.75),OLIVE,WOOD),f.part("Rail",(10,3,.5),(0,18,-4.75),OLIVE,WOOD),f.part("Roof",(11,2,11),(0,24.5,0),OLIVE_D,WOOD)]
BLOCKS=dict(BLOCKS,**{
    "RadarDish":simple(((10,2,10),(0,1,0),GREY,CONCRETE,True),((6,12,6),(0,8,0),OLIVE,METAL,True),((22,20,3),(0,25,3),c(200,206,206),METAL,False)),
    "WatchTower":tower_legs,"WatchTowerBroken":tower_legs,
    "PlaneWing":simple(((34,2,7),(0,1.2,.5),PLANE,METAL,True)),"HeliWreck":simple(((6,7,13),(0,4,1),OLIVE,METAL,True),((2,2,10),(0,6.2,-11),OLIVE,METAL,True)),
    "Sandbags":simple(((12,3,2.5),(0,1.5,.3),SAND,FABRIC,True)),"Hedgehog":simple(((4,3.5,4),(0,1.75,0),RUST,METAL,True)),
    "RazorWire":simple(((10,3,2),(0,1.5,0),GREY,METAL,True)),"MissileLauncher":simple(((6,3,14),(0,1.5,-1),OLIVE,METAL,True),((5,4,12),(0,8,0),c(210,210,200),METAL,False)),
    "Generator":simple(box(6,4.2,3.5,OLIVE)),"AmmoStack":simple(box(6,3,3,OLIVE,WOOD)),"FlagPole":simple(((.6,24,.6),(0,12,0),GREY,METAL,True),((5.5,4,.3),(3,21,0),OLIVE,FABRIC,False)),
    "CamoNet":simple(*[((.6,8,.6),(x,4,z),WOOD_D,WOOD,True) for x in (-7.75,7.75) for z in (-5.75,5.75)],((18,.5,14),(0,8.5,0),OLIVE,FABRIC,False)),
    "MineSign":simple(((3,2.2,.4),(0,4,0),RED,WOOD,False),((.4,4,.4),(0,2,0),WOOD_D,WOOD,False)),
    "ArmyGate":simple(((4,12,4),(-11,6,0),GREY,CONCRETE,True),((4,12,4),(11,6,0),GREY,CONCRETE,True),((22,6,1),(0,15,0),OLIVE_D,METAL,True)),
    "LabVent":simple(box(4,4,4,GREY)),
})
WRECK_SIZE={"JeepWreck":(4.5,4.5,10),"ArmyTruck":(6,6.5,15),"TankWreck":(9,6.5,13)}

def military():
    rng=random.Random(73)
    props=[]; loot=[]; lanterns=[]; sites=[]; buildings=[]; blocks=[]; taken=[]
    # --- buildings and other big things ------------------------------------------------------------
    def add(model_id,x,z,face,y=None):
        p=plan_of(model_id); s=Site(x,z,face,p.w,p.d,base(x,z) if y is None else y); s.model,s.plan=model_id,p; buildings.append(s)
        if model_id!="Lab": sites.append(s)
        return s
    lab=add("Lab",0,62,180,LAB_Y)
    add("Barracks",-101,-88,0); add("BarracksB",-66,-88,180); add("Barracks",-28,-85,0); add("BarracksB",-94,94,90)
    add("Headquarters",-62,-34,180); add("Garage",-88,22,180); add("Hangar",70,36,90); add("ControlTower",80,-31,0)
    for x,z,t in ((22,-88,180),(42,-88,180),(62,-86,180)): add("Tent",x,z,t)
    add("GateHouse",15,-138,270)
    plane=[add("PlaneFront",111,-52,197,1),add("PlaneTail",103,-100,12,1)]
    def big(model_id,x,z,face,w,d,y=None):
        s=Site(x,z,face,w,d,base(x,z) if y is None else y); s.model=model_id; blocks.append(s); sites.append(s); return s
    big("RadarDish",-116,88,215,12,12); big("PlaneWing",130,-72,60,36,9,1); big("HeliWreck",PAD[0]+1,PAD[1]+2,35,7,26,1)
    big("MissileLauncher",-24,-38,150,7,17); big("MissileLauncher",30,-38,205,7,17); big("ContainerGrey",-44,104,90,9,20); big("ContainerBlue",-46,92,84,9,20); big("ContainerGrey",136,96,2,9,20)
    for n,(x,z) in enumerate(((-139,-135),(139,-135),(-139,108),(138,72),(-28,-137),(-88,-36))): big("WatchTowerBroken" if n in (1,2) else "WatchTower",x,z,(0,0,180,270,0,90)[n],9,9)
    square=Site(0,-2,0,40,24,1); square.model="Square"; sites.append(square)
    solid=buildings+blocks
    for i,a in enumerate(solid): # nothing may stand on a road or in something else
        for x,_,z in a.points(0):
            if a not in plane and a.model!="PlaneWing" and road_dist(x,z)<ROAD: print("  ! on a road:",a.model,round(x),round(z)); break
            q=[b.model for b in solid[:i] if b.dist(x,z)<.5]
            if q: print("  ! in",q,a.model,round(x),round(z)); break

    # --- the ground ----------------------------------------------------------------------------------
    front=lab.d/2
    def hill(x,z):
        """Height of the lab hill above the land, or None in the cut in front of its doors (then the height)."""
        lx,lz=lab.local(x,z)
        width=19 if lz<front+8 else 19-9*clamp((lz-front-8)/6)
        if front<=lz<front+RAMP+4 and abs(lx)<width+2:
            low=LAB_Y+max(0,lz-front-4)*.25
            return 0,(low if abs(lx)<width else (low+1)/2) if low<1 else 1.0
        q=math.hypot(max(0,abs(lx)-32),max(0,-front-lz),max(0,lz-front+1)*1.2)
        up=(HILL-1)*(1-smooth(q/15))
        if lz>front: up*=smooth((abs(lx)-34)/9)
        return up,None
    def shape(x,z):
        """(top, what)"""
        if z>SEA_Z: return None
        h=base(x,z); d=max(abs(x)-EDGE_X,EDGE_S-z)
        if d>0: return (h+min(13,2+d*.8+noise(x,z)*1.6),"wild")
        r=road_dist(x,z); up,cut=hill(x,z)
        if cut is not None and cut<1: return (cut,"cut")
        if z>QUAY_Z and r>ROAD: return (1.0,"quay")
        if up>.4: return (min(HILL,h+up+noise(x,z)*.35),"hill")
        if path_dist(x,z,RUNWAY)<RUNWAY_R and z<60: return (1.0,"runway")
        if r<ROAD: return (h,"road")
        if math.hypot(x-PAD[0],z-PAD[1])<PAD[2]: return (1.0,"pad")
        green=noise(x*.7-14,z*.7)+noise(x*.33,z*.33+11)*.8
        near=sorted((s.dist(x,z),i) for i,s in enumerate(sites))[:2]
        level,what=h,"slab"
        if green>-.1 and near[0][0]>3 and r>ROAD+2: level,what=h+.5+clamp((r-ROAD-2)/6)*max(0,noise(x,z))*.8,"grass"
        for q,i in reversed(near):
            if q<9: s=sites[i]; level=s.y+(level-s.y)*smooth((q-s.margin)/6.5)
        return (level,what)
    height={}; cells={}; roof={}; kind_at={}
    for i in range(-84,84):
        for j in range(-84,76):
            x,z=i*2+1,j*2+1; s=shape(x,z)
            if s and s[1]=="wild": s=(shape(max(-164,min(164,x//4*4+2)),z//4*4+2) or s)[0],"wild"
            if not s: continue
            top,what=s; step=2 if what=="wild" else (1 if what in ("grass","hill") else .5)
            top=round(top/step)*step; height[(i,j)]=top; kind_at[(i,j)]=what
            blot=math.sin(x//8*2.1+z//8*1.7)+math.sin(x//8*.9-z//8*2.3)
            if what=="road": key=("Road",CRACK_C,GRASS) if blot>1.55 else ("Road",ROAD_C,ASPHALT)
            elif what=="runway":
                a=abs(x-RUNWAY[0][0]); paint=a<1.5 and z//6%3==0 or 10<a<12 or z>50 and a<9 and int(a+1)//2%2
                key=("Runway",CRACK_C,GRASS) if blot>1.5 else (("Line",LINE_C,ASPHALT) if paint else ("Runway",c(74,76,82),ASPHALT))
            elif what=="pad":
                dx,dz=abs(x-PAD[0]),z-PAD[1]; ring=11<math.hypot(dx,dz)<13; letter=4<=dx<6 and abs(dz)<7 or dx<4 and abs(dz)<1.5
                key=("Pad",YELLOW if ring else (LINE_C if letter else SLAB_D),CONCRETE)
            elif what=="cut": key=("Ramp",SLAB_D if blot<.6 else SLAB,CONCRETE)
            elif what=="quay": key=("Quay",G3,GRASS) if blot>1.6 else ("Quay",WALK_D if blot<-1.2 else WALK_C,COBBLE)
            elif what=="wild": key=("Grass",G3,GRASS)
            elif what in ("grass","hill"): key=("Grass",MUD_C,GROUND) if blot<-1.7 else ("Grass",G2 if blot>.9 else (G3 if blot<-.8 else G1),GRASS)
            else: key=("Slab",CRACK_C,GRASS) if blot>1.35 else ("Slab",SLAB_D if blot<-.9 else SLAB,CONCRETE)
            (roof if lab.dist(x,z)<.5 else cells)[(i,j)]=(top,key[0],tuple(key[1]),key[2])
    land=merge(cells,2,-6)+merge(roof,2,LAB_Y+lab.plan.h+.5) # the hill above the lab is hollow
    print("  land by name",{q:sum(1 for p in land if p["Name"]==q) for q in {p["Name"] for p in land}})
    def top_at(x,z): return height.get((math.floor(x/2),math.floor(z/2)),1.0)
    def ground(x,z): return kind_at.get((math.floor(x/2),math.floor(z/2)))

    # --- placing things ------------------------------------------------------------------------------
    def put(model_id,x,z,face,y=None,radius=2.0):
        props.append(prop(model_id,x,top_at(x,z) if y is None else y,z,face,BLOCKS[model_id])); taken.append((x,z,radius))
    def add_loot(kind,x,y,z,turn,model_id=None):
        w,h,d=WRECK_SIZE.get(model_id) or LOOT_SIZE[kind]
        loot.append(part(kind,(w,h,d),(x,y+h/2,z),OLIVE if kind=="Wreck" else LOOT_COLOR[kind],WOOD if kind=="Crate" else METAL,turn=turn+180,children=[model_value(model_id or LOOT_MODEL[kind])])); taken.append((x,z,max(w,d)/2+.5))
    def free(x,z,r): return all(math.hypot(x-a,z-b)>r+q for a,b,q in taken) and all(s.dist(x,z)>r for s in buildings+blocks)
    outside=[] # wrecks and barriers: enemies walk round them
    for b in buildings:
        props.append(prop(b.model,b.x,b.y,b.z,b.face,building_blocks(b.model)))
        for kind,x,z,turn in b.plan.loot:
            px,py,pz=b.f.at(x,FLOOR,z); add_loot(kind,px,py,pz,b.face+turn,"JeepWreck" if kind=="Wreck" else None)
            if kind=="Wreck": outside.append((px,pz,b.face+turn,*WRECK_SIZE["JeepWreck"][::2]))
        for x,z in getattr(b.plan,"lamps",()):
            red=b is lab and z==16
            lanterns.append(b.f.part("LanternGlow",(2.6,.3,2.6),(x,b.plan.h-2.7,z),RED if red else COLD,NEON,props=GHOST,children=[light(34 if b.plan.w>20 else 20,.9 if red else .7,RED if red else COLD)])); px,py,pz=b.f.at(x,b.plan.h-2.85,z); props.insert(0,prop("HangLamp",px,py,pz,b.face,lambda f:[]))
        if b is lab: # concrete front and the open blast doors
            children=props[-1]["Children"]
            children.append(b.f.part("Front",(68,6,2.5),(0,15,front-.3),SLAB,CONCRETE))
            for s in (-1,1): children.append(b.f.part("BlastDoor",(9,10,1.5),(s*13,5.5,front+1.4),GREY_D,METAL))
            for kind,x,z,_ in b.plan.furniture:
                if kind=="specimen": lanterns.append(b.f.part("TankGlow",(.6,.6,.6),(x,5,z+2.7),LABGLOW,NEON,props=GHOST,children=[light(18,.6,LABGLOW)]))
    for b in blocks: props.append(prop(b.model,b.x,b.y,b.z,b.face,BLOCKS[b.model]))
    toxic=[]
    for x,z,w,d in ((-17.5,3,8,8),(18,-2,7,9)): toxic.append(lab.f.part("Toxic",(w,.4,d),(x,FLOOR+.2,z),TOXIC,NEON,{"Transparency":.2,**GHOST}))
    scum=[lab.f.part("Scum",(.8+k%3*.5,.5,.8+k%2*.6),(x+math.sin(k*2.4)*w*.36,FLOOR+.4,z+math.cos(k*3.7)*d*.36),[v*.35 for v in TOXIC] if k%3==0 else [min(1,v*.7+.3) for v in TOXIC],SMOOTH if k%3==0 else NEON,GHOST,fitted("ScumDark" if k%3==0 else "ScumFoam",(4,.6,1.5)))
        for x,z,w,d in ((-17.5,3,8,8),(18,-2,7,9)) for k in range(8)]
    put("ArmyGate",0,-126,180,None,0); taken+=[(-11,-126,3),(11,-126,3)]
    taken+=[(0,0,9),(0,-20,9),(0,-32,6)] # the boss, and the view of the lab
    def barrier(model_id,x,z,face,w,d,r=None):
        put(model_id,x,z,face,None,r or w/2); outside.append((x,z,face,w,d))
    for x,z,t in ((-13,-116,185),(13,-104,175),(-21,-4,270),(21,-6,90),(-15,8,215),(15,8,145),(46,-34,180),(-40,-52,0),(88,-68,270),(-10.5,-72,90),(-120,-30,90),(92,74,90),(-52,68,250)): barrier("Sandbags",x,z,t,12,3)
    for x,z,t in ((-10,-100,20),(12,-78,50),(-14,-24,10),(16,-20,70),(24,2,30),(-26,4,60),(90,-14,15),(-60,-68,40),(60,-66,0),(-84,-50,30),(94,-124,80),(-120,56,45),(100,72,10)): barrier("Hedgehog",x,z,t,4,4)
    for x,z,t in ((-36,-128,5),(40,-130,175),(-122,-46,90),(66,-14,170),(-46,-2,10),(-98,-46,0),(20,-68,0),(84,-86,80),(-108,64,30),(58,78,60),(-58,84,100)): barrier("RazorWire",x,z,t,10,2)
    for x,z,t in ((-28,14,60),(28,14,300),(-88,37,0),(68,-30,0),(48,68,90),(-43.5,-36,90)): barrier("Generator",x,z,t,6,3.5)
    for x,z,t in ((-34,-28,20),(38,-28,200),(76,-72,30),(-116,8,90),(48,4,0),(-20,-66,180),(-66,46,10)): barrier("AmmoStack",x,z,t,6,3)
    put("CamoNet",44,-44,8,None,0); put("CamoNet",-104,-34,95,None,0)
    put("FlagPole",-42,-46,0)
    for x,z in ((-14,34),(20,58),(-22,72)): put("LabVent",x,z,rng.uniform(0,90),None,3)
    for x,z,t in ((-36,-136,200),(56,-134,170),(-144,-60,90),(-113,44,0),(60,-4,180),(128,30,250),(134,-20,270)): put("MineSign",x,z,t,None,1.5)
    for x,z,t in ((-20,30,0),(22,30,0),(-60,4,0),(124,8,0),(-46,114,0)): put("ToxicBarrels",x,z,t,None,3)
    for x in (-149,149):
        for z in range(-141,115,10): put("FenceChain",x,z,90 if x<0 else 270,min(top_at(x,z-4),top_at(x,z+4)),1)
    for x in range(-144,146,10): put("FenceChain",x,EDGE_S+1,0,min(top_at(x-4,EDGE_S+2),top_at(x+4,EDGE_S+2)),1)

    # --- wrecks ----------------------------------------------------------------------------------------
    for model_id,x,z,t in (("TankWreck",-27,-20.5,120),("TankWreck",100,-26,250),("TankWreck",-104,48,35),("ArmyTruck",-126,-82,176),("ArmyTruck",3,-46,8),("ArmyTruck",54,-124,95),("ArmyTruck",-58,120,70),
                           ("JeepWreck",44,-44,15),("JeepWreck",-104,-34,95),("JeepWreck",116,70,20)):
        add_loot("Wreck",x,min(top_at(x+q,z+r) for q in (-2,2) for r in (-3,3)),z,t,model_id); outside.append((x,z,t,WRECK_SIZE[model_id][0],WRECK_SIZE[model_id][2]))

    # --- flood lights, about two in three still work --------------------------------------------------
    n=0
    for road in ROADS+[RUNWAY]:
        for x,z,dx,dz in along(road,34)[1 if road is MAIN else 0:]:
            n+=1; side=1 if n%2 else -1; o=8 if road is not RUNWAY else RUNWAY_R+2; lx,lz=x+dz*side*o,z-dx*side*o
            if road_dist(lx,lz)<ROAD+1 or not free(lx,lz,1.5) or not EDGE_S+4<lz<SEA_Z-4 or abs(lx)>EDGE_X-4 or ground(lx,lz) in ("cut","hill"): continue
            face=math.degrees(math.atan2(-dz*side,dx*side)); works=n%3!=0
            put("FloodLight" if works else "FloodLightBroken",lx,lz,face)
            if works:
                f=Frame(lx,top_at(lx,lz),lz,face)
                lanterns.append(f.part("LanternGlow",(4,1,.3),(0,14.1,1.1),COLD,NEON,props=GHOST,children=[light(54,.8,COLD)]+([{"Name":"Flicker","ClassName":"BoolValue","Properties":{"Value":True}}] if n%5<2 else [])))

    # --- more to search outside, then plants -----------------------------------------------------------
    def spot(r,low,high,test=lambda x,z: True):
        for _ in range(20000):
            x,z=rng.uniform(-EDGE_X+5,EDGE_X-5),rng.uniform(EDGE_S+7,SEA_Z-6)
            if low<=road_dist(x,z)<=high and free(x,z,r) and ground(x,z) not in ("cut","pad") and test(x,z): return x,z
        raise RuntimeError("no room")
    count=lambda kind: sum(1 for q in loot if q["Name"]==kind)
    apart=[]
    def spread(x,z):
        if ground(x,z)=="hill" or any(math.hypot(x-a,z-b)<22 for a,b in apart): return False
        apart.append((x,z)); return True
    for x,z in ((-34,140),(66,139),(66,82),(131,-58)): add_loot("Crate",x,top_at(x,z),z,rng.uniform(0,90))
    while count("Crate")<39: x,z=spot(3,ROAD+2,40,spread); add_loot("Crate",x,top_at(x,z),z,rng.uniform(0,90))
    while count("Pile")<25: x,z=spot(3,ROAD+1,40,spread); add_loot("Pile",x,top_at(x,z),z,rng.uniform(0,360))
    grass=lambda x,z: ground(x,z) in ("grass","hill") and not (abs(x)<34 and 8<z<42)
    cracks=lambda x,z: ground(x,z) in ("grass","slab","hill") and z<QUAY_Z and square.dist(x,z)>0
    for kind,total,gap,test in (("TreeBig",26,4.5,grass),("TreeDry",12,4,grass),("TreeDead",12,3,cracks),("Bush",46,2.5,cracks),("TallGrass",140,1,cracks)):
        for _ in range(total): x,z=spot(gap,ROAD+1,70,test); put(kind,x,z,rng.choice(range(0,360,15)),None,gap*.8)
    for _ in range(26): # weeds through the runway
        x,z=RUNWAY[0][0]+rng.uniform(-12,12),rng.uniform(-124,56)
        if free(x,z,1.5): put("TallGrass",x,z,rng.choice(range(0,360,15)),None,1)
    edge=[(-EDGE_X-7,z) for z in range(EDGE_S,146,14)]+[(EDGE_X+7,z) for z in range(EDGE_S,146,14)]+[(x,EDGE_S-7) for x in range(-144,150,14)]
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
    wrecks=[Site(x,z,t,w,d,0) for x,z,t,w,d in outside]
    places=[(-144,128),(144,128),(0,128),(-132,60),(-120,-138),(120,-136),(-130,-62),(108,20),(-60,-14),(-90,-117),(60,-119),(108,-14),(-40,-59),(60,-54),(112,96),(-70,110),(-100,-62),(0,-84),(58,-10),(-90,128)]
    spawns=[]
    for i,(x,z) in enumerate(places):
        assert all(b.dist(x,z)>2 for b in buildings+blocks+wrecks) and ground(x,z)!="cut",("bad spawn",x,z)
        spawns.append(hidden(f"Spawn{i+1}",(2,1,2),(x,top_at(x,z)+.5,z)))
    nodes={}
    def node(name,x,z,floor=None): nodes[name]=(x,z,top_at(x,z) if floor is None else floor)
    for r,road in enumerate(ROADS+[RUNWAY]):
        for i,(x,z,_,_) in enumerate(along(road,18)):
            if z>EDGE_S and all(s.dist(x,z)>2 for s in wrecks+buildings+blocks) and all(math.hypot(x-p[0],z-p[1])>8 for p in nodes.values()): node(f"R{r}_{i}",x,z)
    for gx in range(-138,139,19): # the open yards between the roads
        for gz in range(-136,150,19):
            if road_dist(gx,gz)>9 and ground(gx,gz) not in ("cut",None) and all(b.dist(gx,gz)>2.5 for b in buildings+blocks+wrecks) and all(math.hypot(gx-p[0],gz-p[1])>8 for p in nodes.values()): node(f"Y{gx+200}_{gz+200}",gx,gz)
    for k,z in enumerate((-12,12,24)): node(f"Ramp{k}",0,z)
    way=walk_graph(buildings,nodes,top_at,blocks+wrecks,True,fly=5.5)
    print("  props",len(props),"land",len(land),"lamps",len(lanterns))
    return "Military",model("Military",[model("Island",land+water),model("Walls",walls),folder("Props",props),folder("Loot",loot),folder("Spawns",spawns),
        folder("Lanterns",lanterns),folder("PoisonClouds",toxic),model("Scum",scum),folder("Boss",[hidden("Spawn",(4,1,4),(0,1.5,0),180)]),model("Extraction",extraction),way,
        hidden("StartSpawn",(8,1,8),(0,top_at(0,-140)+.5,-140),180)])
