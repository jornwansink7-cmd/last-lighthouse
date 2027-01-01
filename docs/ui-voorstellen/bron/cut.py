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
        v=(38,10) if r=="GhostFisher" else FR if r in("GhostSmith","FrogBrewer","CrowTrader","Wizard","ShopOtter") else F
        add(r,v,lambda s=s,r=r:M("lobby/"+s,r))
T={"Pistol":"F","Revolver":"E","CompactSMG":"D","HeavySMG":"C","PumpShotgun":"D","GrenadeLauncher":"B","StormRifle":"SS","ServiceRifle":"A","BattleRifle":"B","SniperRifle":"S","LightMachineGun":"S","Minigun":"SSS"}
for w,t in T.items(): add("W_"+w,g["SIDE"],lambda w=w,t=t:W(w,None,t))
R=dict(Sight="Epic",Barrel="Mythic",Magazine="Rare",Foregrip="Legendary",RearGrip="Uncommon",Stock="Epic",Laser="Legendary")
for a,r in R.items(): add("A_"+a,(50,20),lambda a=a,r=r:M("weapons/Attachments","Attachment"+a,(0,0,0),1,glow=g["RARITIES"][r],grip=True))
for s,rs in {"Enemies":"ShieldBearer","StoryA":"DrownedSailor BeachCrab ZombieFisher BoatCrabGiant","BossC":"GhostCaptain SewerGiant","BossA":"MechaKolos Kraken VolcanoDragon"}.items():
    for r in rs.split(): add(r,FR,lambda s=s,r=r:M("enemies/"+s,r))
for r,c in dict(Common="#BEBEBE",Uncommon="#6EC85A",Rare="#468CEB",Epic="#AA5AE6",Legendary="#F5AA28",Mythic="#EB3C5A",Divine="#FFE046").items(): add("B_"+r,(50,20),lambda c=c:M("weapons/Attachments","AttachmentBarrel",(0,0,0),1,glow=c,grip=True))
# The maps and the end screen: lighthouses, scrap areas and who lives there
for s,rs in {"defense/DefenseA":"NeonTower VolcanoTower MoonTower","defense/DefenseB":"PolarTower DomeTower DesertTower","defense/DefenseC":"GhostTower JungleTower","defense/DefenseD":"CloudTower AbyssTower","expedition/ExpMapA":"Supermarket WaterTower HouseTall CarBurnt RescueBoat ScrapPile ScrapSafe","expedition/ExpMapB":"MachineHall HarbourCrane Silos","expedition/ExpMapC":"Lab RadarDish TankWreck ControlTower","enemies/ExpeditionA":"Resident StrayDog RiotCop","enemies/ExpeditionB":"FactoryWorker ScrapHound","enemies/ExpeditionC":"Soldier GuardDog","enemies/StoryB":"BonePirate PirateCrow Cannoneer","enemies/BossExpA":"Demolisher","enemies/BossExpB":"Foreman","enemies/BossExpC":"TestGiant"}.items():
    for r in rs.split(): add(r,FR if "enemies" in s else F,lambda s=s,r=r:M(s,r))
for r in "FishZombie SharkRunner Octopus TurtleGuard JellyHealer CrabGiant".split(): add(r,FR,lambda r=r:M("enemies/ThemesB",r,texture=os.path.abspath("assets/models/enemies/Enemies_texture.png")))
# The six enchantments, drawn in blocks; letters = colours
ENCHANT={"Fire":("....r....","...rr....","...rrr...","..rror.r.",".rrooorr.",".roooorr.","rrooyoorr","rooyyyoor","rooywyoor",".ooywyoo.","..ooyoo.."),
"Ice":("....b....",".b.bwb.b.","..b.b.b..",".b.bbb.b.","bwbbwbbwb",".b.bbb.b.","..b.b.b..",".b.bwb.b.","....b...."),
"Lightning":("....yyyy.","...yyyy..","..yyyy...",".yyyy....",".yyyyyyy.","....yyy..","...yyy...","..yyy....","..yy.....",".y......."),
"Poison":("....g....","....g....","...ggg...","..ggggg..","..glgggg.",".gglggggg",".glggggdg",".gggggddg","..gggddg.","...gggg.."),
"Light":("....y....",".y..y..y.","..y...y..","...yyy...","yy.ywy.yy","...yyy...","..y...y..",".y..y..y.","....y...."),
"Bloodlust":(".mm...mm.","mmmm.mmmm","mlmmmmmmm","mlmmmmmmm","mmmmmmmmm",".mmmmmmm.","..mmmmm..","...mmm...","....m....")}
INK=dict(r="#E8452A",o="#FF8A2C",y="#FFD84A",w="#FFFFFF",b="#7CCBFF",g="#5FC344",l="#F7B7C4",d="#3A8F2C",m="#C81E3C")
def charm(rows):
    def draw(): g["blocks"]({(i,j,len(rows)-k):INK[c] for k,row in enumerate(rows) for i,c in enumerate(row) if c!="." for j in range(-1,2)})
    return draw
for n,rows in ENCHANT.items(): add("E_"+n,F,charm(rows))
for n in "Sailor Skipper Helmsman Captain Keeper Legend".split(): add("Skin"+n,g["SIDE"],g["skin"](n))
for r in "PetOwl","PetDragon": add(r,g["FRONT"],g["pet"](r))
g["TIERS"]["F"]="#9AA0A8"
want=sys.argv[sys.argv.index("--")+2:]
g["ICONS"]=[i for i in I+g["ICONS"] if not want or i[0] in want]
sys.argv=sys.argv[:1]; g["main"]()
