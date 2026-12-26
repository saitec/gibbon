# /// script
# dependencies = ["playwright", "imageio-ffmpeg", "pillow"]
# ///
"""Makes the little films on every card: Previews/{looks,captions,talking,channels,stories,films,edits,worlds}/<id>.webp. Frame 0 is the best moment, so it is also the still.
Run: uv run tools/previews.py [looks|captions|talking|channels|stories|films|edits|worlds] [id ...]
Add a style? Add its JSON in Styles/, its card in tools/previews/cards/<id>.js, and run this. Name ids and you also get test/work/card-<id>.jpg, a sheet to look at."""
import asyncio, base64, io, json, re, sys
from pathlib import Path
from PIL import Image
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "test"))
import kit
from kit import ROOT, WORK, ff, looks, studio, words

OUT, SIZE, FPS = ROOT / "Previews", (400, 225), 12
BEST = {"calm-chapters": 2.4, "step-cards": 1.75, "object-lab": 1.5, "demo-tour": 1.35, "fireship": 1.9, "johnny-harris": 2.7, "reallifelore": 2.95, "oversimplified": 2.3, "vox": 2.6, "3blue1brown": 3, "kurzgesagt": 1.75, "bill-wurtz": 1.9, "marked-page": 1.4, "grid-card": 2.4, "growing-diagram": 2.4, "cutout-proof": 1.35, "torn-paper": 1.4, "giant-words": 1.2}


def best(id):
    """The second a card opens on. Newer cards say it themselves, on their first line: // best 1.8"""
    card = ROOT / f"tools/previews/cards/{id}.js"; said = re.match(r"// best ([\d.]+)", card.read_text()) if card.exists() else None
    return float(said[1]) if said else BEST.get(id, 1.5)


