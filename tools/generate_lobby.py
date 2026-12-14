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
flowers=[(12,-20,c(255,120,170)),(-14,-22,c(255,220,90)),(30,30,c(200,120,255)),(-30,40,c(255,120,170)),(45,-20,c(255,220,90)),(-45,-10,c(120,200,255)),(-20,70,c(255,220,90)),(20,-70,c(255,120,170))]
upgrades["Lighthouse"][1].extend([part(f"Flowers{i}",(3,1,3),(x,0.5,z),col,NEON) for i,(x,z,col) in enumerate(flowers)])
# 7 Lamp: stands on the broken tower; everything stays inside the restored tower (y < 36), which hides it later
upgrades["LighthouseLamp"]=(
    [part("OldLamp",(3.4,3,3.4),(-2,31.5,3.5),GREY_D,METAL),
     part("OldLampGlow",(1.4,1.2,0.4),(-2,31.6,1.7),WARM,NEON,children=[light(16,0.6,WARM)])],
    [part("Deck",(11,0.6,11),(0,30.6,0),WOODC,WOODPLANKS),
     part("LampGlass",(5.4,4.2,5.4),(0,33,0),c(200,220,230),GLASS,props={"Transparency":0.5}),
     part("LampCore",(3,3,3),(0,32.8,0),WARM,NEON,children=[light(60,2.5,WARM)]),
     part("LampRoof",(6.6,0.7,6.6),(0,35.45,0),RED,SMOOTH)])

# 1 Harbor (south shore)
upgrades["Harbor"]=(
    [part("PierStumpA",(1,4,1),(-3,-1,-112),WOOD_D,WOOD),part("PierStumpB",(1,4,1),(3,-1,-118),WOOD_D,WOOD),
     part("PierStumpC",(1,4,1),(-3,-1,-126),WOOD_D,WOOD),part("BrokenPlanks",(7,0.6,8),(0,-0.9,-114),WOOD_D,WOODPLANKS),
     part("LoosePlank",(1.2,0.4,6),(5,-1.2,-128),WOOD_D,WOODPLANKS)],
    [part("Pier",(8,1,32),(0,-0.8,-127),WOODC,WOODPLANKS),
     part("PostA",(1,4,1),(-4.5,-1,-114),WOOD_D,WOOD),part("PostB",(1,4,1),(4.5,-1,-114),WOOD_D,WOOD),
     part("PostC",(1,4,1),(-4.5,-1,-140),WOOD_D,WOOD),part("PostD",(1,4,1),(4.5,-1,-140),WOOD_D,WOOD),
     part("MotorboatHull",(6,2.5,14),(11,-1.8,-130),WHITE,SMOOTH),
     part("MotorboatCabin",(4,2,4),(11,0.5,-132),GREY_L,SMOOTH),
     part("MotorboatEngine",(2,2,1.5),(11,-0.5,-137.5),GREY_D,METAL)])
GEN={ # id: (x,z,w,h,d,y)
 "Workbench":(-62,-24,10,6,8,0),
 "KeeperHouse":(50,10,14,9,12,0),
 "Boathouse":(-32,-100,16,8,12,-1),
 "Arsenal":(18,14,10,8,8,0),
 "TrophyHall":(-50,65,20,12,14,0),
}
for uid,(x,z,w,h,d,y) in GEN.items():
    upgrades[uid]=(ruin(x,z,w,h,d,y),house(x,z,w,h,d,y))
upgrades["Boathouse"][1].extend([part("BigBoatHull",(8,3,20),(-32,-1.8,-122),WOOD_D,WOODPLANKS),
    part("BigBoatMast",(0.8,12,0.8),(-32,5,-120),WOODC,WOOD),part("BigBoatSail",(0.3,8,8),(-32,6,-120),c(220,215,200),SMOOTH)])
