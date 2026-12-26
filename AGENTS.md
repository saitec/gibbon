# Notes for agents working on Gibbon

Gibbon is a tiny Mac app: one key records, then the take becomes a film. Three edits: Quick Edit (on this Mac), Motion Video (the person's own Claude or ChatGPT draws scenes, `agentic` in the code), Immersive Video (plus media from Sloosh).

```text
                        =++++++++===
                     ***##****+**+++++=
                   *##+--::::=-::::::-++=
                  #*-::::::::....:::...:=+
              ##*#+:::+#%##*+=-=++**++:..=*+++
             #%@@#::-%%%*+*%%###%#++**#-.:*#%#*
             ##%@*::*%###*=+%#*##**++*#+..+###*
              ##@*::-@#=+*-=#+++++*-:+#:..+**
                 *-:::*##*###*+*++++*=:..:=
                  *:::.:#%##***+++**:..:.=
                   +=:::*@%%%######-:::-=
                 #%@@#+--+#%%%%%#+:.:=+#*+
               *#%%@@@@%#+=====-:-=+###+++++
              ###%%%%%%@@@@@%###%%%###*#**+++
```

## Before you change anything

- New here? [docs/start-here.md](docs/start-here.md) has the setup.
- Build with `zsh build.sh debug`. Command Line Tools only, no Xcode, no packages.
- Prove it with `zsh test/run.sh`. Then look at the film. Green tests don't mean it looks good.
- `zsh test/checks.sh 5` runs more than 300 cases five times over, with a camera that misbehaves on purpose. Somebody hit a bug? Add its case first, then fix it. A case that fails once in ten is a failing case.
- `zsh test/camera.sh 3 4` takes three real takes of four seconds with the real camera. It switches the camera on, so ask first. Made-up cameras never showed us the bugs a real one did.
- `zsh test/screen.sh` really records a screen, a window and an area, moving and still. No camera, no microphone. Gibbon needs its Screen Recording switch on.
- Try real recordings too, not just the demo: no talking, a headset, a tall picture, three minutes long. Work on a copy.
- `zsh test/draw.sh` checks the Rust in `Draw/`. No Rust on your Mac? Gibbon still builds, and the page draws every film.
- `python3 test/sync.py` keeps the lists that live in both Swift and JavaScript equal.

## Rules that aren't obvious from the code

- **The app never holds a token.** Thinking happens in the person's own agent, which signs in by itself. Don't add a login of ours.
- **Never use `AVCaptureVideoPreviewLayer` or `AVCaptureMovieFileOutput`.** The first turns some cameras tall. The second loses the first four seconds. Paint and write the frames yourself.
- **No `box-shadow` on anything that moves in a film.** WebKit blurs it again for every frame. Use `shade()` in `Film/film.js`.
- **Written scenes are untrusted.** They run in a sealed page with no internet. `test/seal.py` tries fifteen ways out. If you add a browser feature, add its escape to that test.
- **Never put a number or a quote on screen that the person didn't say.** `FILM.check` in `Film/film.js` enforces it.
- **macOS sends no picture when nothing changes.** A still window is one picture and then silence, so the writer holds the last one to the moment you stop. Never measure a recording by its last picture.
- **Never wait on the Mac's video decoder without a way out.** It has only a few, and when they run out it doesn't say no, it just never answers. Cancelling doesn't always wake it, so wait on a thread you can walk away from. See `waiting` in `App/Cut/FrameReader.swift` and `Waiter` in `Draw/footage.rs`.
- **Never ask macOS for its cameras in a plain Swift task.** Sometimes it never answers, and the task holds one of the few threads the whole app shares. `Plugged` in `App/Cut/RecorderCard.swift` asks once, on a thread of its own.
- **Change a look in `Film/` and change it in `Draw/look.metal` too.** `zsh test/checks.sh 1 chip` draws both and compares them. `drawn-1` to `drawn-4` do it for every look and every caption style.
- **Trust the chip on a tilted window, not the page.** WebKit's snapshots leave the perspective out, so the page's window comes out skewed. Clean and Keynote tilt.
- **No whooshes. No sound effect twice in one film.**
- **Every choice gets a moving thumbnail.** Add a look, a caption style or a way to tell it, draw its card in `tools/previews/cards/`, then run `uv run tools/previews.py <group> <id>`. `uv run test/shelf.py <group>` lays a whole shelf out, so you can see if two cards look alike. The first frame is the still, so make it the best moment.
- **Don't call things "Yours".**
- **Design, the window:** the Mac's own Liquid Glass. System font, system accent, see-through ground, one pane on the left, no yellow. Big and bold. No timeline anywhere in the window, ever (docs/cuts.md): a recording opens on watch and share.
- **The icon:** two eyes and one smile that swings up into his arm. White on coral. `uv run tools/icon.py` draws it.
- **Design, films:** Sloosh. Yellow `#FECC15`, ink `#0A0A0A`, paper `#FAFAFA`, Outfit. Text on yellow is always ink.
- **Everywhere:** Buttons are an icon then a verb. The main action sits bottom right. One gibbon at a time, and he's calm.
- **Writing:** fun, casual, easy. Short sentences. If you wouldn't say it to a friend, don't write it.
- **Don't add anyone's real recordings to this repo.** The demo take is a clay gibbon for a reason.

## Where to look

| Job | File |
|---|---|
| The whole pipeline, in order | `App/Cut/Compose.swift` |
| Asking an agent something | `App/Cut/Harness.swift`, then `Desk.swift` for chat apps |
| The three MCP tools | `App/Cut/FilmTools.swift` |
| What we ask, in words | `App/Cut/Director.swift`, `SceneBriefs.swift` |
| Drawing a film | `Film/film.js`, `Film/made.js` |
| Drawing a film on the graphics chip | `Draw/` in Rust, called from `App/Cut/Chip.swift`. `plan()` in `Film/film.js` decides which films it can take. Every Quick Edit card, in every shape, but Classic keynote and its mirror floor |
| The manual agents get for drawing | `Film/kit.md` |
| The window | `App/Cut/HomeWindow.swift`, then `WatchPage.swift` for one recording |
| Going through a film's cuts | `App/Cut/ReviewPage.swift` (the page), `Review.swift` (cuts, notes, versions), `Revise.swift` (the next version), `docs/cuts.md` (the spec) |
| What opens after a recording: three choices, templates, the wait | `App/Cut/MakePage.swift` |
| The shelves, the caption styles and the music, and the search | `App/Cut/Shelves.swift` |
| How captions are set | `Film/captions.js`, then `Draw/words.rs` on the chip |
| The templates | `App/Cut/Template.swift`, worlds drawn in `tools/previews/worlds` |
| The clay gibbon you wait with | `Film/wait.js` draws him, `App/Cut/WaitRoom.swift` puts him in the window. `App/Cut/GibbonWait.swift` covers until he's ready |
| The little reel for short waits | `tools/reel.py` |
| The card you record with, before and during | `App/Cut/RecorderCard.swift`, in the panel from `App/RecordingBarPresenter.swift` |
| Recording in the notch, the island, or a small one of our own | `App/Cut/Notch.swift`. macOS doesn't say which Macs have the island, so there's a list of names to add to |
| The gibbon's moves in the notch | `App/Cut/NotchGibbon.swift`, cut out of `Mascot/moves` by `tools/moves.py` |
| Who draws the film: logos, other agents, the MCP to copy | `App/Cut/Agents.swift` |
| May Gibbon see the screen: asking, noticing, coming back | `App/Cut/ScreenPass.swift` |
| Everything else macOS keeps away, and what to tell the person | `App/Cut/Passes.swift` (states and words), `PassPage.swift` (the setup page), `PassChecks.swift` |
| Pointing at a window, drawing an area | `App/RecordingSourceTargetPresenter.swift`, `App/RecordingAreaSelectionPresenter.swift` |
| A camera take, from key to file | `App/Cut/CameraTake.swift`, then `Lens.swift` for the real camera |
| Reading a recording's frames for a film | `App/Cut/FrameReader.swift` |
| The big test set | `App/Cut/Checks.swift` |
| Folders, and what's open | `App/Cut/Home.swift` |
| The icon | `tools/icon.swift`, `tools/icon.py` |
| The window you install from | `tools/installer.swift` draws it, `tools/dmg.swift` tells Finder, `package.sh` puts it together |
| The mock-ups in the guide | `tools/show` |
