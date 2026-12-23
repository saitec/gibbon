# /// script
# dependencies = ["pillow"]
# ///
"""Makes everything the gibbon appears in from the four cut-outs in Mascot/: app pictures and the ASCII art. The icon has its own script, tools/icon.py.
Run: uv run tools/mascot.py"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "Mascot"
YELLOW = (254, 204, 21)


def cut(name):
    """The figure alone, trimmed. The clay's soft ground shadow goes: a critter brings its own light and no shadow."""
    im = Image.open(ART / f"{name}.png").convert("RGBA")
    alpha = im.getchannel("A").point(lambda a: 0 if a < 90 else min(255, int((a - 90) * 255 / 120)))
    im.putalpha(alpha)
    return im.crop(alpha.getbbox())


def fit(im, height):
    return im.resize((round(im.width * height / im.height), height), Image.LANCZOS)


def ascii_art(name, columns, crop=1.0):
    """Two passes: dark clay becomes dense characters, pale clay stays light, and the ground is empty."""
    im = cut(name); im = im.crop((0, 0, im.width, round(im.height * crop)))
    rows = round(columns * im.height / im.width * .5)
    im = im.resize((columns, rows), Image.LANCZOS); lines = []
    for y in range(rows):
        line = ""
        for x in range(columns):
            r, g, b, a = im.getpixel((x, y)); v = (r + g + b) / 3
            line += " " if a < 110 else "@%#*+=-:."[min(8, int(v / 20))] if v < 150 else ":." [v > 200]
        lines.append(line.rstrip())
    return "\n".join(lines).strip("\n") + "\n"


if __name__ == "__main__":
    (ART / "app").mkdir(exist_ok=True)
    for name, height in (("sit", 360), ("film", 360), ("camera", 360)):
        fit(cut(name), height).save(ART / "app" / f"{name}.webp", quality=88, method=6)
    (ART / "gibbon.txt").write_text(ascii_art("hang", 46)); (ART / "face.txt").write_text(ascii_art("film", 60, .5))
    ground = Image.new("RGB", (1080, 1080), YELLOW); figure = fit(cut("hang"), 940); ground.paste(figure, (540 - figure.width // 2 - 20, 0), figure); ground.save(ART / "hang-yellow.jpg", quality=95)
