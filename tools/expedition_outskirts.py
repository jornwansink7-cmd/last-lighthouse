# Schrootexpeditie area 1, "Verlaten buitenwijk" (run through tools/generate_expedition_maps.py).
# An overgrown suburb: a ring road round the supermarket and its car park in the middle (the boss waits
# there), winding streets over the hills with houses to walk into, a gas station in the east, a
# playground in the south-east, a water tower on the hill in the north-west, and the quay in the north.
#
# Buildings come from assets/blender/outskirts_plan.py: the blocks here (collisions, and what you see
# until the models are imported) and the voxel models are made from the same boxes. The markers in
# Map.Props and the StringValue "Model" in Map.Loot parts say which model of ExpMapA goes there
# (expedition/client/ExpeditionMapModelsController).
import math, os, random, sys
HERE=os.path.dirname(os.path.abspath(__file__))
sys.path[:0]=[HERE,os.path.join(HERE,"..","assets","blender")]
sys.dont_write_bytecode=True
from generate_story_maps import (part,light,model,folder,hidden,wall,nav,prop,cylinder,Frame,path_dist,seg_dist,along,c,
    GHOST,HIDDEN,SMOOTH,NEON,WOOD,PLANKS,SLATE,CONCRETE,COBBLE,METAL,FABRIC,GRASS,GROUND,GLASS,BRICK)
from outskirts_plan import PLANS,FLOOR,WALL,FURNITURE,footprint
ASPHALT=1376

ROAD_C=c(62,64,70); LINE_C=c(176,172,150); CRACK_C=c(84,104,56); WALK_C=c(138,134,122); WALK_D=c(112,110,100)
G1=c(94,124,60); G2=c(118,142,70); G3=c(72,100,50); MUD_C=c(98,80,58); LOT_C=c(80,82,86); PATH_C=c(150,144,128)
WALL_C=c(196,184,156); ROOF_C=c(130,66,52); WOOD_C=c(112,82,56); WOOD_D=c(76,56,40); LEAF_C=c(84,122,58); GREY=c(130,132,136); GREY_D=c(76,80,88)
RUST=c(146,90,54); RED=c(200,55,45); WARM=c(255,190,100); WATER=c(60,110,130)

ROAD=6.0; WALK=9.5            # half widths: asphalt, with the pavement
RING_R=60
RING=[(RING_R*math.sin(math.radians(a)),RING_R*math.cos(math.radians(a))) for a in range(0,361,20)]
MAIN_S=[(0,-156),(0,-132),(-12,-114),(-10,-92),(0,-76),(0,-60)]
WEST=[(-60,0),(-88,-8),(-118,-26),(-130,-58),(-122,-92),(-92,-112),(-56,-116),(-12,-110)]
EAST=[(60,0),(90,4),(120,-10),(133,-42),(124,-80),(94,-106),(56,-114),(16,-118),(-12,-110)]
MAIN_N=[(0,60),(10,82),(34,102),(38,128)]
NE=[(120,-10),(134,22),(136,62),(136,128)]
NW=[(-46,38),(-76,54),(-96,78),(-94,104),(-84,128)]
W2=[(-118,-26),(-128,6),(-112,38),(-92,68)]
QUAY=[(-146,128),(146,128)]
ROADS=[RING,MAIN_S,WEST,EAST,MAIN_N,NE,NW,W2,QUAY]
QUAY_Z=117; EDGE_X=150; EDGE_S=-147; SEA_Z=152
EX=60                          # where the boat comes

def road_dist(x,z): return min(path_dist(x,z,r) for r in ROADS)
def bump(x,z,cx,cz,r,h):
    t=min(1,math.hypot(x-cx,z-cz)/r); return h*(1-t*t)**2
def clamp(v): return max(0,min(1,v))
def smooth(v): v=clamp(v); return v*v*(3-2*v)
def base(x,z):
    """The lie of the land, gentle enough for roads."""
    h=bump(x,z,-104,-64,66,8)+bump(x,z,-134,64,54,9)+bump(x,z,120,40,62,5)+bump(x,z,84,-96,44,3.5)
    return 1+h*smooth((math.hypot(x,z)-66)/26)*smooth((QUAY_Z+2-z)/22)*smooth((z+150)/20)
