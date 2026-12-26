# /// script
# dependencies = ["playwright", "imageio-ffmpeg", "pillow"]
# ///
"""Checks the film engine on the demo take, outside the app. Pictures land in test/work/sheet.jpg.

uv run test/film.py kinds LOOK [16:9|9:16|1:1]     every kind of scene in one look
uv run test/film.py looks [0,5,7]                  a few scenes in every look
uv run test/film.py says [9:16]                    every caption style, on a light and a dark look
uv run test/film.py overflow                       every look in every shape: no word may leave the frame
uv run test/film.py made LOOK SHAPE a.js b.js      drawn scenes from test/scenes
uv run test/film.py plan agentic                   a whole film from test/answers, three stills a scene
uv run test/film.py faults                         bad.js must be caught, the good ones must pass
"""
import asyncio, sys
from kit import WORK, ff, looks, studio, words

W = words()
def said(first, last): return [[first, last]]
SCENES = [
    dict(kind="words", text="You have forty tabs open.", say=said(*next((i, i + 4) for i, w in enumerate(W) if w["text"].lower().startswith("you") and W[i + 1]["text"] == "have"))),
    dict(kind="number", value="40", text="tabs open", hold=2.6),
    dict(kind="list", text="What is in there", items=["Launch notes", "The same lamp, twice", "An article you will never read", "Banana bread"], hold=3.4),
    dict(kind="pile", text="Too many tabs.", items=["Launch notes", "Same lamp, blue", "Longer article", "Bananas", "Taller trees"], hold=3),
    dict(kind="compare", left=dict(title="Before", items=["So many tabs", "One is singing", "No idea which"]), right=dict(title="After", items=["One place", "A home for each", "Quiet"]), hold=3.4),
    dict(kind="steps", text="Three steps", items=["Record", "Pick a look", "Take the film"], hold=3.4),
    dict(kind="screen", text="One button", source=10, zoom=1.6, focus=[.92, .16], hold=3),
    dict(kind="screen", source=20, face=True, hold=2.6),
    dict(kind="camera", text="I just cut it out.", hold=2.4),
    dict(kind="ui", screen="board", title="Tidy", text="Every tab gets a home", items=["Work", "Reading", "Shopping", "Music", "Travel", "Recipes"], hold=3.4),
    dict(kind="ui", screen="chat", title="Gibbon", items=["Where is the music coming from?", "The eleventh tab", "How did you know?", "I have good ears"], hold=3.2),
    dict(kind="ui", screen="dashboard", title="Tabs", text="One place to look", items=["Work: fourteen", "Reading: eleven", "Music: one"], hold=3),
    dict(kind="ui", screen="store", title="Shop", items=["Desk lamp", "The blue one"], action="Add to bag", hold=3),
    dict(kind="ui", screen="phone", title="Gibbon", text="It finds you when it is done", items=["Your film is ready", "Want it taller?", "Saved"], hold=3),
    dict(kind="quote", text="I just cut it out.", by="Gibbon", hold=2.6),
    dict(kind="end", text="One place.", line="That is the whole trick", hold=2)]


async def main(mode, *rest):
    shots = []; (WORK / "shots").mkdir(exist_ok=True); [f.unlink() for f in (WORK / "shots").glob("*.jpg")]
    async def snap(page, t):
        await page.evaluate("t => FILM.seek(t)", t); file = WORK / f"shots/{len(shots):03d}.jpg"; await page.screenshot(path=file, type="jpeg", quality=86); shots.append(file)
    async with studio() as film:
        if mode == "kinds":
            page, r = await film(dict(template=(*rest, "stage")[0], aspect=(*rest, "16:9")[1], scenes=SCENES), W); print(round(r["duration"], 1), "s", r["overflow"], r["problems"])
            for s in r["scenes"]: await snap(page, s["at"] + s["dur"] * .66)
            columns = 4
        elif mode == "looks":
            pick = [SCENES[int(i)] for i in (rest[0] if rest else "0,5,7").split(",")]
            for name in looks():
                page, r = await film(dict(template=name, scenes=pick), W)
                for s in r["scenes"]: await snap(page, s["at"] + s["dur"] * .7)
                await page.close()
            columns = 6
        elif mode == "says":
            page, _ = await film(dict(template="stage", scenes=SCENES[:1]), W); names = await page.evaluate("Object.keys(FILM.CAPTIONS)"); await page.close(); columns = 6
            for name in names:
                for look in ("midnight", "daylight"):
                    page, r = await film(dict(template=look, say=name, captions=True, aspect=(*rest, "16:9")[0], scenes=[dict(kind="screen", say=[[10, 20]], face=True), dict(kind="end", text="Done", hold=1)]), W)
                    await snap(page, r["scenes"][0]["at"] + 1.75); await page.close()
        elif mode == "overflow":
            bad = 0
            for name in looks():
                for shape in ("16:9", "9:16", "1:1"):
                    page, r = await film(dict(template=name, aspect=shape, scenes=SCENES), W); bad += len(r["overflow"]); await page.close()
                    if r["overflow"]: print("FAIL", name, shape, r["overflow"])
            print("pass every look fits every shape" if not bad else f"{bad} words out of frame"); return bad
        elif mode == "plan":
            import json; from kit import HERE, Server
            Server.scenes = HERE / "answers" / rest[0]; Server.media = Server.scenes; plan = json.loads((Server.scenes / "plan.json").read_text())
            for i, s in enumerate(plan["scenes"]):
                if (Server.scenes / f"scene-{i}.js").exists(): s["module"] = f"/scenes/scene-{i}.js"
            page, r = await film(plan, W); print(round(r["duration"], 1), "s", "\n".join(r["problems"]) or "no faults")
            for s in r["scenes"]:
                for part in (.2, .55, .9): await snap(page, s["at"] + s["dur"] * part)
            columns = 6
        elif mode in ("made", "faults"):
            if mode == "faults": rest = ("lab", "16:9", "colour.js", "depth.js", "device.js", "flat.js", "letters.js", "bad.js")
            page, r = await film(dict(template=(*rest, "stage")[0], aspect=rest[1], scenes=[dict(kind="made", module=f"/scenes/{n}", text=n, hold=3.2) for n in rest[2:]] + [dict(kind="end", text="Done", hold=1)]), W)
            if mode == "faults":
                last = len(rest) - 3; caught = [f for f in r["faults"] if f"Scene {last}" in f]; wrong = [f for f in r["faults"] if f not in caught]
                print("pass" if caught else "FAIL", "bad.js is caught:", len(caught), "faults"); print("FAIL" if wrong else "pass", "good scenes stay clean", wrong); return not caught or bool(wrong)
            print("\n".join(r["faults"]) or "no faults")
            for s in r["scenes"][:-1]:
                for part in (.12, .4, .85): await snap(page, s["at"] + s["dur"] * part)
            columns = 3
    (WORK / "list.txt").write_text("".join(f"file '{f}'\n" for f in shots)); rows = -(-len(shots) // columns)
    ff("-f", "concat", "-safe", 0, "-i", WORK / "list.txt", "-vf", f"scale={1980 // columns}:-2,tile={columns}x{rows}", "-frames:v", 1, "-q:v", 3, WORK / "sheet.jpg")

if len(sys.argv) < 2: sys.exit(__doc__)
sys.exit(1 if asyncio.run(main(*sys.argv[1:])) else 0)
