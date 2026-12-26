// best 2.7
PREVIEWS['monument-road'] = () => {
  // A small ray tracer: solid stone, one sun, real shadows. Four statues, all the same height, beside one road. The camera backs away down the road.
  const cv = document.createElement('canvas'); cv.width = 800; cv.height = 450; cv.style.cssText = 'position:absolute;inset:0;width:800px;height:450px'; S.append(cv); const g = cv.getContext('2d'), im = g.createImageData(800, 450);
  const P = [], STONE = [222, 214, 200], BRONZE = [190, 108, 42]; let nx = 0, ny = 0, nz = 0;
  const box = (x, y, z, a, b, c, yaw, roll, col) => { const s = Math.sin(yaw), k0 = Math.cos(yaw), p = Math.sin(roll), q = Math.cos(roll); P.push({ x, y, z, h: [a, b, c], col, R: Math.hypot(a, b, c), m: [k0 * q, p, -s * q, -k0 * p, q, s * p, s, 0, k0] }) };
  const egg = (x, y, z, a, b, c, yaw, roll, col) => { box(x, y, z, a, b, c, yaw, roll, col); P[P.length - 1].egg = 1; P[P.length - 1].R = Math.max(a, b, c) };
  const cone = (x, y0, z, y1, r0, r1, col) => P.push({ cone: 1, x, y: (y0 + y1) / 2, z, y0, y1, r0, k: (r1 - r0) / (y1 - y0), r1, col, R: Math.hypot((y1 - y0) / 2, Math.max(r0, r1)) });
  const hit = (o, ox, oy, oz, dx, dy, dz, best) => {
    const X = ox - o.x, Y = oy - o.y, Z = oz - o.z, b0 = X * dx + Y * dy + Z * dz, c0 = X * X + Y * Y + Z * Z - o.R * o.R; if (c0 > 0 && (b0 > 0 || b0 * b0 < c0)) return best;
    if (o.cone) {
      const e = o.r0 + o.k * (oy - o.y0), A = dx * dx + dz * dz - o.k * o.k * dy * dy, B = X * dx + Z * dz - e * o.k * dy, C = X * X + Z * Z - e * e, D = B * B - A * C; let r = best;
      if (D > 0) { const t = (-B - Math.sqrt(D)) / A, y = oy + dy * t; if (t > .001 && t < r && y > o.y0 && y < o.y1) { r = t; const px = X + dx * t, pz = Z + dz * t, l = Math.hypot(px, pz) || 1; nx = px / l; nz = pz / l; ny = -o.k; const n = Math.hypot(1, ny); nx /= n; ny /= n; nz /= n } }
      for (const [y, q, s] of [[o.y0, o.r0, -1], [o.y1, o.r1, 1]]) { const t = (y - oy) / dy; if (t > .001 && t < r) { const px = X + dx * t, pz = Z + dz * t; if (px * px + pz * pz < q * q) { r = t; nx = nz = 0; ny = s } } } return r
    }
    const m = o.m, h = o.h, lx = X * m[0] + Y * m[1] + Z * m[2], ly = X * m[3] + Y * m[4] + Z * m[5], lz = X * m[6] + Y * m[7] + Z * m[8], ux = dx * m[0] + dy * m[1] + dz * m[2], uy = dx * m[3] + dy * m[4] + dz * m[5], uz = dx * m[6] + dy * m[7] + dz * m[8]; let a = 0, b = 0, c = 0, t;
    if (o.egg) { const ax = lx / h[0], ay = ly / h[1], az = lz / h[2], bx = ux / h[0], by = uy / h[1], bz = uz / h[2], A = bx * bx + by * by + bz * bz, B = ax * bx + ay * by + az * bz, C = ax * ax + ay * ay + az * az - 1, D = B * B - A * C; if (D < 0) return best; t = (-B - Math.sqrt(D)) / A; if (t < .001 || t > best) return best; a = (ax + bx * t) / h[0]; b = (ay + by * t) / h[1]; c = (az + bz * t) / h[2]; const l = Math.hypot(a, b, c); a /= l; b /= l; c /= l }
    else { const ix = 1 / ux, iy = 1 / uy, iz = 1 / uz, tx = -lx * ix - Math.abs(h[0] * ix), ty = -ly * iy - Math.abs(h[1] * iy), tz = -lz * iz - Math.abs(h[2] * iz), far = Math.min(-lx * ix + Math.abs(h[0] * ix), -ly * iy + Math.abs(h[1] * iy), -lz * iz + Math.abs(h[2] * iz)); t = Math.max(tx, ty, tz); if (t > far || t < .001 || t > best) return best; if (t === tx) a = -Math.sign(ux); else if (t === ty) b = -Math.sign(uy); else c = -Math.sign(uz) }
    nx = a * m[0] + b * m[3] + c * m[6]; ny = a * m[1] + b * m[4] + c * m[7]; nz = a * m[2] + b * m[5] + c * m[8]; return t
  };
  // statues: [z], plinth then the object. Everything stands 5.2 above its plinth.
  const X0 = 4.4, YAW = .52, plinth = z => { box(X0, .2, z, 2.15, .2, 2.15, 0, 0, STONE); box(X0, .95, z, 1.8, .6, 1.8, 0, 0, STONE); box(X0, 1.62, z, 1.95, .1, 1.95, 0, 0, STONE) }, B0 = 1.72;
  const at = (z, u, v, w) => { const s = Math.sin(YAW), c = Math.cos(YAW); return [X0 + u * c + w * s, B0 + v, z - u * s + w * c] }, put = (z, u, v, w, a, b, c, roll, col, f = box) => { const [x, y, q] = at(z, u, v, w); f(x, y, q, a, b, c, YAW, roll, col) };
  const Zs = [6, 17, 28, 39]; Zs.forEach(plinth);
  // 1: a browser window in bronze, with a stack of others behind it
  [[.62, .55, 1], [.3, .28, .5], [0, 0, 0]].forEach(([u, w, d], i) => { put(6, u - .3, 2.25 + d * .55, w * 1.6, 1.75, 2.1, .16, 0, BRONZE); if (i === 2) { put(6, u - .3, 3.93, -.2, 1.62, .27, .1, 0, BRONZE); [-1.3, -.85, -.4].forEach(e => put(6, e - .3, 3.93, -.32, .15, .15, .1, 0, [255, 196, 110], egg)); put(6, -.3, 2.75, -.2, 1.35, .55, .08, 0, BRONZE); [1.75, 1.3, .85].forEach((v, j) => put(6, -.3 - [0, .2, .45][j], v, -.2, [1.35, 1.15, .9][j], .12, .08, 0, BRONZE)) } });
  // 2: music, 3: a lamp, 4: a book
  put(17, -1.05, .62, 0, .85, .6, .4, .35, STONE, egg); put(17, .95, .95, 0, .85, .6, .4, .35, STONE, egg); put(17, -.4, 2.6, 0, .17, 2, .17, 0, STONE); put(17, 1.6, 2.9, 0, .17, 2, .17, 0, STONE); put(17, .6, 4.72, 0, 1.2, .42, .2, .15, STONE);
  cone(X0, B0, 28, B0 + .45, 1.2, .9, STONE); cone(X0, B0 + .45, 28, B0 + 3, .2, .2, STONE); cone(X0, B0 + 2.8, 28, B0 + 5.2, 1.75, .95, STONE);
  put(39, 0, 2.6, 0, 1.5, 2.6, .5, 0, STONE);
  const LX = -.62, LY = .62, LZ = -.48, ghost = { x: 0, y: .85, z: 0, h: [.42, .85, .2], R: 1, m: [1, 0, 0, 0, 1, 0, 0, 0, 1] };
  const hs = (a, b) => { const s = Math.sin(a * 127.1 + b * 311.7) * 43758.5453; return s - Math.floor(s) }, n2 = (x, y) => { const a = Math.floor(x), b = Math.floor(y), u = x - a, v = y - b, p = u * u * (3 - 2 * u), q = v * v * (3 - 2 * v); return mix(mix(hs(a, b), hs(a + 1, b), p), mix(hs(a, b + 1), hs(a + 1, b + 1), p), q) }, fb = (x, y) => n2(x, y) * .5 + n2(x * 2.1, y * 2.1) * .3 + n2(x * 4.3, y * 4.3) * .2;
  const m = me(S, 'left:0;top:0;width:200px;transform-origin:0 0'), legs = svg('', 'left:0;top:0;width:800px;height:450px');
  const plate = n => add(`left:0;top:0;transform-origin:50% 100%;background:#20242a;color:#fff;border-radius:6px;padding:8px 18px 12px;white-space:nowrap;border:3px solid #4a5058;${H}`, n), big = plate('<span style="font-size:112px">40</span><span style="margin-left:14px;font-size:62px">tabs</span>');
  return t => {
    // walk: one move that eases, the next statue comes in at the right edge
    const q = io(t, .1, 2.35), cz = mix(17.5, -3.7, q), cx = mix(-1.6, -3, q), cy = 1.55, yaw = mix(.34, .4, q), F = 560, HY = 268, sy = Math.sin(yaw), cc = Math.cos(yaw);
    const proj = (x, y, z) => { const a = x - cx, b = z - cz, d = a * sy + b * cc; return [400 + (a * cc - b * sy) / d * F, HY - (y - cy) / d * F, F / d] };
    const gx = mix(1.15, -.05, q), gz = cz + mix(7.2, 7, q); ghost.x = gx; ghost.z = gz;
    const vis = P.filter(o => (o.x - cx) * sy + (o.z - cz) * cc > -4), d = im.data;
    for (let j = 0, p = 0; j < 450; j++) for (let i = 0; i < 800; i++, p += 4) {
      const vx = (i - 399.5) / F, vy = (HY - j) / F, l = 1 / Math.sqrt(vx * vx + vy * vy + 1), dx = (vx * cc + sy) * l, dy = vy * l || 1e-6, dz = (cc - vx * sy) * l; let T = 1e4, o = null, a = 0, b = 0, c = 0;
      if (dy < 0) { T = -cy / dy; b = 1 } const gT = T;
      for (const e of vis) { const r = hit(e, cx, cy, cz, dx, dy, dz, T); if (r < T) { T = r; o = e; a = nx; b = ny; c = nz } }
      const sky = cl(1 - dy * 1.7), S0 = 158 + 84 * sky, S1 = 190 + 50 * sky, S2 = 216 + 20 * sky; if (T > 9e3) { d[p] = S0; d[p + 1] = S1; d[p + 2] = S2; d[p + 3] = 255; continue }
      const x = cx + dx * T, y = cy + dy * T, z = cz + dz * T; let K = o ? o.col : STONE, tex, gl = 0;
      if (!o) { const road = Math.abs(x) < 2.1, u = road ? x / 1.4 + .5 : x / 2.2, v = z / (road ? 1.4 : 2.2), fu = Math.abs(u - Math.round(u)), fv = Math.abs(v - Math.round(v)), w = .012 + T * .0007, line = Math.min(fu, fv) < w ? mix(.72, 1, cl(T / 60)) : 1; tex = (road ? .98 : .8) * line * (.86 + .28 * fb(x * 2, z * 2)) * (.94 + .12 * hs(Math.round(u + .5), Math.round(v + .5))); if (Math.abs(Math.abs(x) - 2.2) < .1) tex *= .7 }
      else if (o.col === STONE) { const v = fb(x * 1.3 + y * .7, y * 1.5 + z * 1.1); tex = .84 + .3 * v; if (Math.abs(v - .5) < .012) tex *= .86 } else { tex = .62 + .75 * fb(x * 1.1 + z, y * .7); const r = 2 * (a * dx + b * dy + c * dz), rx = dx - r * a, ry = dy - r * b, rz = dz - r * c; gl = Math.pow(cl(rx * LX + ry * LY + rz * LZ), 9) * 210 + cl(ry * .6 + .35) * 60 }
      let li = a * LX + b * LY + c * LZ, sh = 0; if (li > 0) { const ex = x + a * .004, ey = y + b * .004, ez = z + c * .004; for (let s = 0; s < 2; s++) { const r1 = (hs(i + s * 31, j) - .5) * .06, r2 = (hs(j, i + s * 17) - .5) * .06; let lit = 1; for (const e of P) if (hit(e, ex, ey, ez, LX + r1, LY, LZ + r2, 1e3) < 1e3) { lit = 0; break } if (lit && !o && hit(ghost, ex, ey, ez, LX + r1, LY, LZ + r2, 1e3) < 1e3) lit = 0; sh += lit / 2 } } else li = 0;
      const occ = o ? .72 + .28 * cl((y - .1) / 1.2) : mix(.62, 1, cl(Math.max(Math.abs(x - X0) - 2.15, Math.min(...Zs.map(e => Math.abs(z - e))) - 2.15) / 1.3)), am = (.34 + .16 * b + .06 * a) * occ, s = li * sh * .84, f = 1 - Math.exp(-Math.max(0, T - 9) * .021);
      d[p] = mix(K[0] * tex * (s * 1.06 + am * .92) + gl * sh, S0, f); d[p + 1] = mix(K[1] * tex * (s + am * .98) + gl * .8 * sh, S1, f); d[p + 2] = mix(K[2] * tex * (s * .9 + am * 1.12) + gl * .5 * sh, S2, f); d[p + 3] = 255
    }
    g.putImageData(im, 0, 0);
    const [px, py, u] = proj(gx, 0, gz), W = u * 1.22, st = Math.sin(t * 11) * (1 - io(t, 2.1, .3)); m.style.transform = `translate(${px - W / 2}px,${py - u * 1.72}px) scale(${W / 200})`;
    legs.innerHTML = [-1, 1].map(s => `<path d="M${px + s * u * .15} ${py - u * .62}L${px + s * u * (.17 + .05 * st)} ${py - u * .06}" stroke="#25262a" stroke-width="${u * .22}" stroke-linecap="round"/><ellipse cx="${px + s * u * (.2 + .05 * st)}" cy="${py - u * .04}" rx="${u * .19}" ry="${u * .08}" fill="#d8c9ae"/>`).join(''); m.before(legs);
    const bx = 618, by = 424; big.style.left = 0; big.style.transform = `translate(${bx - big.offsetWidth / 2}px,${by - big.offsetHeight + 6}px) scale(${mix(.9, 1, k(t, 2, .4))})`; show(big, k(t, 2, .25));
  };
};
