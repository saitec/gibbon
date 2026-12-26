// best 2.75
// Same trick, harder each time: one tab on his head, a pile, then all forty. A mark lands after each pass.
PREVIEWS['harder-each-time'] = () => {
  add('inset:0;background:#f6efe3'); const X = 40, Y = 16, W = 720, Hh = 344, c = document.createElement('canvas'); c.width = W * 2; c.height = Hh * 2; c.style.cssText = `position:absolute;left:${X}px;top:${Y}px;width:${W}px;height:${Hh}px;border-radius:20px`; S.append(c); const g = c.getContext('2d'); g.scale(2, 2);
  const im = me(S, 'left:900px;width:10px'), C = ['#e8503a', '#f3a623', '#3f7fd0', '#2f9d6a', '#8a62c9', '#e56aa0'], word = add(`left:66px;top:34px;${H}font-size:74px;color:#2b1c10`), bar = add('left:40px;right:40px;top:376px;height:58px;border-radius:29px;background:#e9dcc5');
  const fill = add('left:0;top:0;height:58px;border-radius:29px;background:#ff8a2b', '', bar), marks = [0, 1, 2].map(i => { const e = add(`left:${[196, 432, 662][i]}px;top:3px;width:52px;height:52px;border-radius:50%;background:#fff`, '', bar); e.s = svg('<path d="M190 235l150 140L620 95" fill="none" stroke="#e8650f" stroke-width="95" stroke-linecap="round" stroke-linejoin="round"/>', 'left:8px;top:12px;width:36px;height:28px', e); return e });
  const win = (x, y, w, h, col, a = 0) => { g.save(); g.translate(x, y); g.rotate(a); g.fillStyle = '#5a371c38'; g.beginPath(); g.roundRect(-w / 2 + 3, -h + 4, w, h, h * .13); g.fill(); g.fillStyle = '#fffdf8'; g.beginPath(); g.roundRect(-w / 2, -h, w, h, h * .13); g.fill(); g.save(); g.clip(); g.fillStyle = col; g.fillRect(-w / 2, -h, w, h * .27); g.fillStyle = '#ddd2c0'; g.fillRect(-w * .38, -h * .56, w * .55, h * .11); g.fillRect(-w * .38, -h * .34, w * .36, h * .11); g.restore(); g.strokeStyle = '#6b4a2e66'; g.lineWidth = 1.2; g.stroke(); g.restore() };
  const drop = (u, a) => (1 - k(u, a, .22)) * -260;
  return t => {
    const n = t < .8 ? 0 : t < 1.7 ? 1 : 2, u = t - [0, .8, 1.7][n], pass = [.5, 1.36, 2.6];
    const q = g.createLinearGradient(0, 0, 0, Hh); q.addColorStop(0, '#f2c88b'); q.addColorStop(1, '#e2a662'); g.fillStyle = q; g.fillRect(0, 0, W, Hh); g.fillStyle = '#fff3'; g.beginPath(); g.arc(W * .56, 150, 190, 0, 7); g.fill(); g.fillStyle = '#9a5f33'; g.fillRect(0, Hh - 34, W, 34); g.fillStyle = '#b57442'; g.fillRect(0, Hh - 34, W, 7);
    const s = [.8, .62, .62][n], cx = W * [.6, .58, .6][n], w = 300 * s, h = w * 1100 / 1086, top = Hh - 4 - h * [.86, .86, .8][n], hit = n === 2 ? Math.exp(-Math.max(0, u - .5) * 6) * (u > .3 ? 1 : 0) : 0, tilt = [.02, .05, .045][n] * Math.sin(t * [5, 7, 8.5][n]) * (n === 2 && t > 2.6 ? .35 : 1);
    g.save(); g.translate(cx, Hh); g.rotate(-tilt * .5); g.drawImage(im, -w / 2, top - Hh + hit * 5, w, h); g.restore();
    g.save(); g.translate(cx + tilt * 60, top + 7 + hit * 5); g.rotate(tilt);
    if (n === 0) win(0, drop(u + .12, 0), 176, 112, C[0], -.03);
    if (n === 1) for (let i = 0; i < 5; i++) win([0, 13, -11, 15, -5][i] + tilt * i * 26, -i * 34 + drop(u, i * .07), 124, 37, C[i + 1 > 5 ? 0 : i + 1], [0, .05, -.06, .07, -.05][i]);
    if (n === 2) { for (let i = 0; i < 40; i++) { const r = Math.floor(i / 8), m = i % 8, j = Math.sin(i * 12.9) * 43758.5, f = j - Math.floor(j) - .5; win((m - 3.5) * 57 + (r % 2 ? 7 : -7) + tilt * r * 60, -8 - r * 34 + drop(u, r * .08 + m * .012), 56, 35, C[(i * 5 + r) % 6], f * .1) } g.fillStyle = '#7a4522'; g.beginPath(); g.roundRect(-236, -9, 472, 12, 5); g.fill() }
    g.restore();
    word.textContent = ['One tab', 'A pile', 'All forty'][n]; word.style.fontSize = n === 2 ? '66px' : '74px'; if (n === 2) { word.style.top = 'auto'; word.style.bottom = '104px'; word.style.width = '150px' } else { word.style.top = '34px'; word.style.bottom = ''; word.style.width = '' }
    fill.style.width = mix(mix(mix(30, 250, k(t, pass[0], .3)), 486, k(t, pass[1], .3)), 720, k(t, pass[2], .3)) + 'px'; marks.forEach((e, i) => { const p = k(t, pass[i], .3); show(e.s, p); e.style.transform = `scale(${1 + Math.sin(cl((t - pass[i]) / .3) * Math.PI) * .3})` });
  };
};
