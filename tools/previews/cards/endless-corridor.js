// best 2.75
PREVIEWS['endless-corridor'] = () => {
  // A dark hall, traced ray by ray: real blocks built from 1, 4, 12 and 40 tabs, a polished floor, one lamp that walks with the camera.
  const cv = document.createElement('canvas'); cv.width = 800; cv.height = 450; cv.style.cssText = 'position:absolute;inset:0;width:800px;height:450px'; S.append(cv); const g = cv.getContext('2d'), im = g.createImageData(800, 450), TW = 120, TH = 80;
  const C = ['#ff6b4a', '#ffc12e', '#35c48b', '#4a96ff', '#b77bff', '#ff8fc0', '#36c5d6'];
  const tex = (nx, ny, id) => { let c = document.createElement('canvas'); c.width = nx * TW; c.height = ny * TH; let q = c.getContext('2d'); q.fillStyle = '#0c0d11'; q.fillRect(0, 0, c.width, c.height);
    for (let j = 0; j < ny; j++) for (let i = 0; i < nx; i++) { const x = i * TW, y = j * TH, n = i * 3 + j * 5 + id, col = C[n % 7]; q.fillStyle = '#fbf8f1'; q.beginPath(); q.roundRect(x + 5, y + 5, TW - 10, TH - 10, 7); q.fill(); q.fillStyle = col; q.beginPath(); q.roundRect(x + 5, y + 5, TW - 10, 19, [7, 7, 0, 0]); q.fill(); q.fillStyle = '#ffffffd0'; q.fillRect(x + 13, y + 11, 34, 13); if (n % 3) { q.fillStyle = col; q.globalAlpha = .55; q.fillRect(x + 14, y + 33, 40, 33); q.globalAlpha = 1; q.fillStyle = '#c9c4b8'; [34, 46, 58].forEach((v, k0) => q.fillRect(x + 62, y + v, [42, 34, 40][k0], 7)) } else { q.fillStyle = col; q.globalAlpha = .55; q.fillRect(x + 14, y + 33, 92, 20); q.globalAlpha = 1; q.fillStyle = '#c9c4b8'; q.fillRect(x + 14, y + 60, 70, 7) } }
    return [1, 2, 4, 8].map(f => { const w = c.width / f, h = c.height / f, e = document.createElement('canvas'); e.width = w; e.height = h; const z = e.getContext('2d'); z.imageSmoothingQuality = 'high'; z.drawImage(c, 0, 0, w, h); return { w, h, d: z.getImageData(0, 0, w, h).data } }) };
  const B = [[0, 1, 1], [2.9, 2, 2], [7.6, 4, 3], [15.4, 8, 5]].map(([x, nx, ny], i) => ({ x0: x, x1: x + nx * 1.5, y1: ny, z0: 0, z1: 1.2 + i * .5, T: tex(nx, ny, i * 2 + 3) }));
  let hu = 0, hv = 0, face = 0, who = null;
  const cast = (ox, oy, oz, dx, dy, dz) => { let T = 1e4; who = null; for (const b of B) { const ax = (b.x0 - ox) / dx, bx = (b.x1 - ox) / dx, ay = -oy / dy, by = (b.y1 - oy) / dy, az = (b.z0 - oz) / dz, bz = (b.z1 - oz) / dz, x = Math.min(ax, bx), y = Math.min(ay, by), z = Math.min(az, bz), n = Math.max(x, y, z); if (n > .001 && n < T && n < Math.min(Math.max(ax, bx), Math.max(ay, by), Math.max(az, bz))) { T = n; who = b; face = n === z ? 0 : n === x ? 1 : 2 } } return T };
  const col = [0, 0, 0], shade = (x, y, z, T, lx, lw) => { // colour of the block that was hit
    const b = who, near = Math.exp(-(((x - lx) / lw) ** 2)), l = .17 + .95 * near * (.72 + .28 * cl(y / b.y1 + .2));
    if (face === 0) { const m = b.T[T > 21 ? 3 : T > 11 ? 2 : T > 5.5 ? 1 : 0], i = (Math.min(m.h - 1, (1 - y / b.y1) * m.h | 0) * m.w + Math.min(m.w - 1, (x - b.x0) / (b.x1 - b.x0) * m.w | 0)) * 4; col[0] = m.d[i] * l; col[1] = m.d[i + 1] * l * .97; col[2] = m.d[i + 2] * l * .9 }
    else { const e = face === 2 ? .5 : .24, seam = Math.abs(y - Math.round(y)) < .025 && face === 1 ? .5 : 1; col[0] = 150 * l * e * seam; col[1] = 146 * l * e * seam; col[2] = 150 * l * e * seam } };
  const m = me(S, 'left:0;top:0;width:200px;transform-origin:0 0'), card = n => add(`background:#f3ecdc;color:#17171a;padding:8px 24px 18px;border-radius:5px;white-space:nowrap;${H}transform-origin:50% 100%`, n);
  const one = card('<span style="font-size:130px">1</span><span style="font-size:66px;margin-left:12px">tab</span>'), forty = card('<span style="font-size:130px">40</span><span style="font-size:66px;margin-left:12px">tabs</span>'); one.style.right = '44px'; one.style.top = '236px'; forty.style.left = '214px'; forty.style.top = '296px';
  // stops: second, travel time, camera x y z, turn, where the lamp is, how wide it shines
  const V = [[0, 0, .25, .95, -2.9, .1, .4, 2], [.55, .5, 4.6, 1.3, -4.6, -.16, 4.4, 2.6], [1.1, .5, 11.6, 1.8, -6.2, -.3, 10.6, 4], [1.65, .75, 28.4, 2.3, -9.4, -.76, 22.5, 8]];
  return t => {
    const v = V[0].slice(2); V.slice(1).forEach(w => { const q = io(t, w[0], w[1]); v.forEach((a, i) => v[i] = mix(a, w[i + 2], q)) }); const [cx, cy, cz, yaw, lx, lw] = v, F = 520, HY = 236, s = Math.sin(yaw), c = Math.cos(yaw), d = im.data;
    for (let j = 0, p = 0; j < 450; j++) for (let i = 0; i < 800; i++, p += 4) {
      const vx = (i - 399.5) / F, vy = (HY - j) / F, l = 1 / Math.sqrt(vx * vx + vy * vy + 1), dx = (vx * c + s) * l || 1e-6, dy = vy * l || 1e-6, dz = (c - vx * s) * l || 1e-6, fl = dy < 0 ? -cy / dy : 1e4; let T = cast(cx, cy, cz, dx, dy, dz), R = 5, G = 5, K = 8;
      if (T < fl) { shade(cx + dx * T, cy + dy * T, cz + dz * T, T, lx, lw); [R, G, K] = col } else if (fl < 200) {
        const x = cx + dx * fl, z = cz + dz * fl, pool = Math.exp(-(((x - lx) / lw) ** 2) - ((z + 1.2) / (lw * .62)) ** 2), gap = Math.min(Math.abs(x / 3 - Math.round(x / 3)), Math.abs(z / 3 - Math.round(z / 3))) * 3 < .012 + fl * .001 ? .7 : 1; R = 6 + 62 * pool * gap; G = 6 + 56 * pool * gap; K = 9 + 50 * pool * gap;
        T = cast(x, .001, z, dx, -dy, dz); if (T < 1e4) { const y = -dy * T, a = .42 * Math.exp(-y * .5), o = 1 - .55 * Math.exp(-T * 3); shade(x + dx * T, y, z + dz * T, T + fl, lx, lw); R = R * o + col[0] * a; G = G * o + col[1] * a; K = K * o + col[2] * a } }
      d[p] = R; d[p + 1] = G; d[p + 2] = K; d[p + 3] = 255
    }
    g.putImageData(im, 0, 0);
    const a = -.78 - cx, b = -.1 - cz, D = a * s + b * c, px = 400 + (a * c - b * s) / D * F, py = HY + cy / D * F, W = 1.35 * F / D; m.style.transform = `translate(${px - W / 2}px,${py - W * .98}px) scale(${W / 200})`; m.style.filter = `brightness(${mix(.5, 1.05, Math.exp(-(((-.8 - lx) / lw) ** 2) * .6))})`; show(m, D > .3 ? 1 : 0);
    pop(one, t, .06, .25, 40, 'perspective(700px) rotateX(10deg) rotate(-2deg)'); one.style.opacity *= 1 - k(t, .5, .2); pop(forty, t, 2.2, .3, 50, 'perspective(700px) rotateX(10deg) rotate(-2deg)');
  };
};
