export default function (k) {
  k.div("inset:0;background:radial-gradient(circle at 40% 30%,#ffd93f,#fbbf00 85%)");
  const room = k.space({ distance: 12, power: 2 }), colors = ["#d9573f", "#1f6f4a", "#3f74b5", "#c96f9a", "#f08a24", "#111111", "#8a8f3a", "#7a5a3e"];
  const names = ["Work", "Reading", "Lamps", "Music", "Travel", "Bread", "Bills", "Mystery"], shelf = new k.THREE.Group(), wood = "#1f6f4a", W = 1.92, H = 1.42;
  for (let r = 0; r <= 2; r++) { const b = k.box(W * 4 + 0.16, 0.13, 1.5, wood, { round: 0.03, rough: 0.7 }); b.position.set(0, (r - 1) * H, 0); shelf.add(b); }
  for (let c = 0; c <= 4; c++) { const b = k.box(0.13, H * 2 + 0.13, 1.5, wood, { round: 0.03, rough: 0.7 }); b.position.set((c - 2) * W, 0, 0); shelf.add(b); }
  const back = k.box(W * 4, H * 2, 0.06, "#175338", { round: 0.02, rough: 0.8 }); back.position.z = -0.75; shelf.add(back);
  const start = k.said("everything") ?? 1.1, cards = names.map((name, i) => {
    const g = new k.THREE.Group(), card = k.box(1.56, 1.0, 0.2, "#ffffff", { round: 0.07, rough: 0.6 }), dot = k.box(0.26, 0.26, 0.07, colors[i], { round: 0.06 }), l = k.label(name, { size: 0.34, color: "#0a0a0a" });
    dot.position.set(-0.55, 0.26, 0.11); l.position.set(0, -0.14, 0.115); g.add(card, dot, l); g.home = [((i % 4) - 1.5) * W, i < 4 ? H / 2 - 0.13 : -H / 2 - 0.13, 0.42]; g.at = start - 0.5 + i * 0.17; shelf.add(g); return g;
  });
  room.add(shelf); shelf.position.y = 0.55; room.floor(-1.12);
  k.words("Everything has a home now.", { x: 110, y: 890, w: 1700, h: 140, size: 104, align: "center", color: "#0a0a0a" });
  k.sound("snap", start); k.sound("card", start + 0.7);
  return t => {
    cards.forEach((g, i) => {
      const q = k.io(k.seg(t, g.at, 0.6)), side = i % 2 ? 1 : -1, [x, y, z] = g.home;
      g.position.set(k.mix(x + side * 2.2, x, q), k.mix(y + 2.6, y, k.out(q)), k.mix(5.5, z, q)); g.rotation.set((1 - q) * -0.8, (1 - q) * side * 1.2, (1 - q) * side * 0.6); g.visible = t > g.at;
    });
    shelf.rotation.y = k.mix(0.42, -0.2, k.io(t / k.dur));
    room.look(k.mix(1.5, -0.7, t / k.dur), k.mix(2.0, 1.2, t / k.dur), k.mix(11.6, 10.6, t / k.dur), 0, 0.12, 0);
  };
}
