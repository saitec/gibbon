// Night, lit windows, a wet street.
export default function (k) {
  const T = k.THREE, r = k.space({ distance: 12, fov: 44, fog: '#0c1a2b', fogFrom: 8, fogTo: 38, power: 0.35, room: 0.22, light: '#9fc3ff' });
  k.div('left:0;top:0;width:100%;height:100%;background:linear-gradient(#060d18,#1a3350);z-index:-1');
  const windows = (seed, cols, rows) => { const c = document.createElement('canvas'); c.width = cols * 16; c.height = rows * 20; const x = c.getContext('2d'); x.fillStyle = '#0a121d'; x.fillRect(0, 0, c.width, c.height); for (let i = 0; i < cols * rows; i++) { const on = k.rnd(seed + i * 1.37); if (on < 0.52) continue; x.fillStyle = on > 0.9 ? '#fff0c9' : on > 0.66 ? '#ffc36b' : '#6d4a26'; x.fillRect((i % cols) * 16 + 4, Math.floor(i / cols) * 20 + 4, 9, 12); } const m = new T.CanvasTexture(c); m.colorSpace = T.SRGBColorSpace; m.magFilter = T.LinearFilter; return m; };
  const add = (x, z, w, h, d, s) => { const p = windows(s, Math.round(w * 2.2), Math.round(h * 1.7)), m = new T.MeshStandardMaterial({ color: '#0d1622', emissiveMap: p, emissive: '#ffffff', emissiveIntensity: 1.25, roughness: 0.6 }); for (const up of [1, -1]) { const b = new T.Mesh(new T.BoxGeometry(w, h, d), up > 0 ? m : Object.assign(m.clone(), { emissiveIntensity: 0.32 })); b.position.set(x, up * (h / 2) - 2, z); if (up < 0) b.scale.y = -1; r.add(b); } };
  for (let i = 0; i < 32; i++) { const s = i % 2 ? 1 : -1; add(s * (3.1 + k.rnd(i) * 1.1 + (i % 6 > 3 ? 3.4 : 0)), 7 - i * 1.25, 2 + k.rnd(i + 9), 4 + k.rnd(i + 20) * 7, 2, i * 77); }
  const road = new T.Mesh(new T.PlaneGeometry(80, 120), new T.MeshStandardMaterial({ color: '#0b1522', transparent: true, opacity: 0.6, roughness: 0.35 })); road.rotation.x = -Math.PI / 2; road.position.set(0, -1.99, -20); r.add(road);
  return (t) => { const g = k.io(k.seg(t, 0, k.dur)); r.look(k.mix(1.3, -0.7, g), k.mix(3.4, 0.1, g), k.mix(13, 5.5, g), 0, k.mix(0.2, 1.3, g), -12); };
}
