# Story maps of stages 6-10 (run through tools/generate_story_maps.py, which has the building blocks).
import math, random
from generate_story_maps import *

DARK_ROCK=c(74,70,72); ROCK_B=c(88,82,80); MOUNTAIN=c(104,98,94); MINE_FLOOR=c(96,82,66); GREEN_GLOW=c(120,255,170)

def spawn_model(points):
    return model("Spawns",[hidden(f"Spawn{i+1}",(2,1,2),p) for i,p in enumerate(points)])

def noise(x,z,s=1.0): return math.sin(x*0.31*s+z*0.17*s)+math.sin(x*0.07*s-z*0.23*s)

def disc(x,z,cx,cz,r,rough=1.2):
    """Distance outside a wobbly circle (negative inside)."""
    a=math.atan2(z-cz,x-cx)
    return math.hypot(x-cx,z-cz)-r-rough*math.sin(5*a+cx)-rough*0.6*math.sin(9*a+cz)

# ---------------------------------------------------------------------------------------------
# Stage 6: Mijneneiland. A path zigzags up a mountain to the mine entrance (30 high). Tunnels lead
# to a big cave with the lift; levers switch its power on. The lift goes down to the deep level at
# sea level: a collapsed tunnel, then the survivors' camp. From the camp a tunnel leads out to the
# west beach and back to the boat; its planks are only gone once the camp is searched (Map.Gates).
#   step Levers  pull the levers beside the lift in the order on the board (in a side room)
#   step Rubble  shoot or pull the collapsed tunnel open
#   step Camp    search the crates in the camp (the mine map)

