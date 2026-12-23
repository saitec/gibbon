# The branch Gibbon hangs from

The recorder, the hand editor and the settings started life as [Screendrop](https://github.com/fayazara/Screendrop) by Fayaz Ahmed, commit `904dff5`. Screendrop is CC0, so we may use it freely. We say thank you anyway.

| Folder | Whose |
|---|---|
| `App/Cut/` | Gibbon's own. The film maker, the agent desk, the window |
| `Film/`, `Styles/`, `Previews/`, `Mascot/`, `Sound/` | Gibbon's own |
| `App/` (everything else) | Screendrop, renamed, with small edits |

Our own window replaced Screendrop's library, so `CaptureLibraryView`, `CaptureLibraryInspector`, `CaptureLibraryCollection` and `CaptureLibrarySelectionFan` are gone. Leave them out next time too.

Files changed by hand outside `App/Cut/`: `GibbonApp.swift`, `MenuBarView.swift`, `CaptureLibraryActions.swift`, `LibraryFlowLayout.swift`, `AgentTools.swift`, `AgentServer.swift`, `SettingsMCPPane.swift`, and wherever a new recording is handed over.

## Pulling in a newer Screendrop

1. Copy its app folder next to this repo as `App/`, in an empty folder.
2. Run `python3 tools/from_screendrop.py` there. It renames things and swaps the parts that need Xcode.
3. Compare with ours and take what you like. Then run `zsh test/run.sh`.

Link sharing still sets up the original [screendrop-worker](https://github.com/fayazara/screendrop-worker), on the person's own Cloudflare account.
