// best 2.6
// So close you can't tell what it is. An edge, a corner, a click, and then the whole thing opens.
PREVIEWS['close-then-whole'] = () => {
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
  const body = { c: lin('#15110e'), metal: .3, shine: .8, hard: 50, rim: 2 }, trim = { c: lin('#ffb648'), metal: .7, shine: 1.2, hard: 30, rim: 1.4 }, key = { c: lin('#15130f'), shine: .5, hard: 30, rim: .8 }, bez = { c: lin('#080706'), shine: .4 }, floor = { c: lin('#2a1f14'), glass: .4, base: .02, pow: 3, veil: .93 };
  const deck = { c: lin('#4a3a2a'), metal: .3, shine: .5, hard: 30 };
  const im = web(S, 'left:900px', 2), R = stage3d(), scr = { tex: R.tex(im, 640, 400, [0, 0, 1500, 938]), emit: 1.05, tint: [.72, .9, 1.15] }, K = [];
  for (let r = 0; r < 5; r++) for (let c = 0; c < 13; c++) if (!(r === 4 && c > 2 && c < 9)) K.push([-1.74 + c * .29, -.72 + r * .27, .25]); K.push([-.29 + .29, .36, 1.68]);
  const laptop = o => {
    R.box(0, .1, 0, 4.4, .16, 2.9, body, .05); R.box(0, .183, 0, 4.36, .016, 2.86, trim, .006); R.box(0, .19, 0, 4.27, .02, 2.77, deck, .004); K.forEach(([x, z, w]) => R.box(x, .215, z, w, .05, .23, key, .02)); R.box(0, .2, .98, 1.5, .015, .68, bez, .005);
    R.at(0, .24, -1.4, -o, 0, 0, 1, () => { R.box(0, .06, 1.42, 4.4, .09, 2.84, body, .04); R.box(0, .012, 1.42, 4.36, .014, 2.8, trim, .005); R.box(0, .004, 1.42, 4.24, .012, 2.68, bez, .004); R.quad([[-2.02, -.006, .16], [2.02, -.006, .16], [2.02, -.006, 2.68], [-2.02, -.006, 2.68]], [0, -1, 0], scr, [[0, 1], [1, 1], [1, 0], [0, 0]]) });
    R.rod([-1.5, .22, -1.42], [1.5, .22, -1.42], .07, trim, 12);
  };
  const w = add(`left:44px;top:132px;font-weight:300;font-size:92px;letter-spacing:-.035em;color:#ffe2b4;line-height:.98`, 'One<br>place');
  return t => {
    const c = t < .75 ? 0 : t < 1.35 ? 1 : 2, u = t - [0, .75, 1.35][c], o = c < 2 ? (c ? .12 : 0) : mix(.12, 1.85, io(t, 1.45, .75)), out = io(t, 1.4, .9), spin = -.4;
    scr.emit = c < 2 ? .8 : mix(.5, .78, out);
    const cam = c === 0 ? { eye: [3.1 - u * .25, .52, 2.35], to: [1.75 - u * .35, .15, 1.2], fov: 26, sun: [mix(-.9, .9, u / .75), .45, -.5] } : c === 1 ? { eye: [-3.05 + u * .25, .5, 2.6], to: [-1.9 + u * .25, .3, 1.2], fov: 27, sun: [-.6, .5, -.4] } : { eye: [mix(-1.5, -.9, out), mix(1.1, 2.75, out), mix(5.2, 8.6, out)], to: [-1.15 * out, mix(.3, 1.1, out), 0], fov: 30, sun: [-.75, .7, -.35] };
    const yaw = c < 2 ? 0 : spin; R.at(0, 0, 0, 0, yaw, 0, 1, () => laptop(o)); R.at(0, 0, 0, 0, 0, 0, [1, -1, 1], () => R.at(0, 0, 0, 0, yaw, 0, 1, () => laptop(o)));
    R.quad([[-30, 0, 14], [30, 0, 14], [30, 0, -30], [-30, 0, -30]], [0, 1, 0], floor);
    R.draw({ ...cam, key: [3, 1.95, .85], sky: [.24, .19, .15], ground: [.08, .06, .045], bg: (x, y) => { const v = Math.max(0, 1 - Math.hypot(x - .5, (y - .38) * 1.1) * 1.8); return [.012 + v * .1, .008 + v * .058, .005 + v * .022] }, around: [0, .5, 0, 4], glow: .45, crease: .2 });
    pop(w, t, 2.15, .45, 14);
  };
};
