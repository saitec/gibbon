// best 2.75
PREVIEWS['bead-swarm'] = () => {
  // About 800 beads in rings, each a real place in 3D, drawn back to front. The plate and the camera never move.
  const c = document.createElement('canvas'); c.width = 800; c.height = 450; c.style.cssText = 'position:absolute;inset:0'; S.append(c); const x = c.getContext('2d');
  const rnd = i => {const v = Math.sin(i * 127.1 + 11.7) * 43758.5453; return v - Math.floor(v)};
  const beads = []; let n = 0;
  for (let r = 0; r < 14; r++) {const many = r ? Math.round(r * 6.28) : 1; for (let j = 0; j < many; j++) beads.push({r, a: j / many * 6.2832 + r * .13, i: n++, many})}
  // The second shape, hidden in the middle: a small house of yellow beads.
  const house = [], u = .345; for (let y = 0; y < 4; y++) for (let a = -3; a <= 3; a++) for (let b = -2; b <= 2; b++) {if (Math.abs(a) < 3 && Math.abs(b) < 2) continue; if (b === 2 && a === 0 && y < 3) continue; house.push([a * u, y * u, b * u, 1])}
  for (let y = 4; y < 7; y++) for (let a = y - 6; a <= 6 - y; a++) house.push([a * u, y * u * .95, 2 * u, 1]);
  for (let y = 0; y < 5; y++) for (const s of y === 4 ? [1] : [-1, 1]) for (let b = -3; b <= 3; b++) house.push([s * (4 - y) * u, (3.7 + y * .92) * u, b * u * .92, 5]);
  // One picture per colour step: light from the upper left, a small highlight, a warm rim.
  const ramp = [[255, 214, 48], [255, 190, 34], [255, 150, 30], [250, 104, 30], [232, 58, 34], [186, 24, 34]], balls = [];
  for (let q = 0; q < 24; q++) for (let d = 0; d < 6; d++) {const v = q / 23 * 5, i = Math.min(4, Math.floor(v)), col = ramp[i].map((a, k) => mix(a, ramp[i + 1][k], v - i)), dim = mix(1, .3, d / 5), e = document.createElement('canvas'); e.width = e.height = 48; const w = e.getContext('2d'), rgb = m => `rgb(${col.map((a, k) => Math.min(255, a * (m < 1 ? m ** [.7, 1.15, 1.2][k] : m) * dim ** [.8, 1.15, 1.2][k]) | 0)})`, f = w.createRadialGradient(17, 14, 1, 24, 24, 23.5);
    f.addColorStop(0, rgb(1.25)); f.addColorStop(.4, rgb(1)); f.addColorStop(.8, rgb(.62)); f.addColorStop(1, rgb(.4)); w.fillStyle = f; w.beginPath(); w.arc(24, 24, 23, 0, 7); w.fill(); w.fillStyle = `rgba(255,255,255,${.7 * dim})`; w.beginPath(); w.ellipse(16, 13, 4.6, 3.4, -.6, 0, 7); w.fill(); (balls[q] = balls[q] || [])[d] = e}
  const tilt = .66, cs = Math.cos(tilt), sn = Math.sin(tilt), at = (X, Y, Z) => {const z = Z * cs + Y * sn, y = Y * cs - Z * sn, f = 900 / (17 - z); return [400 + X * f, 300 - y * f, f, z]};
  const w = add(`left:0;right:0;top:22px;${H}font-size:76px;color:#f4efe6`); w.className = 'c';
  const plate = (r, y, fill) => {const [px, py, f] = at(0, y, 0); x.fillStyle = fill; x.beginPath(); x.ellipse(px, py, r * f, r * f * sn, 0, 0, 7); x.fill()};
  return t => {
    const g = x.createRadialGradient(400, 250, 40, 400, 250, 470); g.addColorStop(0, '#25211f'); g.addColorStop(1, '#08080a'); x.fillStyle = g; x.fillRect(0, 0, 800, 450);
    plate(5.5, -.35, '#4a4744'); const h = x.createLinearGradient(140, 160, 640, 420); h.addColorStop(0, '#d9d4cc'); h.addColorStop(1, '#8d8882'); plate(5.5, 0, h); const h2 = x.createLinearGradient(140, 160, 640, 420); h2.addColorStop(0, '#bcb7b0'); h2.addColorStop(1, '#a19c95'); plate(5.25, 0, h2);
    const bob = .88 - .76 * io(t, .3, .26), sink = io(t, .84, .42), open = io(t, 1.25, .5), list = [];
    for (const b of beads) {const s = b.r / 13, q = Math.max(0, s - .0);
      let R = b.r * .328, y = .35 + bob * (1 - sink) + sink * (.25 + 2 * s ** 2.4) + .1 * Math.sin(b.r * .9) * sink * (1 - open);
      // it opens like a flower: the rows pull apart, the rim leans out, waves run round it
      R = mix(R, 1.75 + s * 3.2, open); y = mix(y, .12 + 1.45 * s ** 2.4 + .16 * Math.sin(b.a * 6) * s * s, open); if (b.r < 3) {R = mix(R, 1.75 - (3 - b.r) * .12, open); y = mix(y, .05, open)}
      const a = b.a + open * .5; list.push([Math.cos(a) * R, y, Math.sin(a) * R, s * 23 | 0, .183, b.i, b.r < 3 ? 1 - open : 1])}
    house.forEach(([X, Y, Z, tone], i) => {const q = io(t, 1.3 + i / house.length * .25, .25); if (q > 0) {const co = Math.cos(.55), si = Math.sin(.55); list.push([X * co + Z * si, .17 + Y * q + .04, Z * co - X * si, tone, .19 * cl(q * 3), i, 1])}});
    // soft shadows on the plate first
    x.fillStyle = 'rgba(30,14,8,.07)'; for (const [X, Y, Z, , s, , o] of list) {if (o < .05) continue; const [px, py, f] = at(X + Y * .22, 0, Z + Y * .12), r = (s + Y * .09) * f; if (Math.hypot(X, Z) < 5.4) {x.beginPath(); x.ellipse(px, py, r * 2.6, r * 1.7, 0, 0, 7); x.fill()}}
    list.map(b => [b, at(b[0], b[1], b[2])]).sort((a, b) => a[1][3] - b[1][3]).forEach(([b, [px, py, f]]) => {const r = b[4] * f, deep = Math.max(0, Math.min(5, Math.round((1 - open) * sink * (1 - b[1] / 1.9) * 3.2 + rnd(b[5]) * .8 + (b[3] < 23 && b[2] > 0 ? .4 : 0)))); x.globalAlpha = b[6]; x.drawImage(balls[b[3]][deep], px - r, py - r, r * 2, r * 2)}); x.globalAlpha = 1;
    const two = t > 1.5; w.textContent = two ? 'One place' : 'Forty tabs'; if (t > 1 && !two) w.style.opacity = 1 - k(t, 1, .1); else pop(w, t, two ? 1.5 : -1, .2);
  };
};
