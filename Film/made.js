// Scenes the model writes for one film. This file gives them a stage, real footage, depth and 3D, and catches what goes wrong.
import * as THREE from './three.js';
import letters from './letters.js';
const cl = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)),
  mix = (a, b, k) => a + (b - a) * k,
  seg = (t, a, d) => cl((t - a) / d);
const out = (k) => 1 - Math.pow(1 - cl(k), 4),
  io = (k) => ((k = cl(k)) < 0.5 ? 4 * k * k * k : 1 - Math.pow(-2 * k + 2, 3) / 2),
  back = (k) => 1 + 2.2 * Math.pow(cl(k) - 1, 3) + 1.2 * Math.pow(cl(k) - 1, 2);
const rnd = (n) => {
  const s = Math.sin(n * 127.1 + 311.7) * 43758.5453;
  return s - Math.floor(s);
};
let R = null,
  ENV = null,
  FONT = null,
  dice = 0;
Math.random = () => rnd(++dice);
for (const x of [
  'RTCPeerConnection',
  'webkitRTCPeerConnection',
  'WebTransport',
  'fetch',
  'XMLHttpRequest',
  'WebSocket',
  'EventSource',
  'Worker',
  'SharedWorker',
  'open',
])
  try {
    Object.defineProperty(window, x, { value: undefined, configurable: false, writable: false });
  } catch {}
for (const F of [HTMLIFrameElement, HTMLObjectElement, HTMLEmbedElement])
  for (const x of ['contentWindow', 'contentDocument', 'getSVGDocument'])
    if (x in F.prototype)
      try {
        Object.defineProperty(F.prototype, x, { value: null, configurable: false });
      } catch {} // a fresh frame would bring all of them back

function renderer(w, h) {
  if (!R) {
    R = new THREE.WebGLRenderer({ antialias: true, alpha: true, preserveDrawingBuffer: true, powerPreference: 'high-performance' });
    R.shadowMap.enabled = true;
    R.shadowMap.type = THREE.PCFSoftShadowMap;
    R.toneMapping = THREE.NeutralToneMapping ?? 7;
    R.toneMappingExposure = 1;
    R.setPixelRatio(1);
    const p = new THREE.PMREMGenerator(R);
    ENV = p.fromScene(new THREE.RoomEnvironment(), 0.04).texture;
  }
  const s = R.getSize(new THREE.Vector2());
  if (s.x !== w || s.y !== h) R.setSize(w, h, false);
  return R;
}

function roundedFace(w, h, r) {
  r = Math.min(r, w / 2, h / 2);
  const s = new THREE.Shape(),
    x = -w / 2,
    y = -h / 2;
  s.moveTo(x + r, y);
  s.lineTo(x + w - r, y);
  s.quadraticCurveTo(x + w, y, x + w, y + r);
  s.lineTo(x + w, y + h - r);
  s.quadraticCurveTo(x + w, y + h, x + w - r, y + h);
  s.lineTo(x + r, y + h);
  s.quadraticCurveTo(x, y + h, x, y + h - r);
  s.lineTo(x, y + r);
  s.quadraticCurveTo(x, y, x + r, y);
  const g = new THREE.ShapeGeometry(s, 16),
    p = g.attributes.position,
    uv = g.attributes.uv;
  for (let i = 0; i < p.count; i++) uv.setXY(i, (p.getX(i) + w / 2) / w, (p.getY(i) + h / 2) / h);
  return g;
}

