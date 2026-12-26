// best 2.75
PREVIEWS['patch-by-patch'] = () => { // Same shelter, same spot. Rain finds a gap, a patch goes on, it finds the next one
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
    r.toneMappingExposure = 1.05; r.toneMapping = T.NeutralToneMapping; s.background = new T.Color('#e8c89c'); s.fog = new T.Fog('#e8c89c', 14, 32); cam.fov = 34; cam.updateProjectionMatrix();
    const g0 = put(new T.PlaneGeometry(60, 40, 1, 1), mat('#d9ae78', { bumpScale: 3 }), 0, 0, -4); g0.rotation.x = -Math.PI / 2; for (const [x, z, a] of [[-7, -9, 4], [3, -12, 6], [9, -8, 3.6]]) { const e = ball(a, '#cf9f69', x, -a * .45, z); e.scale.y = .75; }
    const H0 = x => 3.42 - .2 * x, tilt = Math.atan(-.2), wood = '#8a5533';
    for (const [x, z] of [[-2.35, 1], [2.35, 1], [-2.35, -1.2], [2.35, -1.2]]) { const h = H0(x); const e = tube(.13, .16, h, wood, x, h / 2, z); e.rotation.z = (x > 0 ? 1 : -1) * .02; ball(.24, '#e9cf9f', x, h - .12, z).scale.y = .6; }
    for (const z of [1, -1.2]) { const e = tube(.12, .12, 5.6, wood, 0, H0(0) + .02, z); e.rotation.z = Math.PI / 2 + tilt; }
    // the quick first go: three planks, two gaps
    const plank = (x, w, m, y = 0, d = 3) => { const e = box(w, .2, d, m, x, H0(x) + .22 + y, -.1, root, .09); e.rotation.z = tilt; return e; }; for (const x of [-2.2, 0, 2.2]) plank(x, 1.18, '#a8683d');
    const cloth = (x, w, color, q) => { const g = group(x, H0(x) + .42, -.1); g.rotation.z = tilt; const e = box(w, .18, 2.9, color, 0, 0, 0, g, .09); e.rotation.y = q; box(w * .94, .5, .16, color, 0, -.16, 1.5, e, .08); for (const a of [-1, 1]) for (let i = 0; i < 4; i++) { const p = box(.24, .07, .09, '#fff3dc', a * w * .44, .1, -1 + i * .72, e, .03); p.rotation.y = a * .2; } for (const a of [-1, 1]) { const p = ball(.1, '#fff3dc', a * w * .36, -.12, 1.6, e); p.scale.z = .6; } return g; };
    const patches = [[cloth(-1.1, 1.5, '#e2593b', .06), .85], [cloth(1.1, 1.55, '#f2a21f', -.07), 1.6]], pad = group(0, 0, 0); for (let i = 0; i < 9; i++) { const e = ball(.3, i % 2 ? '#f0cf7a' : '#e3bb5c', -1.75 + i * .44, .16, 1.15 + (i % 3) * .1, pad); e.scale.set(1.2, .75, 1); }
    // a back wall that slides up last
    const wall = group(); for (let i = 0; i < 4; i++) box(4.5, .56, .16, ['#3fa596', '#36907f'][i % 2], 0, .34 + i * .6, -1.35, wall, .08);
    const ap = him(2.35, 0, .1, .1), _ = ap.material.emissiveIntensity = .5, crate = box(2.5, .5, .5, '#9b6240', 0, .25, .5); box(2.3, .1, .06, '#7d4b2e', 0, .3, .76);
    const drops = [...Array(56)].map((_, i) => { const e = ball(.2, new T.MeshStandardMaterial({ color: '#7cc7f0', roughness: .12, metalness: .05, emissive: '#5ab4ea', emissiveIntensity: .35 }), 0, 0, 0); return Object.assign(e, { x0: -2.7 + (i * .618 % 1) * 5.4, z0: -.7 + rnd() * 1.7, a: -.75 + i * .072 }); });
    const amb = sky('#fff1dc', '#b98a5c'), key = sun('#fff0d2', 2.6, -5, 9, 8, 8); amb.intensity = 1.35;
    return t => {
      patches.forEach(([g, a], i) => { const q = Q(t, a, .3), x = i ? 1.1 : -1.1; g.visible = t > a; g.position.set(x + (1 - q) * (i ? 2.6 : -2.6), H0(x) + .42 + (1 - q) * 2.4, -.1); g.rotation.z = tilt + (1 - q) * (i ? -1 : 1); const b = cl((t - a - .28) / .2); g.scale.set(1 + .06 * Math.sin(b * Math.PI), 1 - .3 * Math.sin(b * Math.PI), 1); });
      wall.position.y = -2.7 * (1 - Q(t, 2.15, .4)); pad.position.y = -.6 * (1 - Q(t, 2.25, .35)); let wet = 0;
      drops.forEach(e => {
        const u = t - e.a, fall = 7, hitY = H0(e.x0) + .55, th = (6.6 - hitY) / fall, gap = e.x0 > -1.62 && e.x0 < -.6 ? 0 : e.x0 > .6 && e.x0 < 1.62 ? 1 : -1, at = e.a + th, thru = gap >= 0 && at < patches[gap][1] + .22, out = Math.abs(e.x0) > 2.75; e.visible = u > 0; e.scale.set(.85, 1.35, .85); let x = e.x0, y = 6.6 - fall * u;
        if (u > th && !out) { const v = u - th; if (thru) { const on = Math.abs(x) < 1.15, stopY = on ? 2.3 - Math.abs(x) * .35 : .16, d = (hitY - stopY) / fall; if (v > d) { const w = v - d; if (on && w < .25) wet = 1; x += Math.sign(x) * w * 1.5; y = stopY + 2 * w - 7 * w * w; e.scale.setScalar(Math.max(0, .8 - w * 1.6)); if (w > .5) e.visible = false; } } else { const w = v; x += w * (1.2 + 3.2 * w); const edge = 2.85; if (x < edge) { y = H0(x) + .58 + Math.abs(Math.sin(w * 9)) * .3 * Math.max(0, 1 - w * 1.6); } else { const over = x - edge; y = H0(edge) + .5 - over * over * 2.2; if (y < .15) e.visible = false; } e.scale.setScalar(1); } }
        e.position.set(x, y, e.z0 + (thru && u > th ? .5 : .25)); });
      ap.scale.set(1 + wet * .03, 1 - wet * .05, 1); ap.rotation.z = Math.sin(t * 7) * .02;
      look(-.7, 4.7, 9.1, 0, 2.25, 0); r.render(s, cam);
    };
  });
  return t => ready.then(draw => draw(t));
};
