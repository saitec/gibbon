// best 2.78
PREVIEWS['one-fix-too-far'] = () => { // One drip on his head. A whole machine later: one drip on his head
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
    r.toneMapping = T.NeutralToneMapping; r.toneMappingExposure = 1; s.background = new T.Color('#cfe6ee'); s.fog = new T.Fog('#cfe6ee', 20, 46); s.environment = new T.PMREMGenerator(r).fromScene(new T.RoomEnvironment(), .04).texture; s.environmentIntensity = .45;
    const toy = (q, o) => new T.MeshStandardMaterial({ color: q, roughness: .28, ...o }), R = toy('#ee4a26'), D = toy('#c93716'), G = toy('#5d666e'), W = toy('#f4f1ea'), K = toy('#2b3036'), Y = toy('#d5dade', { metalness: .6, roughness: .25 });
    const g0 = put(new T.PlaneGeometry(90, 60), new T.MeshStandardMaterial({ color: '#a9c79a', roughness: 1 }), 0, 0, -5); g0.rotation.x = -Math.PI / 2; for (let i = 0; i < 5; i++) { const e = ball(5, new T.MeshStandardMaterial({ color: '#b9d3b4', roughness: 1 }), -20 + i * 10, -2.2, -20); e.scale.y = .8; }
    const wheel = (q, x, y, z, p) => { const g = group(x, y, z, p); const a = tube(q, q, .55, K, 0, 0, 0, g), b = tube(q * .62, q * .62, .6, R, 0, 0, 0, g), c = tube(q * .2, q * .2, .7, W, 0, 0, 0, g); [a, b, c].forEach(e => e.rotation.x = Math.PI / 2); for (let i = 0; i < 5; i++) { const h = ball(q * .1, W, Math.cos(i * 1.257) * q * .42, Math.sin(i * 1.257) * q * .42, .3, g); h.scale.z = .5; } return g; };
    const brolly = (q, p, x, y, z) => { const g = group(x, y, z, p); const e = put(new T.SphereGeometry(q, 40, 16, 0, Math.PI * 2, 0, 1.25), toy('#ee4a26', { side: 2 }), 0, 0, 0, g); e.scale.y = .62; ball(q * .07, W, 0, q * .64, 0, g); for (let i = 0; i < 8; i++) ball(q * .055, W, Math.cos(i * .785) * q * .95, q * .2, Math.sin(i * .785) * q * .95, g); return g; };
    const parts = [], part = (a, dx, dy, build) => { const g = group(); build(g); parts.push({ g, a, dx, dy }); return g; };
    // what he started with
    box(2.3, 1.3, 1.2, W, 0, 2.05, .55, root, .14); box(1.9, .9, .1, D, 0, 2.05, 1.16, root, .08); for (const x of [-.8, .8]) ball(.09, Y, x, 2.05, 1.24);
    const ap = him(2.15, 0, 2.55, .3), stool = box(1.6, 1.4, 1, G, 0, .7, .4);
    part(.35, -3, 1, g => { const p = tube(.06, .06, 2.7, Y, -1.45, 3.7, .2, g); p.rotation.z = .12; box(.5, .3, .3, D, -1.25, 2.45, .3, g, .06); brolly(.85, g, -1.62, 4.95, .2); });
    const spin = []; part(.75, 0, -3, g => { box(6.2, .75, 1.7, R, 0, 1.15, 0, g, .2); box(6.4, .2, 1.8, D, 0, .85, 0, g, .08); for (const x of [-2.4, 2.4]) spin.push(wheel(.95, x, .95, 1.1, g)); for (let i = 0; i < 6; i++) ball(.07, Y, -1.5 + i * .6, 1.25, .88, g); });
    part(1.15, 5, 0, g => { const b = tube(.8, .8, 2.3, R, 2.45, 2.55, 0, g); b.rotation.z = Math.PI / 2; for (const x of [1.6, 2.4, 3.2]) { const e = tube(.84, .84, .14, Y, x, 2.55, 0, g); e.rotation.z = Math.PI / 2; } for (const [x, h] of [[2, 1.5], [2.7, 2.1], [3.35, 1.3]]) { tube(.2, .2, h, R, x, 3.2 + h / 2, 0, g); tube(.32, .22, .3, Y, x, 3.3 + h, 0, g); } });
    let gear, gear2, prop, hand; part(1.5, -5, 0, g => { box(1.5, 2.3, 1.3, R, -2.45, 2.6, 0, g, .2); tube(.5, .5, .12, W, -2.45, 2.75, .7, g).rotation.x = Math.PI / 2; hand = box(.07, .42, .05, K, -2.45, 2.9, .8, g, .02); const cog = (q, x, y, m) => { const h = group(x, y, .72, g), e = tube(q, q, .2, m, 0, 0, 0, h); e.rotation.x = Math.PI / 2; for (let i = 0; i < 9; i++) { const c = box(q * .34, q * .4, .2, m, Math.cos(i * .698) * q * 1.08, Math.sin(i * .698) * q * 1.08, 0, h, .03); c.rotation.z = i * .698 + 1.57; } tube(q * .3, q * .3, .28, W, 0, 0, 0, h).rotation.x = Math.PI / 2; return h; }; gear = cog(.62, -3.55, 3.5, Y); gear2 = cog(.38, -2.75, 4.2, W); });
    part(1.85, 0, 5, g => { for (const x of [-1.75, 1.75]) box(.26, 3.3, .3, D, x, 4.4, -.6, g, .08); box(4, .34, .4, R, 0, 6.05, -.6, g, .1); for (let i = 0; i < 7; i++) ball(.13, toy(i % 2 ? '#fff6d8' : '#ffd24a', { emissive: '#ffc93a', emissiveIntensity: .4 }), -1.7 + i * .567, 6.05, -.32, g); const c = tube(.09, .09, 2.3, Y, 2.75, 5.95, -.6, g); c.rotation.z = -1.1; const m = group(3.75, 6.4, -.5, g); ball(.28, R, 0, 0, 0, m); prop = group(0, 0, .3, m); for (let i = 0; i < 3; i++) { const b = box(.3, 1.15, .07, W, 0, .6, 0, group(0, 0, 0, prop), .03); b.parent.rotation.z = i * 2.094; } });
    part(2.1, -5, 3, g => { const a = tube(.1, .1, 2.6, Y, -3.1, 4.95, -.4, g); a.rotation.z = .55; brolly(1, g, -3.85, 5.85, -.4); }); part(2.2, 6, 0, g => { const h = put(new T.CylinderGeometry(.62, .12, 1, 36, 1, true), toy('#ee4a26', { side: 2 }), 4.5, 1.9, .3, g); h.rotation.z = -1.35; box(1, .3, .5, D, 3.6, 1.6, .2, g, .1); }); part(2.2, -6, 0, g => { box(1.5, .5, 1.6, D, -3.95, 1.1, 0, g, .14); for (const z of [-.4, .4]) { const e = ball(.3, toy('#fff3c4', { emissive: '#ffe28a', emissiveIntensity: .7 }), -4.6, 1.5, z + .5, g); e.scale.x = .7; } });
    const blue = toy('#1e9df0', { roughness: .08, emissive: '#1478c8', emissiveIntensity: .35 }), drop = group(0, 0, 1.1); ball(.25, blue, 0, 0, 0, drop); put(new T.ConeGeometry(.235, .5, 32), blue, 0, .3, 0, drop); drop.children.forEach(e => e.castShadow = false); const bits = [...Array(6)].map((_, i) => Object.assign(ball(.09, blue, 0, 0, 1.1), { q: -1.25 + i * .5 }));
    const amb = sky('#ffffff', '#a8b8a0'), key = sun('#fff3dd', 2.4, -6, 11, 9, 10); amb.intensity = .75;
    return t => {
      parts.forEach(p => { const q = Q(t, p.a, .32), b = cl((t - p.a - .2) / .2); p.g.visible = t > p.a; p.g.position.set(p.dx * (1 - q), p.dy * (1 - q) + (p.a < 2.3 ? .07 * Math.sin(b * Math.PI) : 0), 0); });
      stool.visible = t < .95; const on = t > .75 ? t - .75 : 0; spin.forEach(g => g.rotation.z = -on * 1.6); gear.rotation.z = t * 2; gear2.rotation.z = -t * 3.2; prop.rotation.z = t * 11; hand.rotation.z = -t * 3;
      // the drip never stops
      const D0 = [[.02, .3], [1.05, .3], [2.42, .42]]; let u = -1; D0.forEach(([a, d]) => { if (t >= a && t < a + .8) u = (t - a) / d; }); const hit = 4.62; drop.visible = u >= 0 && u < 1; drop.position.y = mix(t > 2 ? 7.2 : 6.2, hit + .3, u * u); drop.scale.setScalar(t > 2 ? 1.35 : .85); bits.forEach(e => { const v = (u - 1) * (.26 + .11 * (e.q * 7 % 1) ** 2); e.visible = u >= 1 && v < .34; e.position.set(Math.sin(e.q) * v * 4.5, hit + Math.cos(e.q) * v * 4 - 9 * v * v, 1.1); e.scale.setScalar(t > 2 ? 1.5 : 1); });
      const bonk = u >= 1 && u < 1.5 ? 1 : 0; ap.scale.set(1 + .05 * bonk, 1 - .08 * bonk, 1); const z = ease(t, .7, .45) * .62 + ease(t, 1.45, .75) * .38;
      look(mix(.5, -1.1, z), mix(4.3, 3.7, z), mix(6.9, 12.5, z), 0, mix(3.75, 3.5, z), 0); r.render(s, cam);
    };
  });
  return t => ready.then(draw => draw(t));
};
