// best 2.35
// One long street. See all of it, then slide along to the hall where every tab ends up.
PREVIEWS['one-big-place'] = () => {
  add('inset:0;background:linear-gradient(#a9d8ea,#e3f1ea 70%)');
  const far = shot(), W = add('left:0;top:0;width:1700px;height:450px;transform-origin:0 0'), warm = add('inset:0;background:linear-gradient(#ffb45c,#ffd98a);mix-blend-mode:multiply');
  const big = 'left:0;top:0;width:1700px;height:450px;overflow:visible;', SH = 'filter:drop-shadow(3px 5px 0 #3b2a1a38);';
  const S2 = (inner, css = '') => { const e = svg(inner, big + css, W); e.setAttribute('viewBox', '0 0 1700 450'); return e };
  // sun, clouds, hills
  const hills = svg('<circle cx="600" cy="80" r="46" fill="#fff3c4"/><g fill="#fff" opacity=".85"><rect x="60" y="66" width="190" height="34" rx="17"/><rect x="104" y="42" width="96" height="50" rx="25"/><rect x="760" y="110" width="210" height="34" rx="17"/><rect x="810" y="84" width="96" height="50" rx="25"/></g><path d="M-100 300C60 170 210 190 340 260S620 150 800 230s300-40 500 60v400H-100z" fill="#b9d59a"/><path d="M-100 340C90 250 260 290 420 310s360-80 880 20v400H-100z" fill="#9cc47c"/>', 'left:0;top:0;width:800px;height:450px;overflow:visible', far);
  // field rows and the ground
  S2('<path d="M-400 352H2300V900H-400z" fill="#7fae5e"/><path d="M-400 372H2300V430H-400z" fill="#e6cd92"/><path d="M-400 430H2300V442H-400z" fill="#c9a96a"/>');
  const tree = (x, y, r, c) => `<rect x="${x - 6}" y="${y}" width="12" height="${360 - y}" fill="#7a5233"/><circle cx="${x}" cy="${y - r * .4}" r="${r}" fill="${c}"/><circle cx="${x - r * .35}" cy="${y - r * .75}" r="${r * .5}" fill="#fff" opacity=".13"/>`;
  S2([[30, 260, 52, '#5f9a50'], [372, 235, 62, '#4f8a49'], [705, 250, 54, '#6aa757'], [1010, 220, 66, '#4f8a49'], [1590, 230, 74, '#5f9a50']].map(a => tree(...a)).join(''), SH);
  // small houses, one kind of tab each
  const house = (x, w, h, wall, roof, name) => `<path d="M${x} ${362 - h}h${w}v${h}h${-w}z" fill="${wall}"/><path d="M${x - 18} ${364 - h}L${x + w / 2} ${364 - h - w * .42}L${x + w + 18} ${364 - h}z" fill="${roof}"/>${[0, 1, 2].map(i => `<path d="M${x + 8 + i * w / 3} ${362 - h}v${h}" stroke="#0001" stroke-width="3"/>`).join('')}<path d="M${x + w / 2 - 24} 362v-66q24-24 48 0v66z" fill="#5a3b24"/><rect x="${x + 10}" y="${372 - h}" width="${w - 20}" height="38" rx="4" fill="#fbf3dc"/><text x="${x + w / 2}" y="${401 - h}" text-anchor="middle" font-size="29" font-weight="800" fill="#4a3220">${name}</text>`;
  S2(house(90, 190, 150, '#e3bd7a', '#a5603a', 'WORK') + house(478, 180, 138, '#d9a866', '#7d4a2c', 'READING') + house(800, 156, 150, '#e8cb90', '#a5603a', 'LAMPS'), SH);
  // the hall
  S2(`<path d="M1110 150h420v212h-420z" fill="#b97f49"/>${[...Array(11)].map((_, i) => `<path d="M${1142 + i * 38} 150v212" stroke="#8f5c31" stroke-width="4"/>`).join('')}<path d="M1072 164L1320 8l248 156z" fill="#7d4527"/><path d="M1072 164L1320 8l248 156h-34L1320 32 1106 164z" fill="#94552f"/><path d="M1128 362V214h140v148z" fill="#3a2415"/><path d="M1122 212h152" stroke="#5f3a20" stroke-width="12"/>`, SH);
  const win = add('left:1306px;top:172px;width:196px;height:172px;background:#ffe3a0;border:11px solid #5f3a20;border-radius:98px 98px 6px 6px;overflow:hidden', '', W), m = me(win, 'left:-6px;top:6px;width:186px');
  add('left:1204px;top:86px;width:232px;height:66px;background:#fbf3dc;border:5px solid #5f3a20;border-radius:7px;font-weight:800;font-size:43px;letter-spacing:-.02em;color:#4a3220;text-align:center;line-height:54px;white-space:nowrap;box-shadow:3px 5px 0 #3b2a1a55', 'One place', W);
  // carts of tabs rolling to the hall
  const tab = (x, y, c, r = 0) => `<g transform="translate(${x} ${y}) rotate(${r})"><rect width="44" height="33" rx="4" fill="#fffaf0"/><path d="M0 11V4q0-4 4-4h36q4 0 4 4v7z" fill="${c}"/></g>`, C = ['#e0694a', '#3f86a8', '#e2a72e', '#6d9c50'];
  const road = add('left:0;top:0;width:1268px;height:450px;overflow:hidden', '', W);
  const carts = [0, 1, 2].map(n => { const g = S2(`<g>${[...Array(7)].map((_, i) => tab([6, 50, 94, 26, 74, 50, 0][i], [-84, -86, -83, -117, -118, -150, -52][i], C[(i + n) % 4], [-3, 2, 4, 5, -4, 3, -6, 5, 8, 0][i])).join('')}<path d="M-8 -52h164l-14 40H8z" fill="#8c5a33"/><path d="M-4 -40h156" stroke="#6b4226" stroke-width="4"/><path d="M150 -40l54 -10" stroke="#6b4226" stroke-width="8" stroke-linecap="round"/></g>` + [34, 114].map(x => `<g class="w" style="transform-origin:${x}px -4px"><circle cx="${x}" cy="-4" r="23" fill="#d9a866" stroke="#4a3220" stroke-width="7"/><path d="M${x - 20} -4h40M${x} -24v40" stroke="#4a3220" stroke-width="5"/></g>`).join(''), SH); road.append(g); g.style.transformOrigin = '0 0'; g.w = g.querySelectorAll('.w'); return g });
  const T = add(`left:0;right:0;top:24px;${H}font-size:104px;color:#3f2a1a`, 'Forty tabs'); T.className = 'c';
  return t => {
    const all = t < 1.2, u = Math.min(1.2, Math.max(0, t - 1.2)), x = all ? 0 : 730 + u * 100;
    W.style.transform = all ? 'translate(0px,214px) scale(.471)' : `translateX(${-x}px)`;
    hills.style.transform = all ? 'translateY(-6px) scale(.8)' : `translateX(${0}px)`;
    show(T, all ? k(t, .02, .2) : 0); show(warm, all ? 0 : .34 * (t > 2.2 ? 1 : 0));
    carts.forEach((g, i) => { const cx = 210 + i * 330 + t * 104; const q = cl((cx - 975) / 115); g.style.transform = `translate(${cx}px,${mix(412, 345, q)}px) scale(${mix(1, .8, q)})`; g.w.forEach(w => w.style.transform = `rotate(${t * 210}deg)`) });
    
  };
};
