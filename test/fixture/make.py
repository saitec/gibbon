# /// script
# dependencies = ["playwright", "imageio-ffmpeg", "pillow"]
# ///
"""Builds the demo take from its parts: voice.m4a, face.mp4, screen.html and words.json become Demo.gibbonrec.
Run: uv run test/fixture/make.py"""
import asyncio, json, re, subprocess, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from kit import FIXTURE, ff, ffmpeg, studio, take


async def main():
    out = take(); out.mkdir(exist_ok=True)
    seconds = length(FIXTURE / "voice.m4a")
    spoken = json.loads((FIXTURE / "words.json").read_text()) if (FIXTURE / "words.json").exists() else []
    click = next((w["start"] for i, w in enumerate(spoken) if w["text"].strip().lower().startswith("click")), 16) + .35
    async with studio() as film:
        page = await film.browser.new_page(viewport=dict(width=1920, height=1080)); await page.goto(film.home + "/screen.html"); await page.evaluate("document.fonts.ready")
        pipe = subprocess.Popen([ffmpeg(), "-v", "error", "-y", "-f", "image2pipe", "-c:v", "mjpeg", "-r", "24", "-i", "-", "-i", str(FIXTURE / "voice.m4a"), "-map", "0:v", "-map", "1:a", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "21", "-c:a", "aac", "-ac", "1", "-b:a", "128k", str(out / "screen.mov")], stdin=subprocess.PIPE)
        for n in range(int(seconds * 24)): await page.evaluate("([t, c]) => at(t, c)", [n / 24, click]); pipe.stdin.write(await page.screenshot(type="jpeg", quality=90))
        pipe.stdin.close(); pipe.wait()
    if (FIXTURE / "face.mp4").exists(): ff("-stream_loop", -1, "-i", FIXTURE / "face.mp4", "-t", f"{seconds:.2f}", "-an", "-vf", "scale=1920:1080,fps=24", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", 21, out / "camera.mov")
    (out / "capture.json").write_text(json.dumps(dict(version=1, createdAt="2026-12-23T00:00:00Z", duration=seconds, pixelWidth=1920, pixelHeight=1080, pixelScale=1, includesMicrophone=True, includesSystemAudio=False)))
    (out / "input.json").write_text(json.dumps(dict(formatVersion=1, travel=[], presses=[dict(time=click, x=.918, y=.159, button=0, phase="down")], keystrokes=[], keyPresses=[], artwork=[], isSanitized=True)))
    if spoken: (out / "cut").mkdir(exist_ok=True); (out / "cut/words.json").write_text(json.dumps(spoken))
    print(out, f"{seconds:.1f} s, click at {click:.2f}")


def length(file):
    told = subprocess.run([ffmpeg(), "-i", str(file)], capture_output=True, text=True).stderr
    h, m, s = re.search(r"Duration: (\d+):(\d+):([\d.]+)", told).groups(); return int(h) * 3600 + int(m) * 60 + float(s)

asyncio.run(main())
