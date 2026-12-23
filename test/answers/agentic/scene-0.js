export default function (k) {
  k.div("inset:0;background:#fecc15");
  const back = k.words("GIBBON", { x: 60, y: 70, w: 1800, h: 560, size: 470, align: "center", color: "#0a0a0a", leading: 1 });
  const me = k.face({ cutout: true, radius: 0, css: "left:300px;top:205px;width:1555px;height:875px;" });
  const card = k.div("left:120px;top:770px;width:640px;height:170px;background:#fff;border-radius:22px;box-shadow:0 14px 0 #af8705;");
  k.words("I edit videos.", { parent: card, x: 36, y: 44, w: 570, h: 90, size: 82, color: "#0a0a0a", still: true });
  const lands = k.said("edit") ?? 1.4;
  k.sound("land", back.from); k.sound("card", lands);
  return t => {
    const p = t / k.dur, c = k.back(k.seg(t, lands - 0.1, 0.45));
    back.el.style.transform = `scale(${1 + 0.03 * p})`;
    me.el.style.transform = `translateY(${k.mix(620, 0, k.out(k.seg(t, 0.05, 0.8)))}px) scale(${1.02 + 0.03 * p})`;
    me.el.style.transformOrigin = "50% 100%";
    card.style.opacity = t > lands - 0.1 ? 1 : 0;
    card.style.transform = `translateY(${(1 - c) * 160}px) rotate(${k.mix(5, -4, c)}deg)`;
  };
}
