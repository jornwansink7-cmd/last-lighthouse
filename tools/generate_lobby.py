# Generates src/world/Lobby.model.json (grey placeholder island). Run: python3 tools/generate_lobby.py src/world/Lobby.model.json
import json, sys
PLASTIC=256; SMOOTH=272; WOOD=512; WOODPLANKS=528; SLATE=800; CONCRETE=816; METAL=1088; GRASS=1280; SAND=1296; GROUND=1360; NEON=288; GLASS=1568; COBBLE=880; BRICK=848; FABRIC=1312

def c(r,g,b): return [r/255,g/255,b/255]
GREY=c(120,120,124); GREY_D=c(80,80,86); GREY_L=c(165,165,168); MOSS=c(70,105,55); WOODC=c(110,80,52); WOOD_D=c(72,54,38)
WHITE=c(232,232,226); RED=c(170,50,45); GOLD=c(220,175,80); DIRT=c(105,88,62); WARM=c(255,205,110); TURQ=c(70,235,225)

def part(name,size,pos,color,material=PLASTIC,cls="Part",props=None,children=None):
    p={"Name":name,"ClassName":cls,"Properties":{"Anchored":True,"Size":list(size),
        "CFrame":{"CFrame":{"position":list(pos),"orientation":[[1,0,0],[0,1,0],[0,0,1]]}},
        "Color":color,"Material":{"Enum":material},"TopSurface":{"Enum":0},"BottomSurface":{"Enum":0}}}
    if props: p["Properties"].update(props)
    if children: p["Children"]=children
    return p

def light(rng,bright,color): return {"Name":"Light","ClassName":"PointLight","Properties":{"Range":rng,"Brightness":bright,"Color":color,"Shadows":False}}
def model(name,children,props=None):
    m={"Name":name,"ClassName":"Model","Children":children}
    if props: m["Properties"]=props
    return m

upgrades={}
# 1 Harbor (south shore)
# The voxel models (Config/LobbyModels) hide these blocks; they stay for collisions, lights and prompts.
SMALL={"Transparency":1,"CanCollide":False,"CanQuery":False}
def glow(name,pos,rng,bright,color=WARM): return part(name,(0.2,0.2,0.2),pos,color,NEON,props=SMALL,children=[light(rng,bright,color)])
PILES=[(sx,z) for z in (-142.8,-136.4,-130,-123.6,-117.2,-111.6) for sx in (3.8,-3.8)]
upgrades["Harbor"]=(
    [part(f"Stump{i}",(1.2,4,1.2),(x,-2.5,z),WOOD_D,WOOD) for i,(x,z) in enumerate(PILES) if i%2==0]+
    [part("BrokenPlanks",(7,0.6,7),(0,-1.2,-114.6),WOOD_D,WOODPLANKS),
     part("Wreck",(5,4,6),(10.8,-3,-129),WOOD_D,WOODPLANKS)],
    [part("Pier",(7.2,0.8,33.6),(0,-0.6,-127),WOODC,WOODPLANKS),part("PierHead",(8.4,0.8,6.8),(-7.8,-0.6,-140.4),WOODC,WOODPLANKS)]+
    [part(f"Post{i}",(1.2,6.8,1.2),(x,-1.6,z),WOOD_D,WOOD) for i,(x,z) in enumerate(PILES+[(-11.4,-142.8),(-11.4,-137.6)])]+
    [part("ArchWest",(0.8,11.2,0.8),(-4.2,4.6,-110.8),WOOD_D,WOOD),part("ArchEast",(0.8,11.2,0.8),(4.2,4.6,-110.8),WOOD_D,WOOD),
     part("ArchBeam",(9.6,1.2,0.8),(0,9.8,-110.8),WOOD_D,WOOD),
     part("Crates",(5.2,2.8,2.8),(-7.4,1.2,-142),WOODC,WOODPLANKS),part("Barrels",(5.2,3.2,2.4),(-8.4,1.4,-139.2),WOODC,WOOD),
     glow("LampA",(3.8,4.8,-117.2),14,0.4),glow("LampB",(-3.8,4.8,-130),14,0.4),glow("LampC",(-11.4,4.8,-142.8),14,0.4),glow("LampD",(3.8,4.8,-142.8),14,0.4),
     part("MotorboatHull",(6,2.5,14),(11,-2.15,-130),WHITE,SMOOTH),
     part("MotorboatCabin",(4.2,3.3,4.2),(11,0.75,-130.3),GREY_L,SMOOTH),
     part("MotorboatEngine",(2.4,3,1.2),(11,-1.2,-122.5),GREY_D,METAL),
     glow("BoatLamp",(11,3,-133),16,0.4)])
# Blocks that follow a voxel model: from-to in its own voxels (assets/blender/island_shapes_b.py, _c.py and _d.py; Roblox x = -i).
def voxels(origin,size):
    def block(name,i0,i1,j0,j1,k0,k1,color=GREY,material=BRICK):
        mid=lambda a,b: (a+b+1)/2*size
        return part(name,[round((b-a+1)*size,3) for a,b in ((i0,i1),(k0,k1),(j0,j1))],
            [round(v,3) for v in (origin[0]-mid(i0,i1),origin[1]+mid(k0,k1),origin[2]+mid(j0,j1))],color,material)
    def lamp(name,i,j,k,rng,bright,color=WARM):
        return glow(name,[round(v,3) for v in (origin[0]-(i+.5)*size,origin[1]+(k+.5)*size,origin[2]+(j+.5)*size)],rng,bright,color)
    return block,lamp
