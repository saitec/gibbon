# /// script
# dependencies = ["pillow", "numpy"]
# ///
"""Swings the gibbon from its hand on flat Sloosh yellow, blinking as it goes. Mascot/blink.mp4 in; swing.webp, swing.mp4 and app/hang*.webp out.
Run: uv run tools/swing.py   (needs ffmpeg on PATH, or FFMPEG=/path/to/ffmpeg)"""
import math, os, subprocess
from pathlib import Path
import numpy as np
from PIL import Image

ART = Path(__file__).resolve().parent.parent / "Mascot"
FFMPEG, YELLOW, N = os.environ.get("FFMPEG", "ffmpeg"), (254, 204, 21), 960
raw = subprocess.run([FFMPEG, "-v", "error", "-i", ART / "blink.mp4", "-vf", "fps=20", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], capture_output=True, check=True).stdout
film = np.frombuffer(raw, np.uint8).reshape(-1, N, N, 3)


def figure(frame):
    """Yellow has bright red and no blue. Black clay lacks the red and cream fur has the blue, so either one means gibbon."""
    f = frame.astype(np.float32)
    alpha = np.clip(np.maximum((205 - f[..., 0]) / 55, (f[..., 2] - 85) / 55), 0, 1)
    return Image.fromarray(np.dstack([frame, (alpha * 255).astype(np.uint8)]), "RGBA")


def pose(im, angle, size):
    """Turns about the hand, which holds the top edge."""
    big = Image.new("RGBA", (N, N)); big.alpha_composite(im.rotate(angle, Image.BICUBIC, center=(345, -14)))
    return big.resize((size, size), Image.LANCZOS)


there = list(range(0, len(film), 1)); order = there + there[-2:0:-1]     # out and back, so the blink has no seam
count, swings = len(order), 3
frames = []
for i, at in enumerate(order):
    ground = Image.new("RGBA", (720, 720), YELLOW + (255,))
    ground.alpha_composite(pose(figure(film[at]), 8 * math.sin(2 * math.pi * swings * i / count), 720)); frames.append(ground.convert("RGB"))
small = [f.resize((400, 400), Image.LANCZOS) for f in frames[::2]]
small[0].save(ART / "swing.webp", save_all=True, append_images=small[1:], duration=100, loop=0, quality=62, method=6)
pipe = subprocess.Popen([FFMPEG, "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "720x720", "-r", "20", "-i", "-", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "20", "-movflags", "+faststart", ART / "swing.mp4"], stdin=subprocess.PIPE)
for f in frames: pipe.stdin.write(f.tobytes())
pipe.stdin.close(); pipe.wait()
shut = min(range(len(film)), key=lambda i: film[i][270:345, 440:570].astype(int).max(axis=2).mean() if 40 < i < 90 else 1e9)
for name, at in (("hang", 0), ("hang-blink", shut)):
    im = figure(film[at]); im.crop((290, 0, 670, 850)).resize((268, 600), Image.LANCZOS).save(ART / "app" / f"{name}.webp", quality=88, method=6)
print(count, "frames, eyes shut at", shut)
