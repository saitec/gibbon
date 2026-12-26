// best 2.4
PREVIEWS['side-by-side-fable'] = () => {
  // Two plain figures, the same box each. One puts the tabs in it. The other balances them on top.
  const c = document.createElement('canvas'); c.width = 1600; c.height = 900; c.style.cssText = 'position:absolute;inset:0;width:800px;height:450px'; S.append(c); const x = c.getContext('2d'); x.scale(2, 2); x.lineCap = x.lineJoin = 'round';
  const rnd = i => {const v = Math.sin(i * 91.7 + 4.1) * 43758.5453; return v - Math.floor(v)}, GROUND = 352, INK = '#0b0b0d';
  const limb = (p, w, col) => {for (const [s, k] of [[INK, w + 5], [col, w]]) {x.strokeStyle = s; x.lineWidth = k; x.beginPath(); x.moveTo(...p[0]); p.slice(1).forEach(q => x.lineTo(...q)); x.stroke()}};
  const tab = (X, Y, a, s, tone) => {x.save(); x.translate(X, Y); x.rotate(a); x.scale(s, s); x.fillStyle = tone; x.strokeStyle = INK; x.lineWidth = 2; x.beginPath(); x.roundRect(-25, -8.5, 50, 17, 3); x.fill(); x.stroke(); x.fillStyle = '#0006'; x.fillRect(-19, -3, 24, 5); x.fillRect(11, -3, 7, 5); x.restore()};
  const box = (X, Y, w, h, a, front, light, dark) => {x.save(); x.translate(X, Y); x.rotate(a); x.strokeStyle = INK; x.lineWidth = 2.5; if (!front) {x.fillStyle = dark; x.beginPath(); x.moveTo(-w / 2, -h); x.lineTo(-w / 2 + 12, -h - 13); x.lineTo(w / 2 - 12, -h - 13); x.lineTo(w / 2, -h); x.closePath(); x.fill(); x.stroke()} else {x.fillStyle = light; x.beginPath(); x.roundRect(-w / 2, -h, w, h, 3); x.fill(); x.stroke(); x.fillStyle = '#0002'; x.fillRect(w / 6, -h + 2, w / 3 - 2, h - 4); x.fillStyle = dark; x.fillRect(-12, -h * .62, 24, 7)} x.restore()};
  const torso = (hip, neck, w, col, shade) => {const a = Math.atan2(neck[1] - hip[1], neck[0] - hip[0]) + Math.PI / 2, L = Math.hypot(neck[0] - hip[0], neck[1] - hip[1]); x.save(); x.translate(...hip); x.rotate(a); x.fillStyle = col; x.strokeStyle = INK; x.lineWidth = 2.5; x.beginPath(); x.moveTo(-w * .4, 9); x.lineTo(-w * .52, -L + 8); x.quadraticCurveTo(-w * .5, -L - 7, 0, -L - 7); x.quadraticCurveTo(w * .5, -L - 7, w * .52, -L + 8); x.lineTo(w * .4, 9); x.closePath(); x.fill(); x.stroke(); x.save(); x.clip(); x.fillStyle = shade; x.fillRect(w * .12, -L - 9, w, L + 30); x.restore(); x.restore()};
  const head = (X, Y, a, col, shade, sad) => {x.save(); x.translate(X, Y); x.rotate(a); x.fillStyle = col; x.strokeStyle = INK; x.lineWidth = 2.5; x.beginPath(); x.ellipse(0, 0, 21, 24, 0, 0, 7); x.fill(); x.stroke(); x.save(); x.clip(); x.fillStyle = shade; x.beginPath(); x.ellipse(22, 5, 20, 34, 0, 0, 7); x.fill(); x.restore(); x.fillStyle = x.strokeStyle = INK; x.lineWidth = 3; for (const e of [-9, 6]) {x.beginPath(); if (sad) {x.moveTo(e - 4, -4); x.lineTo(e + 3, 0); x.lineTo(e - 4, 3)} else {x.arc(e, -1, 3.5, Math.PI, 0)} x.stroke()} x.beginPath(); if (sad) x.arc(-2, 14, 5, Math.PI, 0); else x.arc(-2, 7, 6, .3, 2.8); x.stroke(); x.restore()};
  const labels = [['Now', 146, '#fff'], ['Later', 526, '#9a9ca3']].map(([w, l, col]) => add(`left:${l}px;top:373px;width:200px;text-align:center;${H}font-size:66px;color:${col}`, w));
  const fall = [...Array(40)].map((_, i) => ({at: -.55 + i * .069, side: i % 2, dx: (rnd(i) - .5), spin: rnd(i + 50) - .5}));
  return t => {
    const turn = io(t, 1.15, .7), hurt = io(t, 1.1, 1.1), fix = 0;
    x.fillStyle = `rgb(${mix(17, 9, turn)},${mix(17, 9, turn)},${mix(19, 14, turn)})`; x.fillRect(0, 0, 800, 450);
    x.save(); x.translate(400, GROUND + 8); x.scale(1.14, 1.14); x.translate(-400, -GROUND - 2);
    // the signal, the only colour
    if (turn > 0) {const g = x.createRadialGradient(400, 108, 8, 400, 108, 150); g.addColorStop(0, `rgba(255,54,40,${.38 * turn})`); g.addColorStop(1, 'rgba(255,54,40,0)'); x.fillStyle = g; x.fillRect(200, -60, 400, 330); x.fillStyle = `rgba(255,62,46,${turn})`; x.beginPath(); x.arc(400, 108, 29 * mix(.6, 1, turn), 0, 7); x.fill()}
    // a lit patch of ground
    x.save(); x.translate(400, GROUND + 2); x.scale(1, .15); const gr = x.createRadialGradient(0, 0, 40, 0, 0, 385), a = mix(150, 82, turn); gr.addColorStop(0, `rgb(${a},${a - 2},${a + 2 * turn})`); gr.addColorStop(.62, `rgb(${a * .6 | 0},${a * .6 | 0},${a * .63 | 0})`); gr.addColorStop(1, 'rgba(17,17,19,0)'); x.fillStyle = gr; x.beginPath(); x.arc(0, 0, 390, 0, 7); x.fill(); x.restore();
    const beam = x.createLinearGradient(0, 0, 0, GROUND); beam.addColorStop(0, `rgba(255,255,255,${mix(.10, .05, turn)})`); beam.addColorStop(1, 'rgba(255,255,255,.015)'); x.fillStyle = beam; x.beginPath(); x.moveTo(330, 0); x.lineTo(470, 0); x.lineTo(740, GROUND); x.lineTo(60, GROUND); x.fill();
    const shadow = (X, w) => {x.fillStyle = '#0009'; x.beginPath(); x.ellipse(X, GROUND + 6, w, 9, 0, 0, 7); x.fill()};
    // White: box on the ground, tabs go in, arms at rest
    const W = 330, BX = 196, br = Math.sin(t * 3.9) * 1.5; shadow(W, 50); shadow(BX, 66);
    box(BX, GROUND + 4, 104, 66, 0, false, '#d9d6cf', '#8f8c86');
    const drop = f => {const u = (t - f.at) / .5; return u};
    fall.forEach(f => {if (f.side) return; const u = drop(f); if (u < 0 || u > 1) return; x.save(); x.beginPath(); x.rect(0, 0, 800, GROUND - 40); x.clip(); tab(BX + f.dx * 34, mix(10, GROUND - 30, u * u), f.spin * .8 * (1 - u), 1, '#e9e6df'); x.restore()});
    box(BX, GROUND + 4, 104, 66, 0, true, '#f4f1ea', '#8f8c86');
    limb([[W + 10, 262], [W + 14, 305], [W + 15, 348], [W + 4, 350]], 15, '#c9c7c2'); limb([[W - 8, 262], [W - 11, 305], [W - 12, 348], [W - 23, 350]], 15, '#f4f2ee');
    limb([[W + 18, 200 + br], [W + 31, 232], [W + 24, 262]], 12, '#c9c7c2'); torso([W, 264], [W, 194 + br], 46, '#f7f5f1', '#d4d1cb'); limb([[W - 19, 201 + br], [W - 42, 230], [W - 74 - 4 * Math.sin(t * 7.8), 246 - 5 * Math.sin(t * 7.8)]], 12, '#f7f5f1'); head(W - 2, 160 + br, -.06, '#f7f5f1', '#d4d1cb', false);
    // Grey: the same box, held up like a tray, and a tower on it
    const G = 598, sway = Math.sin(t * 5.9) * mix(1, 5, hurt), kn = hurt; shadow(G, 74);
    const hip = [G + 10 * kn, mix(264, 306, kn)], neck = [G + 2 * kn + sway * .4, mix(196, 242, kn)], top = mix(136, 200, kn) + Math.abs(Math.sin(t * 23)) * 2 * kn, tx = G - 6 + sway;
    limb([[hip[0] + 8, hip[1]], [mix(G + 12, G + 42, kn), mix(306, 344, kn)], [mix(G + 14, G + 86, kn), 349]], 15, '#5f6167');
    limb([[hip[0] - 6, hip[1]], [mix(G - 11, G - 34, kn), mix(306, 300, kn)], [mix(G - 12, G - 32, kn), 348], [mix(G - 23, G - 44, kn), 350]], 15, '#84868d');
    limb([[neck[0] + 17, neck[1] + 6], [neck[0] + 45, neck[1] - 14], [tx + 40, top + 2]], 12, '#5f6167'); torso(hip, neck, 46, '#8b8d94', '#696b72'); head(neck[0] - 8 * kn, neck[1] - mix(31, 22, kn), -.1 - .42 * kn, '#8b8d94', '#696b72', kn > .3);
    limb([[neck[0] - 18, neck[1] + 6], [neck[0] - 47, neck[1] - 12], [tx - 40, top + 2]], 12, '#8b8d94');
    box(tx, top, 108, 24, sway * .006, true, '#aeb0b5', '#55575d');
    let level = 0; fall.forEach((f, i) => {if (!f.side) return; const u = (t - f.at) / .42; if (u < 0) return; const y = top - 33 - level * 11.5, lean = sway * (1 + level * .16) + Math.sin(level * 1.7) * 7 * mix(.4, 1, hurt) + hurt * level * level * .16; if (u < 1) tab(G - 6 + f.dx * 30, mix(-30, y, u * u), f.spin, 1.2, '#b9bbc0'); else tab(G - 6 + lean, y, f.spin * .14 + sway * .012, 1.2, level % 3 ? '#b9bbc0' : '#9fa1a7'); level++});
    x.restore();
    labels.forEach((e, i) => pop(e, t, [.15, .4][i], .3));
  };
};
