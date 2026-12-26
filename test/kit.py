"""What the tests and the preview maker share: ffmpeg, a browser, and a small server that plays the demo take to the film engine."""
import functools, glob, http.server, json, os, shutil, subprocess, threading, urllib.parse
from contextlib import asynccontextmanager
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT, FIXTURE, WORK = HERE.parent, HERE / "fixture", HERE / "work"
WORK.mkdir(exist_ok=True)
SIZES = {"16:9": (1920, 1080), "9:16": (1080, 1920), "1:1": (1080, 1080)}


@functools.cache
def ffmpeg():
    if found := os.environ.get("FFMPEG") or shutil.which("ffmpeg"): return found
    import imageio_ffmpeg
    return imageio_ffmpeg.get_ffmpeg_exe()


def ff(*args, **more): return subprocess.run([ffmpeg(), "-nostdin", "-v", "error", "-y", *map(str, args)], check=True, **more)


def take(): return FIXTURE / "Demo.gibbonrec"


def words():
    """The transcript, as the film engine wants it."""
    return [dict(text=w["text"].strip(), start=w["start"], end=w["end"]) for w in json.loads((FIXTURE / "words.json").read_text())]


def looks():
    out = subprocess.run(["node", "--input-type=module", "-e", f"import{{TEMPLATES}}from'{(ROOT / 'Film/templates.js').as_uri()}';console.log(JSON.stringify(Object.keys(TEMPLATES)))"], capture_output=True, text=True, check=True).stdout
    return json.loads(out)


class Server(http.server.SimpleHTTPRequestHandler):
    """Film/ at the root, extra scenes at /scenes/, media at /media/, and any frame of the demo take at /frame?k=screen&t=1.2."""
    scenes, media = HERE / "scenes", WORK
    def __init__(self, *a): super().__init__(*a, directory=str(ROOT / "Film"))
    def log_message(self, *a): pass
    def send(self, data, kind):
        self.send_response(200); self.send_header("content-type", kind); self.end_headers(); self.wfile.write(data)
    def do_GET(self):
        url = urllib.parse.urlparse(self.path); name = Path(url.path).name
        if url.path.startswith("/scenes/"): return self.send((self.scenes / name).read_bytes(), "text/javascript")
        if url.path.startswith("/media/"): return self.send((self.media / name).read_bytes(), "image/" + name.rsplit(".")[-1].replace("jpg", "jpeg"))
        if url.path == "/font.ttf": return self.send((ROOT / "Fonts/Outfit.ttf").read_bytes(), "font/ttf")
        if url.path == "/styles.html": return self.send((ROOT / "tools/previews/styles.html").read_bytes(), "text/html")
        if url.path.startswith("/cards/"): return self.send((ROOT / "tools/previews/cards" / name).read_bytes(), "text/javascript")
        if url.path == "/screen.html": return self.send((FIXTURE / "screen.html").read_bytes(), "text/html")
        if url.path != "/frame": return super().do_GET()
        q = dict(urllib.parse.parse_qsl(url.query)); t = round(float(q["t"]) * 12) / 12; track = q["k"]
        file = WORK / f"frames/{track}-{t:.3f}.{'png' if track == 'cutout' else 'jpg'}"; file.parent.mkdir(exist_ok=True)
        if not file.exists():
            if track == "cutout":   # the app cuts the speaker out live; here a still stands in
                from PIL import Image
                im = Image.new("RGBA", (1920, 1080)); me = Image.open(ROOT / "Mascot/studio-cut.webp"); me = me.resize((842, round(842 * me.height / me.width))); im.alpha_composite(me, (528, 172)); im.save(file)
            else: ff("-ss", f"{t:.3f}", "-i", take() / ("camera.mov" if track == "camera" else "screen.mov"), "-frames:v", 1, "-q:v", 3, file)
        self.send(file.read_bytes(), "image/png" if track == "cutout" else "image/jpeg")


@asynccontextmanager
async def studio():
    """Yields open(film) -> (page, what the engine said about it)."""
    from playwright.async_api import async_playwright
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Server); threading.Thread(target=server.serve_forever, daemon=True).start()
    home = f"http://127.0.0.1:{server.server_port}"
    async with async_playwright() as p:
        shells = sorted(glob.glob(str(Path.home() / "Library/Caches/ms-playwright/chromium_headless_shell-*/*/*headless*shell")))
        browser = await p.chromium.launch(executable_path=shells[-1] if shells else None, args=["--use-angle=metal", "--enable-gpu", "--ignore-gpu-blocklist"])
        async def film(film, words, made=None, sizes=None, scale=1):
            w, h = SIZES[film.get("aspect", "16:9")]; page = await browser.new_page(viewport=dict(width=w, height=h), device_scale_factor=scale)
            page.on("pageerror", lambda e: print("page error:", e)); page.on("console", lambda m: m.type == "error" and print("console:", m.text))
            await page.goto(home + "/index.html")
            # Not wait_for_function: when the page is slow it asks again with eval, and a sealed page says no.
            for _ in range(600):
                if await page.evaluate("!!window.FILM"): break
                await page.wait_for_timeout(50)
            said = await page.evaluate("([film, words, size, made]) => FILM.load(film, words, {size, made, frame: (k, t) => `/frame?k=${k}&t=${t.toFixed(3)}`}).then(r => ({...r, problems: FILM.check(film, words, r)}))", [film, words, sizes or dict(screen=[1920, 1080], camera=[1920, 1080]), made or {}])
            return page, said
        film.browser, film.home = browser, home
        yield film
        await browser.close()
    server.shutdown()
