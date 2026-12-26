"""Some lists live in Swift and in JavaScript, because the app plans in one and draws in the other. This keeps them equal.
Run: python3 test/sync.py"""
import json, re, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent; read = lambda p: (ROOT / p).read_text(); bad = 0


def same(name, a, b):
    global bad
    a, b = set(a), set(b); good = a == b; bad += not good; print("pass" if good else "FAIL", name, "" if good else f"only in the first: {sorted(a - b)}, only in the second: {sorted(b - a)}")


looks = re.findall(r'\.init\(id: "([a-z]+)", name:', read("App/Cut/Director.swift"))
same("looks: Director.swift and templates.js", looks, re.findall(r"^  ([a-z]+): \{$", read("Film/templates.js"), re.M))
said = re.findall(r'\.init\(id: "([a-z]+)", name:', read("App/Cut/Shelves.swift"))
same("captions: Shelves.swift and captions.js", said, re.findall(r"^  ([a-z]+): \{ name:", read("Film/captions.js"), re.M))
same("captions: every one has a moving card", said + ["pick"], [f.stem for f in (ROOT / "Previews/captions").glob("*.webp")])
same("captions: every look names a real one", re.findall(r"^    say: '(\w+)'", read("Film/templates.js"), re.M) + said, said)
same("music: every look names a real bed", [b for b in re.findall(r"^    bed: '(\w+)'", read("Film/templates.js"), re.M) if not (ROOT / f"Sound/bed-{b}.m4a").exists()], [])
kinds = re.search(r"case (words[^\n]+)", read("App/Cut/Schema.swift")).group(1).split(", ")
drawn = re.findall(r"^\s*([a-z]+)\s*\((?:s|own),\s*T", read("Film/film.js"), re.M)
same("scene kinds: Schema.swift and film.js", kinds, drawn)
sounds = {f.stem for f in (ROOT / "Sound").glob("*.m4a")}
for group in ("stories", "films", "talking", "channels"):
    styles = {f.stem: json.loads(f.read_text()) for f in (ROOT / "Styles" / group).glob("*.json")}
    same(f"{group}: every style has a moving card", styles, [f.stem for f in (ROOT / "Previews" / group).glob("*.webp")])
same("looks: every look has a moving card", looks + ["pick"], [f.stem for f in (ROOT / "Previews/looks").glob("*.webp")])
same("edits: every edit has a moving card", ["quick", "agentic", "immersive"], [f.stem for f in (ROOT / "Previews/edits").glob("*.webp")])
templates = re.findall(r'card: \("([a-z]+)", "([a-z-]+)"\)', read("App/Cut/Template.swift"))
same("templates: every one has a moving card", [f"{g}/{n}" for g, n in templates if not (ROOT / f"Previews/{g}/{n}.webp").exists()], [])
private = [f"{p.relative_to(ROOT)}" for d in ("App/Cut", "Film", "test", "tools", "docs", "Styles") for p in (ROOT / d).rglob("*") if p.suffix in {".swift", ".js", ".py", ".md", ".json", ".html", ".sh"} and "work" not in p.parts and "cut" not in p.parts and "/Users/" + "saitec" in p.read_text(errors="ignore")]
same("no paths from anyone's own Mac", private, [])
sys.exit(bad)
