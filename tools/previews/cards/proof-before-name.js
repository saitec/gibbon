// best 1.0
// Something under a cloth is doing the work. A mess goes in, a neat pile comes out. The name comes last.
PREVIEWS['proof-before-name'] = () => {
  const c = document.createElement('canvas'); c.width = 1600; c.height = 900; c.style.cssText = 'position:absolute;inset:0;width:800px;height:450px'; S.append(c); const g = c.getContext('2d'), C = ['#e8785a', '#f0b04a', '#7fc0b4', '#e9dcc0'];
  const N = shot('background:radial-gradient(circle at 50% 60%,#0f4a50,#04181c 72%)'), n = add(`left:0;right:0;top:152px;${H}font-size:142px;color:#ffc873`, 'One place', N); n.className = 'c';
  const A = (x, y, r, col, a) => { const q = g.createRadialGradient(x, y, 0, x, y, r); q.addColorStop(0, col + a); q.addColorStop(1, col + '00'); g.fillStyle = q; g.fillRect(x - r, y - r, r * 2, r * 2) };
  const tab = (x, y, s, r, col, lit = 1) => { g.save(); g.translate(x, y); g.rotate(r); g.scale(s, s); g.fillStyle = '#04181c66'; g.beginPath(); g.roundRect(-34, -22, 74, 54, 6); g.fill(); g.fillStyle = '#fff3da'; g.beginPath(); g.roundRect(-37, -27, 74, 54, 6); g.fill(); g.fillStyle = col; g.beginPath(); g.roundRect(-37, -27, 74, 16, [6, 6, 0, 0]); g.fill(); g.fillStyle = '#17393d55'; g.fillRect(-27, -2, 50, 6); g.fillRect(-27, 9, 34, 6); g.fillStyle = `rgba(6,40,48,${1 - lit})`; g.beginPath(); g.roundRect(-37, -27, 74, 54, 6); g.fill(); g.restore() };
  const sky = d => { const q = g.createLinearGradient(0, 0, 0, 340); q.addColorStop(0, d ? '#062a31' : '#0c4a52'); q.addColorStop(1, d ? '#0d4a4f' : '#2f8b87'); g.fillStyle = q; g.fillRect(-200, -200, 1200, 560); const f = g.createLinearGradient(0, 330, 0, 450); f.addColorStop(0, d ? '#0a3238' : '#17565a'); f.addColorStop(1, '#052226'); g.fillStyle = f; g.fillRect(-200, 330, 1200, 320);
    [[60, 150], [150, 96], [676, 120], [752, 178], [610, 70]].forEach(([x, y], i) => { A(x, y, 62, '#ffb347', d ? '60' : '3a'); g.fillStyle = d ? '#ffc873' : '#f4c98a'; g.beginPath(); g.arc(x, y, 13, 0, 7); g.fill() }) };
  // the cloth: a big soft shape with folds
  const cloth = (t, d) => {
    const b = Math.sin(t * 16) * 2.2, hem = x => 372 + Math.sin(x * .062) * 9 + Math.sin(x * .021 + 1) * 5 + b, top = u => u;
    A(400, 384, 330, '#ffa53a', d ? 'd0' : 'a0'); g.fillStyle = '#ffd27a'; g.beginPath(); g.ellipse(400, 380, 176, 15, 0, 0, 7); g.fill();
    const path = () => { g.beginPath(); g.moveTo(204, hem(204)); g.bezierCurveTo(226, 300, 232, 190, 248, 118 + b); g.bezierCurveTo(256, 70 + b, 300, 62 + b, 340, 66 + b); g.bezierCurveTo(380, 78 + b, 430, 74 + b, 470, 60 + b); g.bezierCurveTo(524, 54 + b, 552, 80 + b, 556, 124 + b); g.bezierCurveTo(566, 200, 578, 300, 600, hem(600)); for (let x = 600; x >= 204; x -= 6) g.lineTo(x, hem(x)); g.closePath() };
    path(); const q = g.createLinearGradient(210, 0, 600, 0); q.addColorStop(0, '#0d4d53'); q.addColorStop(.3, '#2c9a95'); q.addColorStop(.55, '#1f7f7e'); q.addColorStop(1, '#083a41'); g.fillStyle = q; g.fill(); g.save(); path(); g.clip();
    g.filter = 'blur(5px)'; [[272, 216, 26], [318, 290, 20], [366, 356, 30], [420, 424, 18], [468, 492, 28], [520, 560, 22]].forEach(([x, x2, w], i) => { g.lineWidth = w; g.strokeStyle = '#04292f8c'; g.beginPath(); g.moveTo(x, 104 + (i % 3) * 34); g.quadraticCurveTo(x + (i - 2.5) * 3, 240, x2 + 6, 390); g.stroke(); g.lineWidth = w * .5; g.strokeStyle = '#8fe0d255'; g.beginPath(); g.moveTo(x + w * .8, 110 + (i % 3) * 34); g.quadraticCurveTo(x + w * .8 + (i - 2.5) * 3, 240, x2 + 6 + w * .9, 390); g.stroke() });
    g.lineWidth = 16; g.strokeStyle = '#a8ece055'; g.beginPath(); g.moveTo(262, 104 + b); g.bezierCurveTo(280, 78 + b, 400, 100 + b, 540, 78 + b); g.stroke(); g.filter = 'none';
    const h = g.createLinearGradient(0, 300, 0, 384); h.addColorStop(0, '#ffa53a00'); h.addColorStop(1, '#ffb04acc'); g.fillStyle = h; g.fillRect(190, 290, 430, 100); g.restore();
    // a tag with nothing on it
    g.strokeStyle = '#ffd89a'; g.lineWidth = 3; g.beginPath(); g.moveTo(404, 88 + b); g.lineTo(404, 140 + b); g.stroke(); g.save(); g.translate(404, 136 + b); g.rotate(Math.sin(t * 5) * .1); g.fillStyle = '#04292f66'; g.beginPath(); g.roundRect(-70, 7, 148, 92, 12); g.fill(); g.fillStyle = '#fff0d0'; g.beginPath(); g.roundRect(-74, 0, 148, 92, 12); g.fill(); g.fillStyle = '#0d4d53'; g.beginPath(); g.arc(0, 13, 6, 0, 7); g.fill(); g.font = '800 72px Outfit'; g.textAlign = 'center'; g.fillText('?', 0, 80); g.restore();
  };
  const pile = (x, y, n, s) => { for (let i = 0; i < n; i++) { const Y = y - i * 13 * s; g.fillStyle = '#04181c55'; g.beginPath(); g.roundRect(x + 5, Y + 3, 128 * s, 12 * s, 3); g.fill(); g.fillStyle = '#fff3da'; g.beginPath(); g.roundRect(x, Y, 128 * s, 11.5 * s, 3); g.fill(); g.fillStyle = C[i % 4]; g.fillRect(x, Y + 1, 26 * s, 9.5 * s); g.fillStyle = '#c9843a55'; g.fillRect(x, Y + 8 * s, 128 * s, 3.5 * s) } };
  return t => {
    show(N, t > 2.3 ? 1 : 0); show(n, k(t, 2.4, .45)); if (t > 2.3) return;
    const d = t > 1.22; g.setTransform(2, 0, 0, 2, 0, 0);
    if (t < 1.22 || (t >= 1.22 && t < 1.8)) {
      const close = t > 1.22; g.save(); if (close) { const z = 2.25 + .2 * (t - 1.22); g.translate(400, 225); g.scale(z, z); g.translate(-606, -318) } else { const z = 1 + .03 * t; g.translate(400, 225); g.scale(z, z); g.translate(-400, -225) }
      sky(d); pile(626, 392, Math.floor(3 + t * 9), 1);
      for (let i = 0; i < 16; i++) { const u = ((t * .85 + i / 16) % 1), e = u * u, x = mix(-60 + (i * 53) % 130, 262, e), y = mix(40 + (i * 97) % 330, 376, e) - Math.sin(u * 3.14) * 40; tab(x, y, mix(1.25, .5, e), Math.sin(i * 7) * 1.1 * (1 - e) + t, C[i % 4], mix(.75, 1, u)) }
      cloth(t, d); const u = (t * 3) % 1; if (u < .8) { g.fillStyle = '#fff3da'; g.beginPath(); g.roundRect(mix(520, 626, k(u, 0, .5)), 388, 128, 11.5, 3); g.fill() }
      g.restore();
    } else if (t < 2.16) {
      // a clue: one corner, as the cloth slides off
      const u = (t - 1.8) / .36; g.fillStyle = '#020d10'; g.fillRect(0, 0, 800, 450); A(620, 420, 520, '#ffa53a', '70');
      const q = g.createLinearGradient(200, 120, 700, 450); q.addColorStop(0, '#ffe2ae'); q.addColorStop(.12, '#d9822b'); q.addColorStop(.6, '#5a2c10'); q.addColorStop(1, '#1c0d06'); g.fillStyle = q; g.beginPath(); g.roundRect(170, 110, 900, 700, 90); g.fill(); g.lineWidth = 9; g.strokeStyle = '#fff0cf'; g.beginPath(); g.moveTo(170, 330 - u * 60); g.lineTo(170, 200); g.arcTo(170, 110, 260, 110, 90); g.lineTo(380 + u * 260, 110); g.stroke();
      g.fillStyle = '#0d4d53'; g.beginPath(); g.moveTo(900, -20); g.lineTo(430 + u * 160, -20); g.bezierCurveTo(560 + u * 160, 120, 500 + u * 160, 260, 680 + u * 160, 470); g.lineTo(900, 470); g.fill(); g.lineWidth = 16; g.strokeStyle = '#2c9a95'; g.stroke();
    } else { g.fillStyle = '#020d10'; g.fillRect(0, 0, 800, 450) }
  };
};
