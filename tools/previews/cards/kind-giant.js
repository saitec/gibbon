// best 2.5
PREVIEWS['kind-giant'] = () => { // The big hand comes down over the little house, and it turns out to be a roof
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
    r.toneMappingExposure = 1.15; const night = new T.Color('#174b57'), warm = new T.Color('#e79a5a'); s.background = new T.Color(); s.fog = new T.Fog('#174b57', 11, 30);
    const lawn = put(new T.CylinderGeometry(16, 16, 1, 90), mat('#3f7d62'), 0, -.5, -3); for (let i = 0; i < 9; i++) { const e = ball(2.2 + rnd() * 1.6, '#2f6658', -13 + i * 3.3, -.6, -9 - rnd() * 3); e.scale.y = .8; }
    const clay = f => { const [fn, lo, hi, h] = f, g = Z.mesh(fn, lo, hi, h, () => [1, 1, 1]), a = g.attributes.ao, q = g.attributes.color; for (let i = 0; i < a.count; i++) q.setXYZ(i, a.getX(i), a.getX(i), a.getX(i)); return new T.Mesh(g, new T.MeshStandardMaterial({ color: '#5d7fa0', vertexColors: true, roughness: .85 })); };
    const thumb = (x, y, z) => .05 * Z.noise(x * 1.7, y * 1.7, z * 1.7) + .012 * Z.noise(x * 6, y * 6, z * 6);
    const giant = group(1.35, 0, -2.6), B = clay([(x, y, z) => { const b = Z.join(Z.egg(x, y, z, 0, 1.7, 0, 2.35, 2.6, 1.5), Z.egg(x, y, z, 0, 4.25, .15, 1.45, 1.45, 1.25), 1.1), l = Z.join(b, Z.pill(x, y, z, -1.75, 3, .2, -2.45, .8, .7, .5), .5), e = Math.min(Z.ball(x, y, z, -.95, 5.45, 0, .36), Z.ball(x, y, z, .95, 5.45, 0, .36)); return Z.join(l, e, .35) + thumb(x, y, z); }, [-3.4, -.6, -2], [3, 6.2, 2.2], .085]); giant.add(B);
    const arm = group(1.9, 3.2, .1, giant), H1 = clay([(x, y, z) => { let a = Z.join(Z.pill(x, y, z, 0, 0, 0, .75, -.55, 1.3, .55), Z.pill(x, y, z, .75, -.55, 1.3, -.7, -.42, 2.6, .46), .5); a = Z.join(a, Z.egg(x, y, z, -1.55, -.42, 2.75, 1.05, .3, .85), .5); for (let i = 0; i < 4; i++) a = Z.join(a, Z.pill(x, y, z, -2.1, -.42, 2.2 + i * .4, -3.1 + Math.abs(i - 1.4) * .16, -.6, 2.1 + i * .47, .22), .16); return a + thumb(x, y, z); }, [-3.7, -1.5, -.8], [1.6, .8, 4.2], .075]); arm.add(H1);
    for (const m of [B, H1]) m.castShadow = m.receiveShadow = true;
    const eyes = [-.5, .5].map(x => { const e = ball(.17, new T.MeshBasicMaterial({ color: '#fff3d0' }), x, 4.45, 1.36, giant); e.scale.z = .5; e.castShadow = false; return e; });
    // toy house
    const house = group(1.15, 0, .55); box(2, 1.25, 1.5, '#cdbb9b', 0, .62, 0, house); const roof = new T.Shape([[-1.25, 0], [1.25, 0], [0, .85]].map(p => new T.Vector2(...p))); put(new T.ExtrudeGeometry(roof, { depth: 1.6, bevelSize: .06, bevelThickness: .06, bevelSegments: 4 }), '#c65238', 0, 1.24, -.8, house); box(.26, .6, .26, '#9a4634', .6, 1.85, 0, house);
    const lit = new T.MeshBasicMaterial({ color: '#ffb52e' }); for (const x of [-.55, .55]) { box(.56, .56, .06, '#fff6e2', x, .72, .75, house, .04); const w = box(.42, .42, .06, lit, x, .72, .78, house, .03); w.castShadow = false; box(.04, .42, .04, '#fff6e2', x, .72, .82, house, .01); } box(.36, .72, .08, '#3c6e78', 0, .36, .77, house);
    const glow = new T.PointLight('#ffab47', 12, 7, 1.7); glow.position.set(1.15, .8, 2.3); s.add(glow);
    for (const [x, z, k] of [[-4.7, -1.4, 1.2], [4.7, .3, .9], [-1.35, -1, .8]]) { tube(.1 * k, .13 * k, .9 * k, '#6b4a35', x, .4 * k, z); const e = ball(.68 * k, '#4d9470', x, 1.35 * k, z); e.scale.y = 1.2; }
    // the speaker, small, behind his fence
    const ap = him(2, -2.5, .1, 1.9); for (let i = 0; i < 6; i++) box(.3, .62 + (i % 2) * .07, .1, '#efe4cd', -3.45 + i * .38, .3, 2.1); box(2.4, .12, .08, '#d9ccb0', -2.5, .34, 2.02);
    const cols = ['#f25c4a', '#ffc531', '#4fb3e8', '#f48fb8', '#6fcf7f', '#ff914d'], tabs = [...Array(11)].map((_, i) => { const g = group(); box(.62, .46, .1, mat('#fffaf0', { bumpMap: null }), 0, 0, 0, g, .05); box(.62, .15, .13, mat(cols[i % 6], { bumpMap: null }), 0, .16, 0, g, .04); return (g.scale.setScalar(1.55), g.children.forEach(e => e.castShadow = false), Object.assign(g, { a: i / 11, x0: i % 5 < 3 ? -.1 + (i * .618 % 1) * .7 : 2.15 + (i * .618 % 1) * .6, z0: .1 + rnd() * .6, q: rnd() * 6 })); });
    const amb = sky('#8fd3e0', '#27413f'), key = sun('#ffb066', 0, -4, 5, 9, 9), rim = new T.DirectionalLight('#7fe0ee', 1.5); rim.position.set(-6, 6, -8); s.add(rim);
    const near2 = new T.PointLight('#ff9d4a', 0, 14, 1.2); near2.position.set(-2.6, 4.6, 3.4); s.add(near2); const word = add(`left:36px;top:30px;${H}font-size:96px;color:#fff;-webkit-text-stroke:14px #12303a;paint-order:stroke fill`, 'Scary');
    return t => {
      const w = ease(t, 1.45, .55), d = ease(t, .55, .7); arm.rotation.x = mix(-1.15, 0, d); arm.rotation.z = mix(-.3, 0, d) + .012 * Math.sin(t * 6); arm.position.y = 3.2 + .05 * Math.sin(t * 9) * w;
      s.background.copy(night).lerp(warm, w); s.fog.color.copy(s.background); amb.intensity = mix(.65, 1.15, w); key.intensity = 4 * w; near2.intensity = 26 * w; rim.intensity = mix(2.2, .8, w); glow.intensity = mix(5, 3, w);
      eyes.forEach(e => e.scale.y = Math.abs(t - 1.55) < .09 ? .1 : 1); giant.rotation.z = .012 * Math.sin(t * 2.4);
      tabs.forEach(g => { const u = (t - 1.2 + g.a * .9) % .9 / .9; g.visible = t > 1.2 + g.a * .55; const hit = .58; let y, x = g.x0 + .0; if (u < hit) y = mix(7.6, 3.3, (u / hit) ** 1.5); else { const v = (u - hit) / (1 - hit); x += (g.x0 < 1.6 ? -1 : .8) * v * 1.5; y = 3.3 + 2.4 * v - 3.6 * v * v; } g.position.set(x, y, g.z0); g.rotation.set(.5 * Math.sin(t * 5 + g.q), .6 * Math.sin(t * 4 + g.q * 2), t * 3 + g.q); });
      ap.rotation.z = Math.sin(t * 9) * .012; word.textContent = t > 1.6 ? 'Kind' : 'Scary'; pop(word, t, t > 1.6 ? 1.65 : .05, .3, 30); if (t > .75 && t < 1.6) show(word, 0);
      const near = t > .75 && t < 1.42; near ? look(-.5, .7, 5.2, 1.0, 2.0, 0) : look(-.2, 1.5 + .4 * w, mix(10.4, 10.9, w) - .1 * t, .1, 2.45, 0); r.render(s, cam);
    };
  });
  return t => ready.then(draw => draw(t));
};
