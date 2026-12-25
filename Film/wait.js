// What you watch while a film is made: the clay gibbon at his cutting desk, doing what Gibbon is really doing.
// Nearly a photograph: one slow movement per step, nothing else. Every picture is the average of the last 24 samples, so what
// holds still can't flicker and what moves goes softly. Two samples per picture also leaves the graphics chip for the film.
import * as THREE from './three.js';
import { Engine } from './engine.js';
import { mesh, egg, ball, pill, join, cut, noise, clamp, mix, smooth, rng } from './sculpt.js';

const V = (x, y, z) => new THREE.Vector3(x, y, z), G = o => { const g = new THREE.Group(); const l = [].concat(o ?? []); if (l.length) g.add(...l); return g; }, TAU = Math.PI * 2;
const ask = new URLSearchParams(location.search), marks = window.marks = [], mark = n => marks.push([n, Math.round(performance.now())]);
if (ask.has('cold')) THREE.ShaderChunk.common += `\nfloat cold(){ return ${Number(ask.get('cold'))}.; }`;      // for timing: shaders this Mac has never seen
const canvas = document.querySelector('canvas'), shade = document.querySelector('i');
const E = new Engine(canvas, { width: 640, height: 360, shadow: 1024 }), scene = E.scene;
Object.assign(E, { aperture: .1, reach: 8, total: 48 }); Object.assign(E.look, { bloom: .03, vignette: .12, grain: .01, contrast: .4 }); E.subject.set(0, 2.4, 0); E.r.shadowMap.type = THREE.PCFShadowMap; E.sky.userData.sees = ['set'];

// ---- stuff
const mat = (color, rough = .7, metal = 0, more = {}) => new THREE.MeshPhysicalMaterial({ color, roughness: rough, metalness: metal, envMapIntensity: rough < .55 ? 1 : .35, ...more });
const put = (geo, m, x = 0, y = 0, z = 0, cast = true) => { const o = new THREE.Mesh(geo, m); o.position.set(x, y, z); o.castShadow = cast; o.receiveShadow = true; return o; };
const box = (w, h, d) => new THREE.BoxGeometry(w, h, d), tube = (r, l, n = 28, r2 = r) => new THREE.CylinderGeometry(r, r2, l, n);
function drawn(w, h, f, wrap) { const c = Object.assign(document.createElement('canvas'), { width: w, height: h }); f(c.getContext('2d'), w, h); const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8; if (wrap) t.wrapS = t.wrapT = THREE.RepeatWrapping; return t; }

// ---- the gibbon. Carved clay: big soft facets, no fur.
const carve = (x, y, z, k = .055) => k * Math.abs(noise(x * 1.3 + z * .8 + 3, y * 1.4 - x * .7, z * 1.3 - y * .6)) + k * .3 * Math.abs(noise(x * 2.6 - y * 1.7, y * 2.7 + x * 1.5 + 9, z * 2.9));
const lin = h => { const c = new THREE.Color(h); return [c.r, c.g, c.b]; }, INK = lin('#26282b'), SKIN = lin('#2e3033'), CREAM = lin('#e6d6bb');
const paint = c => (p, n) => { const k = .86 + .22 * noise(p[0] * 5, p[1] * 5, p[2] * 5); return c.map(v => v * k); };
const clay = mat(0xffffff, .62, 0, { vertexColors: true }), pale = mat(0xffffff, .74, 0, { vertexColors: true });
const solid = (f, lo, hi, h, c, m = clay) => put(mesh(f, lo, hi, h, paint(c)), m);
const wedge = (a, b) => Math.max(a, b);

