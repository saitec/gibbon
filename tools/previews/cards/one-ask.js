// best 1.5
// One line typed in green, pinned to the top. Under it the page is worked out in wire, then filled in, then clicked.
PREVIEWS['one-ask'] = () => {
  const c = document.createElement('canvas'); c.width = 800; c.height = 450; c.style.cssText = 'position:absolute;inset:0'; S.append(c); const g = c.getContext('2d'), G = '#4dff88', ASK = 'tidy my 40 tabs', rr = (x, y, w, h, r) => { g.beginPath(); g.roundRect(x, y, w, h, r) };
  const cards = [['Work', '#ff5f45', 0], ['Read', '#2f7bff', 1], ['Shop', '#ffb01f', 2]], X = i => 36 + i * 248, Y = 206;
  const page = (real, q, up) => { g.lineWidth = 3; g.strokeStyle = G; const put = (f) => { if (real) { g.fillStyle = f; g.fill() } else g.stroke() };
    if (real) { g.fillStyle = '#f4f6f5'; g.fillRect(0, 92, 800, 360) } g.font = '800 72px Outfit'; g.letterSpacing = '-3px'; g.textAlign = 'left'; if (real) { g.fillStyle = '#121614'; g.fillText('One place', 36, 172) } else { g.lineWidth = 2; g.strokeText('One place', 36, 172); g.lineWidth = 3 }
    cards.forEach(([n, col, i]) => { const l = up && i === 1 ? up : 0, x = X(i) - l * 8, y = Y - l * 20, w = 230 + l * 16, h = 260 + l * 20; if (real) { g.save(); g.shadowColor = `rgba(10,40,30,${.16 + .2 * l})`; g.shadowBlur = 14 + 16 * l; g.shadowOffsetY = 6 + 10 * l; rr(x, y, w, h, 22); g.fillStyle = l > .1 ? col : '#fff'; g.fill(); g.restore() } else { rr(x, y, w, h, 22); g.stroke() }
      rr(x + 20, y + 22, 46, 46, 13); put(l > .1 ? '#fff' : col); g.font = '800 52px Outfit'; g.letterSpacing = '-2px'; if (real) { g.fillStyle = l > .1 ? '#fff' : '#121614'; g.fillText(n, x + 80, y + 63) } else { g.lineWidth = 2; g.strokeText(n, x + 80, y + 63); g.lineWidth = 3 }
      [180, 140, 164, 110].forEach((W, j) => { rr(x + 20, y + 94 + j * 36, W, 18, 9); put(l > .1 ? '#ffffff99' : '#d9dfdc') }) }) };
  const caret = (x, y, h) => { g.fillStyle = G; g.shadowColor = G; g.shadowBlur = 16; g.fillRect(x, y, h * .52, h); g.shadowBlur = 0 };
  return t => {
    g.fillStyle = '#030a06'; g.fillRect(0, 0, 800, 450); const n = Math.min(ASK.length, Math.floor(t / .036)), pin = io(t, .68, .25), z = mix(74, 62, pin), y = mix(252, 66, pin);
    const wire = cl((t - .92) / .3), f = mix(-60, 860, io(t, 1.05, .95)), up = k(t, 2.38, .25);
    if (wire > 0) { g.save(); g.globalAlpha = wire; g.shadowColor = G; g.shadowBlur = 9; g.beginPath(); g.rect(Math.max(0, f), 92, 860, 360); g.clip(); page(0); g.restore() }
    if (f > 0) { g.save(); g.beginPath(); g.rect(0, 92, f, 360); g.clip(); page(1, 1, up); g.restore(); if (f < 800) { const u = g.createLinearGradient(f - 70, 0, f + 90, 0); u.addColorStop(0, '#4dff8800'); u.addColorStop(.44, '#4dff88cc'); u.addColorStop(.5, '#eafff1'); u.addColorStop(.56, '#4dff8855'); u.addColorStop(1, '#4dff8800'); g.fillStyle = u; g.fillRect(f - 70, 92, 160, 360) } }
    g.fillStyle = '#030a06'; g.fillRect(0, 0, 800, 92 * pin); g.font = `700 ${z}px ui-monospace,Menlo,monospace`; g.letterSpacing = '-1px'; g.textAlign = 'left'; g.shadowColor = G; g.shadowBlur = 16; g.fillStyle = '#1f9e50'; g.fillText('>', 26, y); g.fillStyle = G; g.fillText(ASK.slice(0, n), 26 + z * .92, y); g.shadowBlur = 0; const cw = g.measureText(ASK.slice(0, n)).width; if (t < .62 || Math.floor(t * 4) % 2) caret(26 + z * .92 + cw + 4, y - z * .74, z * .9);
    if (pin > .98) { g.fillStyle = '#123a22'; g.fillRect(0, 86, 800, 6); g.fillStyle = G; g.fillRect(0, 86, 800 * cl((t - .7) / 1.3) * pin, 6) }
    // scan lines over the dark parts only, with one slow roll of light
    g.fillStyle = '#0000002e'; for (let i = 0; i < 450; i += 4) if (i < 92 || f < 800) g.fillRect(i < 92 ? 0 : Math.max(0, f), i, 800, 1.500);
    if (t > 1.85) { const p = io(t, 1.88, .45), hit = t > 2.34 && t < 2.46 ? .84 : 1; g.save(); g.translate(mix(830, 418, p), mix(420, 318, p)); g.scale(1.15 * hit, 1.15 * hit); g.beginPath(); g.moveTo(0, 0); g.lineTo(0, 96); g.lineTo(24, 74); g.lineTo(41, 116); g.lineTo(61, 107); g.lineTo(43, 66); g.lineTo(76, 66); g.closePath(); g.fillStyle = '#0a0f0c'; g.strokeStyle = '#fff'; g.lineWidth = 7; g.lineJoin = 'round'; g.stroke(); g.fill(); g.restore() }
  };
};
