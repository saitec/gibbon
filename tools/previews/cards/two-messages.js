// best 2.75
PREVIEWS['two-messages'] = () => { // One dark room. The phone says one thing, whoever is at the door says the other
  const L = 'stroke="#0a1022" stroke-width="5" stroke-linejoin="round" stroke-linecap="round"';
  add('inset:0;background:#141d38');
  svg(`<path d="M0 372H800V450H0Z" fill="#0e152b"/><path d="M0 372H800" ${L}/>
    <g ${L}><rect x="318" y="34" width="164" height="122" rx="6" fill="#0b1226"/><path d="M400 34V156M318 95H482" fill="none"/></g><circle cx="446" cy="66" r="9" fill="#5d6f9c"/>
    <path d="M292 22q34 70 4 150h-30V22ZM508 22q-34 70-4 150h30V22Z" fill="#22305a" ${L}/>`);
  // the door, with a warm line under it
  const warm = svg(`<defs><linearGradient id="tmw" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffb44a" stop-opacity=".95"/><stop offset="1" stop-color="#ffb44a" stop-opacity="0"/></linearGradient></defs><path d="M568 374H766L800 450H500Z" fill="url(#tmw)"/>`);
  svg(`<rect x="556" y="34" width="222" height="340" fill="#1a2546" ${L}/><rect x="574" y="52" width="186" height="306" fill="#33426f" ${L}/><path d="M598 226H736V336H598Z" fill="#2a3762" ${L}/><circle cx="596" cy="208" r="10" fill="#c9a45c" ${L}/>`);
  const slit = svg(`<rect x="574" y="358" width="186" height="16" fill="#ffc569"/>`), feet = svg(`<path d="M0 356h34v20H0zM52 356h34v20H52z" fill="#0a1022"/><path d="M0 374h34l-14 76h-44zM52 374h34l14 76H56z" fill="#0a1022" fill-opacity=".75"/>`);
  // the phone on its stand, as big as the door
  const cool = add('left:-140px;top:-60px;width:620px;height:560px;background:radial-gradient(closest-side,#a9d2ff66,#a9d2ff00)');
  svg(`<path d="M40 400h190l16 50H24z" fill="#2a3762" ${L}/><rect x="28" y="34" width="214" height="372" rx="30" fill="#0a1022" ${L}/>`);
  const glass = add('left:40px;top:46px;width:190px;height:348px;border-radius:20px;background:#e8f3ff'); add('left:104px;top:56px;width:62px;height:17px;border-radius:9px;background:#0a1022'); add('left:95px;top:380px;width:80px;height:6px;border-radius:3px;background:#0a102299');
  // him, sitting up in bed between the two
  const P = 'left:280px;top:150px;width:260px;transform-origin:50% 90%;', him = me(S, P), a = me(S, P + 'filter:brightness(1.25) sepia(1) hue-rotate(175deg) saturate(1.7);-webkit-mask-image:linear-gradient(90deg,#000 30%,#0000 52%)'), b = me(S, P + 'filter:brightness(1.15) sepia(1) hue-rotate(-12deg) saturate(3);-webkit-mask-image:linear-gradient(270deg,#000 30%,#0000 52%)');
  svg(`<path d="M262 392q6-26 40-24 100-14 200 0 34-2 38 24v58H262Z" fill="#3b4c80" ${L}/><path d="M262 412q140-22 278 0" fill="none" ${L}/><path d="M330 450q4-22 14-34M452 450q-2-22-10-36" fill="none" ${L}/>`);
  const lit = [svg('<path d="M264 392q6-24 38-22 50-7 98-7v38q-70 0-136 9z" fill="#a9d2ff" fill-opacity=".5"/>'), svg('<path d="M538 392q-6-24-38-22-50-7-98-7v38q70 0 136 9z" fill="#ffb44a" fill-opacity=".6"/>')];
  const say = (css, tail, words) => { const e = add(css + `color:#0d1530;${H}font-size:66px;letter-spacing:-.02em;line-height:1.02;padding:12px 22px 20px;border-radius:26px`, words); add(tail, '', e); return e; };
  const one = say('left:50px;top:104px;background:#8cc4ff;width:236px;', 'left:26px;bottom:-22px;border:14px solid #0000;border-top-color:#8cc4ff;border-left-color:#8cc4ff', 'Keep<br>all 40'), two = say('right:36px;top:104px;background:#ffb84f;width:226px;', 'right:30px;bottom:-22px;border:14px solid #0000;border-top-color:#ffb84f;border-right-color:#ffb84f', 'Keep<br>just&nbsp;1');
  return t => {
    // cool, dark, warm, then both at once
    const x = t < .15 ? 0 : t < 1 ? cl((t - .15) / .12) : t < 1.95 ? 1 - cl((t - 1) / .1) : cl((t - 1.95) / .12), y = t < 1.2 ? 0 : cl((t - 1.2) / .2);
    glass.style.background = `rgb(${mix(24, 232, x)},${mix(34, 243, x)},${mix(66, 255, x)})`; show(cool, x); show(a, x); show(lit[0], x); him.style.filter = `brightness(${.38 + .12 * Math.max(x, y)})`;
    show(warm, y); show(slit, y); show(b, y); show(lit[1], y); show(feet, y); const s = io(t, 1.25, .5); feet.style.transform = `translateX(${mix(800, 624, s)}px)`; feet.style.clipPath = 'none';
    pop(one, t, t > 1.9 ? 1.98 : .25, .3, 20); if (t > 1 && t < 1.98) show(one, 0); pop(two, t, 1.6, .3, 20);
    const q = t < 1 ? -4 * k(t, .3, .3) : t < 2 ? mix(-4, 4, k(t, 1.35, .3)) : 4 * Math.cos((t - 2) * 6); [him, a, b].forEach(e => e.style.transform = `rotate(${q}deg)`);
    const buzz = t > .15 && t < .4 || t > 1.95 && t < 2.15 ? Math.sin(t * 90) * 2 : 0; glass.style.transform = `translateX(${buzz}px)`;
  };
};
