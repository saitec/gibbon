#!/bin/zsh
# Every check that needs no account. About ten minutes. Needs uv. The first run also fetches a test browser.
set -e; cd "$(dirname "$0")/.."
zsh build.sh debug
G=build/debug/Gibbon.app/Contents/MacOS/Gibbon
python3 test/sync.py
$G --shell-check
zsh test/checks.sh 3
[[ -n $(ls ~/Library/Caches/ms-playwright 2>/dev/null) ]] || uv run --with playwright playwright install chromium-headless-shell
uv run test/film.py overflow
uv run test/film.py faults
python3 test/seal.py
python3 test/mcp.py agentic
$G --make "$PWD/test/fixture/Demo.gibbonrec" --type quick --look daylight | tail -2
echo "All good. No bananas were harmed."
