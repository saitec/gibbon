# /// script
# dependencies = ["pillow"]
# ///
"""Makes everything the gibbon appears in from the four cut-outs in Mascot/: app pictures, the app icon, the menu bar icon and the ASCII art.
Run: uv run tools/mascot.py"""
import subprocess, tempfile
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
ART, LOOKS = ROOT / "Mascot", ROOT / "Looks"
YELLOW, INK, CREAM = (254, 204, 21), (10, 10, 10), (238, 226, 203)


def cut(name):
    """The figure alone, trimmed. The clay's soft ground shadow goes: a critter brings its own light and no shadow."""
    im = Image.open(ART / f"{name}.png").convert("RGBA")
    alpha = im.getchannel("A").point(lambda a: 0 if a < 90 else min(255, int((a - 90) * 255 / 120)))
    im.putalpha(alpha)
    return im.crop(alpha.getbbox())


def fit(im, height):
    return im.resize((round(im.width * height / im.height), height), Image.LANCZOS)


def tile(size, radius, colour):
    """A rounded square, drawn large and scaled down so its edge is clean."""
    mask = Image.new("L", (size * 4, size * 4))
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, size * 4 - 1, size * 4 - 1), radius * 4, fill=255)
    out = Image.new("RGBA", (size, size), colour + (0,))
    out.paste(Image.new("RGBA", (size, size), colour + (255,)), mask=mask.resize((size, size), Image.LANCZOS))
    return out


def icon():
    """The gibbon hangs from the top edge of the tile, so the tile is the branch."""
    face = tile(824, 186, YELLOW)
    figure = fit(cut("hang"), 940)
    layer = Image.new("RGBA", (824, 824))
    top = figure.crop((0, 130, figure.width, figure.height))
    layer.alpha_composite(top, (412 - round(top.width * .56), 0))
    layer.putalpha(ImageChops.multiply(layer.getchannel("A"), face.getchannel("A")))
    face.alpha_composite(layer)
    out = Image.new("RGBA", (1024, 1024))
    out.alpha_composite(face, (100, 100))
    return out


def small_icon():
    """At 16 and 32 px only the face reads."""
    face, head = tile(824, 186, YELLOW), cut("film")
    head = head.crop((round(head.width * .2), 0, round(head.width * .8), round(head.height * .49)))
    head = fit(head, 640)
    face.alpha_composite(head, (412 - head.width // 2, 110))
    out = Image.new("RGBA", (1024, 1024))
    out.alpha_composite(face, (100, 100))
    return out


def menu_bar(size):
    """One colour, so macOS can tint it: ears, head, the pale ring left open, the dark face inside."""
    k = 32
    im = Image.new("L", (18 * k, 18 * k))
    d = ImageDraw.Draw(im)
    def dot(x, y, rx, ry, v): d.ellipse(((x - rx) * k, (y - ry) * k, (x + rx) * k, (y + ry) * k), fill=v)
    dot(2.6, 9, 1.9, 2.3, 255); dot(15.4, 9, 1.9, 2.3, 255)
    dot(9, 9, 7, 7.4, 255); dot(9, 9.7, 5.5, 5.7, 0)
    dot(6.9, 8.6, 2.5, 2.5, 255); dot(11.1, 8.6, 2.5, 2.5, 255); dot(9, 11.6, 2.9, 2.5, 255)
    for x in (6.8, 11.2): d.rectangle(((x - 1.25) * k, 8.5 * k, (x + 1.25) * k, 9.35 * k), fill=0)
    out = Image.new("RGBA", (size, size))
    out.putalpha(im.resize((size, size), Image.LANCZOS))
    return out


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
    big, little = icon(), small_icon()
    big.save(ART / "icon.png")
    with tempfile.TemporaryDirectory() as work:
        folder = Path(work) / "Gibbon.iconset"; folder.mkdir()
        for side in (16, 32, 128, 256, 512):
            for scale in (1, 2):
                px = side * scale
                (little if px <= 32 else big).resize((px, px), Image.LANCZOS).save(folder / f"icon_{side}x{side}{'@2x' if scale == 2 else ''}.png")
        subprocess.run(["iconutil", "-c", "icns", folder, "-o", LOOKS / "Gibbon.icns"], check=True)
    menu_bar(18).save(LOOKS / "MenuBarIcon.png"); menu_bar(36).save(LOOKS / "MenuBarIcon@2x.png")
    (ART / "gibbon.txt").write_text(ascii_art("hang", 46)); (ART / "face.txt").write_text(ascii_art("film", 60, .5))
    ground = Image.new("RGB", (1080, 1080), YELLOW); figure = fit(cut("hang"), 940); ground.paste(figure, (540 - figure.width // 2 - 20, 0), figure); ground.save(ART / "hang-yellow.jpg", quality=95)
