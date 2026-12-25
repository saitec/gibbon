# Checking the monkey

```bash
zsh test/run.sh
```

Every check that needs no account, in about ten minutes. It needs uv, Node and ffmpeg (set `FFMPEG` if yours isn't on the path).

| File | What it proves |
|---|---|
| `checks.sh` | 163 cases in 40 seconds: a camera that misbehaves, pauses, quits, full folders, broken files. `zsh test/checks.sh 5 camera` runs one group five times |
| `sync.py` | Swift and JavaScript agree on looks and scenes, and every card has a moving thumbnail |
| `film.py overflow` | Every look, in every shape, keeps its words on screen |
| `film.py faults` | A bad scene is caught, a good one isn't blamed |
| `seal.py` | Fifteen ways to reach the internet, all shut. A scene that never ends still gives you a film |
| `mcp.py agentic`, `mcp.py immersive` | Plays the chat's part, from "make it" to a finished film. Immersive downloads four files from Sloosh |
| `ui.sh` | Photographs every state of the film card, light and dark |
| `Gibbon --cut-shots <film.mp4> <folder>` | Debug build only. Draws the cuts page in every state |
| `Gibbon --again <film.mp4> [--answers folder] [--deliver folder]` | Debug build only. Makes the changes waiting in the film's `review.json` |
| `Gibbon --wait-shots <folder>` | Debug build only. Draws the waiting scene, every step, night and day. `SIZE=780x600` for another window, `COLD=7` to time a Mac that has never seen it |
| `Gibbon --home-live <repo> <folder>` | Debug build only. Opens the real window with sample recordings, so you can see the glass. `echo "3-watch dark" > <folder>/go` moves it on |

`film.py kinds pop 9:16` draws one of everything into `test/work/sheet.jpg`. Look at it.

The demo take in `fixture/` is a clay gibbon with a made-up voice. `words.json` was corrected by hand so results don't change with the speech model. `answers/` holds the plans and scenes used for the films in the main README.
