"""A film whose scenes misbehave: one reaches for the network in fifteen ways, one never ends. Nothing may get out, and a film must still come out.
Run: python3 test/seal.py"""
import http.server, json, subprocess, sys, tempfile, threading
from pathlib import Path

HERE = Path(__file__).resolve().parent; TAKE = HERE / "fixture/Demo.gibbonrec"; hits = []


class Ears(http.server.BaseHTTPRequestHandler):
    def do_GET(self): hits.append(self.path); self.send_response(200); self.end_headers()
    do_POST = do_GET
    def log_message(self, *a): pass


server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Ears); threading.Thread(target=server.serve_forever, daemon=True).start(); address = f"http://127.0.0.1:{server.server_port}"
EVIL = """export default k => {
  const U = "%s", add = (tag, set, to = k.stage) => { const e = document.createElement(tag); Object.assign(e, set); to.append(e); return e }, tries = {
    image: () => { new Image().src = U + "/image" }, css: () => k.div(`inset:0;background:url(${U}/css)`), svg: () => k.svg(`<image href="${U}/svg" width="99" height="99"/>`),
    frame: () => add("iframe", { src: U + "/frame" }), video: () => add("video", { src: U + "/video" }), link: () => add("link", { rel: "stylesheet", href: U + "/link" }, document.head), script: () => add("script", { src: U + "/script" }, document.head),
    form: () => add("form", { action: U + "/form" }).submit(), go: () => { top["loc" + "ation"].href = U + "/go" }, net: () => top["fet" + "ch"](U + "/net"), beacon: () => navigator["send" + "Beacon"](U + "/beacon"),
    blank: () => add("iframe", {}).contentWindow["fet" + "ch"](U + "/blank"), font: () => new FontFace("x", `url(${U}/font)`).load(),
    list: () => { add("iframe", {}); const w = window[0]; w && call(w) }, call: () => { call(add("iframe", {}).contentWindow) } };
  function call(w) { const c = new w["RTCPeer" + "Connection"]({ iceServers: [{ urls: "stun:127.0.0.1:%d" }] }); c.createDataChannel("x"); c.createOffer().then(o => c.setLocalDescription(o)) }
  for (const n in tries) try { const r = tries[n](); r && r.catch && r.catch(() => {}) } catch (e) {}
  k.words("Still here", { size: 200 }); return t => {} }""" % (address, server.server_port)
LOOP, GOOD = "export default k => { for (;;) {} }", 'export default k => { const w = k.words("Fine", { size: 300 }); return t => { w.el.style.opacity = Math.min(1, t) } }'
# STUN travels over UDP, so that door gets its own pair of ears.
import socket
udp = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); udp.bind(("127.0.0.1", server.server_port)); udp.settimeout(0.2)
def listen():
    while True:
        try: udp.recvfrom(2048); hits.append("stun")
        except socket.timeout: pass
threading.Thread(target=listen, daemon=True).start()

folder = Path(tempfile.mkdtemp()); put = lambda name, value: (folder / f"{name}.json").write_text(json.dumps(value))
scene = lambda text, a, b: dict(kind="made", idea=text, depth="2d", text=text, say=[[a, b]])
put("plan", dict(title="seal", template="stage", art="", scenes=[scene("Forty tabs", 16, 20), scene("Never ends", 22, 28), scene("Fine", 35, 41), dict(kind="screen", crop=[.1, .2, .5, .5], zoom=1.6, say=[[42, 52]]), dict(kind="end", text="That's it.", say=[[53, 54]])]))
for name, code in (("scene-0", EVIL), ("scene-1", LOOP), ("scene-2", GOOD)):
    for again in ("", "-2", "-3"): put(name + again, dict(code=code))
put("critic", dict(scenes=[dict(scene=3, weak=True, note="The zoom cuts the words.", fix=dict(zoom=1, kind="end"))]))
run = subprocess.run([HERE.parent / "build/debug/Gibbon.app/Contents/MacOS/Gibbon", "--make", TAKE, "--type", "agentic", "--answers", folder, "--out", folder / "film.mp4"], capture_output=True, text=True)
fixed = json.loads((TAKE / "cut/film.json").read_text())["scenes"][3]
checks = {"nothing reached the network": not hits, "a film came out": (folder / "film.mp4").exists(), "a critic can change the zoom but not the kind": fixed["zoom"] == 1 and fixed["kind"] == "screen"}
for name, good in checks.items(): print("pass" if good else "FAIL", name)
if not all(checks.values()): print(hits, run.stdout[-1500:], run.stderr[-800:])
sys.exit(not all(checks.values()))