def sheet(name, frames):
    """Twelve moments of a card on one picture, for looking at."""
    big = Image.new("RGB", (4 * 404, 3 * 229), "#888")
    for i in range(12): big.paste(frames[i * (len(frames) - 1) // 11].convert("RGB").resize(SIZE, Image.LANCZOS), (i % 4 * 404, i // 4 * 229))
    big.save(WORK / f"card-{name}.jpg", quality=86)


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
    if not (media / "gibbon.webp").exists(): cut = Image.open(ROOT / "Mascot/studio-cut.webp"); cut.crop(cut.getbbox()).save(media / "gibbon.webp", quality=92)
    for n, t in ((1, 6), (2, 26)): ff("-ss", t, "-i", kit.take() / "screen.mov", "-frames:v", 1, "-vf", "crop=1760:964:80:56", media / f"tabs{n}.jpg")
    page = await film.browser.new_page(viewport=dict(width=800, height=450)); page.on("pageerror", lambda e: print("page error:", e)); await page.goto(film.home + "/styles.html")
    for file in sorted((ROOT / "Styles" / group).glob("*.json")):
        if only and file.stem not in only: continue
        await page.evaluate("id => start(id)", file.stem); frames = []
        for n in range(int(3.2 * FPS)): await page.evaluate("t => draw(t)", n / FPS); frames.append(await shoot(page))
        save(group, file.stem, frames, best(file.stem)); only and sheet(file.stem, frames)


async def every_look(film, only):
    names = looks(); told = words()
    for name in names:
        if only and name not in only: continue
        page, r = await film(dict(template=name, scenes=[dict(kind="words", text="Forty\ntabs", hold=1.25), dict(kind="screen", source=16.6, crop=[.04, .05, .92, .88], hold=1.35), dict(kind="words", text="One\nplace", hold=1)]), told, scale=.5)
        frames = []
        for n in range(int((r["duration"] - .5) * FPS)): await page.evaluate("t => FILM.seek(t)", n / FPS); frames.append(await shoot(page))
        last = r["scenes"][-1]; save("looks", name, frames, last["at"] + .95); await page.close()
    if not only or "pick" in only:
        chosen = ["pop", "field", "stage", "blueprint", "scrap", "midnight", "blocks", "daylight"]; frames = []
        for name in chosen:
            with Image.open(OUT / f"looks/{name}.webp") as im: frames += [im.convert("RGB")] * 5
        save("looks", "pick", frames, 0)


async def captions(film, only):
    """The gibbon says a line, and the words land the way this style sets them. Same engine as a real film."""
    page = await film.browser.new_page(); await page.goto(film.home + "/index.html"); names = await page.evaluate("Object.keys(FILM.CAPTIONS)"); await page.close()
    looks_ = dict(skew="amber", cobalt="cobalt", bigword="stare", boxed="noir", two="signal", marker="coin", goldword="gold", mint="lime", select="marble", mixed="marigold", script="parchment", strip="redline", accent="render", inkstrip="comic", amberpill="dusk", track="mat", duo="reel", comic="toon", label="kraft", pen="notebook", book="ink")
    cut = Image.open(ROOT / "Mascot/studio-cut.webp"); out = io.BytesIO(); cut.crop(cut.getbbox()).resize((700, round(700 * cut.getbbox()[3] / cut.getbbox()[2])), Image.LANCZOS).save(out, "webp"); face = "data:image/webp;base64," + base64.b64encode(out.getvalue()).decode()
    said = "all of your forty tabs finally live in one good place".split(); told = [dict(text=w, start=.35 * i, end=.35 * i + .3) for i, w in enumerate(said)]
    for name in names:
        if only and name not in only: continue
        page, r = await film(dict(template=looks_.get(name, "midnight"), say=name, captions=True, aspect="9:16", scenes=[dict(kind="camera", say=[[0, len(said) - 1]]), dict(kind="end", text="Done", hold=.5)]), told, scale=.5)
        # Big words in the open, on their own look, and the one who says them underneath.
        await page.evaluate("""async src => { const said = document.querySelector('.said'), room = said.parentElement; [...room.children].forEach(e => e !== said && (e.style.visibility = 'hidden'));
          said.style.cssText += ';top:760px;bottom:auto;height:330px;align-items:center'; const all = [...said.children].map(e => { e.style.display = ''; return e.offsetWidth }); said.style.transform = `scale(${Math.min(1.7, 1010 / Math.max(...all))})`; const i = new Image(); i.src = src; i.style.cssText = 'position:absolute;left:50%;top:1135px;width:560px;transform:translateX(-50%)'; room.append(i); await i.decode() }""", face)
        frames, full = [], []
        for n in range(int(4.1 * FPS)):
            await page.evaluate("t => FILM.seek(t)", .2 + n / FPS); frames.append(Image.open(io.BytesIO(await page.screenshot(type="jpeg", quality=92, clip=dict(x=0, y=720, width=1080, height=608)))))
            full.append(await page.evaluate("[...document.querySelectorAll('.said>div')].filter(e => e.style.display !== 'none').flatMap(e => [...e.querySelectorAll('span')]).filter(e => e.style.opacity === '1').map(e => e.textContent).join('').length"))
        save("captions", name, frames, (max(range(len(full)), key=lambda n: (full[n], n)) + .5) / FPS); only and sheet(name, frames); await page.close()
    if not only or "pick" in only:
        frames = []
        for name in ("goldword", "mint", "strip", "marker", "bigword", "select", "duo", "track"):
            with Image.open(OUT / f"captions/{name}.webp") as im: frames += [im.convert("RGB")] * 5
        save("captions", "pick", frames, 0)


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
        for kind in ("talking", "channels", "stories", "films"):
            if group in (None, kind): await styles(film, kind, only)
        if group in (None, "looks"): await every_look(film, only)
        if group in (None, "captions"): await captions(film, only)
        if group in (None, "worlds"): await worlds(film, only)
    if group in (None, "edits"): edits(only)

asyncio.run(main(*sys.argv[1:]))
