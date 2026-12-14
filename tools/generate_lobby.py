# Generates src/world/Lobby.model.json (grey placeholder island). Run: python3 tools/generate_lobby.py src/world/Lobby.model.json
import json, sys
PLASTIC=256; SMOOTH=272; WOOD=512; WOODPLANKS=528; SLATE=800; CONCRETE=816; METAL=1088; GRASS=1280; SAND=1296; GROUND=1360; NEON=288; GLASS=1568; COBBLE=880; BRICK=848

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

def board(x,z,y=0):
    return model("Board",[
        part("PostLeft",(0.5,5,0.5),(x-3,y+2.5,z),WOOD_D,WOOD),
        part("PostRight",(0.5,5,0.5),(x+3,y+2.5,z),WOOD_D,WOOD),
        part("Sign",(7.5,4,0.4),(x,y+4.5,z),WOODC,WOODPLANKS),
    ])

# Generic building: front faces -Z
def ruin(x,z,w,h,d,y=0):
    return [
        part("Floor",(w,1,d),(x,y+0.5,z),GREY_D,COBBLE),
        part("WallPiece",(w*0.6,h*0.45,1),(x-w*0.2,y+1+h*0.225,z+d/2-0.5),GREY,BRICK),
        part("WallStump",(1,h*0.3,d*0.5),(x+w/2-0.5,y+1+h*0.15,z),GREY,BRICK),
        part("Moss",(w*0.6+0.2,0.4,1.2),(x-w*0.2,y+1+h*0.45+0.2,z+d/2-0.5),MOSS,GRASS),
        part("Rubble",(2.5,1.6,2),(x+w*0.2,y+1.8,z-d*0.2),GREY_D,SLATE),
        part("Weeds",(3,1.5,3),(x-w*0.25,y+1.75,z-d*0.25),MOSS,GRASS),
    ]
def house(x,z,w,h,d,y=0,color=GREY_L,roof=GREY_D):
    return [
        part("Floor",(w,1,d),(x,y+0.5,z),GREY_D,COBBLE),
        part("Body",(w,h,d),(x,y+1+h/2,z),color,BRICK),
        part("Roof",(w+1.5,1.5,d+1.5),(x,y+1+h+0.75,z),roof,WOODPLANKS),
        part("Door",(3,5,0.3),(x,y+3.5,z-d/2-0.15),WOODC,WOOD),
        part("WindowLeft",(2,2,0.3),(x-w/4-0.5,y+1+h*0.6,z-d/2-0.15),WARM,NEON),
        part("WindowRight",(2,2,0.3),(x+w/4+0.5,y+1+h*0.6,z-d/2-0.15),WARM,NEON),
    ]

upgrades={}
# 14 Lighthouse (broken until the very end; the lamp on top is upgrade 7)
upgrades["Lighthouse"]=(
    [part("Base",(16,2,16),(0,1,0),GREY_D,COBBLE),
     part("WallNorth",(12,28,1.5),(0,16,5.25),GREY,BRICK),
     part("WallSouthLeft",(4,28,1.5),(-4,16,-5.25),GREY,BRICK),
     part("WallSouthRight",(4,28,1.5),(4,16,-5.25),GREY,BRICK),
     part("WallSouthTop",(4,10,1.5),(0,25,-5.25),GREY,BRICK),
     part("WallEast",(1.5,20,9),(5.25,12,0),GREY,BRICK),
     part("WallWest",(1.5,28,9),(-5.25,16,0),GREY,BRICK),
     part("BrokenGallery",(10,1,4),(0,30.5,4),GREY_D,WOODPLANKS),
     part("MossLow",(12.4,2,1.8),(0,4,5.3),MOSS,GRASS),
     part("MossWest",(1.8,3,9.4),(-5.3,9,0),MOSS,GRASS),
     part("IvyA",(1,14,0.4),(-5,10,-6.2),MOSS,GRASS),
     part("IvyB",(1,9,0.4),(3,7.5,-6.2),MOSS,GRASS),
     part("IvyC",(0.4,12,1),(-6.2,14,2),MOSS,GRASS),
     part("RubbleA",(3,2,3),(9,1,-7),GREY_D,SLATE),
     part("RubbleB",(2,1.5,2),(-9,0.75,7),GREY_D,SLATE),
     part("RubbleC",(4,1,2),(7,0.5,8),GREY,BRICK)],
    [part("Base",(16,2,16),(0,1,0),GREY_D,COBBLE),
     part("Tower",(12,34,12),(0,19,0),WHITE,SMOOTH),
     part("Door",(4,7,0.4),(0,5.5,-6.2),WOODC,WOOD),
     part("StripeLow",(12.3,3,12.3),(0,14,0),RED,SMOOTH),
     part("StripeHigh",(12.3,3,12.3),(0,27,0),RED,SMOOTH),
     part("Gallery",(16.4,1.2,16.4),(0,36.5,0),GOLD,METAL),
     part("LampHouse",(7,6,7),(0,40,0),c(200,220,230),GLASS,props={"Transparency":0.5}),
     part("GoldStripe",(12.5,1,12.5),(0,20.5,0),GOLD,METAL),
     part("LampCore",(3,3,3),(0,40,0),WARM,NEON,children=[light(50,0.4,WARM)]),
     part("Roof",(9.4,2.2,9.4),(0,44,0),GOLD,METAL)])