/** ctx comes from film.js: {W,H,U,T,s,media,footage,srcAt,times,reveal,event,film} */
export function build(make, ctx) {
  const { U, T, s, media } = ctx,
    W = Math.round(ctx.W / U),
    H = Math.round(ctx.H / U),
    full = document.createElement('div');
  s.el.append(full);
  full.style.cssText = `position:absolute;left:0;top:0;width:${W}px;height:${H}px;transform:scale(${U});transform-origin:0 0;overflow:hidden;--u:1px;--uu:1px`;
  const feeds = [],
    auto = [],
    spaces = [],
    solid = [],
    faults = new Set();
  dice = s.i * 1000;
  const div = (css = '', parent = full, text) => {
    const e = document.createElement('div');
    e.style.cssText = 'position:absolute;' + css;
    if (text != null) e.textContent = text;
    parent.append(e);
    return e;
  };
  const feed = (track, o = {}) => {
    const box = div(
        `overflow:hidden;border-radius:${o.radius ?? T.radius}px;` + (o.css || ''),
        o.parent === null ? document.createElement('div') : o.parent || full,
      ),
      f = ctx.footage(box, s, track, o.crop),
      len = (media.length || {})[track];
    f.c.style.cssText = 'display:block;width:100%;height:100%;object-fit:cover';
    feeds.push((t) =>
      f.draw(
        track.startsWith('media:')
          ? Math.min((o.start || 0) + t * (o.speed || 1), (len || 9e9) - 0.05)
          : o.start != null
            ? o.start + t * (o.speed || 1)
            : ctx.srcAt(s, t),
      ),
    );
    return { el: box, canvas: f.c, ratio: f.ratio };
  };
  const k = {
    W,
    H,
    dur: s.dur,
    THREE,
    stage: full,
    tall: H > W,
    clamp: cl,
    mix,
    seg,
    out,
    io,
    back,
    rnd,
    div,
    ink: T.ink,
    mute: T.mute,
    ground: T.ground,
    accent: T.accent,
    card: T.card,
    radius: T.radius,
    font: String(T.font).replaceAll('"', "'"),
    weight: T.weight,
    heard: s.ws.map((w, i) => ({ word: w.n, from: w.t, to: w.e })),
    said: (w, after = 0) => {
      const n = String(w)
        .toLowerCase()
        .replace(/[^\p{L}\p{N}]+/gu, '');
      const h = s.ws.find((x) => x.t >= after && x.n === n) || s.ws.find((x) => x.t >= after && n.length > 3 && x.n.startsWith(n.slice(0, 4)));
      return h ? h.t : null;
    },
    svg(markup, parent = full) {
      const e = div('left:0;top:0;width:100%;height:100%', parent);
      e.innerHTML = /^\s*<svg/.test(markup)
        ? markup
        : `<svg viewBox="0 0 ${W} ${H}" width="${W}" height="${H}" fill="none" xmlns="http://www.w3.org/2000/svg">${markup}</svg>`;
      return e.firstElementChild;
    },
    words(text, o = {}) {
      const size = o.size || 110,
        p = div(
          `left:${o.x ?? 120}px;top:${o.y ?? 120}px;width:${o.w ?? W - 240}px;font-size:${size}px;line-height:${o.leading || 1.04};text-align:${o.align || 'left'};color:${o.color || T.ink};font-weight:${o.weight || T.weight};letter-spacing:${o.track ?? T.track}em;text-wrap:balance;` +
            (o.css || ''),
          o.parent || full,
        );
      p.className = 'type fit';
      p.style.paddingBottom = '.08em';
      const ws = [];
      for (const l of String(text).split('\n')) {
        const L = document.createElement('div');
        L.className = 'line';
        p.append(L);
        for (const w of l.split(/\s+/).filter(Boolean)) {
          const a = document.createElement('span'),
            b = document.createElement('span');
          a.className = 'w';
          b.className = 'wi';
          b.textContent = w;
          a.append(b);
          L.append(a, ' ');
          ws.push({ o: a, i: b, w });
        }
      }
      s.el.style.display = '';
      let px = size;
      for (let g = 0; g < 40 && (p.scrollWidth > p.clientWidth + 1 || p.offsetHeight > (o.h || H * 0.8)); g++) p.style.fontSize = (px *= 0.95) + 'px';
      const width = Math.max(
          0,
          ...[...p.children].map((L) => {
            const f = L.firstElementChild,
              l = L.lastElementChild;
            return f
              ? Math.max(...[...L.children].map((e) => e.offsetLeft + e.offsetWidth)) - Math.min(...[...L.children].map((e) => e.offsetLeft))
              : 0;
          }),
        ),
        height = p.offsetHeight;
      s.el.style.display = 'none';
      const ts =
        o.at != null
          ? ws.map((_, i) => o.at + i * (o.stagger ?? 0.07))
          : ctx.times(
              s,
              ws.map((x) => x.w),
              true,
            );
      if (!o.still) auto.push((t) => ws.forEach((x, i) => ctx.reveal(x, seg(t, ts[i], 0.5), i)));
      return { el: p, size: px, width, height, from: ts[0] || 0, to: ts.at(-1) || 0 };
    },
    screen: (o = {}) => feed('screen', o),
    face: (o = {}) => feed(o.cutout ? 'cutout' : media.size.camera ? 'camera' : 'screen', o),
    media(name, o = {}) {
      const m = (media.made || {})[name];
      if (!m) throw Error(`there is no media called "${name}"`);
      if (m.type === 'video') return feed('media:' + name, o);
      const box = div(
        `overflow:hidden;border-radius:${o.radius ?? 0}px;` + (o.css || ''),
        o.parent === null ? document.createElement('div') : o.parent || full,
      );
      const im = m.image.cloneNode();
      im.style.cssText = `display:block;width:100%;height:100%;object-fit:${o.fit || 'cover'}`;
      box.append(im);
      return { el: box, image: m.image, ratio: m.image.naturalWidth / m.image.naturalHeight };
    },
    // 2.5D: flat layers at real distances, seen by one camera
    depth(o = {}) {
      const P = o.perspective || 1500,
        view = div(`inset:0;perspective:${P}px;overflow:hidden;`, o.parent || full),
        world = div('inset:0;transform-style:preserve-3d;', view);
      return {
        view,
        world,
        layer(z = 0, css = '') {
          const e = div(`inset:0;transform:translateZ(${z}px) scale(${1 - z / P});` + css, world);
          e.z = z;
          return e;
        },
        look({ x = 0, y = 0, push = 0, turn = 0, tilt = 0, roll = 0 } = {}) {
          world.style.transform = `translate3d(${-x}px,${-y}px,${push}px) rotateX(${tilt}deg) rotateY(${turn}deg) rotateZ(${roll}deg)`;
        },
      };
    },
    // 3D: a lit room with a camera. Units are metres-ish; the frame is about 8 wide at distance 12
    space(o = {}) {
      const dpr = devicePixelRatio || 1,
        w = Math.round(ctx.W * dpr),
        h = Math.round(ctx.H * dpr),
        r = renderer(w, h),
        c = document.createElement('canvas');
      c.width = w;
      c.height = h;
      c.style.cssText = 'position:absolute;left:0;top:0;width:100%;height:100%';
      (o.parent || full).append(c);
      const x = c.getContext('2d');
      const scene = new THREE.Scene(),
        camera = new THREE.PerspectiveCamera(o.fov || 28, W / H, 0.1, 200);
      camera.position.set(0, 0, o.distance || 12);
      scene.environment = ENV;
      scene.environmentIntensity = o.room ?? 0.5;
      if (o.fog) scene.fog = new THREE.Fog(o.fog, o.fogFrom || 12, o.fogTo || 34);
      const key = new THREE.DirectionalLight(o.light || '#fff4e2', o.power ?? 1.7);
      key.position.set(-5, 8, 7);
      key.castShadow = true;
      key.shadow.mapSize.set(2048, 2048);
      key.shadow.radius = 7;
      key.shadow.blurSamples = 20;
      key.shadow.bias = -0.0004;
      Object.assign(key.shadow.camera, { left: -12, right: 12, top: 12, bottom: -12, near: 0.5, far: 40 });
      scene.add(key, key.target);
      const sp = {
        scene,
        camera,
        key,
        canvas: c,
        look: (px, py, pz, tx = 0, ty = 0, tz = 0) => {
          camera.position.set(px, py, pz);
          camera.lookAt(tx, ty, tz);
        },
        toFrame: (px, py, pz) => {
          camera.updateMatrixWorld();
          const v = new THREE.Vector3(px, py, pz).project(camera);
          return { x: ((v.x + 1) / 2) * W, y: ((1 - v.y) / 2) * H };
        },
        floor(y = -2, strength = 0.32) {
          const m = new THREE.Mesh(new THREE.PlaneGeometry(120, 120), new THREE.ShadowMaterial({ opacity: strength }));
          m.rotation.x = -Math.PI / 2;
          m.position.y = y;
          m.receiveShadow = true;
          scene.add(m);
          return m;
        },
        add: (...a) => {
          a.forEach((e) => scene.add(e));
          return a[0];
        },
        render() {
          const q = renderer(w, h);
          q.setClearColor(0, 0);
          q.render(scene, camera);
          x.clearRect(0, 0, w, h);
          x.drawImage(q.domElement, 0, 0);
        },
      };
      spaces.push(sp);
      return sp;
    },
    paint: (color = T.accent, o = {}) =>
      color?.isMaterial
        ? color
        : o.glass
          ? new THREE.MeshPhysicalMaterial({
              color,
              roughness: o.rough ?? 0.08,
              transmission: 1,
              thickness: o.thickness || 0.8,
              ior: 1.4,
              transparent: true,
            })
          : new THREE.MeshPhysicalMaterial({
              color,
              roughness: o.rough ?? 0.42,
              metalness: o.metal || 0,
              clearcoat: o.gloss || 0,
              clearcoatRoughness: 0.2,
            }),
    box(w, h, d, color, o = {}) {
      const m = new THREE.Mesh(new THREE.RoundedBoxGeometry(w, h, d, 6, Math.min(o.round ?? 0.08, w / 2, h / 2, d / 2)), k.paint(color, o));
      m.castShadow = m.receiveShadow = true;
      return m;
    },
    letters(text, o = {}) {
      solid.push(String(text));
      FONT = FONT || new THREE.Font(letters);
      const g = new THREE.Group(),
        size = o.size || 1.6;
      g.glyphs = [];
      let x = 0;
      for (const ch of String(text)) {
        const G = letters.glyphs[ch] || letters.glyphs['?'],
          adv = (((G ? G.ha : 300) * size) / letters.resolution) * (o.track || 0.96);
        if (ch !== ' ' && G) {
          const geo = new THREE.TextGeometry(ch, {
              font: FONT,
              size,
              depth: o.depth ?? size * 0.22,
              curveSegments: 14,
              bevelEnabled: true,
              bevelThickness: size * 0.018,
              bevelSize: size * 0.012,
              bevelSegments: 4,
            }),
            m = new THREE.Mesh(geo, o.material || k.paint(o.color || T.ink, o));
          m.castShadow = m.receiveShadow = true;
          const p = new THREE.Group();
          p.position.x = x;
          p.add(m);
          g.add(p);
          g.glyphs.push(p);
        }
        x += adv;
      }
      g.children.forEach((p) => (p.position.x -= x / 2));
      g.width = x;
      return g;
    },
    label(text, o = {}) {
      solid.push(String(text));
      const px = 160,
        c = document.createElement('canvas'),
        x = c.getContext('2d'),
        f = `${o.weight || 600} ${px}px ${T.font}`;
      x.font = f;
      const w = Math.ceil(x.measureText(text).width) + 40;
      c.width = w;
      c.height = px * 1.35;
      x.font = f;
      x.fillStyle = o.color || T.ink;
      x.textBaseline = 'middle';
      x.fillText(text, 20, c.height / 2);
      const tex = new THREE.CanvasTexture(c);
      tex.colorSpace = THREE.SRGBColorSpace;
      tex.anisotropy = 8;
      const size = o.size || 0.5,
        m = new THREE.Mesh(
          new THREE.PlaneGeometry((size * w) / px, size * 1.35),
          new THREE.MeshBasicMaterial({ map: tex, transparent: true, toneMapped: false, depthWrite: false }),
        );
      m.width = (size * w) / px;
      return m;
    },
    skin(src) {
      const live = !!src.canvas,
        tex = live ? new THREE.CanvasTexture(src.canvas) : new THREE.Texture(src.image);
      tex.colorSpace = THREE.SRGBColorSpace;
      tex.anisotropy = 8;
      tex.needsUpdate = true;
      if (live)
        auto.push(() => {
          tex.needsUpdate = true;
        });
      const m = new THREE.MeshBasicMaterial({ map: tex, toneMapped: false });
      m.ratio = src.ratio;
      return m;
    },
    device(kind, src, o = {}) {
      const g = new THREE.Group(),
        skin = k.skin(src),
        body = o.color || '#1b1c1f',
        w = o.width || (kind === 'phone' ? 1.9 : 5.2),
        r = skin.ratio,
        h = w / r;
      const face = (W1, H1, rad) => new THREE.Mesh(roundedFace(W1, H1, rad), skin);
      if (kind === 'laptop') {
        const lid = new THREE.Group(),
          shell = k.box(w + 0.22, h + 0.26, 0.09, body, { metal: 0.7, rough: 0.34, round: 0.045 }),
          f = face(w, h, 0.05);
        f.position.set(0, h / 2 + 0.13, 0.048);
        shell.position.set(0, h / 2 + 0.13, 0);
        lid.add(shell, f);
        const base = k.box(w + 0.22, 0.13, h * 0.98, body, { metal: 0.7, rough: 0.34, round: 0.06 });
        base.position.set(0, -0.06, h * 0.49);
        const pad = k.box(w * 0.34, 0.012, h * 0.3, '#2a2b2f', { metal: 0.5, rough: 0.5, round: 0.006 });
        pad.position.set(0, 0.008, h * 0.74);
        const keys = k.box(w * 0.9, 0.012, h * 0.4, '#0d0d0f', { rough: 0.7, round: 0.006 });
        keys.position.set(0, 0.008, h * 0.32);
        lid.rotation.x = -0.24;
        g.add(lid, base, pad, keys);
        g.lid = lid;
        g.screen = f;
      } else {
        const m = kind === 'phone' ? 0.1 : 0,
          shell = k.box(w + m * 2, h + m * 2, kind === 'phone' ? 0.2 : 0.1, kind === 'phone' ? body : o.color || T.card, {
            metal: kind === 'phone' ? 0.6 : 0,
            rough: 0.35,
            round: kind === 'phone' ? 0.098 : 0.048,
          }),
          f = face(w, h, kind === 'phone' ? 0.2 : 0.1);
        f.position.z = (kind === 'phone' ? 0.1 : 0.05) + 0.002;
        g.add(shell, f);
        g.screen = f;
      }
      g.width = w;
      g.height = h;
      return g;
    },
    sound: (kind, t) => ctx.event(kind, cl(+t || 0, 0, s.dur)),
  };
  let draw = null;
  const fault = (m) => {
    faults.add(m);
    s.dead = true;
  };
  try {
    draw = make(k);
    if (typeof draw !== 'function') throw Error('it must return a function of t');
  } catch (e) {
    fault(`the code stopped: ${e.message}`);
  }
  s.made = {
    full,
    faults,
    said: () => {
      const out = [...solid],
        walk = document.createTreeWalker(full, NodeFilter.SHOW_TEXT);
      let n;
      while ((n = walk.nextNode())) n.data.trim() && out.push(n.data.trim());
      return out;
    },
  };
  s.draw = async (t) => {
    for (const f of feeds) await f(t);
    for (const a of auto) a(t);
    try {
      if (draw) await draw(t);
    } catch (e) {
      fault(`the code stopped at ${t.toFixed(1)} s: ${e.message}`);
    }
    for (const p of spaces) p.render();
  };
  return !!draw;
}

