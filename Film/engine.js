// The renderer. Draws the scene many times with small changes and averages the results, so soft shadows,
// focus, bounce light, motion blur and clean edges all come from one honest method instead of screen effects.
import * as THREE from './three.js';

// ---- The environment map is for reflections only: skylight comes from the sampled directional light below.
const C = THREE.ShaderChunk;
// The fill light comes from one random direction per sample, so a glossy eye would show it as a scatter of tiny white dots.
// Reflections of the room come from the environment map instead, so glossy surfaces take only the fill's diffuse part.
{ const f = 'lights_fragment_begin', t = C[f], i = t.indexOf('#if ( NUM_DIR_LIGHTS > 0 )'), j = t.indexOf('#if ( NUM_RECT_AREA_LIGHTS > 0 )'); if (i < 0 || j < i) throw new Error('three.js light code moved');
  C[f] = t.slice(0, i) + `#ifdef STANDARD
  vec3 specKeep = reflectedLight.directSpecular;
  #ifdef USE_CLEARCOAT
  vec3 coatKeep = clearcoatSpecularDirect;
  #endif
#endif
` + t.slice(i, j) + `#ifdef STANDARD
  if (material.roughness < .55) reflectedLight.directSpecular = specKeep;
  #ifdef USE_CLEARCOAT
  clearcoatSpecularDirect = coatKeep;
  #endif
#endif
` + t.slice(j); }
C.lights_fragment_maps = C.lights_fragment_maps.replace('iblIrradiance += getIBLIrradiance( geometryNormal );', '');
// A light's shadow bias also grows with slope, so thin fibres never self-shadow into speckle.
export const uSeed = { value: 0 }, uPix = { value: 0.002 };

const G = 1.32471795724474602596, A1 = 1 / G, A2 = 1 / (G * G);           // R2 low-discrepancy sequence
const r2 = (i, k) => { const s = k * .381966; return [(.5 + s + i * A1) % 1, (.5 + s * 1.7 + i * A2) % 1]; };
const gcd = (a, b) => b ? gcd(b, a % b) : a;
// Each use of the sequence walks the samples in a different order, so the lens, lights and sky never move in step.
function shuffle(i, n, k) { let p = Math.max(1, Math.floor(n * [.618, .382, .271, .724, .447, .553, .191, .809][k % 8]) | 1); while (gcd(p, n) > 1) p += 2; return (i * p + k * 7) % n; }
const disc = ([u, v]) => { const a = 2 * u - 1, b = 2 * v - 1; if (!a && !b) return [0, 0]; const [r, t] = Math.abs(a) > Math.abs(b) ? [a, Math.PI / 4 * b / a] : [b, Math.PI / 2 - Math.PI / 4 * a / b]; return [r * Math.cos(t), r * Math.sin(t)]; };

const QUAD = 'varying vec2 vUv; void main(){ vUv=uv; gl_Position=vec4(position.xy,0.,1.); }';
const quad = (frag, uniforms) => new THREE.ShaderMaterial({ vertexShader: QUAD, fragmentShader: frag, uniforms, depthTest: false, depthWrite: false, toneMapped: false });
const T = v => ({ value: v ?? null });