# 7 Lamp: stands on the broken tower; everything stays inside the restored tower (y < 36), which hides it later
upgrades["LighthouseLamp"]=(
    [part("OldLamp",(3.4,3,3.4),(-2,31.5,3.5),GREY_D,METAL),
     part("OldLampGlow",(1.4,1.2,0.4),(-2,31.6,1.7),WARM,NEON,children=[light(16,0.6,WARM)])],
    [part("Deck",(11,0.6,11),(0,30.6,0),WOODC,WOODPLANKS),
     part("LampGlass",(5.4,4.2,5.4),(0,33,0),c(200,220,230),GLASS,props={"Transparency":0.5}),
     part("LampCore",(3,3,3),(0,32.8,0),WARM,NEON,children=[light(60,2.5,WARM)]),
     part("LampRoof",(6.6,0.7,6.6),(0,35.45,0),RED,SMOOTH)])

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
GEN={ # id: (x,z,w,h,d,y)
 "Arsenal":(18,14,10,8,8,0),
 "TrophyHall":(-50,65,20,12,14,0),
}
for uid,(x,z,w,h,d,y) in GEN.items():
    upgrades[uid]=(ruin(x,z,w,h,d,y),house(x,z,w,h,d,y))
# Blocks that follow a voxel model: from-to in its own voxels (assets/blender/island_shapes_b.py; Roblox x = -i).
def voxels(origin,size):
    def block(name,i0,i1,j0,j1,k0,k1,color=GREY,material=BRICK):
        mid=lambda a,b: (a+b+1)/2*size
        return part(name,[round((b-a+1)*size,3) for a,b in ((i0,i1),(k0,k1),(j0,j1))],
            [round(v,3) for v in (origin[0]-mid(i0,i1),origin[1]+mid(k0,k1),origin[2]+mid(j0,j1))],color,material)
    def lamp(name,i,j,k,rng,bright,color=WARM):
        return glow(name,[round(v,3) for v in (origin[0]-(i+.5)*size,origin[1]+(k+.5)*size,origin[2]+(j+.5)*size)],rng,bright,color)
    return block,lamp
FIRE=c(255,140,50)
# 5 Keeper's house: you can walk in
b,l=voxels((50,0,10),.4)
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
    [jl("JettyLampA",15,-42,24,12,0.3),jl("JettyLampB",15,12,24,12,0.3),
     boat("SailboatDeck",-8,7,-20,25,0,5,WOODC,WOODPLANKS),boat("SailboatBow",-5,4,-27,-10,0,10,c(47,95,144),WOODPLANKS),
     boat("SailboatEast",-10,-9,-18,26,0,10,c(47,95,144),WOODPLANKS),boat("SailboatWest",8,9,-18,26,0,10,c(47,95,144),WOODPLANKS),
     boat("SailboatStern",-8,7,26,26,0,10,c(47,95,144),WOODPLANKS),boat("SailboatCabin",-6,5,-9,3,6,15,WHITE,WOODPLANKS),
     boat("SailboatMast",-1,0,-13,-12,11,66,WOODC,WOOD),bl("SailboatLamp",0,22,17,12,0.3)])
# 2 Smithy: the voxel model (Config/LobbyModels) hides these blocks; they stay for collisions, lights and prompts
SX,SZ=-40,-52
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
WX,WZ=-62,-25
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
def stairs(x,y,z):
    s=[part(f"Step{n}",(5.6,0.8,3.2+2.8-n*1.2),(x,y+0.4+n*0.8,z+(3.2-2.8+n*1.2)/2),GREY_L,COBBLE) for n in range(5)]
    return s+[part("StairSide",(1.2,3,6.8),(x+sx,y+1.5,z-0.2),GREY_L,COBBLE) for sx in (-3.4,3.4)]
