// best 2.6
PREVIEWS['two-doors'] = () => { // The lights go out, one door opens cold, the other opens red, and he has to pick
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
    r.toneMappingExposure = 1.1; s.background = new T.Color('#020306'); cam.fov = 44; cam.updateProjectionMatrix();
    const up = group(), tile = mat('#8d949c', { bumpMap: null }), trim = mat('#2c3138', { bumpMap: null, roughness: .5 });
    const face = new T.Shape([[-4.4, 0], [4.4, 0], [4.4, 4.6], [-4.4, 4.6]].map(p => new T.Vector2(...p))); for (const x of [-2.45, 2.45]) face.holes.push(new T.Path([[x - .95, 0], [x + .95, 0], [x + .95, 3.05], [x - .95, 3.05]].map(p => new T.Vector2(...p))));
    put(new T.ExtrudeGeometry(face, { depth: .3, bevelEnabled: false }), tile, 0, 0, -.3, up); for (const x of [-4.4, 4.4]) for (let i = 0; i < 5; i++) { box(.3, 4.6, 2.5, tile, x, 2.3, 1.3 + i * 2.56, up, .03); box(.2, .24, 2.5, trim, x * .965, .12, 1.3 + i * 2.56, up, .02); }
    box(9, .2, 14, mat('#5b6169', { bumpMap: null }), 0, 4.7, 6, up); const strips = [...Array(3)].map((_, i) => { const e = box(2.6, .08, .4, new T.MeshBasicMaterial({ color: '#fff' }), 0, 4.57, 1.4 + i * 2.6, up, .03); e.castShadow = false; return e; });
    const doors = [['#8fd4ff', -1], ['#ff1f3a', 1]].map(([color, q]) => {
      const x = q * 2.45, hinge = group(x + q * .95, 0, -.05, up); for (const a of [-1, 1]) box(.16, 3.2, .5, trim, x + a * 1.02, 1.6, -.05, up, .03); box(2.2, .16, .5, trim, x, 3.13, -.05, up, .03);
      const leaf = box(1.88, 3.02, .12, mat(q < 0 ? '#5f7686' : '#7e2430', { bumpMap: null, roughness: .5 }), -q * .95, 1.52, 0, hinge, .03); box(.1, .5, .16, '#d8d2c0', -q * 1.7, 1.45, .1, hinge, .03); for (const y of [.85, 2.2]) box(1.3, 1.05, .06, mat(q < 0 ? '#6d8798' : '#94303d', { bumpMap: null }), -q * .95, y, .06, hinge, .03);
      const glow = put(new T.PlaneGeometry(4.4, 4.7), new T.MeshBasicMaterial({ color, map: paint(128, 256, g => { const d = g.createRadialGradient(64, 150, 10, 64, 128, 150); d.addColorStop(0, '#fff'); d.addColorStop(.55, '#b9b9b9'); d.addColorStop(1, '#4a4a4a'); g.fillStyle = d; g.fillRect(0, 0, 128, 256); }) }), x, 2.36, -3, up); glow.castShadow = glow.receiveShadow = false;
      const l = new T.SpotLight(color, 0, 24, .75, .35, 1.1); l.position.set(x * 1.12, 3.4, -3.6); l.target.position.set(x * .75, 0, 3); l.castShadow = true; l.shadow.mapSize.set(1024, 1024); l.shadow.bias = -.001; l.shadow.radius = 4; s.add(l, l.target);
      const spill = new T.PointLight(color, 0, 9, 1.4); spill.position.set(x, 1.8, 1.1); s.add(spill); return { q, hinge, glow, l, spill, color: new T.Color(color) }; });
    // a wet-looking floor: the same corridor again, upside down under glass
    const down = up.clone(true); down.scale.y = -1; root.add(down); down.traverse(e => { if (e.isMesh) { e.castShadow = false; } }); const pairs = doors.map(d => down.children[up.children.indexOf(d.hinge)]);
    const floor = put(new T.PlaneGeometry(9, 14), new T.MeshStandardMaterial({ color: '#4a525c', roughness: .55, transparent: true, opacity: .78 }), 0, 0, 6.6); floor.rotation.x = -Math.PI / 2; for (let i = 0; i < 6; i++) { const e = put(new T.PlaneGeometry(9, .025), new T.MeshBasicMaterial({ color: '#0008', transparent: true, opacity: .4 }), 0, .004, .8 + i * 1.5); e.rotation.x = -Math.PI / 2; }
    const amb = sky('#dfe6ee', '#565c66'), top = new T.PointLight('#f2f6ff', 0, 16, 1.2); top.position.set(0, 4.2, 4); s.add(top);
    // him, lit from both sides
    const P = 'left:238px;top:160px;width:330px;transform-origin:50% 100%;', dark = me(S, P + 'filter:brightness(.55)'), cold = me(S, P + 'filter:brightness(.85) sepia(1) hue-rotate(165deg) saturate(2.6);-webkit-mask-image:linear-gradient(90deg,#000 12%,#0000 47%)'), red = me(S, P + 'filter:brightness(.8) sepia(1) hue-rotate(-50deg) saturate(5);-webkit-mask-image:linear-gradient(270deg,#000 12%,#0000 47%)');
    const tag = (n, x, b) => { const e = add(`left:${x}px;top:14px;width:78px;height:78px;border-radius:24px;background:${b};color:#05070c;font-weight:800;font-size:62px;line-height:76px`, n); e.className = 'c'; return e; }, one = tag('1', 168, '#a9deff'), two = tag('2', 554, '#ff4a5e');
    return t => {
      const off = t < .45 ? 0 : t < .52 ? 1 : t < .6 ? .4 : 1, o = [ease(t, .75, .6), ease(t, 1.45, .6)], lamp = 1 - off;
      strips.forEach(e => e.material.color.setScalar(.04 + lamp)); amb.intensity = .07 + lamp * .95; top.intensity = lamp * 30;
      doors.forEach((d, i) => { d.hinge.rotation.y = pairs[i].rotation.y = d.q * 1.75 * o[i]; const f = o[i] * (i ? .93 + .07 * Math.sin(t * 23) : 1); d.glow.material.color.copy(d.color).multiplyScalar(.1 + 1.5 * f); d.l.intensity = 210 * f; d.spill.intensity = 9 * f; });
      dark.style.filter = `brightness(${mix(.24 + .2 * o[1], .95, lamp)})`; show(cold, o[0] * .95); show(red, o[1] * .95); const a = t < .8 ? 0 : t < 1.5 ? -3 * Q(t, .85, .3) : t < 2.1 ? mix(-3, 3, Q(t, 1.55, .3)) : 3 * Math.cos((t - 2.1) * 5.5); [dark, cold, red].forEach(e => e.style.transform = `rotate(${a}deg)`);
      pop(one, t, 1.05, .3, -20); pop(two, t, 1.75, .3, -20); look(0, 2, 7.9 - .16 * t, 0, 1.9, 0); r.render(s, cam);
    };
  });
  return t => ready.then(draw => draw(t));
};
