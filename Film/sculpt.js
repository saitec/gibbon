// Sculpting tools: signed-distance shapes, a surface-nets mesher and the mouth maths.
import * as THREE from './three.js';

export const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
export const mix = (a, b, t) => a + (b - a) * t;
export const smooth = (a, b, x) => { const t = clamp((x - a) / (b - a)); return t * t * (3 - 2 * t); };

// Repeatable random numbers, so the puppets look the same on every load.
export function rng(seed) {
  let s = seed >>> 0;
  return () => { s = (s + 0x6d2b79f5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}
const h3 = (x, y, z) => { let n = Math.imul(x, 374761393) + Math.imul(y, 668265263) + Math.imul(z, 2147483647); n = Math.imul(n ^ (n >>> 13), 1274126177); return ((n ^ (n >>> 16)) >>> 0) / 4294967296; };
export function noise(x, y, z) {
  const i = Math.floor(x), j = Math.floor(y), k = Math.floor(z);
  let u = x - i, v = y - j, w = z - k;
  u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v); w = w * w * (3 - 2 * w);
  const l = (a, b, t) => a + (b - a) * t;
  return l(l(l(h3(i, j, k), h3(i + 1, j, k), u), l(h3(i, j + 1, k), h3(i + 1, j + 1, k), u), v),
    l(l(h3(i, j, k + 1), h3(i + 1, j, k + 1), u), l(h3(i, j + 1, k + 1), h3(i + 1, j + 1, k + 1), u), v), w) * 2 - 1;
}

// Shapes
export const ball = (x, y, z, cx, cy, cz, r) => Math.hypot(x - cx, y - cy, z - cz) - r;
export function egg(x, y, z, cx, cy, cz, rx, ry, rz) {
  x -= cx; y -= cy; z -= cz;
  const a = Math.hypot(x / rx, y / ry, z / rz), b = Math.hypot(x / (rx * rx), y / (ry * ry), z / (rz * rz));
  return b < 1e-6 ? -Math.min(rx, ry, rz) : a * (a - 1) / b;
}
export function pill(x, y, z, ax, ay, az, bx, by, bz, r) {
  const px = x - ax, py = y - ay, pz = z - az, dx = bx - ax, dy = by - ay, dz = bz - az;
  const t = clamp((px * dx + py * dy + pz * dz) / (dx * dx + dy * dy + dz * dz));
  return Math.hypot(px - dx * t, py - dy * t, pz - dz * t) - r;
}
export const join = (a, b, k) => { const h = Math.max(k - Math.abs(a - b), 0) / k; return Math.min(a, b) - h * h * k * 0.25; };
export const cut = (a, b, k) => { const h = Math.max(k - Math.abs(a + b), 0) / k; return Math.max(a, -b) + h * h * k * 0.25; };

// The mouth is a wedge cut from a hinge inside the head. Sculpted part-open, closed by turning the jaw up.
export class Mouth {
  constructor(o) { Object.assign(this, { hy: 0, hz: 0, bend: 0, tilt: 0, gap: 0.42, w0: 1.0, w1: 1.9, r0: 1.7, r1: 2.6 }, o); }
  polar(x, y, z) { const dy = y - this.hy - this.bend * x * x, dz = z - this.hz; return [Math.atan2(dy, dz) - this.tilt, Math.hypot(dy, dz)]; }
  wedge(x, y, z) { const [t, r] = this.polar(x, y, z), a = Math.abs(t) - this.gap / 2; return a > Math.PI / 2 ? r : r * Math.sin(a); }
  // March out along one lip at azimuth phi to find the edge of the head.
  lip(hull, phi, upper) {
    const th = this.tilt + (upper ? 0.5 : -0.5) * this.gap; let r = 0.02, p;
    for (let i = 0; i < 90; i++) {
      const x = r * Math.sin(phi), q = r * Math.cos(phi);
      p = [x, this.hy + this.bend * x * x + q * Math.sin(th), this.hz + q * Math.cos(th)];
      const d = hull(...p); if (d > -0.002) break; r += Math.max(0.004, -d * 0.7);
    }
    return new THREE.Vector3(...p);
  }
  loop(hull, n = 60) {
    const pts = [], e = Math.PI / 2 - 0.03;
    for (let i = 0; i <= n; i++) pts.push(this.lip(hull, mix(-e, e, i / n), true));
    for (let i = 0; i <= n; i++) pts.push(this.lip(hull, mix(e, -e, i / n), false));
    return new THREE.CatmullRomCurve3(pts.filter((p, i) => !i || p.distanceTo(pts[i - 1]) > 0.02), true, 'centripetal');
  }
}

export function grad(f, x, y, z, e = 0.012) {
  const a = f(x + e, y, z) - f(x - e, y, z), b = f(x, y + e, z) - f(x, y - e, z), c = f(x, y, z + e) - f(x, y, z - e), l = Math.hypot(a, b, c) || 1;
  return [a / l, b / l, c / l];
}
export function occlusion(f, p, n) {
  let o = 0, w = 1;
  for (const h of [0.06, 0.16, 0.34, 0.6]) { o += w * Math.max(0, h - f(p[0] + n[0] * h, p[1] + n[1] * h, p[2] + n[2] * h)) / h; w *= 0.7; }
  return clamp(1 - o * 0.42, 0.12, 1);
}

// Surface nets: turns a distance field into a smooth mesh. paint(p, n) returns [r, g, b].
export function mesh(f, lo, hi, h, paint) {
  const N = [0, 1, 2].map(i => Math.ceil((hi[i] - lo[i]) / h) + 1), [nx, ny, nz] = N, sx = 1, sy = nx, sz = nx * ny;
  const v = new Float32Array(nx * ny * nz), B = 4;
  for (let k = 0; k < nz; k += B) for (let j = 0; j < ny; j += B) for (let i = 0; i < nx; i += B) {
    const c = f(lo[0] + (i + 1.5) * h, lo[1] + (j + 1.5) * h, lo[2] + (k + 1.5) * h), far = Math.abs(c) > B * h * 1.9;
    for (let c2 = k; c2 < Math.min(k + B, nz); c2++) for (let b = j; b < Math.min(j + B, ny); b++) for (let a = i; a < Math.min(i + B, nx); a++)
      v[a + b * sy + c2 * sz] = far ? c : f(lo[0] + a * h, lo[1] + b * h, lo[2] + c2 * h);
  }
  const id = new Int32Array(v.length).fill(-1), P = [], I = [];
  const C = [0, 1, sy, sy + 1, sz, sz + 1, sz + sy, sz + sy + 1];
  const E = [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]];
  for (let k = 0; k < nz - 1; k++) for (let j = 0; j < ny - 1; j++) for (let i = 0; i < nx - 1; i++) {
    const q = i + j * sy + k * sz; let m = 0;
    for (let c = 0; c < 8; c++) if (v[q + C[c]] < 0) m |= 1 << c;
    if (m === 0 || m === 255) continue;
    let x = 0, y = 0, z = 0, n = 0;
    for (const [a, b] of E) if ((m >> a & 1) !== (m >> b & 1)) {
      const va = v[q + C[a]], t = va / (va - v[q + C[b]]);
      x += mix(a & 1, b & 1, t); y += mix(a >> 1 & 1, b >> 1 & 1, t); z += mix(a >> 2, b >> 2, t); n++;
    }
    id[q] = P.length / 3; P.push(lo[0] + (i + x / n) * h, lo[1] + (j + y / n) * h, lo[2] + (k + z / n) * h);
  }
  const quad = (a, b, c, d, flip) => { if (a < 0 || b < 0 || c < 0 || d < 0) return; flip ? I.push(a, c, b, b, c, d) : I.push(a, b, c, b, d, c); };
  for (let k = 1; k < nz - 1; k++) for (let j = 1; j < ny - 1; j++) for (let i = 1; i < nx - 1; i++) {
    const q = i + j * sy + k * sz, s = v[q] < 0;
    if (s !== v[q + sx] < 0) quad(id[q - sy - sz], id[q - sz], id[q - sy], id[q], !s);
    if (s !== v[q + sy] < 0) quad(id[q - sx - sz], id[q - sx], id[q - sz], id[q], !s);
    if (s !== v[q + sz] < 0) quad(id[q - sx - sy], id[q - sy], id[q - sx], id[q], !s);
  }
  const pos = new Float32Array(P), nor = new Float32Array(P.length), col = new Float32Array(P.length), ao = new Float32Array(P.length / 3);
  for (let i = 0; i < pos.length; i += 3) {
    const p = [pos[i], pos[i + 1], pos[i + 2]], n = grad(f, ...p); nor.set(n, i);
    ao[i / 3] = occlusion(f, p, n); col.set(paint(p, n), i);
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.BufferAttribute(pos, 3)); g.setAttribute('normal', new THREE.BufferAttribute(nor, 3));
  g.setAttribute('color', new THREE.BufferAttribute(col, 3)); g.setAttribute('ao', new THREE.BufferAttribute(ao, 1)); g.setIndex(I);
  return g;
}

