// best 1.75
// One picture from above. A coast, then a town, then one laptop on one lawn, without a cut.
PREVIEWS['one-long-zoom'] = () => {
  const c = document.createElement('canvas'); c.width = 800; c.height = 450; c.style.cssText = 'position:absolute;inset:0'; S.append(c); const g = c.getContext('2d');
  const scr = new Image(); scr.src = '/media/tabs1.jpg'; scr.style.display = 'none'; S.append(scr);
  let sd = 5; const R = () => (sd = sd * 16807 % 2147483647) / 2147483647, r2 = (a, b) => a + R() * (b - a);
  const poly = (p, f, s, w) => { g.beginPath(); p.forEach((v, i) => g[i ? 'lineTo' : 'moveTo'](...v)); g.closePath(); if (f) { g.fillStyle = f; g.fill() } if (s) { g.strokeStyle = s; g.lineWidth = w; g.stroke() } };
  const blob = (cx, cy, rx, ry, n, rough) => { const ph = [R() * 6, R() * 6, R() * 6, R() * 6]; return [...Array(n)].map((_, i) => { const a = i / n * 6.283, q = 1 + rough * (Math.sin(a * 2 + ph[0]) * .5 + Math.sin(a * 5 + ph[1]) * .28 + Math.sin(a * 11 + ph[2]) * .14 + Math.sin(a * 23 + ph[3]) * .07); return [cx + Math.cos(a) * rx * q, cy + Math.sin(a) * ry * q] }) };
  const land = [blob(110, 60, 330, 260, 220, .5), blob(-430, -190, 130, 90, 120, .5), blob(-330, 230, 60, 44, 90, .5), blob(560, -240, 110, 70, 90, .4)], hills = [...Array(26)].map(() => { const a = R() * 6.3, d = 70 + R() * 130; return blob(110 + Math.cos(a) * d, 60 + Math.sin(a) * d * .8, r2(14, 42), r2(10, 26), 40, .4) });
  // the town: streets every 13 units, houses with real sides, trees, a river
  const houses = [], trees = [], fields = []; for (let x = -8; x < 8; x++) for (let y = -6; y < 6; y++) { const X = x * 13 + 2, Y = y * 13 + 2, d = Math.hypot(x + .5, (y + .5) * 1.2); if (x === -1 && y === -1) continue; if (d > 6.6 + R() * 1.6) { fields.push([X - 1.2, Y - 1.2, R()]); continue } if (R() < .07 && x !== -3) { for (let i = 0; i < 7; i++) trees.push([X + R() * 10, Y + R() * 10, r2(1, 1.900)]); continue }
    if (x === -3) continue; for (const [a, b] of [[0, 0], [5.4, 0], [0, 5.4], [5.4, 5.4]]) if (R() < .86) houses.push([X + a + R() * .4, Y + b + R() * .4, r2(3.300, 4.300), r2(3, 4.200), r2(.8, 2), Math.floor(R() * 4)]); else if (x !== -4 && x !== -3) trees.push([X + a + 2, Y + b + 2, r2(1.1, 1.800)]) }
  const roofs = [['#e98f5f', '#c96d42'], ['#f4e3bd', '#d9c090'], ['#d9684a', '#b34c33'], ['#c4d3dc', '#98adbb']];
  const tufts = [...Array(150)].map(() => [r2(-7, 7), r2(-4.200, 4.200), R()]);
  const pin = add('left:0;top:0;width:128px;height:128px;border-radius:50%;background:#ffcf2e;border:8px solid #fff;overflow:hidden;box-shadow:0 10px 22px #0007'); const m = me(pin, 'left:-36px;top:8px;width:184px');
  const str = svg('<path fill="none" stroke="#fff" stroke-width="5" stroke-linecap="round"/>'), sp = str.firstChild;
  const tag = add(`left:0;top:0;width:330px;height:116px;transform-origin:100% 50%;filter:drop-shadow(0 9px 10px #0006)`), tb = add(`inset:0;background:#ffd12b;clip-path:polygon(0 0,86% 0,100% 50%,86% 100%,0 100%);${H}font-size:78px;line-height:108px;padding-left:24px;color:#14223a;white-space:nowrap`, '', tag); add('right:22px;top:48px;width:20px;height:20px;border-radius:50%;background:#1f5d8c', '', tag);
  return t => {
    // scale: coast 1, town 9, lawn 92
    const e = (a, d) => k(t, a, d), z = 1.05 * 9 ** e(.12, .6) * 10.2 ** e(2, .55), cx = 470, cy = 250; g.setTransform(1, 0, 0, 1, 0, 0); g.fillStyle = '#123a63'; g.fillRect(0, 0, 800, 450); g.setTransform(z, 0, 0, z, cx, cy);
    if (z < 40) {
      for (const [w, col] of [[46, '#17487a'], [26, '#1f6096'], [10, '#5fb0c4']]) land.forEach(l => { g.lineJoin = 'round'; poly(l, col, col, w) }); land.forEach(l => poly(l, '#e8d3a0', '#fbeecb', 3)); g.globalAlpha = .8; hills.forEach((h, i) => poly(h, i % 3 ? '#cdbb7e' : '#a9b071')); g.globalAlpha = 1;
      g.strokeStyle = '#fff6dc'; g.lineWidth = 2.400; for (const p of [[0, 0, 160, -40, 330, 30], [0, 0, -70, 90, -60, 200], [0, 0, 60, 120, 180, 200], [0, 0, -60, -60, -130, -80]]) { g.beginPath(); g.moveTo(0, 0); g.quadraticCurveTo(p[2], p[3], p[4], p[5]); g.stroke() }
      poly(blob.t ||= [...Array(40)].map((_, i) => [Math.cos(i / 40 * 6.283) * 98 * (1 + .05 * Math.sin(i * 2)), Math.sin(i / 40 * 6.283) * 72 * (1 + .06 * Math.cos(i * 1.7))]), '#ded0a4');
    } else { g.fillStyle = '#ded0a4'; g.fillRect(-12, -9, 24, 18) }
    if (z > 3) {
      g.globalAlpha = cl((z - 3) / 3); fields.forEach(([x, y, q]) => { g.fillStyle = q < .4 ? '#a8b866' : q < .7 ? '#d8bd68' : '#8ea85a'; g.fillRect(x, y, 11.6, 11.6); g.strokeStyle = '#0001'; g.lineWidth = .5; for (let i = 1; i < 6; i++) { g.beginPath(); g.moveTo(x + i * 2, y); g.lineTo(x + i * 2, y + 11.6); g.stroke() } });
      g.fillStyle = '#fbf3dc'; for (let i = -7; i <= 7; i++) g.fillRect(i * 13 - .9, -78, 1.8, 156); for (let i = -5; i <= 5; i++) g.fillRect(-100, i * 13 - .9, 200, 1.8);
      g.strokeStyle = '#2f7fae'; g.lineWidth = 9; g.beginPath(); g.moveTo(-34, -80); g.bezierCurveTo(-30, -40, -34, 10, -31, 80); g.stroke(); g.strokeStyle = '#5fb0c4'; g.lineWidth = 1; g.stroke();
      g.fillStyle = '#8fb35c'; g.fillRect(-11.6, -11.6, 10.2, 10.2); g.fillRect(-11.9, -8.500, 24, 17);
      g.fillStyle = '#20304a4d'; houses.forEach(([x, y, w, h, d]) => poly([[x + w, y], [x + w + d, y + d], [x + w + d, y + h + d], [x + d, y + h + d], [x, y + h]], '#20304a4d'));
      houses.forEach(([x, y, w, h, d, q]) => { const o = d * .35, [a, b] = roofs[q]; poly([[x, y + h], [x + w, y + h], [x + w, y + h + o], [x, y + h + o]], '#6d5a4a'); g.fillStyle = a; g.fillRect(x, y, w, h / 2); g.fillStyle = b; g.fillRect(x, y + h / 2, w, h / 2); g.fillStyle = '#fff5'; g.fillRect(x, y + h / 2 - .12, w, .24) });
      trees.forEach(([x, y, q]) => { g.fillStyle = '#20304a44'; g.beginPath(); g.arc(x + q * .6, y + q * .6, q, 0, 7); g.fill(); g.fillStyle = '#4c8a4c'; g.beginPath(); g.arc(x, y, q, 0, 7); g.fill(); g.fillStyle = '#7fb365'; g.beginPath(); g.arc(x - q * .25, y - q * .3, q * .55, 0, 7); g.fill() }); g.globalAlpha = 1;
    }
    if (z > 11) {
      g.globalAlpha = cl((z - 11) / 14); g.fillStyle = '#86ad55'; g.fillRect(-11, -8, 22, 16); for (let i = -11; i < 11; i += 2) { g.fillStyle = '#92b95e'; g.fillRect(i, -8, 1, 16) }
      g.lineWidth = .035; g.lineCap = 'round'; tufts.forEach(([x, y, q]) => { g.strokeStyle = q > .5 ? '#5f8a3b' : '#b5d17c'; g.beginPath(); g.moveTo(x - .08, y - .16); g.lineTo(x, y); g.lineTo(x + .09, y - .15); g.stroke() });
      // the laptop, flat open on the grass
      const rr = (x, y, w, h, r, f) => { g.fillStyle = f; g.beginPath(); g.roundRect(x, y, w, h, r); g.fill() };
      rr(-2.500, -1.95, 5.500, 4.500, .2, '#20331a66'); rr(-2.750, -2.2, 5.500, 2.700, .18, '#cfd6da'); rr(-2.620, -2.08, 5.240, 2.460, .08, '#0e1218'); g.drawImage(scr, 0, 0, 1500, 640, -2.500, -1.96, 5, 2.2);
      rr(-2.750, .5, 5.500, 1.8, .18, '#e4e9eb'); rr(-2.750, .46, 5.500, .1, .02, '#8c979d'); for (let y = 0; y < 4; y++) for (let x = 0; x < 13; x++) rr(-2.400 + x * .372, .68 + y * .2, .32, .16, .03, '#2a333b'); rr(-.75, 1.560, 1.5, .62, .05, '#c9d1d5'); g.globalAlpha = 1;
    }
    const two = t > 2.45, px = two ? 640 : cx - 64, on = t < 2.05 || two, q = k(t, two ? 2.65 : .85, .25), py = two ? 296 : cy - 74, s = two ? 1 : mix(.42, 1, e(.12, .85)); 
    const go = io(t, 2, .6), X = mix(cx - 64, 636, go), Yy = mix(cy - 74, 292, go); pin.style.transform = `translate(${X}px,${Yy}px) scale(${s})`;
    tb.textContent = two ? '1 place' : '40 tabs'; const ty = two ? 236 : 40, tx = 38; tag.style.transform = `translate(${tx}px,${ty + (1 - q) * -30}px) rotate(${-4 + 5 * Math.sin(t * 12) * (1 - cl((t - (two ? 2.65 : .85)) / .5))}deg)`; const vis = two ? t > 2.65 : t > .85 && t < 2; show(tag, vis ? q : 0); show(str, vis ? q : 0);
    sp.setAttribute('d', two ? `M350 286Q480 262 640 340` : `M335 92Q430 90 ${cx} ${cy - 66}`);
  };
};
