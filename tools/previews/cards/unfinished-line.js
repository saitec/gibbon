// best 1.72
// Half a sentence and a red bar where the rest should be. The bar opens, and he's behind it.
PREVIEWS['unfinished-line'] = () => {
  add('inset:0;background:#050505'); const Z = 128, line = (y, s) => add(`left:44px;top:${y}px;${H}font-size:${Z}px;color:#fff;white-space:nowrap`, s);
  const a = line(28, 'I opened'), b = line(158, 'one tab'), c = line(292, 'forty times.');
  const bar = add('left:44px;background:#ff2a1f;overflow:hidden'), r = room(bar, ''), rim = add('background:#0000;border:9px solid #ff2a1f'); c.style.zIndex = 3;
  return t => {
    const snap = (e, at) => { const q = k(t, at, .16); show(e, t >= at ? 1 : 0); e.style.transform = `translateX(${(1 - q) * -26}px)` };
    const whole = t > 2.42; show(a, 1); a.style.transform = ''; snap(b, .5); snap(c, 2.42);
    a.style.color = t > .5 && !whole ? '#ffffff8c' : '#fff'; b.style.color = '#fff';
    // the bar: long, short, long, then a slit, then the whole picture
    let x = 44, y = 180, w = 560, h = 104; if (t > .42) { const q = k(t, .4, .12); y = mix(180, 312, q); w = mix(560, 300, q) } if (t > .95) w = mix(300, 712, k(t, .95, .25));
    const slit = io(t, 1.45, .2), full = io(t, 1.88, .22); if (t > 1.45) { y = mix(312, 288, slit); h = mix(104, 146, slit) } x = mix(x, 0, full); y = mix(y, 0, full); w = mix(w, 800, full); h = mix(h, 450, full);
    [bar, rim].forEach(e => { Object.assign(e.style, { left: x + 'px', top: y + 'px', width: w + 'px', height: h + 'px' }); show(e, whole ? 0 : t > 1.2 && t < 1.32 ? .25 : 1) });
    show(r, t > 1.45 ? 1 : 0); rim.style.borderWidth = 9 * slit * (1 - full) + 'px';
    // eyes sit in the slit
    const s = mix(2.35, 1.12, full), ex = mix(378, 400, full), ey = mix(73, 225, full); Object.assign(r.style, { left: '0', top: '0', transformOrigin: '0 0', transform: `translate(${ex - mix(394, 400, full) * s}px,${ey - mix(158, 215, full) * s}px) scale(${s}) ${nod(t)}`, clipPath: slit < 1 ? `inset(${(1 - slit) * 40}% 0)` : 'none' });
  };
};
