//  icon.swift
//  Draws Gibbon's icon in real 3D: one tube hangs from the top edge and curls into a face.
//  Path traced on the Mac's own GPU, so there is no 3D app to install.
//  swift tools/icon.swift <out.png> [look 0-3] [size] [passes] [shape 0-2]

import AppKit
import Metal

let shader = """
    #include <metal_stdlib>
    using namespace metal;
    struct Set { uint size, pass, look, shape; };
    static uint hash(uint x) { x ^= x >> 16; x *= 0x7feb352dU; x ^= x >> 15; x *= 0x846ca68bU; return x ^ (x >> 16); }
    struct Rng { uint s; float next() { s = s * 747796405U + 2891336453U; uint w = ((s >> ((s >> 28) + 4)) ^ s) * 277803737U; return float((w >> 22) ^ w) / 4294967296.0; } };
    static float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.0) / k; return min(a, b) - h * h * k * 0.25; }

    // The face sits at C and leans the way a hanging thing leans. Shape 0: arm up the middle. 1: arm from the corner. 2: face only.
    constant float LEAN = -0.13;
    static float2 mid(uint s) { return s == 2 ? float2(0.0, 0.0) : float2(0.0, -0.075); }
    static float wide(uint s) { return s == 2 ? 0.285 : 0.245; }
    static float fat(uint s) { return s == 2 ? 0.082 : 0.074; }
    static float3 face(float3 p, uint s) { float2 q = p.xy - mid(s); float c = cos(LEAN), n = sin(LEAN); return float3(c * q.x + n * q.y, -n * q.x + c * q.y, p.z); }
    static float ring(float3 p, uint s) { float3 q = face(p, s); return length(float2(length(q.xy) - wide(s), q.z)) - fat(s); }
    static float arm(float3 p, uint s) {
        if (s == 2) return 1e9;
        float r = s == 0 ? 0.050 : 0.056, d = 1e9;
        float2 a = s == 0 ? float2(-0.085, 0.70) : float2(-0.36, 0.72);
        float2 b = s == 0 ? float2(-0.075, 0.42) : float2(-0.31, 0.36);
        float2 c = s == 0 ? float2(-0.032, 0.17) : float2(-0.150, 0.115);
        float2 last = a;
        for (int i = 1; i <= 14; i++) {
            float t = float(i) / 14.0;
            float2 now = mix(mix(a, b, t), mix(b, c, t), t);
            float3 pa = p - float3(last, 0), ba = float3(now - last, 0);
            d = min(d, length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)) - r);
            last = now;
        }
        return d;
    }
    // A dark domed face inside the ring, so the eyes have something to sit on.
    static float dish(float3 p, uint s) { float3 q = face(p, s); q.z += 0.10; return (length(q * float3(1, 1, 2.6)) - wide(s) - 0.02) / 2.6; }
    // A sleepy eye: a dome with its top half shut.
    static float eye(float3 p, float side, uint s) {
        float k0 = wide(s) / 0.262;
        float3 q = (face(p, s) - float3(side * 0.092 * k0, 0.006, 0.0)) / k0;
        float dome = length(q * float3(1, 1, 1.5)) - 0.074;
        float cut = q.y - 0.008, k = 0.012, h = max(k - abs(dome - cut), 0.0);
        return (max(dome, cut) + h * h * 0.25 / k) * k0 / 1.5;
    }
    static float2 scene(float3 p, uint s) {
        float2 best = float2(p.z + 0.086, 0);                           // the wall
        float dark = dish(p, s);
        if (dark < best.x) best = float2(dark, 3);
        float body = smin(ring(p, s), arm(p, s), 0.07);
        if (body < best.x) best = float2(body, 1);
        float e = min(eye(p, -1, s), eye(p, 1, s));
        if (e < best.x) best = float2(e, 2);
        return best;
    }
    static float3 normal(float3 p, uint s) {
        float2 e = float2(0.0006, -0.0006);
        return normalize(e.xyy * scene(p + e.xyy, s).x + e.yyx * scene(p + e.yyx, s).x + e.yxy * scene(p + e.yxy, s).x + e.xxx * scene(p + e.xxx, s).x);
    }
    static bool hit(float3 o, float3 d, uint form, thread float &t, thread float &id) {
        t = 0.0;
        for (int i = 0; i < 160; i++) {
            float2 s = scene(o + d * t, form);
            if (s.x < 0.00025) { id = s.y; return true; }
            t += s.x * 0.92;
            if (t > 6.0) return false;
        }
        return false;
    }
    // A big soft window above, a thin strip on the right, and a dim room.
    static float box(float3 d, float3 c, float3 u, float3 v, float2 half_, float soft) {
        float3 n = normalize(c); float k = dot(d, n); if (k <= 0.0) return 0.0;
        float3 p = d / k; float2 q = abs(float2(dot(p, u), dot(p, v))) - half_;
        return smoothstep(soft, -soft, max(q.x, q.y));
    }
    static float3 room(float3 d) {
        float3 sky = mix(float3(0.10), float3(0.42), smoothstep(-0.6, 1.0, d.y));
        float3 n = normalize(float3(-0.45, 0.95, 0.75)), u = normalize(cross(float3(0, 1, 0), n)), v = cross(n, u);
        sky += 7.5 * box(d, n, u, v, float2(0.62, 0.40), 0.10);
        float3 n2 = normalize(float3(1.0, -0.05, 0.42)), u2 = normalize(cross(float3(0, 1, 0), n2)), v2 = cross(n2, u2);
        sky += 2.6 * box(d, n2, u2, v2, float2(0.10, 0.75), 0.05);
        return sky;
    }
    static float3 cosine(float3 n, thread Rng &r) {
        float a = 6.2831853 * r.next(), z = r.next() * 2.0 - 1.0, q = sqrt(max(0.0, 1.0 - z * z));
        return normalize(n + float3(q * cos(a), q * sin(a), z) * 0.9999);
    }
    struct Skin { float3 colour; float rough, coat; };
    static Skin skin(int id, uint look) {
        float3 yellow = float3(0.985, 0.585, 0.004), ink = float3(0.0075), cream = float3(0.93, 0.86, 0.74);
        if (look == 1) {                                                 // ink on yellow
            if (id == 0) return { yellow, 0.7, 0.0 };
            if (id == 3) return { float3(0.006), 0.4, 0.03 };
            if (id == 1) return { float3(0.011), 0.24, 0.05 };
            return { cream, 0.25, 0.04 };
        }
        if (id == 3) return { float3(0.006), 0.34, 0.035 };
        if (look == 2) {                                                 // cream on ink
            if (id == 0) return { ink, 0.55, 0.03 };
            return { id == 1 ? cream : yellow, 0.30, 0.04 };
        }
        if (id == 0) return { ink, 0.5, 0.03 };                          // yellow on ink
        return { id == 1 ? yellow : cream, 0.20, 0.045 };
    }
    kernel void trace(texture2d<float, access::read_write> out [[texture(0)]], constant Set &set [[buffer(0)]], uint2 id [[thread_position_in_grid]]) {
        Rng r { hash(id.x + id.y * 9781U + set.pass * 6271U) };
        float3 sum = 0;
        for (int s = 0; s < 8; s++) {
            float2 uv = (float2(id) + float2(r.next(), r.next())) / float(set.size) - 0.5; uv.y = -uv.y;
            float3 o = float3(0.0, 0.0, 3.2), d = normalize(float3(uv * 1.0, 0.0) - o);
            float3 light = 1, seen = 0;
            for (int b = 0; b < 6; b++) {
                float t, m; if (!hit(o, d, set.shape, t, m)) { seen += light * room(d); break; }
                float3 p = o + d * t, n = normal(p, set.shape); Skin k = skin(int(m + 0.5), set.look);
                float f = k.coat + (k.coat > 0 ? (1.0 - k.coat) * pow(1.0 - saturate(dot(n, -d)), 5.0) : 0.0);
                if (r.next() < f) {
                    float3 bent = reflect(d, n); d = normalize(bent + (cosine(n, r) - n) * k.rough * k.rough * 1.6);
                    if (dot(d, n) <= 0) d = bent;
                } else { light *= k.colour; d = cosine(n, r); }
                o = p + n * 0.0012;
                if (b > 2) { float q = max(light.x, max(light.y, light.z)); if (r.next() > q) break; light /= q; }
            }
            sum += min(seen, 12.0);
        }
        float4 old = set.pass == 0 ? float4(0) : out.read(id);
        out.write(old + float4(sum / 8.0, 1), id);
    }
    """