STAIRS=stairs(60,0,36.8)+stairs(60,4,44.8)
upgrades["PathsAndStairs"]=(
    STAIRS+[part("BushA",(7,2.8,6),(60,1.4,31),MOSS,GRASS),part("BushB",(7,2.8,6),(34,1.4,1),MOSS,GRASS),
     part("BushC",(7,2.8,6),(-28,1.4,-37),MOSS,GRASS)]+
    [part("FallenFence",(8,1,1),(x,0.5,z),WOOD_D,WOOD) for x,z in ((41,-10),(49,-10),(-20,-30))],
    STAIRS+[part("PathEast",(5,0.2,50),(34,0.05,1),c(150,140,120),COBBLE),part("PathSouth",(34,0.2,5),(20,0.05,-20),c(150,140,120),COBBLE),
     part("PathHill",(32,0.2,5),(47,0.05,26.5),c(150,140,120),COBBLE),part("PathWest",(56,0.2,5),(-31,0.05,-37),c(150,140,120),COBBLE)]+
    [part("Fence",(8.4,3,0.8),(x,1.5,z),WOODC,WOOD) for x,z in ((41,-10),(49,-10),(-20,-30))]+
    [glow("StairLamp",(60+sx,y,z),12,0.3) for y,z in ((4.9,33.6),(8.9,41.6)) for sx in (-3.4,3.4)])
# 8 Garden with a greenhouse behind it
b,l=voxels((-55.4,0,26),.3)
g,gl=voxels((-55.4,0,39),.4)
BEDS=[(i,j) for j in (-21,-6,9) for i in (7,-23)]
def fence(n,*where): return b(f"Fence{n}",*where,0,9,WOODC,WOOD)
upgrades["Garden"]=(
    [b(f"Bed{n}",i,i+16,j,j+11,0,1,MOSS,GRASS) for n,(i,j) in enumerate(BEDS)]+
    [fence(1,-25,-8,-25,-24),fence(2,7,24,23,24),fence(3,24,24,-24,23),
     g("Floor",-14,13,-11,10,0,0,GREY_D,COBBLE),g("BaseEast",-14,-14,-11,10,1,16,c(110,70,50),METAL),g("BaseBack",-14,13,10,10,1,4,GREY,BRICK),
     g("Bramble",-11,-2,-2,7,1,7,MOSS,GRASS)],
    [b(f"Bed{n}",i,i+16,j,j+11,0,2,DIRT,GROUND) for n,(i,j) in enumerate(BEDS)]+
    [fence(1,-25,-8,-25,-24),fence(2,7,24,-25,-24),fence(3,-25,-8,23,24),fence(4,7,24,23,24),fence(5,-25,-25,-24,23),fence(6,24,24,-24,23),
     b("Scarecrow",-18,-11,-1,2,3,21,RED,WOOD),b("Tomatoes",9,21,-3,2,3,14,c(110,190,80),GRASS),b("Sunflowers",9,21,12,17,3,14,c(110,190,80),GRASS),
     g("Floor",-14,13,-11,10,0,0,GREY_D,COBBLE),g("WallEast",-14,-14,-11,10,1,16,GREY_L,BRICK),g("WallWest",13,13,-11,10,1,16,GREY_L,BRICK),
     g("WallBack",-13,12,10,10,1,20,GREY_L,BRICK),g("FrontEast",-13,-7,-11,-11,1,20,GREY_L,BRICK),g("FrontWest",6,12,-11,-11,1,20,GREY_L,BRICK),
     g("Roof",-15,14,-12,11,21,22,GREY_L,METAL),g("ShelfEast",-12,-9,-9,8,1,8,WOODC,WOOD),g("ShelfWest",8,11,-9,8,1,8,WOODC,WOOD),
     g("LemonTree",-5,4,6,9,1,14,c(110,190,80),GRASS),
     gl("LampFront",-1,-6,16,14,0.35),gl("LampBack",-1,0,16,14,0.35)])
# 9 Radio tower (on the hill, top at y=8)
upgrades["RadioTower"]=(
    [part("FallenMast",(1,1,14),(60,8.5,60),GREY,METAL),part("MastStump",(1.2,3,1.2),(60,9.5,66),GREY,METAL),
     part("BrokenHut",(5,2,5),(54,9,56),GREY_D,BRICK)],
    [part("Mast",(1,30,1),(60,23,62),GREY_L,METAL),
     part("MastLight",(1.6,1.6,1.6),(60,38.8,62),c(255,60,60),NEON,children=[light(20,2,c(255,60,60))]),
     part("Hut",(6,5,6),(53,10.5,56),GREY_L,BRICK),part("HutRoof",(7,1,7),(53,13.5,56),GREY_D,WOODPLANKS)])
