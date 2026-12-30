# Writes the words on the pictures of assets/blender/store_art.py and puts the result in assets/store:
#   python tools/store_text.py <folder with the pictures>      (draws with Edge, like assets/ui/build.py)
import os, shutil, subprocess, sys, tempfile
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
# picture, file name, words (always at the top: Roblox puts the number of players over the bottom)
WORDS = [
    ("Defense", "1_verdedigen", "Verdedig het licht!"),
    ("Island", "2_eiland", "Herstel je eiland!"),
    ("Boss", "3_baas", "Versla de bazen!"),
    ("Story", "4_story", "Zoek de overlevenden!"),
    ("Expedition", "5_expeditie", "Pak schroot en ontsnap!"),
]
def main():
    source, out = os.path.abspath(sys.argv[1]), os.path.join(ROOT, "assets", "store")
    os.makedirs(out, exist_ok=True)
    shutil.copy(os.path.join(source, "Icon.png"), os.path.join(out, "icoon.png"))
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as work:
        for name, file, words in WORDS:
            page = os.path.join(work, name + ".html")
            picture = "file:///" + os.path.join(source, name + ".png").replace("\\", "/")
            text = f'<div class="t">{words}</div>'
            with open(page, "w", encoding="utf8") as f:
                f.write(f'''<!DOCTYPE html><meta charset="utf-8"><style>body{{margin:0;width:1920px;height:1080px;overflow:hidden;position:relative;background:url("{picture}")}}
.t{{position:absolute;left:0;right:0;top:36px;text-align:center;font:900 136px "Arial Black",sans-serif;letter-spacing:-2px;color:#ffe27a;-webkit-text-stroke:26px #16203a;paint-order:stroke fill;filter:drop-shadow(0 10px 0 #0b1122)}}</style>{text}''')
            subprocess.run([EDGE, "--headless", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1", "--allow-file-access-from-files", f"--user-data-dir={work}/edge",
                            "--window-size=1920,1080", f"--screenshot={os.path.join(out, file + '.png')}", "file:///" + page.replace("\\", "/")], check=True, capture_output=True)
            print(file)
main()
