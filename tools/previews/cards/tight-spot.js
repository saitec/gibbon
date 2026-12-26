// best 2.85
// A small plane, two walls of tabs closing in, one gap of light. Title, face, dial, out.
PREVIEWS['tight-spot'] = () => {
  const A = shot('background:#0b1218'), c = document.createElement('canvas'); c.width = 800; c.height = 450; c.style.cssText = 'position:absolute;inset:0'; A.append(c); const g = c.getContext('2d');
  let sd = 7; const R = () => (sd = sd * 16807 % 2147483647) / 2147483647;
  const slabs = []; for (let z = 0; z < 17; z++) for (const side of [-1, 1]) for (let r = 0; r < 5; r++) slabs.push({ z: z * 1.5 + R() * .3, d: 1.32 + R() * .2, side, y0: -1.6 + r * 1.15, h: 1.02, j: R() * .75, l: R(), hot: R() > .93 });
  slabs.sort((a, b) => b.z - a.z || b.j - a.j);
  const lerp = (a, b, q) => a.map((v, i) => Math.round(mix(v, b[i], q))), rgb = a => `rgb(${a})`;
  const world = (t, cam, gap, roll, px, py, ps) => {
    const F = 330, cx = 400, cy = 208, P = (x, y, z) => [cx + x / z * F, cy - y / z * F];
    const sky = g.createLinearGradient(0, 0, 0, 450); sky.addColorStop(0, '#22343f'); sky.addColorStop(.46, '#ff9b45'); sky.addColorStop(.5, '#e8792c'); sky.addColorStop(.62, '#3b3a38'); sky.addColorStop(1, '#0b151b'); g.fillStyle = sky; g.fillRect(0, 0, 800, 450);
    let s = g.createRadialGradient(cx, cy - 16, 4, cx, cy - 16, 200); s.addColorStop(0, '#fff6d8'); s.addColorStop(.16, '#ffd27a'); s.addColorStop(1, '#ff8a2b00'); g.fillStyle = s; g.fillRect(0, 0, 800, 450);
    for (let i = 0; i < 18; i++) { const z = .9 + ((i * .37 - cam * .6) % 9 + 9) % 9, [x, y] = P((i * 7 % 11 - 5) * .06, -1.62, z), w = 90 / z; g.fillStyle = `rgba(255,190,110,${.5 * cl(z / 4)})`; g.fillRect(x - w / 2, y, w, 7 / z) }
    const quad = (a, f) => { g.fillStyle = f; g.beginPath(); a.forEach((p, i) => g[i ? 'lineTo' : 'moveTo'](...p)); g.closePath(); g.fill() };
    slabs.forEach(b => {
      let z0 = b.z - cam, z1 = z0 + b.d; if (z1 < .55 || z0 > 30) return; const front = z0 > .5; z0 = Math.max(z0, .5);
      const x = b.side * (gap - b.j * .42), X = b.side * 9, y0 = b.y0, y1 = y0 + b.h, fog = cl((z0 - 1) / 17) ** .8, near = cl((z0 - .4) / 2.4);
      const tone = (base) => rgb(lerp(lerp([7, 12, 16], base, .35 + .65 * near), [240, 142, 66], fog));
      if (front) quad([P(x, y0, z0), P(X, y0, z0), P(X, y1, z0), P(x, y1, z0)], tone([24 + b.l * 14, 37 + b.l * 14, 46 + b.l * 14]));
      if (front) quad([P(x, y1 - .2, z0), P(X, y1 - .2, z0), P(X, y1, z0), P(x, y1, z0)], tone([44, 62, 72]));
      if (front && y0 > .1) quad([P(x, y0, z0), P(X, y0, z0), P(X, y0, z1), P(x, y0, z1)], tone([14, 22, 28]));
      const q = [P(x, y0, z0), P(x, y0, z1), P(x, y1, z1), P(x, y1, z0)], G = g.createLinearGradient(q[0][0], 0, q[1][0], 0); G.addColorStop(0, tone([52 + b.l * 26, 78 + b.l * 24, 92 + b.l * 20])); G.addColorStop(1, rgb(lerp([98, 104, 100], [255, 170, 90], cl(fog * 1.5)))); quad(q, G);
      const bar = [P(x, y1 - .2, z0), P(x, y1 - .2, z1), P(x, y1, z1), P(x, y1, z0)]; quad(bar, b.hot ? '#ff9a3c' : `rgba(222,232,232,${.5 - .3 * fog})`);
      for (let i = 0; i < 3 && fog < .3; i++) { const zz = z0 + .1 + i * .13; if (zz + .07 < z1) quad([P(x, y1 - .13, zz), P(x, y1 - .13, zz + .07), P(x, y1 - .06, zz + .07), P(x, y1 - .06, zz)], '#14202a') }
      for (let i = 0; i < 2 && fog < .25; i++) { const zz = z0 + (z1 - z0) * (.15 + .5 * i / 3), y = y0 + .62 - i * .2; quad([P(x, y, zz * 0 + z0 + .15), P(x, y, z1 - .2 - i * .22), P(x, y - .07, z1 - .2 - i * .22), P(x, y - .07, z0 + .15)], '#0a141a66') }
    });
    s = g.createRadialGradient(cx, cy - 10, 0, cx, cy - 10, 330); s.addColorStop(0, '#ffc27088'); s.addColorStop(1, '#ff8a2b00'); g.globalCompositeOperation = 'screen'; g.fillStyle = s; g.fillRect(0, 0, 800, 450); g.globalCompositeOperation = 'source-over';
    // the plane, from behind
    g.save(); g.translate(px, py); g.rotate(roll); g.scale(ps, ps);
    const F2 = (f, ...p) => { g.fillStyle = f; g.beginPath(); p.forEach((v, i) => g[i ? 'lineTo' : 'moveTo'](...v)); g.closePath(); g.fill() };
    const wing = g.createLinearGradient(-150, 0, 150, 0); wing.addColorStop(0, '#56676a'); wing.addColorStop(.45, '#8fa09c'); wing.addColorStop(1, '#ffc27a');
    F2('#070c0f', [-154, 2], [-16, 12], [16, 12], [154, 2], [154, 10], [16, 24], [-16, 24], [-154, 10]);
    F2(wing, [-154, 2], [-138, -22], [-14, -34], [14, -34], [138, -22], [154, 2], [16, 14], [-16, 14]);
    F2('#ff7a2b', [-154, 2], [-138, -22], [-108, -25], [-120, 5]); F2('#ff9a3c', [154, 2], [138, -22], [108, -25], [120, 5]);
    const body = g.createLinearGradient(-22, 0, 22, 0); body.addColorStop(0, '#2b383c'); body.addColorStop(.55, '#b9c4bd'); body.addColorStop(1, '#ffb65f');
    g.fillStyle = body; g.beginPath(); g.moveTo(-13, -58); g.quadraticCurveTo(0, -72, 13, -58); g.quadraticCurveTo(28, 0, 11, 74); g.quadraticCurveTo(0, 82, -11, 74); g.quadraticCurveTo(-28, 0, -13, -58); g.fill();
    g.fillStyle = '#0d161b'; g.beginPath(); g.ellipse(0, -30, 11, 17, 0, 0, 7); g.fill(); g.fillStyle = '#ffd596'; g.beginPath(); g.ellipse(4, -36, 3, 7, .2, 0, 7); g.fill();
    F2(wing, [-56, 74], [-46, 56], [46, 56], [56, 74], [0, 80]); F2('#0a1013', [-56, 74], [0, 80], [56, 74], [56, 79], [0, 87], [-56, 79]);
    F2('#ff7a2b', [-4, 46], [-3, 18], [5, 18], [7, 80], [-4, 80]); F2('#a8481a', [-4, 46], [-4, 80], [-8, 78], [-3, 18]);
    for (const [x, q] of [[-152, '#ff5b2e'], [152, '#fff0c0']]) { const l = g.createRadialGradient(x, 3, 0, x, 3, 18); l.addColorStop(0, q); l.addColorStop(1, q + '00'); g.fillStyle = l; g.fillRect(x - 18, -15, 36, 36) }
    g.restore();
    s = g.createRadialGradient(400, 215, 210, 400, 225, 500); s.addColorStop(0, '#0000'); s.addColorStop(1, '#04080b99'); g.fillStyle = s; g.fillRect(0, 0, 800, 450);
  };
  const B = shot('background:#0c1216;overflow:hidden'), r = room(B, 'filter:brightness(.16) blur(9px) saturate(.4)'), m = me(B, 'left:70px;top:-18px;width:660px;filter:brightness(.95) contrast(1.2) saturate(.55)'); add('inset:0;background:linear-gradient(90deg,#05090cf5 26%,#0b151a99 48%,#ff8a2b00 62%)', '', B); add('inset:0;mix-blend-mode:soft-light;background:linear-gradient(90deg,#0000 48%,#ff8420 80%)', '', B);
  const D = shot('background:linear-gradient(105deg,#39474c,#1a2428 55%,#0c1316);overflow:hidden'); add('inset:0;background:linear-gradient(97deg,#0000,#ffffff14 40%,#0000 60%)', '', D);
  const dial = svg(`<defs><radialGradient id="f"><stop offset="0" stop-color="#1b2529"/><stop offset="1" stop-color="#070b0d"/></radialGradient></defs><circle cx="400" cy="262" r="224" fill="#0006"/><circle cx="400" cy="250" r="214" fill="url(#f)" stroke="#7c8b8f" stroke-width="16"/><circle cx="400" cy="250" r="203" fill="none" stroke="#0009" stroke-width="7"/>${[...Array(41)].map((_, i) => { const a = (-225 + i * 6.75) * Math.PI / 180, b = i % 5 ? 170 : 154, hot = i > 33; return `<path d="M${400 + Math.cos(a) * b} ${250 + Math.sin(a) * b}L${400 + Math.cos(a) * 190} ${250 + Math.sin(a) * 190}" stroke="${hot ? '#ff8a2b' : '#c9d3d3'}" stroke-width="${i % 5 ? 4 : 8}"/>` }).join('')}<text x="400" y="372" text-anchor="middle" font-size="92" font-weight="800" fill="#ff8a2b">40</text><g id="nd"><path d="M392 268L400 78l8 190z" fill="#ff8a2b"/></g><circle cx="400" cy="250" r="24" fill="#86959a"/><circle cx="396" cy="245" r="12" fill="#c3cdcf"/>`, undefined, D), nd = dial.querySelector('#nd'); nd.style.transformOrigin = '400px 250px';
  const T = add(`left:0;right:0;top:158px;font-weight:800;font-size:100px;letter-spacing:.03em;line-height:1;color:#fff;text-shadow:0 4px 26px #0009`, 'FORTY TABS'); T.className = 'c';
  for (const e of ['top:0', 'bottom:0']) add(`left:0;right:0;${e};height:26px;background:#000`);
  return t => {
    B.style.display = t >= 1.15 && t < 1.75 ? '' : 'none'; D.style.display = t >= 1.75 && t < 2.2 ? '' : 'none'; show(T, t < 1.15 ? k(t, .05, .4) : 0);
    if (t < 1.15) world(t, t * 1.1, 1.75 - t * .25, Math.sin(t * 3) * .1, 400, 338, .8);
    if (t >= 2.2) { const u = t - 2.2; world(t, 5 + u * 3.2, 1.06 - u * .1, -.62 * io(t, 2.2, .5) + .05 * Math.sin(t * 7), 400 + 6 * Math.sin(t * 5), 256, 1.3) }
    m.style.transform = `scale(${1.02 + .1 * (t - 1.15)}) ${nod(t * .6)}`; nd.style.transform = `rotate(${mix(-60, 133, k(t, 1.78, .3)) + Math.sin(t * 50) * 2}deg)`;
  };
};
