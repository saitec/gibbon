# Swing by and help

First time here, or been away? [Start here](docs/start-here.md) walks you through it.

1. `zsh build.sh debug` makes the app in about a minute.
2. `zsh test/checks.sh` runs 313 cases in a few minutes. Add a group, like `templates`, and it takes seconds. `zsh test/run.sh` runs every check. No account needed, about twenty minutes. It wants [uv](https://docs.astral.sh/uv/), Node and ffmpeg.
3. Change the thing. Run it again. Then **watch the film**, because a test can't tell you it's ugly.

## Easy first branches

- **Add a talking style or a channel.** One JSON file in `Styles/`, one thumbnail. [Here's how](docs/styles.md).
- **Add a look.** One entry in `Film/templates.js`, one line in `App/Cut/Director.swift`.
- **Fix a sentence.** If any words in the app sound like a robot wrote them, that's a bug.

## House rules

Format Swift with `swift format -i --configuration .swift-format App/Cut/*.swift`, and the four files in `Film/` with Prettier. Leave the rest of `App/` close to Screendrop so newer versions are easy to pull in. The story of that is in [UPSTREAM.md](UPSTREAM.md).

Write like you talk. No whooshes.

Gibbon is [MIT](LICENSE), so what you add is MIT too. Only bring sounds, pictures and code you're allowed to share, and add them to [NOTICE.md](NOTICE.md).
