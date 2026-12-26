// best 1.5
// He says it, the screen shows it. Whoever has the turn gets the room, and one ribbon runs through both.
PREVIEWS['say-it-show-it'] = () => {
  add('inset:0;background:#fff'); const G = 'M-40 392C120 470 250 250 400 226S640 -20 850 66', rb = svg(`<defs><linearGradient id="rb"><stop offset="0" stop-color="#ff5c39"/><stop offset=".5" stop-color="#ff8f6b"/><stop offset="1" stop-color="#ffb13d"/></linearGradient></defs><path d="${G}" fill="none" stroke="#ffe3d8" stroke-width="86"/><path id="run" d="${G}" pathLength="1" fill="none" stroke="url(#rb)" stroke-width="86"/>`), run = rb.querySelector('#run');
  const pane = () => add('top:26px;height:398px;overflow:hidden;border-radius:26px;background:#eee'), a = pane(), b = pane(), r = pic('room.jpg', 'height:470px;width:836px;max-width:none;top:-26px', a), shade = add('left:0;right:0;bottom:0;height:200px;background:linear-gradient(#0000,#0009)', '', a), say = add(`left:26px;bottom:26px;width:480px;${H}font-size:84px;color:#fff`, '', a);
  const one = web(b, 'max-width:none;transform-origin:0 0'), two = web(b, 'max-width:none;transform-origin:0 0', 2), ring = svg('<path fill="none" stroke="#ff5c39" stroke-width="11" stroke-linecap="round"/>', 'left:0;top:0;width:800px;height:450px', b), line = ring.firstChild;
  return t => {
    const g1 = io(t, .72, .32), g2 = io(t, 1.78, .3), g3 = io(t, 2.32, .32), show2 = t > 1.92, f = 1 - g1 + g2 - g3, wa = mix(208, 508, f), u = show2 ? t - 2.32 : t - .72;
    a.style.left = '26px'; a.style.width = wa + 'px'; b.style.left = 26 + wa + 18 + 'px'; b.style.width = 800 - 52 - 18 - wa + 'px'; r.style.left = wa / 2 - 384 + 'px'; r.style.transform = `translateY(${Math.sin(t * 9) * 1.6 * f}px) rotate(${Math.sin(t * 4.3) * .6 * f}deg) scale(1.04)`;
    say.textContent = show2 ? 'One place' : 'Forty tabs'; show(say, cl(f * 2.2 - 1.2)); say.style.transform = `translateX(${(f - 1) * 60}px)`; show(shade, f);
    show(one, show2 ? 0 : 1); show(two, show2 ? 1 : 0); const z = io(u, .12, .45);
    // push in until the thing that changes fills a third of the pane
    one.style.width = '1000px'; one.style.transform = `translate(${12 * z}px,${-8 * z}px) scale(${mix(.62, 1.02, z)})`; two.style.width = '1000px'; two.style.transform = `translate(${-30 * z}px,${-150 * z}px) scale(${mix(.62, 1.62, z)})`;
    line.setAttribute('pathLength', 1); line.setAttribute('d', show2 ? 'M28 128C120 142 230 116 316 128' : 'M40 112C150 88 306 98 312 134 316 178 70 188 28 160 6 136 40 108 130 102'); line.style.strokeDasharray = 1; line.style.strokeDashoffset = 1 - io(u, .5, .35); show(line, u > .5 ? 1 : 0);
    run.style.strokeDasharray = '1 1'; run.style.strokeDashoffset = 1 - (show2 ? mix(.45, 1, g3) * (g2 ? 1 : 0) : mix(.45, 1, g1));
  };
};
