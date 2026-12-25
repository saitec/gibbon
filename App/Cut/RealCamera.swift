//  RealCamera.swift
//  Short takes with the camera that is really plugged in, and a straight answer about each file. See test/camera.sh.
//  A stand-in camera does what it is told. A real one doesn't, and that difference is where the bugs were.

#if DEBUG
    import AVFoundation
    import AppKit

    @MainActor
    enum RealCamera {
        /// `Gibbon --real-camera <folder> <takes> [seconds] [nomirror]`
        static func run(_ a: [String]) async -> Bool {
            let folder = URL(fileURLWithPath: a[0]), takes = Int(a[1]) ?? 1, seconds = a.count > 2 ? Double(a[2]) ?? 3 : 3
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            var good = true
            for n in 1...takes {
                do {
                    let clock = ContinuousClock.now
                    let lens = try await Lens.find()
                    Lens.log = { say in print(String(format: "       %5.0f ms  ", Double(clock.duration(to: .now).components.attoseconds) / 1e15 + Double(clock.duration(to: .now).components.seconds) * 1000) + say) }
                    try await Task.detached { try lens.open() }.value
                    let panel = a.contains("nomirror") ? nil : window(lens.mirror())
                    let ready = clock.duration(to: .now)
                    let file = folder.appendingPathComponent("take-\(n).mov")
                    try? FileManager.default.removeItem(at: file)
                    let trouble = await withCheckedContinuation { (done: CheckedContinuation<String?, Never>) in
                        lens.record(to: file) { done.resume(returning: $0) }
                        Task {
                            try? await Task.sleep(for: .seconds(seconds))
                            lens.stop()
                        }
                    }
                    lens.letGo()
                    panel?.orderOut(nil)
                    await Task.detached { lens.close() }.value
                    let movie = AVURLAsset(url: file)
                    let track = try await movie.loadTracks(withMediaType: .video).first
                    let size = try await track?.load(.naturalSize) ?? .zero, rate = try await track?.load(.nominalFrameRate) ?? 0
                    let length = try await movie.load(.duration).seconds
                    let sound = try await movie.loadTracks(withMediaType: .audio).first
                    let heard = try await sound?.load(.timeRange).duration.seconds ?? 0
                    let fine = heard > seconds - 0.7 && size.width > size.height && rate > 28 && abs(length - seconds) < 0.7 && trouble == nil
                    good = good && fine
                    print("\(fine ? "ok  " : "FAIL") take \(n): \(Int(size.width)) x \(Int(size.height)), \(String(format: "%.1f", rate)) fps, \(String(format: "%.2f", length)) s of \(seconds), sound \(String(format: "%.2f", heard)) s, ready after \(ready) \(trouble ?? "")")
                } catch {
                    good = false
                    print("FAIL take \(n): \(error.localizedDescription)")
                }
                fflush(stdout)
            }
            return good
        }
        private static func window(_ mirror: CALayer?) -> NSPanel? {
            guard let mirror else { return nil }
            let panel = NSPanel(contentRect: CGRect(x: 40, y: 40, width: 200, height: 200), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            panel.isReleasedWhenClosed = false
            let view = NSView(frame: panel.contentLayoutRect)
            view.wantsLayer = true
            view.layer = mirror
            panel.contentView = view
            panel.orderFrontRegardless()
            return panel
        }
    }
#endif
