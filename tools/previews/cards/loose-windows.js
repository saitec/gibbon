// best 2.5
// The busy screen falls back. One part comes forward, and each part turns into the next.
PREVIEWS['loose-windows'] = () => {
  const G = '#1f6f4a'; add('inset:0;background:radial-gradient(circle at 42% 20%,#f7f9f8,#dbe4e4 60%,#c6d3d5)');
  const st = add('left:0;top:0;width:800px;height:450px;perspective:1300px'), w = add('left:0;top:0;width:800px;height:450px;transform-style:preserve-3d', '', st);
  const base = add('left:0;top:-20px;width:860px;height:471px;border-radius:20px;overflow:hidden;box-shadow:0 26px 40px #35505a40', '', w); web(base, 'left:0;top:0;width:860px'); const base2 = web(base, 'left:0;top:0;width:860px', 2);
  const sh = 'box-shadow:0 2px 0 #fff inset,0 -3px 0 #0000000d inset,0 10px 12px #35505a1f,0 26px 38px #35505a3d;', T = 'font-weight:700;letter-spacing:-.03em;white-space:nowrap;';
  const C = ['#e2543c', '#e9a52b', '#3f79bd', '#c9629c'], cards = [['Work', C[0]], ['Reading', C[1]], ['Lamps', C[2]]].map(([n, c]) => { const e = add(`left:0;top:0;width:560px;height:104px;border-radius:26px;background:#fff;${sh}`, '', w); add(`left:26px;top:27px;width:50px;height:48px;border-radius:13px;background:${c}`, '', e); add(`left:98px;top:10px;font-size:64px;color:#17211d;${T}`, n, e); e.tick = svg('<path d="M18 52l22 22 44-48" fill="none" stroke="' + G + '" stroke-width="15" stroke-linecap="round" stroke-linejoin="round"/>', 'right:26px;top:26px;width:52px;height:52px', e); e.tick.setAttribute('viewBox', '0 0 100 100'); return e });
  const M = add(`left:0;top:0;border-radius:30px;overflow:hidden;${sh}`, '', w), b = add(`left:0;right:0;top:0;text-align:center;color:#fff;${T}`, 'Tidy up', M), a = add(`left:36px;top:26px;font-size:62px;color:#17211d;${T}`, '', M), go = add(`right:18px;top:18px;width:92px;height:92px;border-radius:24px;background:${G}`, '', M), ar = svg('<path d="M50 76V26M27 47l23-23 23 23" fill="none" stroke="#fff" stroke-width="12" stroke-linecap="round" stroke-linejoin="round"/>', 'left:18px;top:18px;width:56px;height:56px', go); ar.setAttribute('viewBox', '0 0 100 100');
  const at = (e, x, y, z, s = 1) => e.style.transform = `translate3d(${x}px,${y}px,${z}px) scale(${s})`;
  return t => {
    const lift = io(t, .1, .5), wide = io(t, .95, .32), up = io(t, 1.62, .32), end = io(t, 2.68, .36);
    w.style.transform = `rotateX(${mix(20, 13, t / 3.2)}deg) rotateY(${mix(-24, -15, t / 3.2)}deg) rotateZ(${mix(5, 3, t / 3.2)}deg)`;
    const back = Math.max(0, lift - end); at(base, mix(-20, -40, back), 0, mix(0, -230, back)); base.style.filter = `blur(${back * 2}px) saturate(${1 - .3 * back})`; base.style.opacity = 1 - .25 * back; show(base2, t > 1.7 ? 1 : 0);
    // button, then text box: one shape all the way through
    const press = t > .8 && t < .95 ? .94 : 1, W0 = mix(72, 440, lift), H0 = mix(27, 156, lift), W1 = mix(W0, 640, wide), H1 = mix(H0, 128, wide);
    Object.assign(M.style, { width: W1 + 'px', height: H1 + 'px', borderRadius: mix(mix(7, 38, lift), 34, wide) + 'px', background: wide > .02 ? '#fff' : G }); show(b, 1 - cl(wide * 4)); b.style.fontSize = mix(13, 88, lift) + 'px'; b.style.lineHeight = H0 * .97 + 'px';
    at(M, mix(mix(772, 180, lift), 80, wide), mix(mix(16, 146, lift), mix(160, 40, up), wide), mix(2, 150, lift) - 40 * up, press * mix(1, .86, up)); show(M, 1 - end);
    show(a, wide > .3 ? 1 : 0); show(go, cl(wide * 3 - 2)); go.style.transform = `scale(${t > 1.52 && t < 1.64 ? .86 : 1})`; a.textContent = 'Forty tabs'.slice(0, Math.max(0, Math.floor((t - 1.08) * 30)));
    cards.forEach((e, i) => { const q = k(t, 1.72 + i * .11, .42), f = end; at(e, mix(150, 118, q) + i * 26, mix(60, 152 + i * 96, q) + 40 * f, mix(-60, 70 + i * 14, q) - 170 * f, mix(1, .5, f)); show(e, cl(q * 2.5) * (1 - cl(f * 1.6))); e.tick.firstChild.setAttribute('pathLength', 1); e.tick.firstChild.style.strokeDasharray = 1; e.tick.firstChild.style.strokeDashoffset = 1 - io(t, 1.95 + i * .1, .25) });
  };
};
