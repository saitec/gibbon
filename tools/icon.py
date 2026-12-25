# /// script
# dependencies = ["pillow"]
# ///
"""Draws the app icon with tools/icon.swift, then makes the icns and the menu bar icon.
Run: uv run tools/icon.py          (under a minute, it's a real 3D render)
     uv run tools/icon.py --keep   (reuse Mascot/icon.png)"""
import math, subprocess, sys, tempfile
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
ICON, LOOKS = ROOT / "Mascot/icon.png", ROOT / "Looks"


def menu_bar(size):
    """The same face in one colour, so macOS can tint it."""
    im = Image.new("L", (1024, 1024)); d = ImageDraw.Draw(im); at = lambda x, y: (500 + x * 1180, 600 - y * 1180)
    # The same strokes as tools/icon.swift, drawn as beads so every end is round.
    bend = lambda cx, cy, r, a, b: [(cx + r * math.cos(t), cy + r * math.sin(t)) for t in (a + (b - a) * i / 400 for i in range(401))]
    smile = bend(-0.030, -0.030, 0.250, math.pi * 1.02, math.pi * 2) + bend(0.840, -0.030, 0.62, math.pi, math.pi * 0.62)
    eyes = [(x, 0.008 + 0.108 * i / 40) for x in (-0.118, 0.042) for i in range(41)]
    for line, r in ((smile, 78), (eyes, 56)):
        for x, y in (at(*p) for p in line): d.ellipse((x - r, y - r, x + r, y + r), fill=255)
    out = Image.new("RGBA", (size, size))
    out.putalpha(im.resize((size, size), Image.LANCZOS))
    return out


with tempfile.TemporaryDirectory() as work:
    work = Path(work)
    if "--keep" not in sys.argv:
        subprocess.run(["swiftc", "-O", "-suppress-warnings", ROOT / "tools/icon.swift", "-o", work / "icon"], check=True)
        subprocess.run([work / "icon", ICON, "0", "1024", "300"], check=True)
    big, folder = Image.open(ICON).convert("RGBA"), work / "Gibbon.iconset"; folder.mkdir()
    for side in (16, 32, 128, 256, 512):
        for scale in (1, 2):
            big.resize((side * scale,) * 2, Image.LANCZOS).save(folder / f"icon_{side}x{side}{'@2x' if scale == 2 else ''}.png")
    subprocess.run(["iconutil", "-c", "icns", folder, "-o", LOOKS / "Gibbon.icns"], check=True)
menu_bar(18).save(LOOKS / "MenuBarIcon.png"); menu_bar(36).save(LOOKS / "MenuBarIcon@2x.png")
