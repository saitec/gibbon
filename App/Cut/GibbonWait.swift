//  GibbonWait.swift
//  What waiting looks like: slow liquid light, and the gibbon from the icon in real 3D, watching the pointer.
//  One small shader, compiled when it is first shown. It rests when nobody can see it, so the film gets the GPU.

import MetalKit
import SwiftUI

struct GibbonWait: NSViewRepresentable {
    /// The room the face may take, in this view's own points, from the top left.
    var spot: CGRect
    @Environment(\.accessibilityReduceMotion) private var still
    @Environment(\.colorScheme) private var scheme

    func makeCoordinator() -> Painter { Painter() }
    func makeNSView(context: Context) -> MTKView {
        let view = MTKView(frame: .zero, device: context.coordinator.gpu)
        view.delegate = context.coordinator
        view.colorPixelFormat = .bgra8Unorm
        view.preferredFramesPerSecond = 30
        view.autoResizeDrawable = false
        view.layer?.isOpaque = true
        return view
    }
    func updateNSView(_ view: MTKView, context: Context) {
        context.coordinator.still = still
        context.coordinator.dark = scheme == .dark
        context.coordinator.spot = spot
        view.enableSetNeedsDisplay = still
        view.isPaused = still
        if still { view.needsDisplay = true }
    }
    static func dismantleNSView(_ view: MTKView, coordinator: Painter) {
        view.isPaused = true
        view.delegate = nil
    }

    @MainActor
    final class Painter: NSObject, MTKViewDelegate {
        let gpu = MTLCreateSystemDefaultDevice()
        var still = false, dark = true, spot = CGRect.zero
        private lazy var line = gpu?.makeCommandQueue()
        private var pipe: (any MTLRenderPipelineState)?
        /// Built once, away from the window. Until it is ready there is simply nothing to see yet.
        private static let making = Task.detached { pipe(MTLCreateSystemDefaultDevice()) }
        private var asked = false
        private func prepare() {
            guard !asked else { return }
            asked = true
            Task { pipe = await Self.making.value }
        }
        private let began = CACurrentMediaTime()
        private var gaze = SIMD2<Float>(0, 0)

        nonisolated private static func pipe(_ gpu: (any MTLDevice)?) -> (any MTLRenderPipelineState)? {
            guard let gpu, let library = try? gpu.makeLibrary(source: shader, options: nil) else { return nil }
            let plan = MTLRenderPipelineDescriptor()
            plan.vertexFunction = library.makeFunction(name: "sheet")
            plan.fragmentFunction = library.makeFunction(name: "wait")
            plan.colorAttachments[0].pixelFormat = .bgra8Unorm
            return try? gpu.makeRenderPipelineState(descriptor: plan)
        }
        static func works() async -> Bool { await making.value != nil }

