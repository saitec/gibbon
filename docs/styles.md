# Teach Gibbon a new trick

## The easy way

Drop a file on the **Skills** tab. Gibbon takes:

- a `SKILL.md`, or a zip with one inside. It keeps the parts about editing.
- any video. Gibbon counts its cuts, how long shots last and how bright it is, and copies the rhythm.

Skills stack. Pick two or three, a look and a channel, all at once.

## The proper way: add one to the repo

Make `Styles/stories/your-style.json`. There's also `films` for ads and launches, `talking` and `channels`:

| Field | What goes in it |
|---|---|
| `id`, `group`, `name` | The file's name, its folder, and what people see |
| `line` | A few words on what you get. "Speaker stands in the evidence" |
| `pace`, `shot` | `slow`, `medium` or `fast`, and seconds between cuts |
| `best` | When you'd pick it |
| `grammar` | Five or six rules an editor could follow |
| `stage` | Where the speaker, captions and graphics go, wide and tall |
| `references` | Links to films that do it well |

Write what you can **see**, with numbers. "Cut every 2 seconds, title fills a third of the frame" is useful. "Dynamic and engaging" is not.

Then give it a face. Draw its card in `tools/previews/cards/your-style.js`. The first line says which frame is the best one, because that's the still. Then:

```bash
uv run tools/previews.py stories your-style
uv run test/shelf.py stories
```

The second one lays the whole shelf out at real size. If yours looks like its neighbour, try again.

## A look, or a way to write captions

A look is a few lines in `Film/templates.js` and one in `App/Cut/Director.swift`. Captions live in `Film/captions.js` and `App/Cut/Shelves.swift`. `python3 test/sync.py` tells you if the two sides disagree.

Copy how something is cut. Don't copy a logo, a font, a soundtrack or a person.