# 2 Chest stall (front faces -Z; a chest stands on ChestSpot while it opens)
def crate(name,x,y,z,s,wood,metal):
    return [part(name,(1.8*s,1.1*s,1.2*s),(x,y+0.55*s,z),wood,WOODPLANKS),
            part(name+"Lid",(1.9*s,0.5*s,1.3*s),(x,y+1.35*s,z),wood,WOODPLANKS),
            part(name+"Band",(0.3*s,1.65*s,1.34*s),(x,y+0.8*s,z),metal,METAL)]
SX,SZ=-40,-52
upgrades["ChestStall"]=(
    [part("Floor",(13,0.4,9),(SX,0.2,SZ),WOOD_D,WOODPLANKS),
     part("PostA",(0.6,4,0.6),(SX-6,2.4,SZ-4),WOOD_D,WOOD),part("PostB",(0.6,7,0.6),(SX+6,3.9,SZ+4),WOOD_D,WOOD),
     part("PostC",(0.6,2,0.6),(SX+6,1.4,SZ-4),WOOD_D,WOOD),
     part("FallenAwning",(9,0.5,6),(SX-1,1.2,SZ+1),c(120,60,55),WOODPLANKS),
     part("BrokenCounter",(5,1.8,2),(SX-3,1.3,SZ-2.5),WOODC,WOODPLANKS),
     part("Weeds",(4,1.6,3),(SX+3.5,1.2,SZ-1),MOSS,GRASS),part("Moss",(5,0.3,2),(SX-2,1.6,SZ+2),MOSS,GRASS)],
    [part("Floor",(13,0.4,9),(SX,0.2,SZ),WOODC,WOODPLANKS)]+
    [part(f"Post{i}",(0.6,9,0.6),(SX+dx,4.9,SZ+dz),WOOD_D,WOOD) for i,(dx,dz) in enumerate([(-6,-4),(6,-4),(-6,4),(6,4)])]+
    [part(f"AwningBack{i}",(2,0.4,5),(SX-6+i*2,9.8,SZ+2.5),RED if i%2==0 else WHITE,SMOOTH) for i in range(7)]+
    [part(f"AwningFront{i}",(2,0.4,5),(SX-6+i*2,9.4,SZ-2.5),RED if i%2==0 else WHITE,SMOOTH) for i in range(7)]+
    [part(f"AwningEdge{i}",(2,0.9 if i%2==0 else 1.3,0.3),(SX-6+i*2,8.9 if i%2==0 else 8.7,SZ-5),RED if i%2==0 else WHITE,SMOOTH) for i in range(7)]+
    [part("BackWall",(12.6,7,0.4),(SX,3.9,SZ+4.2),WOOD_D,WOODPLANKS),
     part("Counter",(11.4,2.2,1.8),(SX,1.5,SZ-3),WOODC,WOODPLANKS),
     part("CounterTop",(12,0.3,2.4),(SX,2.75,SZ-3),WOOD_D,WOOD),
     part("ChestSpot",(1,0.2,1),(SX,3,SZ-3),WOODC,WOOD,props={"Transparency":1,"CanCollide":False,"CanQuery":False}),
     part("Shelf",(11,0.3,1.8),(SX,4.2,SZ+3.1),WOODC,WOOD)]+
    crate("CrateA",SX-4,0.4,SZ+2.6,1.4,c(124,104,84),c(96,92,88))+crate("CrateB",SX-0.5,0.4,SZ+2.8,1.2,c(62,84,92),c(160,110,66))+
    crate("CrateC",SX+3.6,0.4,SZ+2.6,1.5,c(104,50,40),c(205,170,90))+
    crate("CrateD",SX-3.2,4.35,SZ+3.1,1,c(86,48,104),c(150,210,160))+crate("CrateE",SX+0.4,4.35,SZ+3.1,1.1,c(120,28,38),GOLD)+
    crate("CrateF",SX+3.8,4.35,SZ+3.1,1,c(46,56,96),c(235,215,110))+
    [part("LampLeft",(0.9,1.1,0.9),(SX-4.6,7.8,SZ-3.6),WARM,NEON,children=[light(16,1.4,WARM)]),
     part("LampRight",(0.9,1.1,0.9),(SX+4.6,7.8,SZ-3.6),WARM,NEON,children=[light(16,1.4,WARM)])])
