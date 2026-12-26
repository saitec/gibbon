//  installer.swift
//  Draws the window you install Gibbon from, in real 3D: his arm swings out of the icon and points at Applications.
//  Path traced on the Mac's own GPU, with the same light as tools/icon.swift.
//  swift tools/installer.swift <out.png> [passes]
//  zsh tools/installer.sh makes the final picture, in both sizes Finder wants.
//  The places of the icon and the folder are also in tools/dmg.swift. Change both.

import AppKit
import Metal

let shader = """
    #include <metal_stdlib>
    using namespace metal;
    struct Set { uint wide, high, pass, none; };
    static uint hash(uint x) { x ^= x >> 16; x *= 0x7feb352dU; x ^= x >> 15; x *= 0x846ca68bU; return x ^ (x >> 16); }
    struct Rng { uint s; float next() { s = s * 747796405U + 2891336453U; uint w = ((s >> ((s >> 28) + 4)) ^ s) * 277803737U; return float((w >> 22) ^ w) / 4294967296.0; } };
    constant float PI = 3.14159265;

    // Everything is placed in window points, from the top left, and measured in hundreds of points.
    static float2 at(float2 p, float x, float y) { return p - float2(x - 360.0, 230.0 - y) * 0.01; }
    static float2 turn(float2 p, float a) { return float2(cos(a) * p.x + sin(a) * p.y, -sin(a) * p.x + cos(a) * p.y); }
    static float seg(float2 p, float2 a, float2 b) { float2 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
    static float arc(float2 p, float2 c, float r, float from, float to) {
        p -= c; float m = (from + to) * 0.5, h = (to - from) * 0.5; float2 q = float2(cos(m) * p.x + sin(m) * p.y, -sin(m) * p.x + cos(m) * p.y); q.y = abs(q.y);
        float2 e = float2(cos(h), sin(h)) * r; return atan2(q.y, q.x) <= h ? abs(length(q) - r) : length(q - e);
    }
    static float square(float2 p, float2 h, float r) { float2 q = abs(p) - h + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
    // The Mac's icon corner is softer than a circle.
    static float tile(float2 p, float h, float r) { float2 q = max(abs(p) - h + r, 0.0); return pow(pow(q.x, 2.7) + pow(q.y, 2.7), 1.0 / 2.7) + min(max(abs(p.x), abs(p.y)) - h + r, 0.0) - r; }
    static float slab(float d, float z, float low, float high, float soft) {
        float2 w = float2(d, abs(z - (low + high) * 0.5) - (high - low) * 0.5) + soft; return min(max(w.x, w.y), 0.0) + length(max(w, 0.0)) - soft;
    }
    static void put(thread float2 &best, float d, float id) { if (d < best.x) best = float2(d, id); }

    // 0 ground, 1 coral, 2 white, 3 ink, 4 pale coral, 5 a light
    static float2 scene(float3 p) {
        float2 best = float2(p.z, 0), q; float z = p.z;
        // A soft dish where the folder sits.
        best.x = max(best.x, -slab(tile(at(p.xy, 560, 250), 0.80, 0.38), z, -0.045, 0.30, 0.04));
        if (z > 0.95) return float2(z - 0.60, 0);

        // The tray the icon stands in, and the arm that swings out of it.
        q = at(p.xy, 205, 250);
        put(best, slab(tile(q, 0.665, 0.30), z, -0.1, 0.17, 0.07), 1);
        float2 c = float2(0.9744, -0.0348);                             // the icon's own arc, carried on
        float arm = arc(q, c, 0.7192, PI * 0.60, PI * 0.80);
        float2 e = float2(c.x + 0.7192 * cos(PI * 0.60), c.y + 0.7192 * sin(PI * 0.60)), n = float2(cos(PI * 0.60), sin(PI * 0.60)), big = e - n * 1.60;
        float stop = PI * 0.225; arm = min(arm, arc(q, big, 1.60, stop, PI * 0.60));
        float2 tip = big + 1.60 * float2(cos(stop), sin(stop)), way = float2(sin(stop), -cos(stop));
        float2 back = -way, side = float2(-way.y, way.x);
        arm = min(arm, min(seg(q, tip, tip + (back + side) * 0.235), seg(q, tip, tip + (back - side) * 0.235)));
        put(best, length(float2(arm, z - 0.215)) - 0.082, 2);

        // The record button.
        q = at(p.xy, 92, 92); float r = length(q);
        put(best, slab(r - 0.62, z, -0.1, 0.24, 0.11), 1);
        put(best, slab(abs(r - 0.42) - 0.055, z, 0.1, 0.30, 0.05), 2);
        put(best, slab(r - 0.27, z, 0.1, 0.40, 0.13), 4);

        // The notch, with its little light on.
        q = at(p.xy, 252, 78);
        put(best, slab(square(q, float2(0.66, 0.27), 0.27), z, -0.1, 0.26, 0.10), 3);
        put(best, length(float3(q - float2(-0.38, 0.0), z - 0.21)) - 0.115, 5);
        put(best, slab(seg(q, float2(-0.12, 0), float2(0.40, 0)) - 0.035, z, 0.1, 0.285, 0.03), 2);

        // Play.
        q = turn(at(p.xy, 48, 226), 0.12); { float k = 1.7320508; float2 t = float2(q.y, q.x + 0.06); float h = 0.33;
            t.x = abs(t.x) - h; t.y = t.y + h / k; if (t.x + k * t.y > 0.0) t = float2(t.x - k * t.y, -k * t.x - t.y) / 2.0; t.x -= clamp(t.x, -2.0 * h, 0.0);
            put(best, slab(-length(t) * sign(t.y) - 0.17, z, -0.1, 0.27, 0.12), 1); }

        // The Option key.
        q = turn(at(p.xy, 74, 372), -0.16);
        put(best, slab(square(q, float2(0.50), 0.17), z, -0.1, 0.15, 0.07), 1);
        put(best, slab(square(q, float2(0.41), 0.14), z, 0.0, 0.29, 0.08), 4);
        { float g = min(min(seg(q, float2(-0.20, 0.13), float2(-0.08, 0.13)), seg(q, float2(-0.08, 0.13), float2(0.08, -0.13))), min(seg(q, float2(0.08, -0.13), float2(0.20, -0.13)), seg(q, float2(0.08, 0.13), float2(0.20, 0.13))));
          put(best, slab(g - 0.034, z, 0.1, 0.325, 0.03), 2); }

        // A banana.
        q = turn(at(p.xy, 392, 62), 0.35); { float2 b = q - float2(0.0, 0.40); float a = atan2(b.x, -b.y), l = 0.80, m = clamp(a, -l, l);
            float2 near = float2(sin(m), -cos(m)) * 0.52; float thick = mix(0.052, 0.155, pow(cos(m / l * 1.45), 0.62));
            float d = (length(float3(b - near, z - 0.17)) - thick) * 0.72; put(best, d, abs(m) > l * 0.93 ? 3 : 1); }

        // A lens looking in from the edge.
        q = at(p.xy, 190, 6); r = length(q);
        put(best, slab(r - 0.40, z, -0.1, 0.24, 0.10), 1);
        put(best, slab(r - 0.27, z, 0.1, 0.27, 0.03), 3);
        put(best, slab(abs(r - 0.27) - 0.028, z, 0.1, 0.29, 0.025), 2);
        // Small round things that got away.
        put(best, length(float3(at(p.xy, 326, 112), z - 0.09)) - 0.095, 1);
        put(best, length(float3(at(p.xy, 119, 172), z - 0.11)) - 0.115, 4);
        put(best, length(float3(at(p.xy, 448, 128), z - 0.05)) - 0.055, 1);
        put(best, length(float3(at(p.xy, 141, 418), z - 0.08)) - 0.085, 1);
        put(best, length(float3(at(p.xy, 12, 300), z - 0.12)) - 0.125, 4);
        return best;
    }
    static float3 normal(float3 p) {
        float2 e = float2(0.0012, -0.0012);
        return normalize(e.xyy * scene(p + e.xyy).x + e.yyx * scene(p + e.yyx).x + e.yxy * scene(p + e.yxy).x + e.xxx * scene(p + e.xxx).x);
    }
    static bool hit(float3 o, float3 d, thread float &t, thread float &id) {
        t = 0.0;
        for (int i = 0; i < 140; i++) {
            float3 p = o + d * t; if (p.z > 1.3 && d.z > 0) return false;
            float2 s = scene(p); if (s.x < 0.0006) { id = s.y; return true; }
            t += s.x * 0.9; if (t > 14.0) return false;
        }
        return false;
    }
    static float box(float3 d, float3 c, float3 u, float3 v, float2 half_, float soft) {
        float3 n = normalize(c); float k = dot(d, n); if (k <= 0.0) return 0.0;
        float3 p = d / k; float2 q = abs(float2(dot(p, u), dot(p, v))) - half_;
        return smoothstep(soft, -soft, max(q.x, q.y));
    }
    static float3 room(float3 d) {
        float3 sky = mix(float3(0.22), float3(0.54), smoothstep(-0.6, 1.0, d.y));
        float3 n = normalize(float3(-0.45, 0.95, 0.75)), u = normalize(cross(float3(0, 1, 0), n)), v = cross(n, u);
        sky += 7.2 * box(d, n, u, v, float2(0.62, 0.40), 0.10);
        float3 n2 = normalize(float3(1.0, -0.05, 0.42)), u2 = normalize(cross(float3(0, 1, 0), n2)), v2 = cross(n2, u2);
        sky += 1.8 * box(d, n2, u2, v2, float2(0.10, 0.75), 0.05);
        return sky;
    }
    static float3 cosine(float3 n, thread Rng &r) {
        float a = 6.2831853 * r.next(), z = r.next() * 2.0 - 1.0, q = sqrt(max(0.0, 1.0 - z * z));
        return normalize(n + float3(q * cos(a), q * sin(a), z) * 0.9999);
    }
    struct Skin { float3 colour; float rough, coat; float3 glow; };
    static Skin skin(int id, float3 p) {
        if (id == 0) {
            // Little plus signs, every 40 points, printed on the paper.
            float2 w = (p.xy + float2(3.60, 2.30)) / 0.40, k = abs(fract(w) - 0.5) * 0.40; bool dish = p.z < -0.004;
            // None under words, ours or Finder's.
            float2 f = float2(p.x * 100.0 + 360.0, 230.0 - p.y * 100.0);
            dish = dish || (abs(f.x - 560.0) < 125.0 && (abs(f.y - 80.0) < 36.0 || abs(f.y - 407.0) < 26.0)) || (abs(f.x - 205.0) < 50.0 && abs(f.y - 335.0) < 14.0);
            float mark = (min(k.x, k.y) < 0.004 && max(k.x, k.y) < 0.030 && !dish) ? 0.62 : 1.0;
            return { float3(0.76, 0.745, 0.735) * mark, 0.9, 0.0, 0 };
        }
        if (id == 1) {
            // Lit a little from inside, like a boiled sweet, and most of all near the ground.
            float low = smoothstep(0.30, -0.02, p.z);
            return { mix(float3(1.0, 0.075, 0.075), float3(0.95, 0.012, 0.075), low), 0.13, 0.04, mix(float3(0.10, 0.004, 0.006), float3(0.55, 0.035, 0.05), low) };
        }
        if (id == 2) return { float3(0.94, 0.93, 0.91), 0.34, 0.04, 0 };
        if (id == 3) return { float3(0.012, 0.010, 0.011), 0.14, 0.05, 0 };
        if (id == 5) return { float3(1.0, 0.10, 0.09), 0.16, 0.04, float3(0.75, 0.03, 0.03) };
        return { float3(1.0, 0.24, 0.20), 0.15, 0.04, float3(0.14, 0.02, 0.016) };
    }
    kernel void trace(texture2d<float, access::read_write> out [[texture(0)]], constant Set &set [[buffer(0)]], uint2 id [[thread_position_in_grid]]) {
        Rng r { hash(id.x + id.y * 9781U + set.pass * 6271U) };
        float3 sum = 0;
        for (int s = 0; s < 4; s++) {
            float2 uv = (float2(id) + float2(r.next(), r.next())) / float(set.wide) * 7.20 - float2(3.60, 2.30);
            // Seen from straight ahead with no perspective, so the arm meets the real icon exactly.
            float3 o = float3(uv.x, -uv.y, 1.2), d = float3(0, 0, -1);
            float3 light = 1, seen = 0;
            for (int b = 0; b < 6; b++) {
                float t, m; if (!hit(o, d, t, m)) { seen += light * room(d); break; }
                float3 p = o + d * t, n = normal(p); Skin k = skin(int(m + 0.5), p);
                seen += light * k.glow;
                float f = k.coat + (k.coat > 0 ? (1.0 - k.coat) * pow(1.0 - saturate(dot(n, -d)), 5.0) : 0.0);
                if (r.next() < f) {
                    float3 bent = reflect(d, n); d = normalize(bent + (cosine(n, r) - n) * k.rough * k.rough * 1.6);
                    if (dot(d, n) <= 0) d = bent;
                } else { light *= k.colour; d = cosine(n, r); }
                o = p + n * 0.003;
                if (b > 2) { float q = max(light.x, max(light.y, light.z)); if (r.next() > q) break; light /= q; }
            }
            sum += min(seen, 9.0);
        }
        float4 old = set.pass == 0 ? float4(0) : out.read(id);
        out.write(old + float4(sum / 4.0, 1), id);
    }
    """

