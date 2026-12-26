// best 2.35
PREVIEWS['live-race'] = () => {
  // One clock, four rivals. Bars, history lines and order all read the same numbers.
  const DAY = ['MON', 'TUE', 'WED', 'THU', 'FRI'], R = [['Work', '#2f6fed', [.48, .57, .62, .66, .68]], ['Music', '#12a47c', [.54, .55, .57, .58, .59]], ['Reading', '#f0a202', [.42, .46, .48, .49, .5]], ['Lamps', '#ef4b3f', [.35, .38, .5, .82, 1]]];
  const at = (v, u) => { const i = Math.min(3, Math.floor(u)), f = u - i, p = v[Math.max(0, i - 1)], a = v[i], b = v[i + 1], c = v[Math.min(4, i + 2)]; return .5 * (2 * a + (b - p) * f + (2 * p - 5 * a + 4 * b - c) * f * f + (3 * a - p - 3 * b + c) * f * f * f) };
  const clock = t => 4 * (t < 1.1 ? .4 * t / 1.1 : t < 1.75 ? .4 + .2 * (t - 1.1) / .65 : t < 2.3 ? .6 + .4 * (t - 1.75) / .55 : 1);
  add('inset:0;background:#f8f9fa'); [0, 1, 2, 3].forEach(i => add(`left:${34 + i * 170}px;top:26px;width:2px;height:300px;background:#e4e7ea`));
  const rows = R.map(([n, c]) => { const e = add(`left:34px;top:0;height:66px;background:${c};overflow:hidden`); add(`left:18px;top:4px;color:#fff;font-weight:750;font-size:48px;letter-spacing:-.02em;white-space:nowrap`, n, e); return e });
  const v40 = add(`top:0;left:0;${H}font-size:66px;color:#fff;white-space:nowrap`, ''), date = add(`right:30px;top:20px;${H}font-size:92px;color:#22262b`, 'MON');
  add('left:34px;right:34px;top:432px;height:2px;background:#c9ced3'); const hist = svg(R.map(r => `<path fill="none" stroke="${r[1]}" stroke-width="7" stroke-linejoin="round" stroke-linecap="round"/>`).join('') + R.map(r => `<circle r="10" fill="${r[1]}" stroke="#f8f9fa" stroke-width="3"/>`).join(''));
  const win = add('right:34px;top:150px;width:166px;height:176px;overflow:hidden;border:5px solid #22262b;background:#333'), rm = room(win, 'width:480px;height:270px;left:-162px;top:-28px');
  return t => {
    const u = clock(t), val = R.map(r => at(r[2], u)), ord = val.map((v, i) => val.reduce((s, w, j) => j === i ? s : s + 1 / (1 + Math.exp((v - w) * 90)), 0));
    rows.forEach((e, i) => { const x = 545 * val[i]; e.style.width = x + 'px'; e.style.transform = `translateY(${28 + ord[i] * 77}px)`; e.style.zIndex = i === 3 ? 5 : 1 });
    v40.textContent = '40 tabs'; show(v40, k(t, 2.2, .2)); v40.style.zIndex = 6; v40.style.transform = `translate(${34 + 545 * val[3] - 262}px,${28 + ord[3] * 77}px)`;
    date.textContent = DAY[Math.min(4, Math.floor(u + .02))]; const X = q => 40 + q * 178, Y = v => 452 - v * 108;
    R.forEach((r, i) => { let d = ''; for (let q = 0; q <= u; q += .05) d += (d ? 'L' : 'M') + X(q).toFixed(1) + ' ' + Y(at(r[2], q)).toFixed(1); d += (d ? 'L' : 'M') + X(u).toFixed(1) + ' ' + Y(val[i]).toFixed(1); hist.children[i].setAttribute('d', d); const c = hist.children[i + 4]; c.setAttribute('cx', X(u)); c.setAttribute('cy', Y(val[i])) });
    rm.style.transform = nod(t); win.style.transformOrigin = '100% 100%'; win.style.transform = `scale(${1 + .1 * io(t, 2.3, .3)})`;
  };
};
