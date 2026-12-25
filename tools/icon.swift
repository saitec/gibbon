//  icon.swift
//  Draws Gibbon's icon in real 3D: two eyes, and one smile that swings up into the arm he hangs from.
//  Path traced on the Mac's own GPU, so there is no 3D app to install.
//  swift tools/icon.swift <out.png> [look] [size] [passes]        look 0 coral, 1 ink on yellow, 2 yellow on ink

import AppKit
import Metal

let shader = """
    #include <metal_stdlib>
    using namespace metal;
    struct Set { uint size, pass, look, shape; };
    static uint hash(uint x) { x ^= x >> 16; x *= 0x7feb352dU; x ^= x >> 15; x *= 0x846ca68bU; return x ^ (x >> 16); }
    struct Rng { uint s; float next() { s = s * 747796405U + 2891336453U; uint w = ((s >> ((s >> 28) + 4)) ^ s) * 277803737U; return float((w >> 22) ^ w) / 4294967296.0; } };
    static float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.0) / k; return min(a, b) - h * h * k * 0.25; }

    constant float PI = 3.14159265;
    static float seg(float2 p, float2 a, float2 b) { float2 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
    static float arc(float2 p, float2 c, float r, float from, float to) {   // counterclockwise, round ends
        p -= c; float m = (from + to) * 0.5, h = (to - from) * 0.5; float2 q = float2(cos(m) * p.x + sin(m) * p.y, -sin(m) * p.x + cos(m) * p.y); q.y = abs(q.y);
        float2 e = float2(cos(h), sin(h)) * r; bool in = atan2(q.y, q.x) <= h; return in ? abs(length(q) - r) : length(q - e);
    }
    static float slab(float d, float z, float half_, float soft) { float2 w = float2(d, abs(z) - half_) + soft; return min(max(w.x, w.y), 0.0) + length(max(w, 0.0)) - soft; }
    // The smile runs up the right and out of the corner: that's the arm he hangs from.
    static float smile(float2 p) {
        p.x += 0.010; float R = 0.250; float2 c = float2(-0.020, -0.030);
        return min(arc(p, c, R, PI * 1.02, PI * 2.0), arc(p, c + float2(R + 0.62, 0.0), 0.62, PI * 0.62, PI)) - 0.070;
    }
    static float eyes(float2 p) { p.x += 0.010; float2 q = p - float2(-0.028, 0.062); q.x = abs(q.x) - 0.080; return seg(q, float2(0, -0.054), float2(0, 0.054)) - 0.046; }
    static float2 scene(float3 p, uint s) {
        float2 best = float2(p.z + 0.086, 0);                           // the wall
        float d = slab(smile(p.xy), p.z + 0.030, 0.058, 0.050); if (d < best.x) best = float2(d, 1);
        float e = slab(eyes(p.xy), p.z + 0.024, 0.052, 0.036); if (e < best.x) best = float2(e, 2);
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
    static Skin skin(int id, uint look, float2 at) {
        float g = saturate(0.5 - at.y);
        float3 yellow = mix(float3(1.0, 0.66, 0.02), float3(0.96, 0.46, 0.002), g), coral = mix(float3(1.0, 0.17, 0.16), float3(0.90, 0.012, 0.085), g), ink = mix(float3(0.022), float3(0.004), g), white = float3(0.94, 0.93, 0.91);
        float3 wall = look == 1 ? yellow : look == 2 ? ink : coral, line = look == 1 ? float3(0.009) : look == 2 ? yellow : white;
        if (id == 0) return { wall, 0.7, 0.0 };
        return { line, 0.38, 0.04 };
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
                float3 p = o + d * t, n = normal(p, set.shape); Skin k = skin(int(m + 0.5), set.look, p.xy);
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
let look = UInt32(a.count > 2 ? a[2] : "0")!, size = Int(a.count > 3 ? a[3] : "1024")!, passes = Int(a.count > 4 ? a[4] : "60")!
let gpu = MTLCreateSystemDefaultDevice()!, line = gpu.makeCommandQueue()!
let pipe = try gpu.makeComputePipelineState(function: gpu.makeLibrary(source: shader, options: nil).makeFunction(name: "trace")!)
let about = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba32Float, width: size, height: size, mipmapped: false)
about.usage = [.shaderRead, .shaderWrite]
about.storageMode = .shared
let picture = gpu.makeTexture(descriptor: about)!
for pass in 0..<passes {
    let buffer = line.makeCommandBuffer()!, coder = buffer.makeComputeCommandEncoder()!
    var set = SIMD4<UInt32>(UInt32(size), UInt32(pass), look, 0)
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
