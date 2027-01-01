# Story maps of stages 11-15 (run through tools/generate_story_maps.py, which has the building blocks).
import math, random
from generate_story_maps import *
from story_stages_b import spawn_model, noise, disc

def hint(points,x,z,gap): return any(math.hypot(x-p[0],z-p[1])<gap for p in points)
def face_to(x,z,tx,tz): return math.degrees(math.atan2(tx-x,tz-z))
def glow(rng_,bright,col): return [light(rng_,bright,col)]

# ---------------------------------------------------------------------------------------------
# Stage 11: Paddenstoelenwoud. A valley between two mountain ridges, full of giant mushrooms. Poison
# clouds hang over the low pools; the ways round them are open.
#   step Find     the receiver beeps faster near the transmitter (one of seven places)
#   step Battery  carry a battery from one of the researchers' huts to it (Goal moves there)
#   step Drawing  open the cupboards in the huts (the drawing)

def stage11():
    rng=random.Random(1111)
    MID=[(0,-170),(0,-120),(-26,-70),(24,-10),(-18,56),(6,120),(0,160)]     # the middle line of the valley
    def mid_x(z):
        for (ax,az),(bx,bz) in zip(MID,MID[1:]):
            if az<=z<=bz:
                t=(z-az)/(bz-az); t=t*t*(3-2*t); return ax+(bx-ax)*t
        return MID[0][0] if z<MID[0][1] else MID[-1][0]
    def half(z): return 52+7*math.sin(z/23)+4*math.sin(z/9+1)
    POOLS=[(-30,-96,15),(4,-62,13),(28,-34,16),(-14,2,17),(46,20,13),(-44,40,14),(4,62,16),(-26,96,14),(32,98,13)]
    HUTS=[(-58,-58,60),(60,-4,-80),(-52,72,100),(36,130,200)]
    def height(x,z):
        if z<-158: return 0.8-(-158-z)*0.18 if z>-196 and abs(x)<150 else None      # the beach in the south
        if z>168 or abs(x)>132: return None
        d=abs(x-mid_x(z))-half(z)
        if z<-140: d-=(-140-z)*1.4                                                   # the valley opens to the sea
        base=2 if noise(x//8*8,z//8*8,0.6)>0.6 else 1.5
        if z>146: d=max(d,z-146)
        if d>0: return 2+3*round((min(44,6+d*1.5)+2*noise(x//12*12,z//12*12,0.9))/3)
        for hx,hz,_ in HUTS:
            if math.hypot(x-hx,z-hz)<13: return 2.5
        for px,pz,r in POOLS:
            q=disc(x,z,px,pz,r-3,1.0)
            if q<0: return 0.5
        return base
    def look(top,x,z):
        if z<-146: return ("Sand",SAND_WET if top<0.4 else c(150,142,116),SAND)
        if top>7: return ("Ridge",c(66,72,64) if noise(x//8*8,z//8*8)>0 else c(78,82,70),ROCK)
        if top<=0.5: return ("Pool",c(72,84,44),MUD)
        if abs(x-mid_x(z)-9*math.sin(z/17))<3.4: return ("Path",c(112,98,82),GROUND)
        return ("Moss",c(70,86,64) if noise(x//12*12,z//8*8,1.5)>0.2 else c(84,80,96),GRASS)
    land=ground((-132,132,-196,168),height,look,cell=4)+sea()
    land+=crags((-132,132,-196,168),height,look,cell=4,every=60,seed=111,skip=lambda x,z: z<-160 or z>150 or abs(x-mid_x(z))>half(z)+34)
    def top_at(x,z): return round((height(x//4*4+2,z//4*4+2) or 0)*2)/2
    walls=[]
    for z in range(-150,150,12):
        for s in (-1,1): walls.append(wall("Wall",(2,50,16),(mid_x(z+6)+s*(half(z+6)+4),24,z+6)))
    walls+=[wall("Wall",(120,50,2),(0,24,152))]+[wall("Wall",(2,40,50),(s*70,18,-172)) for s in (-1,1)]+[wall("Wall",(144,40,2),(0,18,-196))]
    clouds=[part("Cloud",(r*2-4,5,r*2-4),(x,2.6,z),c(150,210,70),GLASS,dict(GHOST,Transparency=1)) for x,z,r in POOLS]
    # what you see of the clouds: floating blocks, thick over the middle of a pool
    pr=random.Random(11); puffs=[]
    for x,z,r in POOLS:
        for k in range(7):
            a=k*0.9+pr.random(); q=0 if k==0 else (r-5)*pr.uniform(0.5,0.95); w=pr.uniform(6,10)
            puffs.append(part("Puff",(w,w*0.5,w),(x+q*math.sin(a),pr.uniform(1.6,4.2),z+q*math.cos(a)),c(170,225,90) if k%2 else c(140,200,80),SMOOTH,dict(GHOST,Transparency=0.6),[looks("Cloud")],turn=90*(k%4)))
    _=[ball("Puff",rng.uniform(4,8),(x+rng.uniform(-r,r)*0.6,rng.uniform(1.5,5),z+rng.uniform(-r,r)*0.6),c(170,225,90),GLASS,dict(GHOST,Transparency=0.8)) for x,z,r in POOLS for _ in range(3)]

    props=[]; deco=[]; taken=[(x,z) for x,z,_ in HUTS]
    PLACES=[(-46,-24),(56,34),(-60,100),(44,72),(-30,132),(30,60),(-52,14)]
    PLACES=[(mid_x(z)+(28 if x>0 else -28)+(x%7),z) for x,z in PLACES]
    taken+=PLACES
    def big(f):
        return [f.part("Stem",(4,20,4),(0,10,0),c(206,196,176),SMOOTH),f.part("Cap",(20,4,20),(0,21.5,0),c(150,60,70),SMOOTH),f.part("CapTop",(13,3,13),(0,24.8,0),c(170,74,80),SMOOTH),
                f.part("Gills",(16,0.6,16),(0,19.3,0),c(52,104,90),NEON,props=GHOST,children=glow(26,0.6,c(120,230,200)))]
    def mid(f):
        return [f.part("Stem",(2.4,10,2.4),(0,5,0),c(196,188,172),SMOOTH),f.part("Cap",(11,3,11),(0,11,0),c(96,78,150),SMOOTH),f.part("CapTop",(6.6,2,6.6),(0,13.4,0),c(116,96,170),SMOOTH)]
    def small(f):
        return [f.part("Stem",(0.6,h,0.6),(x,h/2,z),c(210,204,190),SMOOTH,props=GHOST) for x,h,z in ((0,2.4,0),(1.3,1.6,0.6),(-1,1.2,-0.8))]+[f.part("Cap",(w,0.8,w),(x,h+0.3,z),c(58,124,104),NEON,props=GHOST) for x,h,z,w in ((0,2.4,0,2.2),(1.3,1.6,0.6,1.6),(-1,1.2,-0.8,1.4))]
    def log(f): return [f.part("Log",(3.4,3.4,18),(0,1.6,0),c(88,72,56),WOOD),f.part("Fungus",(2.2,0.6,3),(1.9,2.4,3),c(220,150,70),SMOOTH,props=GHOST)]
    def scatter(model_id,count,gap,blocks,edge,path):
        n=0; tries=0
        while n<count and tries<4000:
            tries+=1; z=rng.uniform(-134,142); w=half(z)-edge; x=mid_x(z)+rng.uniform(-w,w)
            if hint(taken,x,z,gap) or hint([(a,b) for a,b,_ in HUTS],x,z,17) or abs(x-mid_x(z)-9*math.sin(z/17))<path: continue
            taken.append((x,z)); n+=1; props.append(prop(model_id,x,top_at(x,z),z,rng.uniform(0,360),blocks))
    scatter("MushroomTall",22,15,big,3,8); scatter("MushroomMid",26,9,mid,2,6.5); scatter("MushroomGlow",36,6,small,2,4.5); scatter("RottenLog",7,12,log,10,12)

    boxes=[]; batteries=[]; lanterns=[]
    def hut_blocks(f):
        m,_=house("Hut",f,13,12,c(200,188,164),c(140,60,66),h=9.0,lamp=False); return m["Children"]
    for i,(x,z,face) in enumerate(HUTS):
        y=top_at(x,z); f=Frame(x,y,z,face); props.append(prop("MushroomHut",x,y,z,face,hut_blocks))
        for k,(kind,lx,lz,t) in enumerate([("cupboard",-3.6,-4.2,0),(("drawer","chest")[i%2],3.4,-4.0,0)]):
            boxes.append(container(kind,f"{kind.capitalize()}{i+1}{'ab'[k]}",Frame(*f.at(lx,0.4,lz),face+t)))
        batteries.append(f.part("Zware accu",(2.2,1.6,1.4),(4.6,1.2,1.5),c(70,90,70),METAL,children=[looks("Accu")]))
        deco.append(f.part("InsideLight",(0.6,0.6,0.6),(0,8,0),WARM,NEON,GHOST,glow(18,0.8,WARM)))
        lx,ly,lz=f.at(5.5,0,8); lanterns.append(lantern(f"Hut{i+1}",lx,top_at(lx,lz),lz,WARM))
    for i in range(12):
        z=-146+i*25; z+=6*(i==5); x=mid_x(z)+9*math.sin(z/17)+(5.5 if i%2 else -5.5); lanterns.append(lantern(f"Lantern{i+1}",x,top_at(x,z),z,WARM if i%2 else c(150,240,200)))
    def mast_blocks(f):
        m=c(140,146,150); return [f.part("Box",(3,3.4,2),(0,1.7,0),c(90,104,90),METAL),f.part("Mast",(0.6,13,0.6),(0,9,-0.4),m,METAL),f.part("Bar",(4,0.3,0.3),(0,13,-0.4),m,METAL,props=GHOST),
            f.part("Beacon",(0.9,0.9,0.9),(0,15.8,-0.4),RED,NEON,props=GHOST,children=glow(16,1,RED))]
    transmitter=prop("SignalMast",0,-40,0,0,mast_blocks)
    places=[hidden(f"Place{i+1}",(1,1,1),(x,top_at(x,z),z),turn=face_to(x,z,mid_x(z),z)+180) for i,(x,z) in enumerate(PLACES)]
    harbour=[pier(30,0.9,-176)]
    def spawns(points): return [(mid_x(z)+x,top_at(mid_x(z)+x,z)+1,z) for x,z in points]
    zones=[zone("Zone1",(mid_x(-104),7,-104),(120,14,14),spawns([(-30,-66),(34,-76),(0,-62)])),
           zone("Zone2",(mid_x(-40),7,-40),(130,14,14),spawns([(-34,2),(36,-4),(0,14)])),
           zone("Zone3",(mid_x(26),7,26),(130,14,14),spawns([(-34,66),(36,60),(0,80)])),
           zone("Zone4",(mid_x(88),7,88),(130,14,14),spawns([(-34,126),(30,122),(0,134)]))]
    search=[folder("Find",[transmitter,folder("Places",places),spawn_model(spawns([(-20,-110),(24,-96)]))]),
            folder("Battery",[folder("Items",batteries),hidden("Goal",(12,10,12),(0,-40,0)),spawn_model(spawns([(-30,-20),(30,40),(-20,80)]))]),
            folder("Drawing",[folder("Containers",boxes),spawn_model(spawns([(-30,-30),(30,50),(-10,110)]))])]
    write("Stage11",[model("Valley",land),model("Walls",walls),folder("PoisonClouds",clouds),model("Puffs",puffs),model("Harbor",harbour),boat(9,-1.6,-182),
        folder("Props",props),model("Decor",deco),model("Lanterns",lanterns),model("Zones",zones),folder("Search",search),hidden("StartSpawn",(6,1,6),(0,2.5,-164),turn=180)])

# ---------------------------------------------------------------------------------------------
# Stage 12: Stormklif. A round rock in a wild sea; the path winds up round it like a screw to the
# weather station on the top. t = the angle travelled along the path (radians, from the south).
#   step Switches   hold the switches of two generators along the first turn (opens the fence)
#   step Scratches  five marks on the standing stones along the second turn; then the key appears
#   step Station    search the weather station (its door opens with the key)

def stage12():
    rng=random.Random(1212)
    T=11.0; R0,R1=94,36; W=9; H0,H1=2,56; TWO=2*math.pi          # path: turns, radii, half width, heights
    TOPR=30; TOP=H1+1
    def rad(t): return R0+(R1-R0)*t/T
    def hgt(t): return H0+(H1-H0)*max(0,min(1,(t-0.25)/(T-0.5)))
    def pos(t,off=0):                                           # off > 0: towards the sea
        r=rad(t)+off; return (r*math.sin(t),-r*math.cos(t))
    def turn_of(x,z): return math.atan2(x,-z)%TWO
    def height(x,z):
        r=math.hypot(x,z); a=turn_of(x,z)
        if r<TOPR: return TOP
        # the beach in the south
        if abs(x)<34 and z<-84 and z>-128: beach=2-max(0,-104-z)*0.22
        else: beach=None
        best=None; inner=None
        k=0
        while a+k*TWO<=T+0.2:
            t=a+k*TWO; q=r-rad(t)
            if abs(q)<=W: best=t
            if q<=-W: pass
            elif q>W and inner is None: pass
            k+=1
        if best is not None: return hgt(min(best,T))
        if beach is not None and r>rad(a)+W: return beach
        # rock: between two windings as high as the inner (higher) one, with a ragged crest
        ts=[a+k*TWO for k in range(3) if a+k*TWO<=T+0.2]
        higher=[t for t in ts if rad(t)+W<r]                    # windings further in than this point
        if len(higher)==len(ts):                                # outside the lowest winding: down to the sea
            d=r-(rad(ts[0])+W); base=hgt(ts[0])-1-d*0.35+noise(x//4*4,z//4*4,2)
            return base if d<11 and ts[0]>2.5 else None         # sheer: a slope there is a way up round the path
        if higher: return max(hgt(t) for t in higher)-1.5
        return TOP-1                                            # inside the last winding
    def look(top,x,z):
        r=math.hypot(x,z); a=turn_of(x,z)
        if r<TOPR: return ("Summit",c(120,122,130) if noise(x//4*4,z//4*4)>0 else c(104,108,118),COBBLE)
        if top<1.6 and z<-84 and abs(x)<36: return ("Sand",c(150,146,134),SAND)
        for k in range(3):
            if a+k*TWO<=T+0.2 and abs(r-rad(a+k*TWO))<=W-1: return ("Path",c(116,116,122),SLATE)
        return ("Cliff",c(70,74,86) if noise(x//4*4,z//4*4,1.3)>0 else c(82,86,98),ROCK)
    rock_=ground((-128,128,-128,128),height,look,cell=4)+sea()
    rock_+=crags((-128,128,-128,128),height,look,cell=4,every=20,deepest=1,seed=121)
    def top_at(x,z):
        v=height(x//4*4+2,z//4*4+2); return round((v or 0)*2)/2
    def path_y(t): return round(hgt(t)*2)/2
    # the summit joins the end of the path: a ramp of slabs from the last bit of path inwards
    ex,ez=pos(T-0.12); ramp=[]
    walls=[]; rails=[]
    step=0.16; t=0.16
    ts=[]
    while t<T-0.05: ts.append(t); t+=step*70/rad(t)
    for t in ts:                                                # invisible walls on the sea side, a rope rail you see
        x,z=pos(t,W-0.5); y=path_y(t); l=rad(t)*step*70/rad(t)+3; deg=90-math.degrees(t)
        walls.append(wall("Wall",(l,16,1),(x,y+7,z),turn=-math.degrees(t)))
        rails.append(model("Rail",[dress("RopePost",x,y-0.1,z),dress("RopeSag",x,y+2,z,-math.degrees(t),((l-2)/4,1,1)),part("Post",(0.5,3,0.5),(x,y+1.4,z),WOOD_DARK,WOOD,props={"CastShadow":False}),part("Rope",(l-2,0.25,0.25),(x,y+2.5,z),c(150,132,96),FABRIC,GHOST,turn=-math.degrees(t))]))
    for k in range(24):                                         # round the summit, except where the path arrives
        a=k*TWO/24; d=abs((a-(T%TWO)+math.pi)%TWO-math.pi)
        if d>0.42: walls.append(wall("Wall",(9,16,1),((TOPR-0.6)*math.sin(a),TOP+7,-(TOPR-0.6)*math.cos(a)),turn=-math.degrees(a)))
    walls+=[wall("Wall",(2,30,50),(s*36,10,-116)) for s in (-1,1)]+[wall("Wall",(74,30,2),(0,10,-130))]
    # the end of the path is closed off
    x,z=pos(T+0.1); walls.append(wall("Wall",(1,16,W*2),(x,TOP+7,z),turn=-math.degrees(T+0.1)))

    props=[]; deco=[]; switches=[]
    def path_prop(name,t,off,blocks,inward=True,lift=0):
        x,z=pos(t,off); face=face_to(x,z,*pos(t,off+(5 if off<0 else -5))); y=top_at(x,z)+lift
        props.append(prop(name,x,y,z,face,blocks)); return Frame(x,y,z,face)
    def gen_blocks(f):
        return [f.part("Generator",(4.4,3.4,2.6),(0,1.7,0),c(96,110,84),METAL),f.part("Pipe",(0.8,3,0.8),(-1.5,4.8,0),c(60,60,66),METAL),f.part("Panel",(1.8,1.8,0.3),(0.9,2.2,1.4),c(50,54,60),METAL)]
    for i,t in enumerate((1.5,3.5)):
        f=path_prop("StormGenerator",t,-W+3,gen_blocks); switches.append(f.part(f"Switch{i+1}",(0.9,1.2,0.4),(0.9,2.2,1.7),c(200,60,50),NEON,children=[looks("Switch")]))
    def rod_blocks(f):
        m=c(150,152,160); return [f.part("Foot",(2.4,1,2.4),(0,0.5,0),STONE,CONCRETE),f.part("Rod",(0.5,17,0.5),(0,9,0),m,METAL),f.part("Tip",(1,1,1),(0,17.8,0),c(170,200,255),NEON,GHOST)]
    for t in (0.75,2.6,4.6,6.5,8.2,9.9): path_prop("LightningRod",t,W-2.4,rod_blocks)
    FENCE=4.35
    fx,fz=pos(FENCE); fy=path_y(FENCE); ff=Frame(fx,fy,fz,-math.degrees(FENCE)+90)
    fence=[ff.part("Bar",(0.5,9,0.5),(k*1.7-W+1,4.5,0),c(70,74,84),METAL,children=[looks("GateBar")]) for k in range(11)]+[ff.part("Beam",(W*2,0.8,0.8),(0,y,0),c(70,74,84),METAL,children=[looks("GateBeam")]) for y in (2,8)]
    fence.append(ff.part("Block",(W*2+4,18,1),(0,8,0),RED,props=WALL_PROPS))
    def stone_blocks(f): return [f.part("Stone",(3.6,6.4,1.4),(0,3,0),c(96,98,108),SLATE,roll=3),f.part("Foot",(4.6,1,2.6),(0,0.4,0),c(82,84,94),ROCK)]
    marks=[]
    for i,(a,b) in enumerate([(4.8,5.25),(5.7,6.15),(6.75,7.2),(7.7,8.1),(8.7,9.2)]):
        for t,off in ((a,-W+2.4),(b,-W+2.4)):
            f=path_prop("StormStone",t,off,stone_blocks); marks.append(f.part(f"Mark{i+1}",(2,2,0.2),(0,3.6,0.95),c(150,255,210),NEON,children=[looks("Mark")]))
    # the summit: the weather station, its door, a dish
    S=(-4,6); sf_turn=face_to(S[0],S[1],*pos(T-0.1))
    def station_blocks(f):
        m,_=house("Station",f,18,15,c(150,156,166),c(70,78,92),h=10,lamp=False); return m["Children"]
    sf=Frame(S[0],TOP,S[1],sf_turn); props.append(prop("WeatherStation",S[0],TOP,S[1],sf_turn,station_blocks))
    door=[sf.part("Door",(5,7.4,0.6),(0,3.7,7),c(88,64,46),PLANKS,children=[looks("Door")])]
    boxes=[container(kind,n,Frame(*sf.at(lx,0.4,lz),sf_turn+t)) for kind,n,lx,lz,t in [("cupboard","Cupboard1",-6.4,-5.6,0),("drawer","Drawer1",-2,-5.6,0),("chest","Chest1",6.2,-4.8,0),("cupboard","Cupboard2",7,1,-90)]]
    deco+=[sf.part("InsideLight",(0.8,0.8,0.8),(0,9,0),WARM,NEON,GHOST,glow(22,0.9,WARM))]+table(Frame(*sf.at(2,0.4,-5.4),sf_turn),5,2.4,2.8)
    kx,kz=pos(9.75,-W+2.6); kf=Frame(kx,top_at(kx,kz),kz,face_to(kx,kz,*pos(9.75,0)))
    deco.append(model("KeyPost",[kf.part("KeyPost",(1.2,3,1.2),(0,1.5,0),WOOD_DARK,WOOD),dress("RopePost",kf.x,kf.y,kf.z,kf.turn,(2,1,2))])); reveal=kf.part("Reveal",(1.2,0.4,0.6),(0,3.3,0),c(240,200,90),NEON,children=[looks("Key")])
    def vane_blocks(f):
        m=c(150,152,160); return [f.part("Base",(5,1.4,5),(0,0.7,0),STONE,CONCRETE),f.part("Mast",(0.8,14,0.8),(0,8,0),m,METAL),f.part("Arm",(9,0.4,0.4),(0,14.6,0),m,METAL,props=GHOST),f.part("Vane",(0.3,2.4,4),(0,16.4,0),c(180,70,60),METAL,props=GHOST)]
    props.append(prop("WeatherVane",18,TOP,8,40,vane_blocks))
    harbour=[pier(26,0.9,-126)]
    lanterns=[lantern("Beach",-9,top_at(-9,-106),-106,WARM)]
    t=0.4; i=0
    while t<T:
        x,z=pos(t,W-2.6); lanterns.append(lantern(f"Lantern{i+1}",x,top_at(x,z),z,WARM if i%2 else c(190,210,255))); t+=34/rad(t); i+=1
    lanterns.append(lantern("Summit",14,TOP,-12,c(190,210,255)))
    def on_path(ts_): return [(pos(t)[0],path_y(t)+1.5,pos(t)[1]) for t in ts_]
    def ring_zone(name,t,spawn): x,z=pos(t); return zone(name,(x,path_y(t)+6,z),(12,14,W*2+4),on_path(spawn),turn=-math.degrees(t))
    zones=[ring_zone("Zone1",0.9,(1.7,1.9,2.1)),ring_zone("Zone2",2.7,(3.5,3.7,3.9)),ring_zone("Zone3",5.4,(6.4,6.7,7.0)),ring_zone("Zone4",8.0,(9.2,9.5,9.9))]
    # Map.Nav: along the path to the summit
    nodes={}; names=[]; t=0.0; i=0
    while t<T:
        x,z=pos(t); nodes[f"P{i}"]=(x,z,path_y(t)); names.append(f"P{i}"); t+=15/rad(t); i+=1
    x,z=pos(T-0.1); nodes["End"]=(x,z,TOP); nodes["Top"]=(16*math.sin(T-0.1),-16*math.cos(T-0.1),TOP); nodes["Beach"]=(0,-108,1.5)
    nodes["TopB"]=(16,-6,TOP); nodes["TopC"]=(8,20,TOP)
    links="Beach-"+"-".join(names)+"-End-Top-TopB-TopC"
    search=[folder("Switches",[folder("Switches",switches),spawn_model(on_path((1.9,2.2)))]),
            folder("Scratches",[folder("Marks",marks),reveal,spawn_model(on_path((5.6,6.0)))]),folder("Station",[folder("Containers",boxes)])]
    write("Stage12",[model("Rock",rock_),model("Rails",rails),model("Walls",walls),model("Harbor",harbour),boat(9,-1.6,-128),folder("Props",props),model("Decor",deco),
        model("Lanterns",lanterns),model("Zones",zones),nav(nodes,links,lambda x,z:TOP),folder("Gates",[folder("Switches",fence),folder("Scratches",door)]),
        folder("Search",search),hidden("StartSpawn",(6,1,6),(0,2.5,-112),turn=180)])

# ---------------------------------------------------------------------------------------------
# Stage 13: Lavakust. A strip of black land between the sea (west) and a volcano wall (east). Three
# lava streams cross it; stepping stones lead over them. In the north the observatory; behind its
# fence a crater.
#   step Posts     clear the rubble off three measuring posts (any order)
#   step Readings  carry the three readings to the observatory (opens the fence to the crater)
#   step Turtle    Zone4: the volcano turtle

def stage13():
    rng=random.Random(1313)
    G=3.0; LAVA=1.6; BED=-0.5
    STREAMS=[(-84,9,0.10,0.5),(-18,11,-0.12,2.0),(48,9,0.08,3.7)]         # middle z at x=0, half width, slope, phase
    OBS=(6,104); CRATER=(0,164,34)
    POSTS=[(-46,-50,90),(40,14,-90),(-40,78,60)]
    def stream(x,z): return min(abs(z-(s+k*x+3.5*math.sin(x/11+p)))-w for s,w,k,p in STREAMS)
    def shore(z): return -66+6*math.sin(z/17)+4*math.sin(z/7+1)
    def east(z): return 58+6*math.sin(z/19+2)+3*math.sin(z/8)
    def height(x,z):
        if z<-172 or z>206 or x>104: return None
        dc=disc(x,z,*CRATER,1.4)
        if z>126:
            if abs(x)<8 and z<140: return G+1
            if dc<0: return G+(0 if dc<-4 else 0.5)
            return G+3*round((6+dc*1.5+noise(x//12*12,z//12*12,1.5)*2)/3) if dc<24 else None
        south=max(0,-148-z)*0.45                                # the beach slopes into the sea in the south
        d=shore(z)-x
        if d>0: return 1.2-d*0.35-south if d<26 and 1.2-d*0.35-south>-9.5 else None   # deeper lies under the sea floor
        e=x-east(z)
        if e>0 and stream(x,z)>0: return G+3*round((min(42,5+e*1.4)+noise(x//12*12,z//12*12,1.5)*2)/3)
        s=stream(x,z)
        if s<0: return BED if s<-1.5 else 1.5
        if e>0: return G+3*round(min(42,5+e*1.4)/3)
        if math.hypot(x-OBS[0],z-OBS[1])<17: return G+1
        return G-max(0,1-(-d)/8)*1.4-south
    def look(top,x,z):
        if top>8: return ("Volcano",c(58,48,48) if noise(x//8*8,z//8*8)>0 else c(72,58,54),ROCK)
        if top<=BED+0.1 and x>shore(z): return ("LavaBed",c(120,40,20),ROCK)
        if x<shore(z)+8 and z<126: return ("BlackSand",c(62,58,60),SAND)
        if top==1.5: return ("Crust",c(74,46,40),ROCK)
        return ("Ash",c(84,78,78) if noise(x//12*12,z//8*8,1.4)>0 else c(72,66,68),GROUND)
    land=ground((-104,104,-172,208),height,look,cell=4)+sea()
    land+=crags((-104,104,-172,208),height,look,cell=4,every=48,seed=131,skip=lambda x,z: x<shore(z)+4 or x>east(z)+26 or (abs(x)<9 and 118<z<146))
    def top_at(x,z): return round((height(x//4*4+2,z//4*4+2) or 0)*2)/2
    # the lava: strips of 6 studs along each stream, from the wall to the sea
    lava=[]; stones=[]; lava_top=[]; lr=random.Random(13)
    for si,(s,w,k,p) in enumerate(STREAMS):
        x=-74
        while x<74:
            zc=s+k*(x+3)+3.5*math.sin((x+3)/11+p)
            lava.append(part("Lava",(6.2,1.6,w*2-1),(x+3,LAVA-0.8,zc),c(255,96,24) if (x//6)%2 else c(255,120,36),NEON,GHOST,children=glow(24,0.8,c(255,120,50)) if (x+74)%30==0 else None))
            # crusts and hot blocks on the stream
            for q in range(2):
                hot=lr.random()<0.4; bw,bd=lr.choice((1,1.5,2,3)),lr.choice((1,1.5,2)); col=lr.choice((c(255,190,70),c(255,160,50))) if hot else lr.choice((c(74,40,34),c(96,48,34)))
                lava_top.append(part("LavaBlock",(bw,0.5,bd),(x+lr.uniform(0.5,5.5),LAVA+lr.choice((0,0.1,0.2)),zc+lr.uniform(-w+2,w-2)),col,NEON if hot else ROCK,GHOST))
            x+=6
        fall=s+k*66+3.5*math.sin(66/11+p); lava.append(part("LavaFall",(3,30,w*2-3),(72,14,fall),c(255,106,30),NEON,GHOST,tilt=0))
        for q in range(16):
            lava_top.append(part("LavaBlock",(lr.choice((0.5,1,1.5)),lr.choice((2,3,5)),lr.choice((1,1.5,2.5))),(70.3,lr.uniform(1,27),fall+lr.uniform(-w+2.5,w-2.5)),lr.choice((c(255,170,60),c(214,70,24),c(120,44,30))),NEON if q%3 else ROCK,GHOST))
        for row,(sx) in enumerate((-34,2,34)):                # three crossings each, stones zigzag
            z0=s+k*sx+3.5*math.sin(sx/11+p); n=3
            for i in range(n):
                f=(i+0.5)/n*2-1; stones.append(part("SteppingStone",(5.2,3.4,4.6),(sx+(1.4 if i%2 else -1.4),G-0.2-1.7,z0+f*(w-0.4)),c(98,90,90),ROCK,turn=rng.uniform(-14,14)))
                sf_=Frame(sx+(1.4 if i%2 else -1.4),G-0.2,z0+f*(w-0.4),lr.choice((0,45,90)))      # ragged edges, looks only
                for a,b_,h_ in ((2.7,0.6,0.5),(-2.6,-0.8,0.9),(0.7,2.5,0.7),(-0.8,-2.5,0.4)): lava_top.append(sf_.part("StoneEdge",(1.6,2,1.8),(a,-1-h_,b_),c(80,72,72) if a>0 else c(110,100,98),ROCK,GHOST))
    walls=[wall("Wall",(2,50,320),(66,22,-26)),wall("Wall",(2,40,314),(-84,18,-28)),wall("Wall",(152,40,2),(-8,18,-185))]
    for s in (-1,1): walls.append(wall("Wall",(62,40,1.6),(s*39,20,127)))
    for k in range(20):
        a=k*math.pi*2/20
        if abs((a-math.pi+math.pi)%(2*math.pi)-math.pi)>0.35: walls.append(wall("Wall",(11.5,40,1),(CRATER[0]+34*math.sin(a),20,CRATER[1]+34*math.cos(a)),turn=math.degrees(a)))

    props=[]; deco=[]; debris=[]; items=[]
    def post_blocks(f):
        m=c(150,152,160); return [f.part("Table",(5,3,2.6),(0,1.5,0),c(110,112,120),METAL),f.part("Drum",(1.6,1.6,1.6),(-1.2,3.8,0),c(220,214,196),METAL),f.part("Mast",(0.5,11,0.5),(2.2,5.5,-1.8),m,METAL),f.part("Lamp",(0.9,0.9,0.9),(2.2,11.4,-1.8),RED,NEON,props=GHOST,children=glow(22,1.2,RED))]
    for i,(x,z,face) in enumerate(POSTS):
        y=top_at(x,z); f=Frame(x,y,z,face); props.append(prop("MeasurePost",x,y,z,face,post_blocks))
        for k,(lx,h,lz,sz) in enumerate([(-1.7,1.4,2.7,(3.2,3,2.4)),(1.8,1.3,2.8,(3.2,2.8,2.4)),(0,4.0,2.2,(3.6,2.2,2.6))]): debris.append(f.part(f"Rock{i*3+k+1}",sz,(lx,h,lz),c(92,78,74) if k%2 else c(80,68,66),ROCK,roll=rng.uniform(-6,6),children=[looks("Stone")]))
        items.append(f.part(f"Meting {i+1}",(0.9,0.9,2.4),(0.9,3.5,0.3),c(230,216,180),FABRIC,turn=90,children=[looks("Scroll")]))
    def obs_blocks(f):
        out=[f.part("Floor",(20,0.4,16),(0,0.2,0),c(120,116,118),CONCRETE),f.part("Back",(20,11,1),(0,5.5,-7.5),c(130,122,124),BRICK)]
        for s in (-1,1): out+=[f.part("Side",(1,11,16),(s*9.5,5.5,0),c(130,122,124),BRICK),f.part("Front",(6,11,1),(s*7,5.5,7.5),c(130,122,124),BRICK)]
        return out+[f.part("Lintel",(8,2.6,1),(0,9.7,7.5),c(130,122,124),BRICK),f.part("Roof",(21,1,17),(0,11.5,0),c(84,78,82),SLATE),f.part("Dome",(13,5,13),(0,14.5,0),c(150,96,70),METAL),f.part("DomeTop",(8,2.6,8),(0,18.3,0),c(164,108,80),METAL),
            f.part("Scope",(2,2,11),(0,17,5),c(110,112,120),METAL,props=GHOST,tilt=-30)]
    ox,oz=OBS; oy=top_at(ox,oz); of=Frame(ox,oy,oz,180); props.append(prop("Observatory",ox,oy,oz,180,obs_blocks))
    deco+=table(Frame(*of.at(0,0.4,-3.6),of.turn),7,3.4,2.8)+[of.part("InsideLight",(0.8,0.8,0.8),(0,10.4,0),WARM,NEON,GHOST,glow(26,1,WARM))]
    fence=[part("Bar",(0.6,10,0.6),(x-7.5,G+6,127.5),c(70,66,70),METAL,children=[looks("GateBar")]) for x in range(0,16,2)]+[part("Beam",(17,0.8,0.8),(0,y,127.5),c(70,66,70),METAL,children=[looks("GateBeam")]) for y in (G+3,G+10)]+[part("Block",(17,24,1.4),(0,G+11,127.5),RED,props=WALL_PROPS)]
    deco+=[part("GatePost",(2.4,13,2.4),(s*9.4,G+6.5,127.5),c(92,82,80),COBBLE) for s in (-1,1)]
    def basalt(f):
        return [f.part("Column",(2.4,h,2.4),(x,h/2,z),c(66,60,64) if i%2 else c(78,70,72),SLATE) for i,(x,h,z) in enumerate([(0,9,0),(2.3,6.4,0.6),(-2.1,7.4,-0.8),(0.5,4,2.4),(-1.6,3,1.9)])]
    def vent(f): return [f.part("Cone",(6,2.6,6),(0,1.3,0),c(70,52,48),ROCK),f.part("Rim",(4,1.4,4),(0,3.1,0),c(82,58,50),ROCK),f.part("Hot",(2.4,0.5,2.4),(0,3.9,0),c(255,120,40),NEON,props=GHOST,children=glow(18,1,c(255,130,60)))]
    def tree(f): return [f.part("Trunk",(1.4,10,1.4),(0,5,0),c(44,38,38),WOOD),f.part("Branch",(0.7,5,0.7),(1.8,8.4,0),c(44,38,38),WOOD,props=GHOST,roll=-45),f.part("Branch",(0.6,4,0.6),(-1.5,7.2,0.4),c(44,38,38),WOOD,props=GHOST,roll=50)]
    taken=[(x,z) for x,z,_ in POSTS]+[OBS]; 
    for name,count,gap,blocks in (("BasaltColumns",20,11,basalt),("LavaVent",11,14,vent),("BurntTree",18,10,tree)):
        n=0; tries=0
        while n<count and tries<4000:
            tries+=1; z=rng.uniform(-146,122); x=rng.uniform(shore(z)+7,east(z)-5)
            if stream(x,z)<5 or hint(taken,x,z,gap) or math.hypot(x-ox,z-oz)<22 or hint([(a,b) for a,b,_ in POSTS],x,z,12) or abs(x)<9 or (z<-128 and abs(x)<16): continue
            taken.append((x,z)); n+=1; props.append(prop(name,x,top_at(x,z),z,rng.uniform(0,360),blocks))
    for k in range(9):
        a=k*math.pi*2/9+0.35; x,z=CRATER[0]+27*math.sin(a),CRATER[1]+27*math.cos(a)
        if z>140: props.append(prop(("BasaltColumns","LavaVent")[k%2],x,top_at(x,z),z,rng.uniform(0,360),(basalt,vent)[k%2]))
    harbour=[pier(38,2.5,-165)]
    lanterns=[lantern(f"Lantern{i+1}",x,top_at(x,z),z,WARM if i%2 else c(255,140,60)) for i,(x,z) in enumerate([(-7,-138),(8,-116),(-28,-100),(8,-98),(-40,-66),(6,-62),(-9,-42),(34,-38),(28,4),(8,2),(-28,26),(8,30),(26,66),(-9,68),(-30,88),(-10,90),(20,90),(-14,124),(14,124)])]
    def spawns(points): return [(x,top_at(x,z)+1,z) for x,z in points]
    zones=[zone("Zone1",(0,8,-112),(140,16,12),spawns([(-30,-62),(20,-58),(40,-66)])),zone("Zone2",(0,8,-56),(140,16,12),spawns([(-30,8),(20,6),(0,14)])),
           zone("Zone3",(0,8,8),(140,16,12),spawns([(-30,70),(30,74),(0,76)])),zone("Zone4",(0,G+7,140),(24,16,10),spawns([(0,178),(-14,170),(14,170),(0,186)]))]
    search=[folder("Posts",[folder("Debris",debris),spawn_model(spawns([(-20,-56),(20,-50)]))]),
            folder("Readings",[folder("Items",items),hidden("Goal",(16,9,12),(ox,oy+4.5,oz+0.5)),spawn_model(spawns([(-30,30),(30,34),(-20,70)]))]),folder("Turtle",[])]
    write("Stage13",[model("Coast",land),folder("Lava",lava),model("Stones",stones),model("LavaTop",lava_top),model("Walls",walls),model("Harbor",harbour),boat(8,-0.5,-176),folder("Props",props),model("Decor",deco),
        model("Lanterns",lanterns),model("Zones",zones),folder("Gates",[folder("Readings",fence)]),folder("Search",search),hidden("StartSpawn",(6,1,6),(0,4.5,-140),turn=180)])

# ---------------------------------------------------------------------------------------------
# Stage 14: Mistarchipel. Islets in the mist, joined by plank bridges over shallow water (you can wade,
# slowly). A lantern house on three of them; the lantern stands on a post beside the door inside.
#   step Lanterns  pick the lock of each lantern house and light its lantern, in any order
#   step Signs     five marks on the standing stones; then the spyglass on the outlook appears

def stage14():
    rng=random.Random(1414)
    BED=-1.5; WATER=0.4; TOP=2.0
    ISLES={"S":(0,-128,24),"Hub":(0,-56,25),"W":(-74,-22,23),"E":(74,-30,23),"N1":(4,34,24),"NW":(-62,58,19),"NE":(66,50,19),"View":(6,118,26)}
    BRIDGES=[("S","Hub"),("Hub","W"),("Hub","E"),("Hub","N1"),("W","NW"),("E","NE"),("N1","NW"),("N1","NE"),("N1","View")]
    HOUSES=[("W",-80,-14),("E",82,-22),("N1",-4,46)]
    def edge(x,z): return min(disc(x,z,cx,cz,r,1.6) for cx,cz,r in ISLES.values())
    def height(x,z):
        if math.hypot(x*1.05,(z+2)*0.92)>158: return None
        d=edge(x,z)
        if d>=6: return BED
        if d>=-2: return max(BED,TOP-0.5-(d+2)*0.45)
        return TOP+(0.5 if d<-9 and noise(x//4*4,z//4*4)>0.7 else 0)
    def look(top,x,z):
        if top<=BED: return ("SeaBed",c(60,72,78),SAND)
        if top<TOP: return ("Shore",c(126,124,114),SAND)
        return ("Grass",c(86,98,84) if noise(x//8*8,z//8*8,1.3)>0 else c(98,106,96),GRASS)
    land=ground((-168,168,-176,172),height,look,cell=4)+sea()
    def top_at(x,z): return round((height(x//4*4+2,z//4*4+2) or 0)*2)/2
    water=[part("Shallows",(336,1.9,348),(0,WATER-0.95,-2),c(90,130,140),GLASS,dict(GHOST,Transparency=0.35))]
    walls=[]
    for k in range(28):
        a=k*2*math.pi/28; walls.append(wall("Wall",(38,30,1),(145*math.sin(a),12,-2+165*math.cos(a)),turn=math.degrees(math.atan2(165*math.sin(a),145*math.cos(a)))))
    bridges=[]; lanterns=[]; n=0
    for a,b in BRIDGES:
        ax,az,ar=ISLES[a]; bx,bz,br=ISLES[b]; d=math.hypot(bx-ax,bz-az); ux,uz=(bx-ax)/d,(bz-az)/d; turn=math.degrees(math.atan2(ux,uz))
        s=ar-5; e=d-br+5; k=s; span=[]; tied=[]
        while k<e:
            span.append(dress("HangPlank",ax+ux*(k+1),TOP-0.1+0.06*math.sin(k*2.1),az+uz*(k+1),turn+1.6*math.sin(k*1.7)))
            span.append(part("Plank",(6,0.5,1.8),(ax+ux*(k+1),TOP+0.15+0.06*math.sin(k*2.1),az+uz*(k+1)),WOOD_C if int(k)%3 else c(120,98,72),PLANKS,turn=turn+1.6*math.sin(k*1.7))); k+=2
        k=s+3
        while k<e:
            for side in (-1,1): span.append(dress("BridgePile",ax+ux*k-uz*side*3,TOP-3.2,az+uz*k+ux*side*3,turn)); span.append(part("Pile",(0.7,4.4,0.7),(ax+ux*k-uz*side*3,TOP-1.1,az+uz*k+ux*side*3),WOOD_DARK,WOOD)); span.append(part("PostHead",(0.9,0.6+0.5*(int(k)%2),0.9),(ax+ux*k-uz*side*3,TOP+1.2,az+uz*k+ux*side*3),shade(WOOD_DARK,1.2),WOOD,GHOST,turn=turn))
            tied.append(k); k+=8
        for q in tied[:-1]:                                     # ropes from post to post
            for side in (-1,1): span.append(dress("RopeSpan",ax+ux*(q+4)-uz*side*3,TOP+0.4,az+uz*(q+4)+ux*side*3,turn+90,(2,1,1)))
        bridges.append(model("Bridge",span))
        m=(s+e)/2; m+=2.5*any(abs(m-q)<1.5 for q in tied); n+=1;   # not in a pile of the bridge
        lanterns.append(lantern(f"Bridge{n}",ax+ux*m+uz*3.3,TOP-0.6,az+uz*m-ux*3.3,WARM))
    for i,(x,z) in enumerate([(-8,-140),(9,-112),(-12,-60),(13,-46),(-64,-34),(64,-42),(13,21),(-56,66),(60,60),(-12,109),(18,126)]): lanterns.append(lantern(f"Lantern{i+1}",x,top_at(x,z),z,WARM if i%2 else TURQ))
    props=[]; houses=[]; marks=[]; taken=[]
    def house_blocks(f):
        w=c(196,192,184); r=c(150,70,62); out=[f.part("Floor",(12,0.4,12),(0,0.2,0),STONE,COBBLE),f.part("Back",(12,11,1),(0,5.5,-5.5),w,BRICK)]
        for s in (-1,1): out+=[f.part("Side",(1,11,12),(s*5.5,5.5,0),w,BRICK),f.part("Front",(3.5,11,1),(s*4.25,5.5,5.5),w,BRICK)]
        out+=[f.part("Lintel",(5,3.4,1),(0,9.3,5.5),w,BRICK),f.part("Band",(12.6,1.2,12.6),(0,11.4,0),r,BRICK)]
        for sx in (-1,1):
            for sz in (-1,1): out.append(f.part("Post",(1,6,1),(sx*4,15,sz*4),WOOD_DARK,WOOD))
        return out+[f.part("Roof",(11,1.2,11),(0,18.6,0),r,SLATE),f.part("RoofTop",(6,1.6,6),(0,20,0),r,SLATE)]
    for name,x,z in HOUSES:
        cx,cz,_=ISLES[name]; hx,hz=ISLES["Hub"][:2]; face=face_to(x,z,cx+(hx-cx)*0.4,cz+(hz-cz)*0.4); y=TOP; f=Frame(x,y,z,face); taken.append((x,z))
        props.append(prop("LanternHouse",x,y,z,face,house_blocks))
        houses.append(model(f"House{name}",[f.part("Door",(5,7.4,0.5),(0,3.9,5.5),c(74,98,110),PLANKS,children=[looks("Door")]),f.part("Lock",(1,1.2,0.7),(1.5,3.7,6),RUST,METAL,children=[looks("Padlock")]),f.part("Hinge",(0.2,7.4,0.2),(-2.5,3.9,5.5),c(255,80,80),props=HIDDEN),
            f.part("Lamp",(1.4,2.6,1.4),(0,1.7,-1.5),c(120,92,60),METAL,children=[looks("Brazier")]),f.part("Glow",(3.4,3.8,3.4),(0,14.6,0),c(70,72,76),GLASS,children=[looks("Lamp")])]))
    def stone_blocks(f): return [f.part("Stone",(3.4,7,1.6),(0,3.2,0),c(108,114,112),SLATE,roll=-3),f.part("Foot",(4.4,1,3),(0,0.4,0),c(92,98,94),ROCK)]
    for i,spots in enumerate([[(-14,-66),(12,-70)],[(-62,-8),(-88,-34)],[(64,-14),(88,-40)],[(-70,52),(-52,46)],[(72,42),(56,38)]]):
        for x,z in spots:
            cx,cz,_=min(ISLES.values(),key=lambda q:math.hypot(q[0]-x,q[1]-z)); face=face_to(x,z,cx,cz); y=top_at(x,z); f=Frame(x,y,z,face); taken.append((x,z))
            props.append(prop("MistStone",x,y,z,face,stone_blocks)); marks.append(f.part(f"Mark{i+1}",(2,2,0.2),(0,3.8,1.0),c(150,255,210),NEON,children=[looks("Mark")]))
    vx,vz=6,132; vy=top_at(vx,vz); vf=Frame(vx,vy,vz,180)
    def outlook(f): return [f.part("Deck",(12,1,9),(0,0.5,0),WOOD_C,PLANKS),f.part("Step",(6,0.5,2),(0,0.25,5.4),WOOD_C,PLANKS)]+[f.part("Rail",(12,0.4,0.4),(0,4,-4.3),WOOD_DARK,WOOD)]+[f.part("Post",(0.6,3.4,0.6),(lx,2.6,-4.3),WOOD_DARK,WOOD) for lx in (-5.7,0,5.7)]
    props.append(prop("Outlook",vx,vy,vz,180,outlook)); taken.append((vx,vz))
    reveal=vf.part("Reveal",(0.9,0.9,3),(0,4.6,-2),c(220,176,80),METAL,children=[looks("Spyglass")])
    deco=[model("Tripod",[vf.part("Tripod",(0.6,3.4,0.6),(0,2.6,-2),WOOD_DARK,WOOD),dress("Tripod",*vf.at(0,0.9,-2),vf.turn)]),part("FarLight",(3,3,3),(20,16,330),c(255,250,220),NEON,GHOST,glow(40,3,WARM))]
    def willow(f): return [f.part("Trunk",(1.8,9,1.8),(0,4.5,0),c(74,68,62),WOOD),f.part("Crown",(9,3,9),(0,10,0),c(118,132,122),GRASS,props=GHOST),f.part("Hang",(8,4,0.6),(0,7,4),c(104,120,110),GRASS,props=GHOST)]
    def reeds(f): return [f.part("Reed",(0.4,h,0.4),(x,h/2,z),c(140,140,104),GRASS,props=GHOST) for x,h,z in ((0,4,0),(0.9,3,0.5),(-0.8,3.4,0.6),(0.3,2.6,-0.9),(-0.5,3.8,-0.6))]
    def rowboat(f): return [f.part("Hull",(4,1.4,9),(0,0.7,0),c(92,78,66),PLANKS,roll=12),f.part("Seat",(3.6,0.4,1.2),(0,1.5,0),WOOD_C,WOOD,props=GHOST)]
    def line(x,z): return min(seg_dist(x,z,ISLES[a][:2],ISLES[b][:2]) for a,b in BRIDGES)
    for name,count,gap,lo,hi,blocks in (("MistWillow",16,13,-19,-6,willow),("MistReeds",34,5,-3,2.5,reeds),("OldRowboat",5,30,-4,1,rowboat)):
        k=0; tries=0
        while k<count and tries<6000:
            tries+=1; x=rng.uniform(-110,110); z=rng.uniform(-150,144); d=edge(x,z)
            if not lo<d<hi or line(x,z)<7 or hint(taken,x,z,gap) or hint([(a,b) for _,a,b in HOUSES],x,z,13) or hint([(vx,vz)],x,z,11): continue
            taken.append((x,z)); k+=1; props.append(prop(name,x,top_at(x,z),z,rng.uniform(0,360),blocks))
    harbour=[pier(26,1.6,-154)]
    def pts(l): return [(x,top_at(x,z)+1.5,z) for x,z in l]
    zones=[zone("Zone1",(0,7,-74),(70,14,10),pts([(-12,-44),(14,-52),(0,-40)])),zone("Zone2",(0,7,8),(80,14,10),pts([(-8,30),(14,40),(4,20)])),
           zone("Zone3",(4,7,64),(150,14,10),pts([(-10,106),(22,112),(4,100)])),zone("Zone4",(6,7,102),(60,14,10),pts([(-14,122),(26,122),(6,112)]))]
    search=[folder("Lanterns",[folder("Houses",houses),spawn_model(pts([(-60,-20),(60,-28),(14,30)]))]),folder("Signs",[folder("Marks",marks),reveal,spawn_model(pts([(0,-50),(-60,60),(66,54)]))])]
    write("Stage14",[model("Isles",land),folder("Water",water),model("Bridges",bridges),model("Walls",walls),model("Harbor",harbour),boat(9,0.6,-162),folder("Props",props),model("Decor",deco),
        model("Lanterns",lanterns),model("Zones",zones),folder("Search",search),hidden("StartSpawn",(6,1,6),(0,3.5,-140),turn=180)])

# ---------------------------------------------------------------------------------------------
# Stage 15: De Laatste Haven. From the south pier through the harbour yard to the big quay, where De
# Leviathan waits. Behind the fort wall (Map.Gates.Boss) a courtyard with five closed cells.
#   step Boss    Zone4: De Leviathan and his crew
#   step Rescue  follow the footprints, open the cells (locks and debris), free the five survivors
# Then everyone back to the boat; Map.Escort = where more enemies come from.

def stage15():
    rng=random.Random(1515)
    G=3.0; WALLZ=58; X0,X1=-84,84; Z1=178
    WALLC=c(104,104,112); WALLD=c(88,88,98)
    def height(x,z):
        if z<-150 or z>Z1+22 or x<X0-6 or x>X1+30: return None
        if x<X0: return 0.5 if z>-150 else None
        if z>Z1 or x>X1: return G+3*round((5+1.3*max(z-Z1,x-X1)+2*noise(x//12*12,z//12*12,1.4))/3)
        if z>WALLZ: return G
        return G
    def look(top,x,z):
        if top>G+0.1: return ("Rock",c(62,60,74) if noise(x//12*12,z//12*12)>0 else c(72,70,86),ROCK)
        if top<G: return ("QuayFoot",c(74,72,78),COBBLE)
        if z>WALLZ: return ("Yard",c(104,98,96) if (int(x//8)+int(z//8))%2 else c(94,88,88),COBBLE)
        if -46<=z: return ("Quay",c(116,112,114) if (int(x//8)+int(z//8))%2 else c(104,100,104),CONCRETE)
        if abs(x)<9: return ("Road",c(84,82,88),COBBLE)
        return ("Harbour",c(96,90,86) if noise(x//8*8,z//8*8)>0 else c(88,82,80),GROUND)
    land=ground((-92,116,-152,200),height,look,cell=4)+sea()
    land+=crags((-92,116,-152,200),height,look,cell=4,every=26,seed=151,skip=lambda x,z: x<X0)
    land+=crags((-92,X1,-152,60),height,lambda top,x,z: ("Quay",c(92,90,96),COBBLE),cell=4,least=2,every=7,deepest=0.5,seed=152,skip=lambda x,z: x>X0+8)
    walls=[wall("Wall",(2,60,340),(X0+1,28,14)),wall("Wall",(2,60,340),(X1+1,28,14)),wall("Wall",(170,60,2),(0,28,Z1)),wall("Wall",(80,40,2),(-46,18,-149)),wall("Wall",(80,40,2),(46,18,-149)),wall("Wall",(2,30,40),(-6,14,-166)),wall("Wall",(2,30,40),(14,14,-166)),wall("Wall",(22,30,2),(4,14,-184))]
    props=[]; deco=[]; cells=[]; lanterns=[]; nodes={"Pier":(0,-142,G),"Y1":(0,-108,G),"Y2":(0,-72,G),"Q1":(0,-36,G),"Q2":(0,8,G),"QW":(-46,0,G),"QE":(46,0,G),"G1":(0,46,G),"G2":(0,70,G),"C1":(0,92,G),"C2":(0,128,G),"C3":(0,156,G),"YW":(-40,-108,G),"YE":(40,-108,G),"YW2":(-40,-72,G),"YE2":(40,-72,G)}
    links=["Pier-Y1-Y2-Q1-Q2-G1-G2-C1-C2-C3","Y1-YW-YW2-Y2-YE2-YE-Y1","Q1-QW-G1-QE-Q1","Q2-QW","Q2-QE"]
    # the yard: warehouses, cranes, stacks of crates
    def ware(f):
        return [f.part("Hall",(24,13,18),(0,6.5,0),c(112,74,66),BRICK),f.part("Roof",(26,1.4,20),(0,13.7,0),c(66,64,74),SLATE),f.part("Ridge",(26,2.4,10),(0,15.4,0),c(66,64,74),SLATE),f.part("Door",(9,9,0.5),(0,4.5,9.1),WOOD_DARK,PLANKS)]+[f.part("Window",(3,2.4,0.4),(s*8.5,8.5,9.1),c(255,196,110),NEON,props=GHOST) for s in (-1,1)]
    def crane(f):
        m=c(150,108,52); return [f.part("Leg",(1.6,18,1.6),(sx*5,9,sz*4),m,METAL) for sx in (-1,1) for sz in (-1,1)]+[f.part("Top",(12,2,10),(0,19,0),m,METAL),f.part("Cab",(5,5,5),(0,22.4,0),c(90,94,104),METAL),f.part("Boom",(2,2,30),(0,25.6,13),m,METAL,props=GHOST),f.part("Cable",(0.3,12,0.3),(0,18.6,25),c(40,40,44),METAL,props=GHOST),f.part("Lamp",(1,1,1),(0,24,-14),RED,NEON,props=GHOST)]
    def stack(f): return [f.part("Crate",(4,4,4),(-2.2,2,0),WOOD_C,PLANKS),f.part("Crate",(4,4,4),(2.2,2,0.4),c(128,98,66),PLANKS),f.part("Crate",(4,4,4),(0.2,6,0.2),WOOD_C,PLANKS,turn=12)]
    for x,z,face in [(-64,-126,90),(64,-126,270),(-64,-92,90),(64,-92,270),(-62,-58,90),(62,-58,270)]: props.append(prop("Warehouse",x,G,z,face,ware))
    for x,z,face in [(-74,-22,270),(-74,26,270)]: props.append(prop("HarborCrane",x,G,z,face,crane))
    for x,z in [(-20,-124),(22,-116),(-22,-90),(20,-92),(-18,-58),(24,-60),(70,-28),(72,34),(-60,44),(58,46),(30,-134),(-32,-138)]: props.append(prop("CrateStack",x,G,z,rng.uniform(0,360),stack))
    def bollard(f): return [f.part("Bollard",(2,2.6,2),(0,1.3,0),c(52,54,60),METAL),f.part("Cap",(2.8,0.8,2.8),(0,2.9,0),c(62,64,70),METAL)]
    for z in range(-130,50,26): props.append(prop("Bollard",-80,G,z,90,bollard))
    # the fort wall, two towers, the gate
    def fort_wall(f):
        return [f.part("Wall",(24,18,5),(0,9,0),WALLC,BRICK),f.part("Walk",(24,1,7),(0,18.5,0),WALLD,COBBLE)]+[f.part("Merlon",(3.4,3,1.4),(k*6-9,20.5,-2.8),WALLC,BRICK) for k in range(4)]
    def tower(f):
        return [f.part("Tower",(12,26,12),(0,13,0),WALLD,BRICK),f.part("Head",(14.4,4,14.4),(0,28,0),WALLC,BRICK),f.part("Roof",(10,5,10),(0,32.4,0),c(70,52,96),SLATE),f.part("Window",(2,4,0.4),(0,16,6.1),c(255,205,120),NEON,props=GHOST),f.part("Banner",(4,9,0.3),(0,9,6.2),c(120,60,130),FABRIC,props=GHOST)]
    for x in (-72,-48,48,72,-24,24): props.append(prop("FortWall",x+(0 if abs(x)>24 else (-1.5 if x<0 else 1.5)),G,WALLZ,180,fort_wall))
    for x in (-13.5,13.5): props.append(prop("HavenTower",x,G,WALLZ,180,tower))
    deco+=[model("GateArch",[part("GateArch",(16,8,4.6),(0,G+18,WALLZ),WALLC,BRICK),dress("GateArch",0,G+14,WALLZ,180)]),part("GateLamp",(1.4,1.4,1.4),(0,G+13.2,WALLZ-3),WARM,NEON,GHOST,glow(30,1.6,WARM))]
    gate=[part("Bar",(0.8,14,0.8),(x,G+7,WALLZ),c(66,62,60),METAL,children=[looks("GateBar")]) for x in range(-6,7,2)]+[part("Beam",(15,1,1),(0,G+y,WALLZ),c(66,62,60),METAL,children=[looks("GateBeam")]) for y in (3,8,13)]+[part("Block",(16,14,2),(0,G+7,WALLZ),RED,props=WALL_PROPS)]
    # the cells round the courtyard
    def cell_blocks(f):
        out=[f.part("Floor",(14,0.4,12),(0,0.2,0),c(98,94,92),COBBLE),f.part("Back",(14,10,1),(0,5,-5.5),WALLD,BRICK)]
        for s in (-1,1): out+=[f.part("Side",(1,10,12),(s*6.5,5,0),WALLD,BRICK),f.part("Front",(4.5,10,1),(s*4.75,5,5.5),WALLD,BRICK)]
        return out+[f.part("Lintel",(5,2.4,1),(0,8.8,5.5),WALLD,BRICK),f.part("Roof",(15.4,1.4,13.4),(0,10.7,0),c(66,64,76),SLATE),f.part("RoofTop",(11,1.4,9),(0,12.1,0),c(74,70,86),SLATE)]
    CELLS=[("Kelder",-62,86,90,"lock",[(-6,72),(-28,80)]),("Wapenkamer",62,96,270,"debris",[(6,72),(30,84)]),("Bakkerij",-62,132,90,"debris",[(-3,74),(-14,104),(-30,126)]),("Wachthuis",62,146,270,"lock",[(3,74),(16,110),(34,140)]),("Kapel",0,168,180,"lock",[(0,76),(8,120),(-5,146)])]
    for i,(name,x,z,face,way,trail) in enumerate(CELLS):
        f=Frame(x,G,z,face); props.append(prop("FortCell",x,G,z,face,cell_blocks))
        k=f.at(0,0,8); inside=[f.part("Spot",(1,1,1),(0,1.2,-2.4),RED,props=HIDDEN),
            model("Trail",[hidden(f"P{j+1}",(1,1,1),(a,G+0.5,b)) for j,(a,b) in enumerate(trail+[(k[0],k[2])])])]
        if way=="lock": inside+=[f.part("Door",(5,7.2,0.6),(0,4,5.5),c(84,66,52),PLANKS,children=[looks("Door")]),f.part("Lock",(1.1,1.3,0.8),(1.5,3.9,6.1),RUST,METAL,children=[looks("Padlock")]),f.part("Hinge",(0.2,7.2,0.2),(-2.5,4,5.5),c(255,80,80),props=HIDDEN)]
        else: inside.append(folder("Debris",[f.part(f"Rubble{j+1}",sz,p,col,m,roll=r,children=[looks("Plank" if m==WOOD else "Stone")]) for j,(sz,p,col,m,r) in enumerate([((3,3,2.6),(-1.3,1.6,6.2),c(110,106,108),ROCK,8),((2.8,2.6,2.6),(1.4,1.4,6.4),c(96,92,96),ROCK,-6),((5.6,1.2,1.2),(0,4,6.1),WOOD_DARK,WOOD,14),((4.4,2.6,2),(0,6.1,5.9),c(104,100,104),ROCK,-4)])]))
        cells.append(model(name,inside)); deco.append(f.part("InsideLight",(0.7,0.7,0.7),(0,8.6,-4),WARM,NEON,GHOST,glow(18,1,WARM)))
        nodes[f"D{i+1}"]=(k[0],k[2],G); q=f.at(0,0,1); nodes[f"I{i+1}"]=(q[0],q[2],G+0.4)
        links.append({0:"C1-D1-I1",1:"C1-D2-I2",2:"C2-D3-I3",3:"C2-D4-I4",4:"C3-D5-I5"}[i])
        a=f.at(5,0,8.5); lanterns.append(lantern(f"Cell{i+1}",a[0],G,a[2],WARM,0.6))   # weak: it shines into the cell on the survivor
    def well(f): return [f.part("Ring",(7,2.6,7),(0,1.3,0),c(112,110,114),COBBLE),f.part("PostL",(0.7,7,0.7),(-3,3.5,0),WOOD_DARK,WOOD),f.part("PostR",(0.7,7,0.7),(3,3.5,0),WOOD_DARK,WOOD),f.part("Roof",(8.6,1,6),(0,7.4,0),c(70,52,96),SLATE)]
    props.append(prop("FortWell",28,G,118,30,well))
    def cannon(f): return [f.part("Carriage",(3,1.8,5),(0,1.2,0),WOOD_DARK,WOOD),f.part("Barrel",(1.8,1.8,7),(0,2.8,1),c(48,50,56),METAL,tilt=-8)]
    for x,z,face in [(-30,64.5,0),(32,64.5,0),(-34,150,120),(36,168,200)]: props.append(prop("FortCannon",x,G,z,face,cannon))
    for x,z in [(-24,160),(74,120),(-74,110),(-26,92)]: props.append(prop("CrateStack",x,G,z,rng.uniform(0,360),stack))
    pts=[(-9,-140),(9,-124),(-11,-106),(11,-88),(-11,-70),(11,-54),(-44,-110),(44,-110),(-44,-76),(44,-76),(-34,-40),(34,-40),(-70,2),(70,4),(-36,50),(36,50),(-12,50),(12,50),(-14,76),(14,76),(-20,118),(20,136),(-12,146),(44,72),(-44,68),(-40,110),(46,120)]
    for i,(x,z) in enumerate(pts): lanterns.append(lantern(f"Lantern{i+1}",x,G,z,WARM if i%3 else c(190,160,255)))
    harbour=[pier(36,G-0.5,-166)]
    def sp(l): return [(x,G+1,z) for x,z in l]
    zones=[zone("Zone1",(0,G+6,-122),(150,14,10),sp([(-36,-96),(36,-98),(0,-86)])),zone("Zone2",(0,G+6,-82),(150,14,10),sp([(-30,-50),(30,-52),(0,-46)])),
           zone("Zone3",(0,G+6,-50),(150,14,10),sp([(-36,-10),(36,-12),(0,0),(-50,20)])),zone("Zone4",(0,G+6,-22),(160,16,10),sp([(0,30),(-34,34),(34,34),(-20,40),(20,40)]))]
    escort=folder("Escort",[hidden(f"Spawn{i+1}",(2,1,2),(x,G+1,z)) for i,(x,z) in enumerate([(-44,-100),(44,-100),(-60,20),(60,10),(-46,60+8),(48,68)])])
    search=[folder("Boss",[]),folder("Rescue",[folder("Cells",cells),spawn_model(sp([(-40,100),(40,120),(0,140)]))])]
    write("Stage15",[model("Haven",land),model("Walls",walls),model("Harbor",harbour),boat(8.5,-1.0,-170),folder("Props",props),model("Decor",deco),model("Lanterns",lanterns),model("Zones",zones),
        nav(nodes,", ".join(links),lambda x,z:G),folder("Gates",[folder("Boss",gate)]),escort,folder("Search",search),hidden("StartSpawn",(6,1,6),(0,G+1,-146),turn=180)])

MAPS={"Stage11":stage11,"Stage12":stage12,"Stage13":stage13,"Stage14":stage14,"Stage15":stage15}
