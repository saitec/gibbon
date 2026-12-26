// best 2.95
PREVIEWS['size-ladder'] = () => {
  // One tab is one unit tall. Every stack is exactly as many units tall as it has tabs.
  const bg = shot('background:radial-gradient(circle at 68% 40%,#3a3c46,#1d1e24 78%)'), cv = document.createElement('canvas'); cv.width = 1600; cv.height = 900; cv.style.cssText = 'position:absolute;inset:0;width:800px;height:450px'; S.append(cv);
  const g = cv.getContext('2d'), m = me(S, 'left:-14px;top:252px;width:146px;filter:drop-shadow(0 3px 5px #0008)'), C = ['#ff7a59', '#ffc83d', '#4cc38a', '#5aa2ff', '#c98bff', '#f4f1ea'], FLOOR = 392;
  const items = [[1, 0], [4, 17], [12, 34], [40, 52]], W = 13.5;
  const big = add(`right:262px;top:20px;${H}font-size:190px;color:#fff;text-align:right`, '40'), sm = add(`right:268px;top:192px;${H}font-size:62px;color:#fff`, 'tabs');
  const jit = i => (Math.sin(i * 12.9898) * 43758.5453 % 1) * .9;
  // the view: [seconds, scale, world x that sits at screen 180]
  const V = [[0, 25, -.4], [.62, 15.5, 5.6], [1.15, 12.5, 21], [1.7, 17, 45.5], [2.12, 8.6, -3.6]], D = [0, .42, .42, .45, .5];
  return t => {
    let s = V[0][1], x0 = V[0][2]; for (let i = 1; i < V.length; i++) { const q = io(t, V[i][0], D[i]); s = Math.exp(mix(Math.log(s), Math.log(V[i][1]), q)); x0 = mix(x0, V[i][2], q) }
    const now = t < .75 ? 0 : t < 1.3 ? 1 : t < 1.85 ? 2 : 3;
    g.setTransform(2, 0, 0, 2, 0, 0); g.clearRect(0, 0, 800, 450);
    g.fillStyle = '#121318'; g.fillRect(0, FLOOR, 800, 60); g.fillStyle = '#ffffff55'; g.fillRect(0, FLOOR, 800, 3);
    items.forEach(([n, x], k0) => {
      const X = 160 + (x - x0) * s, w = W * s, lit = k0 === now ? 1 : .4; if (X > 900 || X + w < -100) return;
      g.globalAlpha = .55; const sh = g.createRadialGradient(0, 0, 0, 0, 0, 1); sh.addColorStop(0, '#000'); sh.addColorStop(1, '#0000'); g.save(); g.translate(X + w * .55, FLOOR + 7); g.scale(w * .75, 13); g.fillStyle = sh; g.fillRect(-1, -1, 2, 2); g.restore(); g.globalAlpha = 1;
      for (let i = 0; i < n; i++) {
        const y = FLOOR - (i + 1) * s, x1 = X + (n > 1 ? jit(i + n) * s : 0), r = s * .28, d = s * .62;
        g.filter = lit < 1 ? 'brightness(.58) saturate(.8)' : 'none';
        g.fillStyle = '#0000'; g.fillStyle = C[(i * 7 + (n === 1 ? 0 : 1)) % 6]; g.beginPath(); g.roundRect(x1, y + s * .04, w, s * .94, r); g.fill();
        g.fillStyle = '#ffffff66'; g.fillRect(x1 + r, y + s * .04, w - 2 * r, Math.max(1, s * .13)); g.fillStyle = '#00000038'; g.fillRect(x1 + r * .5, y + s * .74, w - r, s * .24);
        g.fillStyle = '#0000002e'; g.fillRect(x1 + w * .8, y + s * .04, w * .2 - r * .5, s * .94);
        g.fillStyle = '#17181dcc'; g.beginPath(); g.arc(x1 + s * .9, y + s * .5, s * .22, 0, 7); g.fill(); g.fillRect(x1 + s * 1.5, y + s * .42, s * (3 + 3 * Math.abs(jit(i + 3))), s * .17);
        g.strokeStyle = '#17181dcc'; g.lineWidth = s * .12; const cx = x1 + w - s * .9, e = s * .17; g.beginPath(); g.moveTo(cx - e, y + s * .5 - e); g.lineTo(cx + e, y + s * .5 + e); g.moveTo(cx + e, y + s * .5 - e); g.lineTo(cx - e, y + s * .5 + e); g.stroke()
      }
      g.filter = 'none';
      const at = [.12, 9, 9, 2.45][k0], q = k(t, at, .35);
      if (k0 === now && t > at) { const bx = X - 22, h = n * s * q; g.strokeStyle = '#ff8a2b'; g.lineWidth = 6; g.beginPath(); g.moveTo(bx - 11, FLOOR - 2); g.lineTo(bx + 11, FLOOR - 2); g.moveTo(bx, FLOOR - 2); g.lineTo(bx, FLOOR - h); g.moveTo(bx - 11, FLOOR - h); g.lineTo(bx + 11, FLOOR - h); g.stroke() }
    });
    const last = t > 2; big.textContent = last ? '40' : '1'; sm.textContent = last ? 'tabs' : 'tab'; const v = last ? 1 : 1 - k(t, .55, .15); pop(big, t, last ? 2.35 : .12, .3, 30); pop(sm, t, last ? 2.45 : .2); if (!last) { big.style.opacity *= v; sm.style.opacity *= v }
    m.style.transform = nod(t);
  };
};