def noise(x,z): return math.sin(x/9+1.3)*math.cos(z/11)+.6*math.sin((x+z)/7)+.5*math.cos((x-2*z)/17)

class Site:
    """A flat place: a building or a yard. face = the way its front looks (0 = north)."""
    def __init__(self,x,z,face,w,d,y=None,margin=2.5):
        self.x,self.z,self.face,self.w,self.d=x,z,face,w,d
        self.f=Frame(x,0,z,face); self.margin=margin
        self.y=float(round(base(x,z) if y is None else y)) # whole studs, like the yards
        self.f.y=self.y
    def local(self,x,z):
        r=self.f.r; dx,dz=x-self.x,z-self.z
        return r[0][0]*dx+r[2][0]*dz, r[0][2]*dx+r[2][2]*dz
    def dist(self,x,z):
        lx,lz=self.local(x,z)
        return math.hypot(max(0,abs(lx)-self.w/2),max(0,abs(lz)-self.d/2))
    def points(self,extra=0,step=3.0):
        w,d=self.w/2+extra,self.d/2+extra; nx,nz=math.ceil(2*w/step),math.ceil(2*d/step)
        for i in range(nx+1):
            for j in range(nz+1): yield self.f.at(-w+2*w*i/nx,0,-d+2*d*j/nz)

def plan_of(model_id): return PLANS[model_id if model_id in PLANS else model_id[:-1]]

def building_blocks(model_id):
    p=plan_of(model_id)
    def blocks(f):
        out=[]
        def box(name,b,col,mat):
            x0,x1,y0,y1,z0,z1=b
            out.append(f.part(name,(x1-x0,y1-y0,z1-z0),((x0+x1)/2,(y0+y1)/2,(z0+z1)/2),col,mat))
        for b in p.outer(): box("Wall",b,WALL_C,BRICK)
        for b in p.inside(): box("InnerWall",b,c(200,190,166),SMOOTH)
        w,d,h=p.w,p.d,p.h
        box("Floor",(-w/2+WALL,w/2-WALL,0,FLOOR,-d/2+WALL,d/2-WALL),c(142,108,72),PLANKS)
        for kind,x,z,turn in p.furniture: box(kind.capitalize(),footprint(kind,x,z,turn),WOOD_C,WOOD)
        a,b=p.ceiling
        if p.upper: box("Upper",(-w/2,w/2,h,h+p.upper,-d/2,d/2),WALL_C,BRICK)
        else: box("Ceiling",(a,b,h,h+.5,-d/2,d/2),GREY_D,SLATE)
        if p.rise:
            y=h+p.upper; r=p.rise
            box("RoofLow",(a-1,b+1 if b==w/2 else b,y,y+r*.45,-d/2+1.5,d/2-1.5),ROOF_C,SLATE)
            box("RoofHigh",(a-1,b+1 if b==w/2 else b,y+r*.45,y+r*.9,-d/4+.5,d/4-.5),ROOF_C,SLATE)
        if p.porch:
            z1=d/2+p.porch
            box("Porch",(-w/2,w/2,0,FLOOR,d/2,z1),WOOD_C,PLANKS)
            box("PorchRoof",(-w/2,w/2,8.5,9.5,d/2,z1+.5),ROOF_C,SLATE)
            for x in (-w/2,-3.5,1,w/2-.5): box("Post",(x,x+.5,.5,8.5,z1-.5,z1),c(220,218,210),WOOD)
            for x,xx in ((-w/2,-3.5),(7,w/2)): box("Rail",(x,xx,.5,3,z1-.5,z1),c(220,218,210),WOOD)
        return out
    return blocks

# Blocks of the other models: (size, centre, colour, material, solid?)
def simple(*boxes):
    def blocks(f):
        return [f.part("Block",size,pos,col,mat,None if solid else GHOST) for size,pos,col,mat,solid in boxes]
    return blocks
def water_tower(f):
    out=[f.part("Leg",(1.4,28,1.4),(sx*7.6,14,sz*7.6),RUST,METAL) for sx in (-1,1) for sz in (-1,1)]
    out+=[f.part("Pipe",(3,28,3),(0,14,0),GREY,METAL),f.part("Tank",(17,14,17),(0,35,0),GREY,METAL),f.part("Roof",(12,5,12),(0,44.5,0),GREY_D,METAL)]
    return out
