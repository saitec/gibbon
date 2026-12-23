# /// script
# dependencies = ["pillow"]
# ///
"""Draws the app icon with tools/icon.swift, then makes the icns and the menu bar icon.
Run: uv run tools/icon.py          (about three minutes, it's a real 3D render)
     uv run tools/icon.py --keep   (reuse Mascot/icon.png)"""
import subprocess, sys, tempfile
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
ICON, LOOKS = ROOT / "Mascot/icon.png", ROOT / "Looks"


def menu_bar(size):
    """The same face in one colour, so macOS can tint it."""
    im = Image.new("L", (1024, 1024)); d = ImageDraw.Draw(im); cx, cy = 512, 600
    d.line([(430, -40), (450, 200), (470, 330)], fill=255, width=120, joint="curve")
    d.ellipse((cx - 330, cy - 330, cx + 330, cy + 330), fill=255)
    d.ellipse((cx - 200, cy - 200, cx + 200, cy + 200), fill=0)
    for x in (cx - 98, cx + 98): d.pieslice((x - 78, cy - 88, x + 78, cy + 68), 0, 180, fill=255)
    out = Image.new("RGBA", (size, size))
    out.putalpha(im.rotate(4, center=(cx, cy), resample=Image.BICUBIC).resize((size, size), Image.LANCZOS))
    return out


with tempfile.TemporaryDirectory() as work:
    work = Path(work)
    if "--keep" not in sys.argv:
        subprocess.run(["swiftc", "-O", "-suppress-warnings", ROOT / "tools/icon.swift", "-o", work / "icon"], check=True)
        subprocess.run([work / "icon", ICON, "0", "1024", "500", "0"], check=True)
    big, folder = Image.open(ICON).convert("RGBA"), work / "Gibbon.iconset"; folder.mkdir()
    for side in (16, 32, 128, 256, 512):
        for scale in (1, 2):
            big.resize((side * scale,) * 2, Image.LANCZOS).save(folder / f"icon_{side}x{side}{'@2x' if scale == 2 else ''}.png")
    subprocess.run(["iconutil", "-c", "icns", folder, "-o", LOOKS / "Gibbon.icns"], check=True)
menu_bar(18).save(LOOKS / "MenuBarIcon.png"); menu_bar(36).save(LOOKS / "MenuBarIcon@2x.png")