def stage6():
    rng=random.Random(66)
    UP,LOW,CEIL=30,2,46               # floors of both levels, ceiling of the upper one
    SLAB=16                           # rock between the levels starts here
    BOX=(-92,88,-56,128)              # the part of the mountain with the mine in it
    PATH=[(0,-150,1.5),(0,-122,2),(-72,-104,2),(76,-84,16),(12,-64,30),(0,-60,30)]
    # upper level: rooms (x, z, radius) and tunnels
    ROOMS_UP=[(0,-6,15),(-52,40,12),(52,4,11),(0,58,25)]
    TUN_UP=[[(0,-64),(0,-6)],[(0,-6),(-34,2),(-52,24),(-52,40)],[(0,-6),(12,16),(2,40),(0,58)],[(0,-6),(52,4),(54,34),(20,54)]]
    SHAFT=(0,88,7)                    # lift shaft: centre and half size
    ROOMS_LOW=[(0,86,14),(-46,52,24)]
    TUN_LOW=[[(0,86),(-22,92),(-40,78),(-46,60)],[(-46,52),(-70,44),(-94,44)]]

    def poly(x,z,lines): return min(path_dist(x,z,l) for l in lines)
    def in_box(x,z): return BOX[0]<=x<=BOX[1] and BOX[2]<=z<=BOX[3]
    def in_shaft(x,z): return abs(x-SHAFT[0])<SHAFT[2] and abs(z-SHAFT[1])<SHAFT[2]
    def open_up(x,z):
        return in_shaft(x,z) or (abs(x)<6 and 70<z<84) or min(disc(x,z,*r) for r in ROOMS_UP)<0 or poly(x,z,TUN_UP)<5.5+0.7*math.sin(x/3+z/4)
    def open_low(x,z):
        return in_shaft(x,z) or min(disc(x,z,*r) for r in ROOMS_LOW)<0 or poly(x,z,TUN_LOW)<5.5+0.7*math.sin(x/4-z/3)

    def outside(x,z):
        """The mountain and the shores round it."""
        if x<-92 and z>-104:                       # the west beach, below the cliff
            edge=-122+5*math.sin(z/17)
            if z>74: return None if x<-118 else max(-8,1.5-(z-74)*0.6)
            return 1.5 if x>edge else max(-8,1.5-(edge-x)*0.5)
        if z<-114:                                 # the harbour beach
            south=-140+6*math.sin(x/23)
            side=max(0,abs(x+20)-90)
            return max(-8,2-max(0,south-z)*0.35-side*0.5)
        best=None
        for (ax,az,ay),(bx,bz,by) in zip(PATH,PATH[1:]):
            dx,dz=bx-ax,bz-az; t=max(0,min(1,((x-ax)*dx+(z-az)*dz)/(dx*dx+dz*dz)))
            px,pz=ax+dx*t,az+dz*t; d=math.hypot(x-px,z-pz); y=ay+(by-ay)*t
            if best is None or d<best[0]: best=(d,y,pz)
        d,y,pz=best
        if d<5.5: return y
        if z<pz: h=max(2,y-(d-5.5)*1.6) if x>-92 else 2
        elif y<=2 and z<-104: h=2                  # the beach runs on to the foot of the path
        else: h=y+12+(d-5.5)*1.4                   # a wall above the path, higher than you can jump
        h=min(h,54+5*noise(x,z))
        if x>88: h-= (x-88)*2.2                    # steep sides into the sea
        if z>128: h=min(h,54)-(z-128)*2.2
        if d>5.5: h=math.ceil(h/3)*3                     # rock in big steps (fewer parts)
        return h if h>-10 else None
    def rock_look(top,x,z):
        return ("Rock",MOUNTAIN if noise(x//16*16,z//8*8)>-0.4 else ROCK_B,ROCK)
    def outside_look(top,x,z):
        d=path_dist(x,z,[(p[0],p[1]) for p in PATH])
        if z<-114 or (x<-92 and top<3): return ("Path",PATH_C,GROUND) if d<3 and top>1 else ("Sand",SAND_WET if top<0.6 else c(168,154,124),SAND)
        if d<5: return ("Path",c(126,108,86),GROUND)
        if top<4: return ("Grass",c(86,98,66),GRASS)
        return rock_look(top,x,z)
    def out_h(x,z): return None if in_box(x,z) else outside(x,z)
    def roof_h(x,z): return 54+3*round(noise(x//12*12,z//8*8)) if in_box(x,z) else None
    def up_h(x,z):
        if not in_box(x,z) or in_shaft(x,z): return None
        return UP if open_up(x,z) else CEIL
    def up_bottom(x,z):                            # the camp cave is higher than the tunnels (the giant)
        return 26 if disc(x,z,*ROOMS_LOW[1])<4 else SLAB
    def low_h(x,z):
        if not in_box(x,z): return None
        return LOW if open_low(x,z) else up_bottom(x,z)
    def mine_look(floor):
        def look(top,x,z):
            if top==floor: return ("MineFloor",MINE_FLOOR if noise(x//4*4,z//4*4,2)>-0.6 else c(84,72,60),GROUND)
            return ("Rock",DARK_ROCK if noise(x//8*8,z//8*8)>0 else ROCK_B,ROCK)
        return look
    mountain=ground((-136,136,-176,156),out_h,outside_look,cell=4)
    mountain+=ground((BOX[0],BOX[1],BOX[2],BOX[3]),roof_h,rock_look,cell=4,bottom=CEIL)
    upper=ground(BOX,up_h,mine_look(UP),cell=2,bottom=up_bottom)
    lower=ground(BOX,low_h,mine_look(LOW),cell=2)
    # rough walls: on the mountain and in both levels of the mine
    near_path=lambda x,z: path_dist(x,z,[(p[0],p[1]) for p in PATH])<8 or z<-112
    mountain+=crags((-136,136,-176,156),out_h,outside_look,cell=4,every=60,seed=61,skip=lambda x,z: in_box(x,z) or near_path(x,z))
    away=lambda x,z: not(BOX[0]+2<x<BOX[1]-2 and BOX[2]+2<z<BOX[3]-2) or max(abs(x-SHAFT[0]),abs(z-SHAFT[1]))<SHAFT[2]+4
    upper+=crags(BOX,up_h,mine_look(UP),every=70,seed=62,skip=away)
    lower+=crags(BOX,low_h,mine_look(LOW),every=60,seed=63,skip=away)
    mountain+=sea()
    def top_at(x,z): return round((outside(x,z) or 0)*2)/2

    walls=[wall("Wall",(2,90,340),(s*(127 if s>0 else 124),40,-10)) for s in (-1,1)]+[wall("Wall",(260,90,2),(0,40,z)) for z in (-176,154)]
    # the low side of the path: a rope rail with an invisible wall, so nobody climbs in or falls off
    def on_path(x,z): return z>=-114 and not in_box(x,z) and x>-92 and path_dist(x,z,[(p[0],p[1]) for p in PATH])<5.5
    def path_low(x,z,nx,nz):
        y=outside(x,z); n=outside(nx,nz)
        return on_path(x,z) and y>2.4 and not on_path(nx,nz) and not in_box(nx,nz) and (n is None or n<y+9)
    rail=[]
    for x in range(-90,96,4):
        for z in range(-114,-54,4):
            for dx,dz in ((4,0),(-4,0),(0,4),(0,-4)):
                if path_low(x,z,x+dx,z+dz):
                    y=outside(x,z); size=(0.6,16,4.6) if dx else (4.6,16,0.6); at=(x+dx/2,y+7,z+dz/2)
                    walls.append(wall("Wall",size,at))
                    rail.append(model("Rail",[dress("RopePost",at[0],y-0.1,at[2]),dress("RopeSag",at[0],y+2,at[2],90 if dx else 0),part("Post",(0.5,3,0.5),(at[0],y+1.4,at[2]),WOOD_DARK,WOOD,props={"CastShadow":False}),part("Rope",(0.25,0.25,4) if dx else (4,0.25,0.25),(at[0],y+2.5,at[2]),c(150,132,96),FABRIC,GHOST)]))
    # above the zigzag path nobody falls off by accident at the ends
    harbour=[pier(30,0.9,-158)]

    # the lift: platform, cage, call buttons; a frame over the shaft
    sx,sz,_=SHAFT; drop=UP-LOW; metal=c(110,112,118)
    cage=[part("Rail",(0.5,3.4,0.5),(sx+a*4.6,UP+2.0,sz+b*4.6),metal,METAL,children=[looks("GateBar")]) for a in (-1,1) for b in (-1,1)]
    cage+=[part("Bar",(9.6,0.4,0.4),(sx,UP+3.6,sz+4.6),metal,METAL,children=[looks("GateBeam")]),part("Bar",(9.6,0.4,0.4),(sx+4.6,UP+3.6,sz),metal,METAL,turn=90,children=[looks("GateBeam")]),   # open to the west: the way on below
          
           part("Button",(1,1.4,0.5),(sx+3.2,UP+3.0,sz+4.2),RED,NEON,turn=180,children=[looks("Switch")]),
           part("CageLamp",(0.8,0.8,0.8),(sx-4.6,UP+4.2,sz+4.6),WARM,NEON,GHOST,[light(16,0.9,WARM)])]
    lift=model("Lift",[part("Platform",(12,1,12),(sx,UP-0.5,sz),c(120,96,66),PLANKS,children=[looks("LiftFloor")]),model("Cage",cage),
        part("CallTop",(0.5,1.4,1),(sx-7.4,UP+3,sz-9),RED,NEON),part("CallBottom",(0.5,1.4,1),(sx-7.4,LOW+3,sz-9),RED,NEON),
        {"Name":"Drop","ClassName":"NumberValue","Properties":{"Value":drop}},{"Name":"Needs","ClassName":"StringValue","Properties":{"Value":"Levers"}}])
    deco=[model("CallPost",[dress("CallPost",sx-7.4,f,sz-9),part("ButtonPost",(0.8,3,0.8),(sx-7.4,f+1.5,sz-9),metal,METAL)]+[part(n,s,(sx-7.4,f+y,sz-9),col,METAL,GHOST) for n,s,y,col in (("ButtonFoot",(1.6,0.4,1.6),0.2,DARK_ROCK),("ButtonBox",(0.9,1.9,1.4),3,c(196,152,70)),("ButtonCap",(1.2,0.3,1.7),4.1,c(84,86,94)))]) for f in (UP,LOW)]

    props=[]
    def entrance_blocks(f):
        return [f.part("Frame",(1.6,12,2.4),(s*6.2,6,0),WOOD_DARK,WOOD) for s in (-1,1)]+[f.part("Beam",(16,2,2.6),(0,12.6,0),WOOD_C,WOOD),
                f.part("Sign",(9,2.4,0.4),(0,15,0.9),WOOD_C,WOOD,children=[sign_text("DE DIEPE GANG")])]
    props.append(prop("MineEntrance",0,UP,-56,180,entrance_blocks))
    # supports: in a straight stretch of tunnel near these spots, in the middle and square to the walls,
    # made narrower where the tunnel is
    def cell_top(height,x,z,cell,x0,z0): return height(x0+(math.floor((x-x0)/cell)+0.5)*cell,z0+(math.floor((z-z0)/cell)+0.5)*cell)
    def free(level,floor,x,z): return cell_top(level,x,z,2,BOX[0],BOX[2])==floor
    def support(wx,wz,level,floor,tunnels):
        best=None
        for line in tunnels:
            for x,z,dx,dz in along(line,1):
                if math.hypot(x-wx,z-wz)>16 or min(math.hypot(x-p[0],z-p[1]) for p in line)<4: continue
                def room(s):                          # free studs to this side, over the depth of the posts
                    d=0
                    while d<9 and all(free(level,floor,x+s*dz*(d+0.25)+dx*q,z-s*dx*(d+0.25)+dz*q) for q in (-1,0,1)): d+=0.25
                    return d
                a,b=room(1),room(-1); half=(a+b)/2
                if not 4.4<=half<=7.5: continue
                score=math.hypot(x-wx,z-wz)+abs(half-5.6)*3
                if best is None or score<best[0]: best=(score,x+dz*(a-b)/2,z-dx*(a-b)/2,math.degrees(math.atan2(dx,dz)),min(1,half/5.55))
        assert best, f"no room for a support near ({wx}, {wz})"
        _,x,z,face,k=best
        f=Frame(x,floor,z,face)
        return model("MineSupport",[f.part("Post",(1,11,1),(s*4.6*k,5.5,0),WOOD_DARK,WOOD) for s in (-1,1)]+[f.part("Beam",(11*k,1.2,1.2),(0,11.6,0),WOOD_C,WOOD),
            f.part("LanternGlow",(0.8,1,0.8),(3.4*k,9.6,0),WARM,NEON,props=GHOST,children=[light(20,0.7,WARM)]),dress("MineSupport",x,floor,z,face,(k,1,1))])
    for (x,z) in [(0,-38),(-22,-2),(-52,26),(7,28),(28,-1),(54,20)]: props.append(support(x,z,up_h,UP,TUN_UP))
    for (x,z) in [(-24,90),(-82,44)]: props.append(support(x,z,low_h,LOW,TUN_LOW))
    def cart_blocks(f):
        return [f.part("Tub",(4,2.6,5.6),(0,2.3,0),c(96,84,74),METAL),f.part("Ore",(3.4,0.8,5),(0,3.9,0),c(70,66,66),ROCK)]+\
               [f.part("Wheel",(0.6,1.4,1.4),(a*1.7,0.7,b*1.7),c(50,48,50),METAL) for a in (-1,1) for b in (-1,1)]
    for (x,z,face,y) in [(9,-12,30,UP),(-16,60,80,UP),(44,8,120,UP),(-41,34,100,LOW),(20,48,20,UP),(-14,70,200,UP)]:
        props.append(prop("MineCart",x,y,z,face,cart_blocks))
    def crystal_blocks(f):
        return [f.part("Crystal",(1.4,4,1.4),(0,1.8,0),c(90,220,200),NEON,props=GHOST,children=[light(14,0.7,c(90,220,200))],tilt=10),
                f.part("Crystal",(1,2.6,1),(1.2,1.1,0.6),c(70,190,180),NEON,props=GHOST,roll=-24)]
    for (x,z,y) in [(-14,44,UP),(19,68,UP),(57,-1,UP),(-58,45,UP),(9,82,LOW),(-65,54,LOW),(-34,68,LOW),(-28,47,LOW)]:
        props.append(prop("CaveCrystal",x,y,z,rng.uniform(0,360),crystal_blocks))
    # rails (flat, you walk over them)
    for line in (TUN_UP[0],TUN_UP[2],TUN_UP[3]):
        for (x,z,dx,dz) in along(line,3): deco.append(model("Track",[dress("MineTrack",x,UP,z,math.degrees(math.atan2(dx,dz))),part("Sleeper",(4.2,0.15,0.7),(x,UP+0.08,z),WOOD_DARK,WOOD,props={"CanCollide":False,"CanQuery":False},turn=math.degrees(math.atan2(dx,dz)))]))
    for (x,z,s) in [(40,-118,6),(-86,-120,6),(-104,-40,5),(-108,20,6),(60,-124,5)]: deco+=rock("Rock",x,top_at(x,z),z,s,rng)

    # step Levers: the board hangs in the west room, the levers stand beside the lift
    levers=[]
    for i,n in enumerate(["Hamer","Lamp","Kanarie"]):
        x=10+i*4; z=70+i*1.5
        levers.append(part(n,(0.5,3.4,0.5),(x,UP+2.2,z),c(190,60,50),METAL,children=[looks("Lever")]))
        deco+=[model("LeverStand",[dress("LeverStand",x,UP,z),part("LeverBase",(1.6,1,1.6),(x,UP+0.5,z),metal,METAL),part("LeverFoot",(2,0.3,2),(x,UP+0.15,z),shade(metal,0.7),METAL,GHOST),part("LeverSlot",(0.9,0.2,1.3),(x,UP+1.05,z),c(50,50,56),METAL,GHOST)]),
               part("LeverSign",(2.4,1,0.2),(x,UP+0.6,z-0.95),WOOD_C,WOOD,children=[sign_text(n)])]
    hint=part("Hint",(7,3.6,0.4),(-52,UP+5,50.2),c(220,205,170),WOOD,children=[looks("Frame")])   # front (-Z) looks into the room
    deco+=[part("HintPost",(0.6,7,0.6),(-52+s*3,UP+3.5,50.6),WOOD_DARK,WOOD) for s in (-1,1)]
    # step Rubble: stones across the lower tunnel
    rubble=[]
    for i,(dx,y,s) in enumerate([(-3.6,1.8,4.4),(0.6,2.2,4.8),(4.4,1.7,4.2),(-2.0,5.6,4.6),(2.8,5.8,4.6),(0.2,9.6,6.4)]):
        a=math.radians(48); rubble.append(part(f"Stone{i+1}",(s,s*0.95,s),(-34+dx*math.sin(a),LOW+y,82+dx*math.cos(a)),ROCK_B if i%2 else MOUNTAIN,ROCK,turn=48+rng.uniform(-8,8),children=[looks("Stone")]))
    # step Camp: tents, bunks and crates; two crates hold something
    CAMP=ROOMS_LOW[1]; boxes=[]
    for i,(kind,dx,dz,t) in enumerate([("crate",-14,8,120),("chest",-8,14,170),("barrel",6,14,200),("crate",14,4,260),("chest",12,-10,320),("drawer",-4,-16,10),("barrel",-16,-6,80)]):
        boxes.append(container(kind,f"{kind.capitalize()}{i+1}",Frame(CAMP[0]+dx,LOW,CAMP[1]+dz,t)))
    deco+=campfire(CAMP[0],LOW,CAMP[1],2.2)+[
           part("LanternGlow",(1.2,1.2,1.2),(CAMP[0],LOW+1.2,CAMP[1]),c(255,150,70),NEON,GHOST,[light(34,1.4,c(255,160,80))])]
    for (dx,dz,t) in [(5,4,40),(-5,5,-40),(0,-7,180)]:
        deco+=bedroll(CAMP[0]+dx,LOW,CAMP[1]+dz,t,c(110,90,120) if dx>0 else c(80,110,100))
    gate=[part("Planks",(0.8,3,13),(-86,LOW+1.5+i*3.1,44),WOOD_C if i%2 else WOOD_DARK,PLANKS,tilt=rng.uniform(-4,4),children=[looks("PlankZ")]) for i in range(5)]

    lanterns=[]
    for i,(x,z,dx,dz) in enumerate(along([(p[0],p[1]) for p in PATH[1:-1]],26)):
        # beside the path where the ground is flat enough: not in the rock wall and not over the edge
        best=None
        for off in (4.4,4,3.6,3.2,-4.4,-4,-3.6,-3.2):
            for slip in (0,2,-2,4,-4):
                lx,lz=x-dz*off+dx*slip,z+dx*off+dz*slip
                tops=[cell_top(out_h,lx+a,lz+b,4,-136,-176) for a in (-1.2,1.2) for b in (-1.2,1.2)]
                if None in tops: continue
                tops=[round(t*2)/2 for t in tops]; score=(max(tops)-min(tops))*10+abs(tops[0]-top_at(x,z))*4+(4.4-abs(off))+abs(slip)*0.3
                if best is None or score<best[0]: best=(score,lx,min(tops),lz,max(tops)-min(tops))
        assert best and best[4]<=1, f"no flat spot for a lantern near ({x:.0f}, {z:.0f})"
        lanterns.append(lantern(f"Lantern{i+1}",best[1],best[2],best[3],WARM))
    for (x,z) in [(-104,40),(-102,-10),(-100,-60),(-70,-122)]: lanterns.append(lantern(f"Beach{x}{z}",x,top_at(x,z),z,TURQ))

    def at(points,y): return [(x,y+1,z) for x,z in points]
    zones=[
        zone("Zone1",(56,22,-87),(24,20,16),[(60,top_at(60,-76)+1,-79),(30,top_at(30,-70)+1,-70),(10,31,-64),(40,top_at(40,-89)+1,-89)]),
        zone("Zone2",(0,UP+6,-24),(14,12,10),at([(50,4),(-40,8),(8,14)],UP)),
        zone("Zone3",(0,UP+6,44),(40,12,10),at([(-14,66),(16,64),(40,40),(-2,76)],UP)),
        zone("Zone4",(-42,LOW+6,74),(24,12,12),at([(-46,40),(-58,50),(-36,46)],LOW)),
    ]
    floor=lambda x,z: UP
    nodes={"Start":(0,-126,2),"A":(-70,-104,2),"B":(76,-84,16),"C":(12,-64,30),"D":(0,-58,30),"Hall":(0,-6),"W1":(-34,2),"W2":(-52,24),"W3":(-52,40),
           "N1":(12,16),"N2":(2,40),"Cave":(0,58),"E1":(52,4),"E2":(54,34),"E3":(20,54),"LiftTop":(0,80),"LiftLow":(0,86,LOW),"L1":(-22,92,LOW),"L2":(-40,78,LOW),
           "Camp":(-46,54,LOW),"X1":(-70,44,LOW),"X2":(-96,44,1.5),"Y1":(-104,-40,1.5),"Y2":(-100,-100,2),"Y3":(-60,-122,2)}
    ramp=[(-34,-99,6),(2,-94,9.5),(40,-89,13)]   # on the long ramp, so an enemy finds the path again
    for i,(x,z,y) in enumerate(ramp): nodes[f"R{i+1}"]=(x,z,top_at(x,z))
    links="Start-A-R1-R2-R3-B-C-D-Hall-N1-N2-Cave-LiftTop-LiftLow-L1-L2-Camp-X1-X2-Y1-Y2-Y3-Start, Hall-W1-W2-W3, Hall-E1-E2-E3-Cave, Y2-A"
    search=[folder("Levers",[folder("Levers",levers),hint,spawn_model(at([(-14,66),(40,40)],UP))]),
            folder("Rubble",[folder("Debris",rubble)]),
            folder("Camp",[folder("Containers",boxes)])]
    write("Stage6",[
        model("Mountain",mountain),model("MineUpper",upper),model("MineLower",lower),
        model("Walls",walls),model("Harbor",harbour),boat(9,-1.6,-164),
        folder("Props",props),model("Decor",deco),model("Lanterns",lanterns),lift,
        folder("Gates",[folder("Camp",gate)]),model("Zones",zones),nav(nodes,links,floor,fly=6),
        folder("Search",search),hidden("StartSpawn",(6,1,6),(0,2.5,-146),turn=180),
    ])

# ---------------------------------------------------------------------------------------------
# Stage 7: IJsschots. Floes in ice water (Map.IceWater: slow and cold), joined by narrow bridges of
# slippery ice; past a ship frozen into the ice to a polar camp on the biggest floe.
#   step Trail  footprints in the snow lead to a lost pack on one of three floes
#   step Dig    the detector: three things under the snow, on other floes every match
#   step Bear   defeat the bear and its pack at the camp (Zone4)
#   step Tent   search the camp (the frozen diary)

def stage7():
    rng=random.Random(77)
    TOP=1.5; BED=-2.2; WATER=-0.4
    SNOW_C=c(226,234,242); SNOW_B=c(204,218,232); ICE_C=c(150,205,235); ICE_D=c(110,170,215)
    FLOES={"S":(0,-132,20),"A":(-36,-94,17),"B":(12,-62,21),"C":(62,-76,15),"Ship":(-44,-18,29),"D":(24,-6,17),"E":(66,26,20),"F":(10,42,17),"G":(-54,62,17),"Camp":(4,100,31)}
    BRIDGES=[("S","A"),("S","B"),("A","B"),("B","C"),("A","Ship"),("B","D"),("D","Ship"),("D","E"),("C","E"),("D","F"),("Ship","G"),("F","E"),("F","Camp"),("G","Camp")]
    def floe(x,z): return min(disc(x,z,fx,fz,r,1.6) for fx,fz,r in FLOES.values())
    def bridge(x,z): return min(seg_dist(x,z,FLOES[a][:2],FLOES[b][:2])+0.5*math.sin(x/3+z/5) for a,b in BRIDGES)
    def height(x,z):
        d=floe(x,z)
        if d<0:
            return TOP+(0.5 if noise(x,z,1.4)>1.1 and d<-5 else 0)
        if bridge(x,z)<2.8: return TOP
        if d<2 or bridge(x,z)<4.2: return 0.5    # steps of ice round every floe: here you walk out
        if d<4.5 or bridge(x,z)<6: return -1
        return BED
    def look(top,x,z):
        if top<-1.2: return ("SeaBed",c(60,100,130),SAND)
        if top<1: return ("IceEdge",ICE_D,GLACIER)   # (Ice is slippery, this is not)
        d=floe(x,z)
        if d>=0: return ("IceBridge",ICE_C,ICE)
        if noise(x+40,z-10,1.2)>1.0 and d<-3: return ("IcePatch",ICE_C,ICE)
        return ("Snow",SNOW_C if noise(x//4*4,z//4*4,2)>-0.5 else SNOW_B,SNOW)
    ice=ground((-124,124,-172,150),height,look,cell=2)
    ice+=[part("SeaBedFar",(900,2,900),(0,BED-1.4,0),c(40,80,115),SAND,{"CanQuery":False}),
          part("WaterTop",(900,0.4,900),(0,WATER-0.2,0),c(90,170,210),GLASS,dict(GHOST,Transparency=0.35))]
    cold=folder("IceWater",[hidden("Cold",(300,2.6,360),(0,WATER-1.3,-10))])
    walls=[wall("Wall",(2,60,330),(s*108,25,-12)) for s in (-1,1)]+[wall("Wall",(220,60,2),(0,25,z)) for z in (-166,142)]
    def top_at(x,z): return round(height(x,z)*2)/2

    props=[]; deco=[]
    # the frozen ship: solid, a deck you reach over a snow ramp
    def ship_blocks(f):
        hull=c(78,70,66); d=c(110,92,72); out=[f.part("Hull",(14,8,38),(0,3,0),hull,PLANKS),f.part("Deck",(13,0.5,37),(0,7.2,0),d,PLANKS),
            f.part("Bow",(9,7,8),(0,3.5,21),hull,PLANKS,turn=45),f.part("Cabin",(10,7,9),(0,10.9,-12),hull,PLANKS),
            f.part("Mast",(1.2,24,1.2),(0,19,4),c(64,54,46),WOOD),f.part("Yard",(14,0.7,0.7),(0,25,4),c(64,54,46),WOOD)]
        return out+[f.part("Icicles",(14.4,1.2,38.4),(0,1.2,0),ICE_C,ICE,props={"Transparency":0.2})]
    props.append(prop("IceShip",-46,TOP-0.5,-18,24,ship_blocks))
    def tent_blocks(f):
        t=c(190,110,60); out=[f.part("Floor",(11,0.3,10),(0,0.15,0),c(90,80,76),FABRIC),f.part("Back",(9,6,0.4),(0,3,-4.8),t,FABRIC)]
        for s in (-1,1): out+=[f.part("Side",(0.5,9.4,10),(s*3.4,4,0),t,FABRIC,roll=s*36)]
        return out
    CX,CZ,_=FLOES["Camp"]
    tents=[(CX-16,CZ+8,120),(CX+15,CZ+10,235),(CX+1,CZ+20,180)]
    for (x,z,face) in tents: props.append(prop("PolarTent",x,TOP,z,face,tent_blocks))
    def flag_blocks(f): return [f.part("Pole",(0.3,5,0.3),(0,2.5,0),WOOD_DARK,WOOD),f.part("Flag",(2,1.2,0.15),(1.1,4.3,0),c(230,80,50),FABRIC,props=GHOST)]
    for a,b in BRIDGES:
        (ax,az,ar),(bx,bz,br)=FLOES[a],FLOES[b]; l=math.hypot(bx-ax,bz-az); ux,uz=(bx-ax)/l,(bz-az)/l
        x,z=ax+ux*(ar-4)-uz*4,az+uz*(ar-4)+ux*4
        if floe(x,z)<-1: props.append(prop("SnowFlag",x,top_at(x,z),z,math.degrees(math.atan2(ux,uz)),flag_blocks))
    def spike_blocks(f): return [f.part("Spike",(2.6,7,2.6),(0,3,0),ICE_C,ICE,props={"Transparency":0.15},tilt=8),f.part("Spike",(1.8,4.4,1.8),(1.8,1.8,0.8),ICE_D,ICE,props={"Transparency":0.15},roll=-18)]
    for (x,z) in [(-14,-140),(-48,-102),(24,-76),(70,-84),(-24,-2),(-74,-36),(78,34),(56,38),(-62,70),(-20,112),(24,84),(-84,-70),(88,-20),(-88,20),(40,-120),(92,80),(-70,110),(34,-30)]:
        props.append(prop("IceSpikes",x,top_at(x,z) if floe(x,z)<0 else BED,z,rng.uniform(0,360),spike_blocks))
    harbour=[pier(20,0.9,-156)]

    # step Trail: three trails from the second floe; each point lies on a floe or in the middle of a bridge
    def way(*names):
        pts=[]
        for i,n in enumerate(names):
            x,z,_=FLOES[n]; pts.append((x+rng.uniform(-4,4),z+rng.uniform(-4,4)) if i==0 else (x,z))
        return pts
    trails=[]
    for i,(names,end) in enumerate([(("B","A","Ship"),(-26,-24)),(("B","C","E"),(74,18)),(("B","D","F"),(2,50))]):
        pts=[(12,-68)]+way(*names)[0:]
        pts[1]=(12+(-6,6,0)[i],-60)
        ch=[hidden(f"P{k+1}",(1,1,1),(x,TOP+1,z)) for k,(x,z) in enumerate(pts)]
        ch.append(part("End",(2,1.6,1.4),(end[0],top_at(*end)+0.8,end[1]),c(150,70,50),FABRIC,children=[looks("Backpack")]))
        trails.append(folder(f"Trail{i+1}",ch))
    # step Dig: boxes well inside the floes
    areas=[hidden(f"Area{n}",(r*1.1,2,r*1.1),(x,TOP+1,z)) for n,(x,z,r) in FLOES.items() if n in ("C","D","E","F","G")]
    boxes=[]
    for i,(x,z,face) in enumerate(tents):
        f=Frame(x,TOP+0.3,z,face); boxes.append(container(("chest","crate","chest")[i],f"{('Chest','Crate','Chest')[i]}{i+1}",Frame(*f.at(0,0,-2.6),face)))
    for i,(kind,dx,dz,t) in enumerate([("crate",-8,-6,30),("barrel",9,-5,0),("crate",12,-12,60)]):
        boxes.append(container(kind,f"{kind.capitalize()}{i+4}",Frame(CX+dx,TOP,CZ+dz,t)))
    iron=c(66,68,76)
    deco+=campfire(CX,TOP,CZ+2,2)+[model("Pot",[dress("CookPot",CX,TOP,CZ+2),part("Pot",(1.6,1.2,1.6),(CX,TOP+1.5,CZ+2),iron,METAL),part("PotRim",(1.9,0.25,1.9),(CX,TOP+2.1,CZ+2),shade(iron,1.3),METAL,GHOST),
        part("Soup",(1.4,0.1,1.4),(CX,TOP+2.25,CZ+2),c(190,120,60),SMOOTH,GHOST),part("Spoon",(0.2,1.4,0.2),(CX+0.4,TOP+2.7,CZ+2.2),WOOD_C,WOOD,GHOST,roll=-20)]),
        part("LanternGlow",(1.1,0.7,1.1),(CX,TOP+0.7,CZ+2),c(255,150,70),NEON,GHOST,[light(18,0.8,c(255,160,80))])]

    lanterns=[]
    for i,(x,z) in enumerate([(-7,-136),(-30,-84),(4,-52),(56,-70),(30,2),(60,16),(16,50),(-48,56),(-10,82),(12,105),(-24,-38)]):
        lanterns.append(lantern(f"Lantern{i+1}",x,top_at(x,z),z,WARM if i%3==0 else c(170,230,255)))
    def spawns(points): return [(x,top_at(x,z)+1,z) for x,z in points]
    zones=[
        zone("Zone1",(-2,6,-78),(80,14,16),spawns([(24,-54),(58,-78),(-40,-86)])),
        zone("Zone2",(-6,6,-30),(130,14,14),spawns([(24,0),(-34,6),(66,20)])),
        zone("Zone3",(0,6,28),(150,14,14),spawns([(8,48),(-54,66),(70,34)])),
        zone("Zone4",(0,6,82),(110,14,14),spawns([(4,116),(-10,108),(16,104)])),
    ]
    search=[folder("Trail",[folder("Trails",trails)]),
            folder("Dig",[folder("Areas",areas),spawn_model(spawns([(66,26),(10,42),(-54,62)]))]),
            folder("Bear",[]),folder("Tent",[folder("Containers",boxes)])]
    write("Stage7",[
        model("Ice",ice),cold,model("Walls",walls),model("Harbor",harbour),boat(9,-0.6,-158),
        folder("Props",props),model("Decor",deco),model("Lanterns",lanterns),model("Zones",zones),
        folder("Search",search),hidden("StartSpawn",(6,1,6),(0,2.5,-138),turn=180),
    ])


# ---------------------------------------------------------------------------------------------
# Stage 8: Pirateneiland. Beach, a jungle path, a pirate village and a fort on the hill behind it.
#   step Map       the detector: three pieces of the treasure map (beach, jungle, village edge)
#   step Gate      the code of the fort gate stands on a note in the village (other place every match)
#   step Wall      break the cracked wall at the back of the fort
#   step Treasure  the chests in the treasure room (coins for everyone and the map)

def stage8():
    rng=random.Random(88)
    PATH=[(0,-150),(0,-128),(26,-104),(20,-76),(-18,-56),(-28,-30),(-6,-10),(0,10),(0,34),(6,52),(0,70)]
    VILLAGE=(0,12,38); FORT=(0,104); FW,FD=52,44; TOP=12     # fort: centre, outer width and depth, floor
    GRASS_J=c(74,112,62); GRASS_K=c(92,128,66)
    def edge(x,z):
        a=math.atan2(x,z/1.25); return 124+11*math.sin(3*a+1.2)+6*math.sin(7*a)+3*math.sin(12*a)
    def height(x,z):
        q=math.hypot(x,z/1.25)/edge(x,z)
        if q>1.14: return None
        if q>1: return 0.8-(q-1)*28
        base=0.8+min(1,(1-q)/0.14)*1.4
        dv=math.hypot(x-VILLAGE[0],z-VILLAGE[1]); dp=path_dist(x,z,PATH)
        bumps=max(0,1.8*math.sin(x/15)*math.cos(z/19)+0.8*math.sin((x+z)/9))*min(1,max(0,(dp-5)/9))*min(1,max(0,(dv-VILLAGE[2]-10)/10))*min(1,(1-q)/0.2)
        # the fort hill: a flat top with gentle sides (enemies step up 4 at most)
        dx=max(0,abs(x-FORT[0])-FW/2-5); dz=max(0,abs(z-FORT[1])-FD/2-5); hill=TOP-math.hypot(dx,dz)*0.42
        return max(base+bumps,hill)
    def look(top,x,z):
        q=math.hypot(x,z/1.25)/edge(x,z)
        if abs(x-FORT[0])<FW/2 and abs(z-FORT[1])<FD/2: return ("Court",c(150,136,110),COBBLE)
        if path_dist(x,z,PATH)<3.2 or (abs(x)<4 and 66<z<82): return ("Path",PATH_C,GROUND)
        if q>0.95 or top<1.4: return ("Sand",SAND_WET if top<0.4 else SAND_C,SAND)
        if math.hypot(x-VILLAGE[0],z-VILLAGE[1])<16: return ("Square",c(150,130,98),GROUND)
        return ("Grass",GRASS_J if noise(x//8*8,z//8*8)>0 else GRASS_K,GRASS)
    island=ground((-160,160,-196,196),height,look,cell=4)+sea()
    def top_at(x,z): return round((height(x,z) or 0)*2)/2
    harbour=[pier(34,0.9,-166)]

    # the fort: a palisade of stone with a gate in the south, four corner towers, a keep at the back
    fx,fz=FORT; wall_c=c(140,130,114); H=11; fort=[]; props=[]; deco=[]
    south,north=fz-FD/2,fz+FD/2
    for s in (-1,1):
        fort.append(part("FortWall",(2,H,FD),(fx+s*(FW/2-1),TOP+H/2,fz),wall_c,COBBLE))
        fort.append(part("FortWall",((FW-10)/2,H,2),(fx+s*(5+(FW-10)/4),TOP+H/2,south+1),wall_c,COBBLE))
        for k in range(9): fort.append(part("Merlon",(2,1.6,2.4),(fx+s*(FW/2-1),TOP+H+0.8,fz-FD/2+3+k*4.8),wall_c,COBBLE,props={"CastShadow":False}))
    fort.append(part("FortWall",(FW,H,2),(fx,TOP+H/2,north-1),wall_c,COBBLE))
    fort.append(part("GateBeam",(12,2.4,3),(fx,TOP+H-0.4,south+1),WOOD_DARK,WOOD))
    for s in (-1,1):
        fort.append(part("GuardWall",(3,40,FD+40),(fx+s*(FW/2+1.5),TOP+20,fz),wall_c,COBBLE,props=dict(WALL_PROPS)))   # nobody climbs over
    fort.append(dress("PirateFort",fx,TOP,fz))      # walls, gate and treasure room in one model; the gate looks south
    def tower_blocks(f):
        return [f.part("Tower",(9,16,9),(0,8,0),wall_c,COBBLE),f.part("Top",(11,2,11),(0,17,0),wall_c,COBBLE),f.part("Flagpole",(0.4,8,0.4),(0,22,0),WOOD_DARK,WOOD),
                f.part("Flag",(4,2.4,0.15),(2.2,24.6,0),c(30,30,34),FABRIC,props=GHOST)]
    for (sx,sz,face) in [(-1,-1,200),(1,-1,160),(-1,1,340),(1,1,20)]: props.append(prop("FortTower",fx+sx*(FW/2),TOP,fz+sz*(FD/2),180,tower_blocks))
    # the treasure room: a stone block in the north with a hole in its front, closed by the cracked wall
    rz=north-12; RW=22
    for s in (-1,1):
        fort.append(part("RoomWall",((RW-8)/2,H-1,2),(fx+s*(4+(RW-8)/4),TOP+(H-1)/2,rz),c(122,114,102),COBBLE))
        fort.append(part("RoomWall",(2,H-1,11),(fx+s*(RW/2-1),TOP+(H-1)/2,rz+5.5),c(122,114,102),COBBLE))
    fort.append(part("RoomRoof",(RW,1,13),(fx,TOP+H-0.5,rz+5.5),c(110,102,92),COBBLE)); fort.append(part("RoomLintel",(8,2.6,2),(fx,TOP+H-2.3,rz),c(122,114,102),COBBLE))
    cracked=[]
    for i in range(6):
        cracked.append(part(f"Crack{i+1}",(3.9,2.4,1.6),(fx-2+(i%2)*4,TOP+1.2+(i//2)*2.45,rz-0.3),c(168,148,118) if i%3 else c(150,132,106),ROCK,turn=rng.uniform(-3,3),children=[looks("WallStone")]))
    chests=[container("chest",f"Chest{i+1}",Frame(fx-6+i*6,TOP+0.5,rz+7,180)) for i in range(3)]
    deco+=[model("Gold",[part("GoldGlow",(3,0.8,3),(fx+dx,TOP+0.4,rz+9),c(255,200,60),NEON,GHOST,[light(16,0.8,c(255,200,90))] if dx==0 else None),dress("GoldPile",fx+dx,TOP+0.5,rz+9,dx*40)]) for dx in (-3,0,3)]
    # the gate itself: Safe with a keypad beside it (Body), a door that swings (Door, Hinge)
    gate=model("Safe",[part("Body",(1.6,2,0.8),(fx-7.4,TOP+4,south-0.6),c(70,72,80),METAL),
        part("Door",(10,9,0.8),(fx,TOP+4.5,south+1),c(96,68,44),PLANKS),part("Hinge",(0.2,9,0.2),(fx+5,TOP+4.5,south+1),c(255,80,80),props=HIDDEN),dress("FortGate",fx,TOP,south+1,180)])
    def cannon_blocks(f):
        return [f.part("Carriage",(2.6,1.8,4),(0,0.9,-0.6),WOOD_DARK,WOOD),cannon_barrel(f)]
    def cannon_barrel(f): return f.part("Barrel",(1.6,1.6,6),(0,2.4,0.8),c(54,54,60),METAL,tilt=-8)
    for (x,z,face) in [(-14,94,180),(14,94,180),(-17,112,270),(17,112,90)]: props.append(prop("PirateCannon",x,TOP,z,face,cannon_blocks))
    for (x,z,face) in [(-46,-118,200),(52,-110,150),(-40,56,160)]: props.append(prop("PirateCannon",x,top_at(x,z),z,face,cannon_blocks))

    # the village: huts round a square, notes with the code on four of them
    buildings=[]; notes=[]; boxes=[]
    for i,(x,z,turn) in enumerate([(-27,-4,90),(-28,26,90),(27,-2,-90),(28,26,-90),(-17,41,150),(20,42,-150)]):
        f=Frame(x,top_at(x,z),z,turn); plan_id="PirateHut"; w,d=PLANS[plan_id].w,PLANS[plan_id].d
        m,_=building(f"Hut{i+1}",plan_id,f,c(128,98,66) if i%2 else c(146,112,76),c(150,126,70),glow=0.4)
        buildings.append(m)
        notes.append(f.part(f"Note{i+1}",(2.4,1.8,0.2),(-w/2+2.8,4.4,-d/2+1.15),c(230,220,190),SMOOTH,turn=180,children=[looks("Note")]))   # on the back wall, inside
    y=VILLAGE_Y(top_at)
    deco+=[model("Fire",[cylinder("FirePit",0.8,2.6,(0,y+0.4,12),STONE,COBBLE),part("LanternGlow",(1.4,1.2,1.4),(0,y+1.4,12),c(255,150,70),NEON,GHOST,[light(34,1.3,c(255,160,80))]),dress("PirateFire",0,y,12,20)]),
           model("PirateFlag",[part("FlagPole",(0.5,16,0.5),(9,y+8,14),WOOD_DARK,WOOD),part("RedFlag",(5,3,0.15),(11.7,y+14,14),RED,FABRIC,props=GHOST),dress("PirateFlag",9,y,14)])]
    for (x,z,t) in [(-9,4,20),(9,22,-30),(-8,24,60)]: deco.append(model("Crate",[part("Crate",(2.4,2.2,2.4),(x,top_at(x,z)+1.1,z),c(150,118,74),WOOD,turn=t),dress("Crate",x,top_at(x,z),z,t)]))

    def tree_blocks(f):
        out=[f.part("Trunk",(1.8,15,1.8),(0,7.5,0),c(98,74,50),WOOD)]
        for (dx,y,dz,s) in [(0,16,0,9),(3,13.5,1,5),(-3,14.2,-1,5.4)]: out.append(f.part("Leaves",(s,3,s),(dx,y,dz),c(56,104,52),GRASS,props={"CanCollide":False,"CanQuery":False}))
        return out
    n=0
    while n<34:
        x,z=rng.uniform(-104,104),rng.uniform(-124,128)
        if math.hypot(x,z/1.25)/edge(x,z)>0.86 or path_dist(x,z,PATH)<9 or math.hypot(x-VILLAGE[0],z-VILLAGE[1])<VILLAGE[2]+8 or (abs(x)<FW/2+12 and z>70): continue
        if any(math.hypot(x-p[0],z-p[1])<11 for p in stage8.trees): continue
        stage8.trees.append((x,z)); n+=1; props.append(prop("PirateTree",x,top_at(x,z),z,rng.uniform(0,360),tree_blocks))
    for (x,z) in [(-24,-140),(30,-138),(-70,-104),(76,-84),(-100,-20),(104,0),(-88,70),(92,72)]: deco+=palm(x,top_at(x,z),z,rng)
    def skull_blocks(f):
        return [f.part("Rock",(8,6,7),(0,3,0),STONE,ROCK),f.part("Brow",(6.4,3,1.2),(0,5.2,3.6),STONE,ROCK)]+[f.part("Eye",(1.4,1.4,0.4),(s*1.6,4,3.7),c(120,255,150),NEON,props=GHOST) for s in (-1,1)]
    for (x,z,face) in [(40,-88,250),(-42,-50,70)]: props.append(prop("SkullStone",x,top_at(x,z),z,face,skull_blocks))

    areas=[hidden(f"Area{i+1}",(w,2,d),(x,top_at(x,z)+1,z)) for i,(x,z,w,d) in enumerate([(-34,-128,36,14),(38,-126,34,14),(-52,-78,26,20),(56,-52,24,24),(-64,8,20,30),(62,20,20,30)])]
    lanterns=[]
    for i,(x,z,dx,dz) in enumerate(along(PATH,24)):
        side=-1 if i%2==0 else 1; lx,lz=x-dz*5*side,z+dx*5*side
        lanterns.append(lantern(f"Lantern{i+1}",lx,top_at(lx,lz),lz,WARM,0.9))
    for (x,z) in [(-10,90),(10,90),(-20,120),(20,120)]: lanterns.append(lantern(f"Fort{x}_{z}",x,TOP,z,WARM))
    def spawns(points): return [(x,top_at(x,z)+1,z) for x,z in points]
    zones=[
        zone("Zone1",(23,6,-90),(40,14,16),spawns([(44,-66),(0,-60),(50,-100)])),
        zone("Zone2",(-22,6,-42),(44,14,16),spawns([(-50,-20),(6,-24),(-40,-70)])),
        zone("Zone3",(0,8,-2),(50,14,14),spawns([(-13,32),(13,32),(0,46)])),
        zone("Zone4",(fx,TOP+6,south+8),(44,12,10),[(x,TOP+1,z) for x,z in [(-16,102),(16,102),(-6,108),(8,106)]]),
    ]
    search=[folder("Map",[folder("Areas",areas),spawn_model(spawns([(-20,-100),(-50,-30),(50,-30)]))]),
            folder("Gate",[gate,folder("CodeSpots",notes),spawn_model(spawns([(-24,66),(24,66)]))]),
            folder("Wall",[folder("Debris",cracked)]),folder("Treasure",[folder("Containers",chests)])]
    write("Stage8",[
        model("Island",island),model("Harbor",harbour),boat(9,-1.6,-174),model("Buildings",buildings),model("Fort",fort),
        folder("Props",props),model("Decor",deco),model("Lanterns",lanterns),model("Zones",zones),
        folder("Search",search),hidden("StartSpawn",(6,1,6),(0,2.5,-156),turn=180),
    ])
stage8.trees=[]
def VILLAGE_Y(top_at): return top_at(0,12)

# ---------------------------------------------------------------------------------------------
# Stage 9: Kwallenlagune. Seven islets in a ring round a lagoon that is under power
# (Map.ElectricWater), joined by jetties; the radio stands on the islet in the middle.
#   step Fish      reel up three radio parts from the jetties
#   step Antennas  switch on the antennas on three islets
#   step Radio     tune the radio in the middle
#   step Message   hold out there until the message is complete

def stage9():
    rng=random.Random(99)
    TOP=1.8; BED=-2.2; WATER=-0.4; C=(0,10); R=74
    ISLES={"S":(0,-88,22),"SW":(-62,-44,17),"W":(-80,18,19),"NW":(-48,76,18),"N":(6,92,20),"NE":(60,62,18),"E":(80,2,19),"SE":(56,-54,16),"Mid":(0,10,17)}
    JETTIES=[("S","SW"),("SW","W"),("W","NW"),("NW","N"),("N","NE"),("NE","E"),("E","SE"),("SE","S"),("N","Mid"),("W","Mid")]
    def isle(x,z): return min(disc(x,z,ix,iz,r,1.4) for ix,iz,r in ISLES.values())
    def height(x,z):
        d=isle(x,z)
        if d<0: return TOP+(0.5 if d<-6 and noise(x,z)>0.8 else 0)
        if d<8: return max(BED,TOP-0.6-d*0.5)
        return BED
    def look(top,x,z):
        if top<-0.8: return ("LagoonBed",c(40,96,104),SAND)
        if isle(x,z)>-3: return ("Sand",SAND_C if top>1 else SAND_WET,SAND)
        return ("Moss",c(64,120,104) if noise(x//4*4,z//4*4)>0 else c(78,134,112),GRASS)
    land=ground((-124,124,-150,140),height,look,cell=2)
    land+=[part("SeaBedFar",(900,2,900),(0,BED-1.4,0),c(20,70,84),SAND,{"CanQuery":False}),
           part("WaterTop",(900,0.4,900),(0,WATER-0.3,0),c(40,150,160),GLASS,dict(GHOST,Transparency=0.4))]
    # the powered water: strips that fill the ring of islets
    strips=[]
    for i in range(9):
        z0=C[1]-R+i*2*R/9; zc=z0+R/9; half=math.sqrt(max(0,R*R-(zc-C[1])**2))
        strips.append(part("Electric",(half*2,1.6,2*R/9),(C[0],WATER-0.8,zc),c(70,220,210),GLASS,dict(GHOST,Transparency=0.45)))
    walls=[wall("Wall",(2,60,300),(s*112,25,-5)) for s in (-1,1)]+[wall("Wall",(228,60,2),(0,25,z)) for z in (-140,128)]
    def top_at(x,z): return round(height(x,z)*2)/2

    deck=[]; ends=[]
    for a,b in JETTIES:
        (ax,az,ar),(bx,bz,br)=ISLES[a],ISLES[b]; l=math.hypot(bx-ax,bz-az); ux,uz=(bx-ax)/l,(bz-az)/l
        s,e=ar-4,l-br+4; mx,mz=ax+ux*(s+e)/2,az+uz*(s+e)/2; t=math.degrees(math.atan2(ux,uz))
        walk=[part("Jetty",(5,0.6,e-s),(mx,TOP+0.1,mz),WOOD_C,PLANKS,turn=t)]+walkway(Frame(mx,0,mz,t),5,e-s,TOP+0.4)
        walk+=boards(Frame(mx,0,mz,t),5,e-s,TOP+0.4,WOOD_C,random.Random(int(mx*3+mz)))
        d=s+3
        while d<e:
            for k in (-2.3,2.3): walk.append(part("Pile",(0.7,5.4,0.7),(ax+ux*d-uz*k,TOP-2,az+uz*d+ux*k),WOOD_DARK,WOOD,props={"CastShadow":False})); walk.append(part("PostHead",(0.9,0.5+0.4*(int(d)%2),0.9),(ax+ux*d-uz*k,TOP+0.8,az+uz*d+ux*k),shade(WOOD_DARK,1.2),WOOD,GHOST,turn=t))
            d+=9
        deck.append(model("Walk",walk))
        # a small lamp on a post on both sides, so you see the jetty from afar
        for q,k in ((s+4,-2.3),(e-4,2.3)):
            px,pz=ax+ux*q-uz*k,az+uz*q+ux*k
            deck+=[model("Lamp",[dress("JettyLamp",px,TOP,pz,t),part("Post",(0.5,3,0.5),(px,TOP+1.8,pz),WOOD_DARK,WOOD),part("LanternGlow",(0.8,0.8,0.8),(px,TOP+3.6,pz),c(255,214,130),NEON,GHOST,[light(16,0.8,c(255,214,130))])])]
        # a fishing platform half way, on the lagoon side
        if "Mid" not in (a,b) and (a,b) not in (("SE","S"),("NW","N")):
            side=1 if (C[0]-mx)*(-uz)+(C[1]-mz)*ux>0 else -1; nx,nz=-uz*side,ux*side
            deck.append(model("Platform",[part("Platform",(7,0.6,7),(mx+nx*5.6,TOP+0.1,mz+nz*5.6),WOOD_C,PLANKS,turn=t),dress("WalkDeck",mx+nx*5.6,TOP-0.32,mz+nz*5.6,t,(7/9,1,7/9))]+boards(Frame(mx+nx*5.6,0,mz+nz*5.6,t+90),7,6,TOP+0.4,WOOD_C,random.Random(int(mx))))); ends.append((mx,mz,nx,nz,t))
    spots=[]; deco=[]; props=[]
    for i,(mx,mz,nx,nz,t) in enumerate(ends):
        spots.append(part(f"Spot{i+1}",(1,1,1),(mx+nx*10.5,WATER+0.5,mz+nz*10.5),RED,PLASTIC,props=GHOST,children=[looks("Bobber")]))
        deco+=[model("Rod",[dress("FishingRod",mx+nx*7.5,TOP+0.45,mz+nz*7.5,math.degrees(math.atan2(nx,nz))),part("Rod",(0.25,0.25,6),(mx+nx*7.5,TOP+2.6,mz+nz*7.5),c(150,110,70),WOOD,props=GHOST,turn=math.degrees(math.atan2(nx,nz)),tilt=-28)]),
               part("Bucket",(1.4,1.4,1.4),(mx+nx*5+ny_(nx,nz)[0]*2,TOP+1.1,mz+nz*5+ny_(nx,nz)[1]*2),c(90,110,120),METAL,children=[looks("Bucket")])]
    # antennas with their switches
    def antenna_blocks(f):
        m=c(150,154,160); out=[f.part("Mast",(1,20,1),(0,10,0),m,METAL),f.part("Foot",(4,1,4),(0,0.5,0),STONE,CONCRETE)]
        for k in range(3): out.append(f.part("Bar",(7-k*1.6,0.35,0.35),(0,12+k*3,0),m,METAL,props=GHOST))
        return out+[f.part("Box",(2,3,1.2),(0,2.5,1.2),c(80,90,96),METAL)]
    switches=[]
    for i,n in enumerate(("SW","NE","E")):
        x,z,_=ISLES[n]; face=math.degrees(math.atan2(C[0]-x,C[1]-z)); f=Frame(x,top_at(x,z),z,face)
        props.append(prop("AntennaMast",x,top_at(x,z),z,face,antenna_blocks))
        switches.append(f.part(f"Switch{i+1}",(1,1.4,0.4),(0,3,2.0),c(200,60,50),NEON,children=[looks("Switch")]))
    # the radio shack in the middle: a table under a roof
    m=Frame(C[0],TOP,C[1]+3,180)
    def shack_blocks(f):
        out=[f.part("Post",(0.8,8,0.8),(a*5,4,b*3.6),WOOD_DARK,WOOD) for a in (-1,1) for b in (-1,1)]
        return out+[f.part("Roof",(13,0.8,10),(0,8.4,0),c(70,110,112),PLANKS,tilt=6),f.part("Back",(10,5,0.6),(0,2.5,-3.6),WOOD_C,PLANKS),f.part("Table",(6,0.5,2.6),(0,2.7,-2),WOOD_C,WOOD),
                    f.part("LanternGlow",(0.9,0.9,0.9),(3.6,7,0),WARM,NEON,props=GHOST,children=[light(24,1.1,WARM)])]
    props.append(prop("RadioShack",C[0],TOP,C[1]+3,180,shack_blocks))
    radio=model("Radio",[m.part("Body",(2.6,1.6,1.3),(0,3.75,-2),c(60,74,70),METAL,children=[looks("Radio")]),m.part("Dial",(0.6,0.6,0.15),(0.6,3.8,-1.3),c(230,200,120),NEON,props=GHOST)])
    def coral_blocks(f):
        col=c(240,120,190); return [f.part("Stem",(1,4,1),(0,2,0),col,NEON,props=dict(GHOST),children=[light(14,0.7,col)]),f.part("Arm",(0.7,3,0.7),(1.2,2.6,0),col,NEON,props=GHOST,roll=-40),f.part("Arm",(0.7,2.4,0.7),(-1,2.8,0.4),col,NEON,props=GHOST,roll=38)]
    for i in range(26):
        a=rng.uniform(0,2*math.pi); r=rng.uniform(26,100); x,z=C[0]+math.cos(a)*r,C[1]+math.sin(a)*r
        if isle(x,z)>4 and z>-125: props.append(prop("GlowCoral",x,BED,z,rng.uniform(0,360),coral_blocks))
    def hut_blocks(f):
        h,_=house("Hut",f,11,9,c(120,140,132),c(60,100,104),h=8,lamp=False); return h["Children"]
    for n,dx,dz in (("W",-6,4),("N",6,6),("S",-10,0)):
        x,z,_=ISLES[n]; x+=dx; z+=dz; props.append(prop("LagoonHut",x,TOP-0.3,z,math.degrees(math.atan2(C[0]-x,C[1]-z)),hut_blocks))
    for (n,dx,dz) in [("SE",4,4),("NW",-5,3),("S",12,6),("N",-8,8),("E",9,8)]: deco+=palm(ISLES[n][0]+dx,TOP,ISLES[n][1]+dz,rng)
    harbour=[pier(30,0.9,-116)]
    lanterns=[lantern(f"Lantern{i+1}",x,top_at(x,z),z,c(150,255,230) if i%2 else c(240,150,220)) for i,(x,z) in enumerate([(6,-98),(8,-74),(-54,-36),(-70,26),(-40,68),(14,82),(52,54),(70,-6),(48,-48),(-8,2),(9,18)])]
    def spawns(points): return [(x,top_at(x,z)+1,z) for x,z in points]
    zones=[
        zone("Zone1",(0,6,-66),(150,14,12),spawns([(-58,-40),(54,-50),(0,-30)])),
        zone("Zone2",(-70,6,-14),(60,14,14),spawns([(-80,24),(-40,0),(-48,70)])),
        zone("Zone3",(70,6,-22),(60,14,14),spawns([(80,8),(40,10),(58,60)])),
        zone("Zone4",(4,6,72),(150,14,12),spawns([(6,98),(-20,50),(30,46),(-48,82)])),
    ]
    search=[folder("Fish",[folder("Spots",spots),spawn_model(spawns([(-30,-30),(30,-30),(30,50),(-30,50)]))]),
            folder("Antennas",[folder("Switches",switches),spawn_model(spawns([(0,40),(-40,10),(40,10)]))]),
            folder("Radio",[radio]),
            folder("Message",[hidden("Zone",(34,16,34),(C[0],TOP+7,C[1])),spawn_model(spawns([(-34,-10),(34,-10),(30,44),(-30,44),(0,-32)]))])]
    write("Stage9",[
        model("Lagoon",land),folder("ElectricWater",strips),model("Walls",walls),model("Harbor",harbour),model("Jetties",deck),boat(9,-0.6,-122),
        folder("Props",props),model("Decor",deco),model("Lanterns",lanterns),model("Zones",zones),
        folder("Search",search),hidden("StartSpawn",(6,1,6),(0,2.5,-108),turn=180),
    ])
def ny_(nx,nz): return (-nz,nx)

# ---------------------------------------------------------------------------------------------
# Stage 10: Vervallen havenstad. A quay, streets with houses and shops, a square. A stair on the
# square goes down into the sewer; its hall is as high as the pumping station above it (the boss is
# 40 tall). Enemies find their way with Map.Nav.
#   step Key    search the houses and shops (a letter and a crowbar)
#   step Grate  pick the lock of the sewer gate on the square
#   step Boss   defeat De Rioolreus in the hall (Zone4)

# What stands in the streets of stage 10 (assets/blender/story_map_shapes_j.py): model, x, z, facing, and the
# half width and depth and the height of its collision block (0 = you walk through or over it).
TOWN_THINGS=[
    # the market on the square, and the captain who fell
    ("StallRed",-14.5,-21.5,0,(4,2.3,7)),("StallBlue",9.5,-21.5,0,(4,2.3,7)),("StallBroken",33.4,20.5,270,(4,2.4,2)),("HandCart",-12.5,-30,25,(2.6,1,3)),("FallenStatue",27,-17.5,180,(2.4,2.4,5.5)),
    # the tram beside its rails
    ("TownTram",61,-66,3,(13,3.2,10)),
    # wrecks and rubble
    ("TownVan",-86,-36,8,(2.6,5,6)),("TownVan",30.6,50,184,(2.6,5,6)),("TownVan",30,-104,70,(2.6,5,6)),("BurntCar",85.6,-20,172,(2.6,4.5,4)),("BurntCar",-85.8,-9,170,(2.6,4.5,4)),("BurntCar",-76,-108,40,(2.6,4.5,4)),
    ("TownRubble",-72,-50,20,(3,2.4,1.5)),("TownRubble",86,-52,60,(3,2.4,1.5)),("TownRubble",33,58,110,(3,2.4,1.5)),("TownRubble",-86.4,4,200,(3,2.4,1.5)),("TownRubble",72,-112,0,(3,2.4,1.5)),
    ("TownBarrier",-24,68,180,(3.4,0.8,3.6)),("TownBarrier",24,68,180,(3.4,0.8,3.6)),("TownBarrier",15.5,-51.4,10,(3.4,0.8,3.6)),("TownBarrier",-86,-50,60,(3.4,0.8,3.6)),
    # trees between the houses
    ("TownTree",-53,-53,0,(0.6,0.6,8)),("TownTree",33.6,-50.4,70,(0.6,0.6,8)),("TownTreeDry",53,-53,30,(0.6,0.6,8)),("TownTreeDry",-40,-66.8,120,(0.6,0.6,8)),("TownTree",38,-66.6,200,(0.6,0.6,8)),
    ("TownTreeDry",-86.4,-20,0,(0.6,0.6,8)),("TownTree",86.2,-37,50,(0.6,0.6,8)),("TownTree",-54,-7.6,0,(0.6,0.6,8)),("TownTreeDry",54,5.2,90,(0.6,0.6,8)),("TownTree",-33.6,26,40,(0.6,0.6,8)),
    ("TownTree",-26,-108,10,(0.6,0.6,8)),("TownTreeDry",48,-108,80,(0.6,0.6,8)),
    # the quay
    ("QuayCrane",-46,-114,180,(3.4,3.4,9)),("FishCrates",-30,-118.4,10,(3,1.5,2.5)),("FishCrates",20,-118.6,-15,(3,1.5,2.5)),("FishCrates",-69,-119,100,(3,1.5,2.5)),("FishCrates",50,-119,170,(3,1.5,2.5)),
]

def street_things(props,deco,top,road):
    for name,x,z,face,(w,d,h) in TOWN_THINGS:
        y=top if road(x,z)<0 or (abs(x)<32 and -24<z<12) else top+0.5
        def blocks(f,size=(w*2,h,d*2)): return [f.part("Block",size,(0,size[1]/2,0),c(110,100,92),WOOD)]
        props.append(prop(name,x,y,z,face%360,blocks))
    for n in range(15):                                          # the rails of the tram, up to where it left them
        x=-72+n*8
        if not -8<x<8: deco.append(model("Rails",[part("Rail",(8,0.1,0.4),(x,top+0.05,-58+s*2.1),c(90,92,98),METAL,props=GHOST) for s in (-1,1)]+[dress("TramRails",x,top,-58)]))
    # over the streets: washing lines and cables with lamps, from wall to wall (x, z, turn, height, length)
    for name,x,z,turn,y,length in [("LampLine",0,-109,0,13,19),("WashLine",0,-90,0,13,19),("LampLine",0,-70,0,13,19),("WashLine",-46,-60,90,13,21),("LampLine",24,-60,90,14,21),("WashLine",61,-6,90,12,19),
                                   ("LampLine",-62,-1,90,12,19),("WashLine",0,30,0,11,0)]:
        if length: deco.append(model("Line",[part("Cable",(length if turn==0 else 0.15,0.15,0.15 if turn==0 else length),(x,top+y+1.8,z),c(60,56,50),WOOD,props=GHOST),dress(name,x,top+y,z,turn,scale=(length/16,1,1))]))
    puddles=random.Random(12); n=0
    while n<16:                                                   # puddles in the hollows of the road
        x,z=puddles.uniform(-82,82),puddles.uniform(-116,56)
        if road(x,z)>-3 or (abs(x)<34 and -26<z<44): continue
        n+=1; deco.append(model("Puddle",[part("Water",(4,0.06,3),(x,top+0.04,z),c(70,90,110),GLASS,props=dict(GHOST,Transparency=0.4)),dress("TownPuddle",x,top,z,puddles.uniform(0,360))]))
    deco.append(model("SunkBoat",[part("Hull",(12,3,4),(34,-1,-140),c(70,110,150),WOOD,tilt=0),dress("SunkBoat",34,-3.2,-140,190)]))
    deco.append(model("SunkBoat",[part("Hull",(12,3,4),(-24,-1.4,-146),c(70,110,150),WOOD),dress("SunkBoat",-24,-3.8,-146,25)]))

def sewer_things(LOW,ramp_y):
    """Stage 10: brick arcades with walkways (12 high) round the hall, two stairs, pipes, pumps, the water
    wheel and Map.Flow: hidden parts that tell story/client/SewerFlowController what moves where. The hall
    is x -34..34, z 78..136; the slime channels are at x 15..21 on both sides. Set StoryMapK."""
    out=[]; flow=[]; IRON=c(72,78,88); BR=c(120,74,58); FENCE={"CanQuery":False}
    def thing(kind,f,blocks,scale=None): out.append(model(kind,blocks+[dress(kind,f.x,f.y,f.z,f.turn,scale)]))
    def bay(kind,x,z,face,width):
        f=Frame(x,LOW,z,face); h=width/2; b=[]
        for s in (-1,1): b.append(f.part("Pillar",(1.6,11,5.5),(s*(h-0.8),5.5,-0.25),BR,BRICK))
        b+=[f.part("Lintel",(width-3.2,1.5,5.5),(0,10.25,-0.25),BR,BRICK),f.part("Deck",(width,1,6),(0,11.5,0),IRON,METAL)]
        left=-h if kind!="ArcadeBayLeft" else -h+6; right=h if kind!="ArcadeBayRight" else h-6
        b.append(f.part("Railing",(right-left,3,0.5),((left+right)/2,13.5,2.75),IRON,METAL,props=FENCE))
        thing(kind,f,b,(width/15,1,1))
    for s in (-1,1):
        face=90 if s<0 else 270
        bay("ArcadeBay",s*31,114.25,face,14.5); bay("ArcadeBayLeft" if s<0 else "ArcadeBayRight",s*31,128.75,face,14.5)
        f=Frame(s*31,LOW,97,face); slope=math.degrees(math.atan2(12,20)); run=math.hypot(12,20)
        thing("SewerStair" if s>0 else "SewerStairLeft",f,[f.part("Steps",(run,0.6,5),(s*0.15,5.75,0),IRON,METAL,roll=s*slope),f.part("Railing",(run-3,3,0.5),(s*0.4,8.1,2.25),IRON,METAL,props=FENCE,roll=s*slope)])
    for x in (-21,-7,7,21): bay("ArcadeBay",x,133,180,14)
    def mouth(x,z,face):
        f=Frame(x,LOW,z,face); thing("SlimeOutlet",f,[f.part("Pipe",(7,7,1.6),(0,4.5,0),c(92,104,84),METAL),f.part("Slime",(4,2.2,0.6),(0,1.2,1.6),c(84,118,44),PLASTIC,props=GHOST,children=[light(13,0.5,c(170,210,110))])])
        flow.append(hidden("Fall",(3,3,0.6),f.at(0,1.2,2.9),face))
    for s in (-1,1):
        face=90 if s<0 else 270
        mouth(s*19.5,135,180); mouth(s*33,128.75,face)
        f=Frame(s*25,LOW,128.75,face); thing("SlimeGutter",f,[f.part("Gutter",(4.5,0.5,8),(0,0.25,0),c(120,116,106),COBBLE,props=GHOST)],(1,1,0.8))
        flow.append(hidden("Stream",(3,0.2,8.5),f.at(0,0.55,0),face))
        def dark(w,h): return lambda f: [f.part("Bars",(w-1,h-1,0.4),(0,(h-1)/2,0),c(26,30,30),METAL)]
        f=Frame(s*7,LOW,135.5,180); thing("BarTunnel",f,dark(10,9)(f))
        f=Frame(s*18,LOW,78.5,0); thing("BarTunnelLow",f,dark(9,8)(f))
        f=Frame(s*33.5,LOW,114.25,face)
        if s<0: thing("BarTunnel",f,dark(10,9)(f))
        else: f=Frame(31.5,LOW,114.25,face); thing("SewerPump",f,[f.part("Pump",(8,7,4),(0,3.5,0),c(74,104,76),METAL)])
        f=Frame(s*25.2,LOW,80.2,0); thing("SewerPump",f,[f.part("Pump",(8,7,4),(0,3.5,0),c(74,104,76),METAL)])
        for n,(x,z,t) in enumerate([(s*33,110.5,face),(s*33,118,face),(s*33,125.5,face),(s*14,135,180),(s*4.5,135,180)]):
            f=Frame(x,LOW+12,z,t); thing("RiserValve" if (n+(s>0))%2 else "RiserPipe",f,[f.part("Pipe",(2,10,1.6),(0,5,-0.2),c(92,104,84),METAL)])
        flow.append(hidden("Stream",(6,0.2,58),(s*18,LOW-0.1,107),180)); flow.append(hidden("Barrels",(4,0.2,58),(s*18,LOW-0.1,107),180))
        for z in (111,117,126): flow.append(hidden("Drip",(0.5,11,0.5),(s*27.5,LOW+5.5,z)))
        for x in (11,24): flow.append(hidden("Drip",(0.5,11,0.5),(s*x,LOW+5.5,129.5)))
        flow.append(hidden("Rats",(1,0.2,20),(s*26.8,LOW,107),0 if s>0 else 180)); flow.append(hidden("Rats",(1,0.2,24),(s*12,LOW,118),180 if s>0 else 0))
        f=Frame(s*12,LOW,80.2,0); thing("SewerJunk",f,[f.part("Drums",(4.6,3,3),(0,1.5,0),c(170,140,50),METAL)])
        f=Frame(s*28,LOW+6.6,107.9,90 if s<0 else 270); thing("SignDanger",f,[f.part("Board",(2.6,2.6,0.3),(0,1.4,0.15),c(196,156,60),METAL,props=GHOST)])
    # the wheel stands in the left channel and turns with the slime
    f=Frame(-18,LOW,88,180); thing("WheelFrame",f,[f.part("Leg",(1,7.5,4),(a*3,3.75,0),WOOD_DARK,WOOD) for a in (-1,1)]+[f.part("Guard",(4,13,13),(0,7,0),c(255,80,80),props={"Transparency":1})])
    flow.append(hidden("Wheel",(4,15,15),(-18,LOW+7,88),180))
    # the way in (below the street the tunnel is 8 wide): ribs, a pipe along the wall, signs, rats
    f=Frame(0,LOW,78,0); thing("HallGate",f,[f.part("Lintel",(16,7,1.5),(0,18.5,0),BR,BRICK)])
    for z in (54,66):
        f=Frame(0,ramp_y(z)-0.4,z,0); thing("TunnelRib",f,[f.part("Rib",(0.8,9,1.5),(a*3.7,4.5,0),BR,BRICK) for a in (-1,1)]+[f.part("Rib",(8,1.5,1.5),(0,11.2,0),BR,BRICK)],(0.8,1,1))
    for z in (22,30,38,46,54,62):
        f=Frame(4,ramp_y(z)+3,z,0); thing("SlopePipe",f,[f.part("Pipe",(1,1,8.6),(0,2,0),c(92,104,84),METAL,props=GHOST,tilt=26.57)])
    f=Frame(-5,ramp_y(35)+5,35,90); thing("SignSlime",f,[f.part("Board",(8,4,0.4),(0,2,0.2),c(214,204,176),METAL,props=GHOST)])
    f=Frame(-4,ramp_y(54)+5.6,56.8,90); thing("SignDanger",f,[f.part("Board",(2.6,2.6,0.3),(0,1.4,0.15),c(196,156,60),METAL,props=GHOST)])
    flow.append(part("Rats",(1,0.2,44),(-3.9,ramp_y(44)+0.1,44),c(255,80,80),props=HIDDEN,tilt=26.57))
    for z in (47,58): flow.append(hidden("Drip",(0.5,8,0.5),(1.5,ramp_y(z)+4,z)))
    return out,flow

def stage10():
    rng=random.Random(1010)
    TOP=2; LOW=-26; CEIL=-4; ROOF=20
    HOLE=(-5,5,14,42); RAMP=(14,70); HALL=(-34,34,78,136); UNDER=(-46,46,8,146)
    ROADS=[((0,-120),(0,14),7),((-78,-58),(78,-58),6),((-78,0),(-24,0),6),((24,0),(78,0),6),((-78,-58),(-78,0),6),((78,-58),(78,0),6),((-24,0),(-24,62),5),((24,0),(24,62),5)]
    SQUARE=(-32,32,-24,12)
    ASPHALT=c(74,76,82); PAVE=c(128,124,120); SQ=c(146,134,120)
    def road(x,z): return min(seg_dist(x,z,a,b)-w for a,b,w in ROADS)
    def in_rect(x,z,r,m=0): return r[0]-m<=x<=r[1]+m and r[2]-m<=z<=r[3]+m
    def ramp_y(z): return TOP-(z-RAMP[0])*0.5
    def city_h(x,z):
        if abs(x)>112 or z>152 or z<-124: return None
        if in_rect(x,z,HOLE) or in_rect(x,z,HALL): return None
        if in_rect(x,z,SQUARE): return TOP
        return TOP if road(x,z)<0 else TOP+0.5
    def city_look(top,x,z):
        if in_rect(x,z,SQUARE): return ("Square",SQ if (int(x//4)+int(z//4))%2 else c(132,120,108),COBBLE)
        if road(x,z)<0: return ("Road",ASPHALT if noise(x//8*8,z//8*8)>-0.8 else c(62,64,70),CONCRETE)
        return ("Pavement",PAVE,CONCRETE)
    def city_bottom(x,z): return CEIL if in_rect(x,z,UNDER) else -10
    def sewer_open(x,z): return (abs(x)<5 and RAMP[0]<=z<=RAMP[1]) or (abs(x)<8 and RAMP[1]<=z<=80) or in_rect(x,z,HALL)
    def channel(x,z): return in_rect(x,z,HALL) and (15<abs(x)<21)
    def sewer_h(x,z):
        if not in_rect(x,z,UNDER): return None
        if not sewer_open(x,z): return CEIL
        if z<RAMP[1]: return ramp_y(z)
        return LOW-1.5 if channel(x,z) else LOW
    def sewer_look(top,x,z):
        if top==CEIL: return ("SewerWall",c(92,86,74),BRICK)
        if top<LOW: return ("Channel",c(60,74,50),CONCRETE)
        return ("SewerFloor",c(104,100,90) if (int(x//4)+int(z//4))%2 else c(94,90,82),COBBLE)
    city=ground((-112,112,-124,152),city_h,city_look,cell=2,bottom=city_bottom)+sea(hole=(-46,46,8,146))
    sewer=ground(UNDER,sewer_h,sewer_look,cell=2,bottom=-32)
    # the pumping station: brick walls round the hall up to the roof, high windows
    x0,x1,z0,z1=HALL; brick=c(120,76,62)
    station=[]
    for s in (-1,1):
        x=x1+1 if s>0 else x0-1
        station.append(part("StationWall",(2,ROOF-CEIL,z1-z0+4),(x,(ROOF+CEIL)/2,(z0+z1)/2),brick,BRICK))
        for k in range(5): station.append(part("Window",(2.3,7,4),(x,ROOF-7,z0+8+k*10.5),c(255,196,110),NEON,props=dict(GHOST)))
        for k in range(6): station.append(part("Buttress",(1.6,ROOF-TOP,2),(x+s*1.6,(ROOF+TOP)/2,z0+2+k*10.8),c(104,64,54),BRICK))
    station.append(part("StationWall",(x1-x0,ROOF-CEIL,2),(0,(ROOF+CEIL)/2,z1+1),brick,BRICK))
    station.append(part("StationWall",(x1-x0,ROOF-CEIL,2),(0,(ROOF+CEIL)/2,z0-1),brick,BRICK))
    station.append(part("StationRoof",(x1-x0+6,2,z1-z0+6),(0,ROOF+1,(z0+z1)/2),c(70,72,80),SLATE))
    station+=[part("Chimney",(5,16,5),(x1-6,ROOF+9,z1-8),c(104,64,54),BRICK),
              part("StationSign",(24,4,0.5),(0,13,z0-2.3),c(60,62,70),METAL,children=[sign_text("STADSGEMAAL",40),light(26,0.6,WARM)]),
              part("StationDoor",(9,9,0.6),(0,TOP+4.5,z0-2.3),c(66,72,80),METAL)]
    station.append(dress("PumpStation",0,CEIL,(z0+z1)/2,180))
    # the stair on the square: a wall round the hole, a gate in front (the lock step)
    hx0,hx1,hz0,hz1=HOLE; deco=[]; rim=[]
    for s in (-1,1):
        rim.append(part("HoleWall",(1,4,hz1-hz0),(s*(hx1+0.5),TOP+2,(hz0+hz1)/2),c(100,98,96),COBBLE))
        rim.append(part("GatePost",(1.6,10,1.6),(s*(hx1+0.6),TOP+5,hz0),c(88,86,84),COBBLE))
        deco.append(wall("Wall",(1,16,hz1-hz0),(s*(hx1+0.5),TOP+8,(hz0+hz1)/2)))
    rim+=[part("HoleWall",(12,4,1),(0,TOP+2,hz1+0.5),c(100,98,96),COBBLE),part("GateTop",(13,1.6,1.6),(0,TOP+10.6,hz0),c(88,86,84),COBBLE,children=[sign_text("RIOOL")])]
    deco+=[wall("Wall",(12,16,1),(0,TOP+8,hz1+0.5)),model("SewerGate",rim+[dress("SewerGate",0,TOP,hz0,180)])]
    f=Frame(0,TOP,hz0,180)
    grate=model("Grate",[f.part("Door",(10,9.6,0.5),(0,4.8,0),c(62,66,72),METAL,props={"Transparency":0.25}),f.part("Lock",(1.2,1.4,0.8),(-3.4,4,0.6),RUST,METAL),f.part("Hinge",(0.2,9.6,0.2),(5,4.8,0),c(255,80,80),props=HIDDEN),dressed("SewerGrate",f)])
    # things in the sewer
    props=[]; lanterns=[]
    def wall_lamp(name,x,y,z,face,bright,rng):
        f=Frame(x,y,z,face)
        return model(name,[part("LanternGlow",(0.8,0.8,0.8),f.at(0,0.75,1),WARM,NEON,GHOST,[light(rng,bright,WARM)]),dressed("WallLamp",f)])
    sewer_deco,flow=sewer_things(LOW,ramp_y); deco+=sewer_deco
    for i,(x,y,z,face) in enumerate([(-10.5,10,78,0),(10.5,10,78,0),(-28,8,121.5,90),(28,8,121.5,270),(-14,8.5,130,180),(14,8.5,130,180),(-34,17,97,90),(34,17,97,270)]):
        lanterns.append(wall_lamp(f"Sewer{i+1}",x,LOW+y,z,face,1.1,26))
    lanterns+=[wall_lamp(f"Stair{i+1}",-5 if z<40 else -4,ramp_y(z)+6.2,z,90,0.9,20) for i,z in enumerate((26,46,62))]
    deco.append(part("Beacon",(1,1,1),(0,LOW+9,129.6),RED,NEON,GHOST,[light(16,0.7,RED)]))
    slime=[part("SlimeWater",(6,1.3,z1-z0),(s*18,LOW-0.75,(z0+z1)/2),c(84,118,44),GLASS,dict(GHOST,Transparency=0.15)) for s in (-1,1)]

    # houses you can walk into, along the streets; the rest of the blocks are tall fronts
    buildings=[]; boxes=[]
    homes=[("Winkel","TownShop",(-15.5,-100),90,[("drawer",-1,-4.3,0),("crate",2.2,-3.9,0)]),("Apotheek","TownPharmacy",(15.5,-100),-90,[("cupboard",-4,-4.2,0),("drawer",4.4,-4.3,0)]),
           ("Huis1","TownHomeA",(-15.5,-80),90,[("cupboard",1.4,-4.2,0)]),("Huis2","TownHomeB",(15.5,-79),-90,[("chest",0.4,-4.0,0)]),
           ("Postkantoor","TownPost",(-43,-43),180,[("cupboard",2,-5.2,0)]),("Huis3","TownHomeRuin",(43,-44),180,[("barrel",-3,-3.9,0)]),
           ("Bakker","TownBakery",(-45.5,15.5),180,[("cupboard",2.6,-5.2,0)]),("Huis4","TownHomeD",(46,14.5),180,[("chest",3.6,-4.0,0)])]
    doors={}
    for i,(name,plan_id,(x,z),turn,inside) in enumerate(homes):
        f=Frame(x,TOP+0.5,z,turn); p=PLANS[plan_id]; door=p.doors[0][1]
        m,b=building(name,plan_id,f,[c(150,120,104),c(122,134,142),c(158,150,128),c(134,110,120)][i%4],[ROOF_C,ROOF_B,c(84,84,92)][i%3],containers=inside,prefix="",glow=0.4)
        doors[name]=[f.at(lx,0,lz) for lx,lz in [(door,p.d/2+3),p.rooms[0],p.rooms[1]]]      # for Map.Nav: outside the door, inside it, the room
        buildings.append(m)
        for k,box in enumerate(b): box["Name"]=box["Name"]+name
        boxes+=b
    def front_blocks(h,col):
        def blocks(f):
            out=[f.part("House",(14,h,11),(0,h/2,0),col,BRICK),f.part("Roof",(15,1.4,12),(0,h+0.7,0),c(66,64,70),SLATE),f.part("Door",(3.4,6.4,0.4),(-3,3.2,5.6),WOOD_DARK,PLANKS)]
            for fl in range(int((h-3)//7)):
                for k,lx in enumerate((-4,0.6,4.6)):
                    if fl==0 and k==0: continue
                    lit=(fl*3+k+int(h))%4==0
                    out.append(f.part("Window",(2.6,3.2,0.3),(lx,5+fl*7,5.55),c(255,205,120) if lit else c(48,56,70),NEON if lit else GLASS,props=GHOST))
            return out
        return blocks
    # one model per height, so the voxel models fit (TownHouseA = 16 high, TownHouseB = 23)
    fronts=[(-96,-44,270),(-96,-28,270),(-96,-12,270),(96,-44,90),(96,-28,90),(96,-12,90),(-62,-76,0),(-46,-76,0),(-30,-76,0),(30,-76,0),(46,-76,0),(62,-76,0),
            (-24,-44,180),(-62,-44,180),(24,-44,180),(62,-44,180),(-62,-16,0),(-46,-16,0),(46,-16,0),(62,-16,0),(-64,14,180),(64,14,180),(-40,34,90),(-40,50,90),(40,34,270),(40,50,270),
            (-36,-89,180),(-52,-89,180),(-68,-89,180),(36,-89,180),(52,-89,180),(68,-89,180)]
    # what each of them looks like (story_map_shapes_b.py and _j.py): never two of a kind side by side
    kinds="Hoist Steps Burnt Steps Ruin Hotel Steps B Hoist Fish A Steps Hotel Ruin Steps Hoist B Steps Fish Burnt Hotel Hoist Steps Ruin Burnt Steps Hoist Fish Steps Steps Hotel Hoist".split()
    HEIGHTS={"A":16,"B":23,"Steps":17,"Hotel":26,"Fish":13,"Hoist":21,"Ruin":8,"Burnt":13}
    WALLS={"A":c(112,116,126),"B":c(126,96,86),"Steps":c(110,120,136),"Hotel":c(180,170,146),"Fish":c(200,196,182),"Hoist":c(128,80,64),"Ruin":c(170,148,112),"Burnt":c(64,56,52)}
    signs=[]
    for i,(x,z,face) in enumerate(fronts):
        kind=kinds[i]; props.append(prop(("TownHouse" if len(kind)==1 else "Front")+kind,x,TOP+0.5,z,face%360,front_blocks(HEIGHTS[kind],WALLS[kind])))
        if kind in ("Steps","Hoist") and i%2==0:
            f=Frame(x,TOP+0.5,z,face); sx,sy,sz=f.at(-0.2 if kind=="Steps" else 3.4,8,5.6); signs.append(model("Sign",[f.part("Board",(0.3,3,2.6),(-0.2 if kind=="Steps" else 3.4,9.5,7.4),WOOD_DARK,WOOD,props=GHOST),dress("SignMug" if i%4 else "SignAnchor",sx,sy,sz,face)]))
    def block_blocks(f):
        return [f.part("Car",(4.4,2.4,9),(0,1.9,0),c(120,60,54),METAL),f.part("Top",(4,1.8,4.6),(0,3.9,-0.4),c(60,70,80),GLASS)]+[f.part("Wheel",(0.8,1.6,1.6),(a*2,0.8,b*2.8),c(36,36,40),PLASTIC) for a in (-1,1) for b in (-1,1)]
    for (x,z,face) in [(5.4,-47,5),(-34,-63.4,86),(66,-5.4,96),(-5.4,-38,170),(-29.6,46,10)]: props.append(prop("TownWreck",x,TOP,z,face,block_blocks))
    deco.append(model("Fountain",[cylinder("Fountain",1.6,6,(-20,TOP+0.8,-8),STONE,COBBLE),cylinder("FountainTop",4,1.2,(-20,TOP+2.6,-8),STONE,COBBLE),dress("Fountain",-20,TOP,-8)]))
    for (x,z,t) in [(29,3,-10),(-9,-17,40),(-20,-17.4,15)]: deco.append(model("Crate",[part("Crate",(2.6,2.4,2.6),(x,TOP+1.2,z),c(150,118,74),WOOD,turn=t),dress("Crate",x,TOP,z,t)]))
    # what is left on the pavements
    def bench_blocks(f): return [f.part("Seat",(5.5,1.5,1.5),(0,0.75,0),WOOD_C,WOOD)]
    def planter_blocks(f): return [f.part("Tub",(4.5,2,4.5),(0,1,0),STONE,COBBLE),f.part("Trunk",(1,6,1),(0,5,0),WOOD_DARK,WOOD)]
    def weed_blocks(f): return [f.part("Weeds",(1.6,1.4,1.6),(0,0.7,0),c(110,140,70),GRASS,props=GHOST)]
    for (x,z,face) in [(-28,-20,45),(30,-9,-90),(29,9,-90)]: props.append(prop("TownBench",x,TOP,z,face,bench_blocks))
    for (x,z) in [(-29.5,-9),(15.5,9.6)]: props.append(prop("TownPlanter",x,TOP,z,0,planter_blocks))
    street_things(props,deco,TOP,road)
    deco+=signs
    weeds=random.Random(10); n=0
    spots=[(x,z) for _,_,(x,z),_,_ in homes]+[(x,z) for x,z,_ in fronts]
    while n<44:
        x,z=weeds.uniform(-100,100),weeds.uniform(-118,60)
        if city_h(x,z) is None or abs(road(x,z))>1.6 or in_rect(x,z,SQUARE,1) or any(abs(x-a)<11 and abs(z-b)<11 for a,b in spots): continue
        n+=1; props.append(prop("StreetWeeds",x,city_h(x,z),z,weeds.uniform(0,360),weed_blocks))
    green=random.Random(21); n=0; bushes=[]
    while n<20:                                                   # bushes along the walls, clear of the street
        x,z=green.uniform(-98,98),green.uniform(-116,60); off=road(x,z)
        if city_h(x,z) is None or not 2.6<off<9 or in_rect(x,z,SQUARE,3) or in_rect(x,z,(-18,18,10,75),2) or any(abs(x-a)<9.5 and abs(z-b)<9.5 for a,b in spots) or any(math.hypot(x-t[1],z-t[2])<max(t[4][:2])+3 for t in TOWN_THINGS): continue
        if any(math.hypot(x-a,z-b)<4.5 for a,b in bushes): continue
        bushes.append((x,z)); n+=1; props.append(prop("TownBush",x,city_h(x,z),z,green.uniform(0,360),lambda f: [f.part("Leaves",(3,2,2.6),(0,1,0),c(90,130,70),GRASS,props=GHOST)]))
    for i,(x,z) in enumerate([(-8.6,-112),(8.6,-92),(-8.6,-72),(8.6,-50),(-8.6,-34),(-32.5,-51.6),(34,-65),(-56,-65),(70.2,-51.6),(-30,-20),(30,-20),(-30,10),(30,10),(-50,7),(54,-7),(-84,-30),(84,-30),(-18,34),(18,34)]):
        
        close=any(math.hypot(x-a,z-b)<14 for _,_,(a,b),_,_ in homes)     # right in front of a house: softer, or the shop signs burn out
        lanterns.append(lantern(f"Lantern{i+1}",x,TOP+0.5,z,WARM,0.45 if close else 1))
    quay=[model("Bollard",[part("Bollard",(1.4,1.8,1.4),(x,TOP+1.4,-122),c(50,50,56),METAL),dress("Bollard",x,TOP+0.5,-122)]) for x in range(-100,101,20) if abs(x)>12]
    quay+=[pier(26,1.5,-136)]
    walls=[wall("Wall",(2,60,290),(s*111,25,10)) for s in (-1,1)]+[wall("Wall",(100,40,1),(s*57,20,-124)) for s in (-1,1)]+[wall("Wall",(224,60,2),(0,25,150))]

    def at(points,y=TOP): return [(x,y+1.5,z) for x,z in points]
    zones=[
        zone("Zone1",(0,TOP+6,-84),(16,14,12),at([(-40,-58),(40,-58),(0,-36)])),
        zone("Zone2",(0,TOP+6,-52),(110,14,14),at([(0,-14),(-78,-40),(78,-40),(0,-100)])),
        zone("Zone3",(0,TOP+6,-10),(70,14,16),at([(-24,40),(24,40),(-60,0),(60,0)])),
        zone("Zone4",(0,LOW+6,82),(16,12,8),at([(-6,122),(6,122),(0,116)],LOW)),
    ]
    floor=lambda x,z: TOP
    nodes={"Q":(0,-118),"M1":(0,-90),"M2":(0,-58),"M3":(0,-30),"Sq":(0,-8),"SqW":(-24,0),"SqE":(24,0),"W1":(-40,-58),"W2":(-78,-58),"W3":(-78,-28),"W4":(-78,0),"W5":(-50,0),
           "E1":(40,-58),"E2":(78,-58),"E3":(78,-28),"E4":(78,0),"E5":(50,0),"NW":(-24,34),"NW2":(-24,60),"NE":(24,34),"NE2":(24,60),
           "G":(0,10),"R1":(0,24,-3),"R2":(0,42,-12),"R3":(0,60,-21),"S1":(0,74,LOW),"S2":(0,90,LOW),"S3":(0,120,LOW),"SW":(-24.5,106,LOW),"SE":(24.5,106,LOW),
           "UL1":(-25,87,LOW),"UL2":(-31,85,LOW),"UL3":(-31,97,LOW+6),"UL4":(-30.5,109,LOW+12),"UL6":(-30.5,126,LOW+12),"UL5":(-30.5,132.5,LOW+12),"UL7":(-24,132.5,LOW+12),"UM":(0,132.5,LOW+12),
           "UR1":(25,87,LOW),"UR2":(31,85,LOW),"UR3":(31,97,LOW+6),"UR4":(30.5,109,LOW+12),"UR6":(30.5,126,LOW+12),"UR5":(30.5,132.5,LOW+12),"UR7":(24,132.5,LOW+12)}
    links="Q-M1-M2-M3-Sq-SqW-W5-W4-W3-W2-W1-M2-E1-E2-E3-E4-E5-SqE-Sq-G-R1-R2-R3-S1-S2-S3, SqW-NW-NW2, SqE-NE-NE2, S2-SW-S3-SE-S2, SqW-G-SqE, SW-UL1-UL2-UL3-UL4-UL6-UL5-UL7-UM-UR7-UR5-UR6-UR4-UR3-UR2-UR1-SE"
    # into the houses: a point in front of the door, one inside it and one in the room. The first is linked to
    # the street on both sides: with one link enemies passing by turn back to it and keep walking to and fro
    for name,street,other in [("Winkel","M1","Q"),("Apotheek","M1","Q"),("Huis1","M1","M2"),("Huis2","M1","M2"),("Postkantoor","W1","W2"),("Huis3","E1","E2"),("Bakker","W5","SqW"),("Huis4","E5","SqE")]:
        for k,(x,_,z) in zip("abc",doors[name]): nodes[name+k]=(x,z,TOP+(0.5 if k=="a" else 1))
        links+=f", {street}-{name}a-{name}b-{name}c, {name}a-{other}"
    search=[folder("Key",[folder("Containers",boxes)]),
            folder("Grate",[folder("Locks",[grate]),spawn_model(at([(-24,30),(24,30)]))]),folder("Boss",[])]
    write("Stage10",[
        model("City",city),model("Sewer",sewer),model("Station",station),folder("Water",slime),model("Walls",walls),model("Harbor",quay),boat(9,-1.6,-138),
        model("Buildings",buildings),folder("Props",props),model("Decor",deco),model("Lanterns",lanterns),model("Zones",zones),nav(nodes,links,floor,narrow=("UL3","UL4","UL6","UL5","UL7","UM","UR7","UR5","UR6","UR4","UR3"),reach=16),folder("Flow",flow),
        folder("Search",search),hidden("StartSpawn",(6,1,6),(0,3,-130),turn=180),
    ])

MAPS={"Stage6":stage6,"Stage7":stage7,"Stage8":stage8,"Stage9":stage9,"Stage10":stage10}
