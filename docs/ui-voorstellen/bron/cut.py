import sys,os,json
sys.path.insert(0,os.path.abspath("assets/blender")); sys.dont_write_bytecode=True
src=open("assets/blender/product_icons.py",encoding="utf8").read()
src=src.replace("    image = bpy.data.images.load(path)\n","    return\n    image = bpy.data.images.load(path)\n",1)
g={"__name__":"cut","__file__":os.path.abspath("assets/blender/product_icons.py")}
exec(compile(src,"cut","exec"),g); g["OUT"]=sys.argv[sys.argv.index("--")+1]
M,W=g["model"],g["weapon"]; F=(-28,16); FR=(-16,8); I=[]
def add(name,view,fn): I.append((name,"#22304E",view,fn))
for s,rs in {"IslandA":"Harbor Workbench Rowboat","IslandB":"Boathouse KeeperHouse Sailboat Garden","IslandC":"RadioMast Arsenal Campfire","IslandD":"LampNew TrophyHall Lighthouse","IslandG":"MarketStall CrowTrader","IslandH":"WizardTower Wizard","IslandI":"QuestBoard","IslandJ":"LuckyWheel","IslandK":"PotionHut FrogBrewer","IslandL":"FindsCorner "+" ".join("Find%d"%n for n in range(1,16))+" IsleHome "+" ".join("Isle%d"%n for n in range(1,16)),"IslandM":"ShopOtter ShopBoat","Keeper":"GhostFisher","Smithy":"Smithy Anvil GhostSmith","Chests":" ".join(json.load(open("assets/models/lobby/Chests_parts.json")))}.items():
    for r in rs.split():
        v=FR if r in("GhostFisher","GhostSmith","FrogBrewer","CrowTrader","Wizard","ShopOtter") else F
        add(r,v,lambda s=s,r=r:M("lobby/"+s,r))
T={"Pistol":"F","Revolver":"E","CompactSMG":"D","HeavySMG":"C","PumpShotgun":"D","GrenadeLauncher":"B","StormRifle":"SS","ServiceRifle":"A","BattleRifle":"B","SniperRifle":"S","LightMachineGun":"S","Minigun":"SSS"}
for w,t in T.items(): add("W_"+w,g["SIDE"],lambda w=w,t=t:W(w,None,t))
R=dict(Sight="Epic",Barrel="Mythic",Magazine="Rare",Foregrip="Legendary",RearGrip="Uncommon",Stock="Epic",Laser="Legendary")
for a,r in R.items(): add("A_"+a,(50,20),lambda a=a,r=r:M("weapons/Attachments","Attachment"+a,(0,0,0),1,glow=g["RARITIES"][r],grip=True))
g["TIERS"]["F"]="#9AA0A8"
want=sys.argv[sys.argv.index("--")+2:]
g["ICONS"]=[i for i in I+g["ICONS"] if not want or i[0] in want]
sys.argv=sys.argv[:1]; g["main"]()
