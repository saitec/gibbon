# Notes for agents working on Gibbon

Gibbon is a tiny Mac app: one key records, then the take becomes a film. Three edits: Quick (on this Mac), Agentic (the person's own Claude or ChatGPT draws scenes), Immersive (plus media from Sloosh).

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

- Build with `zsh build.sh debug`. Command Line Tools only, no Xcode, no packages.
- Prove it with `zsh test/run.sh`. Then look at the film. Green tests don't mean it looks good.
- `python3 test/sync.py` keeps the lists that live in both Swift and JavaScript equal.

## Rules that aren't obvious from the code

- **The app never holds a token.** Thinking happens in the person's own agent, which signs in by itself. Don't add a login of ours.
- **Written scenes are untrusted.** They run in a sealed page with no internet. `test/seal.py` tries fifteen ways out. If you add a browser feature, add its escape to that test.
- **Never put a number or a quote on screen that the person didn't say.** `FILM.check` in `Film/film.js` enforces it.
- **No whooshes. No sound effect twice in one film.**
- **Every choice gets a moving thumbnail.** Add a look, a talking style or a channel, then run `uv run tools/previews.py`. The first frame is the still, so make it the best moment.
- **Don't call things "Yours".**
- **Design:** Sloosh. Yellow `#FECC15`, ink `#0A0A0A`, paper `#FAFAFA`, Outfit. Text on yellow is always ink. Buttons are an icon then a verb. The main action sits bottom right. One gibbon at a time, and he's calm.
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
| The manual agents get for drawing | `Film/kit.md` |
| The window | `App/Cut/TinyWindow.swift` |
