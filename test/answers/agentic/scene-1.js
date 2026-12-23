export default function (k) {
  k.div("inset:0;background:radial-gradient(circle at 50% 30%,#ffd93f,#fbbf00 85%)");
  const room = k.space({ distance: 12, power: 2.1 }), colors = ["#d9573f", "#1f6f4a", "#3f74b5", "#c96f9a", "#111111", "#f08a24"];
  const cards = Array.from({ length: 40 }, (_, i) => {
    const card = k.box(1.5, 1.02, 0.16, "#ffffff", { round: 0.07, rough: 0.6 }), dot = k.box(0.26, 0.26, 0.06, colors[i % 6], { round: 0.06 });
    const strip = k.box(1.0, 0.09, 0.03, "#d9d9d2", { round: 0.02 }), line = k.box(0.7, 0.09, 0.03, "#d9d9d2", { round: 0.02 });
    dot.position.set(-0.52, 0.27, 0.09); strip.position.set(-0.05, -0.05, 0.08); line.position.set(-0.2, -0.26, 0.08); card.add(dot, strip, line); room.add(card);
    const ring = i % 14, row = Math.floor(i / 14);
    card.home = { x: (ring - 6.5) * 0.98 + (k.rnd(i) - 0.5) * 0.7, y: -1.62 + row * 0.5 + k.rnd(i + 5) * 0.2, z: -1.7 + (2 - row) * 1.25 + (k.rnd(i + 9) - 0.5) * 0.8, rx: -1.15 + k.rnd(i + 20) * 0.5, ry: (k.rnd(i + 30) - 0.5) * 1.1, rz: (k.rnd(i + 40) - 0.5) * 1.3, at: 0.05 + i * 0.045 };
    return card;
  });
  const at = k.said("40") ?? 0.8, again = k.said("40", at + 0.6) ?? at + 1.6;
  const big = k.letters("40", { size: 3.5, depth: 1.1, color: "#0a0a0a", rough: 0.35 }); room.add(big); room.floor(-2.1);
  const words = k.words("tabs open", { x: 120, y: 880, w: 1680, h: 150, size: 130, align: "center", color: "#0a0a0a", at: k.said("tabs") ?? at + 0.4 });
  k.sound("land", at + 0.25); k.sound("pile", 0.3);
  return t => {
    cards.forEach(card => {
      const h = card.home, q = k.seg(t, h.at, 0.55), fall = q * q, bounce = q >= 1 ? Math.abs(Math.sin(k.seg(t, h.at + 0.55, 0.3) * Math.PI)) * 0.16 : 0;
      card.position.set(h.x, k.mix(7.5, h.y, fall) + bounce, h.z); card.rotation.set(h.rx + (1 - q) * 2, h.ry, h.rz + (1 - q) * 1.6);
    });
    const drop = k.back(k.seg(t, at - 0.1, 0.5)), hop = Math.sin(k.seg(t, again, 0.35) * Math.PI) * 0.3;
    big.position.set(0, k.mix(9, 0.05, drop) + hop, 0.2); big.rotation.y = k.mix(-0.5, 0.12, k.out(t / k.dur));
    room.look(k.mix(-1.6, 1.2, t / k.dur), k.mix(1.9, 1.3, t / k.dur), k.mix(13.4, 11.8, t / k.dur), 0, 0.15, 0);
  };
}
