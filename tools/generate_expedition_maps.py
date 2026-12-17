# Generates the Schrootexpeditie maps (grey placeholders) in src/world/ExpeditionMaps/.
# Run: python tools/generate_expedition_maps.py
# Each map is a Model with (see expedition/server/ExpeditionMatchService):
#   StartSpawn            where players start (south)
#   Loot/<Pile|Crate|Wreck> parts with a search prompt (Config/Expeditions.loot)
#   Spawns/<parts>        where roaming groups appear
#   Extraction/Beacon     "Boot roepen"
#   Extraction/Zone       stand in here when the boat is there (invisible)
#   Extraction/Boat       hidden until the boat arrives
#   Lanterns/<parts>      lights
import json, os, random

PLASTIC=256; SMOOTH=272; WOOD=512; WOODPLANKS=528; SLATE=800; CONCRETE=816; METAL=1088; GRASS=1280; NEON=288; BRICK=848; ASPHALT=1376; CORRODED=1040; GROUND=1360
def c(r,g,b): return [r/255,g/255,b/255]
GREY=c(120,120,124); GREY_D=c(70,70,76); GREY_L=c(165,165,168); ROAD=c(52,54,60); GRASSC=c(62,82,52); RUST=c(140,82,50)
WOODC=c(110,80,52); WOOD_D=c(72,54,38); WARM=c(255,205,110); RED=c(220,60,50); WATER=c(40,70,110); WHITE=c(232,232,226)
HIDDEN={"Transparency":1,"CanCollide":False,"CanQuery":False,"CanTouch":False}

def part(name,size,pos,color,material=PLASTIC,props=None,children=None,turn=0):
    import math
    a=math.radians(turn); ca,sa=round(math.cos(a),4),round(math.sin(a),4)
    p={"Name":name,"ClassName":"Part","Properties":{"Anchored":True,"Size":[round(v,3) for v in size],
        "CFrame":{"CFrame":{"position":[round(v,3) for v in pos],"orientation":[[ca,0,sa],[0,1,0],[-sa,0,ca]]}},
        "Color":color,"Material":{"Enum":material},"TopSurface":{"Enum":0},"BottomSurface":{"Enum":0}}}
    if props: p["Properties"].update(props)
    if children: p["Children"]=children
    return p
def light(rng,bright,color): return {"Name":"Light","ClassName":"PointLight","Properties":{"Range":rng,"Brightness":bright,"Color":color,"Shadows":False}}
def model(name,children): return {"Name":name,"ClassName":"Model","Children":children}
def folder(name,children): return {"Name":name,"ClassName":"Folder","Children":children}

# A house: four walls with a door gap on the street side, a flat roof; loot inside.
def house(name,x,z,w,d,h,door_south,color):
    t=1; parts=[]
    parts.append(part("Floor",(w,0.4,d),(x,0.2,z),GREY_D,CONCRETE))
    parts.append(part("Roof",(w+1,0.8,d+1),(x,h+0.4,z),GREY_D,SLATE))
    for side,zz in (("South",z-d/2+t/2),("North",z+d/2-t/2)):
        if (side=="South")==door_south:
            gap=5; seg=(w-gap)/2
            parts.append(part(f"Wall{side}A",(seg,h,t),(x-gap/2-seg/2,h/2,zz),color,BRICK))
            parts.append(part(f"Wall{side}B",(seg,h,t),(x+gap/2+seg/2,h/2,zz),color,BRICK))
            parts.append(part(f"Wall{side}Top",(gap,h-7,t),(x,7+(h-7)/2,zz),color,BRICK))
        else:
            parts.append(part(f"Wall{side}",(w,h,t),(x,h/2,zz),color,BRICK))
    parts.append(part("WallWest",(t,h,d),(x-w/2+t/2,h/2,z),color,BRICK))
    parts.append(part("WallEast",(t,h,d),(x+w/2-t/2,h/2,z),color,BRICK))
    return model(name,parts)