let a = CommandLine.arguments
guard a.count > 1 else { fatalError("swift tools/icon.swift <out.png> [look] [size] [passes]") }
let look = UInt32(a.count > 2 ? a[2] : "0")!, size = Int(a.count > 3 ? a[3] : "1024")!, passes = Int(a.count > 4 ? a[4] : "60")!, shape = UInt32(a.count > 5 ? a[5] : "0")!
let gpu = MTLCreateSystemDefaultDevice()!, line = gpu.makeCommandQueue()!
let pipe = try gpu.makeComputePipelineState(function: gpu.makeLibrary(source: shader, options: nil).makeFunction(name: "trace")!)
let about = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba32Float, width: size, height: size, mipmapped: false)
about.usage = [.shaderRead, .shaderWrite]
about.storageMode = .shared
let picture = gpu.makeTexture(descriptor: about)!
for pass in 0..<passes {
    let buffer = line.makeCommandBuffer()!, coder = buffer.makeComputeCommandEncoder()!
    var set = SIMD4<UInt32>(UInt32(size), UInt32(pass), look, shape)
    coder.setComputePipelineState(pipe)
    coder.setTexture(picture, index: 0)
    coder.setBytes(&set, length: 16, index: 0)
    coder.dispatchThreads(MTLSize(width: size, height: size, depth: 1), threadsPerThreadgroup: MTLSize(width: 16, height: 16, depth: 1))
    coder.endEncoding()
    buffer.commit()
    buffer.waitUntilCompleted()
    if let error = buffer.error { fatalError("\(error)") }
}
var raw = [Float](repeating: 0, count: size * size * 4)
picture.getBytes(&raw, bytesPerRow: size * 16, from: MTLRegionMake2D(0, 0, size, size), mipmapLevel: 0)
var bytes = [UInt8](repeating: 255, count: size * size * 4)
for i in 0..<(size * size) {
    for c in 0..<3 {
        let x = Double(raw[i * 4 + c] / raw[i * 4 + 3]) * 0.92
        // Straight until the highlights, then a soft shoulder, so the yellow stays Sloosh yellow.
        let y = x < 0.72 ? x : 0.72 + 0.28 * (1 - exp(-(x - 0.72) / 0.28))
        bytes[i * 4 + c] = UInt8(max(0, min(255, (y <= 0.0031308 ? 12.92 * y : 1.055 * pow(y, 1 / 2.4) - 0.055) * 255 + 0.5)))
    }
}
let flat = CGContext(data: &bytes, width: size, height: size, bitsPerComponent: 8, bytesPerRow: size * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.makeImage()!

// Apple's grid: an 824 tile on a 1024 canvas, with its smooth corners.
let whole = CGFloat(size), side = whole * 824 / 1024, edge = (whole - side) / 2
let tile = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
tile.interpolationQuality = .high
let layer = CALayer()
layer.frame = CGRect(x: edge, y: edge, width: side, height: side)
layer.cornerRadius = side * 0.2237
layer.cornerCurve = .continuous
layer.masksToBounds = true
layer.contents = flat
let holder = CALayer()
holder.frame = CGRect(x: 0, y: 0, width: whole, height: whole)
holder.addSublayer(layer)
holder.render(in: tile)
let file = NSBitmapImageRep(cgImage: tile.makeImage()!)
try file.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[1]))