upgrades["Workbench"][1].append(part("Bench",(6,3,3),(-62,1.5,-31),WOODC,WOODPLANKS))
# 4 Paths and stairs
upgrades["PathsAndStairs"]=(
    [part("BushA",(6,3,6),(60,1.5,34),MOSS,GRASS),part("BushB",(5,4,5),(30,2,0),MOSS,GRASS),
     part("BushC",(6,3,5),(-30,1.5,-20),MOSS,GRASS),part("FallenFence",(8,1,1),(40,0.5,-10),WOOD_D,WOOD)],
    [part("PathEast",(4,0.2,60),(30,0.1,10),c(150,140,120),COBBLE),
     part("PathWest",(60,0.2,4),(-30,0.1,-20),c(150,140,120),COBBLE),
     part("StepLow",(6,2,4),(60,1,38),GREY_L,COBBLE),
     part("StepHigh",(6,2,4),(60,5,46),GREY_L,COBBLE),
     part("Fence",(8,2,0.5),(40,1,-10),WOODC,WOOD)])
# 8 Garden
upgrades["Garden"]=(
    [part("Weeds",(14,2,10),(-55,1,25),MOSS,GRASS),part("BrokenFence",(6,1,0.5),(-48,0.5,19),WOOD_D,WOOD)],
    [part("SoilA",(14,0.6,2),(-55,0.3,21),DIRT,GROUND),part("SoilB",(14,0.6,2),(-55,0.3,25),DIRT,GROUND),
     part("SoilC",(14,0.6,2),(-55,0.3,29),DIRT,GROUND),
     part("CropsA",(13,1.2,1),(-55,1.2,21),c(110,190,80),GRASS),part("CropsB",(13,1.2,1),(-55,1.2,25),c(110,190,80),GRASS),
     part("CropsC",(13,1.2,1),(-55,1.2,29),c(110,190,80),GRASS),
     part("Greenhouse",(10,6,8),(-55,3,38),c(200,240,220),GLASS,props={"Transparency":0.5})])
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

BOARDS={"Harbor":(9,-104),"ChestStall":(-28,-60),"Workbench":(-54,-33),"PathsAndStairs":(26,-8),
 "KeeperHouse":(62,-1),"Boathouse":(-18,-104),"LighthouseLamp":(11,-14),"Garden":(-44,17),"RadioTower":(52,32),
 "Arsenal":(28,6),"Campfire":(11,-46),"TrophyHall":(-36,54),"CliffCannon":(66,-48),"Lighthouse":(-11,-14)}
ORDER=["Harbor","ChestStall","Workbench","PathsAndStairs","KeeperHouse","Boathouse","LighthouseLamp","Garden","RadioTower","Arsenal","Campfire","TrophyHall","CliffCannon","Lighthouse"]
upmodels=[]
for uid in ORDER:
    broken,restored=upgrades[uid]
    bx,bz=BOARDS[uid]
    upmodels.append(model(uid,[model("Broken",broken),model("Restored",restored),board(bx,bz)]))

lanterns=[(-5,-62),(5,-62),(-5,-28),(5,-28),(-14,-112),(14,-112),(-46,-40),(46,-30),(58,22),(-64,36),(-40,76),(42,62),(70,-52),(-24,12),(24,-12),(-60,-16)]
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
 part("OldRowboat",(4,1.4,9),(-10,-2,-120),WOOD_D,WOODPLANKS),
 part("RowboatSeat",(4,0.4,1),(-10,-1.2,-120),WOODC,WOOD),
 part("FallenFenceA",(10,1,1),(-20,0.5,-70),WOOD_D,WOOD),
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
