# Generates the Schrootexpeditie maps in src/world/ExpeditionMaps/.
# Run: python tools/generate_expedition_maps.py
# Each map is a Model with (see expedition/server/ExpeditionMatchService):
#   StartSpawn              where players start (its front looks into the map)
#   Loot/<kind>             parts with a search prompt; kind = a key of Config/Expeditions.loot
#   Spawns/<parts>          where roaming groups appear
#   Boss/Spawn              where the area's boss waits (optional)
#   Extraction/Beacon       "Boot roepen"
#   Extraction/Zone         stand in here when the boat is there (invisible)
#   Extraction/Boat         hidden until the boat arrives
#   Lanterns/<parts>        lights (coloured by the theme)
#   PoisonClouds/<parts>    toxic pools that hurt players (match/server/HazardService)
# Roblox: +X east, +Z north. The sea is in the north.
# Each area has its own file (expedition_outskirts.py, _factory.py, _military.py) and uses voxel models (Map.Props).
import json, os, sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode=True
from expedition_outskirts import outskirts
from expedition_factory import factory
from expedition_military import military

out=os.path.join(os.path.dirname(__file__),"..","src","world","ExpeditionMaps")
os.makedirs(out,exist_ok=True)
def count(node): return 1+sum(count(ch) for ch in node.get("Children",[]))
BUILD={"Outskirts":outskirts,"Factory":factory,"Military":military}
for name,m in [BUILD[n]() for n in sys.argv[1:] or BUILD]: # names = only these maps
    m.pop("Name") # Rojo takes the name from the file
    # beside the maps folder first, then swapped in: `rojo serve` must never read a half-written map
    temp=os.path.join(out,"..",name+".tmp")
    with open(temp,"w",newline="\n") as f: json.dump(m,f,separators=(",",":"))
    os.replace(temp,os.path.join(out,name+".model.json"))
    kinds={}
    for ch in m["Children"]:
        if ch["Name"]=="Loot":
            for p in ch["Children"]: kinds[p["Name"]]=kinds.get(p["Name"],0)+1
    print(name,"instances",count(m),"loot",kinds)
