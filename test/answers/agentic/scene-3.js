export default function (k) {
  k.div("inset:0;background:radial-gradient(circle at 50% 35%,#ffd93f,#fbbf00 85%)");
  const room = k.space({ distance: 11, power: 1.9 }), laptop = k.device("laptop", k.screen({ parent: null, crop: [0.0417, 0.0518, 0.9166, 0.8926] }), { width: 5.6 });
  room.add(laptop); room.floor(-0.1);
  const click = (k.said("click") ?? 0.3) + 0.35, lands = k.said("lands") ?? 2.2;
  k.words("Click this one button.", { x: 110, y: 60, w: 1700, h: 140, size: 104, align: "center", color: "#0a0a0a" });
  k.sound("click", click); k.sound("land", lands + 0.2);
  return t => {
    const open = k.out(k.seg(t, 0, 0.8)), near = k.io(k.seg(t, 0.15, 0.8)) * (1 - k.io(k.seg(t, lands - 0.35, 0.95)));
    laptop.lid.rotation.x = k.mix(1.2, -0.2, open); laptop.rotation.y = k.mix(-0.28, 0.14, k.io(t / k.dur));
    room.look(k.mix(k.mix(-1.2, 0.9, t / k.dur), 1.5, near), k.mix(2.5, 3.15, near), k.mix(10.6, 6.2, near), k.mix(0, 1.35, near), k.mix(1.78, 2.55, near), 0);
  };
}
