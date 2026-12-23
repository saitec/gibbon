// Islands above the clouds, and the camera glides between them.
export default function (k) {
  const T = k.THREE, r = k.space({ distance: 12, fov: 34, fog: '#e7eef2', fogFrom: 13, fogTo: 34, power: 2.3, room: 0.7 }), all = [];
  k.div('left:0;top:0;width:100%;height:100%;background:linear-gradient(#8fbfdc,#f0f2ef 78%);z-index:-1');
  const mesh = (g, c, o) => { const m = new T.Mesh(g, k.paint(c, { rough: 0.95, ...o })); m.castShadow = m.receiveShadow = true; return m; };
  const island = (x, y, z, s, top) => { const g = new T.Group(), rock = new T.ConeGeometry(1.7, 2.5, 9, 4).rotateX(Math.PI), p = rock.attributes.position; for (let i = 0; i < p.count; i++) { const q = 1 + (k.rnd(Math.round(p.getX(i) * 31 + p.getZ(i) * 17 + p.getY(i) * 7)) - 0.5) * 0.28; p.setX(i, p.getX(i) * q); p.setZ(i, p.getZ(i) * q); } rock.computeVertexNormals(); const a = mesh(rock, '#8a7563'), b = mesh(new T.CylinderGeometry(1.76, 1.62, 0.34, 28), '#86ad5a'); a.position.y = -1.36; g.add(a, b, top); g.position.set(x, y, z); g.scale.setScalar(s); r.add(g); all.push([g, y]); };
  const house = () => { const g = new T.Group(), a = k.box(1.1, 0.9, 0.9, '#f7f0e2', { round: 0.04 }), b = mesh(new T.ConeGeometry(0.95, 0.65, 4), '#d5573b'); a.position.y = 0.6; b.position.y = 1.36; b.rotation.y = 0.785; g.add(a, b); return g; };
  const tree = () => { const g = new T.Group(), a = mesh(new T.CylinderGeometry(0.1, 0.16, 1.1), '#6f4c33'), b = mesh(new T.IcosahedronGeometry(0.85, 2), '#3f7f55'); a.position.y = 0.7; b.position.y = 1.7; g.add(a, b); return g; };
  const stone = () => { const g = new T.Group(); [[0, 0.75, 1.5], [0.62, 0.45, 0.8], [-0.6, 0.4, 0.7]].forEach(([x, y, h]) => { const b = k.box(0.42, h, 0.42, '#cfd4d4', { round: 0.09 }); b.position.set(x, y + 0.1, 0); g.add(b); }); return g; };
  island(-3.1, 0.2, 0.5, 1.15, house()); island(1.5, 0.95, -3.4, 1.25, tree()); island(4.9, -0.5, -1.6, 0.9, stone()); island(-1.2, 2.5, -10, 1.3, tree());
  for (let i = 0; i < 40; i++) { const c = mesh(new T.IcosahedronGeometry(1.1 + k.rnd(i) * 1.5, 2), '#ffffff', { rough: 1 }); c.scale.y = 0.42; c.castShadow = false; c.position.set((k.rnd(i + 5) - 0.5) * 30, -4.1 - k.rnd(i + 2) * 0.7, 4 - k.rnd(i + 8) * 24); r.add(c); }
  return (t) => { all.forEach(([g, y], i) => (g.position.y = y + Math.sin(t * 1.1 + i * 1.7) * 0.09)); const g = k.io(k.seg(t, 0, k.dur)); r.look(k.mix(-3.4, 2.4, g), k.mix(1.4, 2.3, g), k.mix(9.8, 8.6, g), k.mix(-1.4, 1.4, g), 0.15, -1.6); };
}
