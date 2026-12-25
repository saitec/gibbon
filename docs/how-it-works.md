# What happens when you press Make it

```text
 you talk            on your Mac                        your agent (Motion, Immersive)
 --------   ->   ------------------------   ->   ---------------------------------------
 screen          write down every word           pick a story from the words you said
 camera          find clicks and dead air        draw the scenes
 voice           make a sheet of stills          Immersive: make pictures and clips
                                                  look at the draft, fix the weak bits
                                 |                              |
                                 +-------------<----------------+
                                 v
                  draw every frame, mix voice, music and effects, save an MP4
```

In the code, and on the command line, Motion Video is still called `agentic`. Same thing.

## Quick Edit

Apple's own speech model writes down your words, on the Mac. Gibbon cuts gaps over half a second, ums and false starts. It leaves some room round each cut so you still sound like a person. It zooms where you clicked, adds captions, puts you in the corner, and dresses it in a look. Most films take a minute or so.

## Motion Video

1. **The plan.** Your agent gets the transcript, a sheet of stills and a brief. It picks what to keep and orders the scenes. Gibbon checks the plan: does every word fit, was every number really said, is anything repeated? If not, it goes back once with a list.
2. **The scenes.** Each new scene is a small piece of code, written against [a one-page kit](../Film/kit.md): layers with depth, 3D shapes, your screen, you cut out of your background, any word timed to when you said it. A scene that breaks goes back with the error.
3. **The critic.** Your agent looks at the whole draft, picks the weak scenes, and gets one go at each.
4. **The film.** Gibbon draws every frame. Quick Edits are drawn in Rust on the graphics chip ([`Draw`](../Draw)), everything else in the Mac's own web view ([`Film`](../Film)). If the chip can't take a film, the web view does it instead. Then it ducks the music under your voice, and lands at about -15 LUFS.

If a scene still won't work after that, Gibbon swaps in a ready-made one. You always get a film.

## Immersive Video

The same, plus one step: the agent uses Sloosh to make the pictures and clips the plan asks for. You pick who films it and the most it may spend. That limit is a promise the agent makes, so set a daily limit in Sloosh too. That one is enforced.

## Why the written scenes can't misbehave

Code from a model runs inside a page with no internet. Four locks: the page's own policy, WebKit's blocker, a navigation check, and browser-to-browser calls switched off. `test/seal.py` tries fifteen ways to get out, plus a scene that never ends. Nothing leaves, and a film still comes out.

## What leaves your Mac

| Edit | What goes out | To whom |
|---|---|---|
| Quick | Nothing | Nobody |
| Motion | Your words, one sheet of stills, small pictures of the draft, the style you picked | Your own Claude or ChatGPT |
| Immersive | All that, plus prompts for the pictures | And your own Sloosh |
| Copy link | The finished film | Your own Cloudflare storage |