const head = G();
const skull = (x, y, z) => join(egg(x, y, z, 0, .1, -.05, 1.22, 1.2, 1.12), egg(x, y, z, 0, -.35, .1, 1.02, .9, .95), .3) + carve(x, y, z);
const muzzle = (x, y, z) => { let d = egg(x, y, z, 0, -.46, .92, .56, .43, .46); const lip = -.56 + .30 * x * x; d = cut(d, wedge(Math.abs(y - lip) - .024, wedge(Math.abs(x) - .4, 1.0 - z)), .035); return cut(d, Math.min(ball(x, y, z, -.105, -.21, 1.33, .055), ball(x, y, z, .105, -.21, 1.33, .055)), .04); };
head.add(solid((x, y, z) => join(join(skull(x, y, z), muzzle(x, y, z), .14), Math.min(...[-1, 1].map(s => cut(egg(x, y, z, s * 1.3, .1, -.12, .3, .4, .16), egg(x, y, z, s * 1.34, .1, .06, .19, .27, .12), .06))), .1), [-1.75, -1.5, -1.35], [1.75, 1.5, 1.6], .034, INK));
// The pale ruff: a band round the face, heart-shaped inside, with a cut edge like petals.
const hole = (x, y) => join(join(Math.hypot((x + .41) / 1.04, y - .2) - .43, Math.hypot((x - .41) / 1.04, y - .2) - .43, .12), Math.hypot(x / 1.12, (y + .42)) - .5, .16);
const ruff = (x, y, z) => { const a = Math.atan2(x, y + .05), saw = Math.abs(((a * 17 / TAU + .5) % 1 + 1) % 1 - .5) * 2, r = Math.hypot(x / .99, (y + .06) / 1.06); return cut(wedge(wedge(skull(x, y, z) - .1 - .035 * saw, r - 1.02 - .07 * saw), .12 - z), hole(x, y), .05); };
head.add(solid(ruff, [-1.25, -1.35, .02], [1.25, 1.2, 1.45], .036, CREAM, pale));
const white = mat('#efe2c2', .34, 0, { clearcoat: .5, clearcoatRoughness: .25 }), dark = mat('#0b0b0c', .2, 0, { clearcoat: 1, clearcoatRoughness: .1 }), lidM = mat('#37393d', .6);
const eyes = [-1, 1].map(s => { const e = G(); e.position.set(s * .43, .16, .9); e.add(put(new THREE.SphereGeometry(.262, 40, 28), white)); const p = put(new THREE.SphereGeometry(.13, 28, 20), dark, 0, -.03, .185), l = put(new THREE.SphereGeometry(.292, 40, 20, 0, TAU, 0, Math.PI * .5), lidM); p.scale.z = .72; lidM.side = THREE.DoubleSide; e.add(p, l); head.add(e); return { p, l, s }; });

const body = G(), torso = (x, y, z) => join(join(egg(x, y, z, 0, 0, 0, 1.28, 1.55, .88), egg(x, y, z, 0, -1.2, .05, 1.2, 1.1, .92), .4), pill(x, y, z, -1.02, .75, -.05, 1.02, .75, -.05, .56), .5) + carve(x, y, z, .1);
body.add(solid(torso, [-1.9, -2.4, -1.2], [1.9, 1.8, 1.2], .06, INK));
// Long arms, the way gibbons have them: two pieces each, bent to reach a point.
const L1 = 1.95, L2 = 1.9, bone = (l, a, b) => solid((x, y, z) => { const t = clamp(z / l); return pill(x, y, z, 0, 0, 0, 0, 0, l, 0) - mix(a, b, t) - .05 * Math.sin(t * Math.PI) + carve(x + 5, y, z, .08); }, [-.6, -.6, -.6], [.6, .6, l + .6], .06, INK);
const palm = (x, y, z) => { let d = egg(x, y, z, 0, 0, .28, .27, .15, .34); for (let i = 0; i < 4; i++) { const a = (i - 1.5) * .135; d = join(d, Math.min(pill(x, y, z, a, .0, .5, a * 1.15, -.02, .78, .072), pill(x, y, z, a * 1.15, -.02, .78, a * 1.1, -.17, .97, .066)), .05); } return join(d, pill(x, y, z, -.2, -.02, .2, -.3, -.13, .52, .075), .06); };
const arms = [-1, 1].map(s => { const up = bone(L1, .36, .3), low = bone(L2, .31, .22), hand = G(solid(palm, [-.5, -.4, -.2], [.5, .3, 1.15], .032, CREAM, pale)); hand.children[0].scale.x = s; scene.add(up, low, hand); return { s, up, low, hand, at: V(s * 1.1, .3, .9) }; });
const rig = G([body, head]); scene.add(rig);
const shoulder = s => V(s * 1.2, .62, .1).applyMatrix4(body.matrixWorld);
function reach(a, to, tilt = 0, turn = 0) {
  a.at.copy(to); const from = shoulder(a.s), wrist = to.clone(), d = wrist.clone().sub(from), far = Math.min(d.length(), (L1 + L2) * .985); d.normalize(); wrist.copy(from).addScaledVector(d, far);
  const c = clamp((L1 * L1 + far * far - L2 * L2) / (2 * L1 * far), -1, 1), pole = V(a.s * 1.0, -.55, -.35); pole.addScaledVector(d, -pole.dot(d)).normalize();
  const elbow = from.clone().addScaledVector(d, L1 * c).addScaledVector(pole, L1 * Math.sqrt(1 - c * c));
  a.up.position.copy(from); a.up.lookAt(elbow); a.low.position.copy(elbow); a.low.lookAt(wrist); a.hand.position.copy(wrist); a.hand.rotation.set(tilt, turn, 0, 'YXZ');
}

