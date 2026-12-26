// best 2.75
// One board. One word on a dark card. Same board, everything recoloured.
PREVIEWS['one-word-turns'] = () => {
  const B = shot('background:#4f8fc7'), I = '#1d2430';
  add(`left:26px;right:26px;top:18px;height:112px;font:700 104px/1 'Times New Roman',Georgia,serif;letter-spacing:-.03em;color:#fff6df;text-align:center`, '', B); const h = B.lastChild;
  // the board is a cream sheet cut into forty lots; its edge never moves
  const bx = 292, by = 146, cw = 59, ch = 55, cells = [...Array(40)].map((_, i) => [i % 8, Math.floor(i / 8)]);
  const b = svg(`<path d="M${bx - 14} ${by - 14}h${cw * 8 + 28}v${ch * 5 + 24}h${-cw * 8 - 28}z" fill="#f6ebcd" stroke="${I}" stroke-width="4"/>` + cells.map(([x, y]) => `<g transform="translate(${bx + x * cw} ${by + y * ch})"><path d="M3 3h${cw - 6}v${ch - 10}h${-cw + 6}z" stroke="${I}" stroke-width="3"/><path class="b" d="M3 3h${cw - 6}v13h${-cw + 6}z" fill="${I}" stroke="${I}" stroke-width="3"/></g>`).join('') + `<g id="one"><path d="M${bx + 3} ${by + 3}h${cw * 8 - 6}v${ch * 5 - 10}h${-cw * 8 + 6}z" fill="#ffcf2e" stroke="${I}" stroke-width="4"/><path d="M${bx + 3} ${by + 3}h${cw * 8 - 6}v40h${-cw * 8 + 6}z" fill="${I}"/><g fill="#f6ebcd"><circle cx="${bx + 28}" cy="${by + 23}" r="8"/><circle cx="${bx + 54}" cy="${by + 23}" r="8"/><circle cx="${bx + 80}" cy="${by + 23}" r="8"/></g><path d="M${bx + 146} ${by + 232}v-88l90-66 90 66v88z" fill="#fffaf0" stroke="${I}" stroke-width="6" stroke-linejoin="round"/><path d="M${bx + 208} ${by + 232}v-56h56v56z" fill="#e2563d" stroke="${I}" stroke-width="6"/><path d="M${bx + 128} ${by + 150}l108-80 108 80" fill="none" stroke="${I}" stroke-width="13" stroke-linejoin="round"/></g>`, undefined, B);
  const one = b.querySelector('#one'), lots = [...b.querySelectorAll('g[transform]')].map(e => e.firstChild), pal = ['#e2563d', '#f6ebcd', '#79b06a', '#f6ebcd', '#e98f3b'];
  // the square gibbon with his sign
  const f = add('left:14px;top:170px;width:260px;height:300px', '', B);
  const sq = svg(`<path d="M200 292V-30" stroke="${I}" stroke-width="13"/><path d="M200 292V-6" stroke="#c89a5c" stroke-width="7"/><path d="M38 144h142v170h-142z" fill="#e2563d" stroke="${I}" stroke-width="4"/><path d="M38 214h142" stroke="${I}" stroke-width="16"/><path d="M92 203h34v22h-34z" fill="#ffcf2e" stroke="${I}" stroke-width="4"/><path d="M168 168h34v26h-34z" fill="#2c2f36" stroke="${I}" stroke-width="4"/>`, 'left:0;top:0;width:260px;height:300px;overflow:visible', f); sq.setAttribute('viewBox', '0 0 260 300');
  const o = I, hd = add(`left:20px;top:2px;width:178px;height:160px;filter:drop-shadow(3px 0 0 ${o}) drop-shadow(-3px 0 0 ${o}) drop-shadow(0 3px 0 ${o}) drop-shadow(0 -3px 0 ${o})`, '', f), hi = add('inset:0;overflow:hidden;clip-path:ellipse(47% 50% at 50% 49%)', '', hd); me(hi, 'left:-49px;top:-2px;width:276px');
  const sg = add(`left:96px;top:-56px;width:190px;height:78px;background:#fff;border:4px solid ${I};font-weight:800;font-size:46px;letter-spacing:-.03em;line-height:66px;text-align:center`, '', f);
  const C = shot(`background:${I}`); const w = add(`left:0;right:0;top:78px;font:700 270px/1 'Times New Roman',Georgia,serif;letter-spacing:-.03em;color:#f6ebcd;text-align:center`, 'Yet', C);
  return t => {
    C.style.display = t >= 1.2 && t < 1.85 ? '' : 'none'; const two = t > 1.85; h.textContent = two ? 'One place' : 'Forty tabs'; sg.textContent = two ? 'told you' : 'I\'m fine';
    lots.forEach((e, i) => { const a = .12 + i * .02; e.setAttribute('fill', t > a ? pal[(i * 7 + Math.floor(i / 8)) % 5] : '#f6ebcd') });
    one.style.display = t > 2.2 ? '' : 'none'; if (two && t < 2.2) lots.forEach((e, i) => { if ((t - 1.95) / .22 > i / 40) e.setAttribute('fill', '#ffcf2e') });
    const s = Math.floor(t * 4) % 2; hd.style.transform = `rotate(${s ? 2 : -2}deg)`; sg.style.transform = `rotate(${s ? -3 : -5}deg)`;
  };
};