FIRE=c(255,140,50)
# Keeper's house: you can walk in
b,l=voxels((0,0,0),.4) # in its own space: moved and turned to its spot at the end (LOCAL)
upgrades["KeeperHouse"]=(
    [b("Floor",-22,21,-19,18,0,0,GREY_D,COBBLE),b("WallBack",-22,21,16,18,1,15),b("WallEast",-22,-20,-19,18,1,26),b("WallWest",19,21,-19,18,1,11),
     b("FrontEast",-22,-7,-19,-17,1,15),b("FrontWest",6,21,-19,-17,1,11),b("Boards",-9,8,-21,-20,1,16,WOOD_D,WOOD),
     b("Hearth",12,18,-5,8,1,14),b("Chimney",15,20,-2,5,15,34),b("Bed",-19,-9,0,15,1,4,WOOD_D,WOOD),b("Roof",-25,-12,-22,21,27,29,MOSS,GRASS)],
    [b("Floor",-22,21,-19,18,0,0,GREY_D,COBBLE),b("Doorstep",-7,6,-23,-20,0,0,GREY_D,COBBLE),
     b("WallBack",-22,21,16,18,1,24,GREY_L),b("WallEast",-22,-20,-16,15,1,24,GREY_L),b("WallWest",19,21,-16,15,1,24,GREY_L),
     b("FrontEast",-22,-7,-19,-17,1,24,GREY_L),b("FrontWest",6,21,-19,-17,1,24,GREY_L),b("FrontTop",-6,5,-19,-17,19,24,GREY_L),
     b("Roof",-25,24,-22,21,25,27,c(76,98,124),SLATE),b("Door",7,7,-32,-20,1,18,c(47,95,144),WOOD),
     b("Hearth",11,18,-6,9,1,24),b("Chimney",15,20,-2,5,28,46),b("Bed",-19,-9,-2,15,1,5,WOODC,WOOD),b("NightStand",-7,-3,11,15,1,5,WOODC,WOOD),
     b("Table",1,14,8,15,1,7,WOODC,WOODPLANKS),b("BookCase",-19,-17,-15,-6,1,19,WOOD_D,WOOD),b("ArmChair",5,12,-15,-8,1,5,RED,WOOD),
     b("FireWood",14,18,10,15,1,6,WOODC,WOOD),
     l("FireLight",10,1,6,14,0.45,FIRE),l("LampInside",0,0,14,14,0.2),l("LampBed",-5,9,9,8,0.2),l("LampDoor",-11,-26,15,14,0.3)])
# 6 Boathouse: open to the sea, with a jetty and the sailing boat
b,l=voxels((-33,-1,-99.2),.4)
jetty,jl=voxels((-33,-5.4,-120),.4)
jetty2,jl2=voxels((-18.3,-5.4,-120),.4) # second jetty east of the sailboat (Schrootexpeditie)
boat,bl=voxels((-30.5,-5,-128),.4)
wreck,_=voxels((-31,-5.4,-127),.4)
upgrades["Boathouse"]=(
    [b("Floor",-24,23,-20,19,0,0,GREY_D,WOODPLANKS),b("WallBack",-22,24,18,19,1,20,WOOD_D,WOODPLANKS),b("WallEast",-22,-20,-20,19,1,24,WOOD_D,WOODPLANKS),
     b("WallWest",24,26,-20,19,1,12,WOOD_D,WOODPLANKS),b("FrontEast",-23,-17,-20,-19,1,24,WOOD_D,WOODPLANKS),b("FrontWest",18,25,-20,-19,1,10,WOOD_D,WOODPLANKS),
     b("Roof",-25,3,-13,20,30,32,MOSS,GRASS),b("Crate",8,14,6,12,1,7,WOOD_D,WOOD),
     wreck("SunkenHull",-9,9,-24,24,2,10,WOOD_D,WOODPLANKS)],
    [b("Floor",-24,23,-20,19,0,0,WOODC,WOODPLANKS),b("WallBack",-24,23,18,19,1,25,RED,WOODPLANKS),b("WallEast",-24,-23,-18,17,1,24,RED,WOODPLANKS),
     b("WallWest",22,23,-18,17,1,24,RED,WOODPLANKS),b("FrontEast",-24,-18,-20,-19,1,24,RED,WOODPLANKS),b("FrontWest",17,23,-20,-19,1,24,RED,WOODPLANKS),
     b("FrontTop",-17,16,-20,-19,22,30,RED,WOODPLANKS),b("Roof",-27,26,-23,21,31,33,c(76,98,124),SLATE),
     b("SmallBoat",-16,-5,-14,15,1,10,WOODC,WOODPLANKS),b("Bench",14,19,-2,13,1,8,WOODC,WOODPLANKS),b("Crates",14,19,-15,-10,1,9,WOODC,WOOD),
     b("Barrel",-21,-16,-17,-12,1,7,WOODC,WOOD),
     l("LampFront",3,-6,16,16,0.35),l("LampBack",3,8,16,16,0.35),l("LampEast",-21,-26,14,12,0.25),l("LampWest",20,-26,14,12,0.25),
     jetty("Jetty",6,17,-44,31,10,11,WOODC,WOODPLANKS)]+
    [jetty(f"JettyPost{n}",i-1,i+1,j-1,j+1,0,16,WOOD_D,WOOD) for n,(i,j) in enumerate([(i,j) for i in (6,17) for j in (-42,-24,-6,12)])]+
    [jetty2("JettyEast",6,17,-44,31,10,11,WOODC,WOODPLANKS)]+
    [jetty2(f"JettyEastPost{n}",i-1,i+1,j-1,j+1,0,16,WOOD_D,WOOD) for n,(i,j) in enumerate([(i,j) for i in (6,17) for j in (-42,-24,-6,12)])]+
    [jl2("JettyEastLampA",15,-42,24,12,0.3),jl2("JettyEastLampB",15,12,24,12,0.3)]+
    [jl("JettyLampA",15,-42,24,12,0.3),jl("JettyLampB",15,12,24,12,0.3),
     boat("SailboatDeck",-8,7,-20,25,0,5,WOODC,WOODPLANKS),boat("SailboatBow",-5,4,-27,-10,0,10,c(47,95,144),WOODPLANKS),
     boat("SailboatEast",-10,-9,-18,26,0,10,c(47,95,144),WOODPLANKS),boat("SailboatWest",8,9,-18,26,0,10,c(47,95,144),WOODPLANKS),
     boat("SailboatStern",-8,7,26,26,0,10,c(47,95,144),WOODPLANKS),boat("SailboatCabin",-6,5,-9,3,6,15,WHITE,WOODPLANKS),
     boat("SailboatMast",-1,0,-13,-12,11,66,WOODC,WOOD),bl("SailboatLamp",0,22,17,12,0.3)])