mark('gibbon');
// ---- the desk, the wall and the machine
const top = put(box(26, .5, 7.6), mat('#7d5133', .55), 0, -.25, 1.9); scene.add(top);
const wall = put(new THREE.PlaneGeometry(60, 30), mat('#8b8d76', .92), 0, 6, -5.2, false); scene.add(wall);
const steel = mat('#a9adb0', .32, .9), iron = mat('#2c2e30', .5, .6), brown = mat('#2a1a12', .28, 0, { clearcoat: .6, clearcoatRoughness: .2 });
const REEL = 1.42, HUB = 1.75, X = 3.55, Z = .55;
function reel(x) {
  const s = new THREE.Shape(); s.absarc(0, 0, REEL, 0, TAU); for (let i = 0; i < 5; i++) { const h = new THREE.Path(), a = i / 5 * TAU; h.absarc(Math.cos(a) * .82, Math.sin(a) * .82, .33, 0, TAU, true); s.holes.push(h); }
  const face = new THREE.ExtrudeGeometry(s, { depth: .035, bevelEnabled: true, bevelSize: .02, bevelThickness: .015, bevelSegments: 2, curveSegments: 48 }), g = G([put(face, steel, 0, 0, .27), put(face, steel, 0, 0, -.3)]);
  const pack = put(tube(1, .5, 64), brown); pack.rotation.x = Math.PI / 2; const hub = put(tube(.2, .84), iron); hub.rotation.x = Math.PI / 2; g.add(pack, hub); g.position.set(x, HUB, Z); g.pack = pack; scene.add(g);
  scene.add(put(box(.34, HUB + .1, .2), iron, x, HUB / 2, Z - .56), put(box(1.3, .14, 1.2), iron, x, .07, Z - .3)); return g;
}
const left = reel(-X), right = reel(X);
const block = G([put(box(2.5, .34, .95), iron, 0, .17, Z), ...[-1.55, 1.55].map(x => { const o = put(tube(.17, .74), steel, x, .42, Z); o.rotation.x = Math.PI / 2; return o; })]); scene.add(block);
// The film. Its pictures are the real drafts, once there are any.
const FR = 12, sheet = document.createElement('canvas'); sheet.width = 2048; sheet.height = 128; const sg = sheet.getContext('2d'), strip = new THREE.CanvasTexture(sheet); strip.wrapS = THREE.RepeatWrapping; strip.colorSpace = THREE.SRGBColorSpace; strip.anisotropy = 8;
function fillStrip(pics) {
  const w = sheet.width / FR; sg.fillStyle = '#1b110c'; sg.fillRect(0, 0, 2048, 128);
  for (let i = 0; i < FR; i++) { const p = pics.length ? pics[i % pics.length] : null; sg.save(); sg.beginPath(); sg.rect(i * w + 7, 22, w - 14, 84); sg.clip(); if (p) { const k = Math.max((w - 14) / p.width, 84 / p.height); sg.drawImage(p, i * w + w / 2 - p.width * k / 2, 64 - p.height * k / 2, p.width * k, p.height * k); } else { sg.fillStyle = ['#c9b48a', '#8fa08c', '#b07f58', '#6f8794'][i % 4]; sg.fillRect(i * w, 0, w, 128); } sg.restore(); }
  sg.fillStyle = '#e9e1d0'; for (let i = 0; i < FR * 6; i++) for (const y of [5, 112]) { sg.beginPath(); sg.roundRect(i * 2048 / (FR * 6) + 8, y, 14, 11, 3); sg.fill(); } strip.needsUpdate = true;
}
const film = new THREE.Mesh(new THREE.BufferGeometry(), new THREE.MeshPhysicalMaterial({ map: strip, roughness: .3, side: THREE.DoubleSide, clearcoat: .5, emissive: 0xffffff, emissiveMap: strip, emissiveIntensity: .12 })); film.castShadow = film.receiveShadow = true; film.frustumCulled = false; scene.add(film);
function lace(a, b) {      // from the left pack, over two rollers, up to the right pack
  const pts = [], arc = (cx, cy, r, f, t, n) => { for (let i = 0; i <= n; i++) { const q = mix(f, t, i / n); pts.push([cx + Math.cos(q) * r, cy + Math.sin(q) * r]); } };
  arc(-X, HUB, a, -2.2, -.9, 8); arc(-1.55, .42, .18, Math.PI * .75, Math.PI / 2, 4); for (let i = 1; i < 8; i++) pts.push([mix(-1.4, 1.4, i / 8), .6 - .012 * Math.sin(i / 8 * Math.PI)]); arc(1.55, .42, .18, Math.PI / 2, Math.PI * .25, 4); arc(X, HUB, b, Math.PI + .9, Math.PI + 2.2, 8);
  const P = [], U = [], I = []; let s = 0; pts.forEach(([x, y], i) => { if (i) s += Math.hypot(x - pts[i - 1][0], y - pts[i - 1][1]); P.push(x, y, Z + .24, x, y, Z - .24); U.push(s / 7.5, 0, s / 7.5, 1); if (i) I.push(i * 2 - 2, i * 2 - 1, i * 2, i * 2, i * 2 - 1, i * 2 + 1); });
  const g = film.geometry; g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(U, 2)); g.setIndex(I); g.computeVertexNormals();
}
// Finished pictures, pegged on a line to dry.
const string = new THREE.QuadraticBezierCurve3(V(-9, 6.9, -2.6), V(0, 5.75, -2.6), V(9, 6.9, -2.6)); scene.add(put(new THREE.TubeGeometry(string, 40, .018, 6), mat('#d8cfba', .8), 0, 0, 0, false));
const PLACES = [.325, .675, .2, .8], prints = PLACES.map((u, i) => { const g = G(), at = string.getPoint(u); g.position.copy(at); const m = mat(0xffffff, .42); g.paper = put(box(1, 1, .02), mat('#f1ece0', .7)); g.pic = put(new THREE.PlaneGeometry(1, 1), m, 0, 0, .014, false); g.add(g.paper, g.pic, put(box(.11, .34, .12), mat('#b98a56', .7), 0, .03, .03)); g.visible = false; g.userData.casts = 'print'; g.at = -9; scene.add(g); return g; });
// Tools
const phones = G([put(new THREE.TorusGeometry(1.42, .085, 14, 48, Math.PI), iron, 0, .1, -.05), ...[-1, 1].flatMap(s => { const c = put(tube(.44, .34), mat('#33363a', .42), s * 1.46, .08, -.05), d = put(tube(.3, .37), mat('#c8543c', .5), s * 1.48, .08, -.05); c.rotation.z = d.rotation.z = Math.PI / 2; return [c, d]; })]); head.add(phones);
const pencil = G([put(tube(.055, 1.15, 6), mat('#c8543c', .45), 0, .62), put(tube(.055, .2, 6, .008), mat('#e2c79c', .7), 0, -.05)]); scene.add(pencil);
const blade = s => { const g = G([put(box(.09, 1.0, .03), steel, 0, .5), put(new THREE.TorusGeometry(.17, .045, 10, 24), mat('#c8543c', .4), s * .1, -.42), put(box(.08, .34, .035), steel, s * .04, -.14)]); return g; }, snips = [blade(-1), blade(1)], shears = G(snips); scene.add(shears);
const card = G([put(box(2.1, .03, 1.35), mat('#f1ece0', .75), 0, .016)]), ink = document.createElement('canvas'); ink.width = 512; ink.height = 330; const ig = ink.getContext('2d'), inked = new THREE.CanvasTexture(ink); inked.colorSpace = THREE.SRGBColorSpace; const page = put(new THREE.PlaneGeometry(2.0, 1.27), mat(0xffffff, .8, 0, { map: inked }), 0, .036, 0, false); page.rotation.x = -Math.PI / 2; card.add(page); card.position.set(.1, 0, 1.95); card.rotation.y = .07; scene.add(card);
// The lamp
const LX = -5.6, cream = mat('#cfc3a4', .5), rod = (a, b, q = .05) => { const o = put(tube(q, a.distanceTo(b)), cream); o.position.copy(a).add(b).multiplyScalar(.5); o.quaternion.setFromUnitVectors(V(0, 1, 0), b.clone().sub(a).normalize()); return o; };
const A = V(LX, .1, -1.9), B = V(LX - .55, 2.3, -1.9), C = V(LX + .35, 3.9, -1.7), hood = put(new THREE.LatheGeometry([[.86, 0], [.8, .12], [.55, .55], [.3, .8], [.22, 1.05], [.0, 1.08]].map(q => new THREE.Vector2(...q)), 40), mat('#d6c9a8', .5, 0, { side: THREE.DoubleSide }), LX + .62, 3.05, -1.55); hood.rotation.z = .3;
const bulb = put(new THREE.SphereGeometry(.25, 20, 14), new THREE.MeshBasicMaterial({ color: 0xffd9a0 }), LX + .66, 3.12, -1.55, false); scene.add(G([put(tube(.62, .16), cream, LX, .08, -1.9), rod(A, B), rod(B, C), put(new THREE.SphereGeometry(.12, 16, 12), cream, B.x, B.y, B.z), hood, bulb]));

