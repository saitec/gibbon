// best 1.35
// A heavy chain with one bent paperclip in it. It goes, and the town behind it goes dark, one street at a time.
PREVIEWS['weak-link'] = () => {
  const c = document.createElement('canvas'); c.width = 800; c.height = 450; c.style.cssText = 'position:absolute;left:0;top:0'; S.append(c); const g = c.getContext('2d');
  const rnd = i => { const v = Math.sin(i * 127.1 + 3) * 43758.5; return v - Math.floor(v) }, SNAP = 1.4;
  const town = []; for (let L = 0; L < 2; L++) for (let x = -10, i = 0; x < 800; i++) { const w = 66 + rnd(i + L * 40) * 46, h = (L ? 150 : 250) + rnd(i * 3 + L * 9) * 90; town.push({ L, x, w, h, i }); x += w + (L ? 6 : 2) }
  const link = (x, y, r) => { g.save(); g.translate(x, y); g.rotate(r); const p = (w, q, o = 0) => { g.beginPath(); g.roundRect(-84, -46 + o, 168, 92, 46); g.lineWidth = w; g.strokeStyle = q; g.stroke() }; p(38, '#0a0d14'); p(30, '#4b5568'); p(20, '#77849b', -3); p(8, '#b9c6da', -7); p(3, '#f3f7ff', -9); g.restore() };
  const bar = (x, y, r, w = 150) => { g.save(); g.translate(x, y); g.rotate(r); for (const [z, q, o] of [[42, '#0a0d14', 0], [34, '#414b5e', 0], [22, '#6d7a91', -4], [9, '#b3c0d5', -8], [3, '#f3f7ff', -10]]) { g.beginPath(); g.moveTo(-w / 2 + 20, o); g.lineTo(w / 2 - 20, o); g.lineCap = 'round'; g.lineWidth = z; g.strokeStyle = q; g.stroke() } g.restore() };
  const clip = (d, w, q, o) => { g.lineWidth = w; g.strokeStyle = q; g.lineCap = g.lineJoin = 'round'; g.save(); g.translate(0, o); g.stroke(new Path2D(d)); g.restore() };
  return t => {
    const pull = Math.ceil(cl(t / SNAP) * 5) / 5, gone = t - SNAP, dark = cl(gone / 1.1), G = g.createLinearGradient(0, 0, 0, 400), D = Math.ceil(cl(gone / .9) * 5) / 5;
    const m = (a, b) => `rgb(${a.map((v, i) => Math.round(mix(v, b[i], D)))})`;
    G.addColorStop(0, m([43, 34, 84], [6, 8, 18])); G.addColorStop(.55, m([196, 84, 88], [16, 18, 36])); G.addColorStop(1, m([255, 172, 88], [28, 26, 48])); g.fillStyle = G; g.fillRect(0, 0, 800, 450);
    for (const b of town) { const y = 450 - b.h - (b.L ? 0 : 0); g.fillStyle = b.L ? m([29, 26, 52], [5, 6, 13]) : m([84, 48, 84], [11, 12, 26]); g.fillRect(b.x, y, b.w, b.h); const on = gone < .1 + (b.x + 40) / 800 * .95;
      for (let r = 0; r < b.h / 46; r++) for (let q = 0; q < Math.floor(b.w / 32); q++) if (rnd(b.i * 31 + r * 7 + q * 3 + b.L) > .3) { g.fillStyle = on ? b.L ? '#ffd56b' : '#ffb45e' : '#10142a'; g.fillRect(b.x + 9 + q * 32, y + 16 + r * 46, 17, 24) } }
    const s = pull ** 2 * 16, sh = gone < 0 ? (t % (SNAP / 5) < .1 ? 5 * pull : 0) : 0, f = Math.max(0, gone), fall = f * f * 620, sw = Math.min(1.25, f * 2.6);
    const side = d => { g.save(); if (d < 0) { g.translate(-s, 0); g.translate(-60, 215); g.rotate(sw * .75); g.translate(60 - f * 60, -215) } else { g.translate(s, 0); g.translate(860, 215); g.rotate(-sw * .75); g.translate(-860 + f * 60, -215) }
      const C = 400; link(C + d * 330, 215, 0); bar(C + d * 238, 215, 0); if (f > 0) bar(C + d * 440, 215, 0); else bar(C + d * 425, 215, 0); g.restore() };
    // the paperclip: neat at first, then pulled straight, then two bits
    const w = 186 + s, h = 42 - pull * 14, hot = `rgb(255,${Math.round(mix(74, 150, pull))},${Math.round(mix(52, 60, pull))})`;
    if (gone < 0) { side(-1); side(1); g.save(); g.translate(400, 215 + sh); const d = `M${-w * .35} ${h * .5}H${w * .55}a${h * .75} ${h * .75} 0 0 0 0 ${-h * 1.5}H${-w * .8}a${h} ${h} 0 0 0 0 ${h * 2.1}H${w * .8}a${h * 1.25} ${h * 1.3} 0 0 0 0 ${-h * 2.65}H${-w * .3}`; if (pull > .5) { g.shadowColor = '#ff3b1f'; g.shadowBlur = 46 * (pull - .5) * 2 } clip(d, 17, '#3a0a10', 0); g.shadowBlur = 0; clip(d, 11, hot, 0); clip(d, 3.5, '#ffe3d2', -2.5); g.restore();
      if (pull > .45) for (let i = 0; i < 9; i++) { const a = rnd(i + Math.floor(t * 6)) * 6.28, r = 58 + rnd(i * 5 + Math.floor(t * 6)) * 50 * pull; g.beginPath(); g.moveTo(400 + Math.cos(a) * r, 215 + Math.sin(a) * r * .8); g.lineTo(400 + Math.cos(a) * (r + 24), 215 + Math.sin(a) * (r + 24) * .8); g.lineWidth = 5; g.strokeStyle = '#ffe08a'; g.stroke() } }
    else { side(-1); side(1); for (const d of [-1, 1]) { g.save(); g.translate(400 + d * (50 + f * 190), 215 - f * 210 + fall); g.rotate(d * f * 7); const q = `M${-50 * d} -20H${30 * d}a24 24 0 0 ${d > 0 ? 1 : 0} 0 46H${-34 * d}`; clip(q, 17, '#3a0a10', 0); clip(q, 11, '#ff5a3c', 0); clip(q, 3.5, '#ffe3d2', -2.5); g.restore() }
      if (gone < .12) { const r = g.createRadialGradient(400, 215, 10, 400, 215, 330); r.addColorStop(0, '#fff'); r.addColorStop(.3, '#ffd36bcc'); r.addColorStop(1, '#ff6a2a00'); g.fillStyle = r; g.fillRect(0, 0, 800, 450) } }
    const say = gone < 0 ? 'ONE GOES' : 'ALL GO', q = gone < 0 ? k(t, .15, .25) : k(gone, .55, .25); if (gone < 0 || gone > .55) { g.save(); g.translate(400, 398); g.scale(mix(1.25, 1, q), mix(1.25, 1, q)); g.globalAlpha = q; g.font = '900 96px "Avenir Next Condensed",Impact,Outfit'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.lineJoin = 'round'; g.lineWidth = 18; g.strokeStyle = '#0a0d14'; g.strokeText(say, 0, 0); g.fillStyle = gone < 0 ? '#fff' : '#ff5a3c'; g.fillText(say, 0, 0); g.restore() }
  };
};