# 2 Smithy: the voxel model (Config/LobbyModels) hides these blocks; they stay for collisions, lights and prompts
SX,SZ=0,0 # in its own space (LOCAL)
def smithy(name,size,off,color,material=PLASTIC,**kw): return part(name,size,(SX+off[0],off[1],SZ+off[2]),color,material,**kw)
def lamp(name,off,rng,bright,color): return smithy(name,(0.2,0.2,0.2),off,color,NEON,props={"Transparency":1,"CanCollide":False,"CanQuery":False},children=[light(rng,bright,color)])
HIDDEN={"Transparency":1,"CanCollide":False,"CanQuery":False}
upgrades["Smithy"]=(
    [smithy("Floor",(16,0.4,12.8),(0,0.2,0),GREY_D,COBBLE),
     smithy("WallBack",(16,4,1.2),(0,2.4,5.8),GREY,BRICK),
     smithy("WallLeft",(1.2,3.6,6.8),(-7.4,2.2,1.8),GREY,BRICK),smithy("WallRight",(1.2,6,6.8),(7.4,3.4,1.8),GREY,BRICK),
     smithy("PostLeft",(1.2,4.4,1.2),(-7.4,2.6,-6),WOOD_D,WOOD),smithy("PostRight",(1.2,10,1.2),(7.4,5.4,-6),WOOD_D,WOOD),
     smithy("Furnace",(5.6,5,4.4),(4.2,2.9,3),GREY_D,BRICK),
     smithy("Rubble",(5,1.4,4),(-2,1.1,-1),MOSS,GRASS)],
    [smithy("Floor",(16,0.4,12.8),(0,0.2,0),GREY_D,COBBLE),
     smithy("WallBack",(16,10.4,1.2),(0,5.6,5.8),GREY_L,BRICK),
     smithy("WallLeft",(1.2,10.4,6.8),(-7.4,5.6,1.8),GREY_L,BRICK),smithy("WallRight",(1.2,10.4,6.8),(7.4,5.6,1.8),GREY_L,BRICK),
     smithy("PostLeft",(1.2,10.4,1.2),(-7.4,5.6,-6),WOOD_D,WOOD),smithy("PostRight",(1.2,10.4,1.2),(7.4,5.6,-6),WOOD_D,WOOD),
     smithy("Roof",(18.4,1,16.4),(0,12,-0.4),c(76,98,124),SLATE),
     smithy("Furnace",(5.6,5.8,4.4),(4.2,3.3,3),c(150,80,60),BRICK),smithy("Chimney",(3.2,13,2.8),(4.2,12.7,3.8),c(150,80,60),BRICK),
     smithy("Bellows",(2.2,3,4),(0.2,1.9,3.2),WOODC,WOOD),smithy("Bench",(5.2,2.6,2),(-4.2,1.7,4.2),WOODC,WOODPLANKS),
     smithy("WaterBarrel",(3.4,2.8,3.4),(-5,1.8,-3.2),WOODC,WOOD),smithy("IronBarrel",(2.2,3.2,2.2),(6,2,-2.8),WOODC,WOOD),
     smithy("Anvil",(3.4,2.6,1.8),(0,1.7,-3.2),c(90,95,108),METAL),
     smithy("ChestSpot",(1,0.2,1),(0,3.1,-3.2),WOODC,WOOD,props=HIDDEN),
     smithy("QuenchSpot",(0.2,0.2,0.2),(-5,3,-3.2),WOODC,WOOD,props=HIDDEN),
     smithy("SmokeSpot",(0.6,0.2,0.6),(4.2,19.2,3.8),WOODC,WOOD,props=HIDDEN),
     lamp("FireSpot",(4.2,3,1.4),16,0.45,c(255,140,50)),
     lamp("LampLeft",(-5.6,7,-6.2),12,0.16,WARM),lamp("LampRight",(5.6,7,-6.2),12,0.16,WARM)])
# 3 Workbench: an open shed
WX,WZ=0,0 # in its own space (LOCAL)
def shed(name,size,off,color,material=WOOD): return part(name,size,(WX+off[0],off[1],WZ+off[2]),color,material)
upgrades["Workbench"]=(
    [shed("Floor",(14,0.4,11.2),(0,0.2,0),GREY_D,COBBLE),shed("WallBack",(14,4.4,1.2),(0,2.4,5),GREY,BRICK),
     shed("WallEast",(1.2,3,4.4),(6.4,1.9,2.2),GREY,BRICK),shed("WallWest",(1.2,3,4.4),(-6.4,1.9,2.2),GREY,BRICK),
     shed("Post",(1.2,8.8,1.2),(-6.4,4.6,-5.2),WOOD_D),
     shed("RoofLow",(6.5,3,8.8),(3.4,1.9,-0.4),MOSS,GRASS),shed("RoofHigh",(6.5,7,8.8),(-3.4,3.9,-0.4),MOSS,GRASS)],
    [shed("Floor",(14,0.4,11.2),(0,0.2,0),GREY_D,COBBLE),shed("WallBack",(14,9.2,1.2),(0,5,5),GREY_L,BRICK),
     shed("WallEast",(1.2,8.4,4.8),(6.4,4.6,2.2),WOODC,WOODPLANKS),shed("WallWest",(1.2,8.4,4.8),(-6.4,4.6,2.2),WOODC,WOODPLANKS),
     shed("PostEast",(1.2,9.6,1.2),(6.4,5.2,-5.2),WOOD_D),shed("PostWest",(1.2,9.6,1.2),(-6.4,5.2,-5.2),WOOD_D),
     shed("Roof",(16.4,1,14),(0,10,-0.6),c(76,98,124),SLATE),
     shed("Bench",(10.4,3.6,3.2),(0,2.2,-0.6),WOODC,WOODPLANKS),
     shed("Barrel",(2.2,3,2.2),(5.2,1.9,-3.4),WOODC),shed("Crate",(2,2,2),(-4.8,1.4,3),WOODC,WOODPLANKS),
     glow("LampEast",(WX+2.8,7.3,WZ-3.2),12,0.3),glow("LampWest",(WX-2.8,7.3,WZ-3.2),12,0.3)])
# 4 Paths and stairs
def stairs(x,y,z,up=1): # climbs towards +Z, or -Z with up=-1
    s=[part(f"Step{n}",(5.6,0.8,3.2+2.8-n*1.2),(x,y+0.4+n*0.8,round(z+up*(3.2-2.8+n*1.2)/2,3)),GREY_L,COBBLE) for n in range(5)]
    return s+[part("StairSide",(1.2,3,6.8),(x+sx,y+1.5,round(z-up*0.2,3)),GREY_L,COBBLE) for sx in (-3.4,3.4)]
