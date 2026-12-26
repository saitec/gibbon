<div align="center">

<img src="Mascot/swing.webp" width="260" alt="A clay gibbon swinging from one arm">

# Gibbon

**Gibbon is a monkey that is your video editor,<br>so that you never make a boring recording ever again.**

![macOS](https://img.shields.io/badge/macOS-26.4%2B-FECC15?labelColor=0A0A0A) ![Apple silicon](https://img.shields.io/badge/Apple-silicon-FECC15?labelColor=0A0A0A) ![DMG](https://img.shields.io/badge/DMG-23%20MB-FECC15?labelColor=0A0A0A) ![Works with](https://img.shields.io/badge/works%20with-Claude%20%26%20ChatGPT-FECC15?labelColor=0A0A0A) ![Licence](https://img.shields.io/badge/licence-MIT-FECC15?labelColor=0A0A0A) ![Bananas](https://img.shields.io/badge/bananas-required-FECC15?labelColor=0A0A0A)

[Watch the films](#three-ways-to-swing) · [Read the guide](docs/guide.md) · [Install](#get-it-on-your-mac) · [Start coding](docs/start-here.md) · [Add it to Claude or ChatGPT](#hand-it-to-your-favourite-agent) · [How it works](docs/how-it-works.md) · [What's next](docs/roadmap.md)

</div>

Pick up the camera. Talk. Ramble a bit, it's fine. Press the key again and Gibbon takes the recording, throws out the ums, and hands you back a film.

You don't touch a timeline. You barely touch the mouse.

<a href="docs/show/flow.mp4"><img src="docs/show/flow.gif" alt="A key opens the notch, a gibbon counts you in, the take becomes a Quick Edit, and the film is copied"></a>

<sub>A drawing of the app, sped up. [See it one step at a time](docs/flow.md), or read [the guide](docs/guide.md).</sub>

## Three ways to swing

Same 34-second ramble, three different edits. Click a picture for the full film, with sound.

<table>
<tr>
<td width="33%" valign="top"><a href="docs/films/quick.mp4"><img src="docs/images/quick.webp" alt="Quick edit"></a><br><b>Quick Edit</b><br>Ums out, zooms in, captions on. It all happens on your Mac. No account, no internet, no cost.</td>
<td width="33%" valign="top"><a href="docs/films/agentic.mp4"><img src="docs/images/agentic.webp" alt="Agentic edit"></a><br><b>Motion Video</b><br>Claude or ChatGPT takes the scissors and draws brand new motion scenes, in 2D, 2.5D and proper 3D.</td>
<td width="33%" valign="top"><a href="docs/films/immersive.mp4"><img src="docs/images/immersive.webp" alt="Immersive edit"></a><br><b>Immersive Video</b><br>All of that, plus new pictures and clips from models like Seedance and Muse Video, made through Sloosh.</td>
</tr>
</table>

**Wide like a Loom, tall like a Reel, or square.** The [tall one](docs/films/quick-tall.mp4) is 15 seconds, cut from the same take.

<img src="docs/images/quick-tall.webp" width="200" alt="The same recording as a tall Reel">

<sub>The host is a clay gibbon because he works for bananas. His voice, the jungle and the cabinet were made on Sloosh. The scenes in the Motion and Immersive films were written by Claude, working through Gibbon's own questions, in a test that plays the chat's part.</sub>

## How to use it

1. Press **⌥1** to record your screen, or **⌥2** for just your face. Press it again to stop.
2. It opens right away, with three choices: **Quick Edit**, **Motion Video** or **Immersive Video**. Or keep it as it is.
3. Pick a template. Hover on any card and it plays. Got a video you love? Drop it on the plus and Gibbon copies the style.
4. Press **Make it**. Go get a banana. The gibbon keeps you company.

<img src="docs/images/choose.png" alt="Right after a recording: the take, and three cards that show what it could become">

Your film opens on its cuts, one at a time. Cut one out, hold it longer, bring back something Gibbon dropped, or circle a thing and say what's wrong. Gibbon makes the next version and shows you what changed. Happy? Approve it, and you get 4K, a light copy, captions and three pictures. [How the cuts work](docs/cuts.md). Drag recordings into folders on the left to keep things tidy.

**New to it? [The guide](docs/guide.md) walks through everything**, with a moving picture for each step.

<img src="docs/images/window.png" alt="Gibbon's window: folders on the left, everything you recorded, and one recording open to watch and share">

## Get it on your Mac

<a href="docs/install.md"><img src="docs/show/install.png" alt="Gibbon's install window: his arm swings out of the icon and points at the Applications folder"></a>

You need a Mac with Apple silicon on macOS 26.4 or newer. Build the DMG with Apple's Command Line Tools. No Xcode.

```bash
zsh package.sh
```

Open `dist/Gibbon.dmg` and swing him over to Applications. If macOS won't open him the first time, [the install guide](docs/install.md) shows you what to press.

## Hand it to your favourite agent

Gibbon is also an MCP server that lives on your Mac. So the assistant you already pay for does the thinking, on your plan, in your own chat. Gibbon never sees a password or a token.

1. In Gibbon, pick **Motion Video** and press **Use Claude** or **Use ChatGPT**. That adds Gibbon to it, once.
2. Record something.
3. Say this in your chat:

> Use Gibbon to edit my last recording.

<a href="docs/show/chat.mp4"><img src="docs/show/chat.gif" alt="Somebody asks Claude to use Gibbon on their last recording. Claude ticks off its steps and the film appears in Gibbon"></a>

Your agent gets your words, a sheet of stills and a manual on how to draw. It answers one question at a time, and rough drafts land in Gibbon's window as it goes. The video itself never leaves your Mac.

Got the Sloosh connector in the same chat? Then it can make the pictures and clips for an Immersive edit too. [All the details are here](docs/mcp.md), including how to add Claude Code, Codex or anything else that speaks MCP.

## 168 styles to pick from

Every one has a moving card, so you see it before you pick it. They sit on shelves, with a search over the top. Type "map" or "money" and see what turns up. Or don't pick anything, and Gibbon goes with what fits.

| Shelf | How many | What it changes |
|---|---|---|
| [Looks](#46-looks) | 46 | Colour, type, background, music and sounds |
| [Stories](#48-ways-to-tell-it) | 48 | How the idea is told, shot by shot |
| [Ads and launches](#28-ads-and-launches) | 28 | The same, for something you're selling or shipping |
| [You talking](#ten-ways-to-be-a-talking-head) | 10 | Where you sit and how the words behave |
| [Channels](#or-cut-it-like-a-channel-you-love) | 8 | Pace borrowed from people who are good at this |
| [Captions](#22-ways-to-write-what-you-said) | 22 | How your words show up |
| Worlds | 6 | The 3D places in an Immersive Video |

There's a music picker too, with twelve tracks. Looks and captions work in every edit. The rest are for Motion Video and Immersive Video, because somebody has to draw them.

## 46 looks

<table>
<tr>
<td width="25%" valign="top"><img src="Previews/looks/gold.webp" alt="Gold launch"><br><b>Gold launch</b><br><sub>How a launch went, with the proof on screen.</sub></td>
<td width="25%" valign="top"><img src="Previews/looks/noir.webp" alt="Crimson noir"><br><b>Crimson noir</b><br><sub>A serious point, said to a dark room.</sub></td>
<td width="25%" valign="top"><img src="Previews/looks/comic.webp" alt="Romance comic"><br><b>Romance comic</b><br><sub>A silly story, told with a very straight face.</sub></td>
<td width="25%" valign="top"><img src="Previews/looks/dusk.webp" alt="Teal dusk"><br><b>Teal dusk</b><br><sub>Trust, growth, small businesses. Warm and clear.</sub></td>
</tr>
<tr>
<td width="25%" valign="top"><img src="Previews/looks/marble.webp" alt="Marble grid"><br><b>Marble grid</b><br><sub>Dry humour. Old wisdom about modern chores.</sub></td>
<td width="25%" valign="top"><img src="Previews/looks/chalk.webp" alt="Chalkboard"><br><b>Chalkboard</b><br><sub>Teaching a thing properly, from the start.</sub></td>
<td width="25%" valign="top"><img src="Previews/looks/atlas.webp" alt="Atlas"><br><b>Atlas</b><br><sub>Places, routes and how things spread.</sub></td>
<td width="25%" valign="top"><img src="Previews/looks/voxel.webp" alt="Block world"><br><b>Block world</b><br><sub>Counting, building, seeing how big a thing is.</sub></td>
</tr>
<tr>
<td width="25%" valign="top"><img src="Previews/looks/cobalt.webp" alt="Cobalt paper"><br><b>Cobalt paper</b><br><sub>Clear offers, services, clean explainers.</sub></td>
<td width="25%" valign="top"><img src="Previews/looks/redline.webp" alt="Red pen"><br><b>Red pen</b><br><sub>Reading a document together and marking what matters.</sub></td>
<td width="25%" valign="top"><img src="Previews/looks/clay.webp" alt="Soft clay"><br><b>Soft clay</b><br><sub>Kind little stories with round corners.</sub></td>
<td width="25%" valign="top"><img src="Previews/looks/kiln.webp" alt="Kiln"><br><b>Kiln</b><br><sub>Big energy, one colour, sun on the wall.</sub></td>
</tr>
<tr>
<td width="25%" valign="top"><img src="Previews/looks/cosmos.webp" alt="Deep space"><br><b>Deep space</b><br><sub>Very big ideas and very big numbers.</sub></td>
<td width="25%" valign="top"><img src="Previews/looks/notebook.webp" alt="Ruled notebook"><br><b>Ruled notebook</b><br><sub>Working something out, one line at a time.</sub></td>
<td width="25%" valign="top"><img src="Previews/looks/signal.webp" alt="Live signal"><br><b>Live signal</b><br><sub>News about a product, live or cancelled.</sub></td>
<td width="25%" valign="top"><img src="Previews/looks/ink.webp" alt="Dark fable"><br><b>Dark fable</b><br><sub>Myths, warnings and other bedtime stories.</sub></td>
</tr>
</table>

<details>
<summary>And some more of them</summary>

<table>
<tr>
<td width="25%" valign="top"><img src="Previews/looks/stage.webp" alt="Black stage"><br><b>Black stage</b><br><sub>One big claim, a product people have not seen.</sub></td>
<td width="25%" valign="top"><img src="Previews/looks/daylight.webp" alt="Daylight"><br><b>Daylight</b><br><sub>Everyday software, a friendly walkthrough.</sub></td>
<td width="25%" valign="top"><img src="Previews/looks/lab.webp" alt="Quiet lab"><br><b>Quiet lab</b><br><sub>AI features and research.</sub></td>
<td width="25%" valign="top"><img src="Previews/looks/field.webp" alt="Field notes"><br><b>Field notes</b><br><sub>Ideas, essays, a founder explaining why.</sub></td>
</tr>
<tr>
<td width="25%" valign="top"><img src="Previews/looks/grid.webp" alt="Hard grid"><br><b>Hard grid</b><br><sub>Developer tools and speed.</sub></td>
<td width="25%" valign="top"><img src="Previews/looks/midnight.webp" alt="Midnight tool"><br><b>Midnight tool</b><br><sub>Detailed product work.</sub></td>
<td width="25%" valign="top"><img src="Previews/looks/blocks.webp" alt="Config day"><br><b>Config day</b><br><sub>Design news, many small features.</sub></td>
<td width="25%" valign="top"><img src="Previews/looks/sessions.webp" alt="Sessions"><br><b>Sessions</b><br><sub>Business results and money.</sub></td>
</tr>
<tr>
<td width="25%" valign="top"><img src="Previews/looks/arena.webp" alt="Arena"><br><b>Arena</b><br><sub>Scale, benchmarks, a crowd.</sub></td>
<td width="25%" valign="top"><img src="Previews/looks/classic.webp" alt="Classic keynote"><br><b>Classic keynote</b><br><sub>Three things, one device, a wink.</sub></td>
<td width="25%" valign="top"><img src="Previews/looks/press.webp" alt="Front page"><br><b>Front page</b><br><sub>Announcements with facts.</sub></td>
<td width="25%" valign="top"><img src="Previews/looks/blueprint.webp" alt="Blueprint"><br><b>Blueprint</b><br><sub>How something works, step by step.</sub></td>
</tr>
<tr>
<td width="25%" valign="top"><img src="Previews/looks/terminal.webp" alt="Terminal"><br><b>Terminal</b><br><sub>Code, agents, anything typed.</sub></td>
<td width="25%" valign="top"><img src="Previews/looks/pop.webp" alt="Halftone pop"><br><b>Halftone pop</b><br><sub>Social posts, consumer launches, jokes.</sub></td>
<td width="25%" valign="top"><img src="Previews/looks/scrap.webp" alt="Scrapbook"><br><b>Scrapbook</b><br><sub>Personal stories and thank-yous.</sub></td>
<td width="25%" valign="top"><img src="Previews/looks/fireside.webp" alt="Fireside"><br><b>Fireside</b><br><sub>You talking, with the screen as proof.</sub></td>
</tr>
</table>

</details>

## 48 ways to tell it

<table>
<tr>
<td width="25%" valign="top"><img src="Previews/stories/weak-link.webp" alt="The Weak Link"><br><b>The Weak Link</b><br><sub>One part goes, the rest follow</sub></td>
<td width="25%" valign="top"><img src="Previews/stories/one-long-zoom.webp" alt="One Long Zoom"><br><b>One Long Zoom</b><br><sub>Far away, down to the spot</sub></td>
<td width="25%" valign="top"><img src="Previews/stories/one-big-place.webp" alt="One Big Place"><br><b>One Big Place</b><br><sub>Tour one drawn place</sub></td>
<td width="25%" valign="top"><img src="Previews/stories/this-or-that.webp" alt="This Or That"><br><b>This Or That</b><br><sub>Two choices, one moving needle</sub></td>
</tr>
<tr>
<td width="25%" valign="top"><img src="Previews/stories/storybook-stage.webp" alt="Storybook stage"><br><b>Storybook stage</b><br><sub>Paper people on an open book</sub></td>
<td width="25%" valign="top"><img src="Previews/stories/countdown-map.webp" alt="Countdown map"><br><b>Countdown map</b><br><sub>Fly to each one, last to first</sub></td>
<td width="25%" valign="top"><img src="Previews/stories/cracked-clay.webp" alt="Cracked Clay"><br><b>Cracked Clay</b><br><sub>Plain shell, something inside</sub></td>
<td width="25%" valign="top"><img src="Previews/stories/side-slice.webp" alt="Side Slice"><br><b>Side Slice</b><br><sub>One full turn, sliced open</sub></td>
</tr>
</table>

## 28 ads and launches

<table>
<tr>
<td width="25%" valign="top"><img src="Previews/films/opening-credits.webp" alt="Opening credits"><br><b>Opening credits</b><br><sub>Your story as a title sequence</sub></td>
<td width="25%" valign="top"><img src="Previews/films/one-lamp.webp" alt="One lamp, one object"><br><b>One lamp, one object</b><br><sub>Light walks around it slowly</sub></td>
<td width="25%" valign="top"><img src="Previews/films/pocket-world.webp" alt="Pocket world"><br><b>Pocket world</b><br><sub>One walk through every part</sub></td>
<td width="25%" valign="top"><img src="Previews/films/tiny-rescue.webp" alt="Tiny rescue"><br><b>Tiny rescue</b><br><sub>Problem, tap, phew</sub></td>
</tr>
<tr>
<td width="25%" valign="top"><img src="Previews/films/knob-and-needle.webp" alt="Knob and needle"><br><b>Knob and needle</b><br><sub>Change one thing, see it react</sub></td>
<td width="25%" valign="top"><img src="Previews/films/room-that-grows.webp" alt="Room that grows"><br><b>Room that grows</b><br><sub>A cramped model opens right up</sub></td>
<td width="25%" valign="top"><img src="Previews/films/crossed-out-excuse.webp" alt="Crossed-out excuse"><br><b>Crossed-out excuse</b><br><sub>One line, struck and rewritten</sub></td>
<td width="25%" valign="top"><img src="Previews/films/mark-on-everything.webp" alt="Mark on everything"><br><b>Mark on everything</b><br><sub>One little shape goes places</sub></td>
</tr>
</table>

The stories and ads were studied shot by shot from films in the [Refs Video](https://refs.video) library, then written up in our own words. Every recipe links to the films it came from. [See them all](Styles).

## 22 ways to write what you said

<table>
<tr>
<td width="25%" valign="top"><img src="Previews/captions/skew.webp" alt="Hot slant"><br><b>Hot slant</b><br><sub>One big slanted word a line</sub></td>
<td width="25%" valign="top"><img src="Previews/captions/cobalt.webp" alt="Big and small"><br><b>Big and small</b><br><sub>Tight stack, the key word tall</sub></td>
<td width="25%" valign="top"><img src="Previews/captions/bigword.webp" alt="The one word"><br><b>The one word</b><br><sub>Thin line, then one huge word</sub></td>
<td width="25%" valign="top"><img src="Previews/captions/marker.webp" alt="Marker word"><br><b>Marker word</b><br><sub>A calm line, one word scribbled</sub></td>
</tr>
<tr>
<td width="25%" valign="top"><img src="Previews/captions/goldword.webp" alt="Gold hero"><br><b>Gold hero</b><br><sub>Small, big in gold, small</sub></td>
<td width="25%" valign="top"><img src="Previews/captions/mint.webp" alt="Mint card"><br><b>Mint card</b><br><sub>Soft card, key words in black</sub></td>
<td width="25%" valign="top"><img src="Previews/captions/script.webp" alt="Gold script"><br><b>Gold script</b><br><sub>One word in proper handwriting</sub></td>
<td width="25%" valign="top"><img src="Previews/captions/label.webp" alt="Paper label"><br><b>Paper label</b><br><sub>A strip of paper with your words</sub></td>
</tr>
</table>

Several of these, and a good part of the music and small sounds, started in [AI Video Library](https://github.com/Aaryan6/ai-video-library) by Aaryan6.

## Ten ways to be a talking head

Each one is a recipe: where you sit, how the words behave, how fast it cuts. They were studied shot by shot from films in the [Refs Video](https://refs.video) library. Structure only. We didn't take anybody's footage.

<table>
<tr>
<td width="20%" valign="top"><img src="Previews/talking/calm-chapters.webp" alt="Calm Chapters"><br><b>Calm Chapters</b><br><sub>Wide seat, quiet big titles</sub></td>
<td width="20%" valign="top"><img src="Previews/talking/cutout-proof.webp" alt="Cutout Over Proof"><br><b>Cutout Over Proof</b><br><sub>Speaker stands in the evidence</sub></td>
<td width="20%" valign="top"><img src="Previews/talking/demo-tour.webp" alt="Presenter Product Tour"><br><b>Presenter Product Tour</b><br><sub>Speaker, then clean screens</sub></td>
<td width="20%" valign="top"><img src="Previews/talking/giant-words.webp" alt="Giant Words Behind"><br><b>Giant Words Behind</b><br><sub>Huge type tucked behind a head</sub></td>
<td width="20%" valign="top"><img src="Previews/talking/grid-card.webp" alt="Framed Grid Card"><br><b>Framed Grid Card</b><br><sub>Video card on a paper grid</sub></td>
</tr>
<tr>
<td width="20%" valign="top"><img src="Previews/talking/growing-diagram.webp" alt="Growing Diagram"><br><b>Growing Diagram</b><br><sub>Speaker below, chart above</sub></td>
<td width="20%" valign="top"><img src="Previews/talking/marked-page.webp" alt="Marked-Up Page"><br><b>Marked-Up Page</b><br><sub>Real pages, yellow marker</sub></td>
<td width="20%" valign="top"><img src="Previews/talking/object-lab.webp" alt="3D Object Lab"><br><b>3D Object Lab</b><br><sub>Floating objects answer it</sub></td>
<td width="20%" valign="top"><img src="Previews/talking/step-cards.webp" alt="Big Step Cards"><br><b>Big Step Cards</b><br><sub>One take, bright step cards</sub></td>
<td width="20%" valign="top"><img src="Previews/talking/torn-paper.webp" alt="Torn Paper Collage"><br><b>Torn Paper Collage</b><br><sub>Newsprint, tape, torn colour</sub></td>
</tr>
</table>

## Or cut it like a channel you love

Pace and grammar, never their logo, music or face. These are our own notes, and none of these channels had anything to do with Gibbon.

<table>
<tr>
<td width="25%" valign="top"><img src="Previews/channels/3blue1brown.webp" alt="3Blue1Brown"><br><b>3Blue1Brown</b><br><sub>One canvas, slowly built</sub></td>
<td width="25%" valign="top"><img src="Previews/channels/bill-wurtz.webp" alt="bill wurtz"><br><b>bill wurtz</b><br><sub>Quick, odd, word by word</sub></td>
<td width="25%" valign="top"><img src="Previews/channels/fireship.webp" alt="Fireship"><br><b>Fireship</b><br><sub>Fast, dry, proof on screen</sub></td>
<td width="25%" valign="top"><img src="Previews/channels/johnny-harris.webp" alt="Johnny Harris"><br><b>Johnny Harris</b><br><sub>Evidence first, then the map</sub></td>
</tr>
<tr>
<td width="25%" valign="top"><img src="Previews/channels/kurzgesagt.webp" alt="Kurzgesagt"><br><b>Kurzgesagt</b><br><sub>Flat shapes that explain</sub></td>
<td width="25%" valign="top"><img src="Previews/channels/oversimplified.webp" alt="OverSimplified"><br><b>OverSimplified</b><br><sub>A cartoon of the argument</sub></td>
<td width="25%" valign="top"><img src="Previews/channels/reallifelore.webp" alt="RealLifeLore"><br><b>RealLifeLore</b><br><sub>Maps, one fact at a time</sub></td>
<td width="25%" valign="top"><img src="Previews/channels/vox.webp" alt="Vox"><br><b>Vox</b><br><sub>Real thing, then graphic</sub></td>
</tr>
</table>

And if none of that is you, drop in a `SKILL.md`, a skill zip, or any video whose cutting you like. Gibbon studies it. [Make your own style](docs/styles.md).

## For people who like terminals

```bash
build/release/Gibbon.app/Contents/MacOS/Gibbon --make talk.mp4 --type quick --look pop --shape 9:16 --seconds 30 --out reel.mp4
```

There's more: `--type agentic` (that's Motion Video), `--type immersive --credits 20`, `--style vox`, `--depth 3d`, `--wish "make it funnier"`, `--4k`.

## Climb around the code

| Folder | What lives there |
|---|---|
| [`App/Cut`](App/Cut) | The film maker, the agent desk and the window. Start here |
| [`Film`](Film) | The looks and scenes, drawn by the Mac's own web view |
| [`Draw`](Draw) | The Quick Edit looks again, in Rust, drawn on the graphics chip. That's the quick part |
| [`Styles`](Styles) | Stories, ads, talking heads and channels, one small file each |
| [`Previews`](Previews) | The moving thumbnails |
| [`Mascot`](Mascot) | The gibbon, in clay and in ASCII |
| [`docs/show`](docs/show) | Mock-ups as PNG, GIF and MP4, and a social card. Free to use. [How they're drawn](tools/show/README.md) |
| [`Sound`](Sound) | Music and tiny noises. No whooshes, ever |
| [`test`](test) | Checks you can run without any account |
| [`App`](App), the rest | The recorder and hand editor, from [Screendrop](https://github.com/fayazara/Screendrop) |

Want to change something? [Start here](docs/start-here.md): from zero to a running Gibbon in five minutes. [CONTRIBUTING.md](CONTRIBUTING.md) is short. If your agent is doing the changing, point it at [AGENTS.md](AGENTS.md).

## Take it, it's yours

Gibbon is [MIT](LICENSE). Use it, change it, sell it, just keep the notice. A few parts came from other kind people and keep their own terms. They're all in [NOTICE.md](NOTICE.md).

## Thank you

To [Fayaz Ahmed](https://github.com/fayazara), whose Screendrop is the branch Gibbon hangs from. To [three.js](https://threejs.org), for the third dimension. The full list is in [NOTICE.md](NOTICE.md).

```text
 =+==-===:..
 -::.::::::
  =:::::::
 %##%+**=#
 #%%%####*
 #%%##*#*+
 #%%##*#**
 %%%##****
 #%%##***+
 #%%*****+
 %%%*+++*+
#%%##*+***
#%%###**#*
#%%%##*##*
#%%%#**##*
#%%##*###*
%%%#%%*+**          *******++++++=
 %%%###+**+      #*==:::::++*++++++*+
 #%%%##****+   #-:..:::::...:......:=++
  #%%###**#*+%+:.:-+*##*+=-:.::::::...:+=
  #%%%####%@%+:.-##%#####*++++++++++-..:=
   #%%%%%##@#:::##%#*+=+#%#***#*****++:.:+
   #%%%%@##%*:.=%#+=%%#-+#***%#*==+***-..+***
    #%%%@@@%=:::#%+:=+-:*+===*-#%*=+**-..-%%#+
     #%%%@@@=::.:+#%#**###++++=--::=*+:.:++**
      %%%%@@+-:::.:*##****++=-+****+:...-#**
      #%%%@@@+:-:::##%%#**++=++**:.....:-
       *%%@@@%=:::-%%%%%%####*##=:....:*
        #%%%%@@#=::=*%%%%%%%##*-:..::-+
         ##%%@@@@%=--=+*##**+::.::-+##
         %#%%%@@@@@@%*=-::-:::=**%%#*++
         ##%%%%%%@@@@@@@%%@@@@@%%#*+++**
         ###%%%%%%%%%%%%@%%%##***********
         #%%%%%%%%#%##%#####***####%#****+
        *%%%%%%%%%#%##%%#******###@%###*#*
       *##%%%%%%%%#########*#####%@@%###**+
       ##%%%%%######*****########%@@%###*#*
       #%%%%%%%%####***+****#####%@@@%#****+
       *%%%%%%%%#####*****+***##%# @@%%#****
       #%%%%%%%%#%%########**###%#  @@%##*#*+
      #%%%%%%%%%%#%%###########%%*  %%%%##***
     *#%%%@@%%%%%%%%%#########%#*    @@%##+**
    *##***%@@%%%%%%%%##%%%%%%%%*+    @%%#*=+**
   *##**++*%@@@%%%%%%%%%%%%#****+    %%#%#++**
  ###**++*##%%%%###%%%%@@%##*++**    %%%%#++**
  #%#+++*####     ####%@%%#%*++*#    %%%#*+=**
 ##%%*+**##*           %@%##*++**+    %%##++#*
 *#%%#####*            #%%%**++*#*    %%##**#*
  #%%#####*             #%%#*==+#*    %%#*+*#*
  *#######*             %%%%#**##     %%#*=*#+
   *#%#####+           #%%%%%#%#*     %%#*+**+
    *#%#%%%*          #%%%%##%#*      %%#*+**
     *##*#=::        #%%%#####*       @%#++#*
    -:::::...      -*%%%%##**         +:++*#*
    :::...::.      ::=**##*          :....:::
   :::::.: :.     :....::::         :........
   :::::.        :.:-:....:        :.:::.....
    ::::..       :: -:.:...        :: =:....
      :::           :.:::..           ::::::
                   :::::::         :::::::
                    ::::           :::::
```
