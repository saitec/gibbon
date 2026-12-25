//  RealScreen.swift
//  Records a real screen, window and area of a window it draws itself, and gives a straight answer about each file. See test/screen.sh.
//  No camera and no microphone.

#if DEBUG
    import AVFoundation
    import AppKit
    import ScreenCaptureKit

    @MainActor
    enum RealScreen {
        /// `Gibbon --real-screen <answers.txt> [seconds]`
        static func run(_ a: [String]) async -> Bool {
            let seconds = a.count > 1 ? Double(a[1]) ?? 3 : 3
            var lines: [String] = [], good = true
            func say(_ fine: Bool, _ text: String) { good = good && fine; lines.append((fine ? "ok   " : "FAIL ") + text); try? lines.joined(separator: "\n").write(toFile: a[0], atomically: true, encoding: .utf8) }
            guard ProcessInfo.processInfo.environment["CFFIXED_USER_HOME"] != nil else { say(false, "refused: use test/screen.sh"); return false }
            ScreenRecordingCaptureOptions.pictureOnly = true
            guard ScreenPass.shared.look() else { say(false, "not allowed to see the screen"); return false }
            let screen = NSScreen.main!, frame = CGRect(x: screen.visibleFrame.midX - 320, y: screen.visibleFrame.midY - 180, width: 641, height: 361)
            // Its own windows are left out of a screen recording, unless it is told to keep them.
            for moving in [true, false] {
                let window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
                window.isReleasedWhenClosed = false; window.level = .normal; window.backgroundColor = .systemTeal; window.title = "Test card"
                window.orderFrontRegardless()
                let beat = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in MainActor.assumeIsolated { if moving { window.backgroundColor = NSColor(hue: CGFloat.random(in: 0...1), saturation: 0.7, brightness: 0.9, alpha: 1) } } }
                try? await Task.sleep(for: .milliseconds(500))
                for kind in ["screen", "window", "area"] {
                    let name = "\(kind), \(moving ? "moving" : "still")"
                    do {
                        let content = try await ScreenRecordingCapture.availableContent()
                        let id = ActiveDisplayResolver.displayID(for: screen)!
                        guard let display = content.displays.first(where: { $0.displayID == id }), let card = content.windows.first(where: { $0.windowID == CGWindowID(window.windowNumber) }) else { say(false, name + ": not in the list"); continue }
                        let source: ScreenRecordingSource.Kind = kind == "screen" ? .fullscreen(display) : kind == "window" ? .window(card) : .area(display: display, rect: frame.insetBy(dx: 40, dy: 40))
                        var made: RecordingSession?
                        let m = ScreenRecordingManager.shared
                        m.onFinishRecording = { session, _ in made = session }
                        m.startRecording(source: ScreenRecordingSource(kind: source))
                        for _ in 0..<400 where m.state != .recording { try await Task.sleep(for: .milliseconds(20)) }
                        guard m.state == .recording else { say(false, name + ": never started, \(m.errorMessage ?? "no reason")"); continue }
                        try await Task.sleep(for: .seconds(seconds))
                        m.stopRecording()
                        for _ in 0..<500 where m.state != .idle { try await Task.sleep(for: .milliseconds(20)) }
                        guard let made else { say(false, name + ": no file, \(m.errorMessage ?? "no reason")"); continue }
                        let movie = AVURLAsset(url: made.screenURL), size = try await movie.loadTracks(withMediaType: .video).first!.load(.naturalSize), length = try await movie.load(.duration).seconds
                        let s = screen.backingScaleFactor, want = kind == "screen" ? CGSize(width: CGFloat(display.width) * s, height: CGFloat(display.height) * s) : kind == "window" ? CGSize(width: frame.width * s, height: frame.height * s) : CGSize(width: (frame.width - 80) * s, height: (frame.height - 80) * s)
                        say(abs(size.width - want.width) < 3 && abs(size.height - want.height) < 3 && abs(length - seconds) < 0.8, "\(name): \(Int(size.width)) x \(Int(size.height)), \(String(format: "%.2f", length)) s of \(seconds)")
                    } catch { say(false, "\(name): \(error.localizedDescription)") }
                }
                beat.invalidate(); window.orderOut(nil)
            }
            return good
        }
    }
#endif
