// best 2.15
PREVIEWS['storm-watch'] = () => { // One lamp, one old television, and something outside that gets closer with every flash
  const c = document.createElement('canvas'); c.style.cssText = 'position:absolute;inset:0;width:800px;height:450px'; S.append(c);
  const ready = Promise.all([import('/three.js'), import('/sculpt.js')]).then(async ([T, Z]) => {
    const r = new T.WebGLRenderer({ canvas: c, antialias: true, preserveDrawingBuffer: true }); r.setPixelRatio(2); r.setSize(800, 450, false);
    r.shadowMap.enabled = true; r.shadowMap.type = T.PCFSoftShadowMap; r.toneMapping = T.ACESFilmicToneMapping;
    const s = new T.Scene(), cam = new T.PerspectiveCamera(36, 16 / 9, .1, 200), rnd = Z.rng(7), root = new T.Group(); s.add(root);
    const look = (x, y, z, a, b, d) => { cam.position.set(x, y, z); cam.lookAt(a, b, d); };
    const paint = (w, h, f) => { const e = document.createElement('canvas'); e.width = w; e.height = h; f(e.getContext('2d')); const m = new T.CanvasTexture(e); m.colorSpace = T.SRGBColorSpace; m.anisotropy = 8; return m; };
    // Soft lumps and fine tooth, so surfaces look handled
    const lumps = paint(256, 256, x => { const d = x.createImageData(256, 256); for (let i = 0; i < 65536; i++) { const u = i % 256, v = i >> 8, q = 128 + 70 * Z.noise(u / 22, v / 22, 3) + 26 * Z.noise(u / 5, v / 5, 9) + 14 * Z.noise(u, v, 5); d.data.set([q, q, q, 255], i * 4); } x.putImageData(d, 0, 0); }); lumps.wrapS = lumps.wrapT = T.RepeatWrapping; lumps.colorSpace = T.NoColorSpace;
    const mat = (color, o = {}) => new T.MeshStandardMaterial({ color, roughness: .82, bumpMap: lumps, bumpScale: 1.6, ...o });
    const put = (g, m, x = 0, y = 0, z = 0, p = root) => { const e = new T.Mesh(g, typeof m === 'string' ? mat(m) : m); e.position.set(x, y, z); e.castShadow = e.receiveShadow = true; p.add(e); return e; };
    const box = (w, h, d, m, x, y, z, p, R = .07) => put(new T.RoundedBoxGeometry(w, h, d, 4, Math.min(R, w / 2.01, h / 2.01, d / 2.01)), m, x, y, z, p);
    const ball = (q, m, x, y, z, p) => put(new T.SphereGeometry(q, 32, 24), m, x, y, z, p), tube = (a, b, h, m, x, y, z, p) => put(new T.CylinderGeometry(a, b, h, 36), m, x, y, z, p);
    const group = (x = 0, y = 0, z = 0, p = root) => { const g = new T.Group(); g.position.set(x, y, z); p.add(g); return g; };
    const sun = (color, power, x, y, z, w = 9) => { const l = new T.DirectionalLight(color, power); l.position.set(x, y, z); l.castShadow = true; l.shadow.mapSize.set(2048, 2048); Object.assign(l.shadow.camera, { left: -w, right: w, top: w, bottom: -w, near: .1, far: 60 }); l.shadow.bias = -.0006; l.shadow.normalBias = .03; l.shadow.radius = 5; s.add(l, l.target); return l; };
    const sky = (a, b) => { const l = new T.HemisphereLight(a, b, 1); s.add(l); return l; };
    const ape = await new T.TextureLoader().loadAsync('/media/gibbon.webp'); ape.colorSpace = T.SRGBColorSpace; ape.anisotropy = 8;
    const him = (h, x, y, z, p) => { const e = put(new T.PlaneGeometry(h * .987, h).translate(0, h / 2, 0), new T.MeshStandardMaterial({ map: ape, alphaTest: .5, roughness: .8, side: 2, emissive: '#ffffff', emissiveMap: ape, emissiveIntensity: .25 }), x, y, z, p); e.receiveShadow = false; return e; };
    const Q = k, ease = io; // k, io from the page
    r.toneMappingExposure = 1.1; cam.fov = 37; cam.updateProjectionMatrix();
    const wall = new T.Shape([[-8, -1], [8, -1], [8, 7], [-8, 7]].map(p => new T.Vector2(...p))), hole = new T.Path([[-.15, 1.15], [3.75, 1.15], [3.75, 4.25], [-.15, 4.25]].map(p => new T.Vector2(...p))); wall.holes.push(hole);
    put(new T.ExtrudeGeometry(wall, { depth: .3, bevelEnabled: false }), mat('#3b4656', { bumpMap: null }), 0, 0, -.3); box(16, .2, 9, '#4a3a30', 0, -.1, 4.4);
    for (const y of [1.15, 4.25]) box(4.3, .18, .5, '#232a35', 1.8, y, 0); for (const x of [-.15, 3.75]) box(.18, 3.2, .5, '#232a35', x, 2.7, 0); box(.1, 3.1, .16, '#232a35', 1.8, 2.7, -.1); box(3.9, .1, .16, '#232a35', 1.8, 2.7, -.1);
    // the safe spot
    box(4, .16, 1.7, '#6b4024', -2.6, 1.05, 1.2); for (const x of [-4.3, -.9]) box(.16, 1, .16, '#4a2b18', x, .5, 1.8);
    const tv = group(-1.78, 1.13, 1.25); tv.rotation.y = .1; box(1.95, 1.5, .9, mat('#7d4a2a', { roughness: .5 }), 0, .82, 0, tv, .16); box(1.42, 1.14, .1, '#17130f', -.18, .84, .45, tv, .14); for (const y of [1.2, .9]) tube(.09, .09, .1, '#d8b070', .76, y, .47, tv).rotation.x = 1.57; for (const x of [-1, 1]) { const a = tube(.018, .018, .9, '#b9b2a4', x * .24, 1.95, 0, tv); a.rotation.z = -x * .5; }
    const face = paint(512, 400, x => { const g = x.createRadialGradient(256, 200, 40, 256, 200, 330); g.addColorStop(0, '#ffd9a0'); g.addColorStop(1, '#a8541c'); x.fillStyle = g; x.fillRect(0, 0, 512, 400); x.drawImage(ape.image, 28, 14, 456, 462); x.fillStyle = '#0002'; for (let y = 0; y < 400; y += 5) x.fillRect(0, y, 512, 2); });
    const glass = put(new T.PlaneGeometry(1.26, .98), new T.MeshBasicMaterial({ map: face }), -.18, .84, .51, tv); glass.castShadow = false;
    tube(.26, .3, .08, '#2c2320', -3.42, 1.17, 1.25); tube(.04, .04, .9, '#c79a55', -3.42, 1.6, 1.25); const shade = put(new T.CylinderGeometry(.3, .58, .62, 40, 1, true), new T.MeshStandardMaterial({ color: '#ffb257', emissive: '#ff8a26', emissiveIntensity: 1.5, side: 2 }), -3.42, 2.2, 1.25); shade.castShadow = false;
    const lamp = new T.PointLight('#ff9a3d', 26, 9, 1.8); lamp.position.set(-3.42, 2.15, 1.5); const tube2 = new T.PointLight('#ffb070', 5, 5, 1.8); tube2.position.set(-1.9, 2, 2.6); s.add(lamp, tube2); const amb = sky('#5b7cae', '#0a0c12');
    const bolt = sun('#cfe2ff', 0, 2.8, 6, -8, 8); bolt.target.position.set(.6, 0, 4);
    // outside
    const back = put(new T.PlaneGeometry(40, 24), new T.MeshBasicMaterial({ map: paint(16, 256, x => { const g = x.createLinearGradient(0, 0, 0, 256); g.addColorStop(0, '#6f97d6'); g.addColorStop(.6, '#dcebff'); g.addColorStop(1, '#6f97d6'); x.fillStyle = g; x.fillRect(0, 0, 16, 256); }) }), 2, 5, -14); back.castShadow = back.receiveShadow = false;
    const tabs = (w, h, n) => { const m = paint(512, Math.round(512 * h / w), x => { const W = 512, H = x.canvas.height; x.fillStyle = '#0b1019'; x.beginPath(); x.roundRect(0, 60, W, H - 60, 22); for (let i = 0; i < n; i++) x.roundRect(14 + i * (W - 28) / n, 14 + (i * 7 % 3) * 7, (W - 28) / n - 26, 90, 20); x.fill(); x.fillStyle = '#4a6494'; x.beginPath(); x.roundRect(110, 104, W - 140, 34, 14); for (const a of [36, 62, 88]) x.roundRect(a - 9, 112, 18, 18, 9); x.fill(); x.fillRect(34, 170, W * .55, 26); x.fillRect(34, 214, W * .72, 14); x.fillRect(34, 246, W * .64, 14); }); const e = put(new T.PlaneGeometry(w, h), new T.MeshBasicMaterial({ map: m, transparent: true, fog: false }), 0, 0, 0); e.castShadow = e.receiveShadow = false; return e; };
    const pile = (x, y, z, k, list) => { const g = group(x, y, z); g.scale.setScalar(k); list.forEach(([a, b, w, h, q], i) => { const e = tabs(w, h, 3); g.add(e); e.position.set(a, b, i * .05); e.rotation.z = q; }); return g; };
    const far = pile(4.3, 1.5, -9, .8, [[0, .6, 1.9, 1.5, .1]]), some = pile(3.1, 1.1, -5, .95, [[-1.5, 1, 1.7, 1.4, -.1], [1.5, .8, 1.8, 1.3, .13], [1.3, 2.1, 1.5, 1.2, -.12], [-.1, .7, 1.6, 1.3, .06]]);
    const huge = pile(2.3, .9, -2.2, 1, [[.12, 1.85, 3.3, 2.75, -.1]]);
    const drops = [...Array(90)].map(() => { const e = put(new T.PlaneGeometry(.014, .55), new T.MeshBasicMaterial({ color: '#cfe0ff', transparent: true, opacity: .35 }), 0, 0, 0); e.castShadow = e.receiveShadow = false; return Object.assign(e, { a: rnd() * 6 - 1.2, b: rnd(), z0: -.5 - rnd() * 1.2 }); });
    const F = [[.5, .22], [1.12, .26], [1.85, .85]];
    return t => {
      let f = 0; F.forEach(([a, d]) => { if (t >= a && t < a + d) { const u = (t - a) / d; f = Math.max(f, u < .15 ? 1 : u < .24 && d < .5 ? .35 : 1 - .75 * u ** 3); } });
      far.visible = t < 1; some.visible = t >= 1 && t < 1.7; huge.visible = t >= 1.7; huge.position.z = -2.3 + .22 * (t - 1.7); huge.position.x = 2.3 + .05 * Math.sin(t * 3);
      back.material.color.setScalar(.035 + f * 1.05); bolt.intensity = f * 9; amb.intensity = .34 + f * 1.5; lamp.intensity = 26 * (1 - .12 * (Math.sin(t * 31) > .85)) * (1 - .3 * f); glass.material.color.setScalar(.92 + .06 * Math.sin(t * 40));
      drops.forEach(e => { e.position.set(e.a, 5 - (e.b + t * 1.9) % 1 * 4.6, e.z0); e.material.opacity = .22 + .3 * f; });
      look(-.35 + .04 * t, 2.35, 7.6 - .2 * t, -.32, 2.3, 0); r.render(s, cam);
    };
  });
  return t => ready.then(draw => draw(t));
};
