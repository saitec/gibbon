// A very small globe with a village on it.
export default function (k) {
  const T = k.THREE, r = k.space({ distance: 12, power: 2.6, room: 0.45 }), ball = new T.Group();
  k.div('left:0;top:0;width:100%;height:100%;background:radial-gradient(circle at 40% 30%,#24435c,#0b1722 75%);z-index:-1');
  const put = (o, a, b, up = 0) => { const n = new T.Vector3(Math.cos(b) * Math.sin(a), Math.sin(b), Math.cos(b) * Math.cos(a)); o.position.copy(n.multiplyScalar(2 + up)); o.quaternion.setFromUnitVectors(new T.Vector3(0, 1, 0), n.clone().normalize()); ball.add(o); };
  const mesh = (g, c, o) => { const m = new T.Mesh(g, k.paint(c, { rough: 0.8, ...o })); m.castShadow = m.receiveShadow = true; return m; };
  ball.add(mesh(new T.SphereGeometry(2, 64, 48), '#7fb069'));
  for (let i = 0; i < 9; i++) put(mesh(new T.SphereGeometry(0.62 + k.rnd(i) * 0.3, 32, 16).scale(1, 0.1, 1), '#4f9fc4', { rough: 0.2 }), i * 1.9, Math.sin(i * 2.3) * 0.9, -0.04);
  for (let i = 0; i < 34; i++) { const g = new T.Group(), a = mesh(new T.ConeGeometry(0.17, 0.5, 8), i % 4 ? '#2f6b4a' : '#e07a4f'); a.position.y = 0.36; g.add(a, mesh(new T.CylinderGeometry(0.035, 0.035, 0.3), '#6b4a34')); put(g, i * 2.4, Math.asin(k.rnd(i + 3) * 1.7 - 0.85)); }
  for (let i = 0; i < 9; i++) { const g = new T.Group(), a = k.box(0.42, 0.42, 0.42, ['#f6efe2', '#f2c14e', '#e4572e'][i % 3], { round: 0.03 }), b = mesh(new T.ConeGeometry(0.4, 0.3, 4), '#8c3b2e'); a.position.y = 0.21; b.position.y = 0.57; b.rotation.y = 0.785; g.add(a, b); put(g, i * 0.72 - 0.3, 0.5 * Math.sin(i * 1.7)); }
  r.add(ball);
  return (t) => { ball.rotation.set(0.34, t * 0.62, 0.12); r.look(0, 0.9, 11.4, 0, 0.1, 0); };
}