STAIRS=stairs(60,0,36.8)+stairs(60,4,44.8)
import math
def yawed(p,deg): # turns a part around its own middle
    a=math.radians(deg); cs,sn=math.cos(a),math.sin(a)
    p["Properties"]["CFrame"]["CFrame"]["orientation"]=[[round(cs,6),0,round(sn,6)],[0,1,0],[round(-sn,6),0,round(cs,6)]]
    return p
def lane_block(name,x0,z0,x1,z1,color,material,width=5):
    length=math.hypot(x1-x0,z1-z0)
    return yawed(part(name,(width,0.2,length),((x0+x1)/2,0.05,(z0+z1)/2),color,material),math.degrees(math.atan2(x1-x0,z1-z0)))
# The three lanes from the square (radius 38 around the lighthouse); same lines as paths() in Config/LobbyModels
LANES=[("LaneSouth",0,-63,0,-39),("LaneHill",27,27,60,30),("LaneCliff",27,-27,75,-39)]
upgrades["PathsAndStairs"]=(
    STAIRS+[yawed(part("ThicketHill",(7,2.8,6),(56,1.4,30),MOSS,GRASS),85),yawed(part("ThicketCliff",(7,2.8,6),(51,1.4,-33),MOSS,GRASS),104)],
    STAIRS+[lane_block(*lane,c(150,140,120),COBBLE) for lane in LANES]+
    [glow("StairLamp",(60+sx,y,z),12,0.3) for y,z in ((4.9,33.6),(8.9,41.6)) for sx in (-3.4,3.4)])
# Kraaienmarkt (in place of the old garden): a market stall with the crow trader on its counter
b,l=voxels((0,0,0),.3) # in its own space (LOCAL); assets/blender/island_shapes_g.py
def hidden(p):
    p["Properties"].update(HIDDEN)
    return p
upgrades["Garden"]=(
    [b("Counter",-16,15,-12,-9,0,10,WOOD_D,WOOD),b("BackWall",-16,15,9,9,0,16,WOOD_D,WOODPLANKS),
     b("PostWest",-17,-16,-14,-13,0,18,WOOD_D,WOOD),b("PostBackWest",-17,-16,8,9,0,30,WOOD_D,WOOD),b("PostBackEast",15,16,8,9,0,30,WOOD_D,WOOD),
     b("FallenAwning",-19,12,-17,-10,0,4,RED,FABRIC),b("Crates",18,23,-7,-2,0,5,WOOD_D,WOODPLANKS)],
    [b("Counter",-16,15,-12,-9,0,11,WOODC,WOOD),b("BackWall",-16,15,9,9,0,30,WOODC,WOODPLANKS)]+
    [b(f"Post{n}",i,i+1,j,j+1,0,30,WOOD_D,WOOD) for n,(i,j) in enumerate(((-17,-14),(15,-14),(-17,8),(15,8)))]+
    [b("Awning",-19,18,-17,10,31,36,RED,FABRIC),b("Crates",18,23,-7,5,0,11,WOODC,WOODPLANKS),b("Scrap",-26,-18,-7,3,0,4,c(120,80,60),METAL),
     b("SignPost",-21,-21,-19,-19,0,22,WOOD_D,WOOD),b("Sign",-27,-15,-20,-20,15,23,WOODC,WOODPLANKS),
     hidden(b("CrowSpot",-1,0,-11,-10,19,27)), # the crow stands here: RerollService puts the prompt on it
     l("LampWest",-18,-16,24,14,0.18),l("LampEast",17,-16,24,14,0.18)])
# Potion hut beside the lane to the cliff (assets/blender/island_shapes_k.py); closed, the frog stands in front
b,l=voxels((0,0,0),.4) # in its own space (LOCAL)
BREW=c(180,124,255)
upgrades["PotionHut"]=(
    [b("WallBack",-11,10,10,13,0,9,GREY,BRICK),b("WallLow",-11,3,-4,9,0,6,GREY,BRICK),b("FallenRoof",-22,-8,-9,12,0,9,c(60,38,112),FABRIC),
     b("OldCauldron",2,9,-22,-13,0,8,c(120,80,60),METAL)],
    [b("Walls",-11,10,-5,13,0,15,WOODC,WOODPLANKS),b("Roof",-13,14,-7,16,16,24,c(94,62,166),SLATE),b("RoofTop",-6,12,-2,11,25,38,c(94,62,166),SLATE),b("Chimney",-13,-8,6,11,16,38,c(151,80,60),BRICK),
     b("Cauldron",-5,4,-22,-13,0,8,c(33,31,38),METAL),b("Stand",-4,3,-13,-7,0,3,WOODC,WOODPLANKS),b("Rack",14,17,-6,5,0,16,WOOD_D,WOODPLANKS),
     b("Crates",-18,-12,-4,7,0,5,WOODC,WOODPLANKS),b("SignPost",-11,-11,-18,-18,0,13,WOOD_D,WOOD),
     hidden(b("PotionSpot",-2,1,-11,-9,4,12)), # the frog stands here: PotionShopService puts the prompt on it
     hidden(b("BrewSpot",-1,0,-18,-17,7,7)), # bubbles rise from here (lobby/client/FrogBrewer)
     l("LampWest",13,-7,12,13,0.25),l("LampEast",-14,-7,12,13,0.25),l("BrewLight",0,-17,11,10,0.35,BREW),l("FireLight",0,-23,2,7,0.25,FIRE)])