// Scatter n points over a mesh, area-weighted, in random order. keep(p, n) returns a chance from 0 to 1.
export function scatter(g, n, rand, keep) {
  const P = g.attributes.position.array, Nn = g.attributes.normal.array, A = g.attributes.ao.array, I = g.index.array, sum = new Float32Array(I.length / 3);
  let t = 0; const a = new THREE.Vector3(), b = new THREE.Vector3(), c = new THREE.Vector3();
  for (let i = 0; i < sum.length; i++) {
    a.fromArray(P, I[i * 3] * 3); b.fromArray(P, I[i * 3 + 1] * 3).sub(a); c.fromArray(P, I[i * 3 + 2] * 3).sub(a);
    t += b.cross(c).length(); sum[i] = t;
  }
  const out = [];
  for (let tries = 0; out.length < n && tries < n * 12; tries++) {
    const r = rand() * t; let l = 0, h = sum.length - 1; while (l < h) { const m = l + h >> 1; sum[m] < r ? l = m + 1 : h = m; }
    let u = rand(), v = rand(); if (u + v > 1) { u = 1 - u; v = 1 - v; } const w = 1 - u - v, q = [I[l * 3], I[l * 3 + 1], I[l * 3 + 2]];
    const at = (R, k) => R[q[0] * 3 + k] * w + R[q[1] * 3 + k] * u + R[q[2] * 3 + k] * v;
    const p = [at(P, 0), at(P, 1), at(P, 2)], nn = [at(Nn, 0), at(Nn, 1), at(Nn, 2)];
    if (rand() < keep(p, nn)) out.push({ p, n: nn, ao: A[q[0]] * w + A[q[1]] * u + A[q[2]] * v });
  }
  return out;
}
