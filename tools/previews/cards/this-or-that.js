// best 2.35
// One big half-round gauge. He is the pivot, and his head goes where the needle goes.
PREVIEWS['this-or-that'] = () => {
  const c = document.createElement('canvas'); c.width = 800; c.height = 450; c.style.cssText = 'position:absolute;left:0;top:0'; S.append(c); const g = c.getContext('2d');
  const o = a => `drop-shadow(${a} #161616) `, m = me(S, 'left:268px;top:196px;width:264px;transform-origin:50% 90%;filter:' + o('4px 0 0') + o('-4px 0 0') + o('0 -4px 0') + o('2px 2px 0'));
  const X = 400, Y = 446, B = '#3d8bff', C = '#ff6f59', INK = '#161616';
  let f = 0; const j = i => { const v = Math.sin((i + 1) * 91.7 + f * 37.3) * 4375.5; return (v - Math.floor(v) - .5) * 3.4 };
  const line = (pts, w, fill, close = true, s = 0) => { g.beginPath(); pts.forEach(([x, y], i) => g[i ? 'lineTo' : 'moveTo'](x + j(i + s), y + j(i + s + 50))); if (close) g.closePath(); if (fill) { g.fillStyle = fill; g.fill() } g.lineWidth = w; g.lineJoin = g.lineCap = 'round'; g.strokeStyle = INK; g.stroke() };
  const P = (r, a) => [X + Math.sin(a) * r, Y - Math.cos(a) * r], arc = (r, a, b, n = 16) => [...Array(n + 1)].map((_, i) => P(r, a + (b - a) * i / n));
  const win = (x, y, w, h, r, q, s) => { g.save(); g.translate(x, y); g.rotate(r); line([[-w / 2, -h / 2], [w / 2, -h / 2], [w / 2, h / 2], [-w / 2, h / 2]], 5, '#fff', true, s); g.fillStyle = q; g.fillRect(-w / 2 + 4, -h / 2 + 4, w - 8, h * .26); line([[-w / 2, -h * .2], [w / 2, -h * .2]], 4, 0, false, s + 9); g.restore() };
  const text = (s, x, y, z, r, q = '#fff') => { g.save(); g.translate(x, y); g.rotate(r + j(3) * .004); g.font = `900 ${z}px "Chalkboard SE","Marker Felt",Outfit`; g.textAlign = 'center'; g.textBaseline = 'middle'; g.lineJoin = 'round'; g.lineWidth = z * .17; g.strokeStyle = INK; g.strokeText(s, 0, 0); g.fillStyle = q; g.fillText(s, 0, 0); g.restore() };
  const spring = (t, a, from, to) => { const d = t - a; return d < 0 ? from : to + (from - to) * Math.exp(-d * 8) * Math.cos(d * 17) };
  return t => {
    f = (t > .15) + (t > 1) + (t > 1.6); g.fillStyle = '#fff'; g.fillRect(0, 0, 800, 450);
    t = Math.floor(t * 6 + .01) / 6; let a = spring(t, .15, 0, -.72); if (t > 1) a = spring(t, 1, -.72, -.3); if (t > 1.6) a = spring(t, 1.6, -.3, .82); if (t > 2.3) a = .82; else if (t > .85 && t <= 1) a = -.72;
    const L = a < -.05, H = 1.545;
    line([...arc(428, -H, 0), ...arc(232, 0, -H)], 9, L ? B : '#a9ccff', true, 1); line([...arc(428, 0, H), ...arc(232, H, 0)], 9, L ? '#ffc4b9' : C, true, 60);
    for (let i = -7; i <= 7; i++) if (i) line([P(424, i * .2), P(i % 2 ? 404 : 390, i * .2)], 6, 0, false, i + 20);
    [[-.98, 322, -.3], [-.86, 356, .2], [-.76, 312, .34], [-.62, 352, -.2], [-.48, 312, .12], [-.36, 350, .3], [-.22, 312, -.24]].forEach(([q, r, z], i) => { const [x, y] = P(r, q), b = L ? Math.sin(f * 2 + i * 2) * 4 : 0; win(x, y + b, 74, 56, z, ['#ffcf3f', '#ff6f59', '#46c08a'][i % 3], i * 7) });
    const s = L ? 1 : 1 + .05 * (f % 2), [wx, wy] = P(330, .42); win(wx, wy, 122 * s, 92 * s, .12, '#ffcf3f', 77);
    text('40', ...P(326, -1.24), L ? 118 : 96, -.12); text('1', ...P(326, 1.2), L ? 104 : 136, .1);
    const [p, q] = [P(388, a), P(120, a)], n = [Math.cos(a), Math.sin(a)]; line([p, [q[0] + n[0] * 19, q[1] + n[1] * 19], [q[0] - n[0] * 19, q[1] - n[1] * 19]], 7, '#ffcf3f', true, 5);
    if (Math.abs(t - 1.75) < .12 || Math.abs(t - .27) < .12) for (const d of [1, 2, 3]) { const z = a > 0 ? -1 : 1; line([P(370, a + z * d * .1), P(280 + d * 18, a + z * d * .1)], 5, 0, false, d) }
    m.style.transform = `rotate(${a * 13}deg) translateX(${a * 14}px)`;
  };
};
