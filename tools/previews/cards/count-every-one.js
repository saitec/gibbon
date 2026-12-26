// best 1.75
PREVIEWS['count-every-one'] = () => {
  add('inset:0;background:#123a7a'); add('inset:0;background:radial-gradient(circle at 35% 45%,#1d54a8,#0b2a5e 85%)');
  add('inset:0;background:linear-gradient(#ffffff14 2px,#0000 2px) 0 0/50px 50px,linear-gradient(90deg,#ffffff14 2px,#0000 2px) 0 0/50px 50px');
  const icon = '<rect x="-27" y="-22" width="54" height="44" rx="6"/><path d="M-27-8H27M-9-22V-8"/>', f = svg([...Array(40)].map(() => `<g fill="none" stroke="#dcebff" stroke-width="3.6" stroke-linejoin="round" stroke-linecap="round">${icon}</g>`).join('') + '<circle r="46" fill="none" stroke="#ff9a3d" stroke-width="8"/>');
  f.style.clipPath = 'inset(0 236px 0 0)'; const G = [...f.children].slice(0, 40), ring = f.children[40], ONE = 19, num = add(`left:566px;width:220px;top:10px;${H}font-size:182px;color:#fff;letter-spacing:-.05em;font-variant-numeric:tabular-nums`, '1'), w = add(`left:566px;width:220px;top:178px;${H}font-size:62px;color:#fff`, 'tabs'); num.className = w.className = 'c';
  const fr = add('left:580px;top:262px;width:190px;height:162px;overflow:hidden;border:3px solid #dcebff'); add('inset:0;background:#2a62b8', '', fr); me(fr, 'left:2px;top:12px;width:180px;filter:grayscale(1) contrast(1.1) brightness(1.15)'); add('inset:0;background:#1d54a8;mix-blend-mode:color', '', fr);
  const home = i => [46 + (i % 8) * 69, 55 + Math.floor(i / 8) * 85];
  // who leaves, in a fixed shuffled order; the ringed one is last
  const order = [...Array(40)].map((_, i) => i).filter(i => i !== ONE).sort((a, b) => Math.sin(a * 78.233) * 9e4 % 1 - Math.sin(b * 78.233) * 9e4 % 1);
  const near = [...Array(40)].map((_, i) => i).sort((a, b) => { const d = i => Math.hypot(i % 8 - ONE % 8, 1.2 * (Math.floor(i / 8) - 2)) + i * .001; return d(a) - d(b) });
  return t => {
    const z = 1 - io(t, .3, .7) + io(t, 2.55, .45), [ox, oy] = home(ONE); let n = 0;
    G.forEach((g, i) => {
      const born = i === ONE ? 0 : .35 + near.indexOf(i) * .02, go = i === ONE ? 9 : 1.98 + order.indexOf(i) * .016, a = i === ONE ? 1 : k(t, born, .22), b = cl((t - go) / .22), on = t >= born && t < go; n += on;
      const [hx, hy] = home(i), s = mix(1.08, 4.4, z), x = mix(hx, 285 + (hx - ox) * s, z), y = mix(hy, 226 + (hy - oy) * s, z) + 60 * b * b;
      g.setAttribute('transform', `translate(${x} ${y}) rotate(${b * 50 * (i % 2 ? 1 : -1)}) scale(${s * mix(.3, 1, a)})`); g.style.opacity = t < born ? 0 : a * (1 - b); g.setAttribute('stroke-width', mix(4.2, 2.6, z));
      g.setAttribute('stroke', i === ONE && t > 1.35 ? '#ff9a3d' : '#dcebff');
      if (i === ONE) { ring.setAttribute('transform', `translate(${x} ${y}) scale(${mix(1, 4.1, z) * mix(1.9, 1, k(t, 1.3, .3))})`); ring.setAttribute('stroke-width', mix(8, 3.4, z)) }
    });
    show(ring, k(t, 1.3, .2)); num.textContent = n; w.textContent = n === 1 ? 'tab' : 'tabs'; num.style.color = n === 1 && t > 2 ? '#ff9a3d' : '#fff';
  };
};