# 9 Radio tower (on the hill, top at y=8): hut and mast
h,hl=voxels((54.2,8,57),.4)
m,ml=voxels((62.6,8,63.4),.5)
BEACON=c(255,60,50)
upgrades["RadioTower"]=(
    [h("Floor",-9,8,-8,7,0,0,WOOD_D,WOODPLANKS),h("WallBack",-9,8,7,7,1,14,WOOD_D,WOODPLANKS),h("WallEast",-9,-9,-8,7,1,14,WOOD_D,WOODPLANKS),
     h("WallWest",8,8,-8,7,1,8,WOOD_D,WOODPLANKS),h("Boards",-9,8,-10,-8,1,12,WOOD_D,WOOD),h("FallenRoof",2,15,-9,7,1,8,MOSS,GRASS),
     m("MastStump",-8,7,-8,7,0,14,c(150,90,60),METAL),m("FallenMast",8,26,3,11,0,7,c(150,90,60),METAL)],
    [h("Floor",-9,8,-8,7,0,0,WOODC,WOODPLANKS),h("WallBack",-9,8,7,7,1,20,c(47,95,144),WOODPLANKS),h("WallEast",-9,-9,-8,7,1,20,c(47,95,144),WOODPLANKS),
     h("WallWest",8,8,-8,7,1,20,c(47,95,144),WOODPLANKS),h("FrontEast",-9,-4,-8,-8,1,20,c(47,95,144),WOODPLANKS),h("FrontWest",3,8,-8,-8,1,20,c(47,95,144),WOODPLANKS),
     h("FrontTop",-3,2,-8,-8,17,20,c(47,95,144),WOODPLANKS),h("Roof",-11,10,-10,9,21,24,c(76,98,124),SLATE),
     h("Table",-7,6,2,6,1,14,WOODC,WOODPLANKS),h("Crate",5,9,-13,-9,0,4,WOODC,WOOD),
     hl("LampInside",0,-2,17,11,0.25),hl("LampDoor",-7,-11,14,12,0.3),hl("DialLight",-2,1,11,6,0.2,c(80,220,160)),
     m("MastFoot",-8,7,-8,7,0,24,RED,METAL),m("MastMiddle",-5,4,-5,4,25,33,WHITE,METAL),m("Platform",-7,6,-7,6,34,34,WOODC,WOODPLANKS),
     m("MastTop",-4,3,-4,3,35,74,RED,METAL),
     ml("Beacon",0,0,83,16,0.35,BEACON),ml("MastLight",0,-13,40,24,0.3),ml("MastLightLow",0,-13,16,18,0.25)])
# 10 Arsenal: you can walk in; the weapons on the racks: Config/LobbyModels
b,l=voxels((0,0,0),.4) # in its own space (LOCAL)
def arsenal(top,color):
    west,east,front,back=top
    return [b("Floor",-17,16,-15,14,0,0,GREY_D,COBBLE),b("Doorstep",-6,5,-18,-16,0,0,GREY_D,COBBLE),
     b("WallBack",-17,16,12,14,1,back,color),b("WallEast",-17,-15,-15,14,1,east,color),b("WallWest",14,16,-15,14,1,west,color),
     b("FrontEast",-17,-6,-15,-13,1,front,color),b("FrontWest",5,16,-15,-13,1,front,color)]+[
     b(f"Tower{n}",i,i+3,j,j+3,1,front,color) for n,(i,j) in enumerate(((-18,-16),(14,-16),(-18,12),(14,12)))]
upgrades["Arsenal"]=(
    arsenal((8,12,9,13),GREY)+[b("Beam",-10,5,-3,2,1,9,WOOD_D,WOOD),b("CrateOld",3,8,1,7,1,6,WOOD_D,WOOD)],
    arsenal((29,29,29,29),GREY_L)+[b("FrontTop",-5,4,-15,-13,19,29,GREY_L),b("Roof",-17,16,-15,14,25,26,GREY_L),
     b("RackBack",-13,12,9,11,2,21,WOODC,WOODPLANKS),b("RackEast",-14,-12,-7,8,2,21,WOODC,WOODPLANKS),b("RackWest",11,13,-7,8,2,21,WOODC,WOODPLANKS),
     b("Crates",-13,-9,-12,-8,1,8,WOODC,WOOD),b("Keg",7,12,-12,-7,1,7,WOODC,WOOD),
     l("LampInside",0,-2,19,13,0.1),l("LampBack",0,5,14,11,0.04),l("LampEast",-8,-20,14,12,0.15),l("LampWest",7,-20,14,12,0.15)])
# Campfire plaza
b,l=voxels((0,0,0),.4) # in its own space (LOCAL)
PLAZA=[b("PlazaMiddle",-16,15,-16,15,0,0,c(150,140,120),COBBLE),b("PlazaNorthSouth",-9,8,-20,19,0,0,c(150,140,120),COBBLE),b("PlazaEastWest",-20,19,-9,8,0,0,c(150,140,120),COBBLE)]
FIRE_PIT=b("FirePit",-6,5,-6,5,1,4,GREY,SLATE)
upgrades["Campfire"]=(
    PLAZA+[FIRE_PIT,b("OldLogA",-17,-7,-16,-9,1,3,WOOD_D,WOOD),b("OldLogB",8,14,6,12,1,3,WOOD_D,WOOD),b("OldPost",13,14,13,14,1,12,WOOD_D,WOOD)],
    PLAZA+[FIRE_PIT,b("FireLogs",-4,3,-4,3,5,16,WOOD_D,WOOD)]+
    [b(f"Bench{n}",i,i+5,j,j+5,1,4,WOODC,WOOD) for n,(i,j) in enumerate(((7,7),(-13,7),(-13,-13),(7,-13)))]+
    [b(f"LightPost{n}",i,i+1,j,j+1,1,21,WOOD_D,WOOD) for n,(i,j) in enumerate(((13,13),(-15,13),(-15,-15),(13,-15)))]+
    [l("FireSpot",0,0,6,20,0.5,FIRE),l("SmokeSpot",0,0,19,0,0)]+
    [l(f"StringLight{n}",i,j,14,13,0.2) for n,(i,j) in enumerate(((0,14),(0,-14),(14,0),(-14,0)))])
# Wizard tower (cliff top at y=8, in place of the old cliff cannon), with stairs over the rock step;
# assets/blender/island_shapes_h.py. The tower is closed: one standing cylinder.
b,l=voxels((75,7.92,-71),.4)
MAGIC=c(180,124,255)
def tower_cyl(name,r,y0,y1,x,z,color,material):
    p=part(name,(y1-y0,2*r,2*r),(x,(y0+y1)/2,z),color,material)
    p["Properties"]["Shape"]={"Enum":2}
    p["Properties"]["CFrame"]["CFrame"]["orientation"]=[[0,-1,0],[1,0,0],[0,0,1]] # the cylinder stands up
    return p
def battery(high,low):
    import math
    walls=[]
    for n in range(8): # the wall around the sea side
        a=math.radians(188+n*23.4)
        i,j=round(math.cos(a)*18.6),round(math.sin(a)*18.6)
        walls.append(b(f"Wall{n}",i-3,i+2,j-3,j+2,2,low if n in (3,4) else high,GREY_L,BRICK))
    return [b("Deck",-15,14,-15,14,0,1,GREY_D,COBBLE),b("DeckFront",-9,8,-20,19,0,1,GREY_D,COBBLE),b("DeckSide",-20,19,-9,8,0,1,GREY_D,COBBLE)]+walls