def canopy(f):
    out=[f.part("Pillar",(1,11,1),(x,5.5,z),GREY,METAL) for x in (-10.5,10.5) for z in (-4.5,4.5)]
    out.append(f.part("Canopy",(28,1.5,16),(0,11.75,0),c(210,210,200),METAL))
    for x in (-4.5,4.5): out+=[f.part("Pump",(2,5.5,2),(x,2.75,0),RED,METAL),f.part("Kerb",(3,.5,8),(x,.25,0),GREY,CONCRETE)]
    return out
BLOCKS={
    "WaterTower":water_tower,"GasCanopy":canopy,
    "Billboard":simple(((24,9,.8),(0,9,.1),c(220,205,170),WOOD,True),((1,17,1),(-8.5,8.5,-.5),WOOD_D,WOOD,True)),
    "BusStop":simple(((10,.5,4),(0,.25,0),GREY,CONCRETE,True),((11,.5,5),(0,8.25,0),GREY,METAL,True),((10,8,.5),(0,4,-1.75),GREY_D,GLASS,True),((5.5,.5,1.5),(-.75,2.25,-.75),WOOD_C,WOOD,True)),
    "TreeBig":simple(((2,11,2),(0,5.5,0),WOOD_D,WOOD,True),((11,8,11),(.5,14,0),LEAF_C,GRASS,False)),
    "TreeDry":simple(((2,8,2),(0,4,0),WOOD_D,WOOD,True),((9,6,9),(.5,10.5,0),c(160,140,74),GRASS,False)),
    "TreeDead":simple(((2,12,2),(0,6,0),WOOD_D,WOOD,True)),
    "Bush":simple(((5,2.5,4),(0,1.25,0),LEAF_C,GRASS,False)),
    "TallGrass":simple(((2,2,2),(0,1,0),c(140,160,80),GRASS,False)),
    "HedgeWild":simple(((8,3,2.5),(0,1.5,0),LEAF_C,GRASS,True)),
    "FenceWood":simple(((8,2.5,.5),(0,1.25,0),WOOD_C,PLANKS,True)),"FenceWhite":simple(((8,2.5,.5),(0,1.25,0),c(220,218,210),PLANKS,True)),
    "LampPost":simple(((.8,12,.8),(0,6,0),GREY_D,METAL,True),((1.5,.5,2.5),(0,12,3.5),GREY,METAL,False)),
    "LampPostBroken":simple(((.8,9,.8),(.8,4.5,0),GREY_D,METAL,True)),
    "Dumpster":simple(((5,3.5,3),(0,1.75,0),c(72,110,72),METAL,True)),"TrashBin":simple(((1.8,2.6,1.8),(0,1.3,0),GREY,METAL,True)),
    "Mailbox":simple(((1,4,2),(0,2,0),c(80,110,150),METAL,True)),"Trolley":simple(((1.5,2.8,2.4),(0,1.4,0),GREY,METAL,True)),
    "RoadBlock":simple(((6,2.5,1.5),(0,1.25,0),c(210,120,100),CONCRETE,True)),
    "Swing":simple(((.6,8.5,6),(-4.75,4.25,0),RUST,METAL,False),((.6,8.5,6),(4.75,4.25,0),RUST,METAL,False),((11,.5,.5),(0,8.25,0),RUST,METAL,False)),
    "Caravan":simple(((14,7.5,6),(0,4.5,0),c(214,206,184),SMOOTH,True)),
    "Bollard":simple(((1.4,1.8,1.4),(0,.9,0),GREY_D,METAL,True)),
}
LOOT_SIZE={"Pile":(3,1.5,3),"Crate":(2.5,2.5,2.5),"Safe":(3.5,4,3),"Wreck":(5,3.5,11)}
LOOT_COLOR={"Pile":RUST,"Crate":WOOD_C,"Safe":GREY_D,"Wreck":c(90,110,140)}
LOOT_MODEL={"Pile":"ScrapPile","Crate":"ScrapCrate","Safe":"ScrapSafe"}
def model_value(name): return {"Name":"Model","ClassName":"StringValue","Properties":{"Value":name}}
def fitted(name,fit,sink=0):
    """Children of a part: the model was drawn for a part of size `fit` and is stretched to this one; its
    feet are `sink` studs below the bottom of the part."""
    out=[model_value(name),{"Name":"Fit","ClassName":"Vector3Value","Properties":{"Value":list(fit)}}]
    return out+([{"Name":"Sink","ClassName":"NumberValue","Properties":{"Value":sink}}] if sink else [])

