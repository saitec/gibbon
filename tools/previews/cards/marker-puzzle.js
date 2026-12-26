// best 2.35
// 40 = 1. It can't be. Try the easy answer, cross it out, then let two red words make it true.
PREVIEWS['marker-puzzle'] = () => {
  const pg = shot('background:#fdfcf7;overflow:hidden'), z = add('inset:0;transform-origin:50% 60%', '', pg);
  add('inset:-60px;background:linear-gradient(#0000 57px,#a9c8e8 57px 59px,#0000 59px) 0 14px/100% 60px', '', z); add('left:52px;top:-60px;width:3px;height:600px;background:#f0a3a3', '', z);
  const n = document.createElement('canvas'); n.width = 800; n.height = 450; n.style.cssText = 'position:absolute;inset:0;mix-blend-mode:multiply'; { const q = n.getContext('2d'); let s = 11; const R = () => (s = s * 16807 % 2147483647) / 2147483647; for (let i = 0; i < 2600; i++) { q.strokeStyle = `rgba(120,100,70,${R() * .09})`; q.beginPath(); const x = R() * 800, y = R() * 450, a = R() * 6; q.moveTo(x, y); q.lineTo(x + Math.cos(a) * 16, y + Math.sin(a) * 16); q.stroke() } const u = q.createLinearGradient(0, 0, 800, 450); u.addColorStop(0, '#0000'); u.addColorStop(1, '#5a40202a'); q.fillStyle = u; q.fillRect(0, 0, 800, 450) } z.append(n);
  const K = '#16161c', RD = '#e8261c', seq = [], art = svg('<defs><filter id="mk" x="-5%" y="-5%" width="110%" height="110%"><feTurbulence type="fractalNoise" baseFrequency=".045" numOctaves="2" seed="4"/><feDisplacementMap in="SourceGraphic" scale="7"/></filter></defs><g filter="url(#mk)" fill="none" stroke-linecap="round" stroke-linejoin="round"></g>', 'inset:0;width:800px;height:450px;overflow:visible;mix-blend-mode:multiply', z), G = art.querySelector('g');
  const ln = (d, a, dur, w = 24, col = K) => { const p = document.createElementNS('http://www.w3.org/2000/svg', 'path'); p.setAttribute('d', d); p.setAttribute('pathLength', 1); p.setAttribute('stroke', col); p.setAttribute('stroke-width', w); p.style.strokeDasharray = '1 2'; G.append(p); seq.push([p, a, dur]); return p };
  // 40 = 1
  ln('M150 128C130 176 106 214 84 246C130 242 178 242 214 246', 0, .16); ln('M172 176C170 226 170 274 168 316', .14, .09); ln('M318 132C262 128 238 196 246 250C254 312 340 330 366 262C388 196 366 136 314 134', .22, .18); ln('M440 200C474 196 506 196 536 200', .4, .06); ln('M442 254C476 250 508 250 540 254', .46, .06); ln('M612 172C634 160 648 146 660 126C660 190 658 250 660 318', .53, .12);
  // the clash
  ln('M468 88C466 56 516 46 520 78C522 102 492 106 492 132', .68, .13, 14); ln('M492 158l1 2', .8, .03, 17);
  const F = "'Marker Felt','Chalkboard SE',cursive", tx = (s, css, x) => add(`font-family:${F};white-space:nowrap;line-height:1;${css}`, s, z), easy = tx('close them all', `left:84px;top:26px;font-size:62px;color:${K};mix-blend-mode:multiply`), a = tx('tabs', `left:166px;top:336px;font-size:104px;color:${RD};transform:rotate(-3deg);mix-blend-mode:multiply`), b = tx('place', `left:548px;top:330px;font-size:104px;color:${RD};transform:rotate(-2deg);mix-blend-mode:multiply`);
  ln('M70 70C180 52 330 48 446 54', 1.32, .1, 13);
  const ring = [ln('M372 392C414 416 470 414 516 390', 2.16, .14, 13, RD), ln('M488 372L520 388L502 420', 2.3, .1, 13, RD)];
  const wipe = (e, t, s, d) => { const q = cl((t - s) / d); e.style.opacity = q > 0 ? 1 : 0; e.style.clipPath = `inset(-20% ${100 - q * 106}% -30% -5%)` };
  return t => {
    seq.forEach(([p, s, d]) => { const q = cl((t - s) / d); p.style.strokeDashoffset = 1 - q; p.style.opacity = q > 0 ? 1 : 0 }); wipe(easy, t, .88, .34); wipe(a, t, 1.68, .2); wipe(b, t, 1.94, .2);
    const near = t > .86 && t < 1.6; z.style.transform = near ? 'scale(1.22) translate(70px,62px) rotate(-1deg)' : t < .86 ? 'rotate(.6deg) scale(1.02)' : 'rotate(-.4deg) scale(1.01)';
  };
};