CLIFF_STAIRS=stairs(75,0,-44.8,-1)+stairs(75,4,-51.8,-1)
TOWER_X,TOWER_Z=75,-71-6*.4 # middle of the tower: voxel (0, -6)
upgrades["CliffCannon"]=(
    CLIFF_STAIRS+battery(4,3)+[tower_cyl("TowerStump",3.4,8.72,7.92+12,TOWER_X,TOWER_Z,GREY,SLATE),b("FallenRoof",8,22,0,12,2,6,c(60,38,112),FABRIC),
     b("Rubble",-6,6,-20,-8,2,4,GREY,SLATE)],
    CLIFF_STAIRS+battery(8,8)+[tower_cyl("Tower",3.4,8.72,7.92+22.8,TOWER_X,TOWER_Z,GREY,SLATE),tower_cyl("Balcony",4.25,7.92+18.4,7.92+19.2,TOWER_X,TOWER_Z,GREY_D,SLATE),
     b("Lectern",-3,2,16,20,2,9,WOODC,WOOD),b("OrbStand",4,7,16,19,2,12,c(57,62,74),METAL),b("Cauldron",-14,-7,6,12,2,7,c(57,62,74),METAL),
     b("Books",7,12,12,15,2,6,RED,WOOD),
     hidden(b("WizardSpot",-2,1,11,14,2,15)), # the wizard stands here: WizardService puts the prompt on it
     l("LampDoor",0,6,8,14,0.4,MAGIC),l("LampOrb",6,18,11,10,0.3,c(111,230,255)),l("LampTop",0,-6,40,22,0.35,MAGIC)]+
    [glow("StairLamp",(75+sx,y,z),12,0.3) for y,z in ((4.9,-41.6),(8.9,-48.6)) for sx in (-3.4,3.4)])

# 14 Lighthouse (broken until the very end; the lamp on top is upgrade 7); it stays closed
def cyl(name,r,y0,y1,color,material=PLASTIC,props=None):
    p=part(name,(y1-y0,2*r,2*r),(0,(y0+y1)/2,0),color,material,props=props)
    p["Properties"]["Shape"]={"Enum":2}
    p["Properties"]["CFrame"]["CFrame"]["orientation"]=[[0,-1,0],[1,0,0],[0,0,1]] # the cylinder stands up
    return p
b,l=voxels((0,0,0),.65)
TOWER_FOOT=[cyl("Base",10.4,0,2.6,GREY_D,COBBLE),b("Steps",-5,4,-19,-17,0,1,GREY_D,COBBLE)]
upgrades["Lighthouse"]=(
    TOWER_FOOT+[cyl("Tower",7.8,2.6,39.65,GREY,BRICK),b("Door",-4,3,-13,-12,4,18,WOOD_D,WOOD)],
    TOWER_FOOT+[cyl("Tower",7.8,2.6,46.8,WHITE,SMOOTH),b("Door",-4,3,-13,-12,4,18,WOODC,WOOD),cyl("Gallery",10.4,46.8,48.1,GOLD,METAL),
     cyl("LampHouse",4.55,48.1,56.55,c(200,220,230),GLASS,props={"Transparency":0.5}),cyl("Roof",4.9,56.55,62.4,GOLD,METAL),
     l("LampCore",0,0,81,60,0.4)])
# 7 Lamp: on the rim of the broken tower; everything stays inside the restored tower, which hides it later
b,l=voxels((0,39.65,0),.52)
upgrades["LighthouseLamp"]=(
    [b("Boards",-11,10,-2,1,0,0,WOOD_D,WOOD),b("OldLamp",-3,2,6,11,1,10,GREY_D,METAL),l("OldLampGlow",-1,5,4,16,0.6)],
    [b("Deck",-12,11,-12,11,0,1,WOODC,WOODPLANKS),b("LampGlass",-5,4,-5,4,2,11,c(200,220,230),GLASS),b("LampRoof",-6,5,-6,5,12,15,RED,SMOOTH),
     l("LampCore",0,0,8,16,0.6)]) # weak: it sits inside the restored tower and lit it far too bright
# Trophy hall: you can walk in; the statues on the plinths and the ranking: TrophyHallController
b,l=voxels((0,0,0),.4) # in its own space (LOCAL)
PLINTHS=[(i,j) for i in (-22,17) for j in (-19,-11,-3,5,13)]+[(i,19) for i in (-15,-3,9)]
def hall(top,back,left,right):
    return [b("Floor",-25,25,-28,27,0,0,GREY_D,COBBLE),b("WallBack",-25,25,25,27,1,back,top),b("WallLeft",-25,-23,-28,24,1,left,top),
     b("WallRight",23,25,-28,24,1,right,top),b("FrontLeft",-25,-5,-28,-26,1,min(left,right,29),top),b("FrontRight",5,25,-28,-26,1,min(left,right,29),top)]
upgrades["TrophyHall"]=(
    hall(GREY,14,16,8)+[b(f"Plinth{n}",i,i+5,j,j+5,1,4 if n%3!=1 else 1,GREY_D,SLATE) for n,(i,j) in enumerate(PLINTHS)],
    hall(GREY_L,29,29,29)+[b("FrontTop",-4,4,-28,-26,18,29,GREY_L),b("Roof",-27,27,-30,29,30,33,c(76,98,124),SLATE)]+
    [b(f"Plinth{n}",i,i+5,j,j+5,1,4,GREY_D,SLATE) for n,(i,j) in enumerate(PLINTHS)]+
    [l(f"Lantern{n}",i,j,19,16,0.25) for n,(i,j) in enumerate(((-12,-16),(12,-16),(-12,6),(12,6)))]+
    [l("LampDoorLeft",-6,-30,9,12,0.3),l("LampDoorRight",6,-30,9,12,0.3)])

