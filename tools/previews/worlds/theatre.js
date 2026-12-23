// A pop-up book: layers of thick paper stand up one after another.
export default function (k) {
  const T = k.THREE, r = k.space({ distance: 12, power: 2.7, room: 0.32, light: '#ffe9c9' });
  k.div('left:0;top:0;width:100%;height:100%;background:radial-gradient(circle at 50% 40%,#3b2a24,#120c0a 80%);z-index:-1');
  const sheet = (pts, c, z) => { const s = new T.Shape(pts.map(([x, y]) => new T.Vector2(x, y))), m = new T.Mesh(new T.ExtrudeGeometry(s, { depth: 0.05, bevelEnabled: false }), k.paint(c, { rough: 1 })), g = new T.Group(); m.castShadow = m.receiveShadow = true; g.add(m); g.position.set(0, -1.7, z); r.add(g); return g; };
  const hill = (h, n, seed) => { const p = [[-4.6, 0]]; for (let i = 0; i <= 40; i++) { const x = -4.6 + i * 0.23; p.push([x, h + Math.sin(i * 0.33 * n + seed) * 0.4 + Math.sin(i * 0.9 + seed) * 0.09]); } p.push([4.6, 0]); return p; };
  const book = k.box(10, 0.3, 6.4, '#efe3cd', { round: 0.08, rough: 1 }); book.position.set(0, -1.86, 0); r.add(book);
  const sun = new T.Mesh(new T.CylinderGeometry(0.85, 0.85, 0.06, 48).rotateX(Math.PI / 2), k.paint('#e9a13b', { rough: 1 })); sun.castShadow = true; r.add(sun);
  const layers = [sheet(hill(2.9, 1.1, 0.4), '#7ea6a3', -2.2), sheet(hill(2.0, 1.5, 2), '#4f7f7a', -1.2), sheet(hill(1.25, 1.2, 4), '#2f5a58', -0.1), sheet(hill(0.62, 2, 1), '#c9583c', 1.2)];
  const trees = [-3.1, -2.2, 1.9, 2.9, 3.6].map((x, i) => { const h = 1.5 + k.rnd(i) * 0.9, g = sheet([[-0.5, 0], [-0.1, 0], [-0.1, 0.3], [-0.55, 0.3], [0, h], [0.55, 0.3], [0.1, 0.3], [0.1, 0]], '#f2e7d3', 0.55 + (i % 2) * 0.3); g.position.x = x; return g; });
  return (t) => {
    [...layers, ...trees].forEach((g, i) => (g.rotation.x = k.mix(-1.5, 0, k.back(k.seg(t, 0.1 + i * 0.1, 0.55)))));
    sun.position.set(1.6, k.mix(-1.4, 2.2, k.out(k.seg(t, 0.8, 1))), -1.75);
    r.look(k.mix(-2.6, 2.2, t / k.dur), 2.3, 9.6, 0, 0.1, 0);
  };
}
