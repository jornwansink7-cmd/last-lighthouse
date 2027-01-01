# The backgrounds of whole menus and the sheets with pictures of products, chests and people (scenes.html)
# for shared/SceneKit, drawn with Microsoft Edge into assets/ui/out/. The renders come from
#   blender -b --factory-startup --python docs/ui-voorstellen/bron/cut.py -- <folder> <names>
# Run: python assets/ui/scenes.py <folder with renders> [Name ...]. The order of the names is the order in
# Config/UiImages.sheets.
import os, subprocess, sys, tempfile
HERE = os.path.dirname(os.path.abspath(__file__))
EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
SHEETS = {
    "Products": (170, 6, "PetCrab PetSeagull PetKraken PetOwl PetDragon ShopOtter SkinNavy SkinForest SkinIce SkinGhost SkinLava SkinGold Vip SkinSailor SkinSkipper SkinHelmsman SkinCaptain SkinKeeper SkinLegend CoinsHandful CoinsBag CoinsChest ScrapTray ScrapCrate ScrapLoad PotionStrength PotionHealth PotionCoins PotionScrap PotionLuck MoreSpace StandUp RepairLighthouse Thanks50 Thanks200 Thanks500"),
    "Packs": (340, 3, "PackBeach PackFisher PackSailor PackSkipper PackHelmsman PackCaptain PackKeeper PackLegend Beam"),
    "Chests": (204, 5, "ChestWood ChestFisher ChestSwamp"),
    "People": (512, 2, "GhostSmith Anvil"),
}
def main():
    source, want = sys.argv[1].replace("\\", "/"), sys.argv[2:]
    import json
    SHEETS["Chests"] = (204, 5, " ".join(json.load(open(os.path.join(HERE, "../models/lobby/Chests_parts.json")))))
    jobs = [(name, 1240, 700, 1.5, "scene=" + name) for name in ("stall", "forge", "workshop")]
    for name, (size, columns, names) in SHEETS.items():
        names = names.split()
        jobs.append((name, size * columns, size * -(-len(names) // columns), 1, f"from=file:///{source}&size={size}&columns={columns}&names={','.join(names)}"))
    running = []
    for name, width, height, scale, spec in jobs:
        if want and name not in want: continue
        out = os.path.join(HERE, "out", name + ".png")
        url = "file:///" + os.path.join(HERE, "scenes.html").replace("\\", "/").replace(" ", "%20") + "#" + spec
        running.append((out, subprocess.Popen([EDGE, "--headless", "--disable-gpu", "--no-first-run", "--hide-scrollbars", "--allow-file-access-from-files", "--virtual-time-budget=8000",
            "--user-data-dir=" + os.path.join(tempfile.gettempdir(), "ll-ui-profile-" + name), f"--force-device-scale-factor={scale}",
            "--default-background-color=00000000", f"--window-size={width},{height}", "--screenshot=" + out, url], stderr=subprocess.DEVNULL, stdout=subprocess.DEVNULL)))
    for out, process in running:
        process.wait(90)
        print(out, os.path.getsize(out))
main()
