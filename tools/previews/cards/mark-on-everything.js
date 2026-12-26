// best 2.7
// Four simple pieces make one mark. Then it goes out into the world, and it never changes shape.
PREVIEWS['mark-on-everything'] = () => {
  const G = '#0d5c3f', P = '#ffb2d6', W = '#fff';
  const Q = ['M0 48A48 48 0 0 1 48 0V48z', 'M52 0H100V48H52z', 'M0 52H48V100H0z', 'M52 76A24 24 0 1 1 100 76A24 24 0 1 1 52 76z'];
  const mark = (x, y, s, c, r = 0) => `<g transform="translate(${x} ${y}) rotate(${r}) scale(${s / 100}) translate(-50 -50)" fill="${c}">${Q.map(d => `<path d="${d}"/>`).join('')}</g>`;
  const a = shot('background:' + P), A = svg(`<g transform="translate(250 75) scale(3)" fill="${G}">${Q.map(d => `<path d="${d}"/>`).join('')}</g>`, undefined, a), ps = [...A.querySelectorAll('path')], flat = [[G, P], [W, G]].map(([b, c]) => { const e = shot('background:' + b); svg(mark(400, 225, 300, c), undefined, e); return e });
  // a street sign
  const sign = shot('background:' + G); svg(`<path d="M0 372H800V450H0z" fill="#0a4730"/><ellipse cx="420" cy="398" rx="120" ry="12" fill="#052a1c"/><path d="M386 300h28v98h-28z" fill="#fff"/><path d="M404 300h10v98h-10z" fill="#c9d6cf"/><path d="M232 34h336l22 14v272l-22 14H254l-22-14z" fill="#d77fae"/><rect x="232" y="34" width="336" height="286" rx="22" fill="${P}"/><rect x="246" y="48" width="308" height="258" rx="14" fill="none" stroke="#fff" stroke-width="7"/>` + mark(400, 177, 196, G), undefined, sign);
  // a mug
  const mug = shot('background:' + W); svg(`<defs><linearGradient id="mg"><stop offset="0" stop-color="#d784b0"/><stop offset=".2" stop-color="${P}"/><stop offset=".66" stop-color="#ffc6e1"/><stop offset="1" stop-color="#d07aa8"/></linearGradient></defs><path d="M0 366H800V450H0z" fill="#eef1ee"/><ellipse cx="420" cy="412" rx="230" ry="20" fill="#0002"/><path d="M540 140c130-20 130 200-4 184" fill="none" stroke="#d784b0" stroke-width="40"/><path d="M540 132c118-20 118 196-4 180" fill="none" stroke="${P}" stroke-width="24"/><path d="M224 70V368q0 40 166 40t166-40V70z" fill="url(#mg)"/><ellipse cx="390" cy="70" rx="166" ry="34" fill="#ffd9ea"/><ellipse cx="390" cy="74" rx="148" ry="26" fill="${G}"/>` + mark(390, 254, 196, G), undefined, mug);
  // him, in the shop
  const Z = shot('background:' + P), wall = svg(mark(640, 150, 420, W), undefined, Z), I = add('left:0;top:0;width:800px;height:450px', '', Z), m = me(I, 'left:120px;top:96px;width:430px'); m.style.filter = 'drop-shadow(0 6px 0 #0d5c3f33)';
  svg(`<defs><linearGradient id="cp" x1="0" x2="1"><stop offset="0" stop-color="#08402b"/><stop offset=".35" stop-color="#137a54"/><stop offset="1" stop-color="#0a4a32"/></linearGradient></defs><path d="M212 168C206 60 262 18 343 18S480 60 476 168Q344 128 212 168z" fill="url(#cp)"/><path d="M286 26q-26 50-26 124M402 26q26 50 26 124" fill="none" stroke="#063522" stroke-width="3" opacity=".6"/><circle cx="343" cy="18" r="9" fill="#08402b"/><path d="M196 172Q344 116 492 172 506 196 480 196 344 158 208 196 182 196 196 172z" fill="#08402b"/><path d="M196 170Q344 114 492 170 500 184 484 186 344 144 204 186 188 184 196 170z" fill="#17885f"/>` + mark(343, 80, 78, P) , undefined, I);
  svg(`<g transform="translate(556 262) scale(.42)"><path d="M320 100c110-16 110 170-4 156" fill="none" stroke="#0a4a32" stroke-width="34"/><path d="M0 40V330q0 40 166 40t166-40V40z" fill="${G}"/><path d="M0 40V330q0 26 60 35V40z" fill="#08402b"/><ellipse cx="166" cy="40" rx="166" ry="34" fill="#17885f"/><ellipse cx="166" cy="44" rx="146" ry="25" fill="#052a1c"/>${mark(172, 218, 190, P)}</g>`, undefined, Z);
  const tee = svg(mark(335, 378, 58, P), undefined, I);
  return t => {
    cut(t, [0, a], [.95, flat[0]], [1.12, flat[1]], [1.3, sign], [1.68, mug], [2.06, Z]);
    ps.forEach((p, i) => { const q = k(t, -.2 + i * .18, .34), [x, y, r] = [[-120, 0, -90], [0, -110, 0], [0, 110, 0], [140, 0, 0]][i]; p.style.transformOrigin = ['24px 24px', '76px 24px', '24px 76px', '76px 76px'][i]; p.style.transform = `translate(${x * (1 - q)}px,${y * (1 - q)}px) rotate(${r * (1 - q)}deg)` });
    [sign, mug].forEach((e, i) => e.style.transform = `scale(${1 + .08 * (t - [1.3, 1.68][i])})`); I.style.transformOrigin = '40% 100%'; I.style.transform = nod(t); wall.style.transform = `scale(${1 + .03 * (t - 2)})`;
  };
};