# 11 Campfire plaza
upgrades["Campfire"]=(
    [part("ScatteredStoneA",(2,1,2),(-3,0.5,-38),GREY,SLATE),part("ScatteredStoneB",(2,1,2),(4,0.5,-44),GREY,SLATE),
     part("Overgrowth",(8,1.5,6),(0,0.75,-36),MOSS,GRASS)],
    [part("Plaza",(18,0.3,14),(0,0.15,-40),c(150,140,120),COBBLE),
     part("RingN",(4,1,1),(0,0.8,-38.5),GREY,SLATE),part("RingS",(4,1,1),(0,0.8,-41.5),GREY,SLATE),
     part("RingE",(1,1,2),(1.5,0.8,-40),GREY,SLATE),part("RingW",(1,1,2),(-1.5,0.8,-40),GREY,SLATE),
     part("Fire",(1.6,1.4,1.6),(0,1,-40),c(255,140,40),NEON,children=[light(24,2.5,c(255,150,60))]),
     part("BenchWest",(1.5,1,6),(-6,0.8,-40),WOODC,WOOD),part("BenchEast",(1.5,1,6),(6,0.8,-40),WOODC,WOOD)])
# 13 Cliff cannon (cliff top at y=8)
upgrades["CliffCannon"]=(
    [part("RustyBarrel",(8,2,2),(75,9,-70),c(110,70,50),METAL),part("BrokenBase",(4,1,4),(72,8.5,-66),GREY_D,SLATE)],
    [part("CannonBase",(5,2,5),(75,9,-70),GREY_D,METAL),part("Barrel",(2,2,9),(75,11,-72.5),c(40,40,45),METAL)])

BOARDS={"Harbor":(9,-104),"Smithy":(-28,-60),"Workbench":(-49.5,-33),"PathsAndStairs":(26,-8),
 "KeeperHouse":(62,-1),"Boathouse":(-18,-104),"LighthouseLamp":(11,-14),"Garden":(-44,17),"RadioTower":(52,32),
 "Arsenal":(28,6),"Campfire":(11,-46),"TrophyHall":(-36,54),"CliffCannon":(66,-48),"Lighthouse":(-11,-14)}
ORDER=["Harbor","Smithy","Workbench","PathsAndStairs","KeeperHouse","Boathouse","LighthouseLamp","Garden","RadioTower","Arsenal","Campfire","TrophyHall","CliffCannon","Lighthouse"]
upmodels=[]
for uid in ORDER:
    broken,restored=upgrades[uid]
    bx,bz=BOARDS[uid]
    upmodels.append(model(uid,[model("Broken",broken),model("Restored",restored),board(bx,bz)]))

lanterns=[(-5,-62),(5,-62),(-5,-28),(5,-28),(-14,-112),(14,-112),(-46,-42),(46,-30),(58,22),(-64,36),(-40,76),(36,44),(70,-52),(-24,12),(18.5,-11),(-52,-14)]
lant=[]
for i,(x,z) in enumerate(lanterns):
    lant.append(model(f"Lantern{i+1}",[part("Post",(0.6,6,0.6),(x,3,z),WOOD_D,WOOD),
        part("LanternGlow",(1.4,1.4,1.4),(x,6.6,z),WARM if i%2==0 else TURQ,NEON,children=[light(18,1.5,WARM if i%2==0 else TURQ)])]))

island=[
 part("Grass",(180,4,180),(0,-2,0),c(78,98,64),GRASS),
 part("Beach",(232,3,232),(0,-2.5,0),c(196,178,130),SAND),
 part("Sea",(1400,1,1400),(0,-3.5,0),c(30,150,150),GLASS,props={"Transparency":0.25}),
 part("SeaGlow",(1400,1,1400),(0,-7,0),c(10,80,85),NEON),
 part("Path",(6,0.2,48),(0,0.1,-40),DIRT,GROUND),
 part("HillLow",(40,4,40),(60,2,60),c(78,98,64),GRASS),
 part("HillHigh",(24,4,24),(60,6,60),c(78,98,64),GRASS),
 part("CliffStep",(8,4,8),(75,2,-52),c(99,95,98),SLATE),
 part("Cliff",(30,8,30),(75,4,-70),c(99,95,98),SLATE),
 part("OldRowboat",(4,1.4,9),(-10,-2.4,-120),WOOD_D,WOODPLANKS),
 part("RowboatSeat",(4,0.4,1),(-10,-1.2,-120),WOODC,WOOD),
 glow("RowboatLamp",(-10,1.4,-124.6),16,0.6),
 part("FallenFenceA",(8,1,1),(-20,0.5,-70),WOOD_D,WOOD),
 part("MossRockA",(5,3,4),(30,1.5,-80),GREY,SLATE),
 part("MossRockB",(6,4,5),(-80,2,0),GREY,SLATE),
 part("Spawn",(8,1,8),(0,0.5,-64),GREY_L,PLASTIC,cls="SpawnLocation",props={"Neutral":True,"Duration":0}),
]
lobby={"ClassName":"Folder","Children":[
  model("Island",island),
  model("Lanterns",lant),
  model("Upgrades",upmodels,{"ModelStreamingMode":{"Enum":2}}),
]}
json.dump(lobby,open(sys.argv[1],"w"),indent=1)
print(len(json.dumps(lobby)))