const FLIP = new THREE.Matrix4().makeScale(-1, 1, 1), DOWN = new THREE.Matrix4().makeScale(1, -1, 1);
export class Engine {
  constructor(canvas, { width = 540, height = 960, shadow = 2048 } = {}) {
    const r = this.r = new THREE.WebGLRenderer({ canvas, antialias: false, alpha: false, powerPreference: 'high-performance', preserveDrawingBuffer: true });
    r.setPixelRatio(1); r.toneMapping = THREE.NoToneMapping; r.outputColorSpace = THREE.LinearSRGBColorSpace; r.shadowMap.enabled = true; r.shadowMap.type = THREE.BasicShadowMap;
    this.scene = new THREE.Scene(); this.camera = new THREE.PerspectiveCamera(28, width / height, 1, 80); this.shadow = shadow; this.lights = []; this.glows = [];
    this.aperture = .125; this.softness = 1; this.exposure = 1; this.clamp = 7; this.subject = new THREE.Vector3(0, 2, 0); this.focus = new THREE.Vector3(0, 3, 1); this.n = 0; this.total = 256; this.reach = 8.5; this.mirror = null; this.mirrorEvery = 2;
    this.look = { bloom: .055, vignette: .22, grain: .012, contrast: 1.0, lift: .003, warmth: 0 };
    // The room as a light source, by direction. Edit per set.
    this.room = d => { const f = Math.max(0, d.z), b = Math.max(0, -d.z), up = Math.max(0, d.y), dn = Math.max(0, -d.y); return [.055 + .10 * f + .20 * b + .05 * up + .06 * dn, .058 + .125 * f + .075 * b + .055 * up + .035 * dn, .066 + .175 * f + .028 * b + .065 * up + .025 * dn]; };
    const s = this.sky = new THREE.DirectionalLight(0xffffff, 1); s.castShadow = true; s.shadow.mapSize.set(shadow, shadow); s.shadow.bias = -.0006; s.shadow.normalBias = .012; this.scene.add(s, s.target);
    this.quad = new THREE.Mesh(new THREE.PlaneGeometry(2, 2)); this.quad.frustumCulled = false; this.qs = new THREE.Scene(); this.qs.add(this.quad); this.qc = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1);
    this.mAdd = quad('varying vec2 vUv; uniform sampler2D a,b; uniform float k,lim; void main(){ vec3 s=texture2D(b,vUv).rgb; s=min(max(s,vec3(0.)),vec3(lim)); if(any(isnan(s))) s=vec3(0.); gl_FragColor=vec4(mix(texture2D(a,vUv).rgb,s,k),1.); }', { a: T(), b: T(), k: T(1), lim: T(14) });
    // How blurred each pixel is, in pixels, kept beside the colour. Used to fill the small gaps between lens samples.
    this.mAdd.uniforms.z = T(); this.mAdd.uniforms.lens = T(new THREE.Vector4());
    this.mAdd.fragmentShader = this.mAdd.fragmentShader.replace('uniform float k,lim;', 'uniform float k,lim; uniform sampler2D z; uniform vec4 lens;').replace(',k),1.); }', ',k),1.); float d=texture2D(z,vUv).r, e=lens.x*lens.y/(lens.y-d*(lens.y-lens.x)); gl_FragColor.a=mix(texture2D(a,vUv).a,abs(e-lens.z)/(e*lens.z)*lens.w,k); }');
    this.mFill = quad('varying vec2 vUv; uniform sampler2D a; uniform vec2 px; uniform float gap; void main(){ vec4 c=texture2D(a,vUv); float r=min(c.a*gap,7.); if(r<.35){ gl_FragColor=c; return; } vec3 s=c.rgb; float w=1.; for(int i=0;i<18;i++){ float t=float(i)*2.39996, q=sqrt((float(i)+.5)/18.)*r; vec4 b=texture2D(a,vUv+vec2(cos(t),sin(t))*q*px); float k=smoothstep(.35,.8,b.a/c.a); s+=b.rgb*k; w+=k; } gl_FragColor=vec4(s/w,c.a); }', { a: T(), px: T(new THREE.Vector2()), gap: T(0) });
    this.mBright = quad('varying vec2 vUv; uniform sampler2D a; uniform vec2 px; void main(){ vec3 s=vec3(0.); for(int i=-2;i<=2;i++) for(int j=-2;j<=2;j++) s+=texture2D(a,vUv+vec2(i,j)*px).rgb; s/=25.; float l=max(s.r,max(s.g,s.b)); gl_FragColor=vec4(s*smoothstep(1.6,4.,l),1.); }', { a: T(), px: T(new THREE.Vector2()) });
    this.mBlur = quad('varying vec2 vUv; uniform sampler2D a; uniform vec2 d; void main(){ vec3 s=vec3(0.); float w=0.; for(int i=-12;i<=12;i++){ float k=exp(-float(i*i)/60.); s+=texture2D(a,vUv+d*float(i)).rgb*k; w+=k; } gl_FragColor=vec4(s/w,1.); }', { a: T(), d: T(new THREE.Vector2()) });
    this.mGrade = quad(`varying vec2 vUv; uniform sampler2D a,b1,b2; uniform float toneMappingExposureX,bloom,vig,grain,con,lift,seed,asp;
      float h(vec2 p){ vec3 q=fract(vec3(p.xyx)*.1031+seed*.013); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
      vec3 agxC(vec3 x){ vec3 x2=x*x,x4=x2*x2; return 15.5*x4*x2-40.14*x4*x+31.96*x4-6.868*x2*x+.4298*x2+.1191*x-.00232; }
      vec3 agx(vec3 c){ const mat3 s=mat3(.6274,.0691,.0164,.3293,.9195,.0880,.0433,.0113,.8956), i=mat3(.856627153315983,.137318972929847,.11189821299995,.0951212405381588,.761241990602591,.0767994186031903,.0482516061458583,.101439036467562,.811302368396859), o=mat3(1.1271005818144368,-.1413297634984383,-.14132976349843826,-.11060664309660323,1.157823702216272,-.11060664309660294,-.016493938717834573,-.016493938717834257,1.2519364065950405), t=mat3(1.6605,-.1246,-.0182,-.5876,1.1329,-.1006,-.0728,-.0083,1.1187);
        c=i*(s*c); c=clamp((log2(max(c,1e-10))+12.47393)/16.5,0.,1.); c=agxC(c);
        c=pow(max(c,0.),vec3(1.+.18*con)); float l=dot(c,vec3(.2126,.7152,.0722)); c=l+(c-l)*(1.+.16*con);           // a gentle push, like Blender's medium-high contrast look
        c=o*c; c=pow(max(c,0.),vec3(2.2)); return clamp(t*c,0.,1.); }
      // ACES filmic tone mapping (Stephen Hill's fit)
      vec3 aces(vec3 c){ const mat3 i=mat3(.59719,.07600,.02840,.35458,.90834,.13383,.04823,.01566,.83777), o=mat3(1.60475,-.10208,-.00327,-.53108,1.10813,-.07276,-.07367,-.00605,1.07602); c=i*(c/.6); c=(c*(c+.0245786)-.000090537)/(c*(.983729*c+.4329510)+.238081); return clamp(o*c,0.,1.); }
      void main(){ vec2 q=(vUv-.5)*vec2(min(1.,asp),min(1.,1./asp)); vec3 c=texture2D(a,vUv).rgb; c+=(texture2D(b1,vUv).rgb*.6+texture2D(b2,vUv).rgb*.4)*bloom; c*=toneMappingExposureX*mix(1.,1.-smoothstep(.15,.85,length(q)*1.15),vig);
        c=aces(c); c=mix(12.92*c,1.055*pow(max(c,1e-6),vec3(1./2.4))-.055,step(.0031308,c)); c=c*(1.-lift*1.6)+vec3(.75,.95,1.35)*lift; float l=dot(c,vec3(.3,.59,.11));
        float g=h(gl_FragCoord.xy)+h(gl_FragCoord.xy+61.7)-1.; c+=g*grain*(1.-l*.6); c+=(h(gl_FragCoord.xy+17.3)-.5)/255.; gl_FragColor=vec4(c,1.); }`,
      { a: T(), b1: T(), b2: T(), toneMappingExposureX: T(1), bloom: T(.04), vig: T(.3), grain: T(.01), con: T(1), lift: T(.006), seed: T(0), asp: T(1) });
    canvas.addEventListener('webglcontextlost', e => { e.preventDefault(); this.lost = true; }); canvas.addEventListener('webglcontextrestored', () => { this.lost = false; this.restart(); this.onrestore?.(); });
    this.size(width, height);
  }
  size(w, h) {
    this.w = w; this.h = h; this.r.setSize(w, h, false); this.camera.aspect = w / h; this.camera.updateProjectionMatrix();
    this.one?.depthTexture?.dispose(); for (const t of ['one', 'C', 'A', 'B', 'b1', 'b2', 'bt']) this[t]?.dispose();
    const f = (type, W = w, H = h, depth = false) => new THREE.WebGLRenderTarget(W, H, { type, depthBuffer: depth, minFilter: THREE.LinearFilter, magFilter: THREE.LinearFilter, generateMipmaps: false });
    this.one = f(THREE.HalfFloatType, w, h, true); this.one.depthTexture = new THREE.DepthTexture(w, h, THREE.UnsignedIntType); this.C = f(THREE.HalfFloatType); this.A = f(THREE.FloatType); this.B = f(THREE.FloatType); this.A.texture.minFilter = this.A.texture.magFilter = this.B.texture.minFilter = this.B.texture.magFilter = THREE.NearestFilter;
    const W = Math.ceil(w / 4), H = Math.ceil(h / 4); this.b1 = f(THREE.HalfFloatType, W, H); this.b2 = f(THREE.HalfFloatType, W, H); this.bt = f(THREE.HalfFloatType, W, H); this.restart();
  }
  // A softbox: size in units, jittered over its area. every: 1 = redrawn each sample, 2 = every second sample at double strength.
  softbox({ at, to, w = 3, h = 3, power = 800, color = 0xffffff, angle = 32, blend = .6, every = 1, bias = -.0004, near = 2, far = 45, map = this.shadow }) {
    const l = new THREE.SpotLight(color, power, 0, THREE.MathUtils.degToRad(angle), blend, 2); l.castShadow = true; l.shadow.mapSize.set(map, map); l.shadow.bias = bias; l.shadow.normalBias = .01; l.shadow.camera.near = near; l.shadow.camera.far = far;
    l.target.position.set(...to); l.position.set(...at); l.userData = { at: new THREE.Vector3(...at), w, h, every, power }; this.scene.add(l, l.target); this.lights.push(l); return l;
  }
  // A lamp, tube or screen that lights what is near it. pts: places along the glowing shape.
  glow({ pts, power = 20, color = 0xffffff, r = .1, reach = 0 }) { const l = new THREE.PointLight(color, power, reach, 2); l.userData = { pts: pts.map(p => new THREE.Vector3(...p)), r, power }; this.scene.add(l); this.glows.push(l); return l; }
  // Softboxes seen only in reflections.
  reflections(build, intensity = .5) { const s = new THREE.Scene(); build(s); const p = new THREE.PMREMGenerator(this.r); this.scene.environment = p.fromScene(s, .02, .1, 100).texture; this.scene.environmentIntensity = intensity; p.dispose(); }
  // Each light only draws the casters it can matter to. Tag groups with userData.casts, lights with userData.sees.
  tag() {
    const all = []; const walk = (o, t) => { t = o.userData.casts ?? t; if (o.isMesh && (o.userData.cast0 ??= o.castShadow)) all.push([o, t ?? 'set']); o.children.forEach(c => walk(c, t)); }; walk(this.scene);
    for (const l of [...this.lights, this.sky]) { const s = l.shadow; s.plain ??= s.updateMatrices; s.updateMatrices = function (...a) { const see = l.userData.sees; for (const [o, t] of all) o.castShadow = !see || see.includes(t); return s.plain.apply(this, a); }; }
    this.casters = all;
  }
  restart() { this.n = 0; }
  blit(m, target) { this.quad.material = m; this.r.setRenderTarget(target); this.r.render(this.qs, this.qc); }
  sample(i, N, frozen) {
    const cam = this.camera, U = k => r2(shuffle(i, N, k), k), R = new THREE.Vector3().setFromMatrixColumn(cam.matrixWorld, 0), Up = new THREE.Vector3().setFromMatrixColumn(cam.matrixWorld, 1), F = new THREE.Vector3().setFromMatrixColumn(cam.matrixWorld, 2).negate();
    uSeed.value = i + 1;
    // lens: move over the aperture and shear, so the focus plane holds still
    const base = this.eye, dist = Math.max(1, this.focus.clone().sub(base).dot(F)), [lx, ly] = disc(U(0)).map(v => v * this.aperture), [jx, jy] = U(1);
    cam.position.copy(base).addScaledVector(R, lx).addScaledVector(Up, ly); cam.updateMatrixWorld(); const P = cam.projectionMatrix.copy(this.proj).elements;
    P[8] += -P[0] * lx / dist + (jx * 2 - 1) / this.w; P[9] += -P[5] * ly / dist + (jy * 2 - 1) / this.h; cam.projectionMatrixInverse.copy(cam.projectionMatrix).invert(); uPix.value = 2 / (P[5] * this.h);
    // softboxes
    this.lights.forEach((l, k) => { const d = l.userData, on = N < 2 || (i + k) % d.every === 0; l.intensity = on ? d.power * Math.min(d.every, N) : 0; l.shadow.autoUpdate = on; if (!on) return;
      const [u, v] = r2(shuffle(Math.floor(i / d.every), Math.max(1, Math.ceil(N / d.every)), 2 + k), 2 + k), z = d.at.clone().sub(l.target.position).normalize(), x = new THREE.Vector3(0, 1, 0).cross(z).normalize(), y = z.clone().cross(x);
      l.position.copy(d.at).addScaledVector(x, (u - .5) * d.w * this.softness).addScaledVector(y, (v - .5) * d.h * this.softness); });
    this.glows.forEach((l, k) => { const d = l.userData, [u, v] = r2(shuffle(i, N, 5 + k), 5 + k), q = u * (d.pts.length - 1), a = Math.floor(q); l.position.copy(d.pts[a]).lerp(d.pts[Math.min(a + 1, d.pts.length - 1)], q - a); l.position.x += (v - .5) * d.r * 2; l.position.y += (((v * 7) % 1) - .5) * d.r * 2; });
    // sky and bounce: one light from anywhere on the sphere, coloured by what is over there
    const [u, v] = U(7), z = 1 - 2 * u, t = v * 6.2831853, s = Math.sqrt(1 - z * z), d = new THREE.Vector3(s * Math.cos(t), z, s * Math.sin(t)), c = this.room(d), q = 4 * Math.PI, S = this.sky, e = this.reach, sc = S.shadow.camera;
    S.target.position.copy(this.subject); S.position.copy(this.subject).addScaledVector(d, 22); S.color.setRGB(c[0] * q, c[1] * q, c[2] * q); if (sc.right !== e) { sc.left = sc.bottom = -e; sc.right = sc.top = e; sc.near = 6; sc.far = 40; sc.updateProjectionMatrix(); }
    if (!this.casters) this.tag(); for (const [o] of this.casters) o.castShadow = true;
    const seen = this.mirror && i % this.mirrorEvery === 0; if (seen) this.reflect(cam); if (seen) this.r.shadowMap.autoUpdate = false;
    this.letGo();
    this.r.setRenderTarget(this.one); this.r.render(this.scene, cam); this.r.shadowMap.autoUpdate = true;
    const m = this.mAdd.uniforms; m.a.value = this.A.texture; m.b.value = this.one.texture; m.k.value = 1 / (this.n + 1); m.lim.value = this.clamp; m.z.value = this.one.depthTexture; m.lens.value.set(cam.near, cam.far, dist, this.aperture * P[5] * this.h / 2); this.blit(this.mAdd, this.B); [this.A, this.B] = [this.B, this.A]; this.n++;
  }
  // Unhook every picture from the last pass, so nothing is read while it is being drawn.
  letGo() { const gl = this.r.getContext(), st = this.r.state; for (let k = 0; k < 16; k++) { st.activeTexture(gl.TEXTURE0 + k); st.bindTexture(gl.TEXTURE_2D, null); } }
  // The same view mirrored in the table top (y = 0), at half size. Shadows drawn for it are used again by the main view.
  reflect(cam) {
    const v = this.vcam ??= Object.assign(new THREE.PerspectiveCamera(), { matrixAutoUpdate: false, matrixWorldAutoUpdate: false }), M = this.mirror, w = Math.ceil(this.w / 2), h = Math.ceil(this.h / 2);
    [this.rm, this.rm2] = [this.rm2, this.rm]; // two pictures take turns, so the one being drawn is never still in use
    if (!this.rm || this.rm.width !== w || this.rm.height !== h) { this.rm?.dispose(); this.rm = new THREE.WebGLRenderTarget(w, h, { type: THREE.HalfFloatType, minFilter: THREE.LinearFilter, magFilter: THREE.LinearFilter }); }
    v.matrixWorldInverse.copy(cam.matrixWorld).invert().premultiply(FLIP).multiply(DOWN); v.matrixWorld.copy(v.matrixWorldInverse).invert(); v.layers.mask = cam.layers.mask; v.near = cam.near; v.far = cam.far;
    const P = v.projectionMatrix.copy(cam.projectionMatrix), e = P.elements; e[8] *= -1; const pl = new THREE.Plane(new THREE.Vector3(0, 1, 0), -.03).applyMatrix4(v.matrixWorldInverse), c = new THREE.Vector4(pl.normal.x, pl.normal.y, pl.normal.z, pl.constant), q = new THREE.Vector4((Math.sign(c.x) + e[8]) / e[0], (Math.sign(c.y) + e[9]) / e[5], -1, (1 + e[10]) / e[14]); c.multiplyScalar(2 / c.dot(q)); e[2] = c.x; e[6] = c.y; e[10] = c.z + 1; e[14] = c.w; v.projectionMatrixInverse.copy(P).invert();
    M.top.visible = false; M.thin?.(true); this.letGo(); this.r.setRenderTarget(this.rm); this.r.render(this.scene, v); M.thin?.(false); M.top.visible = true; M.map.value = this.rm.texture; M.res.value.set(this.w, this.h);
  }
  hold() { const c = this.camera; c.updateMatrixWorld(); c.updateProjectionMatrix(); this.eye = c.position.clone(); this.proj = c.projectionMatrix.clone(); }
  release() { const c = this.camera; c.position.copy(this.eye); c.projectionMatrix.copy(this.proj); c.projectionMatrixInverse.copy(this.proj).invert(); c.updateMatrixWorld(); }
  // A finished frame: N samples spread over the open shutter. pose(u) sets the scene at u = 0..1.
  frame(N, pose) { this.n = 0; for (let i = 0; i < N; i++) { pose?.((shuffle(i, N, 6) + .5) / N); this.hold(); this.sample(i, N); this.release(); } this.present(); }
  // A still: add a few more samples each call until it is done. Returns true when there is nothing left to draw.
  refine(k = 4) { if (this.lost) return false; if (this.n >= this.total) return true; this.hold(); for (let i = 0; i < k && this.n < this.total; i++) this.sample(this.n, this.total); this.release(); this.present(); return false; }
  present(target = null, seed = 1) {
    const F = this.mFill.uniforms; F.a.value = this.A.texture; F.px.value.set(1 / this.w, 1 / this.h); F.gap.value = 1.5 / Math.sqrt(Math.max(1, this.n)); this.blit(this.mFill, this.C); const px = this.mBright.uniforms; px.a.value = this.C.texture; px.px.value.set(1 / this.w, 1 / this.h); this.blit(this.mBright, this.bt); const b = this.mBlur.uniforms, k = this.h / 960;
    const blur = (src, dst, w) => { b.a.value = src.texture; b.d.value.set(w * k / this.w, 0); this.blit(this.mBlur, dst === this.b1 ? this.b2 : this.b1); };
    b.a.value = this.bt.texture; b.d.value.set(1.2 * k / this.w, 0); this.blit(this.mBlur, this.b2); b.a.value = this.b2.texture; b.d.value.set(0, 1.2 * k / this.h); this.blit(this.mBlur, this.b1);
    b.a.value = this.b1.texture; b.d.value.set(5 * k / this.w, 0); this.blit(this.mBlur, this.bt); b.a.value = this.bt.texture; b.d.value.set(0, 5 * k / this.h); this.blit(this.mBlur, this.b2);
    const g = this.mGrade.uniforms, L = this.look; g.a.value = this.C.texture; g.b1.value = this.b1.texture; g.b2.value = this.b2.texture; g.toneMappingExposureX.value = this.exposure; g.bloom.value = L.bloom * 10; g.vig.value = L.vignette; g.grain.value = L.grain; g.con.value = L.contrast; g.lift.value = L.lift; g.seed.value = this.seed ?? 1; g.asp.value = this.w / this.h;
    this.blit(this.mGrade, target); this.r.setRenderTarget(null);
  }
}
