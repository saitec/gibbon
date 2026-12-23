# /// script
# dependencies = ["playwright", "imageio-ffmpeg", "pillow"]
# ///
"""Makes the little films on every card: Previews/{looks,talking,channels,edits,worlds}/<id>.webp. Frame 0 is the best moment, so it is also the still.
Run: uv run tools/previews.py [looks|talking|channels|edits|worlds] [id ...]
Add a style? Add its JSON in Styles/, a scene in tools/previews/styles.html, and run this."""
import asyncio, io, json, sys
from pathlib import Path
from PIL import Image
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "test"))
import kit
from kit import ROOT, WORK, ff, looks, studio, words

OUT, SIZE, FPS = ROOT / "Previews", (400, 225), 12
BEST = {"calm-chapters": 2.4, "step-cards": 1.75, "object-lab": 1.5, "demo-tour": 1.35, "fireship": 1.9, "johnny-harris": 2.7, "reallifelore": 2.95, "oversimplified": 2.3, "vox": 2.6, "3blue1brown": 3, "kurzgesagt": 1.75, "bill-wurtz": 1.9, "marked-page": 1.4, "grid-card": 2.4, "growing-diagram": 2.4, "cutout-proof": 1.35, "torn-paper": 1.4, "giant-words": 1.2}


def save(group, name, frames, best):
    """Starts at the best frame and runs round to it again."""
    at = min(len(frames) - 1, int(best * FPS)); frames = [f.convert("RGB").resize(SIZE, Image.LANCZOS) for f in frames[at:] + frames[:at]]
    file = OUT / group / f"{name}.webp"; file.parent.mkdir(parents=True, exist_ok=True)
    for quality in (58, 46, 34):
        frames[0].save(file, save_all=True, append_images=frames[1:], duration=round(1000 / FPS), loop=0, quality=quality, method=4)
        if file.stat().st_size < 130_000: break
    print(f"{group}/{name}", len(frames), "frames", file.stat().st_size // 1024, "KB")


async def shoot(page): return Image.open(io.BytesIO(await page.screenshot(type="jpeg", quality=92)))


async def styles(film, group, only):
    media = WORK / "media"; media.mkdir(exist_ok=True); kit.Server.media = media
    Image.open(ROOT / "Mascot/studio.jpg").resize((1200, 675), Image.LANCZOS).save(media / "room.jpg", quality=92)
    cut = Image.open(ROOT / "Mascot/studio-cut.webp"); cut.crop(cut.getbbox()).save(media / "gibbon.webp", quality=92)
    for n, t in ((1, 6), (2, 26)): ff("-ss", t, "-i", kit.take() / "screen.mov", "-frames:v", 1, "-vf", "crop=1760:964:80:56", media / f"tabs{n}.jpg")
    page = await film.browser.new_page(viewport=dict(width=800, height=450)); page.on("pageerror", lambda e: print("page error:", e)); await page.goto(film.home + "/styles.html")
    for file in sorted((ROOT / "Styles" / group).glob("*.json")):
        if only and file.stem not in only: continue
        await page.evaluate("id => start(id)", file.stem); frames = []
        for n in range(int(3.2 * FPS)): await page.evaluate("t => draw(t)", n / FPS); frames.append(await shoot(page))
        save(group, file.stem, frames, BEST.get(file.stem, 1.5))


async def every_look(film, only):
    names = looks(); told = words(); best = {}
    for name in names:
        if only and name not in only: continue
        page, r = await film(dict(template=name, scenes=[dict(kind="words", text="Forty\ntabs", hold=1.25), dict(kind="screen", source=16.6, crop=[.04, .05, .92, .88], hold=1.35), dict(kind="words", text="One\nplace", hold=1)]), told, scale=.5)
        frames = []
        for n in range(int((r["duration"] - .5) * FPS)): await page.evaluate("t => FILM.seek(t)", n / FPS); frames.append(await shoot(page))
        last = r["scenes"][-1]; save("looks", name, frames, last["at"] + .95); await page.close(); best[name] = frames
    if not only or "pick" in only:
        chosen = ["pop", "field", "stage", "blueprint", "scrap", "midnight", "blocks", "daylight"]; frames = []
        for name in chosen:
            with Image.open(OUT / f"looks/{name}.webp") as im: frames += [im.convert("RGB")] * 5
        save("looks", "pick", frames, 0)


async def worlds(film, only):
    """Six places for the immersive templates, each a real scene drawn by the film engine."""
    import kit
    kit.Server.scenes = ROOT / "tools/previews/worlds"
    for file in sorted(kit.Server.scenes.glob("*.js")):
        if only and file.stem not in only: continue
        page, r = await film(dict(template="stage", scenes=[dict(kind="made", text=file.stem, module=f"/scenes/{file.name}", source=16.6, hold=3.2), dict(kind="end", text="Done", hold=1)]), words(), scale=.42)
        frames = []
        for n in range(int(3 * FPS)): await page.evaluate("t => FILM.seek(t)", .1 + n / FPS); frames.append(await shoot(page))
        print(file.stem, r.get("faults")); save("worlds", file.stem, frames, 1.9); await page.close()


def edits(only):
    """The three edits show the three demo films, so a card never promises more than Gibbon makes. (start, length) pairs are the moments shown."""
    for name, parts in json.loads((ROOT / "tools/previews/edits.json").read_text()).items():
        if only and name not in only: continue
        frames = []
        for n, (start, length) in enumerate(parts):
            ff("-ss", start, "-t", length, "-i", ROOT / f"docs/films/{name}.mp4", "-vf", f"fps={FPS},scale=800:-2", WORK / f"edit-{n}-%03d.png")
            for f in sorted(WORK.glob(f"edit-{n}-*.png")): frames.append(Image.open(f).copy()); f.unlink()
        save("edits", name, frames, 0)


async def main(group=None, *only):
    async with studio() as film:
        if group in (None, "talking"): await styles(film, "talking", only)
        if group in (None, "channels"): await styles(film, "channels", only)
        if group in (None, "looks"): await every_look(film, only)
        if group in (None, "worlds"): await worlds(film, only)
    if group in (None, "edits"): edits(only)

asyncio.run(main(*sys.argv[1:]))