// ---- light. Day comes through a window; night has the lamp.
const key = E.softbox({ at: [-8.6, 9, 9], to: [0, 2.2, 0], w: 3.4, h: 3.4, power: 1500, color: 0xfff0dc, angle: 27, blend: .8, far: 34 }), rim = E.softbox({ at: [6.5, 7.6, -4], to: [0, 2.8, -.2], w: 1.6, h: 2.4, power: 420, color: 0xffd9b8, angle: 30, blend: .8, far: 24, every: 2 });
const glow = E.glow({ pts: [[LX + .75, 2.7, -1.4]], power: 26, color: 0xffb465, r: .2 });
E.reflections(s => { const q = (w, h, at, c, k) => { const o = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshBasicMaterial({ color: new THREE.Color(c).multiplyScalar(k), side: THREE.DoubleSide })); o.position.set(...at); o.lookAt(0, 0, 0); s.add(o); }; s.background = new THREE.Color(0x14150f); q(5, 5, [-9, 7, 7], 0xfff0dc, 9); q(2, 5, [8, 4, 3], 0xffd9b8, 2.5); q(12, 6, [0, 9, 2], 0xd8dcc8, .7); }, .8);
function mood(night) {
  document.documentElement.classList.toggle('day', !night); const k = night ? .42 : 1; bulb.material.color.set(night ? 0xffe2b0 : 0xd9c9a2).multiplyScalar(night ? 5 : 1);
  key.userData.power = night ? 860 : 1500; key.color.set(night ? 0xb9cdf0 : 0xfff0dc); rim.userData.power = night ? 520 : 420; glow.power0 = night ? 60 : 0; glow.intensity = glow.userData.power = night ? 60 : 0; E.exposure = night ? 1.1 : .92;
  E.room = d => { const f = Math.max(0, d.z), b = Math.max(0, -d.z), up = Math.max(0, d.y), dn = Math.max(0, -d.y); return [k * (.075 + .13 * f + .10 * b + .07 * up + .06 * dn), k * (.078 + .135 * f + .10 * b + .075 * up + .04 * dn), k * (.075 + .14 * f + .075 * b + .08 * up + .025 * dn)]; };
}

