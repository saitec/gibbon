# /// script
# dependencies = ["pillow", "numpy"]
# ///
"""Cuts the gibbon's moves out of their yellow ground for the notch. Mascot/moves/*.mp4 and blink.mp4 in; app/move-*.webp out, one sheet of pictures per move.
Run: uv run tools/moves.py [move]   (needs ffmpeg on PATH, or FFMPEG=/path/to/ffmpeg)"""
import os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import numpy as np
from PIL import Image

ART = Path(__file__).resolve().parent.parent / "Mascot"
FFMPEG, N, SIDE, ACROSS, FPS = os.environ.get("FFMPEG", "ffmpeg"), 720, 288, 10, 24
# Which part of each film to keep, in seconds.
MOVES = {"play": ("moves/play.mp4", 0.35, 5.04), "climb": ("moves/climb.mp4", 0.7, 3.62), "cheer": ("moves/cheer.mp4", 0.6, 4.04), "doze": ("blink.mp4", 1.5, 3.7)}


def cut(frame, ground):
    """How far a dot is from the yellow says how much of it is gibbon. Then the yellow that leaked into the edge comes out again."""
    f = frame.astype(np.float32)
    alpha = np.clip(np.maximum((ground[0] - 45 - f[..., 0]) / 60, (f[..., 2] - ground[2] - 28) / 42), 0, 1)[..., None]
    clean = np.clip((f - ground * (1 - alpha)) / np.maximum(alpha, 0.05), 0, 255)
    clean[..., 2] = np.minimum(clean[..., 2], clean[..., 1])     # taking yellow out must not leave violet behind
    # Yellow light on black clay: no red without blue there.
    dark = clean.max(-1, keepdims=True) < 130
    clean = np.where(dark, np.minimum(clean, clean[..., 2:3] + 14), clean)
    return Image.fromarray(np.dstack([clean, alpha * 255]).astype(np.uint8), "RGBA").resize((SIDE, SIDE), Image.LANCZOS)


def sheet(name):
    film, start, end = MOVES[name]
    raw = subprocess.run([FFMPEG, "-v", "error", "-ss", str(start), "-to", str(end), "-i", ART / film, "-vf", f"fps={FPS},scale={N}:{N}:flags=lanczos", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], capture_output=True, check=True).stdout
    frames = np.frombuffer(raw, np.uint8).reshape(-1, N, N, 3)
    pictures = [cut(f, np.median(np.concatenate([f[:, :12].reshape(-1, 3), f[:, -12:].reshape(-1, 3)]), axis=0).astype(np.float32)) for f in frames]
    out = Image.new("RGBA", (SIDE * ACROSS, SIDE * -(-len(pictures) // ACROSS)))
    for i, p in enumerate(pictures): out.paste(p, (i % ACROSS * SIDE, i // ACROSS * SIDE))
    path = ART / "app" / f"move-{name}-{len(pictures)}.webp"
    for old in path.parent.glob(f"move-{name}-*.webp"): old.unlink()
    out.save(path, quality=82, method=4)
    return f"{path.name} {path.stat().st_size // 1024} KB"


with ThreadPoolExecutor(4) as pool: print(*pool.map(sheet, sys.argv[1:] or MOVES), sep="\n")