const small = document.createElement('canvas');
small.width = small.height = 24;
const sx = small.getContext('2d', { willReadFrequently: true });
function look(el) {
  let sum = [];
  el.querySelectorAll('canvas').forEach((c) => {
    sx.clearRect(0, 0, 24, 24);
    try {
      sx.drawImage(c, 0, 0, 24, 24);
      sum.push(...sx.getImageData(0, 0, 24, 24).data);
    } catch {}
  });
  return { html: el.innerHTML, sum };
}
const same = (a, b) =>
  a.html === b.html && a.sum.length === b.sum.length && a.sum.reduce((n, v, i) => n + Math.abs(v - b.sum[i]), 0) <= a.sum.length * 0.15;

/** Tries each written scene the way the renderer will: out of order, twice, with a ruler. */
export async function inspect(scenes, W, H, U) {
  const bad = [];
  for (const s of scenes) {
    if (!s.made) continue;
    const { full, faults } = s.made;
    s.el.style.display = '';
    globalThis.webkit?.messageHandlers?.building?.postMessage(s.i);
    const at = [0.2, 0.55, 0.9].map((x) => x * s.dur);
    for (const t of at) await s.draw(t);
    await s.draw(at[0]);
    const a = look(full);
    await s.draw(at[2]);
    const c = look(full);
    await s.draw(at[1]);
    const b = look(full);
    for (const e of full.querySelectorAll('.fit')) {
      if (!e.textContent.trim()) continue;
      const r = e.getBoundingClientRect();
      if (r.width && (r.left < -W * 0.02 || r.right > W * 1.02 || r.top < -H * 0.02 || r.bottom > H * 1.02) && !e.dataset.bleed)
        faults.add(`"${e.textContent.trim().slice(0, 40)}" is cut off by the edge of the frame`);
    }
    const walk = document.createTreeWalker(full, NodeFilter.SHOW_TEXT);
    let tiny = 0,
      n;
    while ((n = walk.nextNode())) {
      if (!n.data.trim()) continue;
      const r = n.parentElement.getBoundingClientRect();
      if (r.height && parseFloat(getComputedStyle(n.parentElement).fontSize) < (H > W ? 30 : 24)) tiny++;
    }
    if (tiny) faults.add(`${tiny} pieces of text are too small to read. 24 px is the least, 30 px in a tall film`);
    await s.draw(at[0]);
    if (!same(a, look(full))) {
      s.dead = true;
      faults.add('the same moment draws differently twice. Work everything out from t; keep nothing between calls');
    }
    if (same(a, b) && same(b, c)) faults.add('nothing moves');
    s.el.style.display = 'none';
    faults.forEach((f) => bad.push(`Scene ${s.i}: ${f}.`));
  }
  return bad;
}