// ---- what he is doing. Everything here follows the film: the act is the real step, the reels hold the real progress.
const now = { act: 'listen', value: null, night: true, still: false }, S = { turn: 0, wind: 0, amount: .1, phones: 1, look: [0, 0, 0], since: 0, last: '', hands: [V(-1.2, .3, 1.3), V(1.2, .3, 1.3)] };
const ease = (a, b, k) => a + (b - a) * k, wave = (t, s, p = 0) => Math.sin(t * s * TAU + p);
const slow = (t, s, p = 0) => .5 - .5 * Math.cos(t * TAU / s + p);      // 0 to 1 and back, once every s seconds
const ACTS = {
  // Headphones on, a slow nod.
  listen: t => ({ look: [.08, .06 + .07 * slow(t, 3.6), .03], hands: [[-1.35, .2, 1.75], [1.35, .2, 1.75]], spin: .35, lids: .72, phones: 1 }),
  // Chin on a hand, looking from one idea to the other.
  think: t => { const u = slow(t, 9); return { look: [mix(-.2, .14, u), -.16, .08], hands: [[-.42, 1.7, .72], [1.5, .5, 1.75]], tilt: [-1.32, .2], spin: 0, lids: .45, pencil: 'hold', card: 1, eyes: [mix(-.5, .5, u), .5] }; },
  // One long line after another.
  draw: t => { const x = slow(t, 5); return { look: [.04, .3, .04], hands: [[-1.15, .2, 1.95], [mix(-.2, .8, x), .44, 1.72]], tilt: [0, .25], spin: 0, lids: .62, pencil: 'write', card: 1, eyes: [mix(-.25, .35, x), -.7] }; },
  // The scissors open and close.
  cut: t => ({ look: [.05, .26, -.03], hands: [[-1.0, .72, 1.05], [.95, 1.0, 1.25]], tilt: [.1, .15], spin: 0, lids: .6, shears: .15 + .7 * slow(t, 3.2), eyes: [.1, -.7] }),
  // Hands off. He watches the film wind on.
  print: t => ({ look: [.24, .13 + .02 * slow(t, 7), .02], hands: [[-1.35, .2, 1.75], [1.35, .2, 1.75]], spin: .8, lids: .64, eyes: [mix(.1, .5, slow(t, 8)), -.4] }),
};
function pose(t, dt) {
  if (S.last !== now.act) { S.last = now.act; S.since = t; } const a = ACTS[now.act](t - S.since), k = 1 - Math.exp(-dt * 5), q = 1 - Math.exp(-dt * 6);
  S.phones = ease(S.phones, a.phones ? 1 : 0, k); phones.visible = S.phones > .02; phones.position.y = (1 - S.phones) * 2.6; phones.scale.setScalar(mix(.6, 1, S.phones));
  const want = now.value == null ? (now.act === 'print' ? S.amount : .12) : clamp(now.value, .02, 1); S.amount = ease(S.amount, want, k * .5); const ra = Math.sqrt(mix(1.24 ** 2, .3 ** 2, S.amount)), rb = Math.sqrt(mix(.3 ** 2, 1.24 ** 2, S.amount));
  S.spin = ease(S.spin ?? 0, a.spin, q); S.wind += S.spin * dt; left.rotation.z -= S.spin * dt / ra; right.rotation.z -= S.spin * dt / rb; left.pack.scale.set(ra, 1, ra); right.pack.scale.set(rb, 1, rb); lace(ra, rb); strip.offset.x = -(S.wind / 7.5) % 1;
  body.position.set(0, 1.62 + .018 * wave(t, .2), -.95); for (let i = 0; i < 3; i++) S.look[i] = ease(S.look[i], a.look[i], q);
  head.position.set(.06 * S.look[0], 3.78 + .025 * wave(t, .2), -.5); head.rotation.set(S.look[1], S.look[0], S.look[2], 'YXZ'); rig.updateMatrixWorld(true);
  const beat = t % 6.4, wink = smooth(0, .12, beat) * (1 - smooth(.2, .4, beat)); eyes.forEach(e => { e.l.rotation.x = mix(mix(-.12, .34, a.lids), 1.02, wink); const g = a.eyes ?? [0, -.1]; e.p.position.x = ease(e.p.position.x, g[0] * .09, q); e.p.position.y = ease(e.p.position.y, -.035 + g[1] * .055, q); e.p.position.z = .2 - Math.abs(e.p.position.x) * .25; });
  arms.forEach((m, i) => { S.hands[i].lerp(V(...a.hands[i]), q); reach(m, S.hands[i], a.tilt?.[i] ?? .08, -m.s * .32); });
  const r = arms[1].hand; pencil.visible = !!a.pencil; shears.visible = a.shears != null; card.visible = !!a.card;
  pencil.position.copy(r.position).add(V(-.22, a.pencil === 'write' ? -.24 : -.02, .82)); pencil.rotation.set(a.pencil === 'write' ? -.55 : 1.2, 0, -.5); shears.position.copy(r.position).add(V(-.35, -.14, .62)); shears.rotation.set(-.35, .35, 1.15); snips[0].rotation.z = .42 * (a.shears ?? 0); snips[1].rotation.z = -.42 * (a.shears ?? 0);
  if (a.pencil === 'write') scribble(t - S.since);
  prints.forEach((g, i) => { if (!g.visible) return; g.rotation.z = .012 * wave(t, .1, i * 2); });
}
let lines = -1; const storyboard = R0 => { ig.fillStyle = '#f4efe4'; ig.fillRect(0, 0, 512, 330); ig.strokeStyle = '#3a3630'; ig.lineWidth = 5; ig.lineCap = 'round'; for (let i = 0; i < 3; i++) ig.strokeRect(24 + i * 160, 26, 144, 96); };
function scribble(t) { const n = Math.floor(t * 2.4) % 72; if (n === lines) return; if (n === 0 || lines < 0 || n < lines) storyboard(); lines = n; const r = rng(n * 31 + 5), row = Math.floor(n / 18), x = 28 + (n % 18) * 25; ig.beginPath(); if (row < 1) { const b = n % 3, cx = 96 + b * 160; ig.arc(cx + (r() - .5) * 60, 74 + (r() - .5) * 30, 8 + r() * 18, r() * 6, r() * 6 + 4); } else { const y = 150 + row * 42; ig.moveTo(x, y); ig.quadraticCurveTo(x + 9, y - 18 * r(), x + 19, y + 4); } ig.stroke(); inked.needsUpdate = true; }
storyboard(); inked.needsUpdate = true;

