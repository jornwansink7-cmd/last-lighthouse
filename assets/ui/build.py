# Draws the pictures of the UI (sprites.js, maps.js, story_maps.js, voyage.js, expedition_maps.js) with Microsoft Edge, twice as big, and cuts them into
# assets/ui/out/*.png. Run with a Python that has numpy (the one inside Blender): python assets/ui/build.py
import os, re, struct, subprocess, sys, tempfile, zlib
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
SCALE = 2

def shoot(part, width, height):
    out = os.path.join(tempfile.gettempdir(), f"ll-ui-{part}.png")
    if os.path.exists(out): os.remove(out)
    url = "file:///" + os.path.join(HERE, "sheet.html").replace("\\", "/").replace(" ", "%20") + "#" + part
    return out, subprocess.Popen([EDGE, "--headless", "--disable-gpu", "--no-first-run", "--hide-scrollbars", "--allow-file-access-from-files",
        "--user-data-dir=" + os.path.join(tempfile.gettempdir(), "ll-ui-profile-" + part), f"--force-device-scale-factor={SCALE}",
        "--default-background-color=00000000", f"--window-size={width},{height}", "--screenshot=" + out, url], stderr=subprocess.DEVNULL, stdout=subprocess.DEVNULL)

def read_png(path):
    data = open(path, "rb").read(); at = 8; packed = b""
    while at < len(data):
        size, kind = struct.unpack(">I4s", data[at:at + 8]); body = data[at + 8:at + 8 + size]; at += size + 12
        if kind == b"IHDR": width, height, depth, color = struct.unpack(">IIBB", body[:10])
        if kind == b"IDAT": packed += body
    n = {2: 3, 6: 4}[color]; raw = np.frombuffer(zlib.decompress(packed), np.uint8).reshape(height, width * n + 1)
    image = np.zeros((height, width, n), np.uint8); before = np.zeros((width, n), np.int32)
    for y in range(height):
        kind = raw[y, 0]; line = raw[y, 1:].reshape(width, n).astype(np.int32)
        if kind == 1: line = np.cumsum(line, axis=0) & 255
        elif kind == 2: line = (line + before) & 255
        elif kind in (3, 4):
            left = [0] * n; corner = [0] * n; rows = line.tolist(); up = before.tolist()
            for x in range(width):
                row = rows[x]; above = up[x]
                for i in range(n):
                    a, b, c = left[i], above[i], corner[i]
                    if kind == 3: guess = (a + b) // 2
                    else:
                        p = a + b - c; pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                        guess = a if pa <= pb and pa <= pc else b if pb <= pc else c
                    row[i] = (row[i] + guess) & 255
                left = row; corner = above
            line = np.array(rows, np.int32)
        image[y] = line; before = line
    return image

def write_png(path, image):
    height, width, n = image.shape
    raw = np.zeros((height, width * n + 1), np.uint8); raw[:, 0] = 2 # "up" packs better than nothing
    flat = image.reshape(height, -1).astype(np.int32); raw[0, 1:] = flat[0]; raw[1:, 1:] = (flat[1:] - flat[:-1]) & 255
    chunk = lambda kind, body: struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))
    open(path, "wb").write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, {3: 2, 4: 6}[n], 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw.tobytes(), 9)) + chunk(b"IEND", b""))

cells = []; x = y = high = 0
for name, w, h in re.findall(r"^  (\w+): \[(\d+), (\d+)", open(os.path.join(HERE, "sprites.js"), encoding="utf8").read(), re.M):
    w, h = int(w), int(h)
    if x + w > 1200: x = 0; y += high; high = 0
    cells.append((name, x, y, w, h)); x += w; high = max(high, h)
jobs = [("sprites", 1200, y + high, cells)]
for part, count, prefix in (("expedition", 3, "area"),):
    jobs.append((part, 412 * 5, -(-count // 5) * 480, [(f"{prefix}{i + 1}", (i % 5) * 412, i // 5 * 480, 412, 480) for i in range(count)]))
for part, name in (("maps", "defense"), ("story", "story")): # voyage.js
    jobs.append((part, 892, 480, [(name + "Sea", 0, 0, 412, 480), (name + "Places", 412, 0, 480, 480)]))
if len(sys.argv) > 1: jobs = [job for job in jobs if job[0] in sys.argv[1:]] # only: sprites, maps, story, expedition
running = [(shoot(part, w, h), cells) for part, w, h, cells in jobs]
for (out, process), cells in running:
    try: process.wait(60)
    except subprocess.TimeoutExpired: process.kill()
    sheet = read_png(out)
    for name, x, y, w, h in cells:
        write_png(os.path.join(HERE, "out", name + ".png"), sheet[y * SCALE:(y + h) * SCALE, x * SCALE:(x + w) * SCALE])
    print(os.path.basename(out), sheet.shape, len(cells))
