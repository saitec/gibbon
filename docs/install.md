# Put Gibbon on your Mac

Five small steps. Most of the time goes on the first one.

<img src="show/install.png" alt="Gibbon's install window: his arm swings out of the icon and points at the Applications folder">

You need a Mac with Apple silicon on macOS 26.4 or newer, and Apple's Command Line Tools. No Xcode.

## 1. Build the disk

There's no ready-made download yet, so your Mac builds him. From the Gibbon folder:

```bash
zsh package.sh
```

That makes `dist/Gibbon.dmg`. It takes a few minutes.

## 2. Swing him over

Open `dist/Gibbon.dmg`. Grab the icon, follow his arm, and let go on **Applications**. Got an older Gibbon? Quit it first, then press **Replace** when Finder asks. Your recordings live somewhere else, so they stay.

## 3. Open him

Find Gibbon in Applications and double-click.

**macOS says no?** That can happen with a copy that came from somebody else's Mac, because Gibbon isn't signed with a paid Apple ID yet. Close the message, open **System Settings**, then **Privacy & Security**, scroll down, and press **Open Anyway** next to Gibbon. You only do it once.

## 4. Let him in

Gibbon shows you what he needs, one row at a time:

- **Screen**, so he can record it
- **Camera**, so your face can be in the film
- **Microphone**, so he can cut the film from what you say
- **Keyboard**, so your key presses can show up in the film

Don't want your face in it? Skip the camera. Same for the keyboard. You can change your mind later in Settings.

## 5. Try it

Press **⌥2** in any app and start talking. Press **Stop** when you're done. [Here's what happens next](flow.md).

## Tidy up

Eject the Gibbon disk in Finder. You can bin the DMG too.

---

**Building him a lot?** macOS asks for the camera, microphone and screen again after every build, unless you sign with your own certificate. [Here's how](start-here.md#stop-macos-asking-for-permission-every-time).