let a = CommandLine.arguments
guard a.count > 1 else { fatalError("swift tools/installer.swift <out.png> [passes]") }
let passes = Int(a.count > 2 ? a[2] : "60")!, wide = 1440, high = 920
let gpu = MTLCreateSystemDefaultDevice()!, line = gpu.makeCommandQueue()!
let pipe = try gpu.makeComputePipelineState(function: gpu.makeLibrary(source: shader, options: nil).makeFunction(name: "trace")!)
let about = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba32Float, width: wide, height: high, mipmapped: false)
about.usage = [.shaderRead, .shaderWrite]
about.storageMode = .shared
let picture = gpu.makeTexture(descriptor: about)!
for pass in 0..<passes {
    let buffer = line.makeCommandBuffer()!, coder = buffer.makeComputeCommandEncoder()!
    var set = SIMD4<UInt32>(UInt32(wide), UInt32(high), UInt32(pass), 0)
    coder.setComputePipelineState(pipe)
    coder.setTexture(picture, index: 0)
    coder.setBytes(&set, length: 16, index: 0)
    coder.dispatchThreads(MTLSize(width: wide, height: high, depth: 1), threadsPerThreadgroup: MTLSize(width: 16, height: 16, depth: 1))
    coder.endEncoding()
    buffer.commit()
    buffer.waitUntilCompleted()
    if let error = buffer.error { fatalError("\(error)") }
}
var raw = [Float](repeating: 0, count: wide * high * 4)
picture.getBytes(&raw, bytesPerRow: wide * 16, from: MTLRegionMake2D(0, 0, wide, high), mipmapLevel: 0)
var bytes = [UInt8](repeating: 255, count: wide * high * 4)
for i in 0..<(wide * high) {
    for c in 0..<3 {
        let x = Double(raw[i * 4 + c] / raw[i * 4 + 3]) * 0.80
        let y = x < 0.72 ? x : 0.72 + 0.28 * (1 - exp(-(x - 0.72) / 0.28))
        bytes[i * 4 + c] = UInt8(max(0, min(255, (y <= 0.0031308 ? 12.92 * y : 1.055 * pow(y, 1 / 2.4) - 0.055) * 255 + 0.5)))
    }
}
let page = CGContext(data: &bytes, width: wide, height: high, bitsPerComponent: 8, bytesPerRow: wide * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
page.scaleBy(x: 2, y: 2)

// The words. Always dark: Finder keeps its own labels dark on a picture too.
NSGraphicsContext.current = NSGraphicsContext(cgContext: page, flipped: false)
let ink = NSColor(srgbRed: 0.10, green: 0.09, blue: 0.09, alpha: 1)
func say(_ words: String, _ size: CGFloat, _ weight: NSFont.Weight, _ colour: NSColor, centre: CGFloat, top: CGFloat) {
    let text = NSAttributedString(string: words, attributes: [.font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: colour, .kern: size > 20 ? -0.6 : 0])
    text.draw(at: NSPoint(x: centre - text.size().width / 2, y: 460 - top - text.size().height))
}
say("Swing him over", 30, .bold, ink, centre: 560, top: 52)
say("Drag Gibbon into Applications.", 14, .regular, ink.withAlphaComponent(0.72), centre: 560, top: 90)
say("macOS won't open him the first time?", 11.5, .regular, ink.withAlphaComponent(0.62), centre: 560, top: 392)
say("System Settings, Privacy & Security, Open Anyway.", 11.5, .regular, ink.withAlphaComponent(0.62), centre: 560, top: 408)
let file = NSBitmapImageRep(cgImage: page.makeImage()!)
file.size = NSSize(width: 720, height: 460)
try file.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[1]))
