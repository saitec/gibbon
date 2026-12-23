# What was checked

**Started from:** Stageshow's `hero-demo`, `overlap`, `finder` and `many-of-one` examples. Changed to Gibbon's window, words, colours and clips.

**Looked at by eye:** every scene as a sheet of frames, the finished videos one frame a second, and all the stills.

**The kit's strict check** (`film.mjs --gate`):

| Scene | Result | What's left |
|---|---|---|
| `gibbon-make` | Passed | |
| `gibbon-quick` | Passed | Struck words are cut by an edge for a moment as they close up. On purpose |
| `gibbon-styles` | Passed | The lifted card sits very close to its neighbours |
| `gibbon-record` | Failed on 1 line | Uneven space in the title bar. That's how the kit centres a short title |
| `gibbon-chat` | Failed on 4 lines | It wants each window centred alone. These two are balanced as a pair. The small grey line under the film's name also swaps quickly |
| `gibbon-share` | Failed on 5 lines | The team chat sits closer to the edge than the main window. The dragged row swaps for its copy in one frame, in the same spot |
| `gibbon-card` | Still only | It wants equal space above and beside the window. The name goes there instead |

**Not checked:** phone widths, reduced motion, and a second person's eyes.

**Sped up:** a real Motion Video takes minutes, not seconds.
