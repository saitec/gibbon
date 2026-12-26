// best 1.55
// Forty tabs in a snow globe. Shake it, put it down, wait. That's focus.
PREVIEWS['odd-object'] = () => {
  add('opacity:0;font-weight:800', 'Outfit'); // so the font is in before the canvas needs it
  add('inset:0;background:radial-gradient(ellipse 560px 480px at 46% 4%,#a9632b,#4a2714 55%,#1c0f09)'); const m = me(S, 'left:392px;top:8px;width:480px;filter:brightness(.78) sepia(.35) saturate(1.3)');
  add('left:-20px;right:-20px;top:392px;height:80px;background:linear-gradient(#7a431f,#3a1d0d);border-top:4px solid #b06c34');
  const c = document.createElement('canvas'); c.width = 800; c.height = 450; c.style.cssText = 'position:absolute;left:0;top:0'; S.append(c); const g = c.getContext('2d');
  const rnd = i => { const v = Math.sin(i * 127.1 + 3) * 43758.5; return v - Math.floor(v) }, Q = ['#ff6f59', '#ffc93c', '#4fc3a1', '#5aa2ff', '#c08bff'], X = 285, Y = 196, R = 176;
  const card = (x, y, z, a, b, w, q, big) => { const s = 520 / (520 + z), h = w * .74, p = [[-w / 2, -h / 2], [w / 2, -h / 2], [w / 2, h / 2], [-w / 2, h / 2], [w / 2, -h * .22], [-w / 2, -h * .22]].map(([u, v]) => { const X3 = u * Math.cos(a), Z3 = u * Math.sin(a), vv = v * Math.cos(b), zz = Z3 + v * Math.sin(b), k2 = 520 / (520 + z + zz); return [X + (x + X3) * k2, Y + (y + vv) * k2] }), l = .62 + .38 * Math.abs(Math.cos(a) * Math.cos(b)) - z / 900; const go = (i, col) => { g.beginPath(); i.forEach((n, j) => g[j ? 'lineTo' : 'moveTo'](...p[n])); g.closePath(); g.fillStyle = col; g.fill() }; g.filter = `brightness(${l})`; go([0, 1, 2, 3], big ? '#fffaf0' : '#fff3dd'); go([0, 1, 4, 5], q); g.filter = 'none' };
  return t => {
    g.clearRect(0, 0, 800, 450); const shake = t < 1 ? Math.sin(t * 24) * (1 - io(t, .7, .3)) : 0, calm = io(t, 1.75, .75), lift = (1 - io(t, .75, .3)) * 26 * Math.min(1, t * 8);
    g.fillStyle = `rgba(10,4,0,${.62 - lift / 90})`; g.filter = 'blur(9px)'; g.beginPath(); g.ellipse(X + 14, 424, 178, 17, 0, 0, 7); g.fill(); g.filter = 'none';
    g.save(); g.translate(X, 420 - lift); g.rotate(shake * .13); g.translate(-X + shake * 16, -420);
    // glass, back to front
    let r = g.createRadialGradient(X - 30, Y - 50, 20, X, Y, R); r.addColorStop(0, '#bfe6ff'); r.addColorStop(.62, '#4f9fe0'); r.addColorStop(1, '#174a86'); g.fillStyle = r; g.beginPath(); g.arc(X, Y, R, 0, 7); g.fill();
    g.save(); g.beginPath(); g.arc(X, Y, R - 5, 0, 7); g.clip(); const sn = g.createLinearGradient(0, Y + 90, 0, Y + R); sn.addColorStop(0, '#fff'); sn.addColorStop(1, '#a9cdf0'); g.fillStyle = sn; g.beginPath(); g.ellipse(X, Y + 172, 190, 66, 0, 0, 7); g.fill();
    const L = [...Array(40)].map((_, i) => { const a = i * 2.4 + t * (2.6 + rnd(i) * 1.6) + shake * .5, rr = 45 + rnd(i + 9) * 95, y = Math.sin(i * 1.7 + t * (3 + rnd(i + 3) * 2)) * 116 * Math.sqrt(1 - (rr / 165) ** 2) - 8; const f = cl(calm * 1.5 - rnd(i) * .5), x = Math.cos(a) * rr, z = Math.sin(a) * rr; return { x: mix(x, (rnd(i + 70) - .5) * 210, f), y: mix(y, 122 + rnd(i + 5) * 28, f), z: mix(z, (rnd(i + 21) - .5) * 120, f), a: mix(t * 4 + i, rnd(i) - .5, f), b: mix(t * 3 + i * 2, 1.25, f), q: Q[i % 5], w: 60 } });
    const hero = { x: 0, y: mix(-10, 22, calm), z: 0, a: mix(t * 2.5, 6.283, calm), b: 0, q: '#ffc93c', w: mix(60, 188, calm), big: 1 }; [...L, hero].sort((p, q) => q.z - p.z).forEach(p => card(p.x, p.y, p.z, p.a, p.b, p.w, p.q, p.big));
    g.restore();
    r = g.createRadialGradient(X, Y, R * .72, X, Y, R); r.addColorStop(0, '#0a2c5a00'); r.addColorStop(.86, '#0a2c5a80'); r.addColorStop(1, '#dff2ffcc'); g.fillStyle = r; g.beginPath(); g.arc(X, Y, R, 0, 7); g.fill();
    g.lineCap = 'round'; g.strokeStyle = '#ffffffd9'; g.lineWidth = 15; g.beginPath(); g.arc(X, Y, R - 27, 3.5, 4.25); g.stroke(); g.lineWidth = 11; g.beginPath(); g.arc(X, Y, R - 27, 4.42, 4.52); g.stroke(); g.strokeStyle = '#ffb46a99'; g.lineWidth = 7; g.beginPath(); g.arc(X, Y, R - 13, .2, 1.05); g.stroke();
    // the base, turned wood
    const wood = g.createLinearGradient(X - 160, 0, X + 160, 0); wood.addColorStop(0, '#4a1d10'); wood.addColorStop(.3, '#c9683a'); wood.addColorStop(.5, '#a84d28'); wood.addColorStop(1, '#3a150b'); g.fillStyle = wood; g.beginPath(); g.moveTo(X - 124, 338); g.lineTo(X + 124, 338); g.lineTo(X + 154, 412); g.quadraticCurveTo(X, 436, X - 154, 412); g.closePath(); g.fill(); g.fillStyle = '#ffc79055'; g.beginPath(); g.ellipse(X, 339, 124, 11, 0, 0, 7); g.fill();
    g.fillStyle = '#ffd98a'; g.font = '800 50px Outfit'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText(t > 2.05 ? 'Focus' : '40 tabs', X, 383); g.restore();
    m.style.transform = `rotate(${-2}deg) translateY(${shake * 3}px)`;
  };
};
