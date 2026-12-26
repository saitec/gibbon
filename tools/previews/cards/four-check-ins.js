// best 0.62
PREVIEWS['four-check-ins'] = () => {
  // A tiny 3D painter on a 2D canvas: project, z-buffer, sun with soft shadow, creases, glass, glow.
  const lin = h => { const n = parseInt(h.slice(1), 16); return [n >> 16, n >> 8 & 255, n & 255].map(v => (v / 255) ** 2.2) };
  const norm = a => { const l = Math.hypot(...a) || 1; return [a[0] / l, a[1] / l, a[2] / l] }, cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]], dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
  const stage3d = ({ W = 800, H = 450, soft = 2, css = '' } = {}) => {
    const canvas = () => { const c = document.createElement('canvas'); c.width = W; c.height = H; return c };
    const cv = canvas(), gl = canvas(), g = cv.getContext('2d'), gg = gl.getContext('2d'), im = g.createImageData(W, H), ig = gg.createImageData(W, H), N = W * H, Q = new Float32Array(N), A = new Float32Array(N * 5), M = new Int16Array(N), O = new Float32Array(N * 3), B = new Float32Array(N * 3), SN = 900, SZ = new Float32Array(SN * SN), gam = new Uint8ClampedArray(4097).map((_, i) => 255 * (i / 4096) ** (1 / 2.2));
    cv.style.cssText = 'position:absolute;left:0;top:0;width:800px;height:450px;' + css; S.append(cv);
    let T = [], mats = [], m = [1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0];
    const mp = p => [m[0] * p[0] + m[1] * p[1] + m[2] * p[2] + m[9], m[3] * p[0] + m[4] * p[1] + m[5] * p[2] + m[10], m[6] * p[0] + m[7] * p[1] + m[8] * p[2] + m[11]], mn = p => norm([m[0] * p[0] + m[1] * p[1] + m[2] * p[2], m[3] * p[0] + m[4] * p[1] + m[5] * p[2], m[6] * p[0] + m[7] * p[1] + m[8] * p[2]]);
    const R = { cv, g };
    R.at = (x, y, z, rx, ry, rz, s, draw) => {
      const o = m, [a, b, c, d, e, f] = [Math.cos(rx), Math.sin(rx), Math.cos(ry), Math.sin(ry), Math.cos(rz), Math.sin(rz)], sc = Array.isArray(s) ? s : [s, s, s];
      const l = [c * e, -c * f, d, a * f + b * d * e, a * e - b * d * f, -b * c, b * f - a * d * e, b * e + a * d * f, a * c].map((v, i) => v * sc[i % 3]), t = mp([x, y, z]), r = [];
      for (let i = 0; i < 3; i++) for (let j = 0; j < 3; j++) r.push(o[i * 3] * l[j] + o[i * 3 + 1] * l[3 + j] + o[i * 3 + 2] * l[6 + j]);
      m = [...r, ...t]; draw(); m = o;
    };
    R.tri = (p, n, mat, uv) => { if (mat.i === undefined) mat.i = mats.push(mat); T.push({ p: p.map(mp), n: n.map(mn), uv: uv || [[0, 0], [0, 0], [0, 0]], mat }) };
    R.quad = (p, n, mat, uv = [[0, 0], [1, 0], [1, 1], [0, 1]]) => { n = Array.isArray(n[0]) ? n : [n, n, n, n]; R.tri([p[0], p[1], p[2]], [n[0], n[1], n[2]], mat, [uv[0], uv[1], uv[2]]); R.tri([p[0], p[2], p[3]], [n[0], n[2], n[3]], mat, [uv[0], uv[2], uv[3]]) };
    // A box with a soft edge. face: {'2+': paint} gives one side its own paint.
    R.box = (x, y, z, w, h, d, mat, b = .03, face = {}) => {
      const c = [x, y, z], hh = [w / 2, h / 2, d / 2]; b = Math.min(b, ...hh);
      const v = (a, s) => { const p = [0, 0, 0]; for (let i = 0; i < 3; i++) p[i] = c[i] + s[i] * (hh[i] - (i === a ? 0 : b)); return p }, ax = (a, s) => { const n = [0, 0, 0]; n[a] = s; return n };
      for (let a = 0; a < 3; a++) for (const s of [-1, 1]) {
        const i = (a + 1) % 3, j = (a + 2) % 3, q = (u, w) => { const r = [0, 0, 0]; r[a] = s; r[i] = u; r[j] = w; return r }, cs = [q(-1, -1), q(1, -1), q(1, 1), q(-1, 1)];
        R.quad(cs.map(k => v(a, k)), ax(a, s), face[a + (s > 0 ? '+' : '-')] || mat, cs.map(k => a === 2 ? [(1 + s * k[0]) / 2, (1 - k[1]) / 2] : a === 0 ? [(1 - s * k[2]) / 2, (1 - k[1]) / 2] : [(1 + k[0]) / 2, (1 + k[2]) / 2]));
        if (b > 0) for (const u of [-1, 1]) { const e = q(u, -1), f = q(u, 1); R.quad([v(a, e), v(a, f), v(i, f), v(i, e)], [ax(a, s), ax(a, s), ax(i, u), ax(i, u)], mat) }
      }
      if (b > 0) for (const s of [[1, 1, 1], [1, 1, -1], [1, -1, 1], [1, -1, -1], [-1, 1, 1], [-1, 1, -1], [-1, -1, 1], [-1, -1, -1]]) R.tri([v(0, s), v(1, s), v(2, s)], [ax(0, s[0]), ax(1, s[1]), ax(2, s[2])], mat);
    };
    // Spin a profile of [radius, height] round the y axis.
    R.lathe = (pts, mat, { seg = 32, a0 = 0, a1 = Math.PI * 2, smooth = false, cap } = {}) => {
      const ns = pts.slice(1).map((p, i) => { const q = pts[i], d = [p[1] - q[1], q[0] - p[0]], l = Math.hypot(...d) || 1; return [d[0] / l, d[1] / l] }), at = (i, s) => { if (!smooth) return ns[s]; const a = ns[Math.max(0, i - 1)], b = ns[Math.min(ns.length - 1, i)]; return [a[0] + b[0], a[1] + b[1]] };
      for (let k = 0; k < seg; k++) { const a = mix(a0, a1, k / seg), b = mix(a0, a1, (k + 1) / seg), ca = Math.cos(a), sa = Math.sin(a), cb = Math.cos(b), sb = Math.sin(b); for (let i = 0; i < pts.length - 1; i++) { const [r, y] = pts[i], [q, z] = pts[i + 1], n = at(i, i), o = at(i + 1, i); R.quad([[r * ca, y, r * sa], [r * cb, y, r * sb], [q * cb, z, q * sb], [q * ca, z, q * sa]], [[n[0] * ca, n[1], n[0] * sa], [n[0] * cb, n[1], n[0] * sb], [o[0] * cb, o[1], o[0] * sb], [o[0] * ca, o[1], o[0] * sa]], mat, [[k / seg, i / pts.length], [(k + 1) / seg, i / pts.length], [(k + 1) / seg, (i + 1) / pts.length], [k / seg, (i + 1) / pts.length]]) } }
      if (cap) for (const [a, s] of [[a0, 1], [a1, -1]]) for (let i = 0; i < pts.length - 1; i++) { const c = Math.cos(a), d = Math.sin(a), [r, y] = pts[i], [q, z] = pts[i + 1]; R.quad([[0, y, 0], [r * c, y, r * d], [q * c, z, q * d], [0, z, 0]], [s * d, 0, -s * c], cap) }
    };
    R.ball = (x, y, z, rx, ry, rz, mat, seg = 28) => R.at(x, y, z, 0, 0, 0, [rx, ry, rz], () => R.lathe([...Array(seg / 2 + 1)].map((_, i) => { const a = Math.PI * i / (seg / 2); return [Math.sin(a), -Math.cos(a)] }), mat, { seg, smooth: true }));
    R.rod = (a, b, r, mat, seg = 14, r2 = r, open) => { const d = norm(b.map((v, i) => v - a[i])), u = norm(cross(d, Math.abs(d[1]) > .9 ? [1, 0, 0] : [0, 1, 0])), w = cross(d, u); for (let k = 0; k < seg; k++) { const n = q => { const f = q / seg * Math.PI * 2; return u.map((v, i) => v * Math.cos(f) + w[i] * Math.sin(f)) }, n0 = n(k), n1 = n(k + 1), o = (p, q, l) => p.map((v, i) => v + q[i] * l); R.quad([o(a, n0, r), o(a, n1, r), o(b, n1, r2), o(b, n0, r2)], [n0, n1, n1, n0], mat); if (open) continue; R.tri([a, o(a, n0, r), o(a, n1, r)], [d, d, d], mat); R.tri([b, o(b, n0, r2), o(b, n1, r2)], [d, d, d], mat) } };
    // A picture as paint. Read on the first frame, when it has loaded.
    R.tex = (img, w = 480, h = 270, crop) => { let d; return (u, v, near) => { if (!d) { const c = document.createElement('canvas'); c.width = w; c.height = h; const x = c.getContext('2d'); x.imageSmoothingQuality = 'high'; crop ? x.drawImage(img, ...crop, 0, 0, w, h) : x.drawImage(img, 0, 0, w, h); d = Float32Array.from(x.getImageData(0, 0, w, h).data, (v, i) => i % 4 < 3 ? (v / 255) ** 2.2 : v / 255) } const x = cl(u) * (w - 1), y = cl(v) * (h - 1), i = Math.floor(x), j = Math.floor(y), a = near ? 0 : x - i, b = near ? 0 : y - j, p = (j * w + i) * 4, q = i < w - 1 ? 4 : 0, r = j < h - 1 ? w * 4 : 0, f = o => mix(mix(d[p + o], d[p + q + o], a), mix(d[p + r + o], d[p + q + r + o], a), b); return [f(0), f(1), f(2), f(3)] } };
    R.draw = ({ eye, to, fov = 34, sun = [-.4, .8, .5], key = [2.3, 2.2, 2.05], sky = [.42, .45, .52], ground = [.2, .19, .18], bg = [0, 0, 0], fog, around = [0, 0, 0, 7], glow = 0, crease = .5, dark = 1, clear }) => {
      const f = norm(to.map((v, i) => v - eye[i])), r = norm(cross(f, [0, 1, 0])), u = cross(r, f), F = H / 2 / Math.tan(fov * Math.PI / 360), L = norm(sun), lr = norm(cross(L, [0, 1, .01])), lu = cross(lr, L), sc = SN / 2 / around[3], cc = around.slice(0, 3);
      const fill = (P, w, h, put) => { const [a, b, c] = P, ar = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]); if (Math.abs(ar) < 1e-3) return; const x0 = Math.max(0, Math.ceil(Math.min(a[0], b[0], c[0]) - .5)), x1 = Math.min(w - 1, Math.floor(Math.max(a[0], b[0], c[0]) - .5)), y0 = Math.max(0, Math.ceil(Math.min(a[1], b[1], c[1]) - .5)), y1 = Math.min(h - 1, Math.floor(Math.max(a[1], b[1], c[1]) - .5)); for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) { const X = x + .5, Y = y + .5, w1 = ((X - a[0]) * (c[1] - a[1]) - (Y - a[1]) * (c[0] - a[0])) / ar, w2 = ((b[0] - a[0]) * (Y - a[1]) - (b[1] - a[1]) * (X - a[0])) / ar, w0 = 1 - w1 - w2; if (w0 < -1e-7 || w1 < -1e-7 || w2 < -1e-7) continue; put(y * w + x, w0, w1, w2) } };
      SZ.fill(-1e9); Q.fill(0); M.fill(0); B.fill(0);
      for (const t of T) if (!t.mat.glass && !t.mat.noshade) { const P = t.p.map(p => { const d = p.map((v, i) => v - cc[i]); return [SN / 2 + dot(d, lr) * sc, SN / 2 + dot(d, lu) * sc, dot(d, L)] }); fill(P, SN, SN, (i, a, b, c) => { const z = a * P[0][2] + b * P[1][2] + c * P[2][2]; if (z > SZ[i]) SZ[i] = z }) }
      const seen = (t, put) => { let V = t.p.map((p, i) => { const d = p.map((v, j) => v - eye[j]); return [dot(d, r), dot(d, u), dot(d, f), ...t.n[i], ...t.uv[i]] }); if (V.some(v => v[2] < .05)) { const o = []; V.forEach((a, i) => { const b = V[(i + 1) % V.length]; if (a[2] >= .05) o.push(a); if ((a[2] < .05) !== (b[2] < .05)) { const k = (.05 - a[2]) / (b[2] - a[2]); o.push(a.map((v, j) => mix(v, b[j], k))) } }); V = o } for (let k = 1; k < V.length - 1; k++) { const vs = [V[0], V[k], V[k + 1]], P = vs.map(v => [W / 2 + F * v[0] / v[2], H / 2 - F * v[1] / v[2], 1 / v[2]]); fill(P, W, H, (i, a, b, c) => { a *= P[0][2]; b *= P[1][2]; c *= P[2][2]; const q = a + b + c; if (q > Q[i]) put(i, q, a / q, b / q, c / q, vs) }) } };
      for (const t of T) if (!t.mat.glass) seen(t, (i, q, a, b, c, v) => { Q[i] = q; M[i] = t.mat.i; for (let k = 0; k < 5; k++) A[i * 5 + k] = a * v[0][3 + k] + b * v[1][3 + k] + c * v[2][3 + k] });
      const env = (x, y, z) => .1 + .5 * cl(y * .7 + .3) + 1.5 * cl((y * .75 + z * .4 - x * .45 - .55) * 5) + .5 * cl((x * .9 - Math.abs(y) - .3) * 4);
      for (let y = 0, i = 0; y < H; y++) for (let x = 0; x < W; x++, i++) {
        const X = (x + .5 - W / 2) / F, Y = (H / 2 - y - .5) / F, o = i * 3, back = typeof bg === 'function' ? bg(x / W, y / H) : bg;
        if (!M[i]) { O[o] = back[0]; O[o + 1] = back[1]; O[o + 2] = back[2]; continue }
        const mt = mats[M[i] - 1], z = 1 / Q[i]; let dx = f[0] + r[0] * X + u[0] * Y, dy = f[1] + r[1] * X + u[1] * Y, dz = f[2] + r[2] * X + u[2] * Y; const px = eye[0] + dx * z, py = eye[1] + dy * z, pz = eye[2] + dz * z, dl = Math.hypot(dx, dy, dz); dx /= dl; dy /= dl; dz /= dl;
        let nx = A[i * 5], ny = A[i * 5 + 1], nz = A[i * 5 + 2], l = Math.hypot(nx, ny, nz) || 1; nx /= l; ny /= l; nz /= l; let nv = nx * dx + ny * dy + nz * dz; if (nv > 0) { nx = -nx; ny = -ny; nz = -nz; nv = -nv }
        let c = mt.tex ? mt.tex(A[i * 5 + 3], A[i * 5 + 4], mt.near) : mt.c; if (mt.paint) c = mt.paint(px, py, pz, c, A[i * 5 + 3], A[i * 5 + 4]); if (mt.tint) c = [c[0] * mt.tint[0], c[1] * mt.tint[1], c[2] * mt.tint[2]];
        const e = mt.emit || 0; let nl = nx * L[0] + ny * L[1] + nz * L[2], lit = 0;
        if (nl > 0 && e < 1) { const qx = px + nx * .02 - cc[0], qy = py + ny * .02 - cc[1], qz = pz + nz * .02 - cc[2], sx = SN / 2 + (qx * lr[0] + qy * lr[1] + qz * lr[2]) * sc, sy = SN / 2 + (qx * lu[0] + qy * lu[1] + qz * lu[2]) * sc, d = qx * L[0] + qy * L[1] + qz * L[2] + 2.5 * (soft + 1) / sc * .5; let n = 0; for (let j = -2; j <= 2; j++) for (let k = -2; k <= 2; k++) { const a = Math.floor(sx + k * soft), b = Math.floor(sy + j * soft); n++; if (a < 0 || b < 0 || a >= SN || b >= SN || SZ[b * SN + a] < d) lit++ } lit /= n } else nl = 0;
        let ao = 0; if (crease) { for (let k = 0; k < 8; k++) { const a = k * .785 + (x & 1) * .39, R0 = Math.min(60, (k % 2 ? .1 : .28) * F * Q[i] * (R.near || 1)), ox = Math.round(Math.cos(a) * R0), oy = Math.round(Math.sin(a) * R0); if (k > 3 && k % 4 === 0) continue; const x1 = x + ox, y1 = y + oy, x2 = x - ox, y2 = y - oy; if (x1 < 0 || x2 < 0 || y1 < 0 || y2 < 0 || x1 >= W || x2 >= W || y1 >= H || y2 >= H) continue; const d = ((Q[y1 * W + x1] + Q[y2 * W + x2]) / 2 - Q[i]) * z * z; if (d > .004) ao += Math.min(1, d * 6) / (1 + d * d * 2) } ao = Math.min(1, ao / 5) * crease }
        const h = ny * .5 + .5, am = 1 - ao, s = nl * lit * (1 - ao * .4), hx = L[0] - dx, hy = L[1] - dy, hz = L[2] - dz, hl = Math.hypot(hx, hy, hz), sp = mt.shine ? mt.shine * lit * Math.max(0, (nx * hx + ny * hy + nz * hz) / hl) ** (mt.hard || 40) : 0, me = mt.metal || 0, rf = me ? env(dx - 2 * nv * nx, dy - 2 * nv * ny, dz - 2 * nv * nz) * me * am * (.55 + .45 * lit) : 0, fr = (mt.rim || 0) * (1 + nv) ** 3;
        for (let k = 0; k < 3; k++) { let v = c[k] * (mix(ground[k], sky[k], h) * am * dark + key[k] * s) * (1 - me * .75) + c[k] * rf + sp + fr * (sky[k] + .1); if (e) v = mix(v, c[k] * Math.max(1, e), Math.min(1, e)); if (fog) v = mix(v, back[k], cl((z - fog[0]) / (fog[1] - fog[0])) ** 1.5); O[o + k] = v; if (e) B[o + k] = c[k] * e }
      }
      for (const t of T) if (t.mat.glass) { const G = t.mat; seen(t, (i, q, a, b, c, v) => { const x = i % W, y = (i / W) | 0, X = (x + .5 - W / 2) / F, Y = (H / 2 - y - .5) / F, n = [0, 1, 2].map(k => a * v[0][3 + k] + b * v[1][3 + k] + c * v[2][3 + k]), d = [0, 1, 2].map(k => f[k] + r[k] * X + u[k] * Y), nv = Math.abs(dot(n, d)) / Math.hypot(...n) / Math.hypot(...d), al = (G.base ?? .04) + G.glass * (1 - nv) ** (G.pow || 2.5); for (let k = 0; k < 3; k++) { O[i * 3 + k] = O[i * 3 + k] * (1 - (G.veil || 0)) + G.c[k] * al; B[i * 3 + k] += G.c[k] * al * .5 } }) }
      const D = im.data, E = ig.data; for (let i = 0, o = 0, p = 0; i < N; i++, p += 4) { for (let k = 0; k < 3; k++, o++) { const v = O[o], w = v < .7 ? v : .7 + .3 * (1 - Math.exp(-(v - .7) / .45)); D[p + k] = gam[Math.max(0, Math.min(4096, w * 4096 | 0))]; if (glow) E[p + k] = gam[Math.max(0, Math.min(4096, B[o] * 4096 | 0))] } D[p + 3] = clear && !M[i] ? 0 : 255; E[p + 3] = 255 }
      g.putImageData(im, 0, 0); if (glow) { gg.putImageData(ig, 0, 0); g.save(); g.globalCompositeOperation = 'lighter'; for (const [b, a] of [[6, .5], [22, .6]]) { g.filter = `blur(${b}px)`; g.globalAlpha = a * glow; g.drawImage(gl, 0, 0) } g.restore() }
      T = []; const pr = p => { const d = p.map((v, i) => v - eye[i]), z = dot(d, f); return [(W / 2 + F * dot(d, r) / z) * 800 / W, (H / 2 - F * dot(d, u) / z) * 450 / H] }; return pr;
    };
    return R;
  };
  const wall = { c: lin('#cdb9e6') }, plum = { c: lin('#3a1c5c'), shine: .12, rim: .12 }, page = ['#fbf7ff', '#8a63b8'].map(c => ({ c: lin(c), shine: .05 })), glow = { c: lin('#ff7a12'), emit: 1.15 };
  const R = stage3d({ soft: 3 }), names = ['one', 'two', 'three', 'four'], count = [40, 24, 10, 1], F = `font-family:Outfit;font-weight:900;letter-spacing:-.04em;line-height:.8;text-transform:uppercase;`;
  const signs = names.map(n => { const c = document.createElement('canvas'); c.width = 800; c.height = 450; const g = c.getContext('2d'); g.fillStyle = '#cdb9e6'; g.fillRect(0, 0, 800, 450); g.fillStyle = '#b39cd2'; g.font = '900 188px Outfit'; g.letterSpacing = '-7px'; g.fillText('CHECK', 26, 180); g.fillText(n.toUpperCase(), 26, 336); return { tex: R.tex(c, 800, 450) } }), card = shot('background:#cdb9e6'), big = add(`left:0;right:0;top:46px;${F}font-size:212px;color:#3a1c5c`, '', card); big.className = 'c'; const redbar = svg('<path fill="none" stroke="#ff2f2f" stroke-width="12"/>'); 
  // the same test every time: hold your tabs up and stand straight
  const man = (n, lean, wob, inside) => {
    const M = plum;
    R.box(-.42, -1.75, 0, .5, 1.5, .55, M, .2); R.box(.42, -1.75, 0, .5, 1.5, .55, M, .2); R.box(-.42, -2.42, .14, .54, .26, .86, M, .12); R.box(.42, -2.42, .14, .54, .26, .86, M, .12);
    R.at(0, -1.1, 0, 0, 0, lean, 1, () => {
      R.box(0, .85, 0, 1.55, 1.95, .8, M, .3); R.ball(0, 2.35, 0, .52, .58, .52, M, 28);
      for (const s of [-1, 1]) { R.rod([s * .85, 1.55, 0], [s * 1.35, 2.2, .1], .2, M, 16); R.ball(s * .85, 1.55, 0, .24, .24, .24, M, 16); R.ball(s * 1.35, 2.2, .1, .21, .21, .21, M, 16); R.rod([s * 1.35, 2.2, .1], [s * .8, 3.12, .1], .18, M, 16); R.ball(s * .8, 3.14, .1, .23, .23, .23, M, 16) }
      if (inside) { R.box(0, .9, .36, .24, 1.6, .2, glow, .1); for (let i = 0; i < 4; i++) R.box(0, .32 + i * .39, .36, .9, .17, .22, glow, .08) }
      const h = n > 30 ? .06 : n === 1 ? .22 : .085; for (let i = 0; i < n; i++) { const f = i / 40; R.box(Math.sin(i * 2.7) * .1 * (n / 40) + wob * f * f * 1.7, 3.38 + i * h, .1, 1.85, h * .86, 1.15, page[i % 2], .015) }
    });
  };
  return t => {
    const i = Math.min(3, Math.floor(t / .8)), s = t - i * .8, on = s < .24, n = names[i], b = Math.sin(t * 13);
    big.innerHTML = `check<br>${n}`; card.style.display = on ? '' : 'none';
    R.quad([[-20, -2.55, 14], [20, -2.55, 14], [20, -2.55, -2.4], [-20, -2.55, -2.4]], [0, 1, 0], wall); R.quad([[-20, 14, -2.42], [20, 14, -2.42], [20, -2.6, -2.42], [-20, -2.6, -2.42]], [0, 0, 1], wall); R.quad([[-7.6, 5.75, -2.4], [7.6, 5.75, -2.4], [7.6, -2.8, -2.4], [-7.6, -2.8, -2.4]], [0, 0, 1], signs[i]);
    const lean = [-.07 + .015 * b, -.05 + .012 * b, 0, 0][i], wob = [.62 + .06 * b, .4 + .06 * b, .06, 0][i];
    R.at(2.1, 0, 0, 0, -.22, 0, [1.4, 1, 1.25], () => man(count[i], lean, wob, i === 2));
    const pr = R.draw({ eye: [0, 1.6, 13.5], to: [0, 1.05, 0], fov: 32.5, sun: [-.55, .8, .75], key: [.95, .92, .95], sky: [.5, .47, .56], ground: [.42, .38, .48], bg: wall.c, around: [1, .8, 0, 10], glow: i === 2 ? .7 : 0, crease: .6 });
    // how far off straight the top is
    const x0 = pr([2.1, 4.6, .1])[0], x1 = pr([2.1 + 1.4 * (Math.sin(-lean) * 5.7 + wob * 1.7), 4.6, .1])[0]; redbar.children[0].setAttribute('d', `M${x0} 22H${x1}M${x0} 4v36M${x1} 4v36`); show(redbar, i === 0 && s > .36 ? 1 : 0);
  };
};