def outskirts():
    rnd=random.Random(7)
    island=[part("Ground",(320,4,320),(0,-2,0),GRASSC,GRASS),
            part("MainStreet",(16,0.2,260),(0,0.1,0),ROAD,ASPHALT),
            part("CrossStreetA",(240,0.2,14),(0,0.1,-40),ROAD,ASPHALT),
            part("CrossStreetB",(240,0.2,14),(0,0.1,50),ROAD,ASPHALT),
            part("Sea",(320,2,60),(0,-1.5,185),WATER,SMOOTH,props={"Transparency":0.3,"CanCollide":False,"CanQuery":False}),
            part("Quay",(60,2,20),(0,-1,150),GREY,CONCRETE)]
    # Fences around the edge so nobody walks off.
    for i,(sx,sz,px,pz) in enumerate([(320,0,0,-160),(0,320,-160,0),(0,320,160,0)]):
        island.append(part(f"Fence{i}",(max(sx,1),6,max(sz,1)),(px,3,pz),WOOD_D,WOODPLANKS))
    houses=[]; loot=[]
    spots=[(-34,-80,True),(34,-80,True),(-34,-5,False),(34,-5,False),(-34,85,True),(34,85,True),(-90,-5,False),(90,-5,False),(-90,85,True),(90,-80,True)]
    for n,(x,z,south) in enumerate(spots):
        w,d,h=rnd.choice([(22,18,12),(18,16,11),(26,20,13)])
        houses.append(house(f"House{n+1}",x,z,w,d,h,south,rnd.choice([GREY,GREY_L,c(130,110,100)])))
        # Two piles inside, one crate.
        loot.append(part("Pile",(3,1.4,3),(x-w/4,1.1,z+(d/5 if south else -d/5)),GREY_D,CORRODED))
        loot.append(part("Crate",(2.6,2.6,2.6),(x+w/4,1.7,z),WOODC,WOOD))
    # Wrecked cars on the streets, piles outside.
    for n,(x,z,turn) in enumerate([(-4,-110,10),(5,-20,-15),(-50,-38,90),(60,52,80),(-3,100,5),(-110,50,95)]):
        loot.append(part("Wreck",(4.4,2.6,8),(x,1.4,z),RUST,CORRODED,turn=turn))
    for n in range(10):
        x=rnd.choice([-1,1])*rnd.uniform(12,140); z=rnd.uniform(-130,120)
        loot.append(part("Pile",(3,1.4,3),(x,0.8,z),GREY_D,CORRODED))
    spawns=[part(f"Spawn{n}",(2,1,2),(x,0.6,z),RED,NEON,props=HIDDEN) for n,(x,z) in enumerate(
        [(-140,-120),(140,-120),(-140,0),(140,0),(-140,120),(140,120),(-70,-140),(70,-140),(-70,130),(70,130),(0,-20),(-120,60)])]
    lanterns=[]
    for n,(x,z) in enumerate([(-10,-120),(10,-80),(-10,-40),(10,0),(-10,50),(10,90),(-10,130),(-60,-40),(60,-40),(-60,50),(60,50)]):
        lanterns.append(part(f"Post{n}",(0.6,8,0.6),(x,4,z),GREY_D,METAL))
        lanterns.append(part(f"Lamp{n}",(1,1,1),(x,8.4,z),WARM,NEON,props={"CanCollide":False},children=[light(26,0.8,WARM)]))
    extraction=[part("Beacon",(1.2,5,1.2),(12,2.5,138),RED,NEON,children=[light(20,1.2,RED)]),
                part("BeaconBase",(3,1,3),(12,0.5,138),GREY_D,METAL),
                part("Zone",(20,10,12),(0,5,152),c(90,200,120),SMOOTH,props=HIDDEN),
                model("Boat",[part("Hull",(12,3,24),(0,0,170),WHITE,SMOOTH),part("Deck",(10,0.4,22),(0,1.7,170),WOODC,WOODPLANKS),
                              part("Cabin",(6,5,6),(0,4.4,175),WHITE,SMOOTH),part("Gangway",(4,0.4,8),(0,0.4,157),WOODC,WOODPLANKS)])]
    return model("Outskirts",[model("Island",island),folder("Houses",houses),folder("Loot",loot),folder("Spawns",spawns),
        folder("Lanterns",lanterns),model("Extraction",extraction),
        part("StartSpawn",(8,1,8),(0,0.5,-140),GREY_L,SMOOTH,props={"CanCollide":False,"Transparency":1,"CanQuery":False},turn=180)])

out=os.path.join(os.path.dirname(__file__),"..","src","world","ExpeditionMaps")
os.makedirs(out,exist_ok=True)
for m in [outskirts()]:
    name=m.pop("Name") # Rojo takes the name from the file
    json.dump(m,open(os.path.join(out,name+".model.json"),"w"),indent=1)
    print(name)
