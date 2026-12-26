// best 2.55
PREVIEWS['countdown-map'] = () => {
  // A painted sea with three islands, each shaped like the thing it's named after. World is 1600 x 900.
  let seed = 7; const rnd = () => (seed = seed * 16807 % 2147483647) / 2147483647, Z = 1.7;
  const rough = (pts, amp = 9) => { let p = pts; for (let k0 = 0; k0 < 4; k0++) { const o = []; p.forEach((a, i) => { const b = p[(i + 1) % p.length], l = Math.hypot(b[0] - a[0], b[1] - a[1]), d = (rnd() - .5) * Math.min(amp, l * .28); o.push(a, [(a[0] + b[0]) / 2 - (b[1] - a[1]) / l * d, (a[1] + b[1]) / 2 + (b[0] - a[0]) / l * d]) }); p = o; amp *= .6 } return p };
  const oval = (x, y, rx, ry) => [...Array(12)].map((_, i) => [x + Math.cos(i / 12 * 6.283) * rx, y + Math.sin(i / 12 * 6.283) * ry]);
  const isle = (cx, cy, parts, col, dark) => { const P = new Path2D(); parts.forEach(q => { const r = rough(q); r.forEach(([x, y], i) => P[i ? 'lineTo' : 'moveTo'](cx + x, cy + y)); P.closePath() }); return { cx, cy, P, col, dark } };
  const I = [
    isle(330, 590, [[[-70, -165], [70, -165], [140, 5], [-140, 5]], [[-24, -20], [24, -20], [24, 130], [-24, 130]], [[-96, 108], [96, 108], [112, 160], [-112, 160]]], '#5fb8e8', '#2b7fb8'),
    isle(790, 300, [[[-70, -140], [130, -172], [130, -98], [-70, -66]], [[-70, -130], [-26, -130], [-26, 110], [-70, 110]], [[88, -150], [130, -150], [130, 80], [88, 80]], oval(-84, 108, 66, 50), oval(74, 78, 66, 50)], '#9a6be0', '#6a3fb0'),
    isle(1240, 570, [[[0, -190], [190, -20], [-190, -20]], [[-140, -40], [140, -40], [140, 165], [-140, 165]], [[76, -170], [120, -170], [120, -40], [76, -40]]], '#ff7a45', '#c84a1c')];
  const layer = () => { const c = document.createElement('canvas'); c.width = 1600 * Z; c.height = 900 * Z; const g = c.getContext('2d'); g.scale(Z, Z); g.lineJoin = 'round'; return [c, g] };
  const paint = (g, o, col, dark, lit, n) => {
    g.save(); g.translate(0, 15); g.fillStyle = g.strokeStyle = '#4b3524'; g.lineWidth = 9; g.stroke(o.P); g.fill(o.P); g.restore();
    g.strokeStyle = '#3a2a1e'; g.lineWidth = 11; g.stroke(o.P); g.strokeStyle = '#f7e6b4'; g.lineWidth = 5; g.stroke(o.P); g.fillStyle = dark; g.fill(o.P); g.save(); g.clip(o.P); g.translate(-3, -9); g.fillStyle = col; g.fill(o.P); g.translate(3, 9);
    if (lit) { g.globalAlpha = .3; g.strokeStyle = g.fillStyle = '#fff'; g.lineWidth = 12; for (let i = -12; i < 24; i++) { if (n === 0) { g.beginPath(); g.moveTo(o.cx - 200 + i * 34, o.cy - 200); g.lineTo(o.cx - 380 + i * 34, o.cy + 200); g.stroke() } else for (let j = 0; j < 18; j++) { g.beginPath(); if (n === 1) g.arc(o.cx - 200 + i * 40 + j % 2 * 20, o.cy - 200 + j * 26, 6, 0, 7); else g.rect(o.cx - 220 + i * 38 + j % 2 * 19, o.cy - 200 + j * 24, 31, 4); g.fill() } } g.globalAlpha = 1 }
    else for (let i = 0; i < 16; i++) { const x = o.cx + (rnd() - .5) * 340, y = o.cy + (rnd() - .5) * 340; if (!g.isPointInPath(o.P, x * Z, y * Z)) continue; g.fillStyle = '#7d9a55'; g.beginPath(); g.arc(x, y, 8, 0, 7); g.fill(); g.fillStyle = '#9dba6c'; g.beginPath(); g.arc(x - 2, y - 3, 5, 0, 7); g.fill() }
    g.restore(); if (lit && n === 2) { g.fillStyle = '#5a2310'; g.beginPath(); g.roundRect(o.cx - 34, o.cy + 52, 68, 104, 30); g.fill(); g.fillStyle = '#ffe27a'; g.fillRect(o.cx - 104, o.cy + 20, 44, 44); g.fillRect(o.cx + 60, o.cy + 20, 44, 44) }
  };
  const [sea, sg] = layer(); sg.fillStyle = '#2c86a8'; sg.fillRect(0, 0, 1600, 900);
  [[170, '#358fb0'], [118, '#469fbb'], [72, '#62b4c6'], [34, '#8fd0d2']].forEach(([w, c]) => { sg.strokeStyle = c; sg.lineWidth = w; I.forEach(o => sg.stroke(o.P)) });
  sg.strokeStyle = '#ffffff30'; sg.lineWidth = 4; sg.lineCap = 'round'; for (let i = 0; i < 12; i++) { const x = rnd() * 1600, y = rnd() * 900; sg.beginPath(); sg.moveTo(x, y); sg.quadraticCurveTo(x + 11, y - 8, x + 22, y); sg.quadraticCurveTo(x + 33, y + 8, x + 44, y); sg.stroke() }
  I.forEach(o => paint(sg, o, '#c9cf94', '#a9b073', false)); const lit = I.map((o, n) => { const [c, g] = layer(); paint(g, o, o.col, o.dark, true, n); return c });
  const cv = document.createElement('canvas'); cv.width = 1600; cv.height = 900; cv.style.cssText = 'position:absolute;inset:0;width:800px;height:450px'; S.append(cv); const g = cv.getContext('2d');
  const name = add(`right:30px;top:24px;${H}font-size:78px;color:#fff;padding:8px 46px 14px 24px;clip-path:polygon(0 0,100% 0,92% 50%,100% 100%,0 100%)`, ''), rank = add(`right:44px;bottom:4px;${H}font-size:250px;color:#fff;-webkit-text-stroke:18px #2a1c12;paint-order:stroke fill`, '');
  const win = add('left:22px;bottom:20px;width:116px;height:116px;border-radius:50%;overflow:hidden;border:6px solid #fff;background:#3b3a2c'), rm = room(win, 'width:330px;height:186px;left:-113px;top:-16px');
  const V = [[800, 450, .5], [370, 575, 1.06], [835, 285, 1.06], [1330, 560, 1.12]], T = [0, .12, 1.02, 1.86], D = [0, .24, .28, .34], ON = [.42, 1.36, 2.24], N = ['LAMPS', 'MUSIC', 'HOME'];
  const cloud = (x, y, s) => { [['#0b3a4a44', 14, 26], ['#ffffffee', 0, 0]].forEach(([c, dx, dy]) => { g.fillStyle = c; g.beginPath(); [[0, 0, 34], [38, -16, 42], [84, 0, 34], [42, 10, 34]].forEach(([a, b, r]) => { g.moveTo(x + dx + a * s + r * s, y + dy + b * s); g.arc(x + dx + a * s, y + dy + b * s, r * s, 0, 7) }); g.fill() }) };
  return t => {
    let [x, y, s] = V[0], hop = 0; for (let i = 1; i < 4; i++) { const q = io(t, T[i], D[i]); x = mix(x, V[i][0], q); y = mix(y, V[i][1], q); s = mix(s, V[i][2], q); if (i > 1) hop += Math.sin(q * Math.PI) } s *= 1 - .3 * hop;
    g.setTransform(2 * s, 0, 0, 2 * s, 800 - 2 * s * x, 450 - 2 * s * y); g.fillStyle = '#2c86a8'; g.fillRect(-900, -900, 3400, 2700); g.drawImage(sea, 0, 0, 1600, 900);
    I.forEach((o, i) => { const q = io(t, ON[i], .3); if (q <= 0) return; g.save(); g.beginPath(); g.arc(o.cx, o.cy, 300 * q, 0, 7); g.clip(); g.drawImage(lit[i], 0, 0, 1600, 900); g.restore() });
    cloud(590, 740, 1.1); cloud(1010, 110, .9); cloud(90, 170, 1);
    const n = t < 1 ? 0 : t < 1.9 ? 1 : 2, a = k(t, ON[n], .25) * (n < 2 ? 1 - k(t, T[n + 2] - .06, .15) : 1); g.globalAlpha = a; const o = I[n];
    if (n === 0) { g.fillStyle = '#fff'; for (let i = 0; i < 18; i++) { const h = Math.abs(Math.sin(i * 91.7) * 4375.5) % 1, yy = (h * 480 + t * 150) % 480; g.beginPath(); g.arc(o.cx - 270 + i * 21 + Math.sin(t * 4 + i) * 8, o.cy - 240 + yy, 7 + i % 4, 0, 7); g.fill() } }
    if (n === 1) { g.strokeStyle = '#e4f3ff'; g.lineWidth = 6; g.lineCap = 'round'; for (let i = 0; i < 22; i++) { const h = Math.abs(Math.sin(i * 57.3) * 4375.5) % 1, yy = (h * 480 + t * 700) % 480, xx = o.cx - 230 + i * 25 - yy * .15; g.beginPath(); g.moveTo(xx, o.cy - 240 + yy); g.lineTo(xx - 5, o.cy - 208 + yy); g.stroke() } }
    if (n === 2) { g.translate(o.cx - 250, o.cy - 165); g.fillStyle = '#ffd84a'; g.rotate(.1); for (let i = 0; i < 12; i++) { g.rotate(6.2832 / 12); g.beginPath(); g.moveTo(-11, 60); g.lineTo(11, 60); g.lineTo(0, 92); g.fill() } g.beginPath(); g.arc(0, 0, 50, 0, 7); g.fill() }
    g.globalAlpha = 1; name.textContent = N[n]; name.style.background = I[n].dark; rank.textContent = 3 - n; pop(name, t, ON[n] + .06, .25, -20); pop(rank, t, ON[n] + .16, .25, 40); if (n < 2) { name.style.opacity *= a; rank.style.opacity *= a }
    rm.style.transform = nod(Math.floor(t * 3) / 3);
  };
};
