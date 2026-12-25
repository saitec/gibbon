# Gibbon as an MCP

You record with Gibbon. The chat you already use does the editing. That's the whole idea.

## Add it

**Claude app.** In Gibbon, open Settings, then the MCP page, and press **Add Gibbon** next to Claude. Claude shows its own Install sheet. Press Install.

**ChatGPT app for Mac.** Same page, **Add Gibbon** next to ChatGPT. It adds a few lines to `~/.codex/config.toml`, which the ChatGPT app reads. Quit ChatGPT and open it again.

**Claude Code:**

```bash
claude mcp add gibbon -- /Applications/Gibbon.app/Contents/MacOS/Gibbon --mcp
```

**Muse Code, Cursor, VS Code, Codex:** press **Add another agent** where you pick who draws the film, or open Settings, then MCP. Cursor and VS Code open their own "add this?" page. For Muse Code, copy the message and paste it in. It sets itself up.

Gibbon notices when your agent says hello, and calls it by its name.

**The Muse assistant on the web can't join yet.** It lives in Meta's cloud, and Gibbon lives on your Mac. That needs the hosted Gibbon below.

**Anything else that speaks MCP:** run `/Applications/Gibbon.app/Contents/MacOS/Gibbon --mcp` over stdio.

## Then just ask

- "Use Gibbon to edit my last recording."
- "Make it a 20 second Reel, halftone look, cut it like Fireship."
- "Do the immersive one, but keep it under 30 Sloosh credits."

## What the agent sees

| Tool | What it does |
|---|---|
| `make_film` | Starts an edit on a recording. Comes back with the first question, or with progress for a Quick edit |
| `answer_film` | Hands in an answer: a plan, a scene, a list of clips, a critique. Comes back with the next question |
| `film_progress` | How it's going, or the question that's waiting |

There are more for reading, trimming and exporting by hand. The agent finds those itself.

A film is a short back and forth, usually 5 to 12 questions. Every call returns within 40 seconds, even if it's only to say "still drawing", because chats give up on tools that go quiet.

```text
 agent                          Gibbon
   |  make_film  ------------->  |  listens to the take
   |  <-- "plan?" + stills ----  |
   |  answer_film: the plan -->  |  checks it, puts a draft in the window
   |  <-- "scene 1?" + frame --  |
   |  answer_film: code  ----->  |  tries it in the sealed page
   |            ...              |
   |  <-- "done" + the file ---  |  plays it for you
```

## With Sloosh

Add Sloosh to the same chat. When a plan wants a picture or a clip, the agent makes it there, on your Sloosh account, and hands Gibbon the link. Gibbon downloads it and cuts it in.

## What we haven't done yet

A hosted Gibbon you sign in to with Sloosh, so it works from the web and your phone. It needs a little server on Sloosh's side. It's on [the roadmap](roadmap.md).