def merge(cells,size,bottom):
    """cells {(i, j): key} -> the fewest boxes we can easily get; key = (top, name, rgb, material)."""
    out=[]; left=dict(cells)
    for i,j in sorted(cells,key=lambda q:(q[1],q[0])):
        if (i,j) not in left: continue
        key=left[(i,j)]; i1=i
        while left.get((i1+1,j))==key: i1+=1
        j1=j
        while all(left.get((n,j1+1))==key for n in range(i,i1+1)): j1+=1
        for a in range(i,i1+1):
            for b in range(j,j1+1): del left[(a,b)]
        top,name,rgb,mat=key
        out.append(part(name,((i1-i+1)*size,top-bottom,(j1-j+1)*size),((i+i1+1)/2*size,(top+bottom)/2,(j+j1+1)/2*size),list(rgb),mat))
    return out

def doors_of(buildings):
    """(building, side, the door's place in the building's own frame)"""
    out=[]
    for b in buildings:
        for side,cx,_,y0,_ in b.plan.doors:
            z0=b.plan.d/2+b.plan.porch*(side=="F")
            out.append((b,side,{"F":(cx,z0),"B":(cx,-b.plan.d/2),"L":(-b.plan.w/2,cx),"R":(b.plan.w/2,cx)}[side]))
    return out
def tall(plan):
    """Furniture and stairs that enemies must walk round."""
    boxes=[footprint(k,x,z,t) for k,x,z,t in plan.furniture]+list(getattr(plan,"decks",()))
    return [(q[0],q[1],q[2],max(q[3],4) if q[3]>1.8 else q[3],q[4],q[5]) for q in boxes] # too high to step on
def walk_graph(buildings,nodes,top_at,obstacles=(),furniture=False,apart=(),extra=(),fly=None):
    """Map.Nav: adds points at the doors and in the rooms to `nodes` {name: (x, z, floor)} and joins every two
    points with a free line between them. obstacles = Sites nothing walks through; apart = points that are
    only joined by the pairs in `extra` (upper floors)."""
    def node(name,x,z,floor=None): nodes[name]=(x,z,top_at(x,z) if floor is None else floor)
    solid=[]
    for i,b in enumerate(buildings):
        solid.append((b,[q for q in b.plan.outer()+b.plan.inside()+(tall(b.plan) if furniture else []) if q[2]<3.5<q[3]]))
        for k,(bb,side,(lx,lz)) in enumerate(doors_of([b])):
            o={"F":(0,1),"B":(0,-1),"L":(-1,0),"R":(1,0)}[side]
            p=b.f.at(lx+o[0]*3,0,lz+o[1]*3); node(f"H{i}_out{k}",p[0],p[2])
            q=b.f.at(lx-o[0]*(2.5+(b.plan.porch if side=="F" else 0)),0,lz-o[1]*(2.5+(b.plan.porch if side=="F" else 0))); node(f"H{i}_in{k}",q[0],q[2],b.y+FLOOR)
        for k,(lx,lz) in enumerate(b.plan.rooms): p=b.f.at(lx,0,lz); node(f"H{i}_room{k}",p[0],p[2],b.y+FLOOR)
        for axis,fixed,_,_,door in b.plan.inner:
            if door is not None:
                for s in (-1.5,2): lx,lz=(door,fixed+s) if axis=="x" else (fixed+s,door); p=b.f.at(lx,0,lz); node(f"H{i}_way{int(s+2)}",p[0],p[2],b.y+FLOOR)
    def clear(a,b):
        (x0,z0,y0),(x1,z1,y1)=a,b; l=math.hypot(x1-x0,z1-z0); steps=max(2,int(l/.6))
        near=[(s,boxes) for s,boxes in solid if s.dist((x0+x1)/2,(z0+z1)/2)<l/2+2]
        for n in range(steps+1):
            t=n/steps; x,z=x0+(x1-x0)*t,z0+(z1-z0)*t
            hit=False
            for s,boxes in near:
                if s.dist(x,z)<1:
                    lx,lz=s.local(x,z); hit=True
                    if any(q[0]-.4<lx<q[1]+.4 and q[4]-.4<lz<q[5]+.4 for q in boxes): return False
            if not hit and top_at(x,z)>y0+(y1-y0)*t+2.5: return False
        return True
    for s in obstacles: solid.append((s,[(-s.w/2,s.w/2,0,99,-s.d/2,s.d/2)]))
    names=list(nodes); links=[]; joined={n:set() for n in names}
    for i,a in enumerate(names):
        for b in names[i+1:]:
            if a not in apart and b not in apart and math.hypot(nodes[a][0]-nodes[b][0],nodes[a][1]-nodes[b][1])<34 and clear(nodes[a],nodes[b]): links.append(f"{a}-{b}"); joined[a].add(b); joined[b].add(a)
    for a,b in extra: links.append(f"{a}-{b}"); joined[a].add(b); joined[b].add(a)
    seen={names[0]}; todo=[names[0]]
    while todo:
        for q in joined[todo.pop()]-seen: seen.add(q); todo.append(q)
    lost=[n for n in names if n not in seen]
    print("  nav",len(nodes),"links",len(links),"unreachable",lost)
    return nav(nodes,",".join(links),None,fly)