// ---- the camera. A little to one side, never straight on.
let shown = false, full = 0, hush = 0, W = 0, H = 0, spot = [0, 0, 0, 0], quality = 1;
function frame() {
  const w = innerWidth, h = innerHeight, [sx, sy, sw, sh] = spot[2] ? spot : [0, 0, w, h * .62], tall = Math.min(h, sy + sh * 1.32); canvas.style.height = tall + 'px'; shade.style.top = sy + sh * .87 + 'px'; shade.style.height = tall - sy - sh * .87 + 1 + 'px';
  const k = Math.min(devicePixelRatio || 1, Math.sqrt(8e5 * quality / (w * tall))); const pw = Math.max(64, Math.round(w * k / 2) * 2), ph = Math.max(64, Math.round(tall * k / 2) * 2);
  if (pw !== W || ph !== H) { E.size(pw, ph); W = pw; H = ph; room(); }
  // He fills his part of the picture, whatever its shape.
  const c = E.camera, asp = w / tall, used = sh / tall; c.fov = 27; const half = Math.tan(c.fov * Math.PI / 360), high = 6.75 / used / 2 / half, wide = 8.6 / asp / 2 / half, d = Math.max(high, wide), mid = 3.3 - (1 - used - 2 * Math.max(0, sy / tall) * .5) * d * half; const az = -.2; c.position.set(Math.sin(az) * d, mid + 3.6, Math.cos(az) * d); c.lookAt(0, mid, 0); c.updateProjectionMatrix(); E.focus.set(0, 3.7, .4); shown = false; full = 0; hush = 0;
}
addEventListener('resize', frame);