        func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}
        func draw(in view: MTKView) {
            prepare()
            // At most about two million pixels: soft light looks the same, and the film is being drawn at the same time.
            let room = view.convertToBacking(view.bounds).size
            guard room.width > 8, room.height > 8, let pipe, view.window?.occlusionState.contains(.visible) != false else { return }
            let scale = min(1, (1_700_000 / (room.width * room.height)).squareRoot())
            let size = CGSize(width: (room.width * scale).rounded(), height: (room.height * scale).rounded())
            if view.drawableSize != size { view.drawableSize = size }

            var want = SIMD2<Float>(0, 0)
            if let window = view.window, !still {
                let at = view.convert(window.mouseLocationOutsideOfEventStream, from: nil)
                let x = Float((at.x - view.bounds.midX) / view.bounds.width), y = Float((at.y - view.bounds.midY) / view.bounds.height)
                want = SIMD2(max(-1, min(1, x * 1.6)), max(-1, min(1, y * 1.6)))
            }
            gaze += (want - gaze) * 0.07
            // The ring is 0.64 of the picture's height at full size. It fills most of its spot, and never more.
            let high = max(1, view.bounds.height), wide = min(spot.width * 0.8, spot.height * 0.84)
            let big = Float(max(40, wide) / high / 0.64), x = Float((spot.midX - view.bounds.midX) / high), y = Float((view.bounds.midY - spot.midY) / high)
            var set = [Float(size.width), Float(size.height), gaze.x, gaze.y, still ? 1.2 : Float(CACurrentMediaTime() - began), dark ? 1 : 0, x, y, big]
            guard let target = view.currentRenderPassDescriptor, let buffer = line?.makeCommandBuffer(),
                let pen = buffer.makeRenderCommandEncoder(descriptor: target)
            else { return }
            pen.setRenderPipelineState(pipe)
            pen.setFragmentBytes(&set, length: 36, index: 0)
            pen.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
            pen.endEncoding()
            if let drawable = view.currentDrawable { buffer.present(drawable) }
            buffer.commit()
        }
    }

    nonisolated private static let shader = """
        #include <metal_stdlib>
        using namespace metal;
        struct Set { packed_float2 size, gaze; float time, dark, x, y, big; };
        struct Point { float4 at [[position]]; };
        vertex Point sheet(uint i [[vertex_id]]) { return { float4(i == 1 ? 3.0 : -1.0, i == 2 ? 3.0 : -1.0, 0, 1) }; }

        static float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.0) / k; return min(a, b) - h * h * k * 0.25; }
        static float2x2 turn(float a) { float c = cos(a), s = sin(a); return float2x2(c, -s, s, c); }

        // Slow liquid light: a field bent by itself three times, then lit as if it were a surface.
        static float field(float2 p, float t) {
            for (int i = 1; i < 4; i++) {
                float n = float(i);
                p += float2(0.62 / n * sin(n * 1.35 * p.y + t * 0.31 + n), 0.55 / n * cos(n * 1.2 * p.x - t * 0.27 + n * 1.7));
            }
            return 0.5 + 0.5 * sin(p.x * 1.15 + p.y * 1.5 + t * 0.12);
        }
        static float3 liquid(float2 uv, float t, float dark) {
            float2 p = uv * 1.55; float e = 0.012;
            float h = field(p, t);
            float3 n = normalize(float3(field(p + float2(e, 0), t) - h, field(p + float2(0, e), t) - h, e * 1.3));
            float shine = pow(saturate(dot(n, normalize(float3(-0.45, 0.65, 0.62)))), 9.0);
            float rim = pow(1.0 - saturate(n.z), 2.4);
            float3 low = mix(float3(0.80, 0.85, 0.90), float3(0.010, 0.017, 0.028), dark), high = mix(float3(0.97, 0.985, 1.0), float3(0.035, 0.115, 0.175), dark);
            float3 glint = mix(float3(1.0), float3(0.42, 0.72, 0.82), dark), edge = mix(float3(0.62, 0.74, 0.84), float3(0.05, 0.22, 0.32), dark);
            return mix(low, high, h) + glint * shine * mix(0.10, 0.34, dark) + (edge - mix(low, high, h) * (1.0 - dark)) * rim * 0.55;
        }

        // A quieter gibbon than the icon's: one long arm that curls into a face.
        struct Pose { float2x2 yaw, pitch, sway; float blink; float2 eyes; };
        static float3 local(float3 p, thread const Pose &o) { p.xy = o.sway * (p.xy - float2(-0.36, 1.25)) + float2(-0.36, 1.25); return p; }
        static float3 head(float3 p, thread const Pose &o) { p -= float3(0.0, -0.075, 0.0); p.xz = o.yaw * p.xz; p.yz = o.pitch * p.yz; return p; }
        static float arm(float3 p) {
            float2 a = float2(-0.40, 1.30), b = float2(-0.36, 0.44), c = float2(-0.150, 0.115), last = a; float d = 1e9;
            for (int i = 1; i <= 9; i++) {
                float t = float(i) / 9.0; float2 now = mix(mix(a, b, t), mix(b, c, t), t);
                float3 pa = p - float3(last, 0), ba = float3(now - last, 0);
                d = min(d, length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)) - 0.056); last = now;
            }
            return d;
        }
        static float eye(float3 q, float side, thread const Pose &o) {
            q -= float3(side * 0.088 + o.eyes.x, 0.006 + o.eyes.y, 0.02);
            float dome = length(q * float3(1, 1, 1.5)) - 0.070, cut = q.y - mix(0.010, -0.062, o.blink), k = 0.012, h = max(k - abs(dome - cut), 0.0);
            return (max(dome, cut) + h * h * 0.25 / k) / 1.5;
        }
        static float2 scene(float3 p, thread const Pose &o) {
            p = local(p, o); float3 q = head(p, o);
            float ring = length(float2(length(q.xy) - 0.245, q.z)) - 0.074;
            float2 best = float2(smin(ring, arm(p), 0.07), 1);
            float3 f = q; f.z += 0.10; float dish = (length(f * float3(1, 1, 2.6)) - 0.265) / 2.6;
            if (dish < best.x) best = float2(dish, 3);
            float e = min(eye(q, -1, o), eye(q, 1, o)); if (e < best.x) best = float2(e, 2);
            return best;
        }
        static float3 normal(float3 p, thread const Pose &o) {
            float2 e = float2(0.0009, -0.0009);
            return normalize(e.xyy * scene(p + e.xyy, o).x + e.yyx * scene(p + e.yyx, o).x + e.yxy * scene(p + e.yxy, o).x + e.xxx * scene(p + e.xxx, o).x);
        }
        static float window(float3 d, float3 c, float2 half_, float soft) {
            float3 n = normalize(c); float k = dot(d, n); if (k <= 0.0) return 0.0;
            float3 u = normalize(cross(float3(0, 1, 0), n)), v = cross(n, u), p = d / k; float2 q = abs(float2(dot(p, u), dot(p, v))) - half_;
            return smoothstep(soft, -soft, max(q.x, q.y));
        }
        static float3 room(float3 d, float t, float dark) {
            float3 sky = liquid(d.xy * 0.9, t, dark) * 1.5 + mix(0.22, 0.05, dark) * smoothstep(-0.6, 1.0, d.y);
            sky += 3.4 * window(d, float3(-0.45, 0.95, 0.75), float2(0.62, 0.40), 0.12);
            return sky + float3(0.75, 0.95, 1.0) * 1.5 * window(d, float3(1.0, -0.05, 0.42), float2(0.10, 0.75), 0.06);
        }

        fragment float4 wait(Point in [[stage_in]], constant Set &set [[buffer(0)]]) {
            float2 size = float2(set.size), px = float2(in.at.x, size.y - in.at.y);
            float t = set.time;
            float2 uv = (px - 0.5 * size) / size.y;
            float3 colour = liquid(uv, t, set.dark);

            float2 view = (uv - float2(set.x, set.y)) / set.big - float2(0.0, 0.075);
            Pose o; float2 gaze = float2(set.gaze);
            o.yaw = turn(gaze.x * 0.62 + 0.16 * sin(t * 0.45)); o.pitch = turn(-gaze.y * 0.40 + 0.05 * sin(t * 0.6 + 1.0)); o.sway = turn(0.055 * sin(t * 0.95));
            float beat = fmod(t, 4.7); o.blink = smoothstep(0.0, 0.09, beat) * (1.0 - smoothstep(0.13, 0.26, beat)); o.eyes = gaze * float2(0.022, 0.014);
            if (abs(view.x) < 0.72 && view.y > -0.62) {
                float3 eye0 = float3(0, 0, 3.2), d = normalize(float3(view, 0) - eye0); float far = 2.4, hit = -1, id = 0, near = 1.0;
                for (int i = 0; i < 90 && far < 4.4; i++) {
                    float2 s = scene(eye0 + d * far, o); near = min(near, s.x);
                    if (s.x < 0.0006) { hit = far; id = s.y; break; }
                    far += s.x * 0.9;
                }
                // A soft shadow on the light behind.
                float shade = 0; { float3 p = float3(view + float2(-0.05, 0.10), 0); shade = 1.0 - smoothstep(-0.02, 0.22, scene(p, o).x); }
                colour *= 1.0 - shade * mix(0.22, 0.5, set.dark);
                if (hit > 0) {
                    float3 p = eye0 + d * hit, n = normal(p, o), sun = normalize(float3(-0.42, 0.78, 0.62));
                    float3 skin = id > 2.5 ? float3(0.010, 0.012, 0.016) : id > 1.5 ? float3(0.97, 0.94, 0.88) : mix(float3(0.93, 0.95, 0.97), float3(0.86, 0.90, 0.94), set.dark);
                    float open = saturate(scene(p + n * 0.05, o).x / 0.05) * 0.6 + 0.4;
                    float lit = saturate(dot(n, sun)), up = 0.5 + 0.5 * n.y;
                    float3 soft = skin * (lit * 0.72 + mix(float3(0.10, 0.17, 0.23), float3(0.40, 0.46, 0.52), up)) * open;
                    float rim = 0.045 + 0.955 * pow(1.0 - saturate(dot(n, -d)), 5.0);
                    colour = mix(soft, room(reflect(d, n), t, set.dark), rim * (id > 2.5 ? 0.9 : 0.75)) + (id > 1.5 && id < 2.5 ? 0.04 : 0.0);
                }
            }
            // Darker towards the bottom, where the words are.
            colour *= mix(1.0, mix(0.55, 1.0, smoothstep(-0.5, -0.05, uv.y)), set.dark);
            colour = colour / (1.0 + max(colour - 0.8, 0.0));
            float grain = fract(sin(dot(px, float2(12.9898, 78.233))) * 43758.5453) - 0.5;
            return float4(pow(max(colour, 0.0), float3(1.0 / 1.9)) + grain / 200.0, 1);
        }
        """
    #if DEBUG
        /// The shader is compiled on the person's Mac, so a check compiles it here first.
        static func complaint() async -> String? {
            guard let gpu = MTLCreateSystemDefaultDevice() else { return "no GPU" }
            do { _ = try await gpu.makeLibrary(source: shader, options: nil) } catch { return "\(error)" }
            return await Painter.works() ? nil : "it compiled but would not run"
        }
    #endif
}
