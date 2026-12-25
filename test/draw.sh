#!/bin/zsh
# Checks the Rust that draws films on the graphics chip. With a kept plan it also draws that film and says where the time went.
#   zsh test/draw.sh                     its own checks
#   zsh test/draw.sh plan.txt out.mp4    draw it again. Add 2 for 4K
# To keep a plan: GIBBON_PLAN=plan.txt build/debug/Gibbon.app/Contents/MacOS/Gibbon --make a.gibbonrec --type quick
set -e; cd "$(dirname "$0")/.."; mkdir -p build/draw
RUSTC=${RUSTC:-$(command -v rustc || ls -d ~/.cargo/bin/rustc(N) ~/Claude/rust-*/bin/rustc(N) 2>/dev/null | tail -1)}
[[ -n $RUSTC ]] || { echo "This needs Rust. Set RUSTC to it, or get it from rust-lang.org."; exit 1 }
if [[ -z $1 ]]; then $RUSTC --edition 2021 --test -O -o build/draw/checks Draw/draw.rs; exec build/draw/checks; fi
$RUSTC --edition 2021 -O -o build/draw/again Draw/draw.rs; build/draw/again "$@"
