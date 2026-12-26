# Start here

Been away for a while? This page gets you from zero to a running Gibbon in about five minutes.

## 1. Get the code

```bash
git clone https://github.com/saitec/gibbon.git
```

You need a Mac with Apple silicon, macOS 26.4 or newer, and Apple's Command Line Tools for Xcode 26. The tests also want [uv](https://docs.astral.sh/uv/), Node and ffmpeg. [Rust](https://rustup.rs) is optional: with it, Quick Edits are drawn on the graphics chip and finish about twice as fast. Without it, Gibbon builds fine and does them the slow way.

## 2. Build it and open it

```bash
zsh build.sh debug
```

```bash
open build/debug/Gibbon.app
```

Press **⌥2**, talk for ten seconds, press **⌥2** again. macOS asks for the camera and microphone the first time.

## 3. Change something

| I want to change | Open |
|---|---|
| What you see after a recording | [`App/Cut/MakePage.swift`](../App/Cut/MakePage.swift) |
| The templates | [`App/Cut/Template.swift`](../App/Cut/Template.swift) |
| The page where you go through a film's cuts | [`App/Cut/ReviewPage.swift`](../App/Cut/ReviewPage.swift) |
| The page where you watch and share a recording | [`App/Cut/WatchPage.swift`](../App/Cut/WatchPage.swift) |
| The folders on the left | [`App/Cut/HomeWindow.swift`](../App/Cut/HomeWindow.swift) |
| The clay gibbon you wait with | [`Film/wait.js`](../Film/wait.js), shown by [`App/Cut/WaitRoom.swift`](../App/Cut/WaitRoom.swift) |
| How a take is recorded | [`App/Cut/CameraTake.swift`](../App/Cut/CameraTake.swift) |
| How a film is put together | [`App/Cut/Compose.swift`](../App/Cut/Compose.swift) |
| How a film looks | [`Film/film.js`](../Film/film.js) |

Working with an agent? Open the folder in Claude Code or Codex. It reads [AGENTS.md](../AGENTS.md) by itself, so just say what you want.

## 4. Prove it still works

| Run this | What it does | Takes |
|---|---|---|
| `zsh test/checks.sh` | 313 cases, with a camera that misbehaves on purpose | A few minutes |
| `zsh test/checks.sh 5` | The same, five times over. A case that fails once in ten is a failing case | 3 minutes |
| `zsh test/run.sh` | Everything, including whole films | 10 minutes |

The cases run in a copy of the app with an empty home, so your own recordings are safe.

## 5. Put it on your Mac

```bash
zsh package.sh
```

That makes `dist/Gibbon.dmg`. Open it and swing him over to Applications. [The install guide](install.md) has the rest.

### Stop macOS asking for permission every time

Without a certificate, every build looks like a brand new app, so macOS forgets the camera, microphone and screen.

1. Open **Keychain Access**, then **Certificate Assistant**, then **Create a Certificate**.
2. Give it a name, pick **Self-Signed Root**, and pick **Code Signing** as the type.
3. Build with that name:

```bash
GIBBON_SIGN="Your Certificate Name" zsh package.sh
```

This only helps on your own Mac. Other people still see a warning until there's a paid Apple Developer ID.

## Where things stand

The list of what works, what nobody has tried for real, and what's next lives in [the roadmap](roadmap.md).
