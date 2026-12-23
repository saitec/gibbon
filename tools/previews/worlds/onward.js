// The recording fills the frame, then turns out to be standing somewhere.
export default function (k) {
  const T = k.THREE, r = k.space({ distance: 12, fov: 34, fog: '#f0c9a4', fogFrom: 16, fogTo: 48, power: 2.1, room: 0.6, light: '#ffd9ad' });
  k.div('left:0;top:0;width:100%;height:100%;background:linear-gradient(#5f8fae,#f3c69a 72%);z-index:-1');
  const mesh = (g, c) => { const m = new T.Mesh(g, k.paint(c, { rough: 1 })); m.castShadow = m.receiveShadow = true; return m; };
  const land = new T.PlaneGeometry(90, 70, 120, 90).rotateX(-Math.PI / 2), p = land.attributes.position;
  for (let i = 0; i < p.count; i++) { const x = p.getX(i), z = p.getZ(i); p.setY(i, -2.6 + (Math.sin(x * 0.42 + z * 0.16) * 0.35 + Math.sin(z * 0.5) * 0.18) + Math.max(0, Math.abs(x) - 6) * 0.13 + Math.max(0, -z - 9) * 0.1); }
  land.computeVertexNormals(); r.add(mesh(land, '#d08f5f'));
  for (let i = 0; i < 9; i++) { const h = 5 + k.rnd(i) * 7, m = mesh(new T.ConeGeometry(3 + k.rnd(i + 3) * 2.4, h, 7), i % 2 ? '#8b5a4a' : '#a86f52'); m.position.set((i - 4) * 5.4, h / 2 - 3.2, -22 - k.rnd(i + 6) * 8); m.rotation.y = i; r.add(m); }
  const panel = k.device('panel', k.screen({ parent: null }), { width: 7 }); panel.position.set(0, 0.5, 0); r.add(panel);
  for (const x of [-2.6, 2.6]) { const leg = k.box(0.2, 3, 0.2, '#2b2521', { round: 0.04 }); leg.position.set(x, -2.6, -0.1); r.add(leg); }
  return (t) => { const g = k.io(k.seg(t, 0.25, k.dur - 0.7)); r.look(k.mix(0, 5.6, g), k.mix(0.5, 1.7, g), k.mix(6.3, 13.4, g), k.mix(0, 0.3, g), k.mix(0.5, 0.35, g), 0); };
}
