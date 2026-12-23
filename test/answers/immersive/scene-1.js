export default function (k) {
  k.media("swing", { start: 3.1, speed: 0.75, css: "left:0;top:0;width:1920px;height:1080px;" });
  k.div("inset:0;background:linear-gradient(90deg,#07140ccc 0%,#07140c99 48%,#07140c22 100%)");
  const d = k.depth(), hang = d.layer(60);
  const vine = k.div("left:452px;top:-60px;width:8px;height:300px;background:linear-gradient(#4a3a26,#6b5434);border-radius:4px;transform-origin:50% 0", hang);
  const card = k.div("left:-216px;top:290px;width:440px;height:290px;background:#fdfbf4;border-radius:14px;box-shadow:0 30px 60px #0007;overflow:hidden", vine);
  k.div("left:0;top:0;width:100%;height:58px;background:#ece7da", card); k.div("left:24px;top:16px;width:26px;height:26px;border-radius:50%;background:#d9573f", card);
  [360, 280, 320].forEach((w, i) => k.div(`left:28px;top:${96 + i * 50}px;width:${w}px;height:20px;border-radius:10px;background:#dcd6c6`, card));
  const notes = [0, 1, 2].map(i => { const e = k.div("left:640px;top:330px;width:80px;height:100px", hang); k.svg('<g fill="#fecc15"><path d="M22 70V14l40-10v54" fill="none" stroke="#fecc15" stroke-width="9"/><ellipse cx="12" cy="72" rx="15" ry="11"/><ellipse cx="52" cy="60" rx="15" ry="11"/></g>', e); return e; });
  k.words("You will\nnever find it.", { x: 130, y: 690, w: 1300, h: 320, size: 142, color: "#fffdf5", leading: 1.02 });
  k.sound("snap", 0.25);
  return t => {
    const drop = k.back(k.seg(t, 0, 0.55)), beat = Math.sin(t * Math.PI * 3.6);
    vine.style.transform = `translateY(${(1 - drop) * -640}px) rotate(${beat * 4}deg)`; card.style.transform = `translateY(${Math.abs(beat) * -12}px)`;
    notes.forEach((e, i) => { const p = (t * 0.7 + i / 3) % 1; e.style.transform = `translate(${p * 130 + Math.sin(p * 9 + i) * 18}px,${-p * 250}px) rotate(${Math.sin(p * 7) * 14}deg)`; e.style.opacity = Math.sin(p * Math.PI) * drop; });
    d.look({ x: k.mix(-30, 40, t / k.dur), push: k.mix(0, 70, t / k.dur), turn: k.mix(-3, 2, t / k.dur) });
  };
}
