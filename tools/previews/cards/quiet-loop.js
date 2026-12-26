// best 1.17
// About 200 little tiles and one rule: a slow wave turns each one over. Dots on one side, him on the other.
PREVIEWS['quiet-loop'] = () => {
  const T = 40, NX = 20, NY = 12, OY = -15, mk = (w, h) => Object.assign(document.createElement('canvas'), { width: w, height: h });
  const c = mk(1600, 900); c.style.cssText = 'position:absolute;inset:0;width:800px;height:450px'; S.append(c); const g = c.getContext('2d');
  const m = me(S, 'left:0;top:0;width:10px;opacity:0'); let art = null, lum = [];
  const paint = () => {
    art = mk(1600, 960); const q = art.getContext('2d'), bg = q.createRadialGradient(800, 420, 60, 800, 420, 900); bg.addColorStop(0, '#8a8a8a'); bg.addColorStop(1, '#3c3c3c'); q.fillStyle = bg; q.fillRect(0, 0, 1600, 960); q.drawImage(m, 270, 44, 1060, 1074);
    const d = q.getImageData(0, 0, 1600, 960), p = d.data, R = [[0, 18, 8, 4], [.16, 58, 20, 6], [.42, 205, 74, 12], [.68, 255, 142, 40], [1, 255, 232, 190]];
    for (let i = 0; i < p.length; i += 4) { let v = (p[i] * .4 + p[i + 1] * .45 + p[i + 2] * .15) / 255; v = Math.min(1, v * 1.12); let n = 1; while (n < 4 && v > R[n][0]) n++; const a = R[n - 1], b = R[n], f = (v - a[0]) / (b[0] - a[0]); for (let j = 0; j < 3; j++) p[i + j] = a[j + 1] + (b[j + 1] - a[j + 1]) * f; p[i + 3] = 255; }
    q.putImageData(d, 0, 0); const s = mk(NX, NY), z = s.getContext('2d'); z.imageSmoothingQuality = 'high'; z.fillStyle = '#000'; z.fillRect(0, 0, NX, NY); z.drawImage(m, 270 / 80, 44 / 80, 1060 / 80, 1074 / 80); const e = z.getImageData(0, 0, NX, NY).data; for (let i = 0; i < NX * NY; i++) lum[i] = (e[i * 4] + e[i * 4 + 1]) / 510;
  };
  return t => {
    if (!art) paint();
    g.setTransform(2, 0, 0, 2, 0, 0); g.fillStyle = '#120603'; g.fillRect(0, 0, 800, 450);
    for (let y = 0; y < NY; y++) for (let x = 0; x < NX; x++) {
      const at = (x + (NY - y) * .55) / (NX + NY * .55) * 1.05, v = io(t, .1 + at, .5) - io(t, 1.75 + at * .85, .5), back = v > .5, w = Math.abs(Math.cos(v * Math.PI)), hot = Math.sin(v * Math.PI) ** 2, X = x * T + T / 2, Y = OY + y * T + T / 2, h = T - 2 + hot * 5, W = Math.max(2.5, (T - 2) * w);
      if (back) { g.drawImage(art, x * 80 + 1, y * 80 + 1, 78, 78, X - W / 2, Y - h / 2, W, h) }
      else { g.fillStyle = '#2a0f06'; g.beginPath(); g.roundRect(X - W / 2, Y - h / 2, W, h, 4); g.fill(); const r = 2.5 + Math.min(1, lum[y * NX + x] * 1.3) * 15; g.fillStyle = '#ff7a1c'; g.beginPath(); g.ellipse(X, Y, r * w, r, 0, 0, 7); g.fill() }
      if (hot > .02) { g.fillStyle = `rgba(255,${190 + 40 * hot | 0},${110 + 80 * hot | 0},${hot * .92})`; g.beginPath(); g.roundRect(X - W / 2, Y - h / 2, W, h, 3); g.fill() }
    }
    const b = g.createRadialGradient(400, 215, 200, 400, 225, 480); b.addColorStop(0, '#12060300'); b.addColorStop(1, '#120603b0'); g.fillStyle = b; g.fillRect(0, 0, 800, 450);
  };
};
