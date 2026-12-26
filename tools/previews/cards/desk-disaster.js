// best 1.05
// Forty tabs as a paper pile, and a desk that can't take it. One look at the screen, then the same desk, springing back.
PREVIEWS['desk-disaster'] = () => {
  const c = document.createElement('canvas'); c.width = 800; c.height = 450; c.style.cssText = 'position:absolute;inset:0'; S.append(c); const g = c.getContext('2d'), I = '#1d1420', RED = '#ff4b2b';
  const m = me(S, 'display:none'), scr = shot('background:#1d1420;overflow:hidden'), w2 = web(scr, 'width:800px;left:0;top:0;transform-origin:2% 24%', 2); let man;
  const cutout = () => { man = document.createElement('canvas'); man.width = 400; man.height = 410; const q = man.getContext('2d'), s = document.createElement('canvas'); s.width = 400; s.height = 410; const r = s.getContext('2d'); r.drawImage(m, 8, 8, 384, 389); r.globalCompositeOperation = 'source-in'; r.fillStyle = I; r.fillRect(0, 0, 400, 410); for (let i = 0; i < 24; i++) q.drawImage(s, Math.cos(i * .262) * 6, Math.sin(i * .262) * 6); q.drawImage(m, 8, 8, 384, 389) };
  let sd = 5; const R = () => (sd = sd * 16807 % 2147483647) / 2147483647, sheets = [...Array(20)].map((_, i) => ({ dx: (R() - .5) * 26, r: (R() - .5) * .05, w: 214 + R() * 22, tab: .06 + R() * .7, col: i % 5 === 3 ? '#fff4e0' : i % 5 === 1 ? '#ff7a4f' : RED }));
  const path = (a, f, lw = 6) => { g.beginPath(); a.forEach((p, i) => g[i ? 'lineTo' : 'moveTo'](...p)); g.closePath(); if (f) { g.fillStyle = f; g.fill() } if (lw) { g.lineWidth = lw; g.strokeStyle = I; g.lineJoin = 'round'; g.stroke() } };
  const X0 = 44, X1 = 756, PX = 548;
  return t => {
    if (!man) cutout(); const mid = t > 1.5 && t < 2.08; scr.style.display = mid ? '' : 'none'; if (mid) { w2.style.transform = 'scale(1.75)'; return }
    const calm = t >= 2.08, s = t - 2.08, n = calm ? 0 : Math.min(20, 4 + Math.floor(k(t, -.1, .75) * 17)), wob = Math.sin(t * 26) * Math.exp(-Math.abs(t - .5) * 6) * (t < .8 ? 1 : 0), sag = calm ? (s < .7 ? 60 * Math.exp(-s * 7) * Math.cos(s * 21) : 0) : 14 + 78 * k(t, -.05, .75) + wob * 7;
    // cream room
    g.fillStyle = '#fff1d6'; g.fillRect(0, 0, 800, 450); g.fillStyle = '#ffdf9f'; g.beginPath(); g.arc(238, 210, 196, 0, 7); g.fill(); g.fillStyle = '#e8b97c'; g.fillRect(0, 352, 800, 98); g.fillStyle = I; g.fillRect(0, 349, 800, 6);
    const bend = x => { const u = x < PX ? (x - X0) / (PX - X0) : (X1 - x) / (X1 - PX); return sag * Math.sin(cl(u) * Math.PI / 2) ** 1.5 }, B = 252, FY = 292, TH = 26, N = 40, xs = [...Array(N + 1)].map((_, i) => X0 + (X1 - X0) * i / N);
    g.fillStyle = '#0002'; g.beginPath(); g.ellipse(400, 432, 380, 14, 0, 0, 7); g.fill();
    // him, behind the desk
    const lean = calm ? 0 : sag / 90 * .1; g.save(); g.beginPath(); g.moveTo(0, 0); xs.forEach(x => g.lineTo(x, FY - 6 + bend(x))); g.lineTo(800, 0); g.clip(); g.translate(238, 300 + (calm ? 0 : bend(238) * .55)); g.rotate(lean); g.drawImage(man, -178, -286, 356, 365); g.restore();
    // legs, splayed by the weight
    const sp = sag * .5; [[X0 + 46, -1], [X1 - 46, 1]].forEach(([x, d]) => { const y = FY + bend(x) + 10; path([[x - 15, y], [x + 15, y], [x + d * sp + 11, 434], [x + d * sp - 11, 434]], '#a8622f', 7) });
    path([...xs.map(x => [x + (x - 400) * -.05, B + bend(x)]), ...[...xs].reverse().map(x => [x, FY + bend(x)])], '#e79a50', 7);
    path([...xs.map(x => [x, FY + bend(x)]), ...[...xs].reverse().map(x => [x, FY + TH + bend(x)])], '#b96c34', 7);
    if (!calm && sag > 60) { g.lineWidth = 6; g.strokeStyle = I; g.beginPath(); const y = FY + bend(PX); g.moveTo(PX - 6, y + 2); g.lineTo(PX + 8, y + 9); g.lineTo(PX - 5, y + 15); g.lineTo(PX + 6, y + 24); g.stroke() }
    // the pile
    const y0 = 276 + bend(PX);
    if (!calm) for (let i = 0; i < n; i++) { const o = sheets[i], h = 16.500, x = PX + o.dx + Math.sin(i * .32 + 1) * 10 + wob * i * .7 + i * i * .05, y = y0 - i * h - (i === n - 1 && n < 20 ? 60 : 0); g.save(); g.translate(x, y); g.rotate(o.r + wob * .006); const W = o.w / 2; if (i === n - 1) path([[-W, -h], [-W + 24, -h - 26], [W - 16, -h - 26], [W, -h]], '#ff8f6b', 5); path([[-W, -h], [W, -h], [W, 2], [-W, 2]], o.col, 5.500); g.restore() }
    if (!calm && t < .8) for (let i = 0; i < 2; i++) { const a = ((t + i * .25) % 1), x = PX + [-150, 170, -120, 150][i] + Math.sin(a * 5 + i) * 26, y = -40 + a * 330; g.save(); g.translate(x, y); g.rotate(Math.sin(a * 6 + i) * .6); path([[-34, -22], [34, -22], [34, 22], [-34, 22]], i % 2 ? '#fff4e0' : RED, 5); path([[-34, -22], [34, -22], [34, -11], [-34, -11]], I, 0); g.restore() }
    // a mug, sliding towards trouble
    const mx = calm ? 424 : mix(330, 398, io(t, 0, .75)), my = 282 + bend(mx) - (calm ? (s < .7 ? Math.max(0, Math.sin(s * 11)) * 46 * Math.exp(-s * 5) : 0) : 0); g.save(); g.translate(mx, my); g.rotate(calm ? 0 : sag / 90 * .3); g.lineWidth = 8; g.strokeStyle = I; g.beginPath(); g.arc(-28, -28, 13, 0, 7); g.stroke(); path([[-26, -54], [26, -54], [22, 0], [-22, 0]], '#38b6a3', 6); g.fillStyle = '#5a2f1d'; g.beginPath(); g.ellipse(0, -54, 26, 7, 0, 0, 7); g.fill(); g.lineWidth = 5; g.stroke(); g.restore();
    if (calm) { const y = 278 + bend(PX + 30); path([[500, y - 128], [676, y - 128], [676, y - 8], [500, y - 8]], '#3b3340', 7); g.fillStyle = '#fff'; g.fillRect(512, y - 117, 152, 98); g.fillStyle = I; g.font = '800 40px Outfit'; g.textAlign = 'center'; g.letterSpacing = '-1.5px'; g.fillText('One', 588, y - 72); g.fillText('place', 588, y - 36); path([[486, y - 8], [690, y - 8], [702, y + 6], [474, y + 6]], '#5b5162', 6) }
  };
};
