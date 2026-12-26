# /// script
# dependencies = ["pillow"]
# ///
"""Lays the still of every card on one sheet, as small as people see them: test/work/shelf-<group>.jpg.
Run: uv run test/shelf.py stories films captions looks"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw
ROOT = Path(__file__).resolve().parent.parent
for group in sys.argv[1:]:
    files = sorted((ROOT / "Previews" / group).glob("*.webp")); wide = 7; big = Image.new("RGB", (wide * 262, -(-len(files) // wide) * 168), "white"); pen = ImageDraw.Draw(big)
    for i, f in enumerate(files):
        x, y = i % wide * 262, i // wide * 168; big.paste(Image.open(f).convert("RGB").resize((256, 144), Image.LANCZOS), (x + 3, y + 3)); pen.text((x + 5, y + 149), f.stem, fill="black")
    big.save(ROOT / f"test/work/shelf-{group}.jpg", quality=88)
