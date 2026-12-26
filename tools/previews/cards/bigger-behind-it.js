// best 2.1
PREVIEWS['bigger-behind-it'] = () => {
  // Every body is a real ball, lit per pixel. One line, one camera that only backs away.
  add('inset:0;background:#030409');
  const N = 420, hash = (x, y, z) => { const s = Math.sin(x * 127.1 + y * 311.7 + z * 74.7) * 43758.5453; return s - Math.floor(s) };
  const noise = (x, y, z) => { const a = Math.floor(x), b = Math.floor(y), c = Math.floor(z), f = v => v * v * (3 - 2 * v), u = f(x - a), v = f(y - b), w = f(z - c), L = (p, q, r) => p + (q - p) * r; return L(L(L(hash(a, b, c), hash(a + 1, b, c), u), L(hash(a, b + 1, c), hash(a + 1, b + 1, c), u), v), L(L(hash(a, b, c + 1), hash(a + 1, b, c + 1), u), L(hash(a, b + 1, c + 1), hash(a + 1, b + 1, c + 1), u), v), w) };
  const fbm = (x, y, z, o = 5) => { let s = 0, a = .5; for (let i = 0; i < o; i++) { s += a * noise(x, y, z); x *= 2.03; y *= 2.03; z *= 2.03; a *= .5 } return s };
  const ball = fn => { const c = document.createElement('canvas'); c.width = c.height = N; const g = c.getContext('2d'), d = g.createImageData(N, N); for (let j = 0; j < N; j++) for (let i = 0; i < N; i++) { const x = (i + .5) / N * 2 - 1, y = 1 - (j + .5) / N * 2, r = Math.hypot(x, y); if (r > 1) continue; const z = Math.sqrt(1 - r * r), o = fn(x, y, z), p = (j * N + i) * 4; d.data[p] = o[0]; d.data[p + 1] = o[1]; d.data[p + 2] = o[2]; d.data[p + 3] = 255 * cl((1 - r) * N / 3) } g.putImageData(d, 0, 0); return c };
  const pits = [...Array(26)].map((_, i) => { const a = i * 2.4, z = 1 - 1.5 * (i + .5) / 26, r = Math.sqrt(1 - z * z); return [r * Math.cos(a), r * Math.sin(a), z, .09 + .2 * hash(i, 2, 3)] });
  const high = (x, y, z) => { let h = fbm(x * 2.6 + 5, y * 2.6, z * 2.6) * .5; for (const [a, b, c, R] of pits) { const d = Math.hypot(x - a, y - b, z - c) / R; if (d < 1.25) h += d < 1 ? (d * d - .75) * R * .8 : (1.25 - d) * R * .8 } return h };
  const stone = (lx, ly, lz, tint, amb) => ball((x, y, z) => { const e = .012, h = high(x, y, z), nx = x - (high(x + e, y, z) - h) / e * .55, ny = y - (high(x, y + e, z) - h) / e * .55, l = Math.hypot(nx, ny, z), d = cl((nx * lx + ny * ly + z * lz) / l), a = .55 + h * .9; return tint.map((c, i) => c * a * d + amb[i] * a) });
  const cool = stone(-.62, .6, .5, [215, 212, 205], [10, 12, 20]), warm = stone(.86, .25, .44, [330, 165, 70], [26, 14, 14]);
  const sun = ball((x, y, z) => { const w = fbm(x * 3, y * 3, z * 3, 4), n = fbm(x * 7 + w * 3, y * 7, z * 7 + w * 2, 5), v = Math.pow(cl(n * 1.75 - .28), 1.5), l = .5 + .5 * z; return [255 * (.75 + .5 * v) * (.65 + .35 * l), (70 + 190 * v) * (.45 + .7 * l), (8 + 120 * v * v) * l] });
  const dark = ball((x, y, z) => { const r = Math.pow(1 - z, 5) * cl(-x * 1.3 + y * .3 + .1), n = .8 + .4 * fbm(x * 3, y * 9, z * 3, 3); return [4 + 420 * r * n, 4 + 190 * r * n, 8 + 90 * r * n] });
  const cv = document.createElement('canvas'); cv.width = 1600; cv.height = 900; cv.style.cssText = 'position:absolute;inset:0;width:800px;height:450px'; S.append(cv); const g = cv.getContext('2d'), LINE = 388;
  const plate = add('left:0;top:0;width:200px;height:200px;border-radius:50%;overflow:hidden;border:8px solid #e9e4d8;transform-origin:0 0'), rm = room(plate, 'width:480px;height:270px;left:-148px;top:-18px'), one = add(`left:34px;top:30px;${H}font-size:96px;color:#fff`, 'One<br>tab'), forty = add(`left:34px;top:30px;${H}font-size:94px;color:#fff`, 'Forty<br>tabs'), veil = shot('background:#030409');
  const V = [[128, 520], [27, 92], [23.5, 62], [5.2, 34]], T = [0, .62, 1.3, 2.55], D = [0, .55, .6, .65], B = [[cool, 3.3, 5.1], [sun, 12.6, 22.4], [dark, 95, 96]];
  return t => {
    let s = Math.log(V[0][0]), x0 = V[0][1]; for (let i = 1; i < 4; i++) { const q = io(t, T[i], D[i]); s = mix(s, Math.log(V[i][0]), q); x0 = mix(x0, V[i][1], q) } s = Math.exp(s) * (1 - .012 * (t % 1));
    g.setTransform(2, 0, 0, 2, 0, 0); g.fillStyle = '#030409'; g.fillRect(0, 0, 800, 450);
    g.fillStyle = '#cfd8ff'; for (let i = 0; i < 60; i++) { g.globalAlpha = .25 + .6 * hash(i, 1, 1); const r = .8 + hash(i, 4, 4); g.fillRect(hash(i, 2, 2) * 800, hash(i, 3, 3) * 370, r, r) } g.globalAlpha = 1;
    const heat = io(t, 1.2, .55) * (1 - io(t, 2.7, .4)); B[1][2] = 22.4 + 26 * (1 - io(t, 1.3, .6)); B[2][2] = 96 + 130 * (1 - io(t, 2.5, .6));
    const sx = x0 + B[1][2] * s, sr = B[1][1] * s, sy = LINE - sr; g.globalCompositeOperation = 'lighter'; const gl = g.createRadialGradient(sx, sy, sr * .9, sx, sy, sr * 1.9); gl.addColorStop(0, '#ff7a1ecc'); gl.addColorStop(.25, '#e2480f55'); gl.addColorStop(1, '#0000'); g.fillStyle = gl; g.globalAlpha = io(t, 1.05, .4); g.fillRect(0, 0, 800, LINE); g.globalAlpha = 1; g.globalCompositeOperation = 'source-over';
    const draw = (c, x, r, a) => { g.globalAlpha = a; g.drawImage(c, x - r, LINE - 2 * r, 2 * r, 2 * r) };
    const all = () => B.forEach(([c, r, x], i) => { const X = x0 + x * s, R = r * s; if (X - R > 820) return; draw(c, X, R, 1); if (!i && heat) draw(warm, X, R, heat) });
    g.save(); g.beginPath(); g.rect(0, LINE, 800, 70); g.clip(); g.translate(0, 2 * LINE); g.scale(1, -1); all(); g.globalAlpha = 1; g.restore(); const fl = g.createLinearGradient(0, LINE, 0, 450); fl.addColorStop(0, '#030409a8'); fl.addColorStop(1, '#030409f8'); g.fillStyle = fl; g.fillRect(0, LINE, 800, 70);
    g.save(); g.beginPath(); g.rect(0, 0, 800, LINE); g.clip(); all(); g.globalAlpha = 1; g.restore(); g.fillStyle = heat > .5 ? '#ffc48a' : '#ffffffaa'; g.globalAlpha = .7; g.fillRect(0, LINE, 800, 2); g.globalAlpha = 1;
    const r = s; plate.style.transform = `translate(${x0 - r}px,${LINE - 2 * r}px) scale(${r / 100})`; plate.style.boxShadow = heat > .3 ? 'inset -14px 0 26px #ff7a1e99' : 'none'; rm.style.transform = nod(t);
    show(one, k(t, .15, .3) * (1 - k(t, .62, .25))); pop(forty, t, 1.75, .35); forty.style.opacity *= 1 - k(t, 2.65, .3); show(veil, 1 - io(t, -.12, .3));
  };
};
