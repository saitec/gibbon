// best 2.75
// One knob, one line, one needle. The knob goes first and the needle follows a beat later.
PREVIEWS['knob-and-needle'] = () => {
  const L = '#c8ff3e', OFF = '#4b463e', cx = 176, cy = 196, gx = 556, gy = 292, R = 196, pt = (x, y, r, d) => { const a = (d - 90) * Math.PI / 180; return [x + Math.cos(a) * r, y + Math.sin(a) * r] }, arc = (x, y, r, a, b) => `M${pt(x, y, r, a)}A${r} ${r} 0 ${b - a > 180 ? 1 : 0} 1 ${pt(x, y, r, b)}`;
  add('inset:0;background:#17130f'); add('inset:0;background:radial-gradient(#ffffff12 1.4px,#0000 1.7px) 0 0/25px 25px');
  const s = svg(`<defs><linearGradient id="kn" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#4a443b"/><stop offset="1" stop-color="#28231d"/></linearGradient></defs>
    <path d="M${cx + 126} ${cy}H336V${gy + 0}H${gx - 34}" fill="none" stroke="${OFF}" stroke-width="7" stroke-linejoin="round"/><path id="wire" pathLength="1" d="M${cx + 126} ${cy}H336V${gy}H${gx - 34}" fill="none" stroke="${L}" stroke-width="7" stroke-linejoin="round"/>
    <path d="${arc(cx, cy, 126, -135, 135)}" fill="none" stroke="${OFF}" stroke-width="14" stroke-linecap="round"/><path id="ka" fill="none" stroke="${L}" stroke-width="14" stroke-linecap="round"/>
    <circle cx="${cx}" cy="${cy + 8}" r="98" fill="#0b0907"/><circle cx="${cx}" cy="${cy}" r="98" fill="url(#kn)" stroke="#6a6255" stroke-width="3"/><g id="kg">${[...Array(24)].map((_, i) => `<path d="M${cx} ${cy - 97}v12" stroke="#17130f" stroke-width="5" transform="rotate(${i * 15} ${cx} ${cy})"/>`).join('')}<path id="kp" d="M${cx} ${cy - 76}v40" stroke="${L}" stroke-width="16" stroke-linecap="round"/></g>
    <g id="dial"><path d="${arc(gx, gy, R, -80, 80)}" fill="none" stroke="${OFF}" stroke-width="34"/><path id="mid" d="${arc(gx, gy, R, -20, 20)}" fill="none" stroke="${L}" stroke-width="34"/><path id="end" d="${arc(gx, gy, R, 54, 80)}" fill="none" stroke="${L}" stroke-width="34"/>${[-80, -60, -40, -20, 0, 20, 40, 60, 80].map(d => `<path d="M${pt(gx, gy, R - 30, d)}L${pt(gx, gy, R - 48, d)}" stroke="#8f8676" stroke-width="6" stroke-linecap="round"/>`).join('')}
    <g id="nd"><path d="M${gx - 12} ${gy}L${gx - 3} ${gy - 178}h6L${gx + 12} ${gy}z" fill="${L}"/></g><circle cx="${gx}" cy="${gy}" r="32" fill="#2b2620" stroke="${L}" stroke-width="7"/></g>`);
  const $ = i => s.querySelector('#' + i), a = add(`left:0;width:352px;top:346px;${H}font-size:76px;color:#f4ecdd`, 'Tabs'), b = add(`left:330px;width:452px;top:346px;${H}font-size:76px;color:${L}`); a.className = b.className = 'c';
  // seconds, where the knob goes, where the needle ends up
  const T = [[.3, -118, -72], [1.05, 128, 79], [2.05, 0, 0]], spring = u => u < 0 ? 0 : 1 - Math.exp(-u * 7.5) * Math.cos(u * 17);
  return t => {
    let kn = 0, nd = mix(0, 26, Math.sin(cl(t / .3) * Math.PI)), n = -1; T.forEach(([at, k1, n1], i) => { if (t < at) return; n = i; kn = mix(kn, k1, io(t, at, .3)); nd = mix(nd, n1, spring(t - at - .2)) });
    const over = nd > 80, shake = n === 1 && t > 1.28 ? Math.sin(t * 60) * 4 * Math.exp(-(t - 1.28) * 1.6) : 0; nd = Math.max(-82, Math.min(86, nd)) + (n === 1 && t > 1.4 ? Math.sin(t * 47) * 2.5 : 0);
    const u = n < 0 ? 9 : t - T[n][0], live = u > .2, good = n === 2 && u > .45;
    $('kg').setAttribute('transform', `rotate(${kn} ${cx} ${cy})`); $('ka').setAttribute('d', arc(cx, cy, 126, -135, Math.max(-134, kn))); $('nd').setAttribute('transform', `rotate(${nd} ${gx} ${gy})`); $('dial').setAttribute('transform', `translate(${shake} ${shake * .5})`);
    const w = $('wire'); w.style.strokeDasharray = '1 1'; w.style.strokeDashoffset = n < 0 ? 1 : 1 - cl((u - .05) / .2);
    $('mid').style.opacity = good ? 1 : 0; $('end').style.opacity = n === 1 && live ? 1 : 0; a.style.color = n >= 0 && u < .3 || good ? L : '#f4ecdd';
    b.textContent = live ? ['', 'Zzz', 'Too many', 'Just right'][n + 1] : ['', '', 'Zzz', 'Too many'][n + 1]; b.style.transform = `translate(${shake}px,0) scale(${good ? 1 + .06 * Math.sin(cl((u - .45) / .3) * Math.PI) : 1})`;
  };
};
