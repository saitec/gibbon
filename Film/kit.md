# Writing one scene

Write one JavaScript module. It exports one function that builds the scene once and returns a function that draws any moment of it.

export default function (k) {
  const page = k.words("Orders in. Boxes out.", { x: 120, y: 760, size: 120 });
  const room = k.space({ distance: 11 });
  const laptop = k.device("laptop", k.screen({ parent: null, crop: [0.05, 0.1, 0.6, 0.7] }), { width: 5 });
  room.add(laptop); room.floor(-1.6);
  k.sound("land", 0.4);
  return t => {
    const open = k.out(k.seg(t, 0, 1.1));
    laptop.lid.rotation.x = k.mix(1.5, -0.24, open);
    room.look(k.mix(-2, 1.2, t / k.dur), 1.6, 11, 0, 0.6, 0);
  };
}

Rules
- The frame is k.W by k.H pixels (1920 x 1080, or 1080 x 1920, or 1080 x 1080). Use plain pixels. k.dur is the length in seconds.
- Work everything out from t. Frames are drawn out of order, so keep nothing between calls. No timers, no requestAnimationFrame, no CSS transitions or animations, no fetch, no imports. Use k.rnd(number) for steady random values from 0 to 1.
- Everything is already on the look's own background. Only paint a background when the idea needs a different one, and then paint the whole frame.
- Text a viewer must read is at least 40 px, and nothing is under 24 px (30 in a tall film). Keep words 90 px from the edges.
- Colours: k.ink, k.mute, k.ground, k.accent, k.card. Font: k.font. Stay inside them unless the idea is about colour.

Time
- k.heard is every word heard in this scene: {word, from, to}. k.said("orders") is the second that word is heard, or null; k.said("brand", 3) looks from second 3 on. Start each move when its word is said.
- k.seg(t, start, length) gives 0 to 1. k.out, k.io and k.back shape it. k.mix(a, b, x) and k.clamp(x) do the rest.

Flat drawing (2D)
- k.words(text, {x, y, w, h, size, align, color, weight, parent, at, still}) sets type that arrives with the voice and shrinks to fit. x and y are the top left of its box, w and h the most it may fill. Words that are spoken appear when they are heard. at: 1.2 starts them at that second instead, so use it for any words that are not in the voice, or that are heard twice. still: true shows them from the start. It returns {el, size, width, height, from, to}, with the real width and height in pixels. Never move .el and its words both.
- k.div(css, parent, text) is a positioned box. k.svg(markup, parent) takes what goes inside an <svg> tag and draws vectors in frame pixels and returns the svg element. Draw lines by animating stroke-dashoffset with pathLength="1".

Depth (2.5D)
- const d = k.depth(); const far = d.layer(-900, "filter:blur(8px)"), near = d.layer(260), the second value being css; put things in them with parent: far. Each layer keeps its drawn size at rest. d.look({x, y, push, turn, tilt, roll}) moves the camera, in px and degrees: plus x goes right, plus y goes down, plus push goes closer. Three to six layers, each with a job. Blur the ones out of focus.

3D
- const r = k.space({distance, fov, fog, power, room}); r.add(object); r.floor(y) catches shadows; r.look(camX, camY, camZ, atX, atY, atZ) places the camera. r.toFrame(x, y, z) gives the {x, y} in frame pixels of a point in the room, after r.look. At distance 12 the frame is about 10 wide and 6 high (3.4 wide in a tall film).
- k.box(w, h, d, color, {round, metal, rough, gloss, glass}), k.letters(text, {size, depth, color, metal, rough}) is a round bold sans in room units, with .glyphs to move one by one, k.label(text, {size, color}) is flat words in the look's own font, size being their height in room units, k.paint(color, {metal, rough, gloss, glass}), and all of k.THREE for anything else. Set castShadow and receiveShadow on your own meshes.
- k.device("laptop" | "phone" | "panel", picture, {width}) shows a picture on a real object. It has .screen, .width, .height, and .lid on a laptop. The laptop hinge is at y 0; panel and phone are centred.

Real pictures
- k.screen({crop: [x, y, w, h], start, parent, radius, css}) is the live recording, k.face({...}) is the speaker, both 0 to 1 crops. They stay in sync with the voice unless you give start, a second in the recording. Give css with left, top, width and height, and use the returned .ratio so nothing is stretched. Pass parent: null when it goes on a device. k.face({cutout: true}) is the speaker with the room behind them removed, so words and drawings can go behind or in front of them; give it radius: 0 and no background.
- k.media("name", {css, parent, fit}) is a generated picture or clip, when this film has any. It returns {el, ratio}. Give css with left, top and width, and set the height from the ratio. A cutout has empty space around it. Ground it with a soft shadow: a blurred dark ellipse under it. k.skin(k.media("name", {parent: null})) makes a material for a flat plane in a k.space room.

Sound
- k.sound(kind, t) with land, count, card, pile, snap, step, click, button or end. At most three in a scene, each on something the viewer sees land. Nothing sweeps.

Taste
- One idea, one subject, one clear move. The thing that moves is the thing being talked about.
- Scenes are cut together with a fade or move of about 0.25 seconds at each end, so let nothing important happen inside it. Something is on screen within 0.3 seconds and the last half second is still enough to read.
- Real weight: things ease in and settle. Large, close and cropped beats small and centred. Leave empty space on purpose.
- Cameras drift slowly and stop. No spinning logos, no floating blobs, no particles for their own sake, no neon glow, no purple gradients, no fake charts, no lorem text.
- Never invent a number, name or claim. Draw only what was said or shown.
