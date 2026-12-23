// One big place. The camera flies past landmarks made of letters and blocks.
export default function (k) {
  const r = k.space({ distance: 12, fov: 40, fog: '#bcd6e6', fogFrom: 14, fogTo: 46, power: 2.2, room: 0.7 });
  k.div('left:0;top:0;width:100%;height:100%;background:linear-gradient(#7fb4d6,#dbe9ef 70%);z-index:-1');
  const ground = k.box(200, 1, 200, '#6f9a78', { rough: 1 }); ground.position.y = -2.5; r.add(ground);
  const tone = ['#e8543f', '#f4f1ea', '#2f5d8a', '#f0b73f', '#3d8f7c'];
  for (let i = 0; i < 46; i++) {
    const s = i % 2 ? 1 : -1, h = 1 + k.rnd(i) * 6, b = k.box(1.4 + k.rnd(i + 50) * 1.6, h, 1.6 + k.rnd(i + 90) * 1.4, tone[i % 5], { round: 0.12, rough: 0.7 });
    b.position.set(s * (3.6 + k.rnd(i + 7) * 7), h / 2 - 2, 8 - i * 1.1); r.add(b);
  }
  const panel = k.device('panel', k.screen({ parent: null }), { width: 6.4 }); panel.position.set(0, 1.4, -14); r.add(panel);
  return (t) => { const g = k.io(k.seg(t, 0, k.dur)); r.look(k.mix(-2.4, 1.1, g), k.mix(3.2, 1.7, g), k.mix(12, -4.5, g), 0, 1.1, -14); };
}