def outskirts():
    rng=random.Random(23)
    props=[]; loot=[]; lanterns=[]; sites=[]; buildings=[]; taken=[]   # taken: (x, z, radius)
    ring_site=Site(0,0,0,84,84,1)

    # --- where the buildings stand -------------------------------------------------------------
    def add(model_id,x,z,face,y=None):
        p=plan_of(model_id); s=Site(x,z,face,p.w,p.d+p.porch*2,y)
        s.model=model_id; s.plan=p; buildings.append(s); sites.append(s); return s
    add("Supermarket",0,22,180,1)
    gas_y=round(base(104,-38))
    add("GasShop",87,-38,90,gas_y)
    forecourt=Site(104,-38,90,40,44,gas_y); sites.append(forecourt)
    for n,x in enumerate((64,80,96,112)): add("RowHouse" if n%2 else "RowHouseB",x,107,0,1)
    for n,x in enumerate((-62,-46,-30,-14)): add("RowHouseB" if n%2 else "RowHouse",x,107,0,1)
    tower=Site(-138,70,0,22,22); park=Site(52,-86,0,26,20); camp=Site(-34,82,0,34,18); sites+=[tower,park,camp]
    signs=Site(-30,-134,0,26,8); stop=Site(12,-80,270,12,6); sites+=[signs,stop]
    kinds=["HouseBungalow","HousePorch","HouseTall","HouseRuin","HouseBungalowB","HousePorchB"]; n=0
    def fits(s):
        for x,_,z in s.points(1.5):
            if abs(x)>EDGE_X-4 or z<EDGE_S+4 or z>QUAY_Z-19 or road_dist(x,z)<WALK+.5: return False
            if any(o.dist(x,z)<3 for o in sites) or math.hypot(x,z)<RING_R-4: return False
        return True
    for road in (MAIN_S,WEST,EAST,W2,NW,NE,MAIN_N,RING):
        for x,z,dx,dz in along(road,3):
            for side in (1,-1):
                face=round(math.degrees(math.atan2(-dz*side,dx*side))/15)*15
                for m in range(len(kinds)*2): # the next kind in turn that fits here, first close to the road
                    kind=kinds[(n+m)%len(kinds)]; p=plan_of(kind)
                    off=WALK+(5 if m<len(kinds) else 10)+p.d/2+p.porch
                    hx,hz=x+dz*side*off,z-dx*side*off
                    y=(base(x,z)+base(hx,hz)*2)/3
                    if fits(Site(hx,hz,face,p.w,p.d+p.porch*2,y)): add(kind,hx,hz,face,y); n+=1; break
    houses=[b for b in buildings if b.model.startswith("House")]

    # --- the ground ----------------------------------------------------------------------------
    def shape(x,z):
        """(top, what)"""
        h=base(x,z)
        if z>SEA_Z: return None
        d=max(abs(x)-EDGE_X,EDGE_S-z)
        if d>0: return (h+min(15,3+d*.9+noise(x,z)*1.6),"wild")
        r=road_dist(x,z)
        if z>QUAY_Z and r>ROAD: return (1.0,"quay")
        if r<ROAD: return (h,"road")
        if r<WALK: return (h+.5,"walk")
        level,what=h+.5+max(0,noise(x,z)*.45)*clamp((r-WALK)/6),"yard"
        if math.hypot(x,z)<RING_R-WALK: level,what=1.0,"lot" if z<4 and abs(x)<40 else "yard"
        # flat places, blended into the land around them
        near=sorted((s.dist(x,z),i) for i,s in enumerate(sites))[:2]
        for q,i in reversed(near):
            if q<9:
                s=sites[i]; t=smooth((q-s.margin)/6.5); level=s.y+(level-s.y)*t
                if s is forecourt and q<.1: what="lot"
        return (level,what)
    doors=doors_of(buildings)
    paths=[]
    for b,side,(lx,lz) in doors:
        if side=="F" and b.model!="Supermarket":
            a=b.f.at(lx,0,lz); e=b.f.at(lx,0,lz+11); paths.append(((a[0],a[2]),(e[0],e[2])))
    height={}; cells={}
    for i in range(-84,84):
        for j in range(-84,76):
            x,z=i*2+1,j*2+1; s=shape(x,z)
            if s and s[1]=="wild": s=(shape(max(-164,min(164,x//4*4+2)),z//4*4+2) or s)[0],"wild"
            if not s: continue
            top,what=s; step=1 if what=="yard" else (2 if what=="wild" else .5) # bigger steps off the road: fewer parts
            top=round(top/step)*step; height[(i,j)]=top
            blot=math.sin(x//8*2.1+z//8*1.7)+math.sin(x//8*.9-z//8*2.3)
            if what=="road":
                r=road_dist(x,z)
                key=("Road",CRACK_C,GRASS) if blot>1.5 else (("Line",LINE_C,ASPHALT) if r<1 and (i+j)//2%4<2 else ("Road",ROAD_C,ASPHALT))
            elif what=="walk": key=("Pavement",WALK_D if blot<-1.2 else WALK_C,CONCRETE) if blot<1.6 else ("Pavement",G3,GRASS)
            elif what=="quay": key=("Quay",G3,GRASS) if blot>1.6 else ("Quay",WALK_D if blot<-1.2 else WALK_C,COBBLE)
            elif what=="lot": key=("Lot",CRACK_C,GRASS) if blot>1.35 else (("Lot",LINE_C,ASPHALT) if abs(x)<34 and x%6==1 and (-28<z<-16) else ("Lot",LOT_C,ASPHALT))
            elif what=="wild": key=("Grass",G3,GRASS)
            elif any(seg_dist(x,z,*p)<1.6 for p in paths): key=("Path",PATH_C,COBBLE)
            else: key=("Grass",MUD_C,GROUND) if blot<-1.7 else ("Grass",G2 if blot>.9 else (G3 if blot<-.8 else G1),GRASS)
            cells[(i,j)]=(top,key[0],tuple(key[1]),key[2])
    land=merge(cells,2,-5)
    print("  land by name",{n:sum(1 for q in land if q["Name"]==n) for n in {q["Name"] for q in land}})
    def top_at(x,z): return height.get((math.floor(x/2),math.floor(z/2)),1.0)

    # --- placing things --------------------------------------------------------------------------
    def put(model_id,x,z,face,y=None,radius=2.0):
        props.append(prop(model_id,x,top_at(x,z) if y is None else y,z,face,BLOCKS[model_id])); taken.append((x,z,radius))
    def add_loot(kind,x,y,z,turn,model_id=None):
        w,h,d=LOOT_SIZE[kind]
        loot.append(part(kind,(w,h,d),(x,y+h/2,z),LOOT_COLOR[kind],METAL if kind!="Crate" else WOOD,turn=turn+180,children=[model_value(model_id or LOOT_MODEL[kind])]))
        taken.append((x,z,max(w,d)/2+.5))
    def free(x,z,r): return all(math.hypot(x-a,z-b)>r+q for a,b,q in taken) and all(s.dist(x,z)>r for s in buildings)
    for b in buildings:
        props.append(prop(b.model,b.x,b.y,b.z,b.face,building_blocks(b.model)))
        for kind,x,z,turn in b.plan.loot:
            px,py,pz=b.f.at(x,FLOOR,z); add_loot(kind,px,py,pz,b.face+turn)
    put("GasCanopy",108,-38,90,gas_y,14); put("WaterTower",tower.x,tower.z,20,tower.y,12)
    put("Swing",park.x,park.z,10,park.y,6); put("Billboard",signs.x,signs.z,15,None,9); put("BusStop",stop.x,stop.z,270,None,6)
    for x,z,face in ((-46,84,20),(-24,79,-35)): put("Caravan",x,z,face,camp.y,8.5)
    # in front of the houses: fences beside the gate, hedges along the sides, mailbox
    for n,b in enumerate(houses):
        w,d=b.plan.w/2,b.plan.d/2+b.plan.porch; gate=b.plan.doors[0][1]; f="FenceWhite" if n%2 else "FenceWood"
        def rel(model_id,lx,lz,turn,r=1.5):
            x,_,z=b.f.at(lx,0,lz)
            if road_dist(x,z)<WALK+.4 or abs(x)>EDGE_X or any(o is not b and o.dist(x,z)<4 for o in buildings): return
            if any(o.dist(x,z)<2 for o in (forecourt,tower,park,camp,stop)): return
            ends=[b.f.at(lx+(q if turn%180==0 else 0),0,lz+(0 if turn%180==0 else q)) for q in (-3.5,3.5)]
            put(model_id,x,z,b.face+turn,min(top_at(e[0],e[2]) for e in ends) if model_id[0] in "FH" else None,r)
        for lx in (gate-7,gate+7): rel(f,lx,d+5,0)
        for s in (-1,1):
            if (n+s)%3: rel("HedgeWild" if (n+s)%2 else f,s*(w+4),d-4,90)
            rel("HedgeWild" if n%2 else f,s*(w+4),-d+4,90)
        rel("Mailbox",gate+4 if gate<0 else gate-4,d+5.8,0,1)
        if n%3==0: rel("TrashBin",-gate,d+2,0,1)
    # the car park
    for x,z,t in ((-20,-3,30),(-14,2,80),(11,1,10),(24,-9,140),(-30,-34,200)): put("Trolley",x,z,t)
    for x,z,t in ((-30,34,90),(-30,26,90),(30,30,270)): put("Dumpster",x,z,t,None,3)
    for x,z,t in ((-9,-47,8),(9,-49,-12),(47,-12,80),(-48,-9,95)): put("RoadBlock",x,z,t,None,3)
    put("Dumpster",80,-54,180,None,3); put("TrashBin",96,-26,0)

    # --- wrecks: (road, how far along it, to the side, extra turn, model) --------------------------
    def on_road(road,t,side):
        pts=along(road,1); x,z,dx,dz=pts[min(len(pts)-1,int(t*len(pts)))]
        return x+dz*side,z-dx*side,math.degrees(math.atan2(dx,dz))
    cars=["CarBlue","CarVan","CarBurnt"]
    for n,(road,t,side,extra) in enumerate([(MAIN_S,.32,-3,12),(MAIN_S,.8,3,-20),(WEST,.2,3,185),(WEST,.45,-3,8),(WEST,.72,2,60),(EAST,.18,-3,-10),(EAST,.55,3,170),
                                         (EAST,.8,-2,40),(RING,.62,3,15),(MAIN_N,.55,-3,-8),(NE,.6,2,110),(NW,.5,3,10)]):
        x,z,face=on_road(road,t,side); add_loot("Wreck",x,min(top_at(x+q,z+r) for q in (-2,2) for r in (-3,3)),z,face+extra,cars[n%3])
    add_loot("Wreck",-22,1,-22,4,"CarBurnt"); add_loot("Wreck",20,1,-22,176,"CarBlue"); add_loot("Wreck",113,gas_y,-44,0,"CarVan")

    # --- street lamps, about two in three still work; some of those flicker --------------------------
    n=0
    for road in ROADS:
        for x,z,dx,dz in along(road,36)[0 if road is RING else 1:]:
            n+=1; side=1 if n%2 else -1
            lx,lz=x+dz*side*7.6,z-dx*side*7.6
            if road_dist(lx,lz)<ROAD+.8 or not free(lx,lz,1.5) or z<EDGE_S: continue
            face=math.degrees(math.atan2(-dz*side,dx*side)); works=n%3!=0
            put("LampPost" if works else "LampPostBroken",lx,lz,face)
            if works:
                f=Frame(lx,top_at(lx,lz),lz,face)
                kids=[light(34,.9,WARM)]+([{"Name":"Flicker","ClassName":"BoolValue","Properties":{"Value":True}}] if n%5<2 else [])
                lanterns.append(f.part("LanternGlow",(1,.3,2),(0,11.45,3.5),WARM,NEON,props=GHOST,children=kids))

    # --- more to search outside, then plants ----------------------------------------------------------
    def spot(r,low,high,test=lambda x,z: True):
        while True:
            x,z=rng.uniform(-EDGE_X+4,EDGE_X-4),rng.uniform(EDGE_S+6,SEA_Z-6)
            if low<=road_dist(x,z)<=high and free(x,z,r) and test(x,z): return x,z
    count=lambda kind: sum(1 for q in loot if q["Name"]==kind)
    for x,z in ((-40,76),(-18,86),(84,-56),(-34,30),(34,26),(EX-14,140),(EX+22,142),(-120,140),(-60,142),(10,141),(118,140)):
        add_loot("Crate",x,top_at(x,z),z,rng.uniform(0,90))
    apart=[]
    def spread(gap):
        def test(x,z):
            if any(math.hypot(x-a,z-b)<gap for a,b in apart): return False
            apart.append((x,z)); return True
        return test
    yard=spread(20)
    while count("Crate")<49: x,z=spot(3,WALK+2,40,yard); add_loot("Crate",x,top_at(x,z),z,rng.uniform(0,90))
    while count("Pile")<40: x,z=spot(3,ROAD+1,26,yard); add_loot("Pile",x,top_at(x,z),z,rng.uniform(0,360))
    inside=lambda x,z: z<QUAY_Z-2 and not (math.hypot(x,z)<48 and z<8) and all(s.dist(x,z)>1 for s in (forecourt,stop,signs))
    for kind,total,gap,low in (("TreeBig",30,5,WALK+3),("TreeDry",18,4,WALK+3),("TreeDead",14,3,WALK+2),("Bush",46,2.5,WALK+1),("TallGrass",150,1,WALK-1)):
        for _ in range(total): x,z=spot(gap,low,60,inside); put(kind,x,z,rng.choice(range(0,360,15)),None,gap if kind[0]=="T" and kind!="TallGrass" else gap*.7)
    # the wild edge of the map
    edge=[(-EDGE_X-6,z) for z in range(EDGE_S,146,13)]+[(EDGE_X+6,z) for z in range(EDGE_S,146,13)]+[(x,EDGE_S-6) for x in range(-144,150,13)]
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
    places=[(-144,128),(144,128),(-12,128),(136,40),(-140,-140),(140,-140),(-140,16),(140,-20),(-126,-58),(-56,-116),(56,-114),(124,-80),(-60,0),(60,4),(0,62),(-94,100),(100,60),(-12,-110),(94,-106)]
    spawns=[]
    for i,(x,z) in enumerate(places):
        assert all(b.dist(x,z)>2 for b in buildings),("spawn in a building",x,z)
        spawns.append(hidden(f"Spawn{i+1}",(2,1,2),(x,top_at(x,z)+.5,z)))
    nodes={}
    def node(name,x,z,floor=None): nodes[name]=(x,z,top_at(x,z) if floor is None else floor)
    for r,road in enumerate(ROADS):
        for i,(x,z,_,_) in enumerate(along(road,20)):
            if z>EDGE_S and all(math.hypot(x-p[0],z-p[1])>9 for p in nodes.values()): node(f"R{r}_{i}",x,z)
    for i,(x,z) in enumerate(((0,-12),(0,-36),(-34,-14),(34,-14),(-36,22),(36,22),(0,46),(-34,64),(EX,142),(-34,92),(104,-22),(100,-38),(76,-60),(44,-92))): node(f"P{i}",x,z)
    way=walk_graph(buildings,nodes,top_at)
    print("  houses",len(houses),"props",len(props),"land",len(land),"lamps",len(lanterns))
    return "Outskirts",model("Outskirts",[model("Island",land+water),model("Walls",walls),folder("Props",props),folder("Loot",loot),folder("Spawns",spawns),
        folder("Lanterns",lanterns),folder("Boss",[hidden("Spawn",(4,1,4),(0,1.5,-6),180)]),model("Extraction",extraction),way,
        hidden("StartSpawn",(8,1,8),(0,top_at(0,-140)+.5,-140),180)])
