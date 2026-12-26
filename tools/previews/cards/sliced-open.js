// best 1.92
// A grey machine with its front off. One orange ball goes in on the left, is pressed, dyed and squared, and leaves on the right as a blue cube.
PREVIEWS['sliced-open'] = () => {
  // A little 3D: a camera, flat-shaded faces sorted back to front, balls, and shadows thrown on the floor by one lamp.
  const cv = document.createElement('canvas'); cv.width = 800; cv.height = 450; cv.style.cssText = 'position:absolute;inset:0'; S.append(cv); const g = cv.getContext('2d');
  let C = {}, F = []; const LN = (v => v.map(a => a / Math.hypot(...v)))([-.5, .95, -.7]), hex = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16));
  const cam = (yaw, pitch, dist, at, zoom = 700, cx = 400, cy = 225) => C = { sy: Math.sin(yaw), cy: Math.cos(yaw), sp: Math.sin(pitch), cp: Math.cos(pitch), dist, at, zoom, x: cx, y: cy };
  const P = ([x, y, z]) => { x -= C.at[0]; y -= C.at[1]; z -= C.at[2]; const X = x * C.cy - z * C.sy, Z = x * C.sy + z * C.cy, Y = y * C.cp + Z * C.sp, D = -y * C.sp + Z * C.cp + C.dist; return [C.x + X / D * C.zoom, C.y - Y / D * C.zoom, D] };
  const lit = (c, n, k0 = .62) => { const d = Math.max(0, n[0] * LN[0] + n[1] * LN[1] + n[2] * LN[2]), q = k0 + (1.1 - k0) * d; return `rgb(${hex(c).map((v, i) => Math.min(255, Math.round(v * q + (1 - q) * [18, 10, 34][i] * .5)))})` };
  const trace = a => { g.beginPath(); a.forEach((p, i) => g[i ? 'lineTo' : 'moveTo'](p[0], p[1])); g.closePath() };
  const face = (a, c, n, both) => { const p = a.map(P); if (!both) { let s = 0; p.forEach((q, i) => { const r = p[(i + 1) % p.length]; s += q[0] * r[1] - r[0] * q[1] }); if (s < 0) return } F.push({ p, f: n ? lit(c, n) : c, z: p.reduce((s, q) => s + q[2], 0) / p.length }) };
  const flush = (w = 1.2) => { F.sort((a, b) => b.z - a.z).forEach(({ p, f }) => { trace(p); g.fillStyle = g.strokeStyle = f; g.lineWidth = w; g.lineJoin = 'round'; g.fill(); g.stroke() }); F = [] };
  const box = (x, y, z, w, h, d, c, r = 0) => { const s = Math.sin(r), o = Math.cos(r), q = (a, b, e) => [x + a * o - e * s, y + b, z + a * s + e * o], N = (a, b, e) => [a * o - e * s, b, a * s + e * o], a = w / 2, e = d / 2, col = Array.isArray(c) ? c : [c, c, c];
    [[[-a, 0, -e], [-a, h, -e], [a, h, -e], [a, 0, -e], [0, 0, -1], 0], [[a, 0, e], [a, h, e], [-a, h, e], [-a, 0, e], [0, 0, 1], 0], [[-a, h, -e], [-a, h, e], [a, h, e], [a, h, -e], [0, 1, 0], 1], [[a, 0, -e], [a, h, -e], [a, h, e], [a, 0, e], [1, 0, 0], 2], [[-a, 0, e], [-a, h, e], [-a, h, -e], [-a, 0, -e], [-1, 0, 0], 2]].forEach(f => face(f.slice(0, 4).map(p => q(...p)), col[f[5]], N(...f[4]))) };
  const rod = (x, y, z, r, h, c, top = c, r2 = r, n = 40) => { const at = (i, R, Y) => [x + Math.cos(i / n * 6.2832) * R, Y, z + Math.sin(i / n * 6.2832) * R]; for (let i = 0; i < n; i++) { const m = (i + .5) / n * 6.2832; face([at(i, r, y), at(i, r2, y + h), at(i + 1, r2, y + h), at(i + 1, r, y)], c, [Math.cos(m), 0, Math.sin(m)]) } face([...Array(n)].map((_, i) => at(-i, r2, y + h)), top, [0, 1, 0], 1) };
  const ball = (x, y, z, r, c, sx = 1, sy = 1) => { const p = P([x, y, z]), R = r / p[2] * C.zoom, [a, b, e] = hex(c), u = g.createRadialGradient(p[0] - R * .35, p[1] - R * .45, R * .05, p[0], p[1], R * 1.02); u.addColorStop(0, `rgb(${[a, b, e].map(v => Math.min(255, v + 95))})`); u.addColorStop(.35, c); u.addColorStop(.85, `rgb(${[a, b, e].map(v => v * .52 | 0)})`); u.addColorStop(1, `rgb(${[a, b, e].map(v => v * .72 | 0)})`); g.save(); g.translate(p[0], p[1]); g.scale(sx, sy); g.translate(-p[0], -p[1]); g.fillStyle = u; g.beginPath(); g.arc(p[0], p[1], R, 0, 7); g.fill(); g.restore() };
  const shade = (pts, a = .3, blur = 7, c = '40,20,30', y0 = 0) => { const q = pts.map(([x, y, z]) => P([x - LN[0] / LN[1] * (y - y0), y0, z - LN[2] / LN[1] * (y - y0)])).sort((a, b) => a[0] - b[0] || a[1] - b[1]), half = l => { const h = []; for (const p of l) { while (h.length > 1 && (h[h.length - 1][0] - h[h.length - 2][0]) * (p[1] - h[h.length - 2][1]) - (h[h.length - 1][1] - h[h.length - 2][1]) * (p[0] - h[h.length - 2][0]) <= 0) h.pop(); h.push(p) } return h.slice(0, -1) }; g.save(); g.filter = `blur(${blur}px)`; trace([...half(q), ...half([...q].reverse())]); g.fillStyle = `rgba(${c},${a})`; g.fill(); g.restore() };
  const cube8 = (x, y, z, w, h, d) => [-1, 1].flatMap(a => [0, 1].flatMap(b => [-1, 1].map(e => [x + a * w / 2, y + b * h, z + e * d / 2])));
  // Paint flat artwork onto a plane: o is its top left, u and v run along its width and height, in world units per pixel.
  const decal = (o, u, v, W, H, draw) => { const at = (a, b) => P(o.map((c, i) => c + u[i] * a + v[i] * b)), m = at(W / 2, H / 2), x = at(W / 2 + W / 4, H / 2), x2 = at(W / 4, H / 2), y = at(W / 2, H * .75), y2 = at(W / 2, H * .25), a = (x[0] - x2[0]) / (W / 2), b = (x[1] - x2[1]) / (W / 2), c = (y[0] - y2[0]) / (H / 2), d = (y[1] - y2[1]) / (H / 2); g.save(); g.transform(a, b, c, d, m[0] - a * W / 2 - c * H / 2, m[1] - b * W / 2 - d * H / 2); draw(g); g.restore() };
  const OR = '#ff7a1a', BL = '#1f7bff', H0 = 2.85, D0 = 1.9, X = [-3.3, -1.1, 1.1, 3.3], lerpC = (a, b, q) => '#' + hex(a).map((v, i) => Math.round(mix(v, hex(b)[i], q)).toString(16).padStart(2, '0')).join('');
  const label = (s, x, c, q, al) => { if (q <= 0) return; g.save(); g.globalAlpha = q; g.font = '800 66px Outfit'; g.letterSpacing = '-2px'; g.textAlign = al; g.fillStyle = c; g.fillText(s, x, 432 + (1 - q) * 18); g.restore() };
  return t => {
    cam(mix(-.2, .16, io(t, 0, 3.2)), .2, 11.4, [0, 1.2, 0], 930, 400, 204);
    let q = g.createRadialGradient(400, 190, 40, 400, 220, 520); q.addColorStop(0, '#f3f4f5'); q.addColorStop(1, '#b4babf'); g.fillStyle = q; g.fillRect(0, 0, 800, 450);
    shade(cube8(0, 0, 0, 7, H0, D0), .34, 14, '30,36,44'); shade(cube8(0, 0, 0, 7, .1, D0 + .1), .5, 4, '30,36,44');
    const f = D0 / 2, w = .13, gap = 1.12;
    // inside
    face([[-3.5, .16, f - .15], [-3.5, H0, f - .15], [3.5, H0, f - .15], [3.5, .16, f - .15]], '#4d565d', [0, 0, -1], 1); flush();
    [[-2.2, OR, .8], [0, '#dfe6ea', .3], [2.2, BL, .9]].forEach(([x, c, a]) => { const p = P([x, 1.35, f - .15]), r = g.createRadialGradient(p[0], p[1], 5, p[0], p[1], 125), [A, B, E] = hex(c); r.addColorStop(0, `rgba(${A},${B},${E},${a})`); r.addColorStop(1, `rgba(${A},${B},${E},0)`); g.fillStyle = r; trace([[x - 1.05, .16, f - .15], [x - 1.05, H0, f - .15], [x + 1.05, H0, f - .15], [x + 1.05, .16, f - .15]].map(P)); g.fill() });
    box(0, 0, 0, 7.2, .16, D0, ['#e9ecee', '#a2abb1', '#c7cdd1']); flush();
    // the thing we follow
    const go = [[.55, -6.6], [1.0, -2.2], [1.3, -2.2], [1.58, 0], [1.85, 0], [2.08, 2.2], [2.36, 2.2], [2.68, 4.22], [9, 4.22]]; let x = -6.6; for (let i = 1; i < go.length; i++) if (t >= go[i - 1][0]) x = mix(go[i - 1][1], go[i][1], io(t, go[i - 1][0], go[i][0] - go[i - 1][0]));
    const press = io(t, 1.02, .12) - io(t, 1.2, .14), flat = io(t, 1.05, .1), dye = io(t, 1.62, .22), sq = io(t, 2.12, .1), clamp = io(t, 2.08, .12) - io(t, 2.26, .14), y0 = .16;
    // press, lamp and clamps hang from the roof
    const walls = [X[0], X[1], X[2], X[3]];
    const wall = i => { box(walls[i], gap, 0, w, H0 - gap, D0, ['#eef0f1', '#c4cacf', i < 2 ? '#6e777e' : '#8d969c']); flush() };
    const pc = mix(1.55, .56, press); wall(0); wall(1); wall(3); wall(2);
    rod(-2.2, pc + .2, 0, .13, H0 - pc - .2, '#c9ced2'); flush(); rod(-2.2, pc, 0, .62, .24, '#dfe3e5', '#f4f5f6'); flush();
    rod(0, 1.75, 0, .5, .6, '#e3e6e8', '#e3e6e8', .16); flush(); rod(0, 2.35, 0, .1, .5, '#c9ced2'); flush(); if (t > 1.5 && t < 2) { const a = P([-.38, 1.75, 0]), b = P([.38, 1.75, 0]), c = P([.8, .16, 0]), d = P([-.8, .16, 0]), u = g.createLinearGradient(0, a[1], 0, c[1]); const A = Math.sin(cl((t - 1.5) / .5) * Math.PI); u.addColorStop(0, `rgba(70,150,255,${.95 * A})`); u.addColorStop(1, `rgba(70,150,255,${.25 * A})`); trace([a, b, c, d]); g.fillStyle = u; g.fill() }
    const back = io(t, 2.7, .15), c = lerpC(OR, BL, dye), thing = () => { const R = .46; if (x > -5) shade(cube8(x, y0, 0, .8, .12, .8), .42, 5, '20,26,34', y0); if (!flat) ball(x, y0 + R, 0, R, c); else if (sq < .02) { rod(x, y0, 0, mix(.46, .62, flat), mix(.9, .34, flat), c, c); flush() } else { const s = mix(.5, .86, sq); box(x, y0, 0, mix(1, .86, sq), mix(.34, .86, sq), mix(1, .86, sq), c, .35 * io(t, 2.4, .3)); flush() } };
    { const y = mix(1.75, .16 + .86, clamp); rod(2.2, y + .3, 0, .13, H0 - y - .3, '#c9ced2'); flush(); [[-1, .62], [1, .62]].forEach(([d]) => { box(2.2 + d * .5, y - .34, .1, .14, .42, .9, ['#eef0f1', '#d8dcdf', '#8d969c']); flush() }); box(2.2, y, 0, 1.2, .3, 1.1, ['#eef0f1', '#fafbfb', '#b4bcc1']); flush() }
    thing(); if (back > 0) { shade(cube8(-4.2, 0, 0, .8, .12, .8), .42 * back, 5, '20,26,34'); g.globalAlpha = back; ball(-4.2, .5, 0, .5, OR); g.globalAlpha = 1 }
    if (x > 2.45 && x < 3.7) { wall(3); }
    // roof and the cut edge
    box(0, H0, 0, 7.2, .2, D0, ['#fbfcfc', '#dfe3e5', '#b9c0c5']); flush();
    // the front comes off in one piece
    const off = io(t, .2, .55) - io(t, 2.72, .36); if (off < .999) { const z = -f - .06 - off * .8, y = -off * 4.6; box(0, y + .02, z, 7.2, H0 + .16, .12, ['#c9cfd3', '#e4e7e9', '#b3babf']); flush(); [[-3.35, .2], [3.35, .2], [-3.35, 2.35], [3.35, 2.35]].forEach(([a, b]) => { const p = P([a, y + b, z - .07]); g.fillStyle = '#7f898f'; g.beginPath(); g.arc(p[0], p[1], 5, 0, 7); g.fill() }); const a = P([-1.2, y + 1.34, z - .07]), b = P([1.2, y + 1.34, z - .07]); g.strokeStyle = '#8b959b'; g.lineWidth = 12; g.lineCap = 'round'; g.beginPath(); g.moveTo(a[0], a[1]); g.lineTo(b[0], b[1]); g.stroke() }
    label('40 in', 34, '#e8620a', k(t, .6, .3) , 'left'); label('1 out', 766, '#1766e0', k(t, 1.5, .3) , 'right');
  };
};
