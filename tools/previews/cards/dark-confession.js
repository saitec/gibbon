// best 2.3
// Four lit tabs in the dark, a cheek, and then he owns up. The words live where the light isn't.
PREVIEWS['dark-confession'] = () => {
  const F = { A: '01110 10001 10001 11111 10001 10001 10001', B: '11110 10001 11110 10001 10001 10001 11110', L: '10000 10000 10000 10000 10000 10000 11111', M: '10001 11011 10101 10101 10001 10001 10001', I: '111 010 010 010 010 010 111', N: '10001 11001 10101 10011 10001 10001 10001', E: '11111 10000 10000 11110 10000 10000 11111', T: '11111 00100 00100 00100 00100 00100 00100', S: '01111 10000 10000 01110 00001 00001 11110', 4: '10010 10010 10010 11111 00010 00010 00010', 0: '01110 10001 10011 10101 11001 10001 01110' };
  const word = (s, u, col, p, css) => { let x = 0, r = ''; for (const ch of s) { const rows = F[ch].split(' '); r += '<g>'; rows.forEach((row, j) => [...row].forEach((b, i) => { if (b === '1') r += `<rect x="${(x + i) * u}" y="${j * u}" width="${u - 1.5}" height="${u - 1.5}"/>` })); r += '</g>'; x += rows[0].length + 1 } return svg(r, `width:800px;height:450px;overflow:visible;fill:${col};` + css, p) };
  const a = shot('background:#050406'), b = shot('background:#050406;overflow:hidden'), f = shot('background:#fff');
  const lit = [['#e0633a', 110, 90], ['#8f6bd8', 520, 60], ['#e8b06a', 250, 260], ['#d9d2e6', 600, 270]].map(([q, x, y]) => { const e = add(`left:${x}px;top:${y}px;width:116px;height:92px;border-radius:12px;background:linear-gradient(115deg,${q} 0 12%,${q}55 40%,#0000 75%);border-left:4px solid ${q};border-top:4px solid ${q}`, '', a); add(`left:14px;top:14px;width:18px;height:18px;border-radius:5px;background:${q}`, '', e); return e });
  add('left:300px;top:-140px;width:760px;height:760px;background:radial-gradient(circle at 74% 45%,#6b2a1055,#0000 55%)', '', b);
  const box = add('inset:0', '', b), pos = 'left:270px;top:-46px;width:640px;';
  const cool = me(box, pos + 'filter:brightness(.5) contrast(1.5) sepia(1) hue-rotate(205deg) saturate(3.2);-webkit-mask:radial-gradient(ellipse 150px 330px at 25% 38%,#000,#0000 90%)');
  const warm = me(box, pos + 'filter:brightness(1.12) contrast(1.35) sepia(.75) hue-rotate(-18deg) saturate(2.5);-webkit-mask:linear-gradient(262deg,#000 24%,#000b 38%,#0002 52%,#0000 60%)');
  const w1 = word('40', 28, '#f4eee8', b, 'left:44px;top:52px'), w2 = word('TABS', 14, '#f4eee8', b, 'left:44px;top:290px'), w3 = word('ALL', 21, '#f4eee8', b, 'left:40px;top:52px'), w4 = word('MINE', 21, '#e5291c', b, 'left:40px;top:236px');
  const type = (e, t, at) => [...e.children].forEach((g, i) => g.style.opacity = t > at + i * .09 ? 1 : 0);
  return t => {
    show(a, t < .8 ? 1 : 0); show(b, t > .88 ? 1 : 0); show(f, t > 1.66 && t < 1.75 ? 1 : 0);
    lit.forEach((e, i) => { show(e, k(t, .02 + i * .13, .15)); e.style.transform = `translateY(${Math.sin(t * 2 + i * 2) * 8}px) rotate(${(i % 2 ? 1 : -1) * (5 + t * 3)}deg)` });
    const two = t > 1.7; box.style.transform = `translateX(${two ? 26 : 50}px) scale(${two ? 1.12 + .02 * (t - 1.7) : .98 + .02 * t}) rotate(${Math.sin(t * 2) * .5}deg)`;
    show(cool, two ? .9 : .6); show(warm, two ? 1 : .75);
    [w1, w2].forEach(e => show(e, two ? 0 : 1)); [w3, w4].forEach(e => show(e, two ? 1 : 0)); type(w1, t, .95); type(w2, t, 1.15); type(w3, t, 1.72); type(w4, t, 1.95);
  };
};
