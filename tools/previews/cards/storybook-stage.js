// best 2.35
PREVIEWS['storybook-stage'] = () => { // A pop-up book: the beast turns round, same outline, and its spikes were only tabs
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
    r.toneMappingExposure = 1.05; r.toneMapping = T.NoToneMapping; s.background = new T.Color('#4b2f1f'); cam.fov = 34; cam.updateProjectionMatrix();
    const desk = put(new T.PlaneGeometry(40, 30), new T.MeshStandardMaterial({ roughness: .8, map: paint(1024, 512, x => { x.fillStyle = '#7a4e31'; x.fillRect(0, 0, 1024, 512); for (let i = 0; i < 40; i++) { x.fillStyle = i % 2 ? '#5c37201a' : '#a06c4520'; x.fillRect(0, rnd() * 512, 1024, 1 + rnd() * 5); } for (let i = 1; i < 6; i++) { x.fillStyle = '#2d190d88'; x.fillRect(0, i * 85, 1024, 3); } }) }), 0, -.36, 0); desk.rotation.x = -Math.PI / 2;
    const grain = (x, w, h, a = .02) => { for (let i = 0; i < w * h / 90; i++) { x.fillStyle = rnd() > .5 ? `rgba(255,255,255,${a})` : `rgba(40,20,0,${a})`; x.fillRect(rnd() * w, rnd() * h, 1 + rnd() * 5, 1.3); } };
    // the book: two pages that swell out of the gutter
    const page = paint(512, 512, x => { x.fillStyle = '#f3e6c8'; x.fillRect(0, 0, 512, 512); grain(x, 512, 512, .04); x.fillStyle = '#8b7350aa'; for (let i = 0; i < 9; i++) x.fillRect(60, 330 + i * 19, i % 4 === 3 ? 240 : 392, 4); });
    const swell = u => .34 * Math.sin(Math.min(1, u * 1.5 + .04) * Math.PI / 2) * (1 - .35 * u);
    for (const q of [-1, 1]) { for (let n = 0; n < 5; n++) { const g = new T.PlaneGeometry(4.3 + n * .02, 4.6, 40, 1); g.rotateX(-Math.PI / 2); const p = g.attributes.position; for (let i = 0; i < p.count; i++) { const u = (p.getX(i) + 2.16) / 4.32; p.setY(i, swell(u) - n * .055 - .02); } g.translate(2.16, 0, 0); if (q < 0) { g.scale(-1, 1, 1); } g.computeVertexNormals(); put(g, new T.MeshStandardMaterial({ map: page, color: n ? '#d9c7a0' : '#fff', side: 2, roughness: .95 }), 0, 0, .4); } }
    box(9.1, .1, 5, '#7c2d25', 0, -.31, .4, root, .04);
    // paper pieces: cream edge, ink line, flat colour with fibre
    const card = (w, h, f, k = 128) => paint(w * k, h * k, x => { x.scale(k, k); x.lineJoin = x.lineCap = 'round'; f(x); x.setTransform(1, 0, 0, 1, 0, 0); x.globalCompositeOperation = 'source-atop'; grain(x, w * k, h * k, .02); });
    const piece = (x, p, fill, edge = .15) => { x.lineWidth = edge; x.strokeStyle = '#f7ecd2'; x.stroke(p); x.fillStyle = fill; x.fill(p); x.lineWidth = .045; x.strokeStyle = '#211a1a'; x.stroke(p); };
    const stand = (w, h, m, x, y, z, p) => { const e = put(new T.PlaneGeometry(w, h).translate(0, h / 2, 0), new T.MeshStandardMaterial({ map: m, alphaTest: .5, side: 2, roughness: 1 }), x, y, z, p); return e; };
    const scene = night => card(8.4, 3.9, x => {
      piece(x, new Path2D('M.2 3.8V1.3C1 .5 2 .9 2.6.6 3.6.05 5 .1 5.8.55 6.6.8 7.4.4 8.2 1.3V3.8Z'), night ? '#1f2c4d' : '#8fc3d6'); const o = new Path2D(); o.arc(1.75, 1.75, .5, 0, 7); piece(x, o, night ? '#cfd3dc' : '#f6b13f', .1);
      for (const [a, b] of night ? [[3, 1], [4.2, .8], [6.9, 1.4], [5.4, .9], [.9, 2.3]] : []) { x.fillStyle = '#e9e3cf'; x.beginPath(); x.arc(a, b, .04, 0, 7); x.fill(); }
      piece(x, new Path2D('M.2 3.8V2.7C1.5 2 2.8 2.9 4.2 2.4 5.6 1.9 7 2.8 8.2 2.3V3.8Z'), night ? '#2c3a5e' : '#d9c188', .1); });
    const nite = stand(8.4, 3.9, scene(true), 0, .05, -1.35), day = stand(8.4, 3.9, scene(false), 0, .05, -1.6);
    const beast = night => card(5, 3.4, x => { if (!night) { x.translate(5, 0); x.scale(-1, 1); }
      [[.95, 1.5, -.62], [1.4, 1.02, -.36], [2, .74, -.14], [2.65, .72, .1], [3.25, .98, .34], [3.75, 1.42, .6]].forEach(([a, b, q], i) => { x.save(); x.translate(a, b); x.rotate(q); piece(x, night ? new Path2D('M-.3 .7L-.05-.55 .3 .7Z') : new Path2D('M-.32 .7V-.3Q-.32-.45-.17-.45H.17Q.32-.45 .32-.3V.7Z'), night ? '#3a3f4c' : ['#e8604c', '#f2b134', '#4fa877', '#e88fb0', '#6c7fd0', '#f08a3c'][i], .1); x.restore(); });
      piece(x, new Path2D('M.3 3.3C.2 2.1 1 1 2.4 1 3.9 1 4.7 2 4.75 3.3H3.95C3.9 2.95 3.45 2.95 3.4 3.3H1.7C1.65 2.95 1.15 2.95 1.1 3.3Z'), night ? '#262a35' : '#5f9fc4');
      x.lineWidth = .06; x.strokeStyle = '#211a1a'; if (night) { x.fillStyle = '#ffc93d'; for (const a of [1, 1.62]) { x.beginPath(); x.moveTo(a - .22, a < 1.3 ? 1.75 : 1.98); x.lineTo(a + .22, a < 1.3 ? 1.98 : 1.75); x.quadraticCurveTo(a, 2.3, a - .22, a < 1.3 ? 1.75 : 1.98); x.fill(); } x.strokeStyle = '#f7ecd2'; x.beginPath(); x.moveTo(.75, 2.65); for (let i = 1; i < 8; i++) x.lineTo(.75 + i * .16, i % 2 ? 2.48 : 2.65); x.stroke(); }
      else { for (const a of [1, 1.62]) { x.beginPath(); x.arc(a, 2, .15, Math.PI, 0); x.stroke(); x.fillStyle = '#f59a86'; x.beginPath(); x.arc(a + (a < 1.3 ? -.2 : .2), 2.28, .12, 0, 7); x.fill(); } x.beginPath(); x.arc(1.31, 2.3, .24, .2, 2.94); x.stroke(); } });
    const turn = group(1.55, .3, .05), A = stand(5, 3.4, beast(true), 0, 0, .012, turn), B = stand(5, 3.4, beast(false), 0, 0, -.012, turn); B.rotation.y = Math.PI; A.material.side = B.material.side = 0; A.material.shadowSide = B.material.shadowSide = 2; turn.scale.setScalar(.92);
    // the paper person: body, head and one arm on a pin
    const kid = group(-2.55, .3, .7), body = stand(1.3, 1.6, card(1.3, 1.6, x => { piece(x, new Path2D('M.45.1H.85L1.12 1.05H.9V1.5H.7V1.1H.6V1.5H.4V1.05H.18Z'), '#d8432f'); }), 0, 0, 0, kid), head = stand(1.3, 1.3, card(1.3, 1.3, x => { const p = new Path2D(); p.arc(.65, .68, .42, 0, 7); piece(x, p, '#f3c79c'); const h = new Path2D('M.2.8C.05.2.4.12.68.14 1.05.14 1.2.45 1.08.72 .95.5.7.42.45.46.35.55.32.68.3.85Z'); piece(x, h, '#3b2320', .02); x.fillStyle = '#211a1a'; for (const a of [.62, .9]) { x.beginPath(); x.arc(a, .72, .045, 0, 7); x.fill(); } x.lineWidth = .04; x.beginPath(); x.arc(.76, .84, .1, .3, 2.6); x.stroke(); }), 0, 1.28, .03, kid);
    const arm = group(.2, 1.3, .06, kid); const am = put(new T.PlaneGeometry(1.1, .44).translate(.4, 0, 0), new T.MeshStandardMaterial({ map: card(1.1, .44, x => { piece(x, new Path2D('M.12.12H.85Q1 .12 1 .22T.85.32H.12Z'), '#d8432f', .1); x.fillStyle = '#e8b64c'; x.beginPath(); x.arc(.17, .22, .06, 0, 7); x.fill(); x.stroke(); }), alphaTest: .5, side: 2 }), 0, 0, 0, arm);
    const grass = night => card(8.2, .8, x => { let d = 'M.1.75V.4'; for (let i = 0; i < 20; i++) d += `Q${.3 + i * .4} ${.02 + (i % 3) * .08} ${.5 + i * .4} .42`; piece(x, new Path2D(d + 'V.75Z'), night ? '#3a4a73' : '#79a765', .08); }), g1 = stand(8.2, .8, grass(true), 0, .16, 1.5), g2 = stand(8.2, .8, grass(false), 0, .16, 1.45);
    const key = sun('#fff0d8', 2.3, -4.5, 7.5, 7, 7), fill = sky('#fff5e6', '#8a6a50');
    const note = add(`left:0;right:0;margin:auto;width:max-content;top:20px;background:#f7ecd2;color:#211a1a;font:700 66px/1 Georgia,serif;padding:12px 40px 18px;clip-path:polygon(0 8%,12% 3%,27% 7%,45% 1%,63% 6%,82% 2%,100% 7%,98.500% 50%,100% 94%,84% 98%,66% 92%,48% 99%,30% 94%,14% 100%,0 93%,1.500% 45%)`, 'Forty tabs');
    return t => {
      const q = Math.floor(t * 8) / 8, up = Q(t, 0, .5), flip = ease(t, 1.25, .55), f = ease(t, 1.2, .45);
      nite.rotation.x = -1.5 * (1 - up) + 1.52 * f; nite.position.z = -1.35; nite.visible = f < .98; day.visible = f > .02 || t < .5; day.rotation.x = -1.5 * (1 - up);
      turn.rotation.y = Math.PI * flip + .04 * Math.sin(Math.floor(t * 4) * 1.3); turn.rotation.x = -1.45 * (1 - Q(t, .12, .5)); turn.position.y = .3 + .25 * Math.sin(flip * Math.PI);
      kid.rotation.x = -1.45 * (1 - Q(t, .25, .45)); kid.position.x = -2.55 - .35 * (Q(t, .55, .3) - ease(t, 1.7, .4) * 1.9); arm.rotation.z = t < 1.6 ? .7 + (q * 8 % 2) * .12 : .55 + .35 * (q * 8 % 2); arm.position.x = .2; head.rotation.z = (Math.floor(t * 2) % 2 ? .05 : -.05);
      g1.visible = f < .5; g2.visible = f >= .5; key.intensity = mix(1.25, 2.9, f); key.color.set('#bcd0ff').lerp(new T.Color('#fff0d8'), f); fill.intensity = mix(1.05, 1.9, f);
      note.textContent = t > 1.6 ? 'One place' : 'Forty tabs'; show(note, t < .15 ? 0 : 1); note.style.transform = `rotate(${Math.floor(t * 3) % 2 ? -1.2 : -.8}deg)`;
      look(-.15, 4.1, 9.9, 0, 1.98, 0); r.render(s, cam);
    };
  });
  return t => ready.then(draw => draw(t));
};