# same order as Config/Upgrades (PathsAndStairs comes back together with Boathouse)
ORDER=["Harbor","Smithy","Workbench","Boathouse","PathsAndStairs","Garden","CliffCannon","LighthouseLamp","PotionHut","RadioTower","Arsenal","KeeperHouse","Campfire","TrophyHall","Lighthouse"]
# Spots that are built in their own space get the position and turn of Config/LobbyModels (one source)
import re
LOCAL={"Smithy","Workbench","KeeperHouse","Garden","PotionHut","Arsenal","Campfire","TrophyHall"}
import os
CONFIG=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),"..","src","shared","Config","LobbyModels.luau"),encoding="utf-8").read()
def spot_of(uid):
    m=re.search(r"\n\t\t"+uid+r" = \{\s*\n\t\t\tposition = v\(([^)]*)\)[^\n]*\n(?:\t\t\tturn = ([-\d.]+))?",CONFIG)
    assert m,uid
    return [float(n) for n in m.group(1).split(",")],float(m.group(2) or 0)
def moved(item,pos,deg):
    a=math.radians(deg); cs,sn=math.cos(a),math.sin(a)
    ry=[[cs,0,sn],[0,1,0],[-sn,0,cs]]
    props=item.get("Properties",{})
    if "CFrame" in props:
        cf=props["CFrame"]["CFrame"]; x,y,z=cf["position"]; r=cf["orientation"]
        cf["position"]=[round(pos[0]+cs*x+sn*z,3),round(pos[1]+y,3),round(pos[2]-sn*x+cs*z,3)]
        cf["orientation"]=[[round(sum(ry[i][k]*r[k][j] for k in range(3)),6) for j in range(3)] for i in range(3)]
    for child in item.get("Children",[]):
        moved(child,pos,deg)
    return item
# The square around the lighthouse: what you walk against (benches, planters, lamps) and the lamp lights,
# from the items of LobbyModels.square (the floor itself is flat, it needs no blocks)
SQUARE=[(m.group(1),m.group(2),float(m.group(3)),float(m.group(4) or 0)) for m in
    re.finditer(r'\{ spot = "(\w+)", kind = "(\w+)", at = ([-\d.]+)(?:, r = ([-\d.]+))? \}',CONFIG)]
def square_blocks(uid):
    broken,restored=[],[]
    for spot,kind,at,r in SQUARE:
        if spot!=uid: continue
        a=math.radians(at); x,z=round(math.sin(a)*r,3),round(math.cos(a)*r,3)
        if kind=="Planter":
            for state in (broken,restored):
                state.append(yawed(part("SquarePlanter",(4.2,1.5,4.2),(x,0.75,z),GREY,BRICK),at))
                state.append(part("SquareTree",(1,7,1),(x,4,z),WOOD_D,WOOD))
        elif kind=="Bench":
            for state in (broken,restored):
                state.append(yawed(part("SquareBench",(5.2,1.5,1.6),(x,0.75,z),WOOD_D,WOOD),at))
        elif kind=="Lamp":
            for state in (broken,restored):
                state.append(part("SquareLampPost",(0.6,6,0.6),(x,3,z),WOOD_D,WOOD))
            restored.append(glow("SquareLamp",(x,6.6,z),16,0.6))
    return broken,restored
upmodels=[]
for uid in ORDER:
    broken,restored=upgrades[uid]
    spot=model(uid,[model("Broken",broken),model("Restored",restored)])
    if uid in LOCAL:
        for child in spot["Children"]:
            moved(child,*spot_of(uid))
    for state,blocks in zip(("Broken","Restored"),square_blocks(uid)):
        [c for c in spot["Children"] if c["Name"]==state][0]["Children"].extend(blocks)
    upmodels.append(spot)

# Along the lane to the harbour, at the harbour, beside the lanes to the hill and cliff, on the edge of the square
lanterns=[(-5,-62),(5,-62),(-5,-46),(5,-46),(-14,-112),(14,-112),(22.2,28.4),(28.4,22.2),(28.4,-22.2),(22.2,-28.4),(-12.7,31.5),(-29.5,20.6),(70,-52),(12.7,31.5),(33.5,-12),(-26.8,-24.1)]
lant=[]
for i,(x,z) in enumerate(lanterns):
    lant.append(model(f"Lantern{i+1}",[part("Post",(0.6,6,0.6),(x,3,z),WOOD_D,WOOD),
        part("LanternGlow",(1.4,1.4,1.4),(x,6.6,z),WARM if i%2==0 else TURQ,NEON,children=[light(18,1.5,WARM if i%2==0 else TURQ)])]))

# The ghost fisherman by the lighthouse door (LobbyModels.fisher): his crate is solid
FISHER=[float(n) for n in re.search(r"\n\tfisher = \{\s*\n\t\tmodel = [^\n]*\n\t\tposition = v\(([^)]*)\)",CONFIG).group(1).split(",")]
# The notice board with assignments (LobbyModels.questBoard): solid; the server puts the prompt on it
BOARD=re.search(r"old = \"QuestBoardOld\",\n\t\tposition = v\(([^)]*)\)[^\n]*\n\t\tturn = (-?[\d.]+)",CONFIG)
BOARD_AT=[float(n) for n in BOARD.group(1).split(",")]
# The lucky wheel (LobbyModels.luckyWheel): solid; the server puts the prompt on it
WHEEL=re.search(r"old = \"LuckyWheelOld\",\n\t\tposition = v\(([^)]*)\)[^\n]*\n\t\tturn = (-?[\d.]+)",CONFIG)
WHEEL_AT=[float(n) for n in WHEEL.group(1).split(",")]
# The finds corner (LobbyModels.findsCorner): a floor, posts, a roof and the cabinet with the table; the server puts the prompt on the cabinet
FINDS=re.search(r"old = \"FindsCornerOld\",\n\t\tposition = v\(([^)]*)\)[^\n]*\n\t\tturn = (-?[\d.]+)",CONFIG)
FINDS_AT,FINDS_TURN=[float(n) for n in FINDS.group(1).split(",")],float(FINDS.group(2))
def finds(name,size,at): # `at`: from the middle of its floor
    a=math.radians(FINDS_TURN); cs,sn=math.cos(a),math.sin(a)
    pos=(FINDS_AT[0]+at[0]*cs+at[2]*sn,FINDS_AT[1]+at[1],FINDS_AT[2]-at[0]*sn+at[2]*cs)
    return yawed(part(name,size,pos,WOOD_D,WOOD,props={"Transparency":1}),FINDS_TURN)
