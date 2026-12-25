"""Plays the part of a chat: asks Gibbon for a film over MCP and answers its questions from test/answers.
Run: python3 test/mcp.py [agentic|immersive]   (after zsh build.sh debug)
It starts a separate copy, "ai.sloosh.gibbon.test", in the menu bar and closes only that one afterwards. A Gibbon you have open is left alone."""
import re, atexit, base64, json, shutil, subprocess, sys, time
from pathlib import Path

HERE = Path(__file__).resolve().parent; ROOT = HERE.parent
APP = HERE / "work/GibbonTest.app"; APP.parent.mkdir(exist_ok=True); shutil.rmtree(APP, ignore_errors=True)
subprocess.run(["cp", "-Rc", ROOT / "build/debug/Gibbon.app", APP], check=True)
subprocess.run(["/usr/libexec/PlistBuddy", "-c", "Set :CFBundleIdentifier ai.sloosh.gibbon.test", APP / "Contents/Info.plist"], check=True)
subprocess.run(["codesign", "--force", "--sign", "-", APP], check=True, capture_output=True)
GIBBON = APP / "Contents/MacOS/Gibbon"
kind = sys.argv[1] if len(sys.argv) > 1 else "agentic"; answers = HERE / "answers" / kind; work = HERE / "work/mcp"; work.mkdir(parents=True, exist_ok=True)
subprocess.run([sys.executable, HERE / "answers/pack.py"], check=True)
running = lambda: set(subprocess.run(["pgrep", "-f", f"^{GIBBON}"], capture_output=True, text=True).stdout.split()); before = running()
def tidy():
    for pid in running() - before: subprocess.run(["kill", pid])   # only the copy this test started
atexit.register(tidy)
chat = subprocess.Popen([GIBBON, "--mcp"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True); turn = 0


def send(method, params):
    global turn
    turn += 1; chat.stdin.write(json.dumps(dict(jsonrpc="2.0", id=turn, method=method, params=params)) + "\n"); chat.stdin.flush()
    while True:
        reply = json.loads(chat.stdout.readline())
        if reply.get("id") == turn: return reply


def tool(tool_name, /, **arguments):
    began = time.time(); result = send("tools/call", dict(name=tool_name, arguments=arguments))["result"]; size = len(json.dumps(result))
    assert size < 1_000_000, f"{tool_name} returned {size} bytes, which chats refuse"
    assert time.time() - began < 55, f"{tool_name} took too long for a chat"
    words = "\n".join(c["text"] for c in result["content"] if c["type"] == "text"); pictures = [c for c in result["content"] if c["type"] == "image"]
    for n, c in enumerate(pictures): (work / f"{turn}-{n}.jpg").write_bytes(base64.b64decode(c["data"]))
    print(f"{time.time() - began:5.1f} s  {tool_name:<14}{size // 1024:>4} KB, {len(pictures)} pictures  {words[:88]!r}")
    return result.get("isError", False), words


hello = send("initialize", dict(protocolVersion="2025-06-18", capabilities={}, clientInfo=dict(name="gibbon-test-claude", version="1")))
assert hello["result"]["serverInfo"]["name"] == "gibbon"
listed = [t["name"] for t in send("tools/list", {})["result"]["tools"]]; assert listed[:3] == ["make_film", "answer_film", "film_progress"], listed
failed, _ = tool("answer_film", name="plan", answer={}); assert failed, "an answer nobody asked for must be refused"
_, said = tool("make_film", recording=str(HERE / "fixture/Demo.gibbonrec"), type=kind, look=dict(agentic="pop", immersive="field")[kind], seconds=25)
asked = []
while "The film is done" not in said:
    if said.startswith("Gibbon asks"):
        name = said.split('"')[1]; asked.append(name)
        if name == "plan": failed, _ = tool("answer_film", name=name, answer={"title": "half an answer"}); assert failed, "half an answer must be refused"
        # macOS doesn't hear the same number of words on every Mac, and the plan was written for one of them. Only the end moves.
        short = re.fullmatch(r"- Scene \d+: words \d+ to (\d+) are not in the transcript \(0 to (\d+)\)\.", (re.findall(r"^- .*$", said.split("faults")[-1], re.M) or [""])[0]) if name == "plan-2" and len(re.findall(r"^- Scene", said.split("faults")[-1], re.M)) == 1 else None
        if short:
            old, last = map(int, short.groups()); plan = json.dumps(json.loads((answers / "plan.json").read_text())); assert old - last < 5, "that's more than a word or two"
            failed, said = tool("answer_film", name=name, answer=json.loads(re.sub(rf"\b{old}\]", f"{last}]", plan))); assert not failed, said; continue
        if not (answers / f"{name}.json").exists(): sys.exit(f"{name} was asked, so the answers before it had faults:\n" + said.split("faults")[-1][:900])
        failed, said = tool("answer_film", name=name, answer=json.loads((answers / f"{name}.json").read_text())); assert not failed, said
    else:
        failed, said = tool("film_progress"); assert not failed, said
print("asked:", ", ".join(asked)); film = Path(said.split("File: ")[1].split("\n")[0]); assert film.stat().st_size > 1_000_000
print("film:", film); chat.stdin.close(); chat.wait(5)
