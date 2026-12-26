// best 0.51
// Something is singing. Down through the laptop, down into one tab out of forty, down to the note itself, and back up in one pull.
PREVIEWS['zoom-ladder'] = () => {
  const c = document.createElement('canvas'); c.width = 800; c.height = 450; c.style.cssText = 'position:absolute;inset:0'; S.append(c); const g = c.getContext('2d'), m = me(S, 'display:none');
  const INK = '#2d2a3e', CR = '#f6ead0', TEAL = '#2f8f8a', OR = '#f0682f', PLUM = '#5a4a86', K = 7.2;
  const rr = (x, y, w, h, r, f) => { g.beginPath(); g.roundRect(x, y, w, h, r); g.fillStyle = f; g.fill() }, dot = (x, y, r, f) => { g.beginPath(); g.arc(x, y, r, 0, 7); g.fillStyle = f; g.fill() };
  const note = (x, y, s, f = OR, r = 0) => { g.save(); g.translate(x, y); g.rotate(r); g.scale(s, s); g.fillStyle = g.strokeStyle = f; g.beginPath(); g.ellipse(-9, 20, 13, 10, -.35, 0, 7); g.fill(); g.lineWidth = 6; g.lineCap = 'round'; g.beginPath(); g.moveTo(2, 18); g.lineTo(2, -28); g.quadraticCurveTo(22, -22, 22, -4); g.stroke(); g.restore() };
  // Four places. Each is drawn round 0,0, and 0,0 is the hole you go down next. H is the size of that hole.
  const HO = 62, hole = f => { g.save(); g.shadowColor = '#0007'; g.shadowBlur = 10; dot(0, 0, HO, f); g.restore() };
  const W = [
    t => { g.fillStyle = CR; g.fillRect(-1200, -900, 2400, 1800); rr(-1200, 128, 2400, 900, 0, '#d9a56a'); rr(-1200, 128, 2400, 12, 0, '#bf8a50'); rr(-360, -190, 150, 170, 10, '#a9d3cf'); rr(-290, -190, 9, 170, 0, CR); rr(-360, -110, 150, 9, 0, CR);
      g.drawImage(m, -335, -96, 250, 253); rr(-1200, 146, 2400, 300, 0, '#d9a56a'); rr(-112, -84, 224, 178, 18, INK); rr(-100, -72, 200, 154, 10, TEAL); rr(-150, 94, 300, 22, 11, '#47425e'); rr(250, 20, 10, 110, 5, PLUM); g.fillStyle = PLUM; g.beginPath(); g.moveTo(206, 34); g.lineTo(228, -26); g.lineTo(282, -26); g.lineTo(304, 34); g.fill(); rr(222, 126, 66, 14, 7, PLUM);
      [[150, -70, 1.1], [205, -130, 1.5], [120, -150, 1.25]].forEach(([x, y, s], i) => note(x, y + Math.sin(t * 9 + i * 2) * 7, s, OR, .2)) },
    t => { g.fillStyle = TEAL; g.fillRect(-900, -900, 1800, 1800); for (let y = -4; y <= 4; y++) for (let x = -5; x <= 5; x++) { if (!x && !y) continue; const px = x * 164 + (y % 2 ? 82 : 0), py = y * 122; if (Math.hypot(px, py) < 90) continue; g.save(); g.translate(px, py); g.rotate(((x * 7 + y * 3) % 5) * .022); rr(-60 + 4, -42 + 7, 120, 84, 12, '#1f6b67'); rr(-60, -42, 120, 84, 12, CR); rr(-60, -42, 120, 24, 12, '#cfe3d9'); rr(-44, 0, 80, 16, 4, '#d9cba8'); g.restore() } rr(-116 + 6, -92 + 10, 232, 184, 24, '#1f6b67'); rr(-116, -92, 232, 184, 24, '#fff7e6'); rr(-116, -92, 232, 34, 20, OR); dot(-94, -75, 7, '#fff7e6'); note(92, -44 + Math.sin(t * 9) * 4, .62, OR, .2); note(-88, 58 + Math.sin(t * 9 + 2) * 4, .62, OR, -.2) },
    t => { g.fillStyle = OR; g.fillRect(-900, -900, 1800, 1800); for (let i = 5; i > 0; i--) dot(0, 0, 96 + i * 62, i % 2 ? '#f0682f' : '#f8874f'); dot(0, 0, 132, INK); dot(0, 0, 118, '#47425e'); for (let i = 0; i < 16; i++) dot(Math.cos(i * .3927) * 97, Math.sin(i * .3927) * 97, 6, INK); },
    t => { g.fillStyle = PLUM; g.fillRect(-900, -900, 1800, 1800); const b = Math.abs(Math.sin(t * 13)); [178, 142, 106].forEach((r, i) => { g.lineWidth = 10; g.strokeStyle = ['#7666a4', '#8f7fbd', '#b9abdf'][i]; g.beginPath(); g.arc(0, 0, r * .98 + b * 9, 0, 7); g.stroke() }); g.save(); g.scale(1 + b * .07, 1 - b * .07); note(-6, -2, 2.900, '#ffd9a0'); dot(-36, 50, 5, INK); dot(-14, 46, 5, INK); g.strokeStyle = INK; g.lineWidth = 5; g.beginPath(); g.ellipse(-24, 62, 8, 5 + b * 5, 0, 0, 7); g.fillStyle = INK; g.fill(); g.restore() },
  ];
  const ease = x => x < .5 ? 2 * x * x : 1 - (-2 * x + 2) ** 2 / 2;
  return t => {
    const z = t < 2.3 ? mix(0, 1, ease(cl((t - .36) / .5))) + mix(0, 1, ease(cl((t - .85) / .6))) + mix(0, 1, ease(cl((t - 1.45) / .55))) : 3 * (1 - io(t, 2.3, .72));
    const lay = i => { const s = 1.18 * K ** (z - i); if (s < .02) return; g.save(); g.scale(s, s); W[i](t); if (i < 3) hole('#0000'); g.restore();
      if (i < 3) { const r = HO * s; if (r > 5) { g.save(); g.beginPath(); g.arc(0, 0, r, 0, 7); g.clip(); lay(i + 1); g.lineWidth = Math.max(8, r * .16); g.strokeStyle = '#1d182c55'; g.filter = `blur(${Math.min(14, r * .08)}px)`; g.beginPath(); g.arc(0, -r * .03, r + r * .01, 0, 7); g.stroke(); g.restore(); g.beginPath(); g.arc(0, 0, r, 0, 7); g.lineWidth = Math.min(16, 5 + r * .035); g.strokeStyle = '#fffaf0'; g.stroke() } } };
    g.fillStyle = CR; g.fillRect(0, 0, 800, 450); g.save(); g.translate(400, 225); const top = Math.max(0, Math.min(3, Math.floor(z) - 1)); lay(top); g.restore();
  };
};