# The shop boat and the support board (LobbyModels.shopBoat and supportBoard): only what you walk against
def spot_blocks(name,blocks): # (part name, size, middle from the spot)
    m=re.search(name+r" = \{\n(?:\t\t(?:model|keeper) = [^\n]*\n)+\t\tposition = v\(([^)]*)\)[^\n]*\n\t\tturn = (-?[\d.]+)",CONFIG)
    at,turn=[float(n) for n in m.group(1).split(",")],float(m.group(2))
    a=math.radians(turn); cs,sn=math.cos(a),math.sin(a)
    return [yawed(part(n,size,(round(at[0]+x*cs+z*sn,3),at[1]+y,round(at[2]-x*sn+z*cs,3)),WOOD_D,WOOD,props={"Transparency":1}),turn) for n,size,(x,y,z) in blocks]
island=[
 *spot_blocks("shopBoat",[("ShopHull",(21,4,10),(0,2,0)),("ShopStall",(13.6,8.6,8),(1.6,8.2,0)),("ShopAwning",(15.2,2.4,11),(1.6,13.2,-0.8))]),
 *spot_blocks("supportBoard",[("SupportBoard",(9,10,1),(0,5,0.15))]),
 finds("FindsFloor",(13.4,0.4,5),(0,0.2,0)),
 finds("FindsCabinet",(12.6,6.8,2),(0,3.8,1.3)),
 finds("FindsRoof",(14.8,1.6,6),(0,8.2,0)),
 *[finds("FindsPost",(0.5,7,0.5),(sx*6.45,3.5,-1.85)) for sx in (-1,1)],
 *[finds("FindsRail",(0.3,2.4,3.4),(sx*6.45,1.2,0)) for sx in (-1,1)],
 yawed(part("LuckyWheel",(7.6,9.6,2),(WHEEL_AT[0],WHEEL_AT[1]+4.8,WHEEL_AT[2]),WOOD_D,WOOD,props={"Transparency":1}),float(WHEEL.group(2))),
 yawed(part("QuestBoard",(6.8,6.4,1),(BOARD_AT[0],BOARD_AT[1]+3.2,BOARD_AT[2]),WOOD_D,WOOD,props={"Transparency":1}),float(BOARD.group(2))),
 part("Sea",(1400,1,1400),(0,-3.5,0),c(30,150,150),GLASS,props={"Transparency":0.25}),
 part("SeaGlow",(1400,1,1400),(0,-7,0),c(10,80,85),NEON),
 part("Path",(6,0.2,26),(0,0.1,-51),DIRT,GROUND), # the lane to the harbour, from the edge of the square
 part("FisherCrate",(2.6,2.25,2.1),(FISHER[0],FISHER[1]+1.12,FISHER[2]),WOOD_D,WOOD,props={"Transparency":1}), # the ghost fisherman sits on it (lobby/client/GhostFisher)
 # your fishing boat (StoryBoat of tools/generate_story_maps.py; its feet on y -4, bow to the sea)
 part("OldRowboat",(6,1.8,14),(-8.8,-2.9,-122),WOOD_D,WOODPLANKS),
 part("RowboatSeat",(5,1,1),(-8.8,-1.5,-122),WOODC,WOOD),
 part("RowboatMast",(1,8,1),(-8.8,2,-126),WOODC,WOOD,props={"Transparency":1}),
 part("RowboatLantern",(1,1,1),(-8.8,6.2,-126),WARM,NEON,props={"CanCollide":False,"CanQuery":False},children=[light(16,0.6,WARM)]),
 part("FallenFenceA",(8,1,1),(-20,0.5,-70),WOOD_D,WOOD),
 part("MossRockA",(5,3,4),(30,1.5,-80),GREY,SLATE),
 part("MossRockB",(6,4,5),(-80,2,0),GREY,SLATE),
 part("Spawn",(8,1,8),(0,0.5,-64),GREY_L,PLASTIC,cls="SpawnLocation",props={"Neutral":True,"Duration":0,"Transparency":1,"CanCollide":False,"CanQuery":False,"CastShadow":False}),
]
# The ground: columns from tools/island_ground.py, merged into blocks (grass keeps its tween in IslandNature)
import sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import island_ground
grass,sand,rock=[],[],[]
for kind,top,i0,j0,i1,j1 in island_ground.rectangles():
    C=island_ground.CELL; bottom=-6
    size=((i1-i0+1)*C,top-bottom,(j1-j0+1)*C)
    pos=((i0+i1+1)*C/2,(top+bottom)/2,(j0+j1+1)*C/2)
    if kind=="grass":
        grass.append(part("Grass",size,pos,c(78,98,64),GRASS))
    elif kind=="rock": # rock in layers, with grass on top
        x0,x1,z0,z1=i0*C,(i1+1)*C,j0*C,(j1+1)*C
        grass.append(part("Grass",(x1-x0,1,z1-z0),((x0+x1)/2,top-0.5,(z0+z1)/2),c(78,98,64),GRASS))
        cuts=[bottom]+[y for y in (-2,1.5,4.5) if bottom<y<top-1]+[top-1]
        for n,(y0,y1) in enumerate(zip(cuts,cuts[1:])):
            colour=(c(118,112,114),c(150,142,134),c(132,126,126),c(162,154,142))[n%4]
            rock.append(part("Rock",(x1-x0,y1-y0,z1-z0),((x0+x1)/2,(y0+y1)/2,(z0+z1)/2),colour,SLATE))
    else:
        colour=c(214,196,146) if top>=-1 else (c(196,178,130) if top>=-2.5 else c(160,140,100))
        sand.append(part("Sand",size,pos,colour,SAND))
island+=[model("Ground",grass,{"ModelStreamingMode":{"Enum":2}}),model("Beach",sand,{"ModelStreamingMode":{"Enum":2}}),model("Rock",rock,{"ModelStreamingMode":{"Enum":2}})] # always there: the nature stands on it
lobby={"ClassName":"Folder","Children":[
  model("Island",island),
  model("Lanterns",lant),
  model("Upgrades",upmodels,{"ModelStreamingMode":{"Enum":2}}),
]}
# written in one go: Rojo must never read half a file
with open(sys.argv[1]+".tmp","w") as f:
    json.dump(lobby,f,indent=1)
os.replace(sys.argv[1]+".tmp",sys.argv[1])
print(len(json.dumps(lobby)))
