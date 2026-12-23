export default function (k) {
  k.div("inset:0;background:#0a0a0a");
  const cut = k.said("cut") ?? 1.6, half = side => {
    const clip = side ? "polygon(0 58%,100% 40%,100% 130%,0 130%)" : "polygon(0 -30%,100% -30%,100% 40%,0 58%)", box = k.div(`left:0;top:70px;width:1920px;height:430px;clip-path:${clip}`);
    k.words("I RAMBLE TOO", { parent: box, x: 60, y: 60, w: 1800, h: 330, size: 262, align: "center", color: "#fecc15", leading: 1 }); return box;
  };
  const top = half(0), low = half(1);
  const me = k.face({ cutout: true, radius: 0, css: "left:300px;top:270px;width:1440px;height:810px;" });
  const line = k.svg('<path d="M0 319L1920 242" stroke="#fff" stroke-width="7" stroke-linecap="round" pathLength="1" stroke-dasharray="1"/>');
  const out = k.words("I just cut it out.", { x: 110, y: 110, w: 1700, h: 220, size: 180, align: "center", color: "#fff", at: cut + 0.35, stagger: 0.06 });
  k.sound("snap", cut); k.sound("land", cut + 0.4);
  return t => {
    const c = k.seg(t, cut, 0.55), fall = c * c;
    top.style.transform = `translate(${fall * -260}px,${fall * -520}px) rotate(${fall * -9}deg)`; low.style.transform = `translate(${fall * 320}px,${fall * 900}px) rotate(${fall * 12}deg)`;
    line.querySelector("path").style.strokeDashoffset = 1 - k.io(k.seg(t, cut - 0.14, 0.18)); line.style.opacity = t < cut - 0.14 ? 0 : 1 - k.seg(t, cut + 0.08, 0.25);
    me.el.style.transformOrigin = "50% 100%"; me.el.style.transform = `scale(${1.02 + 0.05 * (t / k.dur)})`;
  };
}
