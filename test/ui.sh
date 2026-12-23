#!/bin/zsh
# Photographs every state of the small window into test/work. Usage: test/ui.sh <recording.gibbonrec>
cd "$(dirname "$0")/.."; mkdir -p test/work/shots; rm -f test/work/shots/*; build/debug/Gibbon.app/Contents/MacOS/Gibbon --shots "$1" $PWD/test/work/shots 2>&1 | grep -v "^20" | tail -3
uv run --with pillow python3 - <<'P'
from PIL import Image;import glob
for n in('light','dark'):
    im=[Image.open(f).convert('RGB') for f in sorted(glob.glob(f'test/work/shots/{n}-*.png'))]
    W=max(i.width for i in im)+20; H=max(i.height for i in im)+20; s=Image.new('RGB',(W*4,H*2),(128,128,128))
    for k,i in enumerate(im): s.paste(i,(k%4*W+10,k//4*H+10))
    s.save(f'test/work/ui-{n}.png'); print(s.size)
P
