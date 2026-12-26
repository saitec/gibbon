// best 1.42
PREVIEWS['block-countdown'] = () => { // He runs through toy town with ten blocks on his chest, and they're going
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
    r.toneMapping = T.NeutralToneMapping; r.toneMappingExposure = .95; const blue = new T.Color('#6cc4f5'), grey = new T.Color('#a9b4ba'); s.background = blue.clone(); s.fog = new T.Fog('#6cc4f5', 8, 17); cam.fov = 38; cam.updateProjectionMatrix();
    const flat = (q, o) => mat(q, { bumpMap: null, roughness: .7, ...o }); box(60, 1, 70, flat('#6fbf4b'), 0, -.5, -12); box(3.6, .1, 70, flat('#e6cf98'), 0, 0, -12, root, .02);
    const town = [...Array(15)].map((_, i) => { const q = i % 2 ? 1 : -1, g = group(q * (4.1 + rnd() * .9), 0, 0); g.z0 = Math.floor(i / 2) * 2.9 + (q > 0 ? 1.3 : 0);
      if (i % 5 === 2 || i % 7 === 5) { box(.4, 1.2, .4, flat('#8a5a36'), 0, .6, 0, g); box(1.5, 1.1, 1.5, flat('#3f9a4d'), 0, 1.7, 0, g); box(.95, .8, .95, flat('#52b45c'), .05, 2.55, 0, g); }
      else { const h = 1.7 + rnd() * 1.6, w = flat(['#f3efe4', '#f7b7a3', '#ffd977', '#bfe0ee'][i % 4]), rf = flat(['#d9573f', '#4a6fb5', '#8b5bb0'][i % 3]); box(2.2, h, 2, w, 0, h / 2, 0, g); box(2.6, .45, 2.4, rf, 0, h + .2, 0, g); box(1.7, .45, 1.5, rf, 0, h + .62, 0, g); box(.8, .45, .7, rf, 0, h + 1.04, 0, g); for (const x of [-.55, .55]) box(.5, .5, .1, flat('#2d4a66'), x, h - .65, 1, g, .03); box(.55, .9, .1, flat('#7a4a2c'), 0, .45, 1, g, .03); } return g; });
    const clouds = [[-6, 7.6], [7, 8.4]].map(([x, y]) => { const g = group(x, y, -18); box(3.6, .9, 1, flat('#fff', { fog: false, emissive: '#dff1ff', emissiveIntensity: .7 }), 0, 0, 0, g); box(1.8, .9, 1, flat('#fff', { fog: false, emissive: '#dff1ff', emissiveIntensity: .7 }), .3, .7, 0, g); return g; });
    // the runner
    const man = group(), up = group(0, 1.05, 0, man), skin = flat('#2e2d30'), suit = flat('#3565cf'); box(1.7, 1.45, .95, suit, 0, .72, 0, up, .1); const head = group(0, 1.45, 0, up); box(1.85, 1.75, 1.6, skin, 0, .9, 0, head, .14); for (const x of [-1, 1]) box(.3, .55, .5, skin, x * 1.02, .95, 0, head);
    const m = ape.clone(); m.repeat.set(.545, .535); m.offset.set(.247, .465); m.needsUpdate = true; const f = put(new T.PlaneGeometry(1.72, 1.66), new T.MeshStandardMaterial({ map: m, transparent: true, roughness: .8, emissive: '#fff', emissiveMap: m, emissiveIntensity: .3 }), 0, .9, .815, head); f.castShadow = false;
    const legs = [-.45, .45].map(x => { const g = group(x, 1.1, 0, man); box(.6, 1.1, .65, flat('#26407f'), 0, -.52, 0, g); box(.64, .3, .85, flat('#f4f1ea'), 0, -.95, .1, g); return g; }), arms = [-1.12, 1.12].map(x => { const g = group(x, 1.3, 0, up); box(.5, 1.2, .6, suit, 0, -.45, 0, g); box(.46, .4, .56, skin, 0, -1.15, 0, g); return g; });
    box(2.6, 1.3, .22, flat('#15181f'), 0, .62, .72, up, .08); const full = new T.Color('#ffc91f'), hot = new T.Color('#ff3b2a'), cells = [...Array(10)].map((_, i) => { const e = box(.4, .48, .3, flat('#ffc91f', { emissive: '#ffc91f', emissiveIntensity: .35 }), -.96 + (i % 5) * .48, i < 5 ? .91 : .33, .9, up, .06); e.home = e.position.clone(); return e; });
    for (let i = 0; i < 10; i++) box(.4, .48, .04, flat('#2b303b'), -.96 + (i % 5) * .48, i < 5 ? .91 : .33, .835, up, .04);
    const amb = sky('#dff3ff', '#7fa35a'), key = sun('#fff1d0', 3, -5, 9, 7, 10); amb.intensity = 1.4;
    const order = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9], out = i => .2 + i * .17;
    return t => {
      const stop = 1.95, run = Math.min(t, stop) + Math.max(0, t - 2.45), still = t >= stop && t < 2.45, w = run * 13; const roll = Math.floor(run * 2 + .01) / 2; town.forEach(g => g.position.z = 2.6 - (g.z0 + roll * 1.8) % 21.75);
      const left = 10 - order.filter(i => t > out(i)).length, back = t >= 2.45;
      cells.forEach((e, i) => { const a = out(i), u = t - a, n = back ? Q(t, 2.45 + i * .03, .25) : 1; e.visible = back ? t > 2.45 + i * .03 : u < .36; e.position.copy(e.home); e.rotation.set(0, 0, 0); e.scale.setScalar(back ? mix(1.9, 1, n) : 1); if (!back && u > 0) { e.position.x += (i % 5 - 2) * .9 * u + .25 * u; e.position.y += 3.4 * u - 8 * u * u; e.position.z += 4.2 * u; e.rotation.set(u * 9, u * 6, u * 4); } const q = !back && left <= 3 && i >= 7 ? hot : full; e.material.color.copy(q); e.material.emissive.copy(q); e.material.emissiveIntensity = q === hot ? .5 + .4 * Math.sin(t * 26) : .35; });
      const slump = still ? Q(t, stop, .2) : 0, hop = back ? Math.sin(cl((t - 2.45) / .35) * Math.PI) * .3 : 0; legs.forEach((g, i) => g.rotation.x = slump ? 0 : Math.sin(w + i * Math.PI) * .75); arms.forEach((g, i) => { g.rotation.x = slump ? 0 : back ? -2.7 : -Math.sin(w + i * Math.PI) * .45; g.rotation.z = (i ? 1 : -1) * .12; });
      man.position.y = slump ? 0 : Math.abs(Math.sin(w)) * .07 + hop; up.rotation.x = mix(.06, .16, slump); head.rotation.x = slump * .22;  man.rotation.y = -.2;
      s.background.copy(blue).lerp(grey, slump * .85); s.fog.color.copy(s.background); key.intensity = mix(3, 1.5, slump);
      look(1.5, 2.45, 7.2, .12, 2.3, 0); r.render(s, cam);
    };
  });
  return t => ready.then(draw => draw(t));
};