// ---- the loop. A ring of twelve pages, two samples on each: every picture replaces the oldest page and shows the average of all of them.
const RING = 12, PER = 2, gl = E.r.getContext(), one = new Uint8Array(4), still12 = new THREE.WebGLRenderTarget(4, 4, { type: THREE.HalfFloatType, depthBuffer: false });
const mean = new THREE.ShaderMaterial({ depthTest: false, depthWrite: false, toneMapped: false, vertexShader: 'varying vec2 vUv; void main(){ vUv=uv; gl_Position=vec4(position.xy,0.,1.); }',
  fragmentShader: `varying vec2 vUv; uniform sampler2D old; uniform float show; ${Array.from({ length: RING }, (_, i) => `uniform sampler2D s${i};`).join('')} void main(){ vec4 c=(${Array.from({ length: RING }, (_, i) => `texture2D(s${i},vUv)`).join('+')})/${RING}.; gl_FragColor=show<1.?mix(texture2D(old,vUv),c,show):c; }`,
  uniforms: Object.fromEntries([['old', { value: null }], ['show', { value: 1 }], ...Array.from({ length: RING }, (_, i) => ['s' + i, { value: null }])]) });
let ring = [], slot = 0, clock = 0, was = 0, cost = 0, awake = true, seen = 0, half = false, turn2 = 0;
// full: how many samples of the new pose are in. hush: seconds since the picture began to change. fresh: show the old one until then.
function room() { ring.forEach(t => t.dispose()); ring = Array.from({ length: RING }, () => new THREE.WebGLRenderTarget(W, H, { type: THREE.HalfFloatType, depthBuffer: false, minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter })); still12.setSize(W, H); ring.forEach((t, i) => { mean.uniforms['s' + i].value = t.texture; }); mean.uniforms.old.value = still12.texture; }
function sample() {
  // One sample is enough while the film is being drawn.
  const per = now.act === 'print' || half ? 1 : PER; E.n = 0; E.hold(); for (let j = 0; j < per; j++) E.sample(slot * PER + j, RING * PER); E.release();
  [E.A, ring[slot]] = [ring[slot], E.A]; mean.uniforms['s' + slot].value = ring[slot].texture; slot = (slot + 1) % RING; full++;      // the ring keeps the new page and gives its oldest back
}
function show() { mean.uniforms.show.value = hush; E.blit(mean, E.B); [E.A, E.B] = [E.B, E.A]; E.n = RING * PER; E.present(); }
/** Something changed that shouldn't jump: keep this picture, and let the next one come up through it. */
function dissolve() { if (!W || full < RING) { full = 0; return; } mean.uniforms.show.value = hush; E.blit(mean, still12); E.r.setRenderTarget(null); full = 0; hush = 0; }
function draw(t, dt) { pose(t, dt); full = 0; for (let i = 0; i < RING; i++) sample(); hush = 1; show(); }
function tick(ms) {
  requestAnimationFrame(tick); const gone = (ms - was) / 1000; if (!awake || E.lost) { was = ms; return; }
  if (now.still) { was = ms; if (seen < 1) { pose(1.2, 9); E.restart(); seen = 1; } E.refine(3); return; }
  if (S.last && S.last !== now.act) { dissolve(); pose(clock, 9); }
  // While the film itself is being drawn, or on a busy Mac, every second picture. The film comes before the show.
  if ((half || now.act === 'print') && ++turn2 % 2) return; was = ms;
  // A hiccup slows him down for a moment. He never jumps.
  const dt = clamp(gone, 0, 1 / 20); clock += dt; const a = performance.now(); pose(clock, dt); if (hush === 0 && full === 0 && !shown) { draw(clock, dt); shown = true; } else sample();
  if (full >= RING && hush < 1) hush = Math.min(1, hush + dt / .7); show();
  if (++seen % 15 === 0) { gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, one); cost += (performance.now() - a - cost) * .3; if (seen % 90 === 0) { if (cost > 11) { if (!half) half = true; else if (quality > .4) { quality *= .7; frame(); } } else if (cost < 5) half = false; } }
}
const pictures = new Map();
// The little reel that turns wherever Gibbon is busy for a moment: twelve pictures of a fifth of a turn, on nothing. tools/reel.py keeps them.
function reels(size = 128) {
  const strip = Object.assign(document.createElement('canvas'), { width: size * 12, height: size }), g = strip.getContext('2d', { willReadFrequently: true }); scene.children.forEach(o => { if (!o.isLight) o.visible = o === left; });
  mood(false); left.pack.scale.set(1.0, 1, 1.0); Object.assign(E.look, { bloom: 0, vignette: 0, grain: 0 }); E.aperture = 0; E.size(size, size); const c = E.camera; c.fov = 12; c.position.set(-X - 3.2, HUB + 1.6, Z + 14.2); c.lookAt(-X, HUB, Z); c.updateProjectionMatrix(); E.focus.set(-X, HUB, Z);
  for (let i = 0; i < 12; i++) { left.rotation.z = -i / 12 * TAU / 5; const [b, w] = [0, 1].map(k => { scene.background = new THREE.Color(k * 3, k * 3, k * 3); E.frame(48); g.clearRect(i * size, 0, size, size); g.drawImage(canvas, i * size, 0); return g.getImageData(i * size, 0, size, size); });
    const lit = w.data[0] - b.data[0]; for (let q = 0; q < b.data.length; q += 4) { const a = clamp(1 - (w.data[q + 1] - b.data[q + 1]) / lit); for (let j = 0; j < 3; j++) b.data[q + j] = a > .01 ? Math.min(255, b.data[q + j] / a) : 0; b.data[q + 3] = a * 255; } g.putImageData(b, i * size, 0); }
  return strip.toDataURL('image/png');
}
window.WAIT = {
  async set(o) {
    if (o.still !== undefined && o.still !== now.still) seen = 0; const { drafts, spot: s, night, awake: up, ...rest } = o; Object.assign(now, rest); if (!ACTS[now.act]) now.act = 'think'; if (up !== undefined) awake = up;
    if (night !== undefined) { now.night = night; dissolve(); mood(night); } if (s) { spot = s; frame(); } if (now.still) { seen = 0; }
    if (drafts) { dissolve(); for (const [id, url] of drafts) if (!pictures.has(id)) { const i = new Image(); i.src = url; await i.decode(); pictures.set(id, i); hang([...pictures.keys()].length - 1, i); } fillStrip([...pictures.values()]); }
    return true;
  },
  reels, draw, tick, size: () => S.amount >= 0 && S.amount <= 1, settle: pose, frame, now, E, cost: () => ({ ms: cost, samples: RING * PER, half, size: [W, H], marks, triangles: E.r.info.render.triangles, programs: E.r.info.programs.length }),
};
function hang(n, i) {
  const g = prints[n % prints.length], a = i.width / i.height, h = a > 1.2 ? .98 : a < .8 ? 1.7 : 1.3, w = h * a, t = new THREE.Texture(i); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8; t.needsUpdate = true; g.pic.material.map?.dispose(); g.pic.material.map = t; g.pic.material.needsUpdate = true;
  g.paper.scale.set(w + .16, h + .16, 1); g.pic.scale.set(w, h, 1); g.paper.position.y = g.pic.position.y = -h / 2 - .14; g.visible = true; g.at = clock;
}
fillStrip([]); mood(true); frame(); pose(0, 1); mark('scene'); E.r.compile(scene, E.camera); mark('compile'); draw(0, 1 / 60); shown = true; gl.finish(); mark('first');
if (!ask.has('pose')) requestAnimationFrame(t => { was = t; tick(t); });
window.READY = true; window.webkit?.messageHandlers?.ready?.postMessage(1);
