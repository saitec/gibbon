// best 1.5
PREVIEWS['odd-one-out'] = () => {
  const defs = `<filter id="fib" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency=".03 .045" numOctaves="6" seed="4" result="n"/><feColorMatrix in="n" values="0 0 0 0 .35  0 0 0 0 .24  0 0 0 0 .1  .75 0 0 0 -.24"/></filter><filter id="cutp" x="-10%" y="-10%" width="125%" height="130%"><feTurbulence type="fractalNoise" baseFrequency=".05" numOctaves="2" seed="2"/><feDisplacementMap in="SourceGraphic" scale="4" result="d"/><feDropShadow in="d" dx="3" dy="6" stdDeviation="4" flood-color="#3a2408" flood-opacity=".5"/></filter>`;
  const map = (p, land, sea) => { const e = add('inset:-60px;background:' + land, '', p); const v = svg(`<defs>${defs}</defs><path d="M560-60C520 60 640 120 600 220S690 330 640 520L900 520 900-60z" fill="${sea}" stroke="#7b6a45" stroke-width="3"/><path d="M546-60C506 60 626 124 586 222S676 334 626 520" fill="none" stroke="#7b6a4566" stroke-width="2"/><path d="M80-20C120 90 40 160 130 250S90 380 170 500" fill="none" stroke="#7b6a4540" stroke-width="4"/><path d="M130 250C230 230 300 300 420 270S540 230 594 236" fill="none" stroke="#7b6a4540" stroke-width="4"/>`, 'inset:0;width:100%;height:100%', e); svg('<rect width="800" height="450" filter="url(#fib)"/>', 'inset:0;width:100%;height:100%;mix-blend-mode:multiply', e); return e };
  const S1 = {
    mail: '<path d="M-52-34H52V34H-52z"/><path d="M-46-28L0 10 46-28" fill="none" stroke="#b9a77c" stroke-width="6"/>',
    book: '<path d="M0-26C-18-40-42-40-58-32V34C-42 26-18 26 0 40 18 26 42 26 58 34V-32C42-40 18-40 0-26z"/><path d="M0-24V36" stroke="#b9a77c" stroke-width="6"/>',
    note: '<path d="M-26-42L42-54V22A20 15-12 1 1 28 8V-24L-12-17V34A20 15-12 1 1-26 20z"/>' };
  const a = shot('overflow:hidden'), ma = map(a, '#e9d9b0', '#a9cdd0'), row = (n, y) => svg(`<g transform="translate(118 ${y}) scale(1.2)" fill="#fffdf6" filter="url(#cutp)">${S1[n]}</g>`, 'inset:0;width:800px;height:450px', a);
  const r = [row('mail', 82), row('book', 220), row('note', 366)], arr = [82, 220].map(y => svg(`<path d="M212 ${y}H292" fill="none" stroke="#2c2212" stroke-width="7" stroke-linecap="round"/><path d="M272 ${y - 20}l24 20-24 20" fill="none" stroke="#2c2212" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"/>`, 'inset:0;width:800px;height:450px', a));
  const lab = (x, y, c, n, p = a) => { const e = add(`left:${x}px;top:${y}px;filter:drop-shadow(2px 5px 3px #3a240866)`, '', p); add(`position:relative;background:${c};color:#fff;${H}font-size:80px;padding:8px 20px 16px;clip-path:polygon(0 4%,30% 0,62% 3%,100% 0,98% 40%,100% 97%,60% 100%,25% 97%,1% 100%,2% 50%)`, n, e).style.position = 'relative'; return e };
  const l = [lab(318, 36, '#c8452f', 'WORK'), lab(318, 174, '#2f7386', 'READ')], q0 = add(`left:216px;top:290px;${H}font-size:150px;color:#2c2212`, '?', a);
  const paper = 'filter:sepia(.25) contrast(1.05) drop-shadow(3px 0 0 #fffdf6) drop-shadow(-3px 0 0 #fffdf6) drop-shadow(0 -3px 0 #fffdf6) drop-shadow(3px 6px 5px #3a240877)', m = me(a, 'right:-52px;bottom:-22px;width:318px;' + paper);
  const b = shot('overflow:hidden'), mb = map(b, '#eadcb8', '#eadcb8'), big = svg(`<g transform="translate(262 226) scale(3.7)" fill="#fffdf6" filter="url(#cutp)">${S1.note}</g>`, 'inset:0;width:800px;height:450px', b), why = add(`left:470px;top:150px;${H}font-size:158px;color:#2c2212`, 'Why?', b); why.style.fontSize = '118px';
  return t => {
    cut(t, [0, a], [2.15, b]); const st = Math.floor(t * 12) / 12;
    ma.style.transform = `translate(${-14 * io(t, 0, 2)}px,0) scale(1.05)`; mb.style.transform = `scale(${1.2 - .03 * (t - 2.1)})`;
    r.forEach((e, i) => { const q = k(t, [-.4, .42, .95][i], .28); show(e, cl(q * 3)); e.style.transform = `translateX(${(1 - q) * -90}px)` });
    arr.forEach((e, i) => ink(e, t, [.12, .62][i], .2)); l.forEach((e, i) => pop(e, t, [.25, .75][i], .25, 0, `rotate(${[-2, 1.6][i]}deg)`));
    pop(q0, t, 1.2, .25, 20, 'rotate(6deg)'); m.style.transform = `rotate(${Math.sin(st * 5) * 1.2}deg)`;
    const j = k(t, 2.15, .3); big.style.transformOrigin = '262px 226px'; big.style.transform = `scale(${mix(1.5, 1, j) + .02 * (t - 2.2)}) rotate(${Math.sin(st * 4) * 1.5 - 3}deg)`; pop(why, t, 2.4, .25);
  };
};
