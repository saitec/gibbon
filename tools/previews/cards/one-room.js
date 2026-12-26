// best 2.75
// One tiled room, one stuck screen. A hammer, then a wrecking ball, then somebody very small presses the button.
PREVIEWS['one-room'] = () => {
  const c = document.createElement('canvas'); c.width = 800; c.height = 450; c.style.cssText = 'position:absolute;left:0;top:0'; S.append(c); const g = c.getContext('2d'), him = me(S, 'display:none');
  const rnd = i => { const v = Math.sin(i * 127.1 + 3) * 43758.5; return v - Math.floor(v) }, D = 15, VX = 400, VY = 150, F = 404;
  const P = (x, y, z) => { const s = D / (D + z); return [VX + (x * 50 - VX) * s, VY + (F - y * 50 - VY) * s] };
  const tone = (q, a) => { const n = parseInt(q.slice(1), 16), v3 = q[0] === '#' ? [n >> 16, n >> 8 & 255, n & 255] : q.match(/\d+/g); return `rgb(${v3.map(v => Math.min(255, Math.round(v * a)))})` };
  const quad = (p, q) => { g.fillStyle = g.strokeStyle = q; g.lineWidth = .7; g.beginPath(); p.forEach(([x, y], i) => g[i ? 'lineTo' : 'moveTo'](x, y)); g.closePath(); g.fill(); g.stroke() };
  // blocks that share a depth: all the sides first, then all the fronts
  const blocks = (list, z, d, at = p => p) => { const f = list.map(([x, y, w, h, q]) => ({ q, p: [[x, y], [x + w, y], [x + w, y + h], [x, y + h]].map(at) }));
    for (const { q, p } of f) p.forEach((a, i) => { const b = p[(i + 1) % 4], A = P(...a, z), B = P(...b, z), C = P(...b, z + d), E = P(...a, z + d); const area = (B[0] - A[0]) * (C[1] - A[1]) - (B[1] - A[1]) * (C[0] - A[0]); if (area > 0) { const nx = b[1] - a[1], ny = a[0] - b[0], l = Math.hypot(nx, ny); quad([A, B, C, E], tone(q, .74 + .46 * Math.max(0, ny / l) - .2 * Math.max(0, nx / l) - .3 * Math.max(0, -ny / l))) } });
    for (const { q, p } of f) { const v = p.map(a => P(...a, z)); quad(v, q); g.strokeStyle = '#ffffff30'; g.lineWidth = 2; g.beginPath(); g.moveTo(...v[0]); g.lineTo(...v[3]); g.lineTo(...v[2]); g.stroke(); g.strokeStyle = '#00000038'; g.beginPath(); g.moveTo(...v[0]); g.lineTo(...v[1]); g.lineTo(...v[2]); g.stroke() } };
  const map = (rows, u, pal) => { const r = []; rows.forEach((s, j) => [...s].forEach((ch, i) => { if (pal[ch]) r.push([i * u, (rows.length - 1 - j) * u, u, u, tone(pal[ch], .93 + rnd(i * 7 + j * 13) * .14)]) })); return r };
  const turn = (ox, oy, a, px = 0, py = 0) => ([x, y]) => { const u = x - px, v = y - py; return [ox + u * Math.cos(a) - v * Math.sin(a), oy + u * Math.sin(a) + v * Math.cos(a)] };
  const shade = (x, z, w, a) => { const [u, v] = P(x, 0, z), s = w * 50 * D / (D + z); g.fillStyle = `rgba(0,0,0,${a})`; g.beginPath(); g.ellipse(u, v, s, s * .16, 0, 0, 7); g.fill() };
  const room = document.createElement('canvas'); room.width = 800; room.height = 450; const live = g.canvas;
  const set = q => { q.fillStyle = '#000'; const T = (p, col) => { q.fillStyle = q.strokeStyle = col; q.beginPath(); p.forEach(([x, y], i) => q[i ? 'lineTo' : 'moveTo'](x, y)); q.closePath(); q.fill(); q.lineWidth = .7; q.stroke(); q.strokeStyle = '#0002'; q.lineWidth = 1.5; q.stroke() };
    for (let i = 0; i < 16; i++) for (let j = 0; j < 11; j++) T([P(i, j, 5), P(i + 1, j, 5), P(i + 1, j + 1, 5), P(i, j + 1, 5)], tone('#b0683c', .86 + rnd(i * 9 + j * 31) * .16 + (j > 5 ? -.06 * (j - 5) : 0)));
    for (let i = 0; i < 16; i++) for (let k = 0; k < 5; k++) T([P(i, 0, k), P(i + 1, 0, k), P(i + 1, 0, k + 1), P(i, 0, k + 1)], tone('#a7a8ae', .9 + rnd(i * 5 + k * 77) * .16 - k * .035));
    for (const X of [0, 16]) for (let j = 0; j < 11; j++) for (let k = 0; k < 5; k++) T([P(X, j, k), P(X, j, k + 1), P(X, j + 1, k + 1), P(X, j + 1, k)], tone('#8a4c2b', .84 + rnd(j * 5 + k * 77 + X) * .16));
    for (let i = 0; i < 16; i++) T([[i * 50, F], [i * 50 + 50, F], [i * 50 + 50, 452], [i * 50, 452]], tone('#263659', .85 + rnd(i) * .3)) };
  set(room.getContext('2d'));
  const HAM = map(['.GGGGGGG', 'SGGGGGGG', 'SGGGGGGG', 'SGGGGGGG', '.GGGGGGG', '...WW...', '...WW...', '...WW...', '...WW...', '...WW...', '...WW...', '...WW...', '...WW...'], .5, { G: '#5f86d8', S: '#8fb0f2', W: '#e0a04a' });
  const BALL = map([...Array(11)].map((_, j) => [...Array(11)].map((_, i) => Math.hypot(i - 5, j - 5) < 5.5 ? Math.hypot(i - 3, j - 3) < 1.6 ? 'H' : 'B' : '.').join('')), .46, { B: '#3b3f4c', H: '#8d94a8' });
  const GUY = map(['.YYY.', 'YYYYY', 'YYYYY', '.YYY.', '.OOO.', 'OOOOO', '.OOO.', '.K.K.'], .2, { Y: '#ffe9cf', O: '#12b5a6', K: '#17324d' });
  const TAB = ['#e8503c', '#3f7fe0', '#38b07a', '#f2b52c', '#9a6be0'];
  return t => {
    g.drawImage(room, 0, 0); const fixed = t > 2.4, hitA = t - .55, hitB = t - 1.42, jolt = [hitA, hitB].reduce((s, h) => s + (h > 0 && h < .22 ? Math.sin(h * 70) * (.22 - h) * .9 : 0), 0);
    { const [x, y] = P(9.1, 8.1, 5), w = 150; g.fillStyle = '#0004'; g.fillRect(x + 5, y + 7, w, w); g.fillStyle = '#5a2f18'; g.fillRect(x, y, w, w); g.fillStyle = '#e9d9b0'; g.fillRect(x + 11, y + 11, w - 22, w - 22); g.save(); g.beginPath(); g.rect(x + 11, y + 11, w - 22, w - 22); g.clip(); g.drawImage(him, x + 8, y + 22, 140, 142); g.restore() }
    if (fixed) { const [x, y] = P(4.1, 3.6, 2), q = g.createRadialGradient(x, y, 60, x, y, 420); q.addColorStop(0, '#fff0b0a0'); q.addColorStop(1, '#ffe98a00'); g.globalCompositeOperation = 'soft-light'; g.fillStyle = q; g.fillRect(0, 0, 800, F); g.globalCompositeOperation = 'source-over' }
    shade(4.2, 2, 3.4, .35); const J = ([x, y]) => [x + jolt, y];
    blocks([[2.7, 0, 3, .5, '#3a4155'], [3.7, .5, 1, .6, '#2e3446']], 1.8, 1.2, J); blocks([[.9, 1.1, 6.6, 4.9, '#2c3142']], 1.5, 1.2, J);
    { const X = 1.25, W = 5.9, Yb = 1.45, H = 4.2; blocks([[X, Yb, W, H, fixed ? '#fff6d8' : '#dfe6ee']], 1.5, .01, J);
      if (!fixed) for (let i = 0; i < 40; i++) { const u = i % 8, v = Math.floor(i / 8), w = .62; blocks([[X + .12 + u * .72, Yb + .14 + v * .81, w, .68, TAB[(i * 7 + v) % 5]]], 1.42, .06, J) }
      else { const q = k(t, 2.4, .25), w = 3.2 * q; blocks([[X + W / 2 - w / 2, Yb + H / 2 - w * .42, w, w * .84, '#ffc21f']], 1.3, .15, J); blocks([[X + W / 2 - w / 2, Yb + H / 2 + w * .22, w, w * .2, '#7a3b1c']], 1.24, .06, J) } }
    // the button nobody saw
    blocks([[7.9, 0, 1, .34, '#48506a']], .9, .9); blocks([[8.1, .34, .6, fixed ? .08 : .26, fixed ? '#4be08a' : '#ff4b3a']], 1.05, .6);
    // try one: a hammer. try two: bigger. both end up on the floor, no use to anyone
    if (t < 1.75) { const go = k(t, .02, .3), a = t < .55 ? mix(-.35, .82, cl((t - .28) / .27) ** 2) : .82 - .5 * k(t, .55, .3), off = io(t, .82, .35) * 11; blocks(HAM, .5, 1.1, turn(mix(19, 11.1, go) + off, .1, a, 2, 0)) }
    if (t > .95 && t < 2.15) { const q = t < 1.42 ? cl((t - .98) / .44) ** 2 : 1 - .55 * k(t, 1.42, .35), up = io(t, 1.8, .33) * 9, cx = mix(18.5, 9.4, q), cy = mix(6.4, 3.1, q) + up, ch = []; for (let i = 0; i < 9; i++) { const u = i / 9; ch.push([mix(cx, 12.5, u) - .2, mix(cy + 2.4, 11, u), .4, .4, i % 2 ? '#c4cad8' : '#8d94a8']) } blocks(ch, .9, .5); blocks(BALL, .2, 1.8, ([x, y]) => [x + cx - 2.5, y + cy - 2.5]) }
    if (t > .55 && t < .95 || t > 1.42 && t < 1.85) { const h = t > 1.4 ? hitB : hitA, X = 7.6, Yy = t > 1.4 ? 3.4 : 5.4; blocks([...Array(9)].map((_, i) => { const a = rnd(i) * 6.28; return [X + Math.cos(a) * h * 9, Yy + Math.sin(a) * h * 8 - h * h * 14, .26, .26, i % 2 ? '#fff3c4' : '#c9c4b8'] }), .1, .26) }
    if (t > 1.95) { const d = k(t, 1.95, .3), y = (1 - d) * 7; shade(13.6, 2.2, 3.2, .35); blocks(BALL, 1.6, 1.8, ([u, v]) => [u + 11.4, v + y]); blocks(HAM, .6, 1.1, turn(17.4, 1.35 + y, 1.5, 2, 0)) }
    if (t > 1.9) { const w = cl((t - 1.95) / .38), x = mix(16, 8.95, w), y = t < 2.33 ? Math.abs(Math.sin(w * 9.4)) * .5 : t < 2.42 ? 1 - (t - 2.33) * 7 : .42 + Math.abs(Math.sin((t - 2.42) * 9)) * .55; shade(x, 1, .7, .3); blocks(GUY, .8, .5, ([u, v]) => [x + (u - .5) * 1.5, y + v * 1.5]);
      if (fixed) { blocks([...Array(22)].map((_, i) => { const a = i * 2.4, h = t - 2.4, r = 2 + rnd(i) * 7; return [4.3 + Math.cos(a) * r * k(h, 0, .5), 4 + Math.sin(a) * r * .6 * k(h, 0, .5) - h * h * 3, .26, .26, TAB[i % 5]] }), .1, .3) } }
  };
};
