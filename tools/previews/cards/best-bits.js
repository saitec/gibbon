// best 2.75
// A dot, a ring, then everything on the beat, no two alike. At the end it all comes back into the ring.
PREVIEWS['best-bits'] = () => {
  new Image().src = '/media/gibbon.webp'; const id = n => `bb${n}`;
  // twelve pieces, each its own size, colour and kind. Drawn on 100 x 100.
  const art = [
    () => `<rect width="100" height="100" fill="#ff5a1f"/><text x="48" y="78" text-anchor="middle" font-family="Outfit" font-weight="800" font-size="82" letter-spacing="-6" fill="#111">40</text>`,
    n => `<defs><radialGradient id="${id('s' + n)}" cx=".35" cy=".3" r=".8"><stop offset="0" stop-color="#fff"/><stop offset=".25" stop-color="#ff8fc7"/><stop offset=".7" stop-color="#e0218a"/><stop offset="1" stop-color="#5d0640"/></radialGradient></defs><rect width="100" height="100" fill="#ffd1e8"/><ellipse cx="52" cy="86" rx="30" ry="5" fill="#b4487f" opacity=".5"/><circle cx="50" cy="50" r="35" fill="url(#${id('s' + n)})"/>`,
    () => `<rect width="100" height="100" fill="#0aa37a"/><image href="/media/gibbon.webp" x="-6" y="8" width="112" height="113"/>`,
    () => `<rect width="100" height="100" fill="#fff"/>${[46, 34, 22, 10].map((r, i) => `<circle cx="50" cy="50" r="${r}" fill="${i % 2 ? '#fff' : '#111'}"/>`).join('')}`,
    () => `<rect width="100" height="100" fill="#2b4bff"/>${[0, 1, 2, 3].map(i => `<g transform="translate(${16 + i * 7} ${62 - i * 13})"><rect width="48" height="30" rx="4" fill="${['#ffd400', '#ff7ab8', '#7df0c2', '#fff'][i]}"/><rect width="48" height="8" rx="4" fill="#111"/></g>`).join('')}`,
    () => `<rect width="100" height="100" fill="#ffd400"/><path d="M22 24C22 66 48 86 82 74 58 70 42 52 38 20z" fill="#fff" stroke="#111" stroke-width="5" stroke-linejoin="round"/>`,
    () => `<rect width="100" height="100" fill="#14213d"/><circle cx="62" cy="42" r="21" fill="#ff8a5c"/><path d="M0 66Q26 44 52 66T100 60V100H0z" fill="#3b82c4"/><path d="M0 82Q28 62 58 82T100 76V100H0z" fill="#8fd3f4"/>`,
    () => `<rect width="100" height="100" fill="#efe6d2"/>${[0, 1, 2, 3].map(i => [0, 1, 2, 3].map(j => `<path d="M${i * 25} ${j * 25}h25a25 25 0 0 1 -25 25z" fill="${['#d62828', '#003049', '#f77f00'][(i * 2 + j) % 3]}"/>`).join('')).join('')}`,
    () => `<rect width="100" height="100" fill="#0b3d2e"/><path d="M40 22l30 14-13 24-30-14z" fill="#ffcf5c"/><path d="M27 46l30 14 16 40H4z" fill="#ffe9a8" opacity=".55"/><path d="M55 29L80 52 66 90M52 91h30" fill="none" stroke="#fff" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>`,
    () => `<rect width="100" height="100" fill="#8a4dff"/>${[0, 1, 2, 3].map(i => `<path d="M-25 ${14 + i * 28}q25 -24 50 0t50 0 50 0" fill="none" stroke="#d6ff4b" stroke-width="11"/>`).join('')}`];
  const put = (n, css, p, wide) => { const e = svg(art[n](n + (wide ? 'w' : '')), css, p); e.setAttribute('viewBox', wide ? '0 22 100 56.25' : '0 0 100 100'); e.setAttribute('preserveAspectRatio', 'xMidYMid slice'); return e };
  const full = 'inset:0;width:800px;height:450px;', R0 = shot('background:#000'), dot = add('left:400px;top:225px;border-radius:50%;border:0 solid #fff', '', R0);
  const one = (n, bg) => { const e = shot('background:' + bg); e.p = put(n, full, e, 1); return e };
  const P2 = one(2, '#fff'), P0 = one(0, '#000'), P1 = one(1, '#fff'), P3 = one(3, '#fff'), P9 = one(9, '#000'), P6 = one(6, '#fff'), P7 = one(7, '#000');
  const tri = shot('background:#fff'), tr = [5, 8, 4].map((n, i) => put(n, `left:${14 + i * 260}px;top:14px;width:252px;height:422px`, tri));
  const E = shot('background:#000'), line = add('border-radius:50%;border:5px solid #fff', '', E), it = art.map((_, i) => { const e = add('left:400px;top:216px;width:150px;height:150px;margin:-75px;border-radius:26px;overflow:hidden', '', E); put(i, 'left:0;top:0;width:150px;height:150px', e); return e });
  const w = add(`left:0;right:0;top:166px;${H}font-size:94px;color:#fff;z-index:50`, 'One place', E); w.className = 'c';
  return t => {
    cut(t, [0, R0], [.5, P2], [.72, P0], [.92, P1], [1.12, tri], [1.68, P9], [1.8, P3], [1.92, P6], [2.04, P7], [2.16, E]);
    const q = t < .2 ? 0 : io(t, .16, .34), r = mix(28 * k(t, -.1, .2), 520, q), b = mix(r, 40, cl(q * 5)); Object.assign(dot.style, { width: r * 2 + 'px', height: r * 2 + 'px', margin: -r + 'px', borderWidth: b + 'px' });
    [[P2, .5], [P0, .72], [P1, .92], [P9, 1.68], [P3, 1.8], [P6, 1.92], [P7, 2.04]].forEach(([e, a]) => e.p.style.transform = `scale(${1.02 + .12 * Math.max(0, t - a)})`);
    tr.forEach((e, i) => e.style.transform = `translateY(${(1 - k(t, 1.12 + i * .05, .28)) * (i % 2 ? -460 : 460)}px)`);
    const z = k(t, 2.14, .5), rx = mix(560, 322, z), ry = mix(330, 146, z), turn = .9 + t * .22 + (1 - z) * 1.4;
    Object.assign(line.style, { left: 400 - rx + 'px', top: 216 - ry + 'px', width: rx * 2 + 'px', height: ry * 2 + 'px' });
    it.forEach((e, i) => { const a = i / it.length * Math.PI * 2 + turn, d = (Math.sin(a) + 1) / 2, s = mix(.6, 1.04, d) * mix(1.5, 1, z); e.style.transform = `translate(${Math.cos(a) * rx}px,${Math.sin(a) * ry}px) scale(${s})`; e.style.zIndex = d > .5 ? 60 : 1 + Math.round(d * 20); });
    pop(w, t, 2.3, .3);
  };
};
