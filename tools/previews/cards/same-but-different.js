// best 2.45
// Two people, same head, same night. Lift the lids and only one thing differs.
PREVIEWS['same-but-different'] = () => {
  add('opacity:0;font-weight:800', 'Outfit'); // so the font is in before the canvas needs it
  const c = document.createElement('canvas'); c.width = 800; c.height = 450; c.style.cssText = 'position:absolute;left:0;top:0'; S.append(c); const g = c.getContext('2d');
  const Q = ['#e4573d', '#3f7fd6', '#38a37a', '#8d6bd0', '#e58fb0'], rr = (x, y, w, h, r, q) => { g.beginPath(); g.roundRect(x, y, w, h, r); g.fillStyle = q; g.fill() };
  const el = (x, y, a, b, q, s = 0, e = 7) => { g.beginPath(); g.ellipse(x, y, a, b, 0, s, e); if (q) { g.fillStyle = q; g.fill() } };
  const tab = (x, y, w, r, q, full) => { g.save(); g.translate(x, y); g.rotate(r); rr(-w / 2 - 2, -w * .37 - 2, w + 4, w * .74 + 4, w * .13 + 2, '#26304a'); rr(-w / 2, -w * .37, w, w * .74, w * .12, full ? q : '#fff'); g.save(); g.beginPath(); g.roundRect(-w / 2, -w * .37, w, w * .24, [w * .12, w * .12, 0, 0]); g.fillStyle = full ? '#fff' : q; g.fill(); g.restore(); rr(-w * .36, w * .02, w * .5, w * .08, 2, '#c4ccd8'); rr(-w * .36, w * .17, w * .7, w * .08, 2, '#c4ccd8'); g.restore() };
  const man = (x, t, bad, night, lift) => {
    const y = 262, R = 122, skin = night ? bad ? '#7f9fd0' : '#4d6399' : '#a9bfdc', coat = night ? bad ? '#4a68a6' : '#2c3e72' : '#2f62ad', line = night ? '#0c1433' : '#26304a';
    g.lineWidth = 8; g.strokeStyle = line; g.lineCap = 'round';
    g.beginPath(); g.moveTo(x - 160, 470); g.bezierCurveTo(x - 160, 372, x - 90, 366, x, 366); g.bezierCurveTo(x + 90, 366, x + 160, 372, x + 160, 470); g.fillStyle = coat; g.fill(); g.stroke();
    if (night || lift < .01) { el(x, y, R, R, skin); g.stroke() } else {
      const cut = y - 8, top = lift * 104;
      // the back of the open bowl, what's inside, the front of the bowl, then the lid
      el(x, cut, R, 30, '#8fa0b8'); g.stroke(); g.save(); g.beginPath(); g.rect(x - 200, -200, 400, 200 + cut); g.ellipse(x, cut, R - 4, 27, 0, 0, Math.PI); g.clip();
      if (bad) for (let i = 0; i < 40; i++) { const h = Math.sin(i * 77.7) * 999, u = h - Math.floor(h), row = Math.floor(i / 8), px = (i % 8 - 3.5) * 27 * (1 - row * .1) + u * 10, py = 14 - row * 24 + Math.sin(Math.floor(t * 6) * 2 + i * 1.9) * 4; tab(x + px, cut + mix(80, py, cl(lift * 1.2 - row * .04)), 50, (u - .5) * 1.1 + Math.sin(Math.floor(t * 6) * 2 + i) * .08, Q[i % 5], true) }
      else tab(x, cut - mix(-60, 38, lift), 112, 0, '#ffc21f');
      g.restore();
      g.beginPath(); g.ellipse(x, cut, R, 30, 0, 0, Math.PI); g.arc(x, y, R, Math.PI - .05, .05, true); g.closePath(); g.fillStyle = skin; g.beginPath(); g.moveTo(x - R, cut); g.ellipse(x, cut, R, 30, 0, Math.PI, 0, true); g.arc(x, y, R, 0, Math.PI); g.closePath(); g.fill(); g.stroke();
      g.save(); g.translate(x + (bad ? -8 : 0), cut - top - (bad ? 30 : 0) + (bad ? Math.sin(t * 15) * 3 : 0)); g.rotate(bad ? -.16 : 0); g.beginPath(); g.ellipse(0, 0, R, 30, 0, Math.PI, 0, true); g.bezierCurveTo(R, -72, R * .6, -116, 0, -116); g.bezierCurveTo(-R * .6, -116, -R, -72, -R, 0); g.fillStyle = skin; g.fill(); g.stroke(); g.restore();
    }
    const ey = night || lift < .01 ? y + 8 : y + 48, ink = night ? '#0c1433' : '#26304a';
    if (bad) { for (const s of [-1, 1]) { el(x + s * 40, ey, 23, 25, '#fff'); g.lineWidth = 5; g.stroke(); el(x + s * 40 + Math.sin(t * 11) * 7, ey + 2, 8, 9, ink) } g.lineWidth = 7; g.beginPath(); for (let i = 0; i < 7; i++) g[i ? 'lineTo' : 'moveTo'](x - 30 + i * 10, ey + 44 + (i % 2 ? 6 : -2)); g.stroke() }
    else { g.lineWidth = 7; for (const s of [-1, 1]) { g.beginPath(); g.arc(x + s * 40, ey - 4, 16, .35, 2.8); g.stroke() } g.beginPath(); g.arc(x, ey + 24, 26, .5, 2.64); g.stroke() }
  };
  return t => {
    const night = t < 1, lift = io(t, 1.25, .5), G = g.createLinearGradient(0, 0, 0, 450); G.addColorStop(0, night ? '#0b1238' : '#f4f6f9'); G.addColorStop(1, night ? '#1d2a66' : '#dde4ec'); g.fillStyle = G; g.fillRect(0, 0, 800, 450);
    if (night) { for (let i = 0; i < 26; i++) el(i * 173 % 800, i * 61 % 220, 2.2, 2.2, '#cfdcff'); el(400, 92, 44, 44, '#ffe9a8'); el(420, 80, 40, 40, '#10194a'); const w = g.createRadialGradient(200, 470, 20, 200, 430, 330); w.addColorStop(0, '#9cc6ffb0'); w.addColorStop(1, '#9cc6ff00'); g.fillStyle = w; g.fillRect(0, 0, 500, 450) }
    man(190, t, true, night, lift); man(610, t, false, night, lift);
    g.textAlign = 'center'; g.textBaseline = 'middle';
    if (night) { g.fillStyle = '#cfdcff'; [0, 1, 2].forEach(i => { const u = (t * .7 + i / 3) % 1; g.globalAlpha = Math.sin(u * 3.14); g.font = `800 ${34 + u * 40}px Outfit`; g.fillText('z', 690 + u * 50, 170 - u * 110) }); g.globalAlpha = 1 }
    else { const q = k(t, 1.02, .25); g.save(); g.translate(400, 236); g.scale(mix(.6, 1, q), mix(.6, 1, q)); g.font = '900 250px Outfit'; g.fillStyle = '#ffc21f'; g.lineWidth = 12; g.strokeStyle = '#26304a'; g.lineJoin = 'round'; g.strokeText('?', 0, 0); g.fillText('?', 0, 0); g.restore() }
  };
};
