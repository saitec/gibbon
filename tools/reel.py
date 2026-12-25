# The little turning reel, drawn by the waiting scene itself: uv run --with playwright==1.63 python tools/reel.py
import base64, functools, glob, http.server, os, threading, time
from playwright.sync_api import sync_playwright
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *a): pass
server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(Quiet, directory=R + "/Film")); threading.Thread(target=server.serve_forever, daemon=True).start()
chrome = glob.glob(os.path.expanduser("~/Library/Caches/ms-playwright/chromium-*/*/*.app/Contents/MacOS/*"))[-1]
with sync_playwright() as p:
    # On the processor: slower, and it never fights another program for the graphics chip.
    b = p.chromium.launch(executable_path=chrome, args=["--use-angle=swiftshader", "--enable-unsafe-swiftshader"]); page = b.new_page(); bad = []
    page.on("pageerror", lambda e: bad.append(str(e))); page.goto(f"http://127.0.0.1:{server.server_port}/wait.html?pose"); t = time.time()
    while not page.evaluate("window.READY || false"):
        page.wait_for_timeout(150); assert not bad and time.time() - t < 60, bad or "too slow"
    open(R + "/Mascot/reel.png", "wb").write(base64.b64decode(page.evaluate("WAIT.reels()").split(",")[1])); b.close()
