#!/bin/zsh
# Cuts the moving pictures the mock screens play out of what is already in this repo.
# Usage: zsh art.sh /path/to/gibbon      (needs ffmpeg and uv)
set -e
G=${1:?where is the gibbon repo}; A=${0:a:h}/art; mkdir -p $A
strip() { # name, file, start, frames, fps, width, columns, extra filter
  ffmpeg -v error -y -ss $3 -i $2 -vf "${8:-null},fps=$5,scale=$6:-2:flags=lanczos,tile=$7x$(( ($4 + $7 - 1) / $7 ))" -frames:v 1 -q:v 3 $A/$1.jpg
}
strip screen $G/test/fixture/Demo.gibbonrec/screen.mov 17.4 60 12 960 8 &
strip face   $G/test/fixture/face.mp4 0 96 10 640 10 &
strip square $G/test/fixture/face.mp4 0 96 10 420 10 "crop=600:600:360:60" &
strip quick  $G/docs/films/quick.mp4 13.6 60 12 960 8 &
strip motion $G/docs/films/agentic.mp4 3 72 12 960 9 &
strip world  $G/docs/films/immersive.mp4 0.2 60 12 960 8 &
wait
uv run -q --with pillow python - $G $A <<'P'
import sys, json, pathlib
from PIL import Image
repo, art = map(pathlib.Path, sys.argv[1:])
want = "looks/daylight looks/fireside looks/stage looks/pop looks/press looks/scrap talking/object-lab talking/giant-words talking/cutout-proof talking/torn-paper talking/growing-diagram talking/calm-chapters talking/demo-tour talking/grid-card talking/marked-page talking/step-cards worlds/place worlds/planet worlds/theatre worlds/night worlds/islands worlds/onward".split()
meta = {}
for w in want:
    i = Image.open(repo / "Previews" / (w + ".webp")); n = i.n_frames; ms = 0
    sheet = Image.new("RGB", (400 * 8, 225 * ((n + 7) // 8)))
    for k in range(n):
        i.seek(k); ms += i.info.get("duration", 80); sheet.paste(i.convert("RGB"), (k % 8 * 400, k // 8 * 225))
    name = w.split("/")[1]; sheet.save(art / f"t-{name}.jpg", quality=86); meta[name] = [n, round(1000 * n / ms, 2)]
json.dump(meta, open(art / "thumbs.json", "w"))
# Names and captions come from the app, so the mock never says something it doesn't.
names = {f.stem: [j["name"], j["line"]] for f in (repo / "Styles/talking").glob("*.json") for j in [json.loads(f.read_text())]}
swift = (repo / "App/Cut/Template.swift").read_text()
import re
for id, name, line in re.findall(r'quick\("([\w-]+)", "([^"]+)", "([^"]+)"\)', swift) + re.findall(r'world\(\s*"([\w-]+)", "([^"]+)", "([^"]+)"', swift): names[id] = [name, line]
json.dump(names, open(art / "names.json", "w"), indent=1); print(names)
for name, size in (("hang", 900), ("sit", 900)):
    i = Image.open(repo / "Mascot" / f"{name}.png").convert("RGBA"); i = i.crop(i.getbbox()); i.thumbnail((size, size), Image.LANCZOS); i.save(art / f"{name}.webp", quality=92); print(name, i.size)
P
ffmpeg -v error -y -i $G/test/fixture/voice.m4a -ac 1 -ar 8000 -f s16le - | uv run -q --with numpy python -c "
import sys,json,numpy as n
a=n.abs(n.frombuffer(sys.stdin.buffer.read(),n.int16).astype(float)); k=8000//4
b=[float(a[i:i+k].mean()) for i in range(0,len(a),k)]; m=n.percentile(b,96)
json.dump([round(min(1,x/m),2) for x in b],open('$A/voice.json','w')); print(len(b))"
cp $G/Fonts/Outfit.ttf $A/
# The gibbon's own films from the notch, just as the app has them.
for m in climb-71 play-112 cheer-82; do uv run -q --with pillow python -c "
import sys;from PIL import Image
i=Image.open(sys.argv[1]).convert('RGBA');i.resize((i.width*2//3,i.height*2//3),Image.LANCZOS).save(sys.argv[2],quality=88)" $G/Mascot/app/move-$m.webp $A/move-${m%-*}.webp; done
