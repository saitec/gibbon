# The drawings of the app

The moving pictures in [the guide](../../docs/guide.md) aren't screen recordings. They're little scenes, built in React with [Stageshow](https://github.com/benjitaylor/skills) by Benji Taylor. When a button in the app changes, change it here and record again.

| Scene | What happens in it |
|---|---|
| `gibbon-flow` | The whole trip: ⌥2, the notch, Quick Edit, a look, the film. [The flow page](../../docs/flow.md) is cut from it |
| `gibbon-make` | A take gets a style, the gibbon hangs about, the film plays |
| `gibbon-quick` | Ums and silences go, 0:34 becomes 0:27 |
| `gibbon-chat` | Claude is asked for a film and makes one |
| `gibbon-share` | Into a folder, then into a team chat |
| `gibbon-styles` | The wall of styles |
| `gibbon-card` | The social card, 1280 × 640 |
| `gibbon-parts` | The bits they share, and `art.sh`, which cuts the clips |

## Run them

You need Node, ffmpeg and [uv](https://docs.astral.sh/uv/). Put the kit next to this repo:

```bash
git clone --depth 1 https://github.com/benjitaylor/skills.git ../skills && cd ../skills/stageshow && npm install
```

Bring the scenes in, and cut the clips they play. The clips come out of this repo, so they aren't saved twice:

```bash
cp -R ../../gibbon/tools/show/scenes/* examples/ && zsh examples/gibbon-parts/art.sh ../../gibbon
```

Then look at one:

```bash
npx vite playground --config playground/vite.config.ts --port 5391 --strictPort
```

Open `http://localhost:5391/?capture=gibbon-make`. When you're happy, [`export.sh`](export.sh) records all six, cuts `record` and the eight steps out of the flow, and writes the PNG, GIF and MP4 files into `docs/show`. Changed just one? Put its name at the end, like `flow`. The card is a still, so take that one with the kit's `scripts/film.mjs --still`.

## House rules

- Words in the drawings come from the app. If it isn't in the app, don't draw it.
- Styles and captions are read out of the app by `art.sh`. Don't type them in.
- Maya and Theo in the team chat are made up. Keep it that way.
- No yellow inside the window. The yellow is the wall behind it.

What was checked, and what wasn't, is in [REHEARSAL.md](REHEARSAL.md).
